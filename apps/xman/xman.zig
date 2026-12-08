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
const pager = @import("pager.zig");
const extract = @import("extract.zig");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

const MAX_TOKENS: i32 = 8192;
const SUMMARY_TOKENS: i32 = 512;
const LOG_BATCH_TOKENS: i32 = 128;
const ASK_TOKENS: i32 = 1024;

const SYSTEM = "You are a helpful assistant. Be concise.";
const DOC_SYSTEM = "You are a helpful document summarizer. Reply in Markdown: a one-line title, a short bulleted summary, and any table or code that matters. Be concise.";
const LOG_SYSTEM = "You are a concise log summarizer. Given a handful of log lines, reply with exactly one short sentence describing what is happening. No preamble, no bullet points, no quotes.";
const ASK_SYSTEM =
    "You are xman, a command assistant for QNX 8.0 on aarch64. The user asks in plain language. " ++
    "Reply with one or two sentences of explanation, then a final line exactly of the form `command: <one command line>`. " ++
    "Prefer the QNX utilities (pidin, slog2info, use, hogs, on, slay, etc.). " ++
    "If the command is specific to QNX (it is not a POSIX or Linux command), say so and note that it does not generalize to Linux. " ++
    "If you cannot answer safely, say so and omit the command line. Do not wrap the command in quotes or backticks.";
const ACTION_SYSTEM =
    "You are xman watching a live log on QNX 8.0 (aarch64). The user gives an ACTION. " ++
    "Each batch may contain unrelated lines. Decide whether the ACTION applies to anything in the batch. " ++
    "If it applies, reply with one short sentence and a final line exactly `command: <one command line>` to carry it out on QNX. " ++
    "If it does not apply, reply exactly: no action";

const STATUS = "xman · " ++ build_model.name ++ " · QNX aarch64le";

const DEFAULT_BATCH: usize = 10;

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);

extern "c" fn _exit(code: c_int) noreturn;
extern "c" fn popen(command: [*:0]const u8, mode: [*:0]const u8) ?*anyopaque;
extern "c" fn pclose(stream: *anyopaque) c_int;
extern "c" fn fileno(stream: *anyopaque) c_int;
extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
extern "c" fn close(fd: c_int) c_int;

const VIEW_CAP: usize = 8 << 20;
const O_RDONLY: c_int = 0;
const O_NONBLOCK: c_int = 0o200;

//TODO Read up to `cap` bytes of `path` (O_NONBLOCK), or null if it can't be opened.
fn readCapped(arena: std.mem.Allocator, path: []const u8, cap: usize) ?[]u8 {
    const z = arena.dupeSentinel(u8, path, 0) catch return null;
    const fd = open(z.ptr, O_RDONLY | O_NONBLOCK, @as(c_int, 0));
    if (fd < 0) return null;
    defer _ = close(fd);
    var out: std.ArrayList(u8) = .empty;
    var tmp: [64 * 1024]u8 = undefined;
    while (out.items.len < cap) {
        const want = @min(tmp.len, cap - out.items.len);
        const n = std.c.read(fd, &tmp, want);
        if (n <= 0) break;
        out.appendSlice(arena, tmp[0..@intCast(n)]) catch break;
    }
    return out.items;
}

//FIXME Neutral text-vs-binary decision (no QNX-resource knowledge) we should not really read a binary
fn looksBinary(b: []const u8) bool {
    if (b.len == 0) return false;
    var nul: usize = 0;
    var ctrl: usize = 0;
    var high: usize = 0;
    for (b) |c| {
        if (c == 0) {
            nul += 1;
        } else if (c < 0x20) {
            if (c != '\t' and c != '\n' and c != '\r' and c != 0x0b and c != 0x0c) ctrl += 1;
        } else if (c >= 0x80) {
            high += 1;
        }
    }
    if (nul != 0) return true;
    if (ctrl * 100 > b.len * 5) return true;
    if (std.unicode.utf8ValidateSlice(b)) return false;
    if (high * 100 > b.len * 10) return true;
    return false;
}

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
    var hv = views.xman.Views{};
    var sv = views.xman_status.Views{};

    const entry = try views.xman.build(&sc.g, root, 0, arena, .{
        .title = "xman",
        .status = STATUS,
        .body = body,
    }, &hv);
    _ = try views.xman_status.build(&sc.g, entry, 2, arena, .{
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

const Mode = enum { viewer, summary, doc, tui, ask, tail, slog2, help };

const Args = struct {
    mode: Mode = .viewer,
    doc: []const u8 = "",
    file: []const u8 = "",
    ask: []const u8 = "",
    cmd: ?[]const u8 = null,
    model: ?[]const u8 = null,
    debug: bool = false,
    line_number: bool = false,
    header: bool = false,
    run: bool = false,
    cat: bool = false,
    action: []const u8 = "",
    dry_run: bool = false,
    lines: usize = DEFAULT_BATCH,

    fn label(self: Args) []const u8 {
        if (self.cmd != null) return "<command>";
        if (self.file.len != 0 and !std.mem.eql(u8, self.file, "-")) return self.file;
        return "<stdin>";
    }
};

const USAGE =
    \\xman — open documents, summarize logs, and ask for QNX commands (QNX)
    \\
    \\  xman FILE               open FILE (document or text; `-` for stdin)
    \\  xman -- CMD ...          show the output of CMD
    \\  xman --doc FILE          render FILE as a markdown document
    \\  xman --summary FILE      summarize a document (file, stdin, or `-- CMD`)
    \\  xman --tail [FILE|N]     summarize lines: one line every N (default 10)
    \\  xman --tail FILE --action "Notify on error"
    \\                           watch FILE and act (run the model's command) when it applies
    \\  xman --slog2 [N]         live-summarize slog2info: one line every N (default 10)
    \\  xman --ask "TEXT"        ask for a QNX command (info + `command:` line)
    \\  xman --ask TEXT --run    ...then validate and run it after a y/N confirm
    \\  xman --tui               interaction harness: keys + clicks
    \\  xman --cat               pass input through unchanged (no model)
    \\
    \\  A bare `xman` with piped stdin is the same as `xman --tail`.
    \\
    \\  --action TEXT            with --tail/--slog2: act on the stream when TEXT applies
    \\  --dry-run                with --action: print the command but do not run it
    \\  --model PATH             override the GGUF baked into this executable
    \\  --line-number            show a line-number gutter
    \\  --header                 show the file/lang header
    \\  --debug                  print diagnostics to stderr
    \\  -h, --help               this text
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
        } else if (std.mem.eql(u8, a, "--cat") or std.mem.eql(u8, a, "--raw")) {
            args.cat = true;
        } else if (std.mem.eql(u8, a, "--run")) {
            args.run = true;
        } else if (std.mem.eql(u8, a, "--doc")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.doc = std.mem.span(argv[i]);
            args.mode = .doc;
        } else if (std.mem.eql(u8, a, "--ask")) {
            args.mode = .ask;
            if (i + 1 < n and argv[i + 1][0] != '-') {
                i += 1;
                args.ask = std.mem.span(argv[i]);
            }
        } else if (std.mem.eql(u8, a, "--tail")) {
            args.mode = .tail;
            if (i + 1 < n) {
                const z = std.mem.span(argv[i + 1]);
                if (isDigits(z)) {
                    i += 1;
                    args.lines = std.fmt.parseInt(usize, z, 10) catch DEFAULT_BATCH;
                } else if (z.len != 0 and z[0] != '-') {
                    i += 1;
                    args.file = z;
                }
            }
        } else if (std.mem.eql(u8, a, "--action")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.action = std.mem.span(argv[i]);
            if (args.mode == .viewer) args.mode = .tail;
        } else if (std.mem.eql(u8, a, "--dry-run") or std.mem.eql(u8, a, "--no-run")) {
            args.dry_run = true;
        } else if (std.mem.eql(u8, a, "--slog2")) {
            args.mode = .slog2;
            if (i + 1 < n and isDigits(std.mem.span(argv[i + 1]))) {
                i += 1;
                args.lines = std.fmt.parseInt(usize, std.mem.span(argv[i]), 10) catch DEFAULT_BATCH;
            }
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
    if (args.lines == 0) args.lines = DEFAULT_BATCH;
    return args;
}

fn isDigits(s: []const u8) bool {
    if (s.len == 0) return false;
    for (s) |c| if (c < '0' or c > '9') return false;
    return true;
}

var g_args: Args = undefined;

fn optPath(p: []const u8) ?[]const u8 {
    return if (p.len == 0) null else p;
}

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    kits.debug = g_args.debug;

    const size = terminal.size();
    kits.dbg("xman: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        kits.out(USAGE);
        return;
    }

    switch (g_args.mode) {
        .ask => workAsk(arena),
        .tail => runTail(arena, size),
        .slog2 => workSlog2(arena, size),
        .doc => {
            const text = kits.readInput(arena, optPath(g_args.doc), g_args.cmd) catch |e2| {
                kits.note("xman: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const lines = syntax.renderMarkdown(arena, text) catch |e2| {
                kits.note("xman: --doc failed ({s})\n", .{@errorName(e2)});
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
            kits.note("xman: --tui failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        },
        .summary => runSummary(arena, size),
        .viewer => runViewer(arena, gpa, size),
        .help => {},
    }
}

fn runViewer(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size) void {
    //HACK --cat: pass input straight through, no model.
    if (g_args.cat) {
        const text = kits.readInput(arena, optPath(g_args.file), g_args.cmd) catch |e2| {
            kits.note("xman: input failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        kits.out(text);
        return;
    }

    // NOTE: - A plain path is a document or a text file: read it, then let the content decide.
    if (g_args.cmd == null and g_args.file.len != 0 and !std.mem.eql(u8, g_args.file, "-")) {
        const path = g_args.file;
        const bytes = readCapped(arena, path, VIEW_CAP) orelse {
            kits.note("xman: input failed (OpenFailed)\n", .{});
            _exit(1);
        };
        if (extract.sniff(bytes)) |kind| {
            if (extract.extract(arena, bytes, kind)) |text| {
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
                kits.dbg("xman: extract {s} failed ({s})\n", .{ extract.kindName(kind), @errorName(e2) });
            }
        }
        if (!terminal.isTty(1)) {
            kits.out(bytes);
            return;
        }
        if (looksBinary(bytes)) {
            // FIXME No generic resource-manager profiling we do not support such things
            var buf: [256]u8 = undefined;
            const msg = std.fmt.bufPrint(&buf, "xman: {s} is binary ({d} bytes); use --cat to dump it\n", .{ path, bytes.len }) catch "xman: binary file\n";
            kits.note("{s}", .{msg});
            return;
        }
        showPager(.{
            .title = path,
            .lang = bannerFor(path),
            .lines = renderText(arena, path, bytes),
            .line_numbers = g_args.line_number,
            .header = g_args.header,
        });
        return;
    }

    //MARK: - No file, no command: piped stdin becomes a rolling summary; a tty shows the shell stub.
    if (!terminal.isTty(0)) {
        rollingSummarize(arena, size, 0, g_args.lines, "<stdin>", g_args.action, false, g_args.dry_run);
        return;
    }
    renderShell(arena, gpa, size, "<shell>", "waiting for input…\n\npipe a document or a log, or try:\n  xman --tui\n  xman --ask \"list the top processes by cpu\"") catch |e2| {
        kits.note("xman: shell failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
}

fn runSummary(arena: std.mem.Allocator, size: terminal.Size) void {
    const path = g_args.file;
    const is_path = g_args.cmd == null and path.len != 0 and !std.mem.eql(u8, path, "-");
    if (is_path) {
        const bytes = readCapped(arena, path, VIEW_CAP) orelse {
            kits.note("xman: input failed (OpenFailed)\n", .{});
            _exit(1);
        };
        //TODO: Summarise the extracted text of a document, not its raw bytes.
        if (extract.sniff(bytes)) |kind| {
            if (extract.extract(arena, bytes, kind)) |text| {
                if (text.len != 0) {
                    summarizeText(arena, size, "summary", text);
                    return;
                }
            } else |e2| {
                kits.dbg("xman: extract {s} failed ({s})\n", .{ extract.kindName(kind), @errorName(e2) });
            }
        }
        if (looksBinary(bytes)) {
            kits.note("xman: --summary only summarizes documents and slog2info\n", .{});
            _exit(1);
        }
        summarizeText(arena, size, "summary", bytes);
        return;
    }
    const text = kits.readInput(arena, optPath(path), g_args.cmd) catch |e2| {
        kits.note("xman: input failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
    summarizeText(arena, size, "summary", text);
}

// MARK: - slog2 + rolling tail summaries

fn runTail(arena: std.mem.Allocator, size: terminal.Size) void {
    if (g_args.file.len != 0 and !std.mem.eql(u8, g_args.file, "-")) {
        const src = kits.sourceFile(arena, g_args.file) catch |e2| {
            kits.note("xman: --tail cannot open {s} ({s})\n", .{ g_args.file, @errorName(e2) });
            _exit(1);
        };
        defer src.close();
        rollingSummarize(arena, size, src.fd, g_args.lines, g_args.file, g_args.action, true, g_args.dry_run);
    } else {
        rollingSummarize(arena, size, 0, g_args.lines, "<stdin>", g_args.action, false, g_args.dry_run);
    }
}

fn workSlog2(arena: std.mem.Allocator, size: terminal.Size) void {
    const src = kits.sourceCommand(arena, "slog2info -w -S") catch |e2| {
        kits.note("xman: --slog2 failed to start slog2info ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
    defer src.close();
    rollingSummarize(arena, size, src.fd, g_args.lines, "slog2info", g_args.action, false, g_args.dry_run);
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

fn summarizeBatch(arena: std.mem.Allocator, model: llms.Model, text: []const u8) ?[]const u8 {
    var cap = Capture{ .arena = arena };
    const user = std.fmt.allocPrint(arena, "Summarize the following log lines in one short sentence:\n---\n{s}", .{text}) catch return null;
    _ = llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = user }},
        .system = LOG_SYSTEM,
        .max_tokens = LOG_BATCH_TOKENS,
    }, &cap) catch return null;
    const line = std.mem.trim(u8, cap.buf.items, " \t\r\n");
    return if (line.len == 0) null else line;
}

fn actOnBatch(arena: std.mem.Allocator, model: llms.Model, action: []const u8, text: []const u8) ?[]const u8 {
    var cap = Capture{ .arena = arena };
    const user = std.fmt.allocPrint(arena, "ACTION: {s}\n\nLOG LINES:\n{s}\n---\nSome lines may be unrelated. If the ACTION applies to any of these lines, reply with a short note and a final `command:` line; otherwise reply exactly: no action", .{ action, text }) catch return null;
    _ = llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = user }},
        .system = ACTION_SYSTEM,
        .max_tokens = 256,
    }, &cap) catch return null;
    const resp = std.mem.trim(u8, cap.buf.items, " \t\r\n");
    return if (resp.len == 0) null else resp;
}

/// Read `fd` incrementally; every `batch` completed lines, summarize (or act, when an action is set).
fn rollingSummarize(arena: std.mem.Allocator, size: terminal.Size, fd: c_int, batch: usize, label: []const u8, action: []const u8, follow: bool, dry_run: bool) void {
    _ = size;
    const n_batch = if (batch == 0) DEFAULT_BATCH else batch;
    const system = if (action.len != 0) ACTION_SYSTEM else LOG_SYSTEM;

    var spinner = kits.Spinner{};
    spinner.start();
    const model = kits.loadModel(arena, system, g_args.model, MAX_TOKENS) orelse {
        spinner.stop();
        kits.note("xman: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        _exit(1);
    };
    spinner.stop();
    defer e.model_free(model);

    if (action.len != 0) {
        kits.note("xman: watching {s} every {d} lines, action: {s}\n", .{ label, n_batch, action });
    } else {
        kits.dbg("xman: summarizing every {d} lines from {s}\n", .{ n_batch, label });
    }

    var pending: std.ArrayList(u8) = .empty; // bytes with no newline yet
    var group: std.ArrayList(u8) = .empty; // accumulated full lines for the current batch
    var count: usize = 0;
    var batches: usize = 0;
    var tmp: [4096]u8 = undefined;

    while (true) {
        const n = std.c.read(fd, &tmp, tmp.len);
        if (n < 0) continue;
        if (n == 0) {
            if (follow) {
                std.Io.sleep(io, .fromMilliseconds(200), .awake) catch {};
                continue;
            }
            break;
        }
        pending.appendSlice(arena, tmp[0..@intCast(n)]) catch {};

        var start: usize = 0;
        while (std.mem.indexOfScalarPos(u8, pending.items, start, '\n')) |nl| {
            group.appendSlice(arena, pending.items[start .. nl + 1]) catch {};
            count += 1;
            start = nl + 1;
            if (count >= n_batch) {
                emitBatch(arena, model, group.items, &batches, action, dry_run);
                group = .empty;
                count = 0;
            }
        }
        if (start != 0) {
            const rest = pending.items.len - start;
            std.mem.copyForwards(u8, pending.items[0..rest], pending.items[start..]);
            pending.shrinkRetainingCapacity(rest);
        }
    }

    if (!follow and (group.items.len != 0 or pending.items.len != 0)) {
        group.appendSlice(arena, pending.items) catch {};
        emitBatch(arena, model, group.items, &batches, action, dry_run);
    }
    kits.dbg("xman: {d} batches\n", .{batches});
}

fn emitBatch(arena: std.mem.Allocator, model: llms.Model, text: []const u8, batches: *usize, action: []const u8, dry_run: bool) void {
    batches.* += 1;
    if (action.len == 0) {
        const summary = summarizeBatch(arena, model, text) orelse "<summary unavailable>";
        kits.out(summary);
        if (summary.len == 0 or summary[summary.len - 1] != '\n') kits.out("\n");
        return;
    }
    emitAction(arena, model, action, text, dry_run);
}

fn emitAction(arena: std.mem.Allocator, model: llms.Model, action: []const u8, text: []const u8, dry_run: bool) void {
    const resp = actOnBatch(arena, model, action, text) orelse return;
    if (std.ascii.eqlIgnoreCase(resp, "no action")) {
        kits.dbg("xman: no action\n", .{});
        return;
    }
    kits.note("xman: action [{s}]: {s}\n", .{ action, resp });
    const c = extractCommand(resp) orelse return;
    if (looksDangerous(c)) {
        kits.note("xman: skipping unsafe action: {s}\n", .{c});
        return;
    }
    const bin = firstToken(c);
    if (bin.len != 0 and !binaryExists(arena, bin)) {
        kits.note("xman: '{s}' not on PATH; not acting\n", .{bin});
        return;
    }
    if (dry_run) {
        kits.note("xman: would run: {s}\n", .{c});
        return;
    }
    kits.note("xman: running: {s}\n", .{c});
    execCommand(arena, c);
}

// MARK: - ask

fn workAsk(arena: std.mem.Allocator) void {
    var question = g_args.ask;
    if (question.len == 0) {
        if (terminal.isTty(0)) {
            kits.note("xman: --ask needs a question\n", .{});
            _exit(2);
        }
        question = kits.readStdinTrimmed(arena) catch "";
    }
    const clean = sanitizeQuestion(arena, question);
    if (clean.len == 0) {
        kits.note("xman: empty question after sanitisation\n", .{});
        _exit(2);
    }
    kits.dbg("xman: ask={s}\n", .{clean});

    var spinner = kits.Spinner{};
    spinner.start();
    const model = kits.loadModel(arena, ASK_SYSTEM, g_args.model, ASK_TOKENS) orelse {
        spinner.stop();
        kits.note("xman: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        _exit(1);
    };
    spinner.stop();
    defer e.model_free(model);

    var cap = Capture{ .arena = arena };
    _ = llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = clean }},
        .system = ASK_SYSTEM,
        .max_tokens = ASK_TOKENS,
    }, &cap) catch |e2| {
        kits.note("xman: ask failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };

    const answer = std.mem.trim(u8, cap.buf.items, " \t\r\n");
    const cmd = extractCommand(answer);

    if (terminal.isTty(1)) {
        const lines = syntax.renderMarkdown(arena, answer) catch |e2| {
            kits.note("xman: render failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        showPager(.{
            .title = "xman --ask",
            .lang = "markdown",
            .lines = lines,
            .line_numbers = false,
            .header = false,
        });
    } else {
        kits.out(answer);
        kits.out("\n");
    }

    const c = cmd orelse return;
    if (!g_args.run) return;

    if (looksDangerous(c)) {
        kits.note("xman: refusing to run (shell control characters): {s}\n", .{c});
        return;
    }
    const bin = firstToken(c);
    if (bin.len != 0 and !binaryExists(arena, bin)) {
        kits.note("xman: '{s}' is not on PATH; not running\n", .{bin});
        return;
    }
    if (!confirm()) return;
    kits.note("xman: running: {s}\n", .{c});
    execCommand(arena, c);
}

fn sanitizeQuestion(arena: std.mem.Allocator, q: []const u8) []const u8 {
    var out: std.ArrayList(u8) = .empty;
    var space = false;
    for (q) |c| {
        const keep = std.ascii.isAlphanumeric(c) or c == ' ' or c == '\t' or
            c == '.' or c == ',' or c == '?' or c == '-' or c == '_' or c == ':' or c == '/';
        if (keep) {
            if (c == ' ' or c == '\t') {
                if (!space and out.items.len != 0) out.append(arena, ' ') catch {};
                space = true;
            } else {
                out.append(arena, c) catch {};
                space = false;
            }
        } else if (!space and out.items.len != 0) {
            out.append(arena, ' ') catch {};
            space = true;
        }
    }
    return std.mem.trim(u8, out.items, " ");
}

fn startsWithIgnoreCase(hay: []const u8, needle: []const u8) bool {
    if (hay.len < needle.len) return false;
    return std.ascii.eqlIgnoreCase(hay[0..needle.len], needle);
}

fn extractCommand(answer: []const u8) ?[]const u8 {
    var it = std.mem.splitScalar(u8, answer, '\n');
    var found: ?[]const u8 = null;
    while (it.next()) |line| {
        const t = std.mem.trim(u8, line, " \t\r");
        if (startsWithIgnoreCase(t, "command:")) {
            var rest = std.mem.trim(u8, t["command:".len..], " \t");
            rest = std.mem.trim(u8, rest, "`");
            if (rest.len != 0) found = rest;
        }
    }
    return found;
}

fn firstToken(cmd: []const u8) []const u8 {
    const t = std.mem.trim(u8, cmd, " \t");
    var i: usize = 0;
    while (i < t.len and t[i] != ' ' and t[i] != '\t') i += 1;
    return t[0..i];
}

fn looksDangerous(cmd: []const u8) bool {
    for (cmd) |c| {
        switch (c) {
            ';', '&', '`', '$', '\n', '\r', '>', '<' => return true,
            else => {},
        }
    }
    return false;
}

fn binaryExists(arena: std.mem.Allocator, name: []const u8) bool {
    const cmd = std.fmt.allocPrintSentinel(arena, "command -v {s} 2>/dev/null", .{name}, 0) catch return false;
    const fp = popen(cmd.ptr, "r") orelse return false;
    defer _ = pclose(fp);
    var buf: [256]u8 = undefined;
    const n = std.c.read(fileno(fp), &buf, buf.len);
    return n > 0;
}

fn confirm() bool {
    kits.err("xman: run? [y/N] ");
    var buf: [16]u8 = undefined;
    const n = std.c.read(0, &buf, buf.len);
    if (n <= 0) return false;
    for (buf[0..@intCast(n)]) |ch| {
        if (ch == 'y' or ch == 'Y') return true;
    }
    return false;
}

fn execCommand(arena: std.mem.Allocator, cmd: []const u8) void {
    const z = arena.dupeSentinel(u8, cmd, 0) catch return;
    const fp = popen(z.ptr, "r") orelse {
        kits.note("xman: popen failed\n", .{});
        return;
    };
    defer _ = pclose(fp);
    var buf: [4096]u8 = undefined;
    while (true) {
        const n = std.c.read(fileno(fp), &buf, buf.len);
        if (n <= 0) break;
        kits.out(buf[0..@intCast(n)]);
    }
    kits.out("\n");
}

// MARK: - one-shot summary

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
        const lines = syntax.renderMarkdown(a, self.buf.items) catch return;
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
            kits.note("xman: table failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
    }
    return syntax.highlight(arena, syntax.detect(path), body) catch |e2| {
        kits.note("xman: highlight failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
}

fn summarizeText(arena: std.mem.Allocator, size: terminal.Size, title: []const u8, text: []const u8) void {
    const user = std.fmt.allocPrint(arena, "Summarise the following document. Reply in Markdown: a one-line title, a short bulleted summary, and any table or code that matters. Be concise.\n\n---\n{s}", .{text}) catch text;
    streamSummary(arena, size, title, user);
}

fn streamSummary(arena: std.mem.Allocator, size: terminal.Size, title: []const u8, user: []const u8) void {
    const gpa = std.heap.page_allocator;
    var spinner = kits.Spinner{};
    spinner.start();
    const model = kits.loadModel(arena, DOC_SYSTEM, g_args.model, MAX_TOKENS) orelse {
        spinner.stop();
        kits.note("xman: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    if (terminal.isTty(1)) {
        var lv: pager.LiveView = undefined;
        var lv_ready = false;
        var sink = StreamSink{
            .gpa = gpa,
            .io = io,
            .size = size,
            .spinner = &spinner,
            .lv = &lv,
            .lv_ready = &lv_ready,
            .scratch = std.heap.ArenaAllocator.init(gpa),
        };
        const summary = llms.run(arena, io, model, .{
            .messages = &.{.{ .role = "user", .content = user }},
            .system = DOC_SYSTEM,
            .max_tokens = SUMMARY_TOKENS,
        }, &sink) catch |e2| {
            spinner.stop();
            if (lv_ready) lv.deinit();
            sink.scratch.deinit();
            kits.note("xman: summary failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        spinner.stop();
        kits.dbg("generate: {d} tokens\n", .{summary.generated_tokens});
        const lines = syntax.renderMarkdown(arena, sink.buf.items) catch |e2| {
            if (lv_ready) lv.deinit();
            sink.scratch.deinit();
            kits.note("xman: summary render failed ({s})\n", .{@errorName(e2)});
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
        const summary = llms.run(arena, io, model, .{
            .messages = &.{.{ .role = "user", .content = user }},
            .system = DOC_SYSTEM,
            .max_tokens = SUMMARY_TOKENS,
        }, &cap) catch |e2| {
            kits.note("xman: summary failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        kits.dbg("generate: {d} tokens\n", .{summary.generated_tokens});
        kits.out(cap.buf.items);
        kits.out("\n");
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
        kits.note("xman: pager failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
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
        kits.err("xman: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
