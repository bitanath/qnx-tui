const dsl = @import("dsl");

pub const Options = struct {
    gap: u32 = 1,
    grow: bool = true,
    padding: u32 = 0,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setGap(col, .all, @floatFromInt(o.gap));
    try g.setPadding(col, .all, @floatFromInt(o.padding));
    if (o.grow) try g.setFlexGrow(col, 1);
    return col;
}
