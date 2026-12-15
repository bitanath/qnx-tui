const std = @import("std");
const e = @import("agents");
const dsl = @import("dsl");
const views = @import("views");
const terminal = @import("terminal");
const kits = @import("kits");
const build_model = @import("model");
const tf = @import("table_format");
const syntax = @import("syntax.zig");
const pager = @import("pagers.zig");
const extract = @import("extract.zig");
const cascade = @import("cascade.zig");
const session = @import("session");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

const DECISION_TOKENS: i32 = 8; //HACK  cap each task tightly since Commands are a handful of tokens and decisions ignore max_tokens and never generate

/// *Model, derived the same way interface/app/llms.zig does (the struct is private to agents).
const ModelPtr = @typeInfo(@typeInfo(@TypeOf(e.model_create)).@"fn".return_type.?).optional.child;

const STATUS = "xman · " ++ build_model.name ++ " · QNX aarch64le";

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);

extern "c" fn _exit(code: c_int) noreturn;
extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
extern "c" fn close(fd: c_int) c_int;
extern "c" fn write(fd: c_int, buf: [*]const u8, n: usize) isize;
extern "c" fn access(path: [*:0]const u8, mode: c_int) c_int;
extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

const VIEW_CAP: usize = 8 << 20;
const O_RDONLY: c_int = 0;
const O_NONBLOCK: c_int = 0o200;
const F_OK: c_int = 0;
const O_WRONLY: c_int = 0o1;
const O_CREAT: c_int = 0o400;
const O_TRUNC: c_int = 0o1000;

extern "c" fn signal(sig: c_int, handler: ?*const fn (c_int) callconv(.c) void) ?*const fn (c_int) callconv(.c) void;
const SIGILL: c_int = 4;
const SIGABRT: c_int = 6;
const SIGFPE: c_int = 8;
const SIGBUS: c_int = 10;
const SIGSEGV: c_int = 11;

var g_crash_fd: c_int = -1; //XXX The fatal-signal handler records the signal to /data/qnxgui/xman.log (and everything else goes to slog2)

fn crashWrite(s: []const u8) void {
    if (g_crash_fd >= 0) _ = std.c.write(g_crash_fd, s.ptr, s.len);
}

fn fatalSignal(sig: c_int) callconv(.c) void {
    var buf: [48]u8 = undefined;
    crashWrite(std.fmt.bufPrint(&buf, "xman: FATAL signal {d}\n", .{sig}) catch "xman: FATAL signal\n");
    _exit(128 + sig);
}

fn initDiag(argv: [*]const [*:0]const u8, argc: c_int) void {
    g_crash_fd = open("/data/qnxgui/xman.log", O_WRONLY | O_CREAT | O_TRUNC, @as(c_int, 0o644));
    _ = signal(SIGSEGV, fatalSignal);
    _ = signal(SIGBUS, fatalSignal);
    _ = signal(SIGABRT, fatalSignal);
    _ = signal(SIGILL, fatalSignal);
    _ = signal(SIGFPE, fatalSignal);
    kits.logInit("xman");
    var lb: [256]u8 = undefined;
    var n: usize = 0;
    const cnt: usize = @intCast(argc);
    var i: usize = 0;
    while (i < cnt) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (n + 1 >= lb.len) break;
        const use = @min(a.len, lb.len - 1 - n);
        @memcpy(lb[n .. n + use], a[0..use]);
        n += use;
        if (i + 1 < cnt and n + 1 < lb.len) {
            lb[n] = ' ';
            n += 1;
        }
    }
    crashWrite(lb[0..n]);
    crashWrite("\n");
    kits.log(kits.slog2.Severity.info, "xman: start: {s}", .{lb[0..n]});
}

//FIXME Read up to `cap` bytes of `path` (O_NONBLOCK) usually 8MB filesize or null if it can't be opened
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

fn pathIsFile(arena: std.mem.Allocator, path: []const u8) bool {
    if (std.mem.eql(u8, path, "-")) return true;
    const z = arena.dupeSentinel(u8, path, 0) catch return false;
    return access(z.ptr, F_OK) == 0;
}

fn looksBinary(b: []const u8) bool {
    if (b.len == 0) return false;
    var nul: usize = 0;
    var ctrl: usize = 0;
    for (b) |c| {
        if (c == 0) {
            nul += 1;
        } else if (c < 0x20) {
            if (c != '\t' and c != '\n' and c != '\r' and c != 0x0b and c != 0x0c) ctrl += 1;
        }
    }
    if (nul != 0) return true;
    if (ctrl * 100 > b.len * 5) return true;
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

const ShellCtx = struct {
    hv: views.xman.Views = .{},
    hd: views.header.Views = .{},
    ft: views.foot.Views = .{},

    pub fn handleKey(self: *ShellCtx, s: *session.Session, key: terminal.Key) bool {
        switch (key) {
            .esc, .ctrl_c, .ctrl_q => return false,
            .char => |c| if (c == 'q') return false,
            .mouse => |m| return self.handleMouse(s, m),
            else => {},
        }
        return true;
    }

    fn handleMouse(self: *ShellCtx, s: *session.Session, m: terminal.Mouse) bool {
        if (!m.press or m.wheel) return true;
        const x: f32 = @floatFromInt(m.x -| 1);
        const y: f32 = @floatFromInt(m.y -| 1);
        if (session.hit(s.ui(), self.ft.chip_quit, x, y)) return false;
        return true;
    }
};

fn renderShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, label: []const u8, body: []const u8) !void {
    kits.log(kits.slog2.Severity.info, "xman: shell start {d}x{d}", .{ size.w, size.h });
    var s = try session.Session.open(gpa, io, size);
    defer s.deinit();

    const root = try s.root();
    var ctx = ShellCtx{};
    const entry = try views.xman.build(s.ui(), root, 0, arena, .{
        .body = body,
    }, &ctx.hv);
    _ = try views.header.build(s.ui(), entry, 0, arena, .{
        .title = "xman",
        .status = STATUS,
    }, &ctx.hd);
    _ = try views.foot.build(s.ui(), entry, 2, arena, .{
        .path = label,
        .lines = try std.fmt.allocPrint(arena, "{d}", .{countLines(body)}),
        .bytes = try std.fmt.allocPrint(arena, "{d}", .{body.len}),
    }, &ctx.ft);

    try session.loop(ShellCtx, &s, &ctx, bg);
}

const Mode = enum { viewer, ask, help, capture };

const Args = struct {
    mode: Mode = .viewer,
    doc: []const u8 = "",
    file: []const u8 = "",
    ask: []const u8 = "",
    model: ?[]const u8 = null,
    debug: bool = false,
    line_number: bool = false,
    header: bool = false,
    force_doc: bool = false,
    print_command: bool = false, //TODO Ask mode that writes only the chosen command to stdout
    capture_examples: []const u8 = "",
    capture_out: []const u8 = "",

    fn label(self: Args) []const u8 {
        if (self.file.len != 0 and !std.mem.eql(u8, self.file, "-")) return self.file;
        return "<stdin>";
    }
};

const USAGE =
    \\xman — view text and documents, and look up QNX commands (QNX)
    \\
    \\  xman FILE                 view FILE (plain text, or docx/pptx/pdf)
    \\  xman --doc FILE           force FILE to be treated as a document
    \\  xman COMMAND              show COMMAND's man page (Markdown help)
    \\  xman "PLAIN TEXT"         look up the best-fit QNX command for the text
    \\  xman word1 word2 ...      same (more than one argument is a lookup)
    \\  xman --ask "TEXT"         explicit command lookup
    \\  xman --print-command TEXT  lookup, print only the command (or NOT_CONVINCED)
    \\
    \\  Help and lookups render Markdown. Press Enter to exit and drop the chosen
    \\  command at the shell prompt, ready to run; xman never runs it for you.
    \\
    \\  --model PATH              override the GGUF baked into this executable
    \\  --line-number             show a line-number gutter
    \\  --header                  show the file/lang header
    \\  --debug                   print diagnostics
    \\  --capture-features EX.jsonl OUT.bin
    \\                            dump model per-token hidden features for the
    \\                            decision-head feature set (Python: python/plato-key/)
    \\  -h, --help                this text
    \\  Ctrl+T                    translate the currently displayed page
    \\
;

fn isDigits(s: []const u8) bool {
    if (s.len == 0) return false;
    for (s) |c| if (c < '0' or c > '9') return false;
    return true;
}

var g_args: Args = undefined;

fn parseArgs(argv: [*]const [*:0]const u8, argc: c_int) !Args {
    var args = Args{};
    const n: usize = @intCast(argc);
    var positionals: std.ArrayList([*:0]const u8) = .empty;
    const a = std.heap.page_allocator;
    var i: usize = 1;
    var explicit_ask = false;
    while (i < n) : (i += 1) {
        const arg = std.mem.span(argv[i]);
        if (std.mem.eql(u8, arg, "--capture-features")) {
            if (i + 2 >= n) return error.BadArgs;
            args.mode = .capture;
            i += 1;
            args.capture_examples = std.mem.span(argv[i]);
            i += 1;
            args.capture_out = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, arg, "--model")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.model = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, arg, "--debug")) {
            args.debug = true;
        } else if (std.mem.eql(u8, arg, "--line-number")) {
            args.line_number = true;
        } else if (std.mem.eql(u8, arg, "--header")) {
            args.header = true;
        } else if (std.mem.eql(u8, arg, "--doc")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.doc = std.mem.span(argv[i]);
            args.force_doc = true;
        } else if (std.mem.eql(u8, arg, "--ask")) {
            explicit_ask = true;
            args.mode = .ask;
            if (i + 1 < n and argv[i + 1][0] != '-') {
                i += 1;
                args.ask = std.mem.span(argv[i]);
            }
        } else if (std.mem.eql(u8, arg, "--print-command")) {
            explicit_ask = true;
            args.print_command = true;
            args.mode = .ask;
            if (i + 1 < n and argv[i + 1][0] != '-') {
                i += 1;
                args.ask = std.mem.span(argv[i]);
            }
        } else if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
            args.mode = .help;
        } else if (arg.len != 0 and arg[0] == '-') {
            return error.BadArgs;
        } else {
            positionals.append(a, argv[i]) catch return error.BadArgs;
        }
    }

    if (args.mode == .help) return args;

    if (explicit_ask) {
        if (args.ask.len == 0 and positionals.items.len != 0) {
            args.ask = kits.joinArgs(a, positionals.items) catch "";
        }
        return args;
    }

    if (args.force_doc) return args;

    //TODO Dispatch: one existing path is a file; anything else (or >1 word) is a lookup.
    if (positionals.items.len == 1 and pathIsFile(a, std.mem.span(positionals.items[0]))) {
        args.file = std.mem.span(positionals.items[0]);
        return args;
    }
    if (positionals.items.len >= 1) {
        args.mode = .ask;
        args.ask = kits.joinArgs(a, positionals.items) catch "";
        return args;
    }
    return args; //NOTE no positionals: viewer on stdin / shell stub
}

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    kits.debug = g_args.debug;
    if (g_args.model) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return;
        if (setenv("QNX_AGENT_MODEL_QWEN", z.ptr, 1) != 0) {
            kits.note("xman: cannot set model override\n", .{});
            return;
        }
    }

    const size = terminal.size();
    kits.dbg("xman: terminal {d}x{d}\n", .{ size.w, size.h });

    switch (g_args.mode) {
        .help => kits.out(USAGE),
        .ask => workAsk(arena),
        .viewer => runViewer(arena, gpa, size),
        .capture => workCapture(arena),
    }
}

// MARK: - viewer: plain text and documents

fn runViewer(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size) void {
    const path = if (g_args.force_doc) g_args.doc else g_args.file;
    kits.log(kits.slog2.Severity.info, "xman: viewer path={s} tty={d}", .{ path, @as(u8, @intFromBool(terminal.isTty(1))) });

    //NOTE Piped stdin with no file is plain text
    if (path.len == 0 or std.mem.eql(u8, path, "-")) {
        var in: std.ArrayList(u8) = .empty;
        var tmp: [64 * 1024]u8 = undefined;
        while (true) {
            const n = std.c.read(0, &tmp, tmp.len);
            if (n <= 0) break;
            in.appendSlice(arena, tmp[0..@intCast(n)]) catch break;
        }
        if (!terminal.isTty(1)) {
            kits.out(in.items);
            return;
        }
        if (in.items.len == 0) {
            renderShell(arena, gpa, size, "<shell>", "waiting for input…\n\nxman FILE to view a file\nxman \"plain text\" to look up a command\n") catch |e2| {
                kits.note("xman: shell failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            return;
        }
        showText(arena, "<stdin>", in.items);
        return;
    }

    const bytes = readCapped(arena, path, VIEW_CAP) orelse {
        kits.note("xman: cannot open {s}\n", .{path});
        _exit(1);
    };

    //NOTE Documents: extract, then show pager
    if (extract.sniff(bytes)) |kind| {
        if (extract.document(arena, bytes, kind)) |doc| {
            if (doc.pages.len != 0) {
                showExtractedDocument(arena, path, doc);
                return;
            }
        } else |e2| {
            kits.dbg("xman: extract {s} failed ({s})\n", .{ extract.kindName(kind), @errorName(e2) });
        }
    }

    if (looksBinary(bytes)) {
        var buf: [256]u8 = undefined;
        const msg = std.fmt.bufPrint(&buf, "xman: {s} looks binary ({d} bytes)\n", .{ path, bytes.len }) catch "xman: binary file\n";
        kits.note("{s}", .{msg});
        return;
    }
    showText(arena, path, bytes);
}

fn showText(arena: std.mem.Allocator, path: []const u8, body: []const u8) void {
    const display = extract.formatJsonPath(arena, path, body) catch |e2| blk: {
        kits.dbg("xman: JSON formatting failed for {s} ({s}); showing source\n", .{ path, @errorName(e2) });
        break :blk body;
    };
    if (!terminal.isTty(1)) {
        kits.out(display);
        return;
    }
    _ = showPager(.{
        .title = path,
        .lang = bannerFor(path),
        .lines = renderText(arena, path, display),
        .line_numbers = g_args.line_number,
        .header = g_args.header,
        .md = display,
        .translation_markdown = std.mem.eql(u8, bannerFor(path), "markdown"),
        .translation_language = syntax.detect(path),
        .translation_policy = if (extract.isJsonPath(path)) .json else if (syntax.isMarkup(syntax.detect(path))) .markdown else .prose,
    });
}

fn showExtractedDocument(arena: std.mem.Allocator, path: []const u8, doc: extract.Document) void {
    const markdown = extract.renderDocumentMarkdown(arena, doc) catch {
        kits.note("xman: could not format extracted document\n", .{});
        return;
    };
    if (!terminal.isTty(1)) {
        kits.out(markdown);
        if (markdown.len == 0 or markdown[markdown.len - 1] != '\n') kits.out("\n");
        return;
    }
    const pages = arena.alloc(pager.SourcePage, doc.pages.len) catch {
        kits.out(markdown);
        return;
    };
    for (doc.pages, 0..) |page, index| {
        const page_markdown = std.fmt.allocPrint(arena, "# {s}\n\n{s}", .{ page.title, page.markdown }) catch {
            kits.out(markdown);
            return;
        };
        pages[index] = .{
            .title = page.title,
            .markdown = page_markdown,
            .lines = syntax.renderMarkdown(arena, page_markdown) catch |e2| {
                kits.dbg("xman: page {d} Markdown render failed ({s})\n", .{ index + 1, @errorName(e2) });
                kits.out(markdown);
                return;
            },
        };
    }
    _ = showPager(.{
        .title = path,
        .lang = "markdown",
        .lines = &.{},
        .line_numbers = g_args.line_number,
        .header = g_args.header,
        .source_pages = pages,
        .justify = true,
        .md = markdown,
        .translation_policy = .document,
    });
}

// MARK: - ask: frozen Qwen backbone with a supervised decision-only head

fn noticeMessage(a: std.mem.Allocator, page: []const u8) []const u8 {
    var w = page;
    if (std.mem.indexOfScalar(u8, w, ',')) |c| w = w[0..c];
    w = std.mem.trim(u8, w, " \t");
    if (w.len == 0) return "Not sure which QNX utility fits - try rephrasing, or name the utility directly.";
    return std.fmt.allocPrint(a, "Not sure this is {s} - try rephrasing, or run xman {s} to read its manual.", .{ w, w }) catch "Not sure this is the right utility - try rephrasing.";
}

fn loadDecisionModel() ?ModelPtr {
    if (!pager.modelOverrideValid()) return null;
    return e.model_create_ex_named("qwen", STATUS, DECISION_TOKENS, 0.0, 0.0, 0);
}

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
    kits.log(kits.slog2.Severity.info, "xman: ask \"{s}\"", .{clean});

    var db_len: usize = 0;
    const db = e.model_blob("cmds", &db_len) orelse {
        kits.note("xman: command database (cmds blob) is missing; rebuild with the DB baked in\n", .{});
        _exit(1);
    };

    var spinner = kits.Spinner{}; //NOTE intermediate spinner for the whole lookup: model load, decisions and Markdown render.
    if (!g_args.print_command) spinner.start();

    // HACK Fast path: an exact utility name (`xman mount`) shows the full man page straight from the database
    if (std.mem.indexOfAny(u8, clean, " \t") == null) {
        var mbuf: std.ArrayList(u8) = .empty;
        if (cascade.renderManPage(db[0..db_len], clean, &mbuf, arena)) |paste| {
            if (g_args.print_command) return printResult(paste);
            showMarkdown(arena, mbuf.items, paste, null, &spinner);
            return;
        }
    }

    // Qwen selects the utility; formatting remains deterministic and DB-grounded.
    const model = loadDecisionModel() orelse {
        spinner.stop();
        kits.note("xman: Qwen model_create failed (set --model or $QNX_AGENT_MODEL_QWEN)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);
    if (!e.model_is_decision(model)) {
        // An explicitly supplied headless model permits deterministic retrieval only.
        const nm = e.model_name(model)[0..e.model_name_len(model)];
        kits.log(kits.slog2.Severity.warning, "xman: {s} has no decision head; using deterministic retrieval only", .{nm});
        var buf: std.ArrayList(u8) = .empty;
        const ans = cascade.askGen(db[0..db_len], clean, &buf, arena, null, g_args.debug) catch |err| {
            spinner.stop();
            kits.note("xman: lookup failed: {s}\n", .{cascade.errorMessage(err)});
            _exit(1);
        };
        if (g_args.print_command) return printResult(ans.paste);
        showMarkdown(arena, buf.items, ans.paste, null, &spinner);
        return;
    }

    var buf: std.ArrayList(u8) = .empty;
    const ans = cascade.askGlide(model, db[0..db_len], clean, &buf, arena, null, g_args.debug) catch |err| {
        spinner.stop();
        kits.note("xman: lookup failed: {s}\n", .{cascade.errorMessage(err)});
        _exit(1);
    };
    //NOTE Not convinced: use the heuristic that names the best guess and points at its manual
    const alert: ?[]const u8 = if (ans.convinced) null else if (ans.alert.len != 0) ans.alert else noticeMessage(arena, ans.page);
    if (g_args.debug and !ans.convinced) kits.note("xman: not convinced (stage): {s}\n", .{ans.alert});
    if (g_args.print_command) return printResult(ans.paste);
    showMarkdown(arena, buf.items, ans.paste, alert, &spinner);
}

fn printResult(paste: []const u8) void {
    const cmd = std.mem.trim(u8, paste, " \t\r\n");
    if (cmd.len != 0) {
        kits.out(cmd);
    } else {
        kits.out("NOT_CONVINCED");
    }
    kits.out("\n");
}

//TODO Renders Markdown into the pager and on Enter, drop `paste` to the user to reuse the command
fn showMarkdown(arena: std.mem.Allocator, md: []const u8, paste: []const u8, alert: ?[]const u8, spinner: *kits.Spinner) void {
    if (terminal.isTty(1)) {
        const lines = syntax.renderMarkdown(arena, md) catch |e2| {
            spinner.stop();
            kits.note("xman: render failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        spinner.stop();
        const al: ?pager.Alert = if (alert) |m| .{
            .variant = .warning,
            .title = "The model isn't convinced",
            .message = clipForTerminal(arena, m),
        } else null;
        if (showPager(.{
            .title = "xman",
            .lang = "markdown",
            .lines = lines,
            .line_numbers = false,
            .header = false,
            .paste = paste,
            .alert = al,
            .md = md,
            .translation_policy = .command_help,
        })) showUseCommand(paste);
    } else {
        spinner.stop();
        if (alert) |m| kits.note("xman: the model isn't convinced — {s}\n", .{m});
        kits.out(md);
        if (md.len == 0 or md[md.len - 1] != '\n') kits.out("\n");
    }
}

// NOTE Keep Alert on a single row by trim the message to roughly what fits beside icon + title
fn clipForTerminal(arena: std.mem.Allocator, msg: []const u8) []const u8 {
    const w = terminal.size().w;
    const budget: usize = if (w > 34) w - 34 else 8;
    if (msg.len <= budget) return msg;
    return std.fmt.allocPrint(arena, "{s}…", .{msg[0 .. budget - 1]}) catch msg;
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

// MARK: - rendering helpers like printing the command after decided

fn bannerFor(path: []const u8) []const u8 {
    return if (syntax.isTable(path) != null) "table" else syntax.detect(path).name();
}

fn renderText(arena: std.mem.Allocator, path: []const u8, body: []const u8) []syntax.Line {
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

fn showPager(opts: pager.Options) bool {
    if (!terminal.isTty(1)) {
        for (opts.lines) |ln| {
            for (ln) |run| kits.out(run.bytes);
            kits.out("\n");
        }
        return false;
    }
    const gpa = std.heap.page_allocator;
    const size = terminal.size();
    kits.log(kits.slog2.Severity.info, "xman: pager start lines={d} {d}x{d}", .{ opts.lines.len, size.w, size.h });
    return pager.run(gpa, io, size, opts) catch |e2| {
        kits.note("xman: pager failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
}

fn showUseCommand(cmd: []const u8) void {
    if (cmd.len == 0) return;
    kits.out("\nUse: ");
    kits.out(cmd);
    kits.out("\n\n");
}

// MARK: - capture: dump terminal-token features for decision-head evaluation
// Runs on-device with the same baked model the app uses, so Plato's Key tools
// (python/plato-key/) can evaluate the same hidden states used by decision.

fn writeAllFd(fd: c_int, bytes: []const u8) bool {
    var off: usize = 0;
    while (off < bytes.len) {
        const w = write(fd, bytes.ptr + off, bytes.len - off);
        if (w <= 0) return false;
        off += @intCast(w);
    }
    return true;
}

fn writeU32(fd: c_int, v: u32) bool {
    var b: [4]u8 = undefined;
    std.mem.writeInt(u32, &b, v, .little);
    return writeAllFd(fd, &b);
}

fn workCapture(arena: std.mem.Allocator) void {
    const CAPTURE_SET_CAP: usize = 256 << 20;
    const examples = readCapped(arena, g_args.capture_examples, CAPTURE_SET_CAP) orelse {
        kits.note("xman: cannot open {s}\n", .{g_args.capture_examples});
        _exit(1);
    };
    const model = loadDecisionModel() orelse {
        kits.note("xman: Qwen model_create failed\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    // "-" streams the binary records to stdout (no guest disk needed).
    const to_stdout = std.mem.eql(u8, g_args.capture_out, "-");
    const out_z = arena.dupeSentinel(u8, g_args.capture_out, 0) catch _exit(1);
    const fd = if (to_stdout) @as(c_int, 1) else open(out_z.ptr, O_WRONLY | O_CREAT | O_TRUNC, @as(c_int, 0o644));
    if (fd < 0) {
        kits.note("xman: cannot write {s}\n", .{g_args.capture_out});
        _exit(1);
    }
    defer if (!to_stdout) {
        _ = close(fd);
    };

    const n_layers: i32 = @intCast(e.model_n_layers(model));
    const dim_guess: usize = if (e.model_dim(model) > 0) e.model_dim(model) else 2048;
    const feats = arena.alloc(f32, 4096 * dim_guess) catch _exit(1);
    const ids = arena.alloc(i32, 8192) catch _exit(1);

    var count: usize = 0;
    var it = std.mem.splitScalar(u8, examples, '\n');
    while (it.next()) |line_raw| {
        const line = std.mem.trim(u8, line_raw, " \t\r");
        if (line.len == 0) continue;
        const parsed = std.json.parseFromSlice(std.json.Value, arena, line, .{}) catch continue;
        const obj = switch (parsed.value) {
            .object => |o| o,
            else => continue,
        };
        const prompt = switch (obj.get("prompt") orelse continue) {
            .string => |s| s,
            else => continue,
        };
        const correct: u32 = switch (obj.get("correct") orelse continue) {
            .integer => |x| @intCast(@max(x, 0)),
            else => continue,
        };
        const n_options: u32 = switch (obj.get("n_options") orelse continue) {
            .integer => |x| @intCast(@max(x, 0)),
            else => continue,
        };

        const prompt_z = arena.dupeSentinel(u8, prompt, 0) catch continue;
        const got = e.model_tokenize(model, prompt_z.ptr, ids.ptr, ids.len);
        if (got <= 0 or got > @as(isize, @intCast(ids.len))) continue;
        const t_count: usize = @intCast(got);
        if (t_count > 4096) continue;
        //NOTE site 10 = CaptureSite.res_ffn (interface/agents/constants.zig); last layer only.
        const r = e.model_features_site(model, ids.ptr, t_count, 10, n_layers - 1, n_layers - 1, 0, feats.ptr);
        if (r <= 0) continue;
        const dim: usize = @intCast(r);
        if (!writeU32(fd, @intCast(dim)) or !writeU32(fd, @intCast(t_count)) or
            !writeU32(fd, correct) or !writeU32(fd, n_options)) break;
        if (!writeAllFd(fd, std.mem.sliceAsBytes(feats[0 .. t_count * dim]))) break;
        count += 1;
        if (count % 100 == 0) kits.note("xman: captured {d} examples\n", .{count});
    }
    kits.note("xman: captured {d} examples -> {s}\n", .{ count, g_args.capture_out });
}

fn workThread() void {
    work();
}

export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    g_args = parseArgs(argv, argc) catch {
        kits.out(USAGE);
        return 2;
    };
    initDiag(argv, argc);
    const t = std.Thread.spawn(.{ .stack_size = 1 << 29 }, workThread, .{}) catch {
        kits.err("xman: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
