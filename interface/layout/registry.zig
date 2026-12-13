//! The HTML component registry: one place that maps a tag name (from a
//! transpiled `.html` view) to a termcn-style component builder, resolving
//! semantic colours from the active theme. Adding a component means one arm
//! here plus its `Options` struct, and nothing else.
const std = @import("std");
const dsl = @import("dsl");
const theme = @import("theme");
const c = @import("components");
const spec = @import("spec");
const dither = @import("dither_utils");

const gauge = @import("gauge.zig");
const heatmap = @import("heatmap.zig");
const sparkline = @import("sparkline.zig");
const bar_chart = @import("bar_chart.zig");
const line_chart = @import("line_chart.zig");
const pie_chart = @import("pie_chart.zig");
const grouped_bars = @import("grouped_bars.zig");
const dither_area = @import("dither_area_chart.zig");
const dither_bar = @import("dither_bar_chart.zig");
const dither_line = @import("dither_line_chart.zig");
const dither_pie = @import("dither_pie_chart.zig");
const dither_radar = @import("dither_radar_chart.zig");
const dither_spark = @import("dither_sparkline.zig");
const toaster = @import("toaster.zig");

pub const Attr = struct { name: []const u8, value: []const u8 };

const pal = theme.default.colors;

fn C(rgb: theme.Rgb) dsl.Color {
    return dsl.rgb(rgb.r, rgb.g, rgb.b, 0xff);
}

// --- attribute helpers -------------------------------------------------------
fn eq(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn find(attrs: []const Attr, name: []const u8) ?[]const u8 {
    for (attrs) |a| if (eq(a.name, name)) return a.value;
    return null;
}

fn str(attrs: []const Attr, name: []const u8, default: []const u8) []const u8 {
    return find(attrs, name) orelse default;
}

fn boolAttr(attrs: []const Attr, name: []const u8, default: bool) bool {
    const v = find(attrs, name) orelse return default;
    return eq(v, "true") or eq(v, "1") or eq(v, "yes") or eq(v, "");
}

fn u32Attr(attrs: []const Attr, name: []const u8, default: u32) u32 {
    const v = find(attrs, name) orelse return default;
    return std.fmt.parseInt(u32, v, 10) catch default;
}

fn usizeAttr(attrs: []const Attr, name: []const u8, default: usize) usize {
    const v = find(attrs, name) orelse return default;
    return std.fmt.parseInt(usize, v, 10) catch default;
}

fn f64Attr(attrs: []const Attr, name: []const u8, default: f64) f64 {
    const v = find(attrs, name) orelse return default;
    return std.fmt.parseFloat(f64, v) catch default;
}

fn hexColor(text: []const u8) ?dsl.Color {
    const h = if (text.len > 0 and text[0] == '#') text[1..] else text;
    if (h.len != 6 and h.len != 8) return null;
    for (h) |ch| if (!std.ascii.isHex(ch)) return null;
    const r = std.fmt.parseInt(u8, h[0..2], 16) catch return null;
    const g = std.fmt.parseInt(u8, h[2..4], 16) catch return null;
    const b = std.fmt.parseInt(u8, h[4..6], 16) catch return null;
    const a: u8 = if (h.len == 8) (std.fmt.parseInt(u8, h[6..8], 16) catch 255) else 255;
    return dsl.rgb(r, g, b, a);
}

fn color(attrs: []const Attr, name: []const u8, fallback: dsl.Color) dsl.Color {
    const v = find(attrs, name) orelse return fallback;
    return hexColor(v) orelse semantic(v);
}

fn semantic(name: []const u8) dsl.Color {
    if (eq(name, "primary")) return C(pal.primary);
    if (eq(name, "secondary")) return C(pal.secondary);
    if (eq(name, "accent")) return C(pal.accent);
    if (eq(name, "success")) return C(pal.success);
    if (eq(name, "warning")) return C(pal.warning);
    if (eq(name, "error") or eq(name, "danger")) return C(pal.@"error");
    if (eq(name, "info")) return C(pal.info);
    if (eq(name, "muted")) return C(pal.muted_foreground);
    if (eq(name, "foreground") or eq(name, "text")) return C(pal.foreground);
    if (eq(name, "background") or eq(name, "bg")) return C(pal.background);
    if (eq(name, "border")) return C(pal.border);
    if (eq(name, "focus")) return C(pal.focus_ring);
    return C(pal.primary);
}

fn variantColor(attrs: []const Attr) dsl.Color {
    return semantic(str(attrs, "variant", "primary"));
}

// Icon colours: distinct per variant (info blue, warning yellow, error red,
// success green), independent of the theme's warning/info hues.
fn variantIconColor(v: []const u8) dsl.Color {
    if (eq(v, "success")) return dsl.rgb(0x7f, 0xd8, 0x8f, 0xff);
    if (eq(v, "warning")) return dsl.rgb(0xe5, 0xc0, 0x7b, 0xff);
    if (eq(v, "error")) return dsl.rgb(0xe0, 0x6c, 0x75, 0xff);
    if (eq(v, "info")) return dsl.rgb(0x61, 0xaf, 0xef, 0xff);
    return C(pal.primary);
}

fn variantGlyph(v: []const u8) []const u8 {
    if (eq(v, "success")) return "✓";
    if (eq(v, "warning")) return "⚠";
    if (eq(v, "error")) return "✗";
    if (eq(v, "info")) return "ℹ";
    if (eq(v, "secondary")) return "•";
    return "●";
}

fn borderStyle(attrs: []const Attr) dsl.BorderStyle {
    const v = str(attrs, "border-style", "rounded");
    if (eq(v, "single")) return .single;
    if (eq(v, "double")) return .double;
    if (eq(v, "heavy")) return .heavy;
    return .rounded;
}

fn label(attrs: []const Attr, text: ?[]const u8, fallback: []const u8) []const u8 {
    if (find(attrs, "label")) |l| return l;
    if (text) |t| if (t.len > 0) return t;
    return fallback;
}

fn parsePairs(arena: std.mem.Allocator, src: []const u8) ![]c.key_value.Pair {
    var out: std.ArrayList(c.key_value.Pair) = .empty;
    var it = std.mem.splitScalar(u8, src, ';');
    while (it.next()) |chunk| {
        const trimmed = std.mem.trim(u8, chunk, " \t");
        if (trimmed.len == 0) continue;
        const colon = std.mem.indexOfScalar(u8, trimmed, ':') orelse continue;
        try out.append(arena, .{ .key = trimmed[0..colon], .value = trimmed[colon + 1 ..] });
    }
    return out.items;
}

fn parseList(arena: std.mem.Allocator, src: []const u8, sep: u8) ![][]const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, src, sep);
    while (it.next()) |chunk| {
        const trimmed = std.mem.trim(u8, chunk, " \t");
        if (trimmed.len > 0) try out.append(arena, trimmed);
    }
    return out.items;
}

fn demoFloats(arena: std.mem.Allocator) ![]const f64 {
    const a = try arena.alloc(f64, 10);
    const vals = [_]f64{ 3, 5, 4, 7, 6, 9, 7, 10, 8, 12 };
    @memcpy(a, &vals);
    return a;
}

// --- dispatch ----------------------------------------------------------------
/// Builds a component from its tag. Leaf components are aligned to the start
/// so they hug their content; the `demo` attribute (set by `qnx-tui --component`
/// for the gallery) gives containers sample children.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, tag: []const u8, attrs: []const Attr, text: ?[]const u8) !?dsl.Node {
    const node = try buildInner(g, parent, index, arena, tag, attrs, text);
    if (node) |n| {
        if (hugs(tag)) try g.style(n, 0, 5, 0, 0, 1, 0); // align-self: flex-start
        try demoContent(g, n, tag, attrs);
    }
    return node;
}

// Inline widgets hug their content; everything else fills the parent width.
fn hugs(tag: []const u8) bool {
    const set = [_][]const u8{
        "badge",         "tag",          "spinner",       "link",
        "checkbox",      "checkbox-group", "radio-group",  "progress-bar",
        "progress-circle", "key-value",  "token-usage",   "streaming-text",
        "tool-call",     "thinking-block", "tool-approval", "toast",
        "tooltip",
    };
    for (set) |t| if (eq(tag, t)) return true;
    return false;
}

fn isContainer(tag: []const u8) bool {
    return eq(tag, "box") or eq(tag, "center") or eq(tag, "columns") or eq(tag, "stack") or
        eq(tag, "grid") or eq(tag, "aspect-ratio") or eq(tag, "scroll-view") or
        eq(tag, "chat-thread") or eq(tag, "popover");
}

fn demoContent(g: *dsl.Ui, node: dsl.Node, tag: []const u8, attrs: []const Attr) !void {
    if (!boolAttr(attrs, "demo", false)) return;
    if (eq(tag, "stack") or eq(tag, "columns")) {
        const labels = [_][]const u8{ "one", "two", "three" };
        for (labels, 0..) |l, i| {
            const t = try g.node(.text, node, @intCast(i));
            try g.setFgText(t, l, C(pal.foreground));
        }
        return;
    }
    if (eq(tag, "grid")) {
        for (0..12) |i| {
            const cell = try g.node(.box, node, @intCast(i));
            try g.setWidth(cell, dsl.Dim.cells(11));
            try g.setFlexShrink(cell, 0);
            try g.border(cell, C(pal.border), 15, .rounded);
            const t = try g.node(.text, cell, 0);
            try g.setFgText(t, "cell", C(pal.muted_foreground));
        }
        return;
    }
    if (isContainer(tag)) {
        const t = try g.node(.text, node, 0);
        try g.setFgText(t, "content", C(pal.muted_foreground));
    }
}

fn buildInner(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, tag: []const u8, attrs: []const Attr, text: ?[]const u8) !?dsl.Node {
    // Layout
    if (eq(tag, "box")) {
        const b = try g.node(.box, parent, index);
        try g.setFlexDirection(b, .column);
        try g.setFlexShrink(b, 0);
        try g.setFlexGrow(b, 1);
        try g.setPadding(b, .all, 1);
        if (find(attrs, "variant")) |v| {
            try g.border(b, semantic(v), 15, borderStyle(attrs));
            try g.fill(b, C(pal.background));
        } else {
            try g.border(b, C(pal.border), 15, borderStyle(attrs));
            try g.fill(b, C(pal.background));
        }
        return b;
    }
    if (eq(tag, "center")) return try c.center.build(g, parent, index, .{
        .horizontal = boolAttr(attrs, "horizontal", true),
        .vertical = boolAttr(attrs, "vertical", true),
        .grow = boolAttr(attrs, "grow", true),
    });
    if (eq(tag, "columns")) return try c.columns.build(g, parent, index, .{
        .gap = u32Attr(attrs, "gap", 2),
        .reverse = boolAttr(attrs, "reverse", false),
    });
    if (eq(tag, "stack")) return try c.stack.build(g, parent, index, .{
        .direction = if (eq(str(attrs, "direction", "vertical"), "horizontal")) .horizontal else .vertical,
        .gap = u32Attr(attrs, "gap", 1),
        .grow = boolAttr(attrs, "grow", false),
    });
    if (eq(tag, "grid")) return try c.grid.build(g, parent, index, .{
        .columns = u32Attr(attrs, "columns", 2),
        .gap = u32Attr(attrs, "gap", 1),
        .cell_width = if (find(attrs, "cell-width")) |v| (std.fmt.parseInt(u32, v, 10) catch null) else null,
    });
    if (eq(tag, "aspect-ratio")) return try c.aspect_ratio.build(g, parent, index, .{
        .ratio = @floatCast(f64Attr(attrs, "ratio", 1.0)),
    });
    if (eq(tag, "scroll-view")) return try c.scroll_view.build(g, parent, index, arena, .{
        .height = u32Attr(attrs, "height", 10),
        .width = if (find(attrs, "width")) |v| (std.fmt.parseInt(u32, v, 10) catch null) else null,
        .grow = boolAttr(attrs, "grow", false),
        .border = color(attrs, "border", C(pal.border)),
        .offset = u32Attr(attrs, "offset", 0),
        .total = u32Attr(attrs, "total", 0),
        .thumb = color(attrs, "thumb", C(pal.primary)),
        .track = C(pal.muted),
    });
    if (eq(tag, "divider")) return try c.divider.build(g, parent, index, .{
        .color = color(attrs, "color", C(pal.border)),
        .sides = u32Attr(attrs, "sides", 8),
        .style = borderStyle(attrs),
    });

    // Typography
    if (eq(tag, "badge")) {
        const v = variantColor(attrs);
        return try c.badge.build(g, parent, index, .{
            .label = label(attrs, text, "Badge"),
            .fg = v,
            .bg = C(pal.background),
            .border = v,
            .style = borderStyle(attrs),
            .padding_x = u32Attr(attrs, "padding-x", 1),
            .icon = find(attrs, "icon") orelse variantGlyph(str(attrs, "variant", "default")),
        });
    }
    if (eq(tag, "tag")) {
        return try c.tag.build(g, parent, index, .{
            .label = label(attrs, text, "tag"),
            .fg = color(attrs, "color", C(pal.foreground)),
            .bg = if (find(attrs, "bg")) |b| hexColor(b) else null,
            .border = if (find(attrs, "border")) |b| hexColor(b) else C(pal.border),
            .muted_fg = C(pal.muted_foreground),
            .style = borderStyle(attrs),
            .padding_x = u32Attr(attrs, "padding-x", 1),
            .removable = boolAttr(attrs, "removable", false),
        });
    }
    if (eq(tag, "link")) return try c.link.build(g, parent, index, arena, .{
        .label = label(attrs, text, "link"),
        .url = str(attrs, "href", str(attrs, "url", "https://termcn.dev")),
        .fg = color(attrs, "color", C(pal.primary)),
        .underline = boolAttr(attrs, "underline", true),
        .show_url = boolAttr(attrs, "show-url", false),
        .muted_fg = C(pal.muted_foreground),
    });
    if (eq(tag, "big-text")) return try c.big_text.build(g, parent, index, arena, .{
        .text = label(attrs, text, "TEXT"),
        .fg = color(attrs, "color", C(pal.primary)),
        .letter_spacing = u32Attr(attrs, "spacing", 1),
    });
    if (eq(tag, "markdown")) {
        const box = try g.node(.box, parent, index);
        try g.setFlexDirection(box, .column);
        try g.setFlexShrink(box, 0);
        _ = try c.markdown.build(g, box, 0, arena, .{
            .content = text orelse "",
            .accent = color(attrs, "accent", C(pal.primary)),
            .foreground = C(pal.foreground),
            .muted = C(pal.muted_foreground),
        });
        return box;
    }

    // Input
    if (eq(tag, "text-input")) return try c.text_input.build(g, parent, index, arena, .{
        .value = str(attrs, "value", ""),
        .placeholder = str(attrs, "placeholder", "Type…"),
        .prompt = str(attrs, "prompt", "❯ "),
        .label = find(attrs, "label"),
        .focused = boolAttr(attrs, "focused", true),
        .cursor = if (find(attrs, "cursor")) |v| (std.fmt.parseInt(usize, v, 10) catch null) else null,
        .width = if (find(attrs, "width")) |v| (std.fmt.parseInt(u32, v, 10) catch null) else null,
        .label_fg = C(pal.muted_foreground),
        .fg = C(pal.foreground),
        .placeholder_fg = C(pal.muted_foreground),
        .prompt_fg = C(pal.primary),
        .cursor_fg = C(pal.background),
        .bg = C(pal.background),
        .border = color(attrs, "border", C(pal.border)),
    });
    if (eq(tag, "text-area")) return try c.text_area.build(g, parent, index, arena, .{
        .value = str(attrs, "value", ""),
        .placeholder = str(attrs, "placeholder", "Write a message…"),
        .label = find(attrs, "label"),
        .rows = u32Attr(attrs, "rows", 4),
        .width = if (find(attrs, "width")) |v| (std.fmt.parseInt(u32, v, 10) catch null) else null,
        .focused = boolAttr(attrs, "focused", true),
        .show_line_numbers = boolAttr(attrs, "line-numbers", false),
        .label_fg = C(pal.muted_foreground),
        .fg = C(pal.foreground),
        .placeholder_fg = C(pal.muted_foreground),
        .muted_fg = C(pal.muted_foreground),
        .bg = C(pal.background),
        .border = color(attrs, "border", C(pal.border)),
    });

    // Selection
    if (eq(tag, "checkbox")) return try c.checkbox.build(g, parent, index, .{
        .label = label(attrs, text, "option"),
        .state = parseCheckState(str(attrs, "state", "unchecked")),
        .focused = boolAttr(attrs, "focused", false),
        .fg = C(pal.foreground),
        .muted_fg = C(pal.muted_foreground),
        .accent = C(pal.primary),
        .focus_fg = C(pal.focus_ring),
    });
    if (eq(tag, "checkbox-group")) {
        const labels = try parseList(arena, str(attrs, "items", "one,two,three"), ',');
        const items = try arena.alloc(c.checkbox_group.Item, labels.len);
        for (labels, 0..) |l, i| items[i] = .{ .label = l, .state = .unchecked };
        return try c.checkbox_group.build(g, parent, index, .{
            .items = items,
            .heading = find(attrs, "heading"),
            .fg = C(pal.foreground),
            .muted_fg = C(pal.muted_foreground),
            .accent = C(pal.primary),
            .focus_fg = C(pal.focus_ring),
        });
    }
    if (eq(tag, "radio-group")) {
        const labels = try parseList(arena, str(attrs, "items", "one,two,three"), ',');
        const items = try arena.alloc(c.radio_group.Item, labels.len);
        for (labels, 0..) |l, i| items[i] = .{ .label = l };
        return try c.radio_group.build(g, parent, index, .{
            .items = items,
            .selected = usizeAttr(attrs, "selected", 0),
            .heading = find(attrs, "heading"),
            .fg = C(pal.foreground),
            .muted_fg = C(pal.muted_foreground),
            .accent = C(pal.primary),
        });
    }

    // Data
    if (eq(tag, "key-value")) return try c.key_value.build(g, parent, index, .{
        .pairs = try parsePairs(arena, str(attrs, "pairs", "model:lfm3;tok/s:36")),
        .key_fg = C(pal.muted_foreground),
        .value_fg = C(pal.foreground),
    });
    if (eq(tag, "card")) return try buildCard(g, parent, index, arena, attrs, text);
    if (eq(tag, "table")) return try buildTable(g, parent, index, arena, attrs);
    if (eq(tag, "wrap-table")) return try buildWrapTable(g, parent, index, arena, attrs);
    if (eq(tag, "diff-view")) return try buildDiff(g, parent, index, arena, attrs);
    if (eq(tag, "directory-tree")) return try buildTree(g, parent, index, arena, attrs);

    // Feedback
    if (eq(tag, "alert")) return try c.alert.build(g, parent, index, .{
        .variant = parseAlertVariant(str(attrs, "variant", "info")),
        .color = color(attrs, "color", variantIconColor(str(attrs, "variant", "info"))),
        .muted_fg = C(pal.muted_foreground),
        .body_fg = C(pal.foreground),
        .title = find(attrs, "title"),
        .message = text,
        .appendix = find(attrs, "appendix"),
        .bordered = boolAttr(attrs, "bordered", true),
        .border_style = borderStyle(attrs),
    });
    if (eq(tag, "banner")) return try c.banner.build(g, parent, index, arena, .{
        .variant = parseBannerVariant(str(attrs, "variant", "info")),
        .color = variantIconColor(str(attrs, "variant", "info")),
        .muted_fg = C(pal.muted_foreground),
        .body_fg = C(pal.foreground),
        .text = text orelse str(attrs, "text", "Banner"),
        .title = find(attrs, "title"),
        .dismissible = boolAttr(attrs, "dismissible", false),
        .accent_char = str(attrs, "accent", "┃"),
        .gap = u32Attr(attrs, "gap", 1),
    });
    if (eq(tag, "toast")) return try toaster.build(g, parent, index, arena, .{
        .message = text orelse str(attrs, "message", "Saved"),
        .variant = parseToastVariant(str(attrs, "variant", "info")),
        .color = variantIconColor(str(attrs, "variant", "info")),
        .fg = C(pal.foreground),
        .muted_fg = C(pal.muted_foreground),
        .bg = C(pal.background),
        .remaining_ms = u32Attr(attrs, "remaining", 1500),
        .duration_ms = u32Attr(attrs, "duration", 3000),
    });
    if (eq(tag, "progress-bar")) return try c.progress_bar.build(g, parent, index, arena, .{
        .value = f64Attr(attrs, "value", 50),
        .max = f64Attr(attrs, "max", 100),
        .width = u32Attr(attrs, "width", 24),
        .label = find(attrs, "label"),
        .show_percent = boolAttr(attrs, "percent", true),
        .show_value = boolAttr(attrs, "show-value", false),
        .indeterminate = boolAttr(attrs, "indeterminate", false),
        .frame = usizeAttr(attrs, "frame", 0),
        .fill = color(attrs, "color", C(pal.primary)),
        .track = C(pal.muted),
        .label_fg = C(pal.foreground),
        .muted_fg = C(pal.muted_foreground),
    });
    if (eq(tag, "progress-circle")) return try c.progress_circle.build(g, parent, index, arena, .{
        .value = f64Attr(attrs, "value", 65),
        .max = f64Attr(attrs, "max", 100),
        .size = u32Attr(attrs, "size", 9),
        .label = find(attrs, "label"),
        .show_percent = boolAttr(attrs, "percent", true),
        .fill = color(attrs, "color", C(pal.primary)),
        .track = C(pal.muted),
        .label_fg = C(pal.foreground),
    });
    if (eq(tag, "spinner")) return try c.spinner.build(g, parent, index, arena, .{
        .type = if (eq(str(attrs, "type", "dots"), "earth")) .earth else .dots,
        .frame = usizeAttr(attrs, "frame", 1),
        .label = find(attrs, "label"),
        .default_color = C(pal.muted_foreground),
    });
    if (eq(tag, "multi-progress")) return try buildMultiProgress(g, parent, index, arena, attrs);

    // Overlays
    if (eq(tag, "modal")) return try buildModal(g, parent, index, arena, attrs);
    if (eq(tag, "dialog")) return try buildDialog(g, parent, index, attrs, text);
    if (eq(tag, "drawer")) return try c.drawer.build(g, parent, index, .{
        .title = str(attrs, "title", "Drawer"),
        .subtitle = find(attrs, "subtitle"),
        .edge = parseEdge(str(attrs, "edge", "right")),
        .size = usizeAttr(attrs, "size", 30),
        .cols = usizeAttr(attrs, "cols", 80),
        .rows = usizeAttr(attrs, "rows", 24),
        .background = C(pal.background),
        .border = C(pal.border),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
    });
    if (eq(tag, "popover")) return try c.popover.build(g, parent, index, .{
        .title = find(attrs, "title"),
        .x = usizeAttr(attrs, "x", 4),
        .y = usizeAttr(attrs, "y", 2),
        .width = usizeAttr(attrs, "width", 30),
        .height = if (find(attrs, "height")) |v| (std.fmt.parseInt(usize, v, 10) catch null) else null,
        .background = C(pal.background),
        .border = C(pal.border),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
    });
    if (eq(tag, "tooltip")) return try c.tooltip.build(g, parent, index, .{
        .text = text orelse str(attrs, "text", "Tooltip"),
        .placement = parsePlacement(str(attrs, "placement", "bottom")),
        .foreground = C(pal.foreground),
        .background = C(pal.background),
        .border = C(pal.border),
    });

    // Navigation
    if (eq(tag, "command-palette")) return try buildPalette(g, parent, index, arena, attrs);

    // AI
    if (eq(tag, "chat-message")) return try c.chat_message.build(g, parent, index, arena, .{
        .role = parseRole(str(attrs, "role", "assistant")),
        .content = text orelse str(attrs, "content", ""),
        .name = find(attrs, "name"),
        .timestamp = find(attrs, "timestamp"),
        .streaming = boolAttr(attrs, "streaming", false),
        .collapsed = boolAttr(attrs, "collapsed", false),
        .border = if (find(attrs, "border")) |b| hexColor(b) else C(pal.border),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .user_color = C(pal.primary),
        .assistant_color = C(pal.success),
    });
    if (eq(tag, "chat-thread")) return try c.chat_thread.build(g, parent, index, .{
        .gap = u32Attr(attrs, "gap", 1),
        .grow = boolAttr(attrs, "grow", true),
        .padding = u32Attr(attrs, "padding", 0),
    });
    if (eq(tag, "thinking-block")) return try c.thinking_block.build(g, parent, index, arena, .{
        .content = text orelse str(attrs, "content", ""),
        .streaming = boolAttr(attrs, "streaming", false),
        .collapsed = boolAttr(attrs, "collapsed", true),
        .label = str(attrs, "label", "Thought"),
        .token_count = if (find(attrs, "tokens")) |v| (std.fmt.parseInt(u64, v, 10) catch null) else null,
        .duration_ms = if (find(attrs, "duration")) |v| (std.fmt.parseInt(u64, v, 10) catch null) else null,
        .border_color = C(pal.border),
        .muted_fg = C(pal.muted_foreground),
        .primary_fg = C(pal.primary),
    });
    if (eq(tag, "tool-approval")) return try buildToolApproval(g, parent, index, arena, attrs);
    if (eq(tag, "tool-call")) return try buildToolCall(g, parent, index, arena, attrs, text);
    if (eq(tag, "file-change")) return try buildFileChange(g, parent, index, arena, attrs);
    if (eq(tag, "model-selector")) return try buildModelSelector(g, parent, index, arena, attrs);
    if (eq(tag, "streaming-text")) return try c.streaming_text.build(g, parent, index, .{
        .text = text orelse "",
        .streaming = boolAttr(attrs, "streaming", true),
        .cursor = boolAttr(attrs, "cursor", true),
        .cursor_fg = C(pal.primary),
        .fg = C(pal.foreground),
    });
    if (eq(tag, "token-usage")) return try c.token_usage.build(g, parent, index, arena, .{
        .prompt_tokens = u32Attr(attrs, "prompt", 1200),
        .completion_tokens = u32Attr(attrs, "completion", 340),
        .cost_usd = f64Attr(attrs, "cost", 0.0042),
        .context_used = if (find(attrs, "used")) |v| (std.fmt.parseInt(u64, v, 10) catch null) else 12000,
        .context_max = if (find(attrs, "max")) |v| (std.fmt.parseInt(u64, v, 10) catch null) else 32000,
        .show_meter = boolAttr(attrs, "meter", true),
        .prompt_fg = C(pal.info),
        .completion_fg = C(pal.success),
        .muted = C(pal.muted_foreground),
        .primary = C(pal.primary),
    });

    // Charts
    if (eq(tag, "bar-chart")) return try bar_chart.build(g, parent, index, arena, .{
        .data = try demoBarItems(arena),
        .width = usizeAttr(attrs, "width", 30),
        .title = find(attrs, "title"),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
    });
    if (eq(tag, "line-chart")) return try line_chart.build(g, parent, index, arena, .{
        .data = try demoLinePoints(arena),
        .width = usizeAttr(attrs, "width", 34),
        .height = usizeAttr(attrs, "height", 8),
        .title = find(attrs, "title"),
        .color = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .primary = C(pal.primary),
    });
    if (eq(tag, "pie-chart")) return try pie_chart.build(g, parent, index, arena, .{
        .data = try demoPieItems(arena),
        .radius = usizeAttr(attrs, "radius", 4),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .default_colors = &dither_colors,
    });
    if (eq(tag, "gauge")) return try gauge.build(g, parent, index, arena, .{
        .value = f64Attr(attrs, "value", 50),
        .title = find(attrs, "title"),
        .color = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .foreground = C(pal.foreground),
        .size = blk: {
            const v = str(attrs, "size", "md");
            if (eq(v, "sm")) break :blk .sm;
            if (eq(v, "lg")) break :blk .lg;
            break :blk .md;
        },
    });
    if (eq(tag, "heatmap")) return try buildHeatmap(g, parent, index, arena, attrs);
    if (eq(tag, "sparkline")) return try sparkline.build(g, parent, index, arena, .{
        .data = try demoFloats(arena),
        .width = usizeAttr(attrs, "width", 20),
        .height = usizeAttr(attrs, "height", 3),
        .color = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .label = find(attrs, "label") orelse "sparkline",
        .variant = parseVariant(str(attrs, "variant", "gradient")),
    });
    if (eq(tag, "dither-sparkline")) return try dither_spark.build(g, parent, index, arena, .{
        .data = try demoFloats(arena),
        .width = usizeAttr(attrs, "width", 24),
        .height = usizeAttr(attrs, "height", 3),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .color = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .label = find(attrs, "label") orelse "sparkline",
    });
    if (eq(tag, "dither-area-chart")) return try dither_area.build(g, parent, index, arena, .{
        .data = try demoAreaPoints(arena),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .width = usizeAttr(attrs, "width", 40),
        .height = usizeAttr(attrs, "height", 7),
        .primary = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .border = C(pal.border),
    });
    if (eq(tag, "dither-bar-chart")) return try dither_bar.build(g, parent, index, arena, .{
        .rows = try demoDitherRows(arena),
        .width = usizeAttr(attrs, "width", 40),
        .mode = parseBarMode(str(attrs, "mode", "grouped")),
        .col_labels = try parseList(arena, str(attrs, "cols", "one,two"), ','),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .primary = C(pal.primary),
        .muted = C(pal.muted_foreground),
        .default_colors = &dither_colors,
    });
    if (eq(tag, "dither-line-chart")) return try dither_line.build(g, parent, index, arena, .{
        .series = try demoDitherSeries(arena),
        .width = usizeAttr(attrs, "width", 36),
        .height = usizeAttr(attrs, "height", 7),
        .title = find(attrs, "title"),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .primary = C(pal.primary),
        .muted = C(pal.muted_foreground),
    });
    if (eq(tag, "dither-pie-chart")) return try dither_pie.build(g, parent, index, arena, .{
        .data = try demoDitherPieItems(arena),
        .radius = usizeAttr(attrs, "radius", 5),
        .donut = f64Attr(attrs, "donut", 0.0),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .default_colors = &dither_colors,
    });
    if (eq(tag, "dither-radar-chart")) return try dither_radar.build(g, parent, index, arena, .{
        .axes = try parseList(arena, str(attrs, "axes", "speed,quality,cost,size,trust"), ','),
        .series = try demoRadarSeries(arena),
        .radius = usizeAttr(attrs, "radius", 6),
        .variant = parseVariant(str(attrs, "variant", "gradient")),
        .grid_color = C(pal.muted),
        .muted = C(pal.muted_foreground),
        .foreground = C(pal.foreground),
        .default_colors = &dither_colors,
        .primary = C(pal.primary),
    });
    if (eq(tag, "grouped-bars")) return try grouped_bars.build(g, parent, index, arena, .{
        .rows = try demoGroupedRows(arena),
        .width = usizeAttr(attrs, "width", 40),
        .col_labels = try parseList(arena, str(attrs, "cols", "we,last"), ','),
        .primary = C(pal.primary),
        .muted = C(pal.muted_foreground),
    });

    return null;
}

// --- box decoration (themed raw <box>) --------------------------------------
pub fn decorateBox(g: *dsl.Ui, node: dsl.Node, attrs: []const Attr) !void {    if (find(attrs, "variant")) |v| {
        try g.border(node, semantic(v), u32Attr(attrs, "border-sides", 15), borderStyle(attrs));
        try g.fill(node, C(pal.background));
    } else if (find(attrs, "bordered")) |b| {
        if (eq(b, "true") or eq(b, "1")) try g.border(node, C(pal.border), 15, borderStyle(attrs));
    }
}

// --- complex builders --------------------------------------------------------
fn buildCard(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr, text: ?[]const u8) !dsl.Node {
    const sections = try arena.alloc(spec.Section, 1);
    sections[0] = .{ .markdown = text orelse str(attrs, "body", "") };
    return try c.card.build(g, arena, parent, index, .{
        .title = str(attrs, "title", "Card"),
        .subtitle = find(attrs, "subtitle"),
        .footer = find(attrs, "footer"),
        .border = C(pal.border),
        .title_fg = C(pal.primary),
        .body_fg = C(pal.foreground),
        .muted_fg = C(pal.muted_foreground),
        .style = borderStyle(attrs),
    }, .{ .title = str(attrs, "title", "Card"), .subtitle = find(attrs, "subtitle"), .sections = sections, .footer = find(attrs, "footer") });
}

fn buildTable(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const cols = try arena.alloc(c.table.Column, 2);
    cols[0] = .{ .header = "stage", .alignment = .left };
    cols[1] = .{ .header = "tok/s", .alignment = .left };
    const rows = try arena.alloc([]const []const u8, 2);
    rows[0] = &.{ "prefill", "104" };
    rows[1] = &.{ "decode", "36" };
    return try c.table.build(g, parent, index, arena, .{
        .columns = cols,
        .rows = rows,
        .total_width = usizeAttr(attrs, "width", 40),
        .border_color = C(pal.border),
        .header_fg = C(pal.primary),
        .body_fg = C(pal.foreground),
        .muted_fg = C(pal.muted_foreground),
    });
}

fn buildWrapTable(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const cols = try arena.alloc(c.wrap_table.Column, 2);
    cols[0] = .{ .header = "name", .alignment = .left };
    cols[1] = .{ .header = "status", .alignment = .left };
    const rows = try arena.alloc([]const []const u8, 2);
    rows[0] = &.{ "alpha item", "completed" };
    rows[1] = &.{ "beta item", "failed" };
    return try c.wrap_table.build(g, parent, index, arena, .{
        .columns = cols,
        .rows = rows,
        .total_width = usizeAttr(attrs, "width", 44),
        .border_color = C(pal.border),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .success = C(pal.success),
        .warning = C(pal.warning),
        .error_fg = C(pal.@"error"),
    });
}

fn buildDiff(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const lines = try arena.alloc(c.diff_view.Line, 6);
    lines[0] = .{ .kind = .hunk, .text = "@@ -1,3 +1,3 @@" };
    lines[1] = .{ .kind = .context, .text = "fn main() void {" };
    lines[2] = .{ .kind = .delete, .text = "    old_call();" };
    lines[3] = .{ .kind = .add, .text = "    new_call() catch unreachable;" };
    lines[4] = .{ .kind = .context, .text = "}" };
    lines[5] = .{ .kind = .meta, .text = "2 files changed" };
    return try c.diff_view.build(g, parent, index, arena, .{
        .lines = lines,
        .show_line_numbers = boolAttr(attrs, "line-numbers", true),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .add = C(pal.success),
        .del = C(pal.@"error"),
        .accent = C(pal.info),
    });
}

fn buildTree(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const entries = try arena.alloc(c.directory_tree.Entry, 6);
    entries[0] = .{ .name = "src", .depth = 0, .is_dir = true, .expanded = true };
    entries[1] = .{ .name = "main.zig", .depth = 1, .last = false };
    entries[2] = .{ .name = "components", .depth = 1, .is_dir = true, .expanded = true, .last = true };
    entries[3] = .{ .name = "badge.zig", .depth = 2, .selected = true, .ancestors_last = &.{ false, true } };
    entries[4] = .{ .name = "card.zig", .depth = 2, .last = true, .ancestors_last = &.{ false, true } };
    entries[5] = .{ .name = "build.zig", .depth = 0, .last = true };
    return try c.directory_tree.build(g, parent, index, arena, .{
        .entries = entries,
        .heading = find(attrs, "heading"),
        .folder_color = C(pal.primary),
        .file_color = C(pal.foreground),
        .selected_fg = C(pal.background),
        .selected_bg = C(pal.primary),
        .muted = C(pal.muted_foreground),
    });
}

fn buildMultiProgress(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const items = try arena.alloc(c.multi_progress.Item, 2);
    items[0] = .{ .label = "download", .value = 50, .total = 100, .status = .running };
    items[1] = .{ .label = "decode", .value = 36, .total = 36, .status = .done };
    return try c.multi_progress.build(g, parent, index, arena, .{
        .items = items,
        .compact = boolAttr(attrs, "compact", false),
        .success_fg = C(pal.success),
        .error_fg = C(pal.@"error"),
        .muted_fg = C(pal.muted_foreground),
        .primary_fg = C(pal.primary),
    });
}

fn buildModal(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const nodes = try c.modal.build(g, parent, index, arena, .{
        .title = str(attrs, "title", "About"),
        .width = usizeAttr(attrs, "width", 36),
        .height = usizeAttr(attrs, "height", 10),
        .cols = usizeAttr(attrs, "cols", 80),
        .rows = usizeAttr(attrs, "rows", 24),
        .background = C(pal.background),
        .focus_ring = C(pal.focus_ring),
        .primary = C(pal.primary),
        .border_style = borderStyle(attrs),
    });
    return nodes.panel;
}

fn buildDialog(g: *dsl.Ui, parent: dsl.Node, index: u32, attrs: []const Attr, text: ?[]const u8) !dsl.Node {
    const buttons = [_]c.dialog.Button{
        .{ .label = "[ Cancel ]", .primary = true },
        .{ .label = "[ Delete ]", .danger = true },
    };
    return try c.dialog.build(g, parent, index, .{
        .title = str(attrs, "title", "Are you sure?"),
        .message = text orelse find(attrs, "message"),
        .buttons = &buttons,
        .cols = usizeAttr(attrs, "cols", 80),
        .rows = usizeAttr(attrs, "rows", 24),
        .width = usizeAttr(attrs, "width", 52),
        .background = C(pal.background),
        .border = C(pal.border),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .danger = C(pal.@"error"),
    });
}

fn buildPalette(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const items = try arena.alloc(c.command_palette.Item, 4);
    items[0] = .{ .label = "New chat", .description = "Start a fresh thread", .shortcut = "⌘N" };
    items[1] = .{ .label = "Change model", .description = "Pick a different model", .shortcut = "⌘M" };
    items[2] = .{ .label = "Toggle theme", .description = "Switch light / dark", .shortcut = "⌘T" };
    items[3] = .{ .label = "Quit", .shortcut = "⌘Q" };
    return try c.command_palette.build(g, parent, index, arena, .{
        .query = str(attrs, "query", ""),
        .items = items,
        .selected = usizeAttr(attrs, "selected", 1),
        .cols = usizeAttr(attrs, "cols", 80),
        .rows = usizeAttr(attrs, "rows", 24),
        .open = boolAttr(attrs, "open", true),
        .background = C(pal.background),
        .focus_ring = C(pal.focus_ring),
        .primary = C(pal.primary),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .selection = C(pal.selection),
    });
}

fn buildToolApproval(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const args = try arena.alloc(c.tool_approval.Arg, 1);
    args[0] = .{ .key = "path", .value = "\"src/main.zig\"" };
    return try c.tool_approval.build(g, parent, index, arena, .{
        .name = str(attrs, "name", "read_file"),
        .description = str(attrs, "description", "Read a file from disk"),
        .args = args,
        .risk = parseRisk(str(attrs, "risk", "medium")),
        .always_allow = boolAttr(attrs, "always-allow", true),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .primary = C(pal.primary),
        .accent = C(pal.accent),
        .success = C(pal.success),
        .error_fg = C(pal.@"error"),
        .warning = C(pal.warning),
    });
}

fn buildToolCall(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr, text: ?[]const u8) !dsl.Node {
    const args = try arena.alloc(c.tool_call.Arg, 1);
    args[0] = .{ .key = "query", .value = "\"tok/s\"" };
    return try c.tool_call.build(g, parent, index, arena, .{
        .name = str(attrs, "name", "search"),
        .status = parseCallStatus(str(attrs, "status", "success")),
        .args = args,
        .result = text orelse find(attrs, "result"),
        .elapsed_ms = if (find(attrs, "elapsed")) |v| (std.fmt.parseInt(u64, v, 10) catch null) else 42,
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .primary = C(pal.primary),
        .success = C(pal.success),
        .error_fg = C(pal.@"error"),
    });
}

fn buildFileChange(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const lines = try arena.alloc(c.diff_view.Line, 2);
    lines[0] = .{ .kind = .delete, .text = "old();" };
    lines[1] = .{ .kind = .add, .text = "new();" };
    const files = try arena.alloc(c.file_change.File, 2);
    files[0] = .{ .path = "src/main.zig", .status = .modified, .additions = 12, .deletions = 4, .expanded = true, .diff_lines = lines };
    files[1] = .{ .path = "docs/README.md", .status = .added, .additions = 30 };
    return try c.file_change.build(g, parent, index, arena, .{
        .files = files,
        .heading = find(attrs, "heading"),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .add = C(pal.success),
        .del = C(pal.@"error"),
        .accent = C(pal.warning),
    });
}

fn buildModelSelector(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const models = try arena.alloc(c.model_selector.Model, 3);
    models[0] = .{ .name = "claude-sonnet", .provider = "anthropic", .context_window = 200000 };
    models[1] = .{ .name = "gpt-5", .provider = "openai", .context_window = 400000 };
    models[2] = .{ .name = "qwen3.5-4b", .provider = "local", .context_window = 32768, .description = "on-device" };
    return try c.model_selector.build(g, parent, index, arena, .{
        .models = models,
        .selected = usizeAttr(attrs, "selected", 0),
        .heading = find(attrs, "heading"),
        .foreground = C(pal.foreground),
        .muted = C(pal.muted_foreground),
        .primary = C(pal.primary),
        .selection = C(pal.selection),
    });
}

fn buildHeatmap(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, attrs: []const Attr) !dsl.Node {
    const data = try arena.alloc([]const f64, 2);
    data[0] = &.{ 1, 2, 3, 4, 5 };
    data[1] = &.{ 5, 4, 3, 2, 1 };
    const labels = try arena.alloc([]const u8, 2);
    labels[0] = "a";
    labels[1] = "b";
    return try heatmap.build(g, parent, index, arena, .{
        .data = data,
        .row_labels = labels,
        .col_labels = try parseList(arena, str(attrs, "cols", "q1,q2,q3,q4,q5"), ','),
        .primary = C(pal.primary),
        .muted = C(pal.muted_foreground),
    });
}

// --- demo data ---------------------------------------------------------------
const dither_colors = [_]dsl.Color{
    dsl.rgb(0x96, 0x6e, 0xff, 0xff), dsl.rgb(0x35, 0x90, 0xf3, 0xff),
    dsl.rgb(0x28, 0xd2, 0x6e, 0xff), dsl.rgb(0xff, 0x96, 0x32, 0xff),
    dsl.rgb(0xf0, 0x5a, 0xbe, 0xff), dsl.rgb(0xf0, 0x46, 0x46, 0xff),
};

fn demoBarItems(arena: std.mem.Allocator) ![]bar_chart.Item {
    const a = try arena.alloc(bar_chart.Item, 3);
    a[0] = .{ .label = "prefill", .value = 104 };
    a[1] = .{ .label = "decode", .value = 36 };
    a[2] = .{ .label = "ttft", .value = 18 };
    return a;
}

fn demoLinePoints(arena: std.mem.Allocator) ![]line_chart.Point {
    const a = try arena.alloc(line_chart.Point, 8);
    const vals = [_]f64{ 1, 4, 2, 6, 3, 7, 5, 9 };
    for (vals, 0..) |v, i| a[i] = .{ .value = v };
    return a;
}

fn demoAreaPoints(arena: std.mem.Allocator) ![]dither_area.Point {
    const a = try arena.alloc(dither_area.Point, 6);
    const labels = [_][]const u8{ "jan", "feb", "mar", "apr", "may", "jun" };
    const vals = [_]f64{ 1, 4, 3, 6, 5, 8 };
    for (vals, 0..) |v, i| a[i] = .{ .value = v, .label = labels[i] };
    return a;
}

fn demoPieItems(arena: std.mem.Allocator) ![]pie_chart.Item {
    const a = try arena.alloc(pie_chart.Item, 3);
    a[0] = .{ .label = "a", .value = 3 };
    a[1] = .{ .label = "b", .value = 5 };
    a[2] = .{ .label = "c", .value = 2 };
    return a;
}

fn demoDitherPieItems(arena: std.mem.Allocator) ![]dither_pie.Item {
    const a = try arena.alloc(dither_pie.Item, 3);
    a[0] = .{ .label = "a", .value = 3 };
    a[1] = .{ .label = "b", .value = 5 };
    a[2] = .{ .label = "c", .value = 2 };
    return a;
}

fn demoGroupedRows(arena: std.mem.Allocator) ![]grouped_bars.Row {
    const rows = try arena.alloc(grouped_bars.Row, 2);
    const c0 = try arena.alloc(grouped_bars.Cell, 2);
    c0[0] = .{ .value = 3 };
    c0[1] = .{ .value = -2 };
    const c1 = try arena.alloc(grouped_bars.Cell, 2);
    c1[0] = .{ .value = 5 };
    c1[1] = .{ .value = 1 };
    rows[0] = .{ .label = "w1", .cells = c0 };
    rows[1] = .{ .label = "w2", .cells = c1 };
    return rows;
}

fn demoDitherRows(arena: std.mem.Allocator) ![]dither_bar.Row {
    const rows = try arena.alloc(dither_bar.Row, 2);
    const c0 = try arena.alloc(dither_bar.Cell, 2);
    c0[0] = .{ .value = 3, .color = dither_colors[0] };
    c0[1] = .{ .value = 2, .color = dither_colors[1] };
    const c1 = try arena.alloc(dither_bar.Cell, 2);
    c1[0] = .{ .value = 5, .color = dither_colors[0] };
    c1[1] = .{ .value = 1, .color = dither_colors[1] };
    rows[0] = .{ .label = "run", .cells = c0 };
    rows[1] = .{ .label = "test", .cells = c1 };
    return rows;
}

fn demoDitherSeries(arena: std.mem.Allocator) ![]dither_line.Series {
    const a = try arena.alloc(dither_line.Series, 2);
    const s0 = try arena.alloc(f64, 12);
    const v0 = [_]f64{ 3, 5, 4, 7, 6, 9, 7, 10, 8, 12, 10, 13 };
    @memcpy(s0, &v0);
    const s1 = try arena.alloc(f64, 12);
    const v1 = [_]f64{ 8, 6, 7, 5, 6, 4, 6, 5, 7, 6, 8, 7 };
    @memcpy(s1, &v1);
    a[0] = .{ .label = "fast", .values = s0, .color = dither_colors[0] };
    a[1] = .{ .label = "slow", .values = s1, .color = dither_colors[1] };
    return a;
}

fn demoRadarSeries(arena: std.mem.Allocator) ![]dither_radar.Series {
    const a = try arena.alloc(dither_radar.Series, 2);
    const s0 = try arena.alloc(f64, 5);
    const v0 = [_]f64{ 0.8, 0.6, 0.4, 0.7, 0.9 };
    @memcpy(s0, &v0);
    const s1 = try arena.alloc(f64, 5);
    const v1 = [_]f64{ 0.5, 0.9, 0.7, 0.4, 0.6 };
    @memcpy(s1, &v1);
    a[0] = .{ .label = "model-a", .values = s0, .color = dither_colors[0] };
    a[1] = .{ .label = "model-b", .values = s1, .color = dither_colors[1] };
    return a;
}

// --- enum parsers ------------------------------------------------------------
fn parseCheckState(v: []const u8) c.checkbox.State {
    if (eq(v, "checked")) return .checked;
    if (eq(v, "indeterminate")) return .indeterminate;
    return .unchecked;
}

fn parseAlertVariant(v: []const u8) c.alert.Variant {
    if (eq(v, "success")) return .success;
    if (eq(v, "warning")) return .warning;
    if (eq(v, "error")) return .@"error";
    return .info;
}

fn parseBannerVariant(v: []const u8) c.banner.Variant {
    if (eq(v, "success")) return .success;
    if (eq(v, "warning")) return .warning;
    if (eq(v, "error")) return .@"error";
    if (eq(v, "neutral")) return .neutral;
    return .info;
}

fn parseToastVariant(v: []const u8) c.toast.Variant {
    if (eq(v, "success")) return .success;
    if (eq(v, "warning")) return .warning;
    if (eq(v, "error")) return .@"error";
    return .info;
}

fn parseRisk(v: []const u8) c.tool_approval.Risk {
    if (eq(v, "low")) return .low;
    if (eq(v, "high")) return .high;
    return .medium;
}

fn parseCallStatus(v: []const u8) c.tool_call.Status {
    if (eq(v, "pending")) return .pending;
    if (eq(v, "running")) return .running;
    if (eq(v, "error")) return .@"error";
    return .success;
}

fn parseRole(v: []const u8) c.chat_message.Role {
    if (eq(v, "user")) return .user;
    if (eq(v, "system")) return .system;
    if (eq(v, "tool")) return .tool;
    return .assistant;
}

fn parseEdge(v: []const u8) c.drawer.Edge {
    if (eq(v, "left")) return .left;
    if (eq(v, "top")) return .top;
    if (eq(v, "bottom")) return .bottom;
    return .right;
}

fn parsePlacement(v: []const u8) c.tooltip.Placement {
    if (eq(v, "top")) return .top;
    if (eq(v, "left")) return .left;
    if (eq(v, "right")) return .right;
    return .bottom;
}

fn parseVariant(v: []const u8) dither.DitherVariant {
    if (eq(v, "dotted")) return .dotted;
    if (eq(v, "hatched")) return .hatched;
    if (eq(v, "solid")) return .solid;
    return .gradient;
}

fn parseBarMode(v: []const u8) dither_bar.Mode {
    if (eq(v, "stacked")) return .stacked;
    if (eq(v, "percent")) return .percent;
    return .grouped;
}
