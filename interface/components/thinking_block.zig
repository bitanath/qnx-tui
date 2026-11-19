//! `thinking_block` — a collapsible box showing the model's reasoning.
//!
//! Port of Queen's `components/thinking-block.tsx`. `collapsed` is a parameter (Queen
//! toggles it on mouse-down; the event loop is not built yet), and `streaming` selects the
//! "Thinking…" header + spinner frame vs. the settled label.

const std = @import("std");
const dsl = @import("dsl");
const spinner = @import("spinner.zig");

pub const Options = struct {
    content: []const u8,
    streaming: bool = false,
    collapsed: bool = true,
    label: []const u8 = "Thought",
    token_count: ?u64 = null,
    duration_ms: ?u64 = null,
    spinner_frame: usize = 0,
    border_color: dsl.Color,
    muted_fg: dsl.Color,
    primary_fg: dsl.Color,
};

/// `[streaming ? "Thinking…" : label, tokens, duration].filter(Boolean).join(" · ")`.
fn headerText(arena: std.mem.Allocator, o: Options) ![]u8 {
    var parts: [3][]const u8 = undefined;
    var n: usize = 0;
    parts[n] = if (o.streaming) "Thinking…" else o.label;
    n += 1;
    if (o.token_count) |c| {
        parts[n] = try std.fmt.allocPrint(arena, "{d} tokens", .{c});
        n += 1;
    }
    if (o.duration_ms) |ms| {
        parts[n] = try std.fmt.allocPrint(arena, "{d:.1}s", .{@as(f64, @floatFromInt(ms)) / 1000.0});
        n += 1;
    }
    return std.mem.join(arena, " · ", parts[0..n]);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, options: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.border(box, options.border_color, 15, .single);
    try g.setPadding(box, .horizontal, 1);

    const header = try g.node(.box, box, 0);
    try g.setFlexDirection(header, .row);
    try g.setGap(header, .all, 1);
    try g.setAlignItems(header, .center);

    const arrow = try g.node(.text, header, 0);
    try g.setFgText(arrow, if (options.collapsed) "▶" else "▼", options.muted_fg);

    var child: u32 = 1;
    if (options.streaming) {
        const sp = try g.node(.text, header, child);
        child += 1;
        try g.setFgText(sp, spinner.glyph(.dots, options.spinner_frame), options.primary_fg);
    }

    const head = try g.node(.text, header, child);
    try g.setFgText(head, try headerText(arena, options), if (options.streaming) options.primary_fg else options.muted_fg);

    if (!options.collapsed) {
        const body = try g.node(.box, box, 1);
        try g.setFlexDirection(body, .column);
        try g.setPadding(body, .top, 1);
        const content = try g.node(.text, body, 0);
        try g.setFgText(content, options.content, options.muted_fg);
    }
    return box;
}
