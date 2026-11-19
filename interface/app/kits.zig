//! kits — the bits every app shares: logging, the token sink + stats, the model bootstrap, and
//! the I/O plumbing (input sources: stdin / file / `-- CMD`, and framed-vs-plain output).
//!
//! It is a library of primitives, not a framework: mode dispatch, view building and app flags
//! stay in each app. `swatcat` and `oxtail` both import it as a module.

const std = @import("std");
const e = @import("elthur");
const llms = @import("llms");
const terminal = @import("terminal");

// ---------------------------------------------------------------------------
// logging
// ---------------------------------------------------------------------------

pub fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
pub fn err(m: []const u8) void {
    _ = std.c.write(2, m.ptr, m.len);
}
/// Progress note -> stderr, so it never mixes with a rendered frame or piped output.
pub fn note(comptime fmt: []const u8, args: anytype) void {
    var buf: [4096]u8 = undefined;
    err(std.fmt.bufPrint(&buf, fmt, args) catch return);
}

// ---------------------------------------------------------------------------
// token streaming + per-phase rates
// ---------------------------------------------------------------------------

pub const PrintSink = struct {
    print: bool,
    pub fn emit(self: *PrintSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| {
                if (self.print) out(chunk);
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

/// Per-phase rates for the turn just run, opt-in with QNX_TUI_STATS=1 (prefill is the time to
/// the first token; decode is everything after). `prefix` labels the lines (e.g. "oxtail").
pub fn reportStats(prefix: []const u8, s: llms.Summary) void {
    const decode_ns = if (s.generation_ns > s.ttft_ns) s.generation_ns - s.ttft_ns else 0;
    const decode_tokens = if (s.generated_tokens > 0) s.generated_tokens - 1 else 0;
    note("{s}: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        prefix, yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("{s}: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        prefix,
        s.prefill_tokens, secs(s.ttft_ns),  tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,    secs(decode_ns),   tokPerSec(decode_tokens, decode_ns),
    });
}

// ---------------------------------------------------------------------------
// model bootstrap
// ---------------------------------------------------------------------------

extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

/// Load the model: `--model PATH` (via $ELTHUR_MODEL) or the GGUF baked into the executable.
pub fn loadModel(arena: std.mem.Allocator, system: [*:0]const u8, model_path: ?[]const u8, max_tokens: i32) ?llms.Model {
    if (model_path) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return null;
        _ = setenv("ELTHUR_MODEL", z.ptr, 1);
    }
    return e.model_create_ex(system, max_tokens, 0.0, 0.9, 40);
}

// ---------------------------------------------------------------------------
// output mode
// ---------------------------------------------------------------------------

pub const OutMode = enum { frame, plain };

/// A terminal gets an ANSI frame; anything else (a pipe, a file) gets plain text.
pub fn outMode() OutMode {
    return if (terminal.isTty(1)) .frame else .plain;
}

// ---------------------------------------------------------------------------
// input sources: piped stdin, a file, or `-- CMD`
// ---------------------------------------------------------------------------

// `close` also names `Source.close`, so keep the C symbol in a namespace.
const libc = struct {
    extern "c" fn close(fd: c_int) c_int;
};
// QNX's fork() is unreliable here, so commands run through `popen` (QNX's own spawn path).
extern "c" fn popen(command: [*:0]const u8, mode: [*:0]const u8) ?*anyopaque;
extern "c" fn pclose(stream: *anyopaque) c_int;
extern "c" fn fileno(stream: *anyopaque) c_int;
const O_RDONLY: c_int = 0;

pub const Source = struct {
    fd: c_int,
    /// Set for `-- CMD`: the `popen` stream, closed with `pclose` (which also reaps the child).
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

/// Run `CMD` through `sh -c` and read its stdout.
pub fn sourceCommand(arena: std.mem.Allocator, cmd: []const u8) !Source {
    const z = try arena.dupeSentinel(u8, cmd, 0);
    const fp = popen(z.ptr, "r") orelse return error.PopenFailed;
    return .{ .fd = fileno(fp), .stream = fp };
}

/// Resolve an input source. Precedence: `-- CMD`, then `-`/path, then piped stdin.
pub fn source(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) !Source {
    if (cmd) |c| return sourceCommand(arena, c);
    if (path) |p| {
        if (std.mem.eql(u8, p, "-")) return sourceStdin();
        return sourceFile(arena, p);
    }
    return sourceStdin();
}

/// Read a source to EOF (finite: a file, a command's output, or a pipe that closes).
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

/// Read the whole input (command, `-`/file, or stdin) as text.
pub fn readInput(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) ![]u8 {
    const src = try source(arena, path, cmd);
    defer src.close();
    return readAll(arena, src.fd);
}

/// Like `readInput`, but returns null when there is no input to read (no `-- CMD`, no path, and
/// stdin is a terminal) — so a bare `swatcat`/`oxtail` does not block waiting on the keyboard.
pub fn readIfPresent(arena: std.mem.Allocator, path: ?[]const u8, cmd: ?[]const u8) !?[]u8 {
    if (cmd != null or path != null or !terminal.isTty(0)) {
        return try readInput(arena, path, cmd);
    }
    return null;
}

/// Join a `-- CMD ...` tail into one command string (`sh -c` parses it).
pub fn joinArgs(gpa: std.mem.Allocator, argv: []const [*:0]const u8) ![]const u8 {
    var buf: std.ArrayList(u8) = .empty;
    for (argv, 0..) |p, i| {
        if (i != 0) try buf.append(gpa, ' ');
        try buf.appendSlice(gpa, std.mem.span(p));
    }
    return buf.items;
}

/// The trimmed prompt text from stdin (used when `--prompt` has no argument).
pub fn readStdinTrimmed(arena: std.mem.Allocator) ![]const u8 {
    const bytes = try readAll(arena, 0);
    return std.mem.trim(u8, bytes, " \t\r\n");
}
