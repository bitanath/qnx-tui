//! swatcat — a cat-like file viewer for QNX, with a markdown document mode and the interactive
//! TUI harness.
//!
//!   swatcat                 the viewer shell (stub)
//!   swatcat FILE            show FILE (body still stubbed)
//!   swatcat --doc FILE      render FILE as a markdown document
//!   swatcat --tui           interaction harness: keys + clicks (no model use)
//!   swatcat --prompt "TEXT" model answer (plain; tokens as they arrive with --stream)
//!   swatcat --model PATH    override the GGUF baked into this executable
//!   swatcat --stream        print tokens as they arrive
//!
//! Built with LFM by `scripts/build.sh`; the GGUF is appended to this executable, so the binary
//! is the whole program (no separate model file). $ELTHUR_MODEL / --model still override it.
//!
//! elthur's forward pass needs a big stack and QNX's default is small, so the work runs on a
//! spawned thread.

const std = @import("std");
const e = @import("elthur");
const dsl = @import("dsl");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const session = @import("session");
const components = @import("components");
const build_model = @import("model");
const llms = @import("llms");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

/// OpenTUI reads `@import("root").io` at *comptime*, so this must stay a constant.
var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

/// Deliberately not a flag.
const MAX_TOKENS: i32 = 8192;
const SYSTEM = "You are a helpful assistant. Be concise.";

/// Built by `scripts/build.sh`; shown in the view headers.
const STATUS = "swatcat · " ++ build_model.name ++ " · QNX aarch64le";

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);

extern "c" fn _exit(code: c_int) noreturn;
extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
fn err(m: []const u8) void {
    _ = std.c.write(2, m.ptr, m.len);
}
/// Progress note -> stderr, so it never mixes with a rendered frame.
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

/// Per-phase rates for the turn just run, opt-in with QNX_TUI_STATS=1 (prefill is the time to
/// the first token; decode is everything after). Also reports the comptime GEMM kernels.
fn reportStats(s: llms.Summary) void {
    const decode_ns = if (s.generation_ns > s.ttft_ns) s.generation_ns - s.ttft_ns else 0;
    const decode_tokens = if (s.generated_tokens > 0) s.generated_tokens - 1 else 0;
    note("swatcat: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("swatcat: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        s.prefill_tokens, secs(s.ttft_ns),        tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,    secs(decode_ns),        tokPerSec(decode_tokens, decode_ns),
    });
}

// ---------------------------------------------------------------------------
// modes
// ---------------------------------------------------------------------------

/// The viewer shell: the entry view (`swatcat.html`) with the included status bar
/// (`swatcat_status.html`) composed into its root.
fn renderShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, path: []const u8) !void {
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var hv = views.swatcat.Views{};
    var sv = views.swatcat_status.Views{};

    const entry = try views.swatcat.build(&sc.g, root, 0, arena, .{
        .title = "swatcat",
        .status = STATUS,
        .body = "<file body pending>",
    }, &hv);
    _ = try views.swatcat_status.build(&sc.g, entry, 2, arena, .{
        .path = path,
        .lines = "0",
        .bytes = "0",
    }, &sv);

    // TODO: read `path`, render its bytes into `hv.body` with wrapping/paging, and
    // live-update `sv.{lines,bytes}`. For now the shell is static.
    out(scene_mod.renderFrame(&sc, arena, bg));
}

/// `--doc FILE`: render FILE as a markdown document in the `doc.html` shell.
fn renderDoc(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, path: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var v = views.doc.Views{};
    _ = try views.doc.build(&sc.g, root, 0, arena, .{ .title = "document", .subtitle = path }, &v);
    const content = v.content orelse return error.NoContent;
    _ = components.markdown.build(&sc.g, content, 0, arena, .{
        .content = text,
        .accent = amber,
        .foreground = ink,
        .muted = grey,
    }) catch {};
    out(scene_mod.renderFrame(&sc, arena, bg));
}

// ---------------------------------------------------------------------------
// argv
// ---------------------------------------------------------------------------

const Mode = enum { shell, prompt, doc, tui, help };

const Args = struct {
    mode: Mode = .shell,
    prompt: []const u8 = "",
    doc: []const u8 = "",
    file: []const u8 = "<none>",
    model: ?[]const u8 = null,
    stream: bool = false,
};

const USAGE =
    \\swatcat — a cat-like file viewer (QNX)
    \\
    \\  swatcat                 the viewer shell (stub)
    \\  swatcat FILE            show FILE (body still stubbed)
    \\  swatcat --doc FILE      render FILE as a markdown document
    \\  swatcat --tui           interaction harness: keys + clicks
    \\  swatcat --prompt "TEXT" model answer (plain; tokens as they arrive with --stream)
    \\
    \\  --model PATH            override the GGUF baked into this executable
    \\  --stream                print tokens as they arrive
    \\  -h, --help              this text
    \\
;

fn parseArgs(argv: [*]const [*:0]const u8, argc: c_int) !Args {
    var args = Args{};
    const n: usize = @intCast(argc);
    var i: usize = 1;
    while (i < n) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--model")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.model = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--stream")) {
            args.stream = true;
        } else if (std.mem.eql(u8, a, "--prompt")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.prompt = std.mem.span(argv[i]);
            args.mode = .prompt;
        } else if (std.mem.eql(u8, a, "--doc")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.doc = std.mem.span(argv[i]);
            args.mode = .doc;
        } else if (std.mem.eql(u8, a, "--tui")) {
            args.mode = .tui;
        } else if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
            args.mode = .help;
        } else if (a.len != 0 and a[0] == '-') {
            return error.BadArgs;
        } else {
            args.file = a; // first bare path wins
        }
    }
    return args;
}

// ---------------------------------------------------------------------------

var g_args: Args = undefined;

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const size = terminal.size();
    note("swatcat: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        out(USAGE);
        return;
    }

    // `--model PATH` overrides; otherwise the GGUF baked into this executable is used.
    if (g_args.model) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return;
        _ = setenv("ELTHUR_MODEL", z.ptr, 1);
        note("swatcat: loading {s} ({s})\n", .{ path, build_model.name });
    } else {
        note("swatcat: loading baked {s} model\n", .{build_model.name});
    }

    const system_z: [*:0]const u8 = SYSTEM;
    const model = e.model_create_ex(system_z, MAX_TOKENS, 0.0, 0.9, 40) orelse {
        note("swatcat: model_create failed (set --model or $ELTHUR_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    switch (g_args.mode) {
        .shell => renderShell(arena, gpa, size, g_args.file) catch |e2| {
            note("swatcat: shell failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .doc => renderDoc(arena, gpa, size, g_args.doc) catch |e2| {
            note("swatcat: --doc failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .tui => session.run(gpa, io, size, STATUS) catch |e2| {
            note("swatcat: --tui failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .prompt => {
            var sink = PrintSink{ .print = g_args.stream };
            const summary = llms.run(arena, io, model, .{
                .messages = &.{.{ .role = "user", .content = g_args.prompt }},
                .system = SYSTEM,
                .max_tokens = MAX_TOKENS,
            }, &sink) catch |e2| {
                note("swatcat: --prompt failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            if (g_args.stream) out("\n");
            note("swatcat: generated {d} tokens\n", .{summary.generated_tokens});
            if (std.c.getenv("QNX_TUI_STATS") != null) reportStats(summary);
        },
        .help => {},
    }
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
        err("swatcat: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
