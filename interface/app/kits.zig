const std = @import("std");
const e = @import("agents");
const llms = @import("llms");
const terminal = @import("terminal");

//MARK: - QNX-native read primitives, shared by every app.
pub const tail = @import("qnx_tail");
pub const slog2 = @import("qnx_slog2");

var g_logger: slog2.Logger = .{};
var g_log_ready: bool = false;

/// Register this app's slog2 buffer set so its diagnostics are readable from
/// off-target with `slog2info` (in addition to stderr). Idempotent.
pub fn logInit(name: [*:0]const u8) void {
    if (g_log_ready) return;
    g_log_ready = g_logger.register(name, 4);
}

/// Structured slog2 log; a no-op until `logInit` succeeds.
pub fn log(severity: u8, comptime fmt: []const u8, args: anytype) void {
    g_logger.log(severity, fmt, args);
}

pub fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
pub fn err(m: []const u8) void {
    _ = std.c.write(2, m.ptr, m.len);
}
pub fn note(comptime fmt: []const u8, args: anytype) void {
    var buf: [4096]u8 = undefined;
    const s = std.fmt.bufPrint(&buf, fmt, args) catch return;
    err(s);
    g_logger.log(slog2.Severity.err, "{s}", .{s});
}

pub var debug: bool = false;

/// Diagnostics — only written when the app was started with --debug.
pub fn dbg(comptime fmt: []const u8, args: anytype) void {
    if (debug) note(fmt, args);
}

const CTimespec = extern struct { sec: i64, nsec: i64 };
extern "c" fn nanosleep(rqtp: *const CTimespec, rmtp: ?*CTimespec) c_int;

fn sleepMs(ms: u64) void {
    const req = CTimespec{ .sec = @intCast(ms / 1000), .nsec = @intCast((ms % 1000) * 1_000_000) };
    _ = nanosleep(&req, null);
}

/// A tiny stderr spinner for blocking work (e.g. model load). It only runs when
/// stderr is a terminal, and `stop()` erases its line, so pipelines stay clean.
pub const Spinner = struct {
    thread: ?std.Thread = null,
    stop_flag: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),

    // ASCII only: the terminal (st) renders with DejaVuSansMono, which has no
    // Braille block, so Braille frames come out as missing-glyph boxes.
    const frames = [_][]const u8{ "|", "/", "-", "\\" };

    fn run(self: *Spinner) void {
        var i: usize = 0;
        while (!self.stop_flag.load(.acquire)) {
            var buf: [8]u8 = undefined;
            const s = std.fmt.bufPrint(&buf, "\r{s}", .{frames[i % frames.len]}) catch buf[0..0];
            err(s);
            i += 1;
            sleepMs(80);
        }
    }

    pub fn start(self: *Spinner) void {
        if (!terminal.isTty(2)) return;
        self.thread = std.Thread.spawn(.{}, run, .{self}) catch null;
    }

    /// Stops the spinner and clears its line. Safe to call even if it never started.
    pub fn stop(self: *Spinner) void {
        const t = self.thread orelse return;
        self.stop_flag.store(true, .release);
        t.join();
        self.thread = null;
        err("\r\x1b[2K");
    }
};

/// Writes a one-shot rendered frame and restores the terminal state the frame
/// renderer changed: it hides the cursor, and the one-shot path has no teardown
/// to show it again, so we do it here (plus reset SGR).
pub fn outFrame(m: []const u8) void {
    out(m);
    out("\x1b[?25h\x1b[0m");
}

pub const PrintSink = struct {
    stream: bool,
    gpa: std.mem.Allocator,
    buf: std.ArrayList(u8) = .empty,

    /// `stream`: tokens go straight out. Otherwise they are collected and
    /// written once on `done`. Either way the whole reply is printed.
    pub fn emit(self: *PrintSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| {
                if (self.stream) out(chunk) else try self.buf.appendSlice(self.gpa, chunk);
            },
            .done => {
                if (!self.stream) out(self.buf.items);
            },
            else => {},
        }
    }
};

fn secs(ns: u64) f64 {
    return @as(f64, @floatFromInt(ns)) / 1e9;
}

fn tokPerSec(tokens: usize, window_ns: u64) f64 {
    if (window_ns == 0) return 0;
    return @as(f64, @floatFromInt(tokens)) / secs(window_ns);
}

fn yn(b: bool) []const u8 {
    return if (b) "yes" else "no";
}

pub fn reportStats(prefix: []const u8, s: llms.Summary) void {
    const decode_ns = if (s.generation_ns > s.ttft_ns) s.generation_ns - s.ttft_ns else 0;
    const decode_tokens = if (s.generated_tokens > 0) s.generated_tokens - 1 else 0;
    note("{s}: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        prefix, yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("{s}: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        prefix,
        s.prefill_tokens,
        secs(s.ttft_ns),
        tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,
        secs(decode_ns),
        tokPerSec(decode_tokens, decode_ns),
    });
}

extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

pub fn loadModel(arena: std.mem.Allocator, system: [*:0]const u8, model_path: ?[]const u8, max_tokens: i32) ?llms.Model {
    if (model_path) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return null;
        _ = setenv("QNX_AGENT_MODEL", z.ptr, 1);
    }
    return e.model_create_ex(system, max_tokens, 0.0, 0.9, 40);
}

pub const OutMode = enum { frame, plain };

pub fn outMode() OutMode {
    return if (terminal.isTty(1)) .frame else .plain;
}

const libc = struct {
    extern "c" fn close(fd: c_int) c_int;
};
extern "c" fn popen(command: [*:0]const u8, mode: [*:0]const u8) ?*anyopaque;
extern "c" fn pclose(stream: *anyopaque) c_int;
extern "c" fn fileno(stream: *anyopaque) c_int;
const O_RDONLY: c_int = 0;

pub const Source = struct {
    fd: c_int,
    stream: ?*anyopaque = null,
    owns_fd: bool = false,

    pub fn close(self: Source) void {
        if (self.stream) |fp| {
            _ = pclose(fp);
            return;
        }
        if (self.owns_fd and self.fd >= 0) _ = libc.close(self.fd);
    }
};

pub fn sourceStdin() Source {
    return .{ .fd = 0 };
}

pub fn sourceFile(arena: std.mem.Allocator, path: []const u8) !Source {
    const z = try arena.dupeSentinel(u8, path, 0);
    const fd = openFile(z.ptr);
    if (fd < 0) return error.OpenFailed;
    return .{ .fd = fd, .owns_fd = true };
}

extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
fn openFile(path: [*:0]const u8) c_int {
    return open(path, O_RDONLY, @as(c_int, 0));
}

pub fn sourceCommand(arena: std.mem.Allocator, cmd: []const u8) !Source {
    const z = try arena.dupeSentinel(u8, cmd, 0);
    const fp = popen(z.ptr, "r") orelse return error.PopenFailed;
    return .{ .fd = fileno(fp), .stream = fp };
}

pub fn source(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) !Source {
    if (cmd) |c| return sourceCommand(arena, c);
    if (path) |p| {
        if (std.mem.eql(u8, p, "-")) return sourceStdin();
        return sourceFile(arena, p);
    }
    return sourceStdin();
}

pub fn readAll(arena: std.mem.Allocator, fd: c_int) ![]u8 {
    var buf: std.ArrayList(u8) = .empty;
    var tmp: [8192]u8 = undefined;
    while (true) {
        const n = std.c.read(fd, &tmp, tmp.len);
        if (n <= 0) break;
        try buf.appendSlice(arena, tmp[0..@intCast(n)]);
    }
    return buf.items;
}

pub fn readInput(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) ![]u8 {
    const src = try source(arena, path, cmd);
    defer src.close();
    return readAll(arena, src.fd);
}

pub fn readIfPresent(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) !?[]u8 {
    if (cmd != null or path != null or !terminal.isTty(0)) {
        return try readInput(arena, path, cmd);
    }
    return null;
}

pub fn joinArgs(gpa: std.mem.Allocator, argv: []const [*:0]const u8) ![]const u8 {
    var buf: std.ArrayList(u8) = .empty;
    for (argv, 0..) |p, i| {
        if (i != 0) try buf.append(gpa, ' ');
        try buf.appendSlice(gpa, std.mem.span(p));
    }
    return buf.items;
}

pub fn readStdinTrimmed(arena: std.mem.Allocator) ![]const u8 {
    const bytes = try readAll(arena, 0);
    return std.mem.trim(u8, bytes, " \t\r\n");
}
