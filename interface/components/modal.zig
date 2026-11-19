//! `modal` — a centred overlay panel with a dimmed backdrop.
//!
//! Port of Queen's `components/modal.tsx`. Queen uses a border title; the substrate has no
//! border-title, so the title is the first body line. `build` returns the panel node so the
//! caller draws the body into `.panel`.

const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    title: []const u8,
    width: usize = 64,
    height: usize = 18,
    /// Terminal dimensions (Queen: `useTerminalDimensions`).
    cols: usize,
    rows: usize,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    border_style: dsl.BorderStyle = .rounded,
};

pub const Nodes = struct { overlay: dsl.Node, panel: dsl.Node };

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !Nodes {
    const overlay = try g.node(.box, parent, index);
    try g.setPositionAbsolute(overlay);
    try g.setZIndex(overlay, 100);
    try g.setWidth(overlay, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(overlay, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.setJustifyContent(overlay, .center);
    try g.setAlignItems(overlay, .center);

    // Dim layer (separate absolute sibling so opacity does not dim the panel).
    const dim = try g.node(.box, overlay, 0);
    try g.setPositionAbsolute(dim);
    try g.setWidth(dim, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(dim, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.fill(dim, o.background);
    try g.setOpacity(dim, 0.85);

    const panel_w = @min(o.width, @max(24, o.cols -| 4));
    const panel_h = @min(o.height, @max(6, o.rows -| 2));

    const panel = try g.node(.box, overlay, 1);
    try g.setZIndex(panel, 101);
    try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(panel_w)));
    try g.setHeight(panel, dsl.Dim.cells(@floatFromInt(panel_h)));
    try g.setFlexDirection(panel, .column);
    try g.border(panel, o.focus_ring, 15, o.border_style);
    try g.fill(panel, o.background);
    try g.setPadding(panel, .horizontal, 2);
    try g.setPadding(panel, .vertical, 1);

    const title_row = try g.node(.box, panel, 0);
    try g.setFlexDirection(title_row, .row);
    try g.setJustifyContent(title_row, .center);
    try g.setFlexShrink(title_row, 0);
    const title = try g.node(.text, title_row, 0);
    try g.setFgText(title, try std.fmt.allocPrint(arena, " {s} (esc) ", .{o.title}), o.primary);

    return .{ .overlay = overlay, .panel = panel };
}
