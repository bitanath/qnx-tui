//! swatcat — a cat-like file viewer for QNX, with a markdown document mode and the interactive
//! TUI harness. Input can be a file, a pipe, or a command; output is an ANSI frame on a
//! terminal and plain text when piped.
//!
//!   swatcat                 the viewer shell (stub)
//!   swatcat FILE            show FILE (or `-` for stdin)
//!   swatcat -- CMD ...      show the output of CMD
//!   cat FILE | swatcat      show stdin
//!   swatcat --doc FILE      render FILE (or `-`, or a pipe) as a markdown document
//!   swatcat --tui           interaction harness: keys + clicks
//!   swatcat --prompt "TEXT" model answer (plain; tokens as they arrive with --stream)
//!   swatcat --model PATH    override the GGUF baked into this executable
//!
//! Built with LFM by `scripts/build.sh`; the GGUF is appended to this executable, so the binary
//! is the whole program. $ELTHUR_MODEL / --model still override it.

const std = @import("std");
const e = @import("elthur");
const dsl = @import("dsl");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const session = @import("session");
const components = @import("components");
const kits = @import("kits");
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

fn countLines(text: []const u8) usize {
    if (text.len == 0) return 0;
    var n: usize = 0;
    for (text) |c| {
        if (c == '\n') n += 1;
    }
    return if (text[text.len - 1] == '\n') n else n + 1;
}

// ---------------------------------------------------------------------------
// framed modes
// ---------------------------------------------------------------------------

/// The viewer shell: the entry view (`swatcat.html`) with the included status bar
/// (`swatcat_status.html`) composed into its root.
fn renderShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, label: []const u8, body: []const u8) !void {
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var hv = views.swatcat.Views{};
    var sv = views.swatcat_status.Views{};

    const entry = try views.swatcat.build(&sc.g, root, 0, arena, .{
        .title = "swatcat",
        .status = STATUS,
        .body = body,
    }, &hv);
    _ = try views.swatcat_status.build(&sc.g, entry, 2, arena, .{
        .path = label,
        .lines = try std.fmt.allocPrint(arena, "{d}", .{countLines(body)}),
        .bytes = try std.fmt.allocPrint(arena, "{d}", .{body.len}),
    }, &sv);

    kits.out(scene_mod.renderFrame(&sc, arena, bg));
}

/// `--doc`: render markdown into the `doc.html` shell.
fn renderDoc(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, label: []const u8, text: []const u8) !void {
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var v = views.doc.Views{};
    _ = try views.doc.build(&sc.g, root, 0, arena, .{ .title = "document", .subtitle = label }, &v);
    const content = v.content orelse return error.NoContent;
    _ = components.markdown.build(&sc.g, content, 0, arena, .{
        .content = text,
        .accent = amber,
        .foreground = ink,
        .muted = grey,
    }) catch {};
    kits.out(scene_mod.renderFrame(&sc, arena, bg));
}

// ---------------------------------------------------------------------------
// argv
// ---------------------------------------------------------------------------

const Mode = enum { shell, prompt, doc, tui, help };

const Args = struct {
    mode: Mode = .shell,
    prompt: []const u8 = "",
    doc: []const u8 = "",
    file: []const u8 = "",
    cmd: ?[]const u8 = null,
    model: ?[]const u8 = null,
    stream: bool = false,

    fn label(self: Args) []const u8 {
        if (self.cmd != null) return "<command>";
        if (self.file.len != 0 and !std.mem.eql(u8, self.file, "-")) return self.file;
        return "<stdin>";
    }
};

const USAGE =
    \\swatcat — a cat-like file viewer (QNX)
    \\
    \\  swatcat                 the viewer shell (stub)
    \\  swatcat FILE            show FILE (or `-` for stdin)
    \\  swatcat -- CMD ...      show the output of CMD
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
        } else if (std.mem.eql(u8, a, "--")) {
            args.cmd = try kits.joinArgs(std.heap.page_allocator, argv[i + 1 .. n]);
            break;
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
    kits.note("swatcat: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        kits.out(USAGE);
        return;
    }

    kits.note("swatcat: loading baked {s} model\n", .{build_model.name});
    const model = kits.loadModel(arena, SYSTEM, g_args.model, MAX_TOKENS) orelse {
        kits.note("swatcat: model_create failed (set --model or $ELTHUR_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    switch (g_args.mode) {
        .shell => {
            const input = kits.readIfPresent(arena, optPath(g_args.file), g_args.cmd) catch |e2| {
                kits.note("swatcat: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const body = input orelse "<no input — pipe a file, pass a path, or `-- CMD`>";
            switch (kits.outMode()) {
                .plain => kits.out(body),
                .frame => renderShell(arena, gpa, size, g_args.label(), body) catch |e2| {
                    kits.note("swatcat: shell failed ({s})\n", .{@errorName(e2)});
                    _exit(1);
                },
            }
        },
        .doc => {
            const text = kits.readInput(arena, optPath(g_args.doc), g_args.cmd) catch |e2| {
                kits.note("swatcat: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            switch (kits.outMode()) {
                .plain => kits.out(text),
                .frame => renderDoc(arena, gpa, size, g_args.label(), text) catch |e2| {
                    kits.note("swatcat: --doc failed ({s})\n", .{@errorName(e2)});
                    _exit(1);
                },
            }
        },
        .tui => session.run(gpa, io, size, STATUS) catch |e2| {
            kits.note("swatcat: --tui failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .prompt => {
            var prompt = g_args.prompt;
            if (prompt.len == 0 and !terminal.isTty(0)) {
                prompt = kits.readStdinTrimmed(arena) catch "";
            }
            var sink = kits.PrintSink{ .print = g_args.stream };
            const summary = llms.run(arena, io, model, .{
                .messages = &.{.{ .role = "user", .content = prompt }},
                .system = SYSTEM,
                .max_tokens = MAX_TOKENS,
            }, &sink) catch |e2| {
                kits.note("swatcat: --prompt failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            if (g_args.stream) kits.out("\n");
            kits.note("swatcat: generated {d} tokens\n", .{summary.generated_tokens});
            if (std.c.getenv("QNX_TUI_STATS") != null) kits.reportStats("swatcat", summary);
        },
        .help => {},
    }
}

/// Treat the empty string as "no path" so `source` falls through to stdin.
fn optPath(p: []const u8) ?[]const u8 {
    return if (p.len == 0) null else p;
}

fn workThread() void {
    work();
}

export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    g_args = parseArgs(argv, argc) catch {
        kits.out(USAGE);
        return 2;
    };
    const t = std.Thread.spawn(.{ .stack_size = 1 << 29 }, workThread, .{}) catch {
        kits.err("swatcat: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
