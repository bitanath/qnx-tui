//! qnx-tui — the framework's smoke test.
//!
//! Loads the GGUF baked into this executable and runs one generation, proving the framework
//! builds, links, boots and the engine works end to end on the guest. The real products are the
//! apps: `apps/swatcat` (file viewer + harness) and `apps/oxtail` (log tailer + action taker).
//!
//!   qnx-tui [--prompt "TEXT"]   run TEXT instead of the default smoke prompt
//!   qnx-tui --model PATH        override the GGUF baked into this executable
//!   qnx-tui --stream            print tokens as they arrive
//!
//! Tokens go to stdout (with --stream); progress notes to stderr. The GGUF is appended to this
//! executable by scripts/build.sh, so there is no separate model file to deploy.
//!
//! elthur's forward pass needs a big stack and QNX's default is small, so the work runs on a
//! spawned thread.

const std = @import("std");
const e = @import("elthur");
const build_model = @import("model");
const llms = @import("llms.zig");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

/// OpenTUI reads `@import("root").io` at *comptime*; keep one constant io even though the smoke
/// test does not render.
var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

/// Deliberately not a flag.
const MAX_TOKENS: i32 = 256;
const SYSTEM = "You are a helpful assistant. Be concise.";
const SMOKE_PROMPT = "Say hello in one short sentence.";

/// Built by `scripts/build.sh`; shown in the notes.
const NAME = "qnx-tui · " ++ build_model.name ++ " · QNX aarch64le";

extern "c" fn _exit(code: c_int) noreturn;
extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
fn err(m: []const u8) void {
    _ = std.c.write(2, m.ptr, m.len);
}
/// Progress note -> stderr, so it never mixes with streamed tokens.
fn note(comptime fmt: []const u8, args: anytype) void {
    var buf: [4096]u8 = undefined;
    err(std.fmt.bufPrint(&buf, fmt, args) catch return);
}

const PrintSink = struct {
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

/// Per-phase rates, opt-in with QNX_TUI_STATS=1 (prefill is the time to the first token; decode
/// is everything after). Also reports the comptime GEMM kernels.
fn reportStats(s: llms.Summary) void {
    const decode_ns = if (s.generation_ns > s.ttft_ns) s.generation_ns - s.ttft_ns else 0;
    const decode_tokens = if (s.generated_tokens > 0) s.generated_tokens - 1 else 0;
    note("qnx-tui: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("qnx-tui: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        s.prefill_tokens, secs(s.ttft_ns),        tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,    secs(decode_ns),        tokPerSec(decode_tokens, decode_ns),
    });
}

const Args = struct {
    prompt: []const u8 = SMOKE_PROMPT,
    model: ?[]const u8 = null,
    stream: bool = false,
};

const USAGE =
    \\qnx-tui — framework smoke test (QNX)
    \\
    \\  qnx-tui [--prompt "TEXT"]   run TEXT instead of the default smoke prompt
    \\
    \\  --model PATH                override the GGUF baked into this executable
    \\  --stream                    print tokens as they arrive
    \\  -h, --help                  this text
    \\
;

fn parseArgs(argv: [*]const [*:0]const u8, argc: c_int) !Args {
    var args = Args{};
    const n: usize = @intCast(argc);
    var i: usize = 1;
    while (i < n) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--prompt")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.prompt = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--model")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.model = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--stream")) {
            args.stream = true;
        } else if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
            out(USAGE);
            _exit(0);
        } else {
            return error.BadArgs;
        }
    }
    return args;
}

var g_args: Args = undefined;

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    note("qnx-tui: smoke test ({s})\n", .{NAME});

    // `--model PATH` overrides; otherwise the GGUF baked into this executable is used.
    if (g_args.model) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return;
        _ = setenv("ELTHUR_MODEL", z.ptr, 1);
        note("qnx-tui: loading {s} ({s})\n", .{ path, build_model.name });
    } else {
        note("qnx-tui: loading baked {s} model\n", .{build_model.name});
    }

    const system_z: [*:0]const u8 = SYSTEM;
    const model = e.model_create_ex(system_z, MAX_TOKENS, 0.0, 0.9, 40) orelse {
        note("qnx-tui: model_create failed (set --model or $ELTHUR_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    var sink = PrintSink{ .print = g_args.stream };
    const summary = llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = g_args.prompt }},
        .system = SYSTEM,
        .max_tokens = MAX_TOKENS,
    }, &sink) catch |e2| {
        note("qnx-tui: generation failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
    if (g_args.stream) out("\n");
    note("qnx-tui: smoke ok — generated {d} tokens\n", .{summary.generated_tokens});
    if (summary.generated_tokens == 0) _exit(1);
    if (std.c.getenv("QNX_TUI_STATS") != null) reportStats(summary);
}

fn workThread() void {
    work();
}

export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    g_args = parseArgs(argv, argc) catch {
        out(USAGE);
        return 2;
    };
    const t = std.Thread.spawn(.{ .stack_size = 1 << 29 }, workThread, .{}) catch {
        err("qnx-tui: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
