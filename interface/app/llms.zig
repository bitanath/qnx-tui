//! The model agent: streaming chat plus real tool calls, as a library.
//!
//! This half owns no UI and no OpenTUI, so `interface/app/main.zig` (the QNX product) can share
//! it. It wraps elthur's streaming ABI:
//!
//!   stream_start_model_ex(...)   start a turn, optionally advertising tools
//!   stream_poll(h, buf, cap)     >0 bytes | 0 nothing yet | -1 done | -2 failed
//!   stream_tool_calls(h)         JSON array of {"name":..,"arguments":{..}}, after the turn
//!
//! The loop is written against a `Transport` vtable, so assembling the transcript and tool
//! calls never names elthur directly.
//!
//! Bee is stubbed: nothing here executes a tool. The round-trip ends at "the model asked
//! for these tools", which is exactly what the tool-call card needs to render.

const std = @import("std");
const elthur = @import("elthur");

// ---------------------------------------------------------------------------
// elthur types, recovered from the exported signatures
//
// The engine is vendored unmodified, so its types are not re-exported by name and a peer
// module cannot reach `agents/constants.zig`. Recover them from the export signatures
// instead of guessing at the layout.
// ---------------------------------------------------------------------------

const ModelOptional = @typeInfo(@TypeOf(elthur.model_create)).@"fn".return_type.?;
pub const Model = @typeInfo(ModelOptional).optional.child;

const SessionOptional = @typeInfo(@TypeOf(elthur.stream_start_model_ex)).@"fn".return_type.?;
/// `*accelerator.Session`, recovered from the export signature.
pub const SessionPtr = @typeInfo(SessionOptional).optional.child;

const MessagesPointer = @typeInfo(@TypeOf(elthur.stream_start_model_ex)).@"fn".param_types[1].?;
pub const ChatMessageC = @typeInfo(MessagesPointer).pointer.child;

// ---------------------------------------------------------------------------
// public vocabulary
// ---------------------------------------------------------------------------

pub const ChatMessage = struct { role: []const u8, content: []const u8 };

pub const ToolArg = struct { key: []const u8, value: []const u8 };

/// One entry of `stream_tool_calls`: Queen's `{ name: string; arguments: Record<string, string> }`.
pub const ToolCall = struct {
    name: []const u8,
    args: []const ToolArg,

    /// `path=src/main.zig, lines=1..40`
    pub fn summarize(self: ToolCall, allocator: std.mem.Allocator) ![]u8 {
        var out: std.ArrayList(u8) = .empty;
        errdefer out.deinit(allocator);
        for (self.args, 0..) |a, i| {
            if (i != 0) try out.appendSlice(allocator, ", ");
            try out.appendSlice(allocator, a.key);
            try out.append(allocator, '=');
            try out.appendSlice(allocator, a.value);
        }
        return out.toOwnedSlice(allocator);
    }
};

pub const Summary = struct {
    text_bytes: usize = 0,
    generated_tokens: usize = 0,
    /// From the streaming session, captured before the handle is freed. `prefill_tokens` and
    /// `ttft_ns` are what separate prefill from decode: a whole-turn average hides both.
    prompt_tokens: usize = 0,
    prefill_tokens: usize = 0,
    ttft_ns: u64 = 0,
    /// Whole generation window (stream start -> done). `ttft_ns` is the prefill part of it, so
    /// `generation_ns - ttft_ns` is the decode window.
    generation_ns: u64 = 0,
    truncated: bool = false,
    tool_calls: []const ToolCall = &.{},
    /// The model emitted tool-call syntax that did not survive a JSON round-trip.
    tool_calls_malformed: bool = false,
};

pub const Event = union(enum) {
    /// A UTF-8-complete chunk of generated text.
    token: []const u8,
    /// Emitted once at the end, when the turn produced tool calls.
    tool_calls: []const ToolCall,
    done: Summary,
};

pub const Options = struct {
    messages: []const ChatMessage,
    system: []const u8 = "You are a helpful assistant.",
    tools_json: ?[]const u8 = null,
    max_tokens: i32 = 256,
    temperature: f64 = 0.0,
    top_p: f64 = 0.9,
    top_k: i32 = 40,
    /// Called while the engine has nothing ready yet (its polls idle), so a UI can keep
    /// repainting a spinner instead of looking frozen between bursts of tokens.
    tick_fn: ?*const fn (ctx: *anyopaque) void = null,
    tick_ctx: *anyopaque = undefined,
};

// ---------------------------------------------------------------------------
// tool-call JSON
// ---------------------------------------------------------------------------

fn valueToText(arena: std.mem.Allocator, value: std.json.Value) ![]const u8 {
    return switch (value) {
        .string => |s| s,
        .integer => |i| std.fmt.allocPrint(arena, "{d}", .{i}),
        .float => |f| std.fmt.allocPrint(arena, "{d}", .{f}),
        .bool => |b| if (b) "true" else "false",
        .null => "null",
        .number_string => |s| s,
        // Nested objects/arrays are rare in tool arguments; render them compactly.
        .array, .object => try std.json.Stringify.valueAlloc(arena, value, .{}),
    };
}

/// Parse `[{"name":"read_file","arguments":{"path":"src/main.zig"}}]` into tool calls.
/// Argument values are rendered as text, which is what a card shows.
pub fn parseToolCalls(arena: std.mem.Allocator, json: []const u8) ![]ToolCall {
    const doc = try std.json.parseFromSliceLeaky(std.json.Value, arena, json, .{});
    const array = switch (doc) {
        .array => |a| a,
        else => return &.{},
    };

    var calls: std.ArrayList(ToolCall) = .empty;
    for (array.items) |item| {
        const obj = switch (item) {
            .object => |o| o,
            else => continue,
        };
        const name = if (obj.get("name")) |n| try valueToText(arena, n) else "";
        var args: std.ArrayList(ToolArg) = .empty;
        if (obj.get("arguments")) |arguments| {
            switch (arguments) {
                .object => |o| {
                    var it = o.iterator();
                    while (it.next()) |entry| {
                        try args.append(arena, .{
                            .key = try arena.dupe(u8, entry.key_ptr.*),
                            .value = try valueToText(arena, entry.value_ptr.*),
                        });
                    }
                },
                else => {},
            }
        }
        try calls.append(arena, .{
            .name = if (name.len != 0) name else try arena.dupe(u8, ""),
            .args = args.items,
        });
    }
    return calls.items;
}

// ---------------------------------------------------------------------------
// byte-stream assembly
// ---------------------------------------------------------------------------

/// Length of the longest prefix of `bytes` that ends on a UTF-8 code-point boundary, i.e.
/// excluding a trailing incomplete multi-byte sequence.
pub fn utf8PrefixLen(bytes: []const u8) usize {
    if (bytes.len == 0) return 0;
    // Walk back over at most 3 continuation bytes to find the sequence start.
    var start = bytes.len;
    var back: usize = 0;
    while (back < 4 and start > 0) : (back += 1) {
        start -= 1;
        const b = bytes[start];
        if (b & 0xC0 != 0x80) { // not a continuation byte: this is a lead byte
            const need: usize = if (b & 0x80 == 0x00)
                1
            else if (b & 0xE0 == 0xC0)
                2
            else if (b & 0xF0 == 0xE0)
                3
            else if (b & 0xF8 == 0xF0)
                4
            else
                return bytes.len; // invalid lead: do not hold back
            const have = bytes.len - start;
            return if (have >= need) bytes.len else start;
        }
    }
    return bytes.len;
}

// ---------------------------------------------------------------------------
// the loop
// ---------------------------------------------------------------------------

/// Stream source: the loop drives this, so it never names elthur directly.
pub const Transport = struct {
    ctx: *anyopaque,
    pollFn: *const fn (ctx: *anyopaque, out: []u8) anyerror!isize,
    toolCallsFn: *const fn (ctx: *anyopaque) ?[]const u8,
    generatedFn: *const fn (ctx: *anyopaque) usize,
    truncatedFn: *const fn (ctx: *anyopaque) bool,
    freeFn: *const fn (ctx: *anyopaque) void,
    tickFn: ?*const fn (ctx: *anyopaque) void = null,
    promptTokensFn: *const fn (ctx: *anyopaque) usize = nonePromptTokens,
    prefillTokensFn: *const fn (ctx: *anyopaque) usize = nonePrefillTokens,
    ttftFn: *const fn (ctx: *anyopaque) u64 = noneTtft,
    generationNsFn: *const fn (ctx: *anyopaque) u64 = noneTtft,

    pub fn poll(self: Transport, out: []u8) !isize {
        return self.pollFn(self.ctx, out);
    }
    pub fn toolCalls(self: Transport) ?[]const u8 {
        return self.toolCallsFn(self.ctx);
    }
    pub fn generatedTokens(self: Transport) usize {
        return self.generatedFn(self.ctx);
    }
    pub fn truncated(self: Transport) bool {
        return self.truncatedFn(self.ctx);
    }
    pub fn tick(self: Transport) void {
        if (self.tickFn) |f| f(self.ctx);
    }
    pub fn promptTokens(self: Transport) usize {
        return self.promptTokensFn(self.ctx);
    }
    pub fn prefillTokens(self: Transport) usize {
        return self.prefillTokensFn(self.ctx);
    }
    pub fn ttftNs(self: Transport) u64 {
        return self.ttftFn(self.ctx);
    }
    pub fn generationNs(self: Transport) u64 {
        return self.generationNsFn(self.ctx);
    }
    pub fn close(self: Transport) void {
        self.freeFn(self.ctx);
    }
};

pub const poll_interval_ms: i64 = 2;

fn nonePromptTokens(_: *anyopaque) usize {
    return 0;
}
fn nonePrefillTokens(_: *anyopaque) usize {
    return 0;
}
fn noneTtft(_: *anyopaque) u64 {
    return 0;
}

/// Drive one turn to completion, emitting `Event`s into `sink`.
pub fn pump(
    arena: std.mem.Allocator,
    io: std.Io,
    transport: Transport,
    sink: anytype,
) !Summary {
    var pending: std.ArrayList(u8) = .empty;
    var summary = Summary{};

    var buf: [8192]u8 = undefined;
    while (true) {
        const n = try transport.poll(&buf);
        if (n == -2) return error.EngineFailed;
        if (n == -1) break;
        if (n == 0) {
            // Nothing ready: let the caller repaint (spinner) before we sleep again.
            transport.tick();
            std.Io.sleep(io, .fromMilliseconds(poll_interval_ms), .awake) catch {};
            continue;
        }
        const bytes = buf[0..@intCast(n)];
        try pending.appendSlice(arena, bytes);

        const cut = utf8PrefixLen(pending.items);
        if (cut != 0) {
            try sink.emit(.{ .token = pending.items[0..cut] });
            summary.text_bytes += cut;
            // keep the (usually empty) remainder for the next round
            const rest = pending.items.len - cut;
            if (rest != 0) std.mem.copyForwards(u8, pending.items[0..rest], pending.items[cut..]);
            pending.shrinkRetainingCapacity(rest);
        }
    }

    if (pending.items.len != 0) {
        try sink.emit(.{ .token = pending.items });
        summary.text_bytes += pending.items.len;
    }

    if (transport.toolCalls()) |json| {
        if (parseToolCalls(arena, json)) |calls| {
            if (calls.len != 0) {
                summary.tool_calls = calls;
                try sink.emit(.{ .tool_calls = calls });
            }
        } else |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            // The model can emit tool syntax the parser could not finish; that is the
            // model's problem, not a reason to fail the turn.
            else => summary.tool_calls_malformed = true,
        }
    }

    summary.generated_tokens = transport.generatedTokens();
    summary.prompt_tokens = transport.promptTokens();
    summary.prefill_tokens = transport.prefillTokens();
    summary.ttft_ns = transport.ttftNs();
    summary.generation_ns = transport.generationNs();
    summary.truncated = transport.truncated();
    try sink.emit(.{ .done = summary });
    return summary;
}

// ---------------------------------------------------------------------------
// live binding
// ---------------------------------------------------------------------------

const Live = struct {
    handle: SessionPtr,
    tick_fn: ?*const fn (ctx: *anyopaque) void = null,
    tick_ctx: *anyopaque = undefined,
    /// `stream_tool_calls` hands back an owned copy that must outlive the slice we return.
    tool_calls_raw: ?[*:0]u8 = null,

    fn poll(ctx: *anyopaque, out: []u8) anyerror!isize {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_poll(self.handle, out.ptr, out.len);
    }
    fn toolCalls(ctx: *anyopaque) ?[]const u8 {
        const self: *Live = @ptrCast(@alignCast(ctx));
        if (self.tool_calls_raw) |prev| elthur.free_string(prev);
        self.tool_calls_raw = elthur.stream_tool_calls(self.handle);
        const raw = self.tool_calls_raw orelse return null;
        return std.mem.span(raw);
    }
    fn generated(ctx: *anyopaque) usize {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_generated_tokens(self.handle);
    }
    fn promptTokens(ctx: *anyopaque) usize {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_prompt_tokens(self.handle);
    }
    fn prefillTokens(ctx: *anyopaque) usize {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_prefill_tokens(self.handle);
    }
    fn ttftNs(ctx: *anyopaque) u64 {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_ttft_nanoseconds(self.handle);
    }
    fn generationNs(ctx: *anyopaque) u64 {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_generation_nanoseconds(self.handle);
    }
    fn truncated(ctx: *anyopaque) bool {
        const self: *Live = @ptrCast(@alignCast(ctx));
        return elthur.stream_hit_length_limit(self.handle);
    }
    fn tickFn(ctx: *anyopaque) void {
        const self: *Live = @ptrCast(@alignCast(ctx));
        if (self.tick_fn) |f| f(self.tick_ctx);
    }

    fn free(ctx: *anyopaque) void {
        const self: *Live = @ptrCast(@alignCast(ctx));
        if (self.tool_calls_raw) |raw| elthur.free_string(raw);
        self.tool_calls_raw = null;
        elthur.stream_free(self.handle);
    }
};

/// Run one real turn against `model`, emitting `Event`s into `sink`.
///
/// `arena` owns everything alive for the duration of the turn (messages, tool calls,
/// streamed text); pass a per-turn arena.
pub fn run(
    arena: std.mem.Allocator,
    io: std.Io,
    model: Model,
    options: Options,
    sink: anytype,
) !Summary {
    if (options.messages.len == 0) return error.NoMessages;

    const messages = try arena.alloc(ChatMessageC, options.messages.len);
    for (options.messages, 0..) |m, i| {
        messages[i] = .{
            .role = try arena.dupeSentinel(u8, m.role, 0),
            .content = try arena.dupeSentinel(u8, m.content, 0),
        };
    }
    const system_z = try arena.dupeSentinel(u8, options.system, 0);
    const tools_z: ?[:0]u8 = if (options.tools_json) |t| try arena.dupeSentinel(u8, t, 0) else null;

    const handle = blk: {
        // The engine holds one active streaming session at a time; if a previous turn is
        // still winding down, starting returns null. Retry briefly rather than failing.
        var attempt: usize = 0;
        while (attempt < 100) : (attempt += 1) {
            if (elthur.stream_start_model_ex(
                model,
                messages.ptr,
                messages.len,
                system_z.ptr,
                if (tools_z) |t| t.ptr else "",
                options.max_tokens,
                options.temperature,
                options.top_p,
                options.top_k,
            )) |session| break :blk session;
            std.Io.sleep(io, .fromMilliseconds(20), .awake) catch {};
        }
        return error.EngineFailed;
    };

    const live = try arena.create(Live);
    live.* = .{ .handle = handle, .tick_fn = options.tick_fn, .tick_ctx = options.tick_ctx };

    const transport = Transport{
        .ctx = live,
        .pollFn = Live.poll,
        .toolCallsFn = Live.toolCalls,
        .generatedFn = Live.generated,
        .truncatedFn = Live.truncated,
        .freeFn = Live.free,
        .tickFn = if (options.tick_fn != null) Live.tickFn else null,
        .promptTokensFn = Live.promptTokens,
        .prefillTokensFn = Live.prefillTokens,
        .ttftFn = Live.ttftNs,
        .generationNsFn = Live.generationNs,
    };
    defer transport.close();

    return pump(arena, io, transport, sink);
}

// ---------------------------------------------------------------------------
// tools JSON, Queen's shape
// ---------------------------------------------------------------------------

/// A tool advertised to the model, in the shape `parseToolCalls` recognises.
pub const ToolSpec = struct {
    name: []const u8,
    description: []const u8,
    /// The *body* of the tool's JSON-Schema `properties` object, without the surrounding
    /// braces: `"path":{"type":"string"}`.
    properties_json: []const u8 = "",
    required: []const []const u8 = &.{},
};

/// Serialize tool specs to the JSON elthur's prompt builder expects: a **top-level array**
/// (`appendToolsJson` rejects anything else with `error.InvalidTools`, which surfaces as a
/// failed session).
pub fn toolsJson(allocator: std.mem.Allocator, specs: []const ToolSpec) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    try out.append(allocator, '[');
    for (specs, 0..) |s, i| {
        if (i != 0) try out.append(allocator, ',');

        const name = try std.json.Stringify.valueAlloc(allocator, s.name, .{});
        defer allocator.free(name);
        const description = try std.json.Stringify.valueAlloc(allocator, s.description, .{});
        defer allocator.free(description);

        const head = try std.fmt.allocPrint(allocator,
            "{{\"name\":{s},\"description\":{s},\"parameters\":{{\"type\":\"object\",\"properties\":{{{s}}},\"required\":[",
            .{ name, description, s.properties_json });
        defer allocator.free(head);
        try out.appendSlice(allocator, head);

        for (s.required, 0..) |r, j| {
            if (j != 0) try out.append(allocator, ',');
            const quoted = try std.json.Stringify.valueAlloc(allocator, r, .{});
            defer allocator.free(quoted);
            try out.appendSlice(allocator, quoted);
        }
        try out.appendSlice(allocator, "]}}");
    }
    try out.append(allocator, ']');
    return out.toOwnedSlice(allocator);
}
