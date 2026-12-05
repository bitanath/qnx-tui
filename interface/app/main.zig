const std = @import("std");
const e = @import("agents");
const build_model = @import("model");
const llms = @import("llms.zig");
const build_flags = @import("build_flags");

// Selftest-only modules. These are only referenced from `runProbe`, which is comptime-gated
// behind `build_flags.selftest`, so a normal `qnx-tui` build never resolves them.
const dsl = @import("dsl");
const components = @import("components");
const iface = @import("interface");
const cli_status = @import("cli_status");
const theme = @import("theme");
const card_spec = @import("spec");
const stream = @import("streaming_status");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

const MAX_TOKENS: i32 = 256;
const SYSTEM = "You are a helpful assistant. Be concise.";
const SMOKE_PROMPT = "Say hello in one short sentence.";

const NAME = "qnx-tui · " ++ build_model.name ++ " · QNX aarch64le";

extern "c" fn _exit(code: c_int) noreturn;
extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;

fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
fn err(m: []const u8) void {
    _ = std.c.write(2, m.ptr, m.len);
}
fn note(comptime fmt: []const u8, args: anytype) void {
    var buf: [4096]u8 = undefined;
    err(std.fmt.bufPrint(&buf, fmt, args) catch return);
}

var debug = false;
fn dbg(comptime fmt: []const u8, args: anytype) void {
    if (debug) note(fmt, args);
}

const STREAM = false; // false: collect then print once; true: stream tokens

const PrintSink = struct {
    stream: bool,
    gpa: std.mem.Allocator,
    buf: std.ArrayList(u8) = .empty,

    pub fn emit(self: *PrintSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| {
                if (self.stream) out(chunk) else try self.buf.appendSlice(self.gpa, chunk);
            },
            .done => {
                if (!self.stream) out(self.buf.items);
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

fn reportStats(s: llms.Summary) void {
    const decode_ns = if (s.generation_ns > s.ttft_ns) s.generation_ns - s.ttft_ns else 0;
    const decode_tokens = if (s.generated_tokens > 0) s.generated_tokens - 1 else 0;
    note("qnx-tui: kernels dotprod={s} i8mm={s} fullfp16={s}\n", .{
        yn(e.has_dotprod), yn(e.has_i8mm), yn(e.has_fullfp16),
    });
    note("qnx-tui: prefill {d} tok in {d:.2}s = {d:.1} tok/s | decode {d} tok in {d:.2}s = {d:.1} tok/s\n", .{
        s.prefill_tokens, secs(s.ttft_ns), tokPerSec(s.prefill_tokens, s.ttft_ns),
        decode_tokens,    secs(decode_ns), tokPerSec(decode_tokens, decode_ns),
    });
}

const Args = struct {
    prompt: []const u8 = SMOKE_PROMPT,
    model: ?[]const u8 = null,
    debug: bool = false,
    selftest: bool = false,
    component: ?[]const u8 = null,
};

const USAGE =
    \\qnx-tui — framework smoke test (QNX)
    \\
    \\  qnx-tui [--prompt "TEXT"]   run TEXT instead of the default smoke prompt
    \\
    \\  --model PATH                override the GGUF baked into this executable
    \\  --debug                     print diagnostics to stderr
    \\  --selftest                  render the UI probe (selftest builds only)
    \\  --component NAME            render one termcn component frame (selftest)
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
        } else if (std.mem.eql(u8, a, "--debug")) {
            args.debug = true;
        } else if (std.mem.eql(u8, a, "--selftest")) {
            args.selftest = true;
        } else if (std.mem.eql(u8, a, "--component")) {
            if (i + 1 >= n) return error.BadArgs;
            i += 1;
            args.component = std.mem.span(argv[i]);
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
    debug = g_args.debug;

    dbg("qnx-tui: smoke test ({s})\n", .{NAME});

    if (g_args.model) |path| {
        const z = arena.dupeSentinel(u8, path, 0) catch return;
        _ = setenv("QNX_AGENT_MODEL", z.ptr, 1);
        dbg("qnx-tui: loading {s} ({s})\n", .{ path, build_model.name });
    } else {
        dbg("qnx-tui: loading baked {s} model\n", .{build_model.name});
    }

    const system_z: [*:0]const u8 = SYSTEM;
    const model = e.model_create_ex(system_z, MAX_TOKENS, 0.0, 0.9, 40) orelse {
        note("qnx-tui: model_create failed (set --model or $QNX_AGENT_MODEL)\n", .{});
        _exit(1);
    };
    defer e.model_free(model);

    var sink = PrintSink{ .stream = STREAM, .gpa = arena };
    const summary = llms.run(arena, io, model, .{
        .messages = &.{.{ .role = "user", .content = g_args.prompt }},
        .system = SYSTEM,
        .max_tokens = MAX_TOKENS,
    }, &sink) catch |e2| {
        note("qnx-tui: generation failed ({s})\n", .{@errorName(e2)});
        _exit(1);
    };
    out("\n");
    dbg("qnx-tui: smoke ok — generated {d} tokens\n", .{summary.generated_tokens});
    if (summary.generated_tokens == 0) _exit(1);
    if (std.c.getenv("QNX_TUI_STATS") != null) reportStats(summary);
}

fn workThread() void {
    work();
}

//MARK: - selftest probe baked directly into the exec (only compiled when build_flags.selftest is true)
fn pline(comptime fmt: []const u8, args: anytype) void {
    var buf: [8192]u8 = undefined;
    const s = std.fmt.bufPrint(&buf, fmt, args) catch return;
    out(s);
    out("\n");
}

fn probeFail(what: []const u8) noreturn {
    out("\nFAIL: ");
    out(what);
    out("\n");
    _exit(1);
}

fn hexLine(comptime label: []const u8, c: theme.Rgb) void {
    pline(label ++ "=#{x:0>2}{x:0>2}{x:0>2}", .{ c.r, c.g, c.b });
}

fn probeModuleChecks() void {
    const t = theme.default;
    pline("theme.name={s}", .{t.name});
    pline("theme.border.style={s}", .{@tagName(t.border.style)});
    hexLine("theme.primary", t.colors.primary);
    hexLine("theme.background", t.colors.background);
    hexLine("theme.foreground", t.colors.foreground);
    hexLine("theme.success", t.colors.success);
    hexLine("theme.border.color", t.border.color);
    pline("theme.spacing.at(6)={d}", .{theme.Spacing.at(6)});
    pline("theme.typography.sm={s}", .{t.typography.sm});
    pline("theme.themes.len={d}", .{theme.themes.len});
    for (theme.themes, 0..) |th, i| pline("theme.themes[{d}]={s}", .{ i, th.name });
    pline("theme.themeByName(tokyo-night)={s}", .{theme.themeByName("tokyo-night").name});
    pline("theme.themeByName(nope)={s}", .{theme.themeByName("nope").name});
    hexLine("theme.purple.success", theme.purple.colors.success);
    hexLine("theme.gruvbox.focus", theme.gruvbox.border.focus_color);
    hexLine("theme.nord.primary", theme.nord.colors.primary);
    hexLine("theme.catppuccin.primary", theme.catppuccin.colors.primary);
    hexLine("theme.tokyo-night.primary", theme.tokyo_night.colors.primary);

    var scratch: [8192]u8 = undefined;
    var fba = std.heap.FixedBufferAllocator.init(&scratch);
    const a = fba.allocator();

    const table = card_spec.Table{
        .columns = &.{ "stage", "tok/s" },
        .rows = &.{
            &.{ "prefill", "104" },
            &.{ "decode", "36" },
        },
    };
    const rendered = card_spec.formatTable(a, table) catch probeFail("formatTable OOM");
    out("card_spec.formatTable:\n");
    out(rendered);
    out("\n");

    const meter = card_spec.bar(a, 0.5, 10) catch probeFail("bar OOM");
    pline("card_spec.bar={s}", .{meter});

    pline("stream.tailClip={s}", .{stream.tailClip(a, "hello world", 5) catch probeFail("tailClip")});
    pline("stream.tailClip.wide={s}", .{stream.tailClip(a, "hi   there", 20) catch probeFail("tailClip wide")});
    pline("stream.headClip={s}", .{stream.headClip(a, "hello world", 5) catch probeFail("headClip")});
    pline("stream.stripThinking={s}", .{stream.stripThinking(a, "a\x3cthink\x3ex\x3c/think\x3eb") catch probeFail("stripThinking")});
    pline("stream.finalReply={s}", .{stream.finalReply(a, "  \x3cthink\x3ehidden\x3c/think\x3ehello   world ") catch probeFail("finalReply")});
    pline("stream.lastThink={s}", .{stream.lastThink("A\x3cthink\x3efoo\x3c/think\x3eB\x3cthink\x3ebar").?});
}

const probe_amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const probe_grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const probe_ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const probe_green = dsl.rgb(0x7f, 0xd8, 0x8f, 0xff);
const probe_red = dsl.rgb(0xe0, 0x6c, 0x75, 0xff);

const ProbeMini = struct { env: std.process.Environ.Map, owner: *dsl.Context, session: dsl.Session, g: dsl.Ui, root: dsl.Node };

fn openProbeMini(gpa: std.mem.Allocator, w: u32, h: u32) !ProbeMini {
    var env = std.process.Environ.Map.init(gpa);
    const owner = try dsl.Context.init(gpa, io, .{ .object_capacity = 1024, .render_cells_max = w * h });
    const session = try owner.createSession(.{ .chunk_size = 64 * 1024 });
    try owner.attachSessionRenderer(session, w, h, .{ .env_map = &env });
    var g = dsl.Ui.init(owner, session);
    const root = try g.node(.root, null, 0);
    try g.style(root, 0, 4, 0, 0, 4, 0);
    return .{ .env = env, .owner = owner, .session = session, .g = g, .root = root };
}

fn renderProbeMini(ms: *ProbeMini, gpa: std.mem.Allocator) ![]const u8 {
    var sink = dsl.MemorySink.init(gpa);
    _ = try ms.g.render(dsl.rgb(0x0a, 0x0a, 0x0a, 0xff), &sink);
    return sink.slice();
}

fn probeTextNode(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !dsl.Node {
    const h = try g.node(.text, parent, index);
    try g.setFlexShrink(h, 0);
    try g.setFgText(h, bytes, fg);
    return h;
}

fn probeRender(gpa: std.mem.Allocator, arena: std.mem.Allocator) void {
    var environment = std.process.Environ.Map.init(gpa);
    const owner = dsl.Context.init(gpa, io, .{
        .object_capacity = 16384,
        .render_cells_max = 76 * 320,
    }) catch probeFail("Context.init");
    const session = owner.createSession(.{ .chunk_size = 512 * 1024 }) catch probeFail("createSession");
    owner.attachSessionRenderer(session, 76, 320, .{ .env_map = &environment }) catch probeFail("attachSessionRenderer");

    var g = dsl.Ui.init(owner, session);
    const root = g.node(.root, null, 0) catch probeFail("root");
    g.style(root, 0, 4, 0, 0, 4, 0) catch probeFail("alignItems=stretch");

    const panel = g.node(.box, root, 0) catch probeFail("box");
    g.setHeight(panel, dsl.Dim.cells(300)) catch probeFail("height");
    g.fill(panel, dsl.rgb(0x15, 0x15, 0x15, 0xff)) catch probeFail("fill");
    g.border(panel, probe_grey, 15, .rounded) catch probeFail("border");

    _ = probeTextNode(&g, panel, 0, "hello qnx", probe_amber) catch probeFail("text");
    {
        const bold = g.node(.text, panel, 1) catch probeFail("bold node");
        g.setFlexShrink(bold, 0) catch probeFail("bold shrink");
        g.setFgAttrText(bold, "BOLD", probe_green, dsl.Attr.bold) catch probeFail("bold text");
    }

    _ = components.spinner.build(&g, panel, 2, arena, .{ .frame = 1, .label = "working", .default_color = probe_grey }) catch probeFail("spinner");
    _ = components.one_line.build(&g, panel, 3, arena, .{ .text = "the quick brown fox jumps over the lazy dog", .width = 16, .fg = probe_ink }) catch probeFail("one_line");
    _ = components.divider.build(&g, panel, 4, .{ .color = probe_grey, .style = .heavy }) catch probeFail("divider");
    _ = components.key_value.build(&g, panel, 5, .{
        .pairs = &.{ .{ .key = "model", .value = "lfm3" }, .{ .key = "tok/s", .value = "36" } },
        .key_fg = probe_grey,
        .value_fg = probe_ink,
    }) catch probeFail("key_value");
    _ = components.alert.build(&g, panel, 6, .{
        .variant = .info,
        .color = probe_amber,
        .muted_fg = probe_grey,
        .body_fg = probe_ink,
        .title = "Heads up",
        .message = "something happened",
        .appendix = "details",
    }) catch probeFail("alert");
    _ = components.banner.build(&g, panel, 7, arena, .{
        .variant = .warning,
        .color = probe_amber,
        .muted_fg = probe_grey,
        .body_fg = probe_ink,
        .text = "banner body",
        .title = "Note",
    }) catch probeFail("banner");
    _ = components.multi_progress.build(&g, panel, 8, arena, .{
        .items = &.{
            .{ .label = "download", .value = 50, .total = 100, .status = .running },
            .{ .label = "decode", .value = 36, .total = 36, .status = .done },
        },
        .success_fg = probe_green,
        .error_fg = probe_red,
        .muted_fg = probe_grey,
        .primary_fg = probe_amber,
    }) catch probeFail("multi_progress");
    _ = components.thinking_block.build(&g, panel, 9, arena, .{
        .content = "deep thoughts here",
        .streaming = true,
        .collapsed = false,
        .token_count = 42,
        .duration_ms = 1500,
        .border_color = probe_grey,
        .muted_fg = probe_grey,
        .primary_fg = probe_amber,
    }) catch probeFail("thinking_block");
    _ = components.matrix.build(&g, panel, 10, arena, .{
        .row_labels = &.{ "mood", "energy" },
        .col_labels = &.{ "today", "week" },
        .data = &.{ &.{ 0.5, -0.2 }, &.{ 0.1, 0.35 } },
        .total_width = 40,
        .primary = probe_amber,
        .success = probe_green,
        .error_fg = probe_red,
        .muted = probe_grey,
    }) catch probeFail("matrix");
    _ = (components.factor_bars.build(&g, panel, 11, arena, .{
        .rows = &.{ .{ .label = "joy", .value = 80, .highlight = true }, .{ .label = "calm", .value = 40 } },
        .width = 30,
        .primary = probe_amber,
        .muted = probe_grey,
    }) catch probeFail("factor_bars")) orelse probeFail("factor_bars null");
    _ = components.toast.build(&g, panel, 12, arena, .{
        .message = "saved to disk",
        .variant = .success,
        .color = probe_green,
        .fg = probe_ink,
        .muted_fg = probe_grey,
        .bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .remaining_ms = 1500,
        .duration_ms = 3000,
    }) catch probeFail("toast");
    _ = components.autocomplete.build(&g, panel, 13, arena, .{
        .options = &.{
            .{ .name = "status", .label = "status", .description = "auth + connection status" },
            .{ .name = "today", .label = "today", .description = "today's brief" },
            .{ .name = "sync", .label = "sync", .description = "export Bee data" },
        },
        .selected = 1,
        .border_color = probe_grey,
        .fg = probe_ink,
        .muted_fg = probe_grey,
        .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .primary = probe_amber,
    }) catch probeFail("autocomplete");
    _ = components.table.build(&g, panel, 14, arena, .{
        .columns = &[_]components.table.Column{ .{ .header = "stage" }, .{ .header = "tok/s" } },
        .rows = &[_][]const []const u8{ &.{ "prefill", "104" }, &.{ "decode", "36" } },
        .total_width = 40,
        .border_color = probe_grey,
        .header_fg = probe_amber,
        .body_fg = probe_ink,
        .muted_fg = probe_grey,
    }) catch probeFail("table");
    _ = components.wrap_table.build(&g, panel, 15, arena, .{
        .columns = &[_]components.wrap_table.Column{ .{ .header = "name" }, .{ .header = "status" } },
        .rows = &[_][]const []const u8{ &.{ "alpha item", "completed" }, &.{ "beta item", "failed" } },
        .total_width = 44,
        .border_color = probe_grey,
        .primary = probe_amber,
        .foreground = probe_ink,
        .muted = probe_grey,
        .success = probe_green,
        .warning = probe_amber,
        .error_fg = probe_red,
    }) catch probeFail("wrap_table");
    _ = components.tool_approval.build(&g, panel, 16, arena, .{
        .name = "read_file",
        .description = "Read a file from disk",
        .args = &.{.{ .key = "path", .value = "\"src/main.zig\"" }},
        .risk = .medium,
        .always_allow = true,
        .foreground = probe_ink,
        .muted = probe_grey,
        .primary = probe_amber,
        .accent = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
        .success = probe_green,
        .error_fg = probe_red,
        .warning = probe_amber,
    }) catch probeFail("tool_approval");
    _ = iface.status_bar.build(&g, panel, 17, arena, .{
        .secondary = dsl.rgb(0x15, 0x15, 0x15, 0xff),
        .secondary_fg = probe_ink,
    }) catch probeFail("status_bar");
    _ = iface.gauge.build(&g, panel, 18, arena, .{
        .value = 50,
        .title = "load",
        .color = probe_amber,
        .muted = probe_grey,
        .foreground = probe_ink,
        .size = .md,
    }) catch probeFail("gauge");
    _ = iface.heatmap.build(&g, panel, 19, arena, .{
        .data = &.{ &.{ 1, 2, 3, 4 }, &.{ 4, 3, 2, 1 } },
        .row_labels = &.{ "a", "b" },
        .primary = probe_amber,
        .muted = probe_grey,
    }) catch probeFail("heatmap");
    _ = iface.sparkline.build(&g, panel, 20, arena, .{
        .data = &.{ 1, 3, 2, 5, 4, 6 },
        .width = 12,
        .height = 3,
        .color = probe_amber,
        .muted = probe_grey,
        .label = "cpu",
    }) catch probeFail("sparkline");
    _ = iface.grouped_bars.build(&g, panel, 21, arena, .{
        .rows = &.{
            .{ .label = "w1", .cells = &.{ .{ .value = 3 }, .{ .value = -2 } } },
            .{ .label = "w2", .cells = &.{ .{ .value = 5 }, .{ .value = 1 } } },
        },
        .width = 40,
        .col_labels = &.{ "we", "last" },
        .primary = probe_amber,
        .muted = probe_grey,
    }) catch probeFail("grouped_bars");
    _ = iface.bar_chart.build(&g, panel, 22, arena, .{
        .data = &.{ .{ .label = "prefill", .value = 104 }, .{ .label = "decode", .value = 36 } },
        .title = "tok/s",
        .primary = probe_amber,
        .foreground = probe_ink,
        .muted = probe_grey,
    }) catch probeFail("bar_chart");
    _ = iface.line_chart.build(&g, panel, 23, arena, .{
        .data = &.{ .{ .value = 1 }, .{ .value = 4 }, .{ .value = 2 }, .{ .value = 6 }, .{ .value = 3 }, .{ .value = 7 } },
        .width = 30,
        .height = 6,
        .title = "latency",
        .color = probe_amber,
        .muted = probe_grey,
        .primary = probe_amber,
    }) catch probeFail("line_chart");
    const pie_colors = [_]dsl.Color{
        dsl.rgb(0x7c, 0x3a, 0xed, 0xff), dsl.rgb(0x25, 0x63, 0xeb, 0xff),
        dsl.rgb(0x16, 0xa3, 0x4a, 0xff), dsl.rgb(0xd9, 0x77, 0x06, 0xff),
        dsl.rgb(0xdc, 0x26, 0x26, 0xff), dsl.rgb(0x08, 0x91, 0xb2, 0xff),
        dsl.rgb(0xbe, 0x18, 0x5d, 0xff), dsl.rgb(0x65, 0xa3, 0x0d, 0xff),
    };
    _ = iface.pie_chart.build(&g, panel, 24, arena, .{
        .data = &.{ .{ .label = "a", .value = 3 }, .{ .label = "b", .value = 5 }, .{ .label = "c", .value = 2 } },
        .radius = 4,
        .primary = probe_amber,
        .foreground = probe_ink,
        .muted = probe_grey,
        .default_colors = &pie_colors,
    }) catch probeFail("pie_chart");
    _ = iface.dither_area_chart.build(&g, panel, 25, arena, .{
        .data = &.{ .{ .value = 1, .label = "jan" }, .{ .value = 5, .label = "feb" }, .{ .value = 3, .label = "mar" }, .{ .value = 7, .label = "apr" } },
        .width = 40,
        .height = 6,
        .primary = probe_amber,
        .muted = probe_grey,
        .border = probe_grey,
    }) catch probeFail("dither_area_chart");
    {
        const pn = iface.chart_panel.build(&g, panel, 26, .{
            .title = "cpu",
            .height = 8,
            .border = probe_grey,
            .title_color = probe_amber,
        }) catch probeFail("chart_panel");
        _ = iface.gauge.build(&g, pn.content, 0, arena, .{
            .value = 25,
            .color = probe_amber,
            .muted = probe_grey,
            .foreground = probe_ink,
            .size = .sm,
        }) catch probeFail("chart_panel child");
    }
    _ = components.markdown.build(&g, panel, 27, arena, .{
        .content = "# Title\n\nhello **bold** world",
    }) catch probeFail("markdown");
    _ = components.detail_view.build(&g, panel, 28, arena, .{
        .detail = .{
            .meta = &.{.{ .key = "id", .value = "42" }},
            .body = "# Heading\n\nsome body text",
            .transcript = &.{.{ .speaker = "Speaker A", .text = "hello there" }},
        },
        .heading_colors = &.{ probe_amber, probe_amber, probe_green, probe_amber, probe_red, probe_grey },
        .speaker_colors = &.{ probe_green, probe_amber, probe_amber },
        .key_fg = probe_grey,
        .value_fg = probe_ink,
        .border = probe_grey,
        .foreground = probe_ink,
        .muted = probe_grey,
    }) catch probeFail("detail_view");
    _ = components.search_results.build(&g, panel, 29, arena, .{
        .results = &.{.{ .type = "fact", .score = 0.75, .when = "today", .title = "Coffee **budget** notes", .snippet = "" }},
        .show_relevance = true,
        .info = probe_amber,
        .secondary = probe_grey,
        .success = probe_green,
        .border = probe_grey,
        .focus_ring = probe_amber,
        .primary = probe_amber,
        .foreground = probe_ink,
        .muted = probe_grey,
        .warning = probe_amber,
        .warning_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .badge_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
    }) catch probeFail("search_results");

    // The termcn kitchen sink: every scoped component, rendered through the
    // same registry that the `.html` views use.
    const gallery = [_][]const u8{
        "center",           "columns",       "stack",           "grid",
        "aspect-ratio",     "scroll-view",   "divider",         "badge",
        "tag",              "link",          "big-text",        "text-input",
        "text-area",        "checkbox",      "checkbox-group",  "radio-group",
        "card",             "key-value",     "table",           "diff-view",
        "directory-tree",   "alert",         "banner",          "toast",
        "progress-bar",     "progress-circle", "spinner",       "command-palette",
        "modal",            "dialog",        "drawer",          "popover",
        "tooltip",          "toaster",       "chat-message",    "chat-thread",
        "thinking-block",   "tool-approval", "tool-call",       "file-change",
        "model-selector",   "streaming-text", "token-usage",    "bar-chart",
        "line-chart",       "pie-chart",     "gauge",           "heatmap",
        "sparkline",        "grouped-bars",  "dither-area-chart", "dither-bar-chart",
        "dither-line-chart", "dither-pie-chart", "dither-radar-chart", "dither-sparkline",
    };
    for (gallery, 0..) |tag, i| {
        _ = iface.build(&g, panel, @intCast(40 + i), arena, tag, &.{}, "demo") catch {};
    }

    var sink = dsl.MemorySink.init(gpa);
    const n = g.render(dsl.rgb(0x0a, 0x0a, 0x0a, 0xff), &sink) catch probeFail("render");
    const rendered = sink.slice();

    out("--- frame ---\n");
    var nbuf: [64]u8 = undefined;
    out(std.fmt.bufPrint(&nbuf, "({d} bytes)\n", .{n}) catch "");
    out(rendered);
    out("\n--- end ---\n");

    if (n == 0) probeFail("no bytes rendered");

    {
        var ms = openProbeMini(gpa, 48, 14) catch probeFail("modal scene");
        _ = components.modal.build(&ms.g, ms.root, 0, arena, .{
            .title = "About",
            .width = 36,
            .height = 10,
            .cols = 48,
            .rows = 14,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = probe_amber,
        }) catch probeFail("modal");
        const mo = renderProbeMini(&ms, gpa) catch probeFail("modal render");
        out("--- modal ---\n");
        out(mo);
        out("\n");
    }
    {
        var ms = openProbeMini(gpa, 72, 30) catch probeFail("theme modal scene");
        iface.theme_modal.build(&ms.g, ms.root, 0, arena, .{
            .cols = 72,
            .rows = 30,
            .selected = 2,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = probe_amber,
            .muted = probe_grey,
        }) catch probeFail("theme_modal");
        const to = renderProbeMini(&ms, gpa) catch probeFail("theme render");
        out("--- theme ---\n");
        out(to);
        out("\n");
    }
    {
        var ms = openProbeMini(gpa, 76, 26) catch probeFail("answer scene");
        iface.answer_modal.build(&ms.g, ms.root, 0, arena, .{
            .view = .{
                .title = "answer",
                .markdown = "the **bold** answer",
                .table = .{ .columns = &.{ "key", "value" }, .rows = &.{&.{ "alpha", "1" }} },
            },
            .cols = 76,
            .rows = 26,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = probe_amber,
            .foreground = probe_ink,
            .muted = probe_grey,
            .border = probe_grey,
            .success = probe_green,
            .warning = probe_amber,
            .error_fg = probe_red,
            .info = probe_amber,
            .secondary = probe_grey,
            .accent = probe_amber,
            .badge_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        }) catch probeFail("answer_modal");
        const ao = renderProbeMini(&ms, gpa) catch probeFail("answer render");
        out("--- answer ---\n");
        out(ao);
        out("\n");
    }
    {
        var ms = openProbeMini(gpa, 60, 16) catch probeFail("login scene");
        _ = iface.login_card.build(&ms.g, ms.root, 0, arena, .{
            .phase = .waiting,
            .url = "https://bee.computer/pair/abcd",
            .border = probe_grey,
            .warning = probe_amber,
            .foreground = probe_ink,
            .primary = probe_amber,
            .muted = probe_grey,
            .error_fg = probe_red,
        }) catch probeFail("login_card");
        const lo = renderProbeMini(&ms, gpa) catch probeFail("login render");
        out("--- login ---\n");
        out(lo);
        out("\n");
    }

    {
        var scratch: [4096]u8 = undefined;
        var fba = std.heap.FixedBufferAllocator.init(&scratch);
        const a = fba.allocator();
        const line = cli_status.render(a, .{
            .frame_index = 0,
            .seconds = 3,
            .status = "",
            .revealing = "thinking about the question in the background",
            .columns = 80,
        }) catch probeFail("cli_status.render");
        out("--- cli_status ---\n");
        out(line);
        out("\n");
    }

    out("PROBE OK\n");
}

fn runProbe() void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    const arena = arena_state.allocator();
    probeModuleChecks();
    probeRender(gpa, arena);
}

/// Render a single termcn component to a frame. The source for the README
/// previews (see scripts/gallery.sh).
fn renderOneComponent(name: []const u8) void {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    const arena = arena_state.allocator();

    var ms = openProbeMini(gpa, 80, 26) catch probeFail("component scene");
    const node = (iface.build(&ms.g, ms.root, 0, arena, name, &.{.{ .name = "demo", .value = "true" }}, "demo") catch |e2| {
        out("FAIL: component build: ");
        out(@errorName(e2));
        out("\n");
        _exit(1);
    }) orelse {
        out("unknown component: ");
        out(name);
        out("\n");
        _exit(2);
    };
    _ = node;
    const bytes = renderProbeMini(&ms, gpa) catch probeFail("component render");
    out("--- component ");
    out(name);
    out(" ---\n");
    out(bytes);
    out("\n--- end ---\n");
}

export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    g_args = parseArgs(argv, argc) catch {
        out(USAGE);
        return 2;
    };
    if (comptime build_flags.selftest) {
        if (g_args.component) |name| {
            renderOneComponent(name);
            return 0;
        }
        if (g_args.selftest) {
            runProbe();
            return 0;
        }
    }
    const t = std.Thread.spawn(.{ .stack_size = 1 << 29 }, workThread, .{}) catch {
        err("qnx-tui: thread spawn failed\n");
        return 1;
    };
    t.join();
    return 0;
}

//MARK: - end selftest probing and prodding
