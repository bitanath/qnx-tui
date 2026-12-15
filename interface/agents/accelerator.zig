const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");
const genny = @import("genny.zig");

const Allocator = std.mem.Allocator;

//MARK: - Accelerator / worker dispatch

pub fn init(n_threads: usize) void {
    _ = global(n_threads);
}

pub fn shards() usize {
    const p = global(0) orelse return 1;
    return p.shards();
}

var g_scratch: []f32 = &.{};

pub fn workerScratch(cols: usize) ?[]f32 {
    const needed = shards() * 4 * cols;
    if (g_scratch.len >= needed) return g_scratch;
    if (g_scratch.len > 0) c.heap.free(g_scratch);
    g_scratch = c.heap.alloc(f32, needed) catch {
        g_scratch = &.{};
        return null;
    };
    return g_scratch;
}

var g_shared: []f32 = &.{};

pub fn sharedScratch(count: usize) ?[]f32 {
    if (g_shared.len >= count) return g_shared[0..count];
    if (g_shared.len > 0) c.heap.free(g_shared);
    g_shared = c.heap.alloc(f32, count) catch {
        g_shared = &.{};
        return null;
    };
    return g_shared[0..count];
}

pub fn run(comptime T: type, rows: usize, comptime func: fn (*T, usize, usize, usize) void, arg: *T) bool {
    const p = global(0) orelse return false;
    p.parallelForTyped(T, rows, func, arg);
    return true;
}

//MARK: - Streaming decode sessions so that we can still stream

const SpinLock = struct {
    locked: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),

    fn lock(self: *SpinLock) void {
        while (self.locked.cmpxchgStrong(false, true, .acquire, .monotonic) != null) std.atomic.spinLoopHint();
    }

    fn unlock(self: *SpinLock) void {
        self.locked.store(false, .release);
    }
};

pub const Session = struct {
    thread: std.Thread,
    mutex: SpinLock = .{},
    arena: std.heap.ArenaAllocator,
    buffer: std.array_list.AlignedManaged(u8, null),
    read_offset: usize = 0,
    done: bool = false,
    failed: bool = false,
    cancel: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),
    generated: usize = 0,
    generated_live: std.atomic.Value(usize) = std.atomic.Value(usize).init(0),
    hit_length_limit: bool = false,
    start_ns: u64 = 0,
    end_ns: u64 = 0,
    messages: []c.ChatMessage = &.{},
    system: []const u8 = "",
    tools_json: []const u8 = "",
    model_data: []const u8 = &.{},
    max_tokens: i32 = 0,
    temperature: f64 = 0,
    top_p: f64 = 0,
    top_k: i32 = 0,
    context: c.Context = .{},
    model_context: ?*c.Context = null,
    model_allocator: ?std.mem.Allocator = null,

    fn push(self: *Session, bytes: []const u8) void {
        self.mutex.lock();
        defer self.mutex.unlock();
        self.buffer.appendSlice(bytes) catch {
            self.failed = true;
        };
    }
};

var active: std.atomic.Value(usize) = std.atomic.Value(usize).init(0);

fn render(token: []const u8) void {
    const address = active.load(.acquire);
    if (address == 0) return;
    const session: *Session = @ptrFromInt(address);
    session.push(token);
}

fn updateGenerated(count: usize) void {
    const address = active.load(.acquire);
    if (address == 0) return;
    const session: *Session = @ptrFromInt(address);
    session.generated_live.store(count, .release);
}

fn sessionRun(session: *Session) void {
    defer {
        session.mutex.lock();
        session.done = true;
        session.mutex.unlock();
        _ = active.cmpxchgStrong(@intFromPtr(session), 0, .release, .monotonic);
    }

    const context = session.model_context orelse &session.context;
    const allocator = session.model_allocator orelse session.arena.allocator();
    if (session.model_context == null) {
        _ = genny.conversation(context, .{
            .type = "load",
            .system_prompt = session.system,
            .max_tokens = session.max_tokens,
            .context_size = 32768,
            .temperature = session.temperature,
            .top_p = session.top_p,
            .top_k = session.top_k,
        }, session.model_data, null, null, allocator) catch {
            session.mutex.lock();
            session.failed = true;
            session.mutex.unlock();
            return;
        };
    }

    if (session.max_tokens > 0) context.max_tokens = session.max_tokens;
    context.temperature = session.temperature;
    if (session.top_p != 0.0) context.top_p = session.top_p;
    if (session.top_k > 0) context.top_k = session.top_k;

    genny.resetSession(context);
    session.start_ns = c.nowNs();
    _ = genny.conversation(context, .{
        .type = "generate",
        .chat_history = session.messages,
        .cb_render = render,
        .cb_token_count = updateGenerated,
        .tools_json = session.tools_json,
    }, session.model_data, null, &session.cancel, allocator) catch {
        session.mutex.lock();
        session.failed = true;
        session.mutex.unlock();
        return;
    };
    session.mutex.lock();
    session.end_ns = c.nowNs();
    session.generated = context.generated_tokens;
    session.generated_live.store(context.generated_tokens, .release);
    session.hit_length_limit = context.hit_length_limit;
    session.mutex.unlock();
}

fn startInner(
    messages: [*]const c.ChatMessageC,
    num_messages: usize,
    system_prompt: [*:0]const u8,
    tools_json: []const u8,
    model_data: []const u8,
    max_tokens: i32,
    temperature: f64,
    top_p: f64,
    top_k: i32,
    model_context: ?*c.Context,
    model_allocator: ?std.mem.Allocator,
) ?*Session {
    const allocator = std.heap.c_allocator;
    const session = allocator.create(Session) catch return null;

    session.* = .{
        .thread = undefined,
        .arena = std.heap.ArenaAllocator.init(std.heap.c_allocator),
        .buffer = std.array_list.AlignedManaged(u8, null).init(std.heap.c_allocator),
        .model_data = model_data,
        .max_tokens = max_tokens,
        .temperature = temperature,
        .top_p = top_p,
        .top_k = top_k,
        .model_context = model_context,
        .model_allocator = model_allocator,
    };

    errdefer {
        session.buffer.deinit();
        session.arena.deinit();
        allocator.destroy(session);
    }

    const arena = session.arena.allocator();
    session.system = arena.dupe(u8, std.mem.sliceTo(system_prompt, 0)) catch return null;
    session.tools_json = if (tools_json.len > 0) arena.dupe(u8, tools_json) catch return null else "";
    session.messages = arena.alloc(c.ChatMessage, num_messages) catch return null;
    for (0..num_messages) |i| {
        session.messages[i] = .{
            .role = arena.dupe(u8, std.mem.sliceTo(messages[i].role, 0)) catch return null,
            .content = arena.dupe(u8, std.mem.sliceTo(messages[i].content, 0)) catch return null,
        };
    }
    if (active.cmpxchgStrong(0, @intFromPtr(session), .acquire, .monotonic) != null) return null;
    session.thread = std.Thread.spawn(.{ .stack_size = QNX_STACK }, sessionRun, .{session}) catch {
        _ = active.cmpxchgStrong(@intFromPtr(session), 0, .release, .monotonic);
        return null;
    };
    return session;
}

pub fn start(messages: [*]const c.ChatMessageC, num_messages: usize, system_prompt: [*:0]const u8, model_data: []const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) ?*Session {
    return startInner(messages, num_messages, system_prompt, "", model_data, max_tokens, temperature, top_p, top_k, null, null);
}

pub fn startModel(context: *c.Context, allocator: std.mem.Allocator, messages: [*]const c.ChatMessageC, num_messages: usize, system_prompt: [*:0]const u8, model_data: []const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) ?*Session {
    return startInner(messages, num_messages, system_prompt, "", model_data, max_tokens, temperature, top_p, top_k, context, allocator);
}

pub fn startModelEx(context: *c.Context, allocator: std.mem.Allocator, messages: [*]const c.ChatMessageC, num_messages: usize, system_prompt: [*:0]const u8, tools_json: []const u8, model_data: []const u8, max_tokens: i32, temperature: f64, top_p: f64, top_k: i32) ?*Session {
    return startInner(messages, num_messages, system_prompt, tools_json, model_data, max_tokens, temperature, top_p, top_k, context, allocator);
}

pub fn toolCalls(handle: ?*Session) ?[]const u8 {
    const session = handle orelse return null;
    const context = session.model_context orelse &session.context;
    return context.tool_calls_json;
}

pub fn poll(handle: ?*Session, out: [*]u8, capacity: usize) isize {
    const session = handle orelse return -2;
    session.mutex.lock();
    defer session.mutex.unlock();
    if (session.failed) return -2;
    const available = session.buffer.items.len - session.read_offset;
    if (available == 0) return if (session.done) -1 else 0;
    const count = @min(available, capacity);
    @memcpy(out[0..count], session.buffer.items[session.read_offset..][0..count]);
    session.read_offset += count;
    return @intCast(count);
}

pub fn generatedTokens(handle: ?*Session) usize {
    const session = handle orelse return 0;
    session.mutex.lock();
    defer session.mutex.unlock();
    return @max(session.generated, session.generated_live.load(.acquire));
}

pub fn promptTokens(handle: ?*Session) usize {
    const session = handle orelse return 0;
    const context = session.model_context orelse &session.context;
    return context.prompt_tokens;
}

pub fn prefillTokens(handle: ?*Session) usize {
    const session = handle orelse return 0;
    const context = session.model_context orelse &session.context;
    return context.prompt_prefilled;
}

pub fn ttftNs(handle: ?*Session) u64 {
    const session = handle orelse return 0;
    const context = session.model_context orelse &session.context;
    if (session.start_ns == 0 or context.first_token_ns == 0) return 0;
    return context.first_token_ns -| session.start_ns; //HACK do not count auto generated  thinking etc to understate TTFT
}

pub fn generationNs(handle: ?*Session) u64 {
    const session = handle orelse return 0;
    session.mutex.lock();
    defer session.mutex.unlock();
    if (session.start_ns == 0 or session.end_ns == 0) return 0;
    return session.end_ns -| session.start_ns;
}

pub fn hitLengthLimit(handle: ?*Session) bool {
    const session = handle orelse return false;
    session.mutex.lock();
    defer session.mutex.unlock();
    return session.hit_length_limit;
}

pub fn free(handle: ?*Session) void {
    const session = handle orelse return;
    session.cancel.store(true, .release);
    session.thread.join();
    session.buffer.deinit();
    session.arena.deinit();
    std.heap.c_allocator.destroy(session);
}

const QNX_STACK: usize = 32 * 1024 * 1024;

// XXX QNX has no <sys/sysctl.h> `sysctlbyname`, which is what Zig's PosixThreadImpl falls back to for an unknown OS — so std.Thread.getCpuCount() errors there and any `catch 4` silently halves the pool on an 8-core target. Ask sysconf instead.
const _SC_NPROCESSORS_ONLN: c_int = 91; // QNX <confname.h>
extern "c" fn sysconf(name: c_int) c_long;

fn cpuCount() usize {
    if (builtin.os.tag == .other) {
        const rc = sysconf(_SC_NPROCESSORS_ONLN);
        if (rc > 0) return @intCast(rc);
    }
    return std.Thread.getCpuCount() catch 4;
}

pub fn perfCores() usize {
    return cpuCount();
}

pub fn allThreads() usize {
    return cpuCount();
}

pub fn defaultThreads() usize {
    if (std.c.getenv("QNX_AGENT_THREADS")) |s| {
        const n = std.fmt.parseInt(usize, std.mem.span(s), 10) catch 0;
        if (n > 0) return n;
    }
    return allThreads();
}

pub const TaskFn = *const fn (arg: *anyopaque, worker: usize, start: usize, end: usize) void;

pub const Pool = struct {
    threads: []std.Thread = &.{},
    n_workers: usize = 0,
    total_shards: usize = 1,
    active: std.atomic.Value(usize) = .init(0),
    cur_active: std.atomic.Value(usize) = .init(1),

    setup: std.atomic.Mutex = .unlocked,
    round: std.atomic.Value(u32) = .init(0),
    pending: std.atomic.Value(usize) = .init(0),
    shutdown: std.atomic.Value(bool) = .init(false),

    fn_ptr: ?TaskFn = null,
    arg: *anyopaque = undefined,
    count: usize = 0,

    pub fn init(allocator: Allocator, n_threads: usize) !*Pool {
        const self = try allocator.create(Pool);
        var workers: usize = 0;
        if (!builtin.single_threaded) {
            workers = if (n_threads == 0) defaultThreads() else n_threads;
            if (workers > 64) workers = 64;
            if (workers > 0) workers -= 1;
        }
        self.* = .{ .n_workers = workers, .total_shards = workers + 1 };
        if (!builtin.single_threaded) {
            if (workers > 0) {
                self.threads = try allocator.alloc(std.Thread, workers);
                errdefer allocator.free(self.threads);
                for (0..workers) |i| {
                    self.threads[i] = try std.Thread.spawn(.{ .stack_size = QNX_STACK }, workerMain, .{ self, i });
                }
            }
        }
        return self;
    }

    pub fn shards(self: *const Pool) usize {
        return self.total_shards;
    }

    pub fn activeShards(self: *const Pool) usize {
        if (instr) {
            const forced = g_debug_shards;
            if (forced != 0) return @min(forced, self.total_shards);
        }
        const a = self.active.load(.acquire);
        if (a == 0 or a > self.total_shards) return self.total_shards;
        return a;
    }

    pub fn parallelFor(self: *Pool, count: usize, fn_ptr: TaskFn, arg: *anyopaque) void {
        if (count == 0) return;
        if (self.n_workers == 0) {
            fn_ptr(arg, 0, 0, count);
            return;
        }

        const A = self.activeShards();

        while (!self.setup.tryLock()) std.atomic.spinLoopHint();
        self.fn_ptr = fn_ptr;
        self.arg = arg;
        self.count = count;
        self.cur_active.store(A, .release);
        self.pending.store(A - 1, .release);
        self.round.store(self.round.load(.monotonic) + 1, .release);
        self.setup.unlock();

        const cidx = A - 1;
        fn_ptr(arg, cidx, (count * cidx) / A, (count * (cidx + 1)) / A);

        var spins: u32 = 0;
        while (self.pending.load(.acquire) != 0) {
            spins += 1;
            if (spins < 8192) {
                std.atomic.spinLoopHint();
            } else {
                std.Thread.yield() catch {};
            }
        }
    }

    pub fn parallelForTyped(self: *Pool, comptime T: type, count: usize, comptime func: fn (*T, usize, usize, usize) void, arg: *T) void {
        const Tramp = struct {
            fn call(a: *anyopaque, w: usize, s: usize, e: usize) void {
                func(@ptrCast(@alignCast(a)), w, s, e);
            }
        };
        self.parallelFor(count, Tramp.call, @ptrCast(arg));
    }

    fn workerMain(self: *Pool, idx: usize) void {
        var seen: u32 = 0;
        while (true) {
            // Spin briefly before yielding: a bare `yield()` (swtch_pri) here makes the
            // workers syscall-stall between rounds, so a parallelFor that follows a short
            // serial section pays a wake-up latency on every dispatch.
            var spins: u32 = 0;
            while (self.round.load(.acquire) == seen) {
                if (self.shutdown.load(.acquire)) return;
                spins += 1;
                if (spins < 8192) {
                    std.atomic.spinLoopHint();
                } else {
                    std.Thread.yield() catch {};
                }
            }

            seen = self.round.load(.acquire);
            const A = self.cur_active.load(.acquire);
            if (idx >= A - 1) {
                while (idx >= self.activeShards() - 1) {
                    if (self.shutdown.load(.acquire)) return;
                    var ts = std.c.timespec{ .sec = 0, .nsec = 1_000_000 };
                    _ = std.c.nanosleep(&ts, null);
                }
                continue;
            }
            const fn_ptr = self.fn_ptr.?;
            const arg = self.arg;
            const count = self.count;
            fn_ptr(arg, idx, (count * idx) / A, (count * (idx + 1)) / A);
            _ = self.pending.fetchSub(1, .release);
        }
    }
};

var g_pool: ?*Pool = null; //TODO: singletons here
var g_pool_lock: std.atomic.Mutex = .unlocked;

// XXX DEBUG ONLY (compiled out unless -Ddebug): force the active shard count for bandwidth diagnostics (0 = normal policy). The export stays in the ABI regardless.
const instr = c.debug;
pub var g_debug_shards: usize = 0;
pub export fn debug_set_shards(n: usize) void {
    if (instr) g_debug_shards = n;
}

pub fn global(n_threads: usize) ?*Pool {
    if (g_pool) |p| return p;
    while (!g_pool_lock.tryLock()) std.atomic.spinLoopHint();
    defer g_pool_lock.unlock();
    if (g_pool) |p| return p;
    g_pool = Pool.init(std.heap.c_allocator, n_threads) catch null;
    return g_pool; //TODO: return the shared singleton
}

// FIXME: Per-phase worker count: prefill uses every core, decode caps to the P-cores
pub fn setPhase(prefill: bool) void {
    const p = global(0) orelse return;
    p.active.store(if (prefill) 0 else perfCores(), .release);
}

//MARK: - RNG std::mt19937 (Mersenne Twister) + libstdc++ generate_canonical<double, 53>. Needed so agents dist sampling reproduces llama.cpp temp > 0.
pub const Mt19937 = struct {
    mt: [624]u32 = @splat(0),
    idx: usize = 624,

    pub fn init(seed: u32) Mt19937 {
        var self = Mt19937{};
        self.mt[0] = seed;
        var i: usize = 1;
        while (i < 624) : (i += 1) {
            const prev = self.mt[i - 1];
            self.mt[i] = 1812433253 *% (prev ^ (prev >> 30)) +% @as(u32, @intCast(i));
        }
        self.idx = 624;
        return self;
    }

    fn twist(self: *Mt19937) void {
        const N = 624;
        const M = 397;
        const MATRIX_A: u32 = 0x9908b0df;
        const UPPER: u32 = 0x80000000;
        const LOWER: u32 = 0x7fffffff;
        var kk: usize = 0;
        while (kk < N - M) : (kk += 1) {
            const y = (self.mt[kk] & UPPER) | (self.mt[kk + 1] & LOWER);
            self.mt[kk] = self.mt[kk + M] ^ (y >> 1) ^ (if (y & 1 != 0) MATRIX_A else 0);
        }
        while (kk < N - 1) : (kk += 1) {
            const y = (self.mt[kk] & UPPER) | (self.mt[kk + 1] & LOWER);
            self.mt[kk] = self.mt[kk - (N - M)] ^ (y >> 1) ^ (if (y & 1 != 0) MATRIX_A else 0);
        }
        const y = (self.mt[N - 1] & UPPER) | (self.mt[0] & LOWER);
        self.mt[N - 1] = self.mt[M - 1] ^ (y >> 1) ^ (if (y & 1 != 0) MATRIX_A else 0);
        self.idx = 0;
    }

    pub fn nextU32(self: *Mt19937) u32 {
        if (self.idx >= 624) self.twist();
        var y = self.mt[self.idx];
        self.idx += 1;
        y ^= y >> 11;
        y ^= (y << 7) & 0x9d2c5680;
        y ^= (y << 15) & 0xefc60000;
        y ^= y >> 18;
        return y;
    }

    pub fn canonical(self: *Mt19937) f64 {
        const r0: f64 = @floatFromInt(self.nextU32());
        const r1: f64 = @floatFromInt(self.nextU32());
        return (r0 + r1 * 4294967296.0) / 18446744073709551616.0;
    }
};

pub const MAGIC = "ELTHBLOB";
pub const VERSION: u32 = 1;

pub const Trailer = extern struct {
    magic: [8]u8,
    version: u32,
    flags: u32,
    model_offset: u64,
    model_length: u64,
    map_length: u64,
    before_size: u64,
    digest: [32]u8,
};

comptime {
    std.debug.assert(@sizeOf(Trailer) == 80);
}

// FIXME new v2 trailer so one executable can carry several models (cyclops baking LLM for intent parsing + VLM for detect)
// Appended by scripts/build.sh's bake_multi; keep this layout in sync with it
pub const MAGIC2 = "ELTHBLB2";
pub const VERSION2: u32 = 2;
pub const NAME_MAX: usize = 16;
pub const MAX_MODELS: usize = 4;

pub const Entry = extern struct {
    name: [NAME_MAX]u8,
    offset: u64,
    length: u64,
};

pub const Trailer2 = extern struct {
    magic: [8]u8,
    version: u32,
    count: u32,
    entries: [MAX_MODELS]Entry,
    before_size: u64,
    digest: [32]u8,
};

comptime {
    std.debug.assert(@sizeOf(Entry) == 32);
    std.debug.assert(@sizeOf(Trailer2) == 184);
}

var g_cache_name = std.mem.zeroes([MAX_MODELS + 1]?[]const u8);
var g_cache_blob = std.mem.zeroes([MAX_MODELS + 1]?[]const u8);
var g_cache_n: usize = 0;

fn cacheGet(name: []const u8) ?[]const u8 {
    for (g_cache_name[0..g_cache_n], g_cache_blob[0..g_cache_n]) |maybe, blob| {
        if (maybe) |nn| {
            if (std.mem.eql(u8, nn, name)) return blob;
        }
    }
    return null;
}

fn cachePut(name: []const u8, blob: ?[]const u8) void {
    if (g_cache_n >= g_cache_name.len) return;
    g_cache_name[g_cache_n] = name;
    g_cache_blob[g_cache_n] = blob;
    g_cache_n += 1;
}

pub fn loadNamed(name: []const u8) ?[]const u8 {
    if (cacheGet(name)) |blob| return blob;
    const blob = fromEnvName(name) orelse fromHostNamed(name);
    cachePut(name, blob);
    return blob;
}

pub fn load() ?[]const u8 {
    return loadNamed("");
}

fn fromEnvName(name: []const u8) ?[]const u8 {
    var keybuf: [64]u8 = undefined;
    const pfx: []const u8 = if (name.len == 0) "QNX_AGENT_MODEL" else "QNX_AGENT_MODEL_";
    @memcpy(keybuf[0..pfx.len], pfx);
    var i: usize = pfx.len;
    if (name.len != 0) {
        for (name) |ch| {
            if (i >= keybuf.len - 1) break;
            keybuf[i] = std.ascii.toUpper(ch);
            i += 1;
        }
    }
    keybuf[i] = 0;
    const value = std.c.getenv(@ptrCast(&keybuf)) orelse return null;
    const path = std.mem.span(value);
    const fd = openReadOnly(path) orelse return null;
    defer _ = std.c.close(fd);
    const size = fileSize(fd) orelse return null;
    if (size == 0) return null;
    return mapRegion(fd, 0, size);
}

fn fromHostNamed(name: []const u8) ?[]const u8 {
    var path_buf: [4096]u8 = undefined;
    const path = selfPath(&path_buf) orelse return null;
    const fd = openReadOnly(path) orelse return null;
    defer _ = std.c.close(fd);

    const size = fileSize(fd) orelse return null;

    //FIXME v2: named table of appended blobs to support multi model witchery
    if (size >= @sizeOf(Trailer2)) {
        var t2: Trailer2 = undefined;
        if (preadExact(fd, std.mem.asBytes(&t2), size - @sizeOf(Trailer2))) {
            if (std.mem.eql(u8, &t2.magic, MAGIC2) and t2.version == VERSION2) {
                const count = @min(t2.count, MAX_MODELS);
                var pick: ?Entry = null;
                if (name.len == 0) {
                    if (count > 0) pick = t2.entries[0];
                } else {
                    for (t2.entries[0..count]) |ent| {
                        if (std.mem.eql(u8, std.mem.sliceTo(ent.name[0..], 0), name)) {
                            pick = ent;
                            break;
                        }
                    }
                }
                if (pick) |ent| {
                    if (ent.length != 0 and ent.offset + ent.length <= size)
                        return mapRegion(fd, ent.offset, ent.length);
                }
                return null;
            }
        }
    }

    //MARK: - v1: a single trailer at EOF (only meaningful for the default model).
    if (size < @sizeOf(Trailer)) return null;
    var trailer: Trailer = undefined;
    if (!preadExact(fd, std.mem.asBytes(&trailer), size - @sizeOf(Trailer))) return null;
    if (!std.mem.eql(u8, &trailer.magic, MAGIC)) return null;
    if (trailer.version != VERSION) return null;
    if (trailer.model_length == 0) return null;
    if (trailer.model_offset + trailer.model_length > size) return null;
    return mapRegion(fd, trailer.model_offset, trailer.model_length);
}

extern "c" fn posix_madvise(addr: [*]u8, length: usize, advice: c_int) c_int;
const POSIX_MADV_WILLNEED: c_int = 3; //NOTE QNX does <sys/mman.h>

//TODO Ask the kernel to fault the mapped blob in up front, so generation does not stall on page-ins later... as is best-effort disable with QNX_TUI_PREFAULT=0.
fn prefault(mapped: []const u8) void {
    if (std.c.getenv("QNX_TUI_PREFAULT")) |v| {
        if (v[0] == '0') return;
    }
    _ = posix_madvise(@constCast(mapped.ptr), mapped.len, POSIX_MADV_WILLNEED);
}

fn mapRegion(fd: std.posix.fd_t, offset: u64, length: u64) ?[]const u8 {
    if (offset % std.heap.page_size_min != 0) return null;
    const len: usize = @intCast(length);
    const mapped = std.posix.mmap(null, len, .{ .READ = true }, .{ .TYPE = .PRIVATE }, fd, offset) catch return null;
    prefault(mapped);
    return mapped;
}

fn openReadOnly(path: []const u8) ?std.posix.fd_t {
    var buffer: [4096]u8 = undefined;
    if (path.len + 1 > buffer.len) return null;
    @memcpy(buffer[0..path.len], path);
    buffer[path.len] = 0;
    return std.posix.openatZ(std.posix.AT.FDCWD, @ptrCast(&buffer), .{}, 0) catch null;
}

fn fileSize(fd: std.posix.fd_t) ?u64 {
    var stat: std.c.Stat = undefined;
    if (std.c.fstat(fd, &stat) != 0) return null;
    if (stat.size < 0) return null;
    return @intCast(stat.size);
}

fn preadExact(fd: std.posix.fd_t, buffer: []u8, offset: u64) bool {
    var done: usize = 0;
    while (done < buffer.len) {
        const n = std.c.pread(fd, buffer.ptr + done, buffer.len - done, @intCast(offset + done));
        if (n <= 0) return false;
        done += @intCast(n);
    }
    return true;
}

fn selfPath(buffer: []u8) ?[]const u8 {
    const fd = openReadOnly("/proc/self/exefile") orelse return null;
    defer _ = std.c.close(fd);
    const n = std.c.read(fd, buffer.ptr, buffer.len);
    if (n <= 0) return null;
    const bytes = buffer[0..@intCast(n)];
    const end = std.mem.indexOfScalar(u8, bytes, 0) orelse bytes.len;
    return if (end == 0) null else bytes[0..end];
}
