const std = @import("std");
const e = @import("agents");
const dsl = @import("dsl");
const views = @import("views");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const kits = @import("kits");
const build_model = @import("model");
const llms = @import("llms");
const tf = @import("table_format");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

const MAX_TOKENS: i32 = 8192;
const SYSTEM = "You are a helpful assistant. Be concise and precise with your responses.";

const STATUS = "oxtail · " ++ build_model.name ++ " · QNX aarch64le";

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);

extern "c" fn _exit(code: c_int) noreturn;

fn countLines(text: []const u8) usize {
    if (text.len == 0) return 0;
    var n: usize = 0;
    for (text) |c| {
        if (c == '\n') n += 1;
    }
    return if (text[text.len - 1] == '\n') n else n + 1;
}

fn renderShell(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, text: []const u8) !void {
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
        .lines = try std.fmt.allocPrint(arena, "{d}", .{countLines(text)}),
        .rules = "0",
        .actions = "0",
    }, &sv);

    if (hv.stream) |node| try sc.g.setFgText(node, text, ink);

    // TODO: tail `text` live, match rules, dispatch actions, update sv.{rules,actions}.
    kits.outFrame(scene_mod.renderFrame(&sc, arena, bg));
}

fn renderCsv(arena: std.mem.Allocator, gpa: std.mem.Allocator, size: terminal.Size, label: []const u8, aligned: []const u8) !void {
    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();
    const root = try scene_mod.root(&sc.g);
    var v = views.csv.Views{};
    _ = try views.csv.build(&sc.g, root, 0, arena, .{ .title = "table", .subtitle = label }, &v);
    const content = v.content orelse return error.NoContent;
    try sc.g.setFgText(try sc.g.node(.text, content, 0), aligned, ink);
    kits.outFrame(scene_mod.renderFrame(&sc, arena, bg));
}

fn runSlog2(arena: std.mem.Allocator, limit: usize) !void {
    const records = try kits.slog2.parseAll(arena, null, limit);
    var buf: std.ArrayList(u8) = .empty;
    for (records) |r| {
        const line = try std.fmt.allocPrint(arena, "{s}\t{s}\t{s}\n", .{
            kits.slog2.severityName(r.severity), r.buffer, r.payload,
        });
        try buf.appendSlice(arena, line);
    }
    kits.out(buf.items);
    kits.dbg("oxtail: slog2 {d} records\n", .{records.len});
}

const FollowCtx = struct {
    ring: *kits.tail.LineRing,
    fn on(self: *FollowCtx, chunk: []const u8) bool {
        self.ring.push(chunk) catch return false;
        return true;
    }
};

fn runFollow(arena: std.mem.Allocator, path: []const u8) !void {
    const r = try kits.resource.Resource.init(arena, path);
    defer r.deinit();
    var ring = kits.tail.LineRing.init(arena, 1000);
    var ctx = FollowCtx{ .ring = &ring };
    var tmp: [4096]u8 = undefined;
    var f = kits.tail.Follower.init(r.fd);
    f.follow(&tmp, &ctx, FollowCtx.on, 20);
    try ring.flush();
    for (ring.items()) |line| {
        kits.out(line);
        kits.out("\n");
    }
}

const Csv = struct {
    headers: []const []const u8,
    aligns: []const tf.Align,
    rows: []const []const []const u8,
};

fn alignedTable(arena: std.mem.Allocator, text: []const u8) ![]const u8 {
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
    return tf.renderAligned(arena, headers, aligns, rows);
}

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

const STREAM = false; // false: collect then print once; true: stream tokens

const Mode = enum { shell, prompt, csv, slog2, follow, help };

const Args = struct {
    mode: Mode = .shell,
    prompt: []const u8 = "",
    csv: []const u8 = "",
    file: []const u8 = "",
    follow: []const u8 = "",
    cmd: ?[]const u8 = null,
    model: ?[]const u8 = null,
    debug: bool = false,
    limit: usize = 100,

    fn label(self: Args) []const u8 {
        if (self.cmd != null) return "<command>";
        if (self.csv.len != 0 and !std.mem.eql(u8, self.csv, "-")) return self.csv;
        if (self.file.len != 0 and !std.mem.eql(u8, self.file, "-")) return self.file;
        return "<stdin>";
    }
};

const USAGE =
    \\oxtail — tail logs and act on them (QNX)
    \\
    \\  oxtail                  the tailer shell (stub)
    \\  oxtail FILE             tail FILE (or `-` for stdin)
    \\  oxtail -- CMD ...       tail the output of CMD
    \\  oxtail --csv FILE       render FILE as a width-aligned table
    \\  oxtail --follow FILE    tail FILE live (exits after ~2s idle)
    \\  oxtail --slog2          read the live QNX slog2 buffers
    \\  oxtail --prompt "TEXT"  model answer
    \\
    \\  --limit N               max slog2 records (default 100)
    \\  --model PATH            override the GGUF baked into this executable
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
        } else if (std.mem.eql(u8, a, "--slog2")) {
            args.mode = .slog2;
        } else if (std.mem.eql(u8, a, "--follow")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.follow = std.mem.span(argv[i]);
            args.mode = .follow;
        } else if (std.mem.eql(u8, a, "--limit")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.limit = std.fmt.parseInt(usize, std.mem.span(argv[i]), 10) catch return error.BadArgs;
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
    kits.dbg("oxtail: terminal {d}x{d}\n", .{ size.w, size.h });

    if (g_args.mode == .help) {
        kits.out(USAGE);
        return;
    }

    if (g_args.mode == .slog2) {
        runSlog2(arena, g_args.limit) catch |e2| {
            kits.note("oxtail: --slog2 failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        return;
    }
    if (g_args.mode == .follow) {
        runFollow(arena, g_args.follow) catch |e2| {
            kits.note("oxtail: --follow failed ({s})\n", .{@errorName(e2)});
            _exit(1);
        };
        return;
    }

    switch (g_args.mode) {
        .shell => {
            const input = kits.readIfPresent(arena, optPath(g_args.file), g_args.cmd) catch |e2| {
                kits.note("oxtail: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const text = input orelse "waiting for input…";
            switch (kits.outMode()) {
                .plain => kits.out(text),
                .frame => renderShell(arena, gpa, size, text) catch |e2| {
                    kits.note("oxtail: shell failed ({s})\n", .{@errorName(e2)});
                    _exit(1);
                },
            }
        },
        .csv => {
            const text = kits.readInput(arena, optPath(if (g_args.csv.len != 0) g_args.csv else g_args.file), g_args.cmd) catch |e2| {
                kits.note("oxtail: input failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            const aligned = alignedTable(arena, text) catch |e2| {
                kits.note("oxtail: table failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            switch (kits.outMode()) {
                .plain => kits.out(aligned),
                .frame => renderCsv(arena, gpa, size, g_args.label(), aligned) catch |e2| {
                    kits.note("oxtail: --csv failed ({s})\n", .{@errorName(e2)});
                    _exit(1);
                },
            }
        },
        .prompt => {
            var spinner = kits.Spinner{};
            spinner.start();
            const model = kits.loadModel(arena, SYSTEM, g_args.model, MAX_TOKENS) orelse {
                spinner.stop();
                kits.note("oxtail: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
                _exit(1);
            };
            spinner.stop();
            defer e.model_free(model);

            var prompt = g_args.prompt;
            if (prompt.len == 0 and !terminal.isTty(0)) {
                prompt = kits.readStdinTrimmed(arena) catch "";
            }
            var sink = kits.PrintSink{ .stream = STREAM, .gpa = arena };
            const summary = llms.run(arena, io, model, .{
                .messages = &.{.{ .role = "user", .content = prompt }},
                .system = SYSTEM,
                .max_tokens = MAX_TOKENS,
            }, &sink) catch |e2| {
                kits.note("oxtail: --prompt failed ({s})\n", .{@errorName(e2)});
                _exit(1);
            };
            kits.out("\n");
            kits.dbg("oxtail: generated {d} tokens\n", .{summary.generated_tokens});
            if (std.c.getenv("QNX_TUI_STATS") != null) kits.reportStats("oxtail", summary);
        },
        .slog2, .follow => {},
        .help => {},
    }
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
        kits.err("oxtail: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
