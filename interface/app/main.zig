//! qnx-tui — the QNX product entry point.
//!
//!   qnx-tui --prompt "TEXT"     model answer, boxed (plain text with --stream)
//!   qnx-tui --csv  FILE         FILE rendered as a width-aligned table
//!   qnx-tui --doc  FILE         FILE rendered as a markdown document
//!   qnx-tui --tui               interaction harness (no model): keys + clicks
//!   qnx-tui --model PATH        override the GGUF baked into this executable
//!   qnx-tui --stream            print tokens as they arrive (--prompt)
//!
//! Frames go to stdout as ANSI; progress notes go to stderr. The terminal size is
//! detected, never passed in; the token budget is a constant.
//!
//! The GGUF is appended to this executable by scripts/build.sh, so the binary is the whole
//! program: no separate model file. $ELTHUR_MODEL (or --model) still overrides it.
//!
//! elthur's forward pass needs a big stack and QNX's default is small, so the work runs on
//! a spawned thread.

const std = @import("std");
const e = @import("elthur");
const dsl = @import("dsl");
const components = @import("components");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const session = @import("session.zig");
const build_model = @import("model");
const llms = @import("llms.zig");
const tf = @import("table_format");
const stream = @import("stream_status");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

/// OpenTUI reads `@import("root").io` at *comptime*, so this must stay a constant. The turn
/// worker gets its own io (see `session.zig`) rather than sharing this one across threads.
var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

/// Deliberately not a flag.
const MAX_TOKENS: i32 = 8192;

const SYSTEM = "You are a helpful assistant. Be concise.";

/// Built by `scripts/build.sh --model LFM|Qwen`; shown in the view headers.
const STATUS = "elthur · " ++ build_model.name ++ " · QNX aarch64le";
const HARNESS_STATUS = "QNX aarch64le · interaction harness";

const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);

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

// ---------------------------------------------------------------------------
// scene (terminal size + the OpenTUI scene live in their own modules)
// ---------------------------------------------------------------------------

const Size = terminal.Size;

fn draw(sc: *scene_mod.Scene, arena: std.mem.Allocator) void {
    out(scene_mod.renderFrame(sc, arena, bg));
}

// ---------------------------------------------------------------------------
// model
// ---------------------------------------------------------------------------

const PrintSink = struct {
    gpa: std.mem.Allocator,
    text: std.ArrayList(u8) = .empty,
    print: bool,

    pub fn emit(self: *PrintSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| {
                try self.text.appendSlice(self.gpa, chunk);
                if (self.print) out(chunk);
            },
            .tool_calls => {},
            .done => {},
        }
    }
};

const Answer = struct { text: []const u8, tokens: usize };

/// One turn against the loaded model; the answer has its ` thinking` block stripped.
fn ask(arena: std.mem.Allocator, gpa: std.mem.Allocator, model: llms.Model, prompt: []const u8, print_tokens: bool) !Answer {
    var sink = PrintSink{ .gpa = gpa, .print = print_tokens };
    defer sink.text.deinit(gpa);
    const summary = try llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = prompt }},
        .system = SYSTEM,
        .max_tokens = MAX_TOKENS,
    }, &sink);
    note("qnx-tui: generated {d} tokens\n", .{summary.generated_tokens});
    if (std.c.getenv("QNX_TUI_STATS") != null) reportStats(summary);
    const text = stream.stripThinking(gpa, sink.text.items) catch sink.text.items;
    return .{ .text = text, .tokens = summary.generated_tokens };
}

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

/// Per-phase rates for the turn just run. Opt in with QNX_TUI_STATS=1: prefill is the time to the
/// first token (so it covers the prompt and any weight paging), decode is everything after that
/// (the first token is counted as prefill's, not decode's). Also reports which comptime GEMM
/// kernels this binary got, so a baseline `-mcpu` build cannot look merely "a bit slow".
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

// ---------------------------------------------------------------------------
// modes
// ---------------------------------------------------------------------------

/// The answer shell: title bar + a content pane the caller fills.
const Shell = struct { sc: scene_mod.Scene, content: dsl.Node };

fn openShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: Size, title: []const u8, subtitle: []const u8) !Shell {
    var sc = try scene_mod.open(gpa, io, size);
    errdefer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var handles = views.answer.Views{};
    _ = try views.answer.build(&sc.g, root, 0, arena, .{
        .title = title,
        .subtitle = subtitle,
    }, &handles);
    const content = handles.content orelse return error.NoContent;
    return .{ .sc = sc, .content = content };
}

fn modePrompt(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: Size, model: llms.Model, prompt: []const u8, print_tokens: bool) !void {
    const answer = try ask(arena, gpa, model, prompt, print_tokens);
    if (print_tokens) {
        out("\n");
        return;
    }
    var shell = try openShell(arena, gpa, size, "answer", STATUS);
    defer shell.sc.deinit();
    try shell.sc.g.setFgText(try shell.sc.g.node(.text, shell.content, 0), answer.text, ink);
    draw(&shell.sc, arena);
}

fn modeDoc(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: Size, path: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
    var shell = try openShell(arena, gpa, size, "document", path);
    defer shell.sc.deinit();
    _ = components.markdown.build(&shell.sc.g, shell.content, 0, arena, .{
        .content = text,
        .accent = amber,
        .foreground = ink,
        .muted = grey,
    }) catch {};
    draw(&shell.sc, arena);
}

const Csv = struct {
    headers: []const []const u8,
    aligns: []const tf.Align,
    rows: []const []const []const u8,
};

fn modeCsv(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: Size, path: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);

    var headers: []const []const u8 = &.{};
    var aligns: []const tf.Align = &.{};
    var rows: []const []const []const u8 = &.{};

    // A markdown table if the file has one, otherwise plain CSV.
    var table: ?tf.ParsedTable = null;
    defer if (table) |*t| t.deinit();
    if (try tf.parseMarkdownTable(arena, text)) |md| {
        table = md;
        headers = md.headers;
        aligns = md.aligns;
        rows = md.rows;
    } else {
        const csv = try parseCsv(arena, text);
        headers = csv.headers;
        aligns = csv.aligns;
        rows = csv.rows;
    }

    const aligned = try tf.renderAligned(arena, headers, aligns, rows);
    var shell = try openShell(arena, gpa, size, "table", path);
    defer shell.sc.deinit();
    try shell.sc.g.setFgText(try shell.sc.g.node(.text, shell.content, 0), aligned, ink);
    draw(&shell.sc, arena);
}

/// Minimal CSV: comma separated, no quoting, first row is the header.
fn parseCsv(arena: std.mem.Allocator, text: []const u8) !Csv {
    var lines: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t\r");
        if (trimmed.len != 0) try lines.append(arena, trimmed);
    }
    if (lines.items.len == 0) return error.EmptyCsv;

    const headers = try splitCsvRow(arena, lines.items[0]);
    const aligns = try arena.alloc(tf.Align, headers.len);
    @memset(aligns, tf.Align.left);
    const rows = try arena.alloc([]const []const u8, lines.items.len - 1);
    for (lines.items[1..], 0..) |line, i| rows[i] = try splitCsvRow(arena, line);
    return .{ .headers = headers, .aligns = aligns, .rows = rows };
}

fn splitCsvRow(arena: std.mem.Allocator, line: []const u8) ![]const []const u8 {
    var cells: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, line, ',');
    while (it.next()) |cell| try cells.append(arena, std.mem.trim(u8, cell, " \t\r"));
    return cells.items;
}

fn modeTui(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: Size) !void {
    _ = arena;
    // The harness exists to exercise keys and clicks, so it needs no model: `--prompt` is the
    // path that drives inference.
    try session.run(gpa, io, size, HARNESS_STATUS);
}

// ---------------------------------------------------------------------------
// argv
// ---------------------------------------------------------------------------

const Mode = union(enum) { prompt: []const u8, csv: []const u8, doc: []const u8, tui, help };

const Args = struct {
    mode: Mode,
    model: ?[]const u8 = null,
    stream: bool = false,
};

const USAGE =
    \\qnx-tui — QNX TUI/CLI
    \\
    \\  qnx-tui --prompt "TEXT"    model answer (boxed; plain with --stream)
    \\  qnx-tui --csv  FILE        render FILE as a width-aligned table
    \\  qnx-tui --doc  FILE        render FILE as a markdown document
    \\  qnx-tui --tui              interaction harness (no model): keys + clicks
    \\
    \\  --model PATH              override the GGUF baked into this executable
    \\  --stream                  print tokens as they arrive
    \\  -h, --help                this text
    \\
;

fn parseArgs(argv: [*]const [*:0]const u8, argc: c_int) !Args {
    var mode: ?Mode = null;
    var model: ?[]const u8 = null;
    var do_stream = false;

    const n: usize = @intCast(argc);
    var i: usize = 1;
    while (i < n) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--model")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            model = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--stream")) {
            do_stream = true;
        } else if (std.mem.eql(u8, a, "--prompt") or std.mem.eql(u8, a, "--csv") or std.mem.eql(u8, a, "--doc")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            const v = std.mem.span(argv[i]);
            mode = if (std.mem.eql(u8, a, "--prompt"))
                .{ .prompt = v }
            else if (std.mem.eql(u8, a, "--csv"))
                .{ .csv = v }
            else
                .{ .doc = v };
        } else if (std.mem.eql(u8, a, "--tui")) {
            mode = .tui;
        } else if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
            mode = .help;
        } else {
            return error.BadArgs;
        }
    }
    return .{ .mode = mode orelse return error.BadArgs, .model = model, .stream = do_stream };
}

// ---------------------------------------------------------------------------

var g_args: Args = undefined;

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const size = terminal.size();
    note("qnx-tui: terminal {d}x{d}\n", .{ size.w, size.h });

    // Modes that never touch the model.
    switch (g_args.mode) {
        .help => {
            out(USAGE);
            return;
        },
        .csv => |path| {
            modeCsv(arena, gpa, size, path) catch |e2| {
                note("qnx-tui: --csv failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            return;
        },
        .doc => |path| {
            modeDoc(arena, gpa, size, path) catch |e2| {
                note("qnx-tui: --doc failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            return;
        },
        .tui => {
            modeTui(arena, gpa, size) catch |e2| {
                note("qnx-tui: --tui failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            return;
        },
        .prompt => {},
    }

    // `--model PATH` overrides; otherwise the GGUF baked into this executable is used, so
    // there is no path and no separate file to deploy.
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

    switch (g_args.mode) {
        .prompt => |prompt| {
            modePrompt(arena, gpa, size, model, prompt, g_args.stream) catch |e2| {
                note("qnx-tui: --prompt failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
        },
        else => {},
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
        err("qnx-tui: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
