const std = @import("std");
const builtin = @import("builtin");
const build_opts = @import("build_opts");

const tfm = @import("tfm.zig");
const mats = @import("mats.zig");
const genny = @import("genny.zig");
const falcon = @import("falcon.zig");
pub const vis = @import("vis.zig");
const c = @import("constants.zig");
const dec = @import("decisions.zig");
// const hyper = @import("accelerator.zig");

const stream = @import("accelerator.zig");
const Session = stream.Session;

const embedded: []const u8 = if (!build_opts.hostModel) @embedFile(build_opts.modelFile) else ""; //TODO: build GGUF for framework vs append for dylib
var host_model: ?[]const u8 = null;

pub const std_options: std.Options = .{
    .page_size_min = 4096,
    .page_size_max = 4096,
};

pub const has_dotprod = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .dotprod);
pub const has_i8mm = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .i8mm);
pub const has_fullfp16 = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .fullfp16);

fn modelDataFor(name: []const u8) []const u8 {
    if (!build_opts.hostModel) return embedded;
    if (name.len == 0) {
        if (host_model == null) host_model = stream.loadNamed("") orelse "";
        return host_model.?;
    }
    // A named blob (e.g. the intent-parsing LLM) comes from the appended table
    // or $QNX_AGENT_MODEL_<NAME>; the host harness's model_set_data is the default.
    return stream.loadNamed(name) orelse "";
}

fn modelData() []const u8 {
    return modelDataFor("");
}

var last_load_ns: u64 = 0;
var last_ttft_ns: u64 = 0;
var last_generation_ns: u64 = 0;
var last_generated: usize = 0;
var last_prompt: usize = 0;

const Model = struct {
    arena: std.heap.ArenaAllocator,
    ctx: c.Context,
    draft: c.Context = .{}, //HACK spec: optional draft model for speculative decoding
    has_draft: bool = false,
    blob: []const u8 = &.{}, // the GGUF this Model was loaded from
    load_ns: u64,

    fn generate(self: *Model, messages: []const c.ChatMessage, callback: ?c.FnRender, cancel: ?*const std.atomic.Value(bool)) ![]u8 {
        return genny.conversation(&self.ctx, .{
            .type = "generate",
            .chat_history = messages,
            .cb_render = callback,
        }, self.blob, null, cancel, self.arena.allocator());
    }
};

fn createModelNamed(name: []const u8, system_prompt: []const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) !*Model {
    const model = try c.heap.create(Model);
    model.* = .{
        .arena = std.heap.ArenaAllocator.init(c.heap),
        .ctx = .{},
        .blob = &.{},
        .load_ns = 0,
    };
    errdefer {
        model.arena.deinit();
        c.heap.destroy(model);
    }
    const blob = modelDataFor(name);
    model.blob = blob;
    const start = c.nowNs();
    _ = try genny.conversation(&model.ctx, .{
        .type = "load",
        .system_prompt = system_prompt,
        .max_tokens = max_tokens,
        .context_size = build_opts.contextSize,
        .temperature = temperature,
        .top_p = top_p,
        .top_k = top_k,
    }, blob, null, null, model.arena.allocator());
    model.load_ns = c.nowNs() -| start;
    if (model.ctx.config) |cfg| cfg.think = build_opts.think;
    return model;
}

fn createModel(system_prompt: []const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) !*Model {
    return createModelNamed("", system_prompt, max_tokens, temperature, top_p, top_k);
}

fn destroyModel(model: *Model) void {
    model.arena.deinit();
    c.heap.destroy(model);
}

pub export fn free_string(s: [*:0]u8) void {
    const len = std.mem.len(s);
    c.heap.free(s[0..len :0]);
}

pub export fn model_create(system_prompt: [*:0]const u8) ?*Model {
    const model = createModel(std.mem.sliceTo(system_prompt, 0), 512, 0.0, 0.9, 40) catch return null;
    return model;
}

pub export fn model_create_ex(system_prompt: [*:0]const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) ?*Model {
    const model = createModel(std.mem.sliceTo(system_prompt, 0), max_tokens, temperature, top_p, top_k) catch return null;
    return model;
}

/// Like model_create_ex, but selects a named baked/overridden GGUF blob
/// (see accelerator.loadNamed). Used by cyclops for its second model.
pub export fn model_create_ex_named(name: [*:0]const u8, system_prompt: [*:0]const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) ?*Model {
    const model = createModelNamed(std.mem.sliceTo(name, 0), std.mem.sliceTo(system_prompt, 0), max_tokens, temperature, top_p, top_k) catch return null;
    return model;
}

pub export fn model_set_data(ptr: [*]const u8, len: usize) void {
    host_model = ptr[0..len];
}

pub export fn model_set_params(handle: ?*Model, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) void {
    const model = handle orelse return;
    if (max_tokens > 0) model.ctx.max_tokens = max_tokens;
    model.ctx.temperature = temperature;
    if (top_p != 0.0) model.ctx.top_p = top_p;
    if (top_k > 0) model.ctx.top_k = top_k;
}

pub export fn model_set_sampling(handle: ?*Model, repeat_penalty: f64, penalty_last_n: i32, min_p: f64, seed: u32) void {
    const model = handle orelse return;
    model.ctx.repeat_penalty = repeat_penalty;
    model.ctx.penalty_last_n = penalty_last_n;
    model.ctx.min_p = min_p;
    model.ctx.seed = seed;
}

pub export fn model_set_threads(handle: ?*Model, n_threads: u32) void {
    const model = handle orelse return;
    if (n_threads > 0) model.ctx.n_threads = n_threads;
}

pub export fn model_set_think(handle: ?*Model, on: bool) void {
    const model = handle orelse return;
    if (model.ctx.config) |cfg| cfg.think = on; //FIXME a hot toggle between calls is not re-encoded; set once at load
}

pub export fn model_thread_count() usize {
    return stream.defaultThreads();
}

pub export fn model_free(handle: ?*Model) void {
    const model = handle orelse return;
    destroyModel(model);
}

pub export fn model_reset_cache(handle: ?*Model) void {
    const model = handle orelse return;
    genny.invalidateCache(&model.ctx);
}

pub export fn model_capture(handle: ?*Model, tokens: [*]const i32, n_tokens: usize, mask: u64, cb: c.CaptureFn) i32 {
    const model = handle orelse return -1;
    return captureWithAllocator(model, tokens, n_tokens, mask, cb, model.arena.allocator());
}

/// Decision and generation share the context's persistent-buffer allocator.
/// Temporary prompt allocations must never own KV/batch buffers.
pub fn model_capture_for_decision(handle: ?*Model, tokens: [*]const i32, n_tokens: usize, mask: u64, cb: c.CaptureFn) i32 {
    const model = handle orelse return -1;
    return captureWithAllocator(model, tokens, n_tokens, mask, cb, model.arena.allocator());
}

fn captureWithAllocator(model: *Model, tokens: [*]const i32, n_tokens: usize, mask: u64, cb: c.CaptureFn, allocator: std.mem.Allocator) i32 {
    if (n_tokens == 0) return 0;
    const ctx = &model.ctx;
    resetCaptureState(ctx);
    defer resetCaptureState(ctx);
    c.setCapture(cb, mask);
    defer c.setCapture(null, 0);
    var offset: usize = 0;
    while (offset < n_tokens) {
        const chunk = @min(c.PREFILL_BATCH_SIZE, n_tokens - offset);
        tfm.transformerPrefill(ctx, tokens[0..n_tokens], offset, chunk, allocator);
        offset += chunk;
    }
    return @intCast(n_tokens);
}

pub export fn model_capture_stop(handle: ?*Model, layer: i32) void {
    _ = handle;
    c.setCaptureStop(layer);
}

var feat_out: ?[*]f32 = null;
var feat_dim: usize = 0;
var feat_rows: usize = 0;
var feat_lo: i32 = 0;
var feat_hi: i32 = 0;
var feat_per_layer: bool = false;
var feat_counts: ?[*]u32 = null;
var feat_site: u32 = @backingInt(c.CaptureSite.res_ffn); // HACK: - Intermediate-feature capture for embeddings / RSD / Retrieval / Semantic Diff

fn featureCapture(site: u32, layer: i32, token_index: usize, dim: usize, data: [*]const f32) callconv(.c) void {
    if (site != feat_site) return;
    if (layer < feat_lo or layer > feat_hi) return;
    const out = feat_out orelse return;
    if (token_index >= feat_rows or dim > feat_dim) return;
    if (feat_per_layer) {
        const li: usize = @intCast(layer - feat_lo);
        const base = (li * feat_rows + token_index) * feat_dim;
        for (0..dim) |i| out[base + i] = data[i];
    } else {
        const base = token_index * feat_dim;
        for (0..dim) |i| out[base + i] += data[i];
        if (feat_counts) |cnt| cnt[token_index] += 1;
    }
}

fn resetCaptureState(ctx: *c.Context) void {
    genny.invalidateCache(ctx);
    const s = ctx.state orelse return;
    for (s.conv_state) |maybe| {
        if (maybe) |buf| @memset(buf, 0.0);
    }
    for (s.ssm_state) |maybe| {
        if (maybe) |buf| @memset(buf, 0.0);
    }
    for (s.gdn_state) |maybe| {
        if (maybe) |buf| @memset(buf, 0.0);
    }
    for (s.gdn_conv_state) |maybe| {
        if (maybe) |buf| @memset(buf, 0.0);
    }
}

fn runFeatures(ctx: *c.Context, ids: []const i32, lo_in: i32, hi_in: i32, per_layer: bool, out: [*]f32, allocator: std.mem.Allocator) isize {
    return runFeaturesSite(ctx, ids, lo_in, hi_in, @backingInt(c.CaptureSite.res_ffn), per_layer, out, allocator);
}

fn runFeaturesSite(ctx: *c.Context, ids: []const i32, lo_in: i32, hi_in: i32, site: u32, per_layer: bool, out: [*]f32, allocator: std.mem.Allocator) isize {
    const s = ctx.state orelse return -1;
    const n = ids.len;
    if (n == 0) return 0;
    const dim = s.dim;
    const n_layers: i32 = @intCast(s.n_layers);
    var lo = lo_in;
    var hi = hi_in;
    if (lo < 0) lo = 0;
    if (hi < 0 or hi >= n_layers) hi = n_layers - 1;
    if (lo > hi) return -1;

    var counts: ?[]u32 = null;
    if (!per_layer) {
        @memset(out[0 .. n * dim], 0.0);
        counts = c.heap.alloc(u32, n) catch return -1;
        @memset(counts.?, 0);
    }
    defer {
        if (counts) |cc| c.heap.free(cc);
    }

    feat_out = out;
    feat_dim = dim;
    feat_rows = n;
    feat_lo = lo;
    feat_hi = hi;
    feat_per_layer = per_layer;
    feat_counts = if (counts) |cc| cc.ptr else null;
    feat_site = site;
    c.setCapture(featureCapture, @as(u64, 1) << @intCast(site));
    c.setCaptureStop(hi);
    defer {
        c.setCapture(null, 0);
        c.setCaptureStop(-1);
        feat_out = null;
        feat_counts = null;
        feat_site = @backingInt(c.CaptureSite.res_ffn);
    }

    var offset: usize = 0;
    while (offset < n) {
        const chunk = @min(c.PREFILL_BATCH_SIZE, n - offset);
        tfm.transformerPrefill(ctx, ids, offset, chunk, allocator);
        offset += chunk;
    }

    if (counts) |cc| {
        for (0..n) |t| {
            if (cc[t] == 0) continue;
            const inv = 1.0 / @as(f32, @floatFromInt(cc[t]));
            for (0..dim) |i| out[t * dim + i] *= inv;
        }
    }
    return @intCast(dim);
}

pub export fn model_features(handle: ?*Model, tokens: [*]const i32, n_tokens: usize, layer_lo: i32, layer_hi: i32, per_layer: u32, out: [*]f32) isize {
    const model = handle orelse return -1;
    const ctx = &model.ctx;
    resetCaptureState(ctx);
    defer resetCaptureState(ctx);
    return runFeatures(ctx, tokens[0..n_tokens], layer_lo, layer_hi, per_layer != 0, out, model.arena.allocator());
}

pub export fn model_features_site(handle: ?*Model, tokens: [*]const i32, n_tokens: usize, site: u32, layer_lo: i32, layer_hi: i32, per_layer: u32, out: [*]f32) isize {
    const model = handle orelse return -1;
    const ctx = &model.ctx;
    resetCaptureState(ctx);
    defer resetCaptureState(ctx);
    return runFeaturesSite(ctx, tokens[0..n_tokens], layer_lo, layer_hi, site, per_layer != 0, out, model.arena.allocator());
}

pub export fn model_tokenize(handle: ?*Model, text: [*:0]const u8, out_ids: [*]i32, cap: usize) isize {
    const model = handle orelse return -1;
    var scratch = std.heap.ArenaAllocator.init(c.heap);
    defer scratch.deinit();
    const ids = genny.encodeText(&model.ctx, std.mem.sliceTo(text, 0), scratch.allocator()) catch return -1;
    const n = @min(ids.len, cap);
    for (0..n) |i| out_ids[i] = ids[i];
    return @intCast(ids.len);
}

/// Check the actual generation template, including system text and delimiters,
/// before starting a bounded request. Caller must exclusively own the handle.
pub fn model_chat_fits(handle: ?*Model, messages: []const c.ChatMessageC, system: []const u8, output_tokens: usize) !bool {
    const model = handle orelse return error.NoModel;
    var scratch = std.heap.ArenaAllocator.init(c.heap);
    defer scratch.deinit();
    const a = scratch.allocator();
    const chat = try a.alloc(c.ChatMessage, messages.len);
    for (messages, chat) |msg, *dest| dest.* = .{ .role = std.mem.span(msg.role), .content = std.mem.span(msg.content) };
    const ctx = &model.ctx;
    const previous_system = ctx.system_prompt;
    const previous_tools = ctx.tools_json;
    ctx.system_prompt = system;
    ctx.tools_json = "";
    defer {
        ctx.system_prompt = previous_system;
        ctx.tools_json = previous_tools;
    }
    const ids = try genny.encodePrompt(ctx, chat, a);
    return ids.len <= build_opts.contextSize and output_tokens <= build_opts.contextSize - ids.len;
}

pub export fn model_embed(handle: ?*Model, text: [*:0]const u8, layer_lo: i32, layer_hi: i32, pooling: u32, out: [*]f32) isize {
    const model = handle orelse return -1;
    const ctx = &model.ctx;
    var scratch = std.heap.ArenaAllocator.init(c.heap);
    defer scratch.deinit();
    const ids = genny.encodeText(ctx, std.mem.sliceTo(text, 0), scratch.allocator()) catch return -1;
    if (ids.len == 0) return -1;
    const s = ctx.state orelse return -1;
    const dim = s.dim;
    const n = ids.len;
    const tmp = c.heap.alloc(f32, n * dim) catch return -1;
    defer c.heap.free(tmp);

    resetCaptureState(ctx);
    defer resetCaptureState(ctx);
    const r = runFeatures(ctx, ids, layer_lo, layer_hi, false, tmp.ptr, model.arena.allocator());
    if (r < 0) return r;

    switch (pooling) {
        0 => {
            @memset(out[0..dim], 0.0);
            for (0..n) |t| {
                for (0..dim) |i| out[i] += tmp[t * dim + i];
            }
            const inv = 1.0 / @as(f32, @floatFromInt(n));
            for (0..dim) |i| out[i] *= inv;
        },
        1 => @memcpy(out[0..dim], tmp[(n - 1) * dim ..][0..dim]),
        2 => {
            @memcpy(out[0..dim], tmp[0..dim]);
            for (1..n) |t| {
                for (0..dim) |i| out[i] = @max(out[i], tmp[t * dim + i]);
            }
        },
        else => return -1,
    }

    var ss: f32 = 0.0;
    for (out[0..dim]) |v| ss += v * v;
    if (ss > 0.0) {
        const inv = 1.0 / @sqrt(ss);
        for (out[0..dim]) |*v| v.* *= inv;
    }
    return @intCast(dim);
}

pub export fn model_n_layers(handle: ?*Model) usize {
    const model = handle orelse return 0;
    const s = model.ctx.state orelse return 0;
    return s.n_layers;
}

pub export fn model_decision_score(handle: ?*Model, prompt: [*:0]const u8, n_options: usize, temperature: f32, out_probs: [*]f32) i32 {
    const model = handle orelse return -1;
    if (n_options == 0) return 0;
    dec.score(&model.ctx, std.mem.sliceTo(prompt, 0), n_options, temperature, out_probs[0..n_options]) catch return -2;
    return @intCast(n_options);
}

/// Host experiments use the real GLiDE formatter rather than duplicating its
/// whitespace, chat delimiters, or option labels in a dataset script.
pub fn model_glide_prompt(allocator: std.mem.Allocator, request_json: []const u8) ![]u8 {
    var req = try dec.parseRequest(request_json);
    defer req.deinit();
    if (req.questions.len != 1) return error.SingleQuestionOnly;
    const q = &req.questions[0];
    return dec.glidePrompt(allocator, req.state, q, q.pairs.len);
}

pub export fn model_name(handle: ?*Model) [*]const u8 {
    const model = handle orelse return "";
    const cfg = model.ctx.config orelse return "";
    return cfg.model_name.ptr;
}

pub export fn model_name_len(handle: ?*Model) usize {
    const model = handle orelse return 0;
    const cfg = model.ctx.config orelse return 0;
    return cfg.model_name.len;
}

pub export fn model_is_decision(handle: ?*Model) bool {
    const model = handle orelse return false;
    const cfg = model.ctx.config orelse return false;
    return cfg.is_decision;
}

pub export fn model_decision(handle: ?*Model, request_json: [*:0]const u8, out_probs: [*]f32, out_cap: usize) i32 {
    const model = handle orelse return -1;
    if (out_cap == 0) return 0;
    var req = dec.parseRequest(std.mem.sliceTo(request_json, 0)) catch |e| return dec.parseErrorCode(e);
    defer req.deinit();
    if (model.ctx.n_threads == 0) model.ctx.n_threads = stream.allThreads();
    const n = dec.runRequest(&model.ctx, &req, 1.0, out_probs[0..out_cap]) catch |e| return dec.runErrorCode(e);
    return @intCast(n);
}

/// Capture residuals during the actual decision API's prefill. Comparing a
/// readout from these residuals with the returned probabilities avoids a
/// second, independently rounded forward pass in host parity checks.
pub fn model_decision_capture(handle: ?*Model, request_json: [*:0]const u8, out_probs: [*]f32, out_cap: usize, mask: u64, cb: c.CaptureFn) i32 {
    c.setCapture(cb, mask);
    defer c.setCapture(null, 0);
    return model_decision(handle, request_json, out_probs, out_cap);
}

/// Fetch an appended/overridden blob by name (see accelerator.loadNamed). xman
/// ships its command database as the `cmds` blob and reads it through here.
pub export fn model_blob(name: [*:0]const u8, out_len: *usize) ?[*]const u8 {
    const blob = stream.loadNamed(std.mem.sliceTo(name, 0)) orelse return null;
    out_len.* = blob.len;
    return blob.ptr;
}

pub const QuestionResult = struct {
    name: []const u8,
    keys: []const []const u8,
    probs: []const f32,
    choice: []const u8,
};

pub fn runDecide(handle: ?*Model, request_json: []const u8, allocator: std.mem.Allocator) ![]QuestionResult {
    const model = handle orelse return error.NoModel;
    var req = try dec.parseRequest(request_json);
    defer req.deinit();
    if (model.ctx.n_threads == 0) model.ctx.n_threads = stream.allThreads();
    const results = try allocator.alloc(QuestionResult, req.questions.len);
    for (req.questions, 0..) |*q, i| {
        const keys = try allocator.alloc([]const u8, q.pairs.len);
        for (q.pairs, 0..) |p, j| keys[j] = try allocator.dupe(u8, p.key);
        const probs = try allocator.alloc(f32, q.pairs.len);
        _ = try dec.runQuestion(&model.ctx, req.state, q, 1.0, probs);
        var best: usize = 0;
        for (probs, 0..) |v, k| {
            if (v > probs[best]) best = k;
        }
        results[i] = .{
            .name = try allocator.dupe(u8, q.name),
            .keys = keys,
            .probs = probs,
            .choice = keys[best],
        };
    }
    return results;
}

pub export fn agents_kernel_selfcheck() i32 {
    return mats.kernelSelfcheck();
}

pub export fn model_dim(handle: ?*Model) usize {
    const model = handle orelse return 0;
    const s = model.ctx.state orelse return 0;
    return s.dim;
}

pub export fn model_load_nanoseconds(handle: ?*Model) u64 {
    const model = handle orelse return 0;
    return model.load_ns;
}

pub export fn last_load_nanoseconds() u64 {
    return last_load_ns;
}

pub export fn last_ttft_nanoseconds() u64 {
    return last_ttft_ns;
}

pub export fn last_generation_nanoseconds() u64 {
    return last_generation_ns;
}

pub export fn last_generated_tokens() usize {
    return last_generated;
}

pub export fn last_prompt_tokens() usize {
    return last_prompt;
}

pub export fn stream_start(
    messages: [*]const c.ChatMessageC,
    num_messages: usize,
    system_prompt: [*:0]const u8,
    max_tokens: i32,
    temperature: f64,
    top_p: f64,
    top_k: i32,
    context_size: usize,
) ?*Session {
    _ = context_size;
    return stream.start(messages, num_messages, system_prompt, modelData(), max_tokens, temperature, top_p, top_k);
}

pub export fn stream_start_model(
    model: ?*Model,
    messages: [*]const c.ChatMessageC,
    num_messages: usize,
    system_prompt: [*:0]const u8,
    max_tokens: i32,
    temperature: f64,
    top_p: f64,
    top_k: i32,
) ?*Session {
    const loaded = model orelse return null;
    if (builtin.single_threaded) return null;
    return stream.startModel(&loaded.ctx, loaded.arena.allocator(), messages, num_messages, system_prompt, modelData(), max_tokens, temperature, top_p, top_k);
}

pub export fn stream_start_model_ex(
    model: ?*Model,
    messages: [*]const c.ChatMessageC,
    num_messages: usize,
    system_prompt: [*:0]const u8,
    tools_json: [*:0]const u8,
    max_tokens: i32,
    temperature: f64,
    top_p: f64,
    top_k: i32,
) ?*Session {
    const loaded = model orelse return null;
    if (builtin.single_threaded) return null;
    return stream.startModelEx(&loaded.ctx, loaded.arena.allocator(), messages, num_messages, system_prompt, std.mem.sliceTo(tools_json, 0), modelData(), max_tokens, temperature, top_p, top_k);
}

pub export fn stream_tool_calls(handle: ?*Session) ?[*:0]u8 {
    const calls = stream.toolCalls(handle) orelse return null;
    const out = c.heap.allocSentinel(u8, calls.len, 0) catch return null;
    @memcpy(out, calls);
    return out.ptr;
}

pub export fn stream_poll(handle: ?*Session, out: [*]u8, cap: usize) isize {
    return stream.poll(handle, out, cap);
}

pub export fn stream_free(handle: ?*Session) void {
    stream.free(handle);
}

pub export fn stream_generated_tokens(handle: ?*Session) usize {
    return stream.generatedTokens(handle);
}

pub export fn stream_prompt_tokens(handle: ?*Session) usize {
    return stream.promptTokens(handle);
}

pub export fn stream_prefill_tokens(handle: ?*Session) usize {
    return stream.prefillTokens(handle);
}

pub export fn stream_ttft_nanoseconds(handle: ?*Session) u64 {
    return stream.ttftNs(handle);
}

pub export fn stream_generation_nanoseconds(handle: ?*Session) u64 {
    return stream.generationNs(handle);
}

pub export fn stream_hit_length_limit(handle: ?*Session) bool {
    return stream.hitLengthLimit(handle);
}

//MARK: - cyclops (Falcon-Perception camera detection)

pub const Box = falcon.Box;

pub export fn cyclops_is_model(handle: ?*Model) bool {
    const model = handle orelse return false;
    return falcon.isFalcon(&model.ctx);
}

/// Cap the longer side of the detector input (image-token / speed trade-off).
pub export fn cyclops_set_max_dim(dim: usize) void {
    falcon.setMaxDim(dim);
}

pub export fn cyclops_detect(
    handle: ?*Model,
    rgb: [*]const u8,
    width: usize,
    height: usize,
    query: [*:0]const u8,
    out: [*]falcon.Box,
    capacity: usize,
    max_new: usize,
) isize {
    const model = handle orelse return -1;
    if (capacity == 0) return 0;
    var scratch = std.heap.ArenaAllocator.init(c.heap);
    defer scratch.deinit();
    const a = scratch.allocator();
    const q = std.mem.sliceTo(query, 0);
    const text = std.fmt.allocPrint(a, "Segment these expressions in the image:<|start_of_query|>{s}<|REF_SEG|>", .{q}) catch return -2;
    const ids = genny.encodeText(&model.ctx, text, a) catch return -3;
    const n = falcon.detect(&model.ctx, rgb[0 .. width * height * 3], width, height, ids, out[0..capacity], capacity, max_new) catch return -4;
    return @intCast(n);
}
