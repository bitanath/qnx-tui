const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    title: []const u8,
    width: ?usize = null,
    height: usize,
    border: dsl.Color,
    title_color: dsl.Color,
};

pub const Nodes = struct { panel: dsl.Node, content: dsl.Node };

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !Nodes {
    const panel = try g.node(.box, parent, index);
    try g.setFlexGrow(panel, 1);
    if (o.width) |w| try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(w)));
    try g.setHeight(panel, dsl.Dim.cells(@floatFromInt(o.height)));
    try g.border(panel, o.border, 15, .rounded);
    try g.setPadding(panel, .horizontal, 1);

    const title = try g.node(.text, panel, 0);
    try g.setFgText(title, o.title, o.title_color);

    const content = try g.node(.box, panel, 1);
    try g.setFlexGrow(content, 1);
    try g.setFlexDirection(content, .column);
    try g.setJustifyContent(content, .center);
    try g.setAlignItems(content, .center);
    return .{ .panel = panel, .content = content };
}
