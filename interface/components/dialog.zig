const std = @import("std");
const dsl = @import("dsl");

pub const Button = struct {
    label: []const u8,
    primary: bool = false,
    danger: bool = false,
};

pub const Options = struct {
    title: []const u8,
    message: ?[]const u8 = null,
    buttons: []const Button = &.{},
    cols: usize = 80,
    rows: usize = 24,
    width: usize = 52,
    background: dsl.Color,
    border: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    danger: dsl.Color,
    show_body: bool = true, //TODO Optional text placed inside the dialog body (children are added by the caller after the built node).
};

//MARK: - A focus-trapped confirmation panel over a dimmed full-screen overlay.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const overlay = try g.node(.box, parent, index);
    try g.setPositionAbsolute(overlay);
    try g.setZIndex(overlay, 90);
    try g.setWidth(overlay, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(overlay, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.setJustifyContent(overlay, .center);
    try g.setAlignItems(overlay, .center);

    const dim = try g.node(.box, overlay, 0);
    try g.setPositionAbsolute(dim);
    try g.setWidth(dim, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(dim, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.fill(dim, o.background);
    try g.setOpacity(dim, 0.85);

    const panel_w = @min(o.width, @max(@as(usize, 28), o.cols -| 6));
    const panel = try g.node(.box, overlay, 1);
    try g.setZIndex(panel, 91);
    try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(panel_w)));
    try g.setFlexDirection(panel, .column);
    try g.setFlexShrink(panel, 0);
    try g.border(panel, o.border, 15, .rounded);
    try g.fill(panel, o.background);
    try g.setPadding(panel, .horizontal, 2);
    try g.setPadding(panel, .vertical, 1);

    const title = try g.node(.text, panel, 0);
    try g.setFgAttrText(title, o.title, o.primary, dsl.Attr.bold);
    if (o.message) |m| {
        const msg = try g.node(.text, panel, 1);
        try g.setFgText(msg, m, o.foreground);
    }
    if (o.buttons.len > 0) {
        const row = try g.node(.box, panel, 2);
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 2);
        try g.setMargin(row, .top, 1);
        for (o.buttons, 0..) |b, i| {
            const t = try g.node(.text, row, @intCast(i));
            const color = if (b.danger) o.danger else if (b.primary) o.primary else o.muted;
            try g.setFgAttrText(t, b.label, color, if (b.primary) dsl.Attr.bold else dsl.Attr.none);
        }
    }
    return panel;
}
