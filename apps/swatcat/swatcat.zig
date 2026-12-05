const std = @import("std");
const e = @import("agents");
const dsl = @import("dsl");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const session = @import("session");
const components = @import("components");
const kits = @import("kits");
const build_model = @import("model");
const llms = @import("llms");
const tf = @import("table_format");
const syntax = @import("syntax.zig");
const mdview = @import("mdview.zig");
const pager = @import("pager.zig");
const profile = @import("profile.zig");
const extract = @import("extract.zig");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

const MAX_TOKENS: i32 = 8192;
const SYSTEM = "You are a helpful assistant. Be concise.";
const SUMMARY_SYSTEM = "You are a helpful assistant. Be concise.";
const SUMMARY_TOKENS: i32 = 512;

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

    kits.outFrame(scene_mod.renderFrame(&sc, arena, bg));
}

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
    kits.outFrame(scene_mod.renderFrame(&sc, arena, bg));
}

const STREAM = false; // false: collect then print once; true: stream tokens

const Mode = enum { shell, summary, doc, tui, help };

const Args = struct {
    mode: Mode = .shell,
    doc: []const u8 = "",
    file: []const u8 = "",
    cmd: ?[]const u8 = null,
    model: ?[]const u8 = null,
    debug: bool = false,
    line_number: bool = false,
    header: bool = false,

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
    \\                          (a QNX resource/binary is profiled and summarised)
    \\  swatcat -- CMD ...      show the output of CMD
    \\  swatcat --doc FILE      render FILE as a markdown document
    \\  swatcat --summary FILE  summarise a document (file, stdin, or `-- CMD`)
    \\  swatcat --tui           interaction harness: keys + clicks
    \\
    \\  --model PATH            override the GGUF baked into this executable
    \\  --line-number           show a line-number gutter
    \\  --header                show the file/lang header
    \\  --debug                 print diagnostics to stderr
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
        } else if (std.mem.eql(u8, a, "--debug")) {
            args.debug = true;
        } else if (std.mem.eql(u8, a, "--summary")) {
            args.mode = .summary;
        } else if (std.mem.eql(u8, a, "--line-number")) {
            args.line_number = true;
        } else if (std.mem.eql(u8, a, "--header")) {
            args.header = true;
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
            args.file = a;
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
    kits.debug = g_args.debug;

    const size = terminal.size();
    kits.dbg("swatcat: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        kits.out(USAGE);
        return;
    }

    switch (g_args.mode) {
        .shell => {
            const path = g_args.file;
            const is_stdin = path.len == 0 or std.mem.eql(u8, path, "-");
            // A plain path is any QNX resource: read it generically, then let the
            // content decide. Text renders exactly as before; anything opaque is
            // profiled and summarised by the model — no flag needed.
            if (!is_stdin and g_args.cmd == null) {
                const rr = profile.readResource(arena, path);
                if (!rr.opened) {
                    kits.note("swatcat: input failed (OpenFailed)\n", .{});
                    _exit(1);
                }
                // Document containers (docx/pptx/xlsx/odt/epub/pdf/rtf): pull out
                // readable text and show that, instead of binary bytes.
                if (extract.sniff(rr.bytes)) |kind| {
                    if (extract.extract(arena, rr.bytes, kind)) |text| {
                        if (text.len != 0) {
                            if (!terminal.isTty(1)) {
                                kits.out(text);
                                return;
                            }
                            showPager(.{
                                .title = path,
                                .lang = extract.kindName(kind),
                                .lines = renderText(arena, path, text),
                                .line_numbers = g_args.line_number,
                                .header = g_args.header,
                            });
                            return;
                        }
                    } else |e2| {
                        kits.dbg("swatcat: extract {s} failed ({s})\n", .{ extract.kindName(kind), @errorName(e2) });
                    }
                }
                if (!terminal.isTty(1)) {
                    kits.out(rr.bytes);
                    return;
                }
                if (profile.verdict(rr) == .blob) {
                    summarizeResource(arena, io, size, path, rr);
                    return;
                }
                showPager(.{
                    .title = path,
                    .lang = bannerFor(path),
                    .lines = renderText(arena, path, rr.bytes),
                    .line_numbers = g_args.line_number,
                    .header = g_args.header,
                });
                return;
            }
            const input = readShellInput(arena) catch |e2| {
                kits.note("swatcat: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const body = input orelse "";
            if (!terminal.isTty(1)) {
                kits.out(body);
                return;
            }
            showPager(.{
                .title = if (is_stdin) "<stdin>" else path,
                .lang = bannerFor(path),
                .lines = renderText(arena, path, body),
                .line_numbers = g_args.line_number,
                .header = g_args.header,
            });
        },
        .doc => {
            const text = kits.readInput(arena, optPath(g_args.doc), g_args.cmd) catch |e2| {
                kits.note("swatcat: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const lines = mdview.render(arena, text) catch |e2| {
                kits.note("swatcat: --doc failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            showPager(.{
                .title = g_args.label(),
                .lang = "markdown",
                .lines = lines,
                .line_numbers = g_args.line_number,
                .header = g_args.header,
            });
        },
        .tui => session.run(gpa, io, size, STATUS) catch |e2| {
            kits.note("swatcat: --tui failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .summary => {
            const path = g_args.file;
            const is_path = g_args.cmd == null and path.len != 0 and !std.mem.eql(u8, path, "-");
            if (is_path) {
                const rr = profile.readResource(arena, path);
                if (!rr.opened) {
                    kits.note("swatcat: input failed (OpenFailed)\n", .{});
                    _exit(1);
                }
                // Summarise the extracted text of a document, not its raw bytes.
                if (extract.sniff(rr.bytes)) |kind| {
                    if (extract.extract(arena, rr.bytes, kind)) |text| {
                        if (text.len != 0) {
                            summarizeText(arena, io, size, "summary", text);
                            return;
                        }
                    } else |e2| {
                        kits.dbg("swatcat: extract {s} failed ({s})\n", .{ extract.kindName(kind), @errorName(e2) });
                    }
                }
                if (profile.verdict(rr) == .blob) {
                    summarizeResource(arena, io, size, path, rr);
                    return;
                }
                summarizeText(arena, io, size, "summary", rr.bytes);
                return;
            }
            const text = kits.readInput(arena, optPath(path), g_args.cmd) catch |e2| {
                kits.note("swatcat: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            summarizeText(arena, io, size, "summary", text);
        },
        .help => {},
    }
}

fn optPath(p: []const u8) ?[]const u8 {
    return if (p.len == 0) null else p;
}

const Capture = struct {
    arena: std.mem.Allocator,
    buf: std.ArrayList(u8) = .empty,
    pub fn emit(self: *Capture, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| try self.buf.appendSlice(self.arena, chunk),
            else => {},
        }
    }
};

// MARK: - Streaming summary tokens with spinner
const StreamSink = struct {
    gpa: std.mem.Allocator,
    io: std.Io,
    size: terminal.Size,
    spinner: *kits.Spinner,
    lv: *pager.LiveView,
    lv_ready: *bool,
    buf: std.ArrayList(u8) = .empty,
    scratch: std.heap.ArenaAllocator,
    n: usize = 0,

    fn redraw(self: *StreamSink) void {
        if (!self.lv_ready.*) return;
        _ = self.scratch.reset(.retain_capacity);
        const a = self.scratch.allocator();
        const lines = mdview.render(a, self.buf.items) catch return;
        const status = std.fmt.allocPrint(a, "generating… {d} tokens    ↑↓ scroll   ^q quit", .{self.n}) catch "generating…   ^q quit";
        self.lv.show(lines, status) catch {};
    }

    pub fn emit(self: *StreamSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| {
                if (!self.lv_ready.*) {
                    self.spinner.stop();
                    self.lv.init(self.gpa, self.io, self.size) catch {};
                    self.lv_ready.* = true;
                }
                try self.buf.appendSlice(self.gpa, chunk);
                self.n += 1;
                if (self.n == 1) kits.dbg("generate: first token\n", .{});
                if (self.n == 1 or self.n % 3 == 0) self.redraw();
            },
            else => {},
        }
    }
};

fn bannerFor(path: []const u8) []const u8 {
    return if (syntax.isTable(path) != null) "table" else syntax.detect(path).name();
}

fn renderText(arena: std.mem.Allocator, path: []const u8, body: []const u8) []const syntax.Line {
    if (syntax.isTable(path)) |delim| {
        return csvLines(arena, body, delim) catch |e2| {
            kits.note("swatcat: table failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
    }
    return syntax.highlight(arena, syntax.detect(path), body) catch |e2| {
        kits.note("swatcat: highlight failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
}

fn summarizeText(arena: std.mem.Allocator, io_: std.Io, size: terminal.Size, title: []const u8, text: []const u8) void {
    const user = std.fmt.allocPrint(arena, "Summarise the following document. Reply in Markdown: a one-line title, a short bulleted summary, and any table or code that matters. Be concise.\n\n---\n{s}", .{text}) catch text;
    streamSummary(arena, io_, size, title, "", user);
}

fn summarizeResource(arena: std.mem.Allocator, io_: std.Io, size: terminal.Size, path: []const u8, rr: profile.ReadResult) void {
    const p = profile.analyze(arena, path, rr) catch |e2| {
        kits.note("swatcat: profile failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
    const seed = profile.factSheet(arena, p) catch "";
    const ctx = profile.modelContext(arena, p) catch "";
    const user = std.fmt.allocPrint(arena, "Explain this QNX resource node. Reply in Markdown with a short title and a concise explanation of what it is, what reading it returns, and how to use it safely. Base every claim on the profile below; if it is insufficient, say so.\n\n---\n{s}", .{ctx}) catch ctx;
    streamSummary(arena, io_, size, path, seed, user);
}


fn streamSummary(arena: std.mem.Allocator, io_: std.Io, size: terminal.Size, title: []const u8, seed: []const u8, user: []const u8) void {
    const gpa = std.heap.page_allocator;
    var spinner = kits.Spinner{};
    spinner.start();
    const model = kits.loadModel(arena, SUMMARY_SYSTEM, g_args.model, MAX_TOKENS) orelse {
        spinner.stop();
        kits.note("swatcat: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        // No model: still show whatever we already know (the fact sheet).
        if (seed.len != 0) {
            const lines = mdview.render(arena, seed) catch return;
            showPager(.{
                .title = title,
                .lang = "markdown",
                .lines = lines,
                .line_numbers = g_args.line_number,
                .header = g_args.header,
            });
        }
        return;
    };
    defer e.model_free(model);

    if (terminal.isTty(1)) {
        var lv: pager.LiveView = undefined;
        var lv_ready = false;
        var sink = StreamSink{
            .gpa = gpa,
            .io = io_,
            .size = size,
            .spinner = &spinner,
            .lv = &lv,
            .lv_ready = &lv_ready,
            .scratch = std.heap.ArenaAllocator.init(gpa),
        };
        sink.buf.appendSlice(gpa, seed) catch {};
        const summary = llms.run(arena, io_, model, .{
            .messages = &.{.{ .role = "user", .content = user }},
            .system = SUMMARY_SYSTEM,
            .max_tokens = SUMMARY_TOKENS,
        }, &sink) catch |e2| {
            spinner.stop();
            if (lv_ready) lv.deinit();
            sink.scratch.deinit();
            kits.note("swatcat: summary failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        spinner.stop();
        kits.dbg("generate: {d} tokens\n", .{summary.generated_tokens});
        const lines = mdview.render(arena, sink.buf.items) catch |e2| {
            if (lv_ready) lv.deinit();
            sink.scratch.deinit();
            kits.note("swatcat: summary render failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        sink.scratch.deinit();
        if (lv_ready) lv.deinit();
        showPager(.{
            .title = title,
            .lang = "markdown",
            .lines = lines,
            .line_numbers = g_args.line_number,
            .header = g_args.header,
        });
    } else {
        spinner.stop();
        var cap = Capture{ .arena = arena };
        cap.buf.appendSlice(arena, seed) catch {};
        const summary = llms.run(arena, io_, model, .{
            .messages = &.{.{ .role = "user", .content = user }},
            .system = SUMMARY_SYSTEM,
            .max_tokens = SUMMARY_TOKENS,
        }, &cap) catch |e2| {
            kits.note("swatcat: summary failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        kits.dbg("generate: {d} tokens\n", .{summary.generated_tokens});
        const lines = mdview.render(arena, cap.buf.items) catch |e2| {
            kits.note("swatcat: summary render failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        showPager(.{
            .title = title,
            .lang = "markdown",
            .lines = lines,
            .line_numbers = g_args.line_number,
            .header = g_args.header,
        });
    }
}

fn csvLines(arena: std.mem.Allocator, text: []const u8, delim: u8) ![]syntax.Line {
    var rows: std.ArrayList([]const []const u8) = .empty;
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| {
        const t = std.mem.trim(u8, line, " \t\r");
        if (t.len == 0) continue;
        var cells: std.ArrayList([]const u8) = .empty;
        var cit = std.mem.splitScalar(u8, t, delim);
        while (cit.next()) |cell| try cells.append(arena, std.mem.trim(u8, cell, " \t\r"));
        try rows.append(arena, try cells.toOwnedSlice(arena));
    }
    if (rows.items.len == 0) return &.{};
    const headers = rows.items[0];
    const data = rows.items[1..];
    const aligns = try arena.alloc(tf.Align, headers.len);
    @memset(aligns, tf.Align.left);
    const rendered = try tf.renderAligned(arena, headers, aligns, data);
    var out: std.ArrayList(syntax.Line) = .empty;
    var k: usize = 0;
    var rit = std.mem.splitScalar(u8, rendered, '\n');
    while (rit.next()) |rl| : (k += 1) {
        var runs: std.ArrayList(syntax.Run) = .empty;
        const fg = if (k == 0) amber else if (k == 1) grey else ink;
        const attrs: u32 = if (k == 0) dsl.Attr.bold else 0;
        if (rl.len != 0) try runs.append(arena, .{ .bytes = rl, .fg = fg, .attrs = attrs });
        try out.append(arena, try runs.toOwnedSlice(arena));
    }
    return out.toOwnedSlice(arena);
}

fn showPager(opts: pager.Options) void {
    if (!terminal.isTty(1)) {
        for (opts.lines) |ln| {
            for (ln) |run| kits.out(run.bytes);
            kits.out("\n");
        }
        return;
    }
    const gpa = std.heap.page_allocator;
    const size = terminal.size();
    pager.run(gpa, io, size, opts) catch |e2| {
        kits.note("swatcat: pager failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
}

//NOTE: - A plain path is read through the QNX resource client (any /dev, /proc, /net object); stdin and `-- CMD` keep the streaming path.
fn readShellInput(arena: std.mem.Allocator) !?[]u8 {
    if (g_args.cmd == null and g_args.file.len != 0 and !std.mem.eql(u8, g_args.file, "-")) {
        return try kits.resource.read(arena, g_args.file, kits.resource.default_cap);
    }
    return try kits.readIfPresent(arena, optPath(g_args.file), g_args.cmd);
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
