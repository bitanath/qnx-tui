const dsl = @import("dsl");

pub const Direction = enum { vertical, horizontal };

pub const Options = struct {
    direction: Direction = .vertical,
    gap: u32 = 1,
    grow: bool = false,
};

//TODO: - Vertical (default) or horizontal stack of children with a uniform gap.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, if (o.direction == .vertical) .column else .row);
    try g.setGap(box, .all, @floatFromInt(o.gap));
    if (o.grow) try g.setFlexGrow(box, 1);
    return box;
}
