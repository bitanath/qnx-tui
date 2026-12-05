const std = @import("std");
const agents = @import("agents");
const kits = @import("kits");
const build_model = @import("model");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded; //FIXME OpenTUI reads `@import("root").io` at *comptime*, so this must stay a constant.
pub const io = io_threaded.io();

const MAX_TOKENS: i32 = 256;
const SYSTEM = "You are a helpful assistant.";

extern "c" fn _exit(code: c_int) noreturn;

const Args = struct {
    file: []const u8 = "",
    cmd: ?[]const u8 = null,
    model: ?[]const u8 = null,
    debug: bool = false,
    help: bool = false,
};

const USAGE =
    \\decide — structured decision from a JSON request (QNX)
    \\
    \\  decide               read the request JSON from stdin
    \\  decide FILE          read the request JSON from FILE (`-` = stdin)
    \\  decide -- CMD ...    read the request JSON from CMD's stdout
    \\
    \\  --model PATH         override the GGUF baked into this executable
    \\  --debug              print diagnostics to stderr
    \\  -h, --help           this text
    \\
    \\ Input:
    \\   {"state": "...", "questions": {"q": {"type": "choice",
    \\     "instructions": "...", "criteria": {"k": "desc"}}}}
    \\ Output:
    \\   {"q": {"k": prob, ..., "choice": "k"}}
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
        } else if (std.mem.eql(u8, a, "--")) {
            args.cmd = try kits.joinArgs(std.heap.page_allocator, argv[i + 1 .. n]);
            break;
        } else if (std.mem.eql(u8, a, "--debug")) {
            args.debug = true;
        } else if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) {
            args.help = true;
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

fn appendJsonString(buf: *std.ArrayList(u8), a: std.mem.Allocator, s: []const u8) !void {
    try buf.append(a, '"');
    for (s) |ch| {
        switch (ch) {
            '"' => try buf.appendSlice(a, "\\\""),
            '\\' => try buf.appendSlice(a, "\\\\"),
            '\n' => try buf.appendSlice(a, "\\n"),
            '\r' => try buf.appendSlice(a, "\\r"),
            '\t' => try buf.appendSlice(a, "\\t"),
            else => {
                if (ch < 0x20) {
                    var tmp: [8]u8 = undefined;
                    const w = std.fmt.bufPrint(&tmp, "\\u{x:0>4}", .{ch}) catch return;
                    try buf.appendSlice(a, w);
                } else {
                    try buf.append(a, ch);
                }
            },
        }
    }
    try buf.append(a, '"');
}

fn fail(msg: []const u8) noreturn {
    kits.out("{\"error\":\"");
    kits.out(msg);
    kits.out("\"}\n");
    _exit(1);
}

fn work() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    kits.debug = g_args.debug;

    if (g_args.help) {
        kits.out(USAGE);
        return;
    }

    var spinner = kits.Spinner{};
    spinner.start();
    const model = kits.loadModel(arena, SYSTEM, g_args.model, MAX_TOKENS) orelse {
        spinner.stop();
        kits.note("decide: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        fail("model_create");
    };
    spinner.stop();
    defer agents.model_free(model);

    const input = kits.readInput(arena, optPath(g_args.file), g_args.cmd) catch |e2| {
        kits.note("decide: input failed ({s})\n", .{@errorName(e2)});
        fail("input");
    };

    const results = agents.runDecide(model, input, arena) catch |e2| {
        kits.note("decide: {s}\n", .{@errorName(e2)});
        fail(@errorName(e2));
    };

    var buf: std.ArrayList(u8) = .empty;
    buf.append(arena, '{') catch fail("oom");
    for (results, 0..) |r, i| {
        if (i > 0) buf.append(arena, ',') catch fail("oom");
        appendJsonString(&buf, arena, r.name) catch fail("oom");
        buf.append(arena, ':') catch fail("oom");
        buf.append(arena, '{') catch fail("oom");
        for (r.keys, 0..) |k, j| {
            if (j > 0) buf.append(arena, ',') catch fail("oom");
            appendJsonString(&buf, arena, k) catch fail("oom");
            buf.append(arena, ':') catch fail("oom");
            var tmp: [32]u8 = undefined;
            const w = std.fmt.bufPrint(&tmp, "{d:.4}", .{r.probs[j]}) catch fail("fmt");
            buf.appendSlice(arena, w) catch fail("oom");
        }
        buf.appendSlice(arena, ",\"choice\":") catch fail("oom");
        appendJsonString(&buf, arena, r.choice) catch fail("oom");
        buf.append(arena, '}') catch fail("oom");
    }
    buf.appendSlice(arena, "}\n") catch fail("oom");
    kits.out(buf.items);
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
        kits.err("decide: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}
