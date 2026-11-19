//! QNX render test: drive the real OpenTUI-backed substrate (`dsl`) *and* ported
//! components end to end on the guest, asserting on the ANSI they emit. No `std.testing`
//! (unusable on `other`).
//!
//! Built and linked by scripts/build.sh; prints frames and `ok:`/`FAIL:` lines.

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");
const iface = @import("interface");
const cli_status = @import("cli_status");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

extern "c" fn _exit(code: c_int) noreturn;

fn say(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}
fn fail(what: []const u8) noreturn {
    say("\nFAIL: ");
    say(what);
    say("\n");
    _exit(1);
}
fn ok(what: []const u8) void {
    say("ok: ");
    say(what);
    say("\n");
}
fn want(hay: []const u8, needle: []const u8, what: []const u8) void {
    if (std.mem.find(u8, hay, needle) == null) fail(what);
}

var scratch: [4096]u8 = undefined;

const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const green = dsl.rgb(0x7f, 0xd8, 0x8f, 0xff);
const red = dsl.rgb(0xe0, 0x6c, 0x75, 0xff);

/// `flexShrink = 0` text node, so a tight column never squeezes it away.
fn textNode(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !dsl.Node {
    const h = try g.node(.text, parent, index);
    try g.setFlexShrink(h, 0);
    try g.setFgText(h, bytes, fg);
    return h;
}

/// A one-off scene, for components (modals) that paint a full-size overlay and so cannot
/// share the main gallery.
const Mini = struct { env: std.process.Environ.Map, owner: *dsl.Context, session: dsl.Session, g: dsl.Ui, root: dsl.Node };

fn openMini(gpa: std.mem.Allocator, w: u32, h: u32) !Mini {
    var env = std.process.Environ.Map.init(gpa);
    const owner = try dsl.Context.init(gpa, io, .{ .object_capacity = 1024, .render_cells_max = w * h });
    const session = try owner.createSession(.{ .chunk_size = 64 * 1024 });
    try owner.attachSessionRenderer(session, w, h, .{ .env_map = &env });
    var g = dsl.Ui.init(owner, session);
    const root = try g.node(.root, null, 0);
    try g.style(root, 0, 4, 0, 0, 4, 0); // alignItems = stretch
    return .{ .env = env, .owner = owner, .session = session, .g = g, .root = root };
}

fn renderMini(ms: *Mini, gpa: std.mem.Allocator) ![]const u8 {
    var sink = dsl.MemorySink.init(gpa);
    _ = try ms.g.render(dsl.rgb(0x0a, 0x0a, 0x0a, 0xff), &sink);
    return sink.slice();
}

export fn main() c_int {
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    const arena = arena_state.allocator();

    var environment = std.process.Environ.Map.init(gpa);
    const owner = dsl.Context.init(gpa, io, .{
        .object_capacity = 16384,
        .render_cells_max = 76 * 170,
    }) catch fail("Context.init");
    const session = owner.createSession(.{ .chunk_size = 512 * 1024 }) catch fail("createSession");
    owner.attachSessionRenderer(session, 76, 170, .{ .env_map = &environment }) catch fail("attachSessionRenderer");

    var g = dsl.Ui.init(owner, session);
    const root = g.node(.root, null, 0) catch fail("root");
    g.style(root, 0, 4, 0, 0, 4, 0) catch fail("alignItems=stretch");

    const panel = g.node(.box, root, 0) catch fail("box");
    g.setHeight(panel, dsl.Dim.cells(168)) catch fail("height");
    g.fill(panel, dsl.rgb(0x15, 0x15, 0x15, 0xff)) catch fail("fill");
    g.border(panel, grey, 15, .rounded) catch fail("border");

    _ = textNode(&g, panel, 0, "hello qnx", amber) catch fail("text");
    {
        const bold = g.node(.text, panel, 1) catch fail("bold node");
        g.setFlexShrink(bold, 0) catch fail("bold shrink");
        g.setFgAttrText(bold, "BOLD", green, dsl.Attr.bold) catch fail("bold text");
    }

    // Ported components, drawn through the same substrate.
    _ = components.spinner.build(&g, panel, 2, arena, .{ .frame = 1, .label = "working", .default_color = grey }) catch fail("spinner");
    _ = components.one_line.build(&g, panel, 3, arena, .{ .text = "the quick brown fox jumps over the lazy dog", .width = 16, .fg = ink }) catch fail("one_line");
    _ = components.divider.build(&g, panel, 4, .{ .color = grey, .style = .heavy }) catch fail("divider");
    _ = components.key_value.build(&g, panel, 5, .{
        .pairs = &.{ .{ .key = "model", .value = "lfm3" }, .{ .key = "tok/s", .value = "36" } },
        .key_fg = grey,
        .value_fg = ink,
    }) catch fail("key_value");
    _ = components.alert.build(&g, panel, 6, .{
        .variant = .info,
        .color = amber,
        .muted_fg = grey,
        .body_fg = ink,
        .title = "Heads up",
        .message = "something happened",
        .appendix = "details",
    }) catch fail("alert");
    _ = components.banner.build(&g, panel, 7, arena, .{
        .variant = .warning,
        .color = amber,
        .muted_fg = grey,
        .text = "banner body",
        .title = "Note",
    }) catch fail("banner");
    _ = components.multi_progress.build(&g, panel, 8, arena, .{
        .items = &.{
            .{ .label = "download", .value = 50, .total = 100, .status = .running },
            .{ .label = "decode", .value = 36, .total = 36, .status = .done },
        },
        .success_fg = green,
        .error_fg = red,
        .muted_fg = grey,
        .primary_fg = amber,
    }) catch fail("multi_progress");
    _ = components.thinking_block.build(&g, panel, 9, arena, .{
        .content = "deep thoughts here",
        .streaming = true,
        .collapsed = false,
        .token_count = 42,
        .duration_ms = 1500,
        .border_color = grey,
        .muted_fg = grey,
        .primary_fg = amber,
    }) catch fail("thinking_block");
    _ = components.matrix.build(&g, panel, 10, arena, .{
        .row_labels = &.{ "mood", "energy" },
        .col_labels = &.{ "today", "week" },
        .data = &.{ &.{ 0.5, -0.2 }, &.{ 0.1, 0.35 } },
        .total_width = 40,
        .primary = amber,
        .success = green,
        .error_fg = red,
        .muted = grey,
    }) catch fail("matrix");
    _ = (components.factor_bars.build(&g, panel, 11, arena, .{
        .rows = &.{ .{ .label = "joy", .value = 80, .highlight = true }, .{ .label = "calm", .value = 40 } },
        .width = 30,
        .primary = amber,
        .muted = grey,
    }) catch fail("factor_bars")) orelse fail("factor_bars null");
    _ = components.toast.build(&g, panel, 12, arena, .{
        .message = "saved to disk",
        .variant = .success,
        .color = green,
        .fg = ink,
        .muted_fg = grey,
        .bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .remaining_ms = 1500,
        .duration_ms = 3000,
    }) catch fail("toast");
    _ = components.autocomplete.build(&g, panel, 13, arena, .{
        .options = &.{
            .{ .name = "status", .label = "status", .description = "auth + connection status" },
            .{ .name = "today", .label = "today", .description = "today's brief" },
            .{ .name = "sync", .label = "sync", .description = "export Bee data" },
        },
        .selected = 1,
        .border_color = grey,
        .fg = ink,
        .muted_fg = grey,
        .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .primary = amber,
    }) catch fail("autocomplete");
    _ = components.table.build(&g, panel, 14, arena, .{
        .columns = &[_]components.table.Column{ .{ .header = "stage" }, .{ .header = "tok/s" } },
        .rows = &[_][]const []const u8{ &.{ "prefill", "104" }, &.{ "decode", "36" } },
        .total_width = 40,
        .border_color = grey,
        .header_fg = amber,
        .body_fg = ink,
        .muted_fg = grey,
    }) catch fail("table");
    _ = components.wrap_table.build(&g, panel, 15, arena, .{
        .columns = &[_]components.wrap_table.Column{ .{ .header = "name" }, .{ .header = "status" } },
        .rows = &[_][]const []const u8{ &.{ "alpha item", "completed" }, &.{ "beta item", "failed" } },
        .total_width = 44,
        .border_color = grey,
        .primary = amber,
        .foreground = ink,
        .muted = grey,
        .success = green,
        .warning = amber,
        .error_fg = red,
    }) catch fail("wrap_table");
    _ = components.tool_approval.build(&g, panel, 16, arena, .{
        .name = "read_file",
        .description = "Read a file from disk",
        .args = &.{.{ .key = "path", .value = "\"src/main.zig\"" }},
        .risk = .medium,
        .always_allow = true,
        .foreground = ink,
        .muted = grey,
        .primary = amber,
        .accent = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
        .success = green,
        .error_fg = red,
        .warning = amber,
    }) catch fail("tool_approval");
    _ = iface.status_bar.build(&g, panel, 17, arena, .{
        .secondary = dsl.rgb(0x15, 0x15, 0x15, 0xff),
        .secondary_fg = ink,
    }) catch fail("status_bar");
    _ = iface.gauge.build(&g, panel, 18, arena, .{
        .value = 50,
        .title = "load",
        .color = amber,
        .muted = grey,
        .foreground = ink,
        .size = .md,
    }) catch fail("gauge");
    _ = iface.heatmap.build(&g, panel, 19, arena, .{
        .data = &.{ &.{ 1, 2, 3, 4 }, &.{ 4, 3, 2, 1 } },
        .row_labels = &.{ "a", "b" },
        .primary = amber,
        .muted = grey,
    }) catch fail("heatmap");
    _ = iface.sparkline.build(&g, panel, 20, arena, .{
        .data = &.{ 1, 3, 2, 5, 4, 6 },
        .width = 12,
        .height = 3,
        .color = amber,
        .muted = grey,
        .label = "cpu",
    }) catch fail("sparkline");
    _ = iface.grouped_bars.build(&g, panel, 21, arena, .{
        .rows = &.{
            .{ .label = "w1", .cells = &.{ .{ .value = 3 }, .{ .value = -2 } } },
            .{ .label = "w2", .cells = &.{ .{ .value = 5 }, .{ .value = 1 } } },
        },
        .width = 40,
        .col_labels = &.{ "we", "last" },
        .primary = amber,
        .muted = grey,
    }) catch fail("grouped_bars");
    _ = iface.bar_chart.build(&g, panel, 22, arena, .{
        .data = &.{ .{ .label = "prefill", .value = 104 }, .{ .label = "decode", .value = 36 } },
        .title = "tok/s",
        .primary = amber,
        .foreground = ink,
        .muted = grey,
    }) catch fail("bar_chart");
    _ = iface.line_chart.build(&g, panel, 23, arena, .{
        .data = &.{ .{ .value = 1 }, .{ .value = 4 }, .{ .value = 2 }, .{ .value = 6 }, .{ .value = 3 }, .{ .value = 7 } },
        .width = 30,
        .height = 6,
        .title = "latency",
        .color = amber,
        .muted = grey,
        .primary = amber,
    }) catch fail("line_chart");
    const pie_colors = [_]dsl.Color{
        dsl.rgb(0x7c, 0x3a, 0xed, 0xff), dsl.rgb(0x25, 0x63, 0xeb, 0xff),
        dsl.rgb(0x16, 0xa3, 0x4a, 0xff), dsl.rgb(0xd9, 0x77, 0x06, 0xff),
        dsl.rgb(0xdc, 0x26, 0x26, 0xff), dsl.rgb(0x08, 0x91, 0xb2, 0xff),
        dsl.rgb(0xbe, 0x18, 0x5d, 0xff), dsl.rgb(0x65, 0xa3, 0x0d, 0xff),
    };
    _ = iface.pie_chart.build(&g, panel, 24, arena, .{
        .data = &.{ .{ .label = "a", .value = 3 }, .{ .label = "b", .value = 5 }, .{ .label = "c", .value = 2 } },
        .radius = 4,
        .primary = amber,
        .foreground = ink,
        .muted = grey,
        .default_colors = &pie_colors,
    }) catch fail("pie_chart");
    _ = iface.dither_area_chart.build(&g, panel, 25, arena, .{
        .data = &.{ .{ .value = 1, .label = "jan" }, .{ .value = 5, .label = "feb" }, .{ .value = 3, .label = "mar" }, .{ .value = 7, .label = "apr" } },
        .width = 40,
        .height = 6,
        .primary = amber,
        .muted = grey,
        .border = grey,
    }) catch fail("dither_area_chart");
    {
        const pn = iface.chart_panel.build(&g, panel, 26, .{
            .title = "cpu",
            .height = 8,
            .border = grey,
            .title_color = amber,
        }) catch fail("chart_panel");
        _ = iface.gauge.build(&g, pn.content, 0, arena, .{
            .value = 25,
            .color = amber,
            .muted = grey,
            .foreground = ink,
            .size = .sm,
        }) catch fail("chart_panel child");
    }
    _ = components.markdown.build(&g, panel, 27, arena, .{
        .content = "# Title\n\nhello **bold** world",
    }) catch fail("markdown");
    _ = components.detail_view.build(&g, panel, 28, arena, .{
        .detail = .{
            .meta = &.{.{ .key = "id", .value = "42" }},
            .body = "# Heading\n\nsome body text",
            .transcript = &.{ .{ .speaker = "Speaker A", .text = "hello there" } },
        },
        .heading_colors = &.{ amber, amber, green, amber, red, grey },
        .speaker_colors = &.{ green, amber, amber },
        .key_fg = grey,
        .value_fg = ink,
        .border = grey,
        .foreground = ink,
        .muted = grey,
    }) catch fail("detail_view");
    _ = components.search_results.build(&g, panel, 29, arena, .{
        .results = &.{.{ .type = "fact", .score = 0.75, .when = "today", .title = "Coffee **budget** notes", .snippet = "" }},
        .show_relevance = true,
        .info = amber,
        .secondary = grey,
        .success = green,
        .border = grey,
        .focus_ring = amber,
        .primary = amber,
        .foreground = ink,
        .muted = grey,
        .warning = amber,
        .warning_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        .badge_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
    }) catch fail("search_results");
    _ = components.bee_splash.build(&g, panel, 30, arena, .{
        .status = "warming up",
        .primary = amber,
        .muted = grey,
    }) catch fail("bee_splash");

    var sink = dsl.MemorySink.init(gpa);
    const n = g.render(dsl.rgb(0x0a, 0x0a, 0x0a, 0xff), &sink) catch fail("render");
    const out = sink.slice();

    say("--- frame ");
    say(std.fmt.allocPrint(gpa, "({d} bytes) ---\n", .{n}) catch "---\n");
    say(out);
    say("\n--- end ---\n");

    if (n == 0) fail("no bytes rendered");
    want(out, "hello qnx", "text");
    want(out, "BOLD", "bold run");
    want(out, "\x1b[1m", "bold attribute");
    want(out, "\u{256d}", "rounded border"); // ╭
    want(out, "48;2;21;21;21", "background fill");
    want(out, "\u{2819}", "spinner frame"); // ⠙
    want(out, "working", "spinner label");
    want(out, "\u{2026}", "one_line ellipsis"); // …
    want(out, "\u{2501}", "divider rule"); // ━
    want(out, "lfm3", "key_value value");
    want(out, "\u{2139}", "alert icon"); // ℹ
    want(out, "Heads up", "alert title");
    want(out, "something happened", "alert message");
    want(out, "\u{2503}", "banner accent"); // ┃
    want(out, "Note:", "banner title");
    want(out, "\u{2588}", "progress bar fill"); // █
    want(out, "download", "progress label");
    want(out, "▼", "thinking expanded arrow"); // ▼
    want(out, "deep thoughts here", "thinking content");
    want(out, "+.50", "matrix value");
    want(out, "today", "matrix column header");
    want(out, "80%", "factor_bars value");
    want(out, "saved to disk", "toast message");
    want(out, "1.5s", "toast countdown");
    want(out, "/status", "autocomplete item");
    want(out, "export Bee data", "autocomplete description");
    want(out, "prefill", "table row");
    want(out, "104", "table value");
    want(out, "\u{251c}", "table separator"); // ├
    want(out, "alpha item", "wrap_table row");
    want(out, "completed", "wrap_table status");
    want(out, "Tool Approval Required", "tool_approval header");
    want(out, "[MEDIUM RISK]", "tool_approval risk");
    want(out, "[y] Approve", "tool_approval action");
    want(out, "focus", "status_bar chip");
    want(out, "50%", "gauge value");
    want(out, "\u{2588}", "heatmap/sparkline block"); // █
    want(out, "cpu", "sparkline label");
    want(out, "w1", "grouped_bars label");
    want(out, "prefill", "bar_chart label");
    want(out, "\u{25cf}", "line_chart plot"); // ●
    want(out, "latency", "line_chart title");
    want(out, "\u{25a0}", "pie_chart legend"); // ■
    want(out, "jan", "dither_area_chart label");
    want(out, "cpu", "chart_panel title");
    want(out, "Title", "markdown heading");
    want(out, "hello", "markdown paragraph");
    want(out, "Heading", "detail_view heading");
    want(out, "hello there", "detail_view transcript");
    want(out, "Coffee", "search_results title");
    want(out, "\u{1F41D}", "bee_splash mark"); // 🐝

    // Modals paint a full-size overlay, so each gets its own scene.
    {
        var ms = openMini(gpa, 48, 14) catch fail("modal scene");
        _ = components.modal.build(&ms.g, ms.root, 0, arena, .{
            .title = "About",
            .width = 36,
            .height = 10,
            .cols = 48,
            .rows = 14,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = amber,
        }) catch fail("modal");
        want(renderMini(&ms, gpa) catch fail("modal render"), "(esc)", "modal title");
    }
    {
        var ms = openMini(gpa, 72, 30) catch fail("help scene");
        iface.help_modal.build(&ms.g, ms.root, 0, arena, .{
            .cols = 72,
            .rows = 30,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = amber,
            .accent = amber,
            .foreground = ink,
            .muted = grey,
        }) catch fail("help_modal");
        const ho = renderMini(&ms, gpa) catch fail("help render");
        want(ho, "/activity", "help_modal command");
        want(ho, "/activity", "help_modal command");
    }
    {
        var ms = openMini(gpa, 72, 30) catch fail("commands scene");
        iface.commands_modal.build(&ms.g, ms.root, 0, arena, .{
            .cols = 72,
            .rows = 30,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = amber,
            .accent = amber,
            .muted = grey,
        }) catch fail("commands_modal");
        want(renderMini(&ms, gpa) catch fail("commands render"), "/quit", "commands_modal entry");
    }
    {
        var ms = openMini(gpa, 72, 30) catch fail("theme modal scene");
        iface.theme_modal.build(&ms.g, ms.root, 0, arena, .{
            .cols = 72,
            .rows = 30,
            .selected = 2,
            .background = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
            .focus_ring = dsl.rgb(0x9d, 0x7c, 0xd8, 0xff),
            .primary = amber,
            .muted = grey,
        }) catch fail("theme_modal");
        want(renderMini(&ms, gpa) catch fail("theme render"), "gruvbox", "theme_modal entry");
    }
    {
        var ms = openMini(gpa, 76, 26) catch fail("answer scene");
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
            .primary = amber,
            .foreground = ink,
            .muted = grey,
            .border = grey,
            .success = green,
            .warning = amber,
            .error_fg = red,
            .info = amber,
            .secondary = grey,
            .accent = amber,
            .badge_fg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff),
        }) catch fail("answer_modal");
        const ao = renderMini(&ms, gpa) catch fail("answer render");
        want(ao, "bold", "answer_modal markdown");
        want(ao, "alpha", "answer_modal table");
    }
    {
        var ms = openMini(gpa, 60, 16) catch fail("login scene");
        _ = iface.login_card.build(&ms.g, ms.root, 0, arena, .{
            .phase = .waiting,
            .url = "https://bee.computer/pair/abcd",
            .border = grey,
            .warning = amber,
            .foreground = ink,
            .primary = amber,
            .muted = grey,
            .error_fg = red,
        }) catch fail("login_card");
        want(renderMini(&ms, gpa) catch fail("login render"), "not logged in", "login_card warning");
    }

    // ---- CLI status line (pure ANSI, no scene) ----------------------------
    var fba = std.heap.FixedBufferAllocator.init(&scratch);
    const a = fba.allocator();
    const line = cli_status.render(a, .{
        .frame_index = 0,
        .seconds = 3,
        .status = "",
        .revealing = "thinking about the question in the background",
        .columns = 80,
    }) catch fail("cli_status.render");
    want(line, "\r\x1b[2K", "cli_status clear");
    want(line, "queen \u{00b7} 3s \u{00b7} Thinking", "cli_status label");
    want(line, "\x1b[90m", "cli_status thought colour");

    ok("substrate + 30 components rendered on QNX");
    ok("cli_status line formatted on QNX");
    say("ALL OK\n");
    return 0;
}
