//! oxtail — a log tailer that takes actions on log behaviour, for QNX.
//!
//! STUB: the shell renders (header over a live log pane, plus the included `oxtail_status`
//! bar). The tail loop, rule matching and action dispatch are TODO — see `renderShell`.
//!
//!   oxtail                  the tailer shell (stub)
//!   oxtail --csv FILE       render FILE as a width-aligned table (markdown table or CSV)
//!   oxtail --prompt "TEXT"  model answer (plain; tokens as they arrive with --stream)
//!   oxtail --model PATH     override the GGUF baked into this executable
//!   oxtail --stream         print tokens as they arrive
//!
//! Built with Qwen by `scripts/build.sh`; the GGUF is appended to this executable, so the
//! binary is the whole program (no separate model file). $ELTHUR_MODEL / --model still override
//! it.
//!
//! elthur's forward pass needs a big stack and QNX's default is small, so the work runs on a
//! spawned thread.

const std = @import("std");
const e = @import("elthur");
const dsl = @import("dsl");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const build_model = @import("model");
const llms = @import("llms");
const tf = @import("table_format");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

/// OpenTUI reads `@import("root").io` at *comptime*, so this must stay a constant.
var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

/// Deliberately not a flag.
const MAX_TOKENS: i32 = 8192;
const SYSTEM = "You are a helpful assistant. Be concise.";

/// Built by `scripts/build.sh`; shown in the view headers.
const STATUS = "oxtail · " ++ build_model.name ++ " · QNX aarch64le";

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);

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
    note("oxtail: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("oxtail: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        s.prefill_tokens, secs(s.ttft_ns),        tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,    secs(decode_ns),        tokPerSec(decode_tokens, decode_ns),
    });
}

// ---------------------------------------------------------------------------
// modes
// ---------------------------------------------------------------------------

/// The tailer shell: the entry view (`oxtail.html`) with the included status bar
/// (`oxtail_status.html`) composed into its root.
fn renderShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, source: []const u8) !void {
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var hv = views.oxtail.Views{};
    var sv = views.oxtail_status.Views{};

    const entry = try views.oxtail.build(&sc.g, root, 0, arena, .{
        .title = "oxtail",
        .status = STATUS,
    }, &hv);
    _ = try views.oxtail_status.build(&sc.g, entry, 2, arena, .{
        .lines = "0",
        .rules = "0",
        .actions = "0",
    }, &sv);

    // TODO: open `source`, tail it into `hv.stream`, match rules, dispatch actions and
    // live-update `sv.{lines,rules,actions}`. For now the shell is static.
    _ = source;
    out(scene_mod.renderFrame(&sc, arena, bg));
}

// ---------------------------------------------------------------------------
// --csv
// ---------------------------------------------------------------------------

const Csv = struct {
    headers: []const []const u8,
    aligns: []const tf.Align,
    rows: []const []const []const u8,
};

/// `--csv FILE`: render FILE as a width-aligned table in the `csv.html` shell. A markdown table
/// if the file has one, otherwise plain CSV.
fn renderCsv(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, path: []const u8) !void {
    const text = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);

    var headers: []const []const u8 = &.{};
    var aligns: []const tf.Align = &.{};
    var rows: []const []const []const u8 = &.{};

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

    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();
    const root = try scene_mod.root(&sc.g);
    var v = views.csv.Views{};
    _ = try views.csv.build(&sc.g, root, 0, arena, .{ .title = "table", .subtitle = path }, &v);
    const content = v.content orelse return error.NoContent;
    try sc.g.setFgText(try sc.g.node(.text, content, 0), aligned, ink);
    out(scene_mod.renderFrame(&sc, arena, bg));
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

// ---------------------------------------------------------------------------
// argv
// ---------------------------------------------------------------------------

const Mode = enum { shell, prompt, csv, help };

const Args = struct {
    mode: Mode = .shell,
    prompt: []const u8 = "",
    csv: []const u8 = "",
    model: ?[]const u8 = null,
    stream: bool = false,
};

const USAGE =
    \\oxtail — tail logs and act on them (QNX)
    \\
    \\  oxtail                  the tailer shell (stub)
    \\  oxtail --csv FILE       render FILE as a width-aligned table
    \\  oxtail --prompt "TEXT"  model answer (plain; tokens as they arrive with --stream)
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
        } else if (std.mem.eql(u8, a, "--csv")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.csv = std.mem.span(argv[i]);
            args.mode = .csv;
        } else if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
            args.mode = .help;
        } else {
            return error.BadArgs;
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
    note("oxtail: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        out(USAGE);
        return;
    }

    // `--model PATH` overrides; otherwise the GGUF baked into this executable is used.
    if (g_args.model) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return;
        _ = setenv("ELTHUR_MODEL", z.ptr, 1);
        note("oxtail: loading {s} ({s})\n", .{ path, build_model.name });
    } else {
        note("oxtail: loading baked {s} model\n", .{build_model.name});
    }

    const system_z: [*:0]const u8 = SYSTEM;
    const model = e.model_create_ex(system_z, MAX_TOKENS, 0.0, 0.9, 40) orelse {
        note("oxtail: model_create failed (set --model or $ELTHUR_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    switch (g_args.mode) {
        .shell => renderShell(arena, gpa, size, "<stdin>") catch |e2| {
            note("oxtail: shell failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .csv => renderCsv(arena, gpa, size, g_args.csv) catch |e2| {
            note("oxtail: --csv failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .prompt => {
            var sink = PrintSink{ .print = g_args.stream };
            const summary = llms.run(arena, io, model, .{
                .messages = &.{.{ .role = "user", .content = g_args.prompt }},
                .system = SYSTEM,
                .max_tokens = MAX_TOKENS,
            }, &sink) catch |e2| {
                note("oxtail: --prompt failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            if (g_args.stream) out("\n");
            note("oxtail: generated {d} tokens\n", .{summary.generated_tokens});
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
        err("oxtail: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
