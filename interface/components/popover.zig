const dsl = @import("dsl");

pub const Options = struct {
    title: ?[]const u8 = null,
    x: usize = 4,
    y: usize = 4,
    width: usize = 30,
    height: ?usize = null,
    background: dsl.Color,
    border: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
};

//TODO: - A positioned floating panel. Children are added by the caller under the returned node.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const panel = try g.node(.box, parent, index);
    try g.setPositionAbsolute(panel);
    try g.setZIndex(panel, 70);
    try g.style(panel, 2, 9, 0, 0, @floatFromInt(o.x), 0); // position-left
    try g.style(panel, 2, 9, 1, 0, @floatFromInt(o.y), 0); // position-top
    try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(o.width)));
    if (o.height) |h| try g.setHeight(panel, dsl.Dim.cells(@floatFromInt(h)));
    try g.setFlexDirection(panel, .column);
    try g.setFlexShrink(panel, 0);
    try g.border(panel, o.border, 15, .rounded);
    try g.fill(panel, o.background);
    try g.setPadding(panel, .horizontal, 1);

    if (o.title) |t| {
        const title = try g.node(.text, panel, 0);
        try g.setFgAttrText(title, t, o.primary, dsl.Attr.bold);
    }
    return panel;
}
