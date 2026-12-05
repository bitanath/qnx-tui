const dsl = @import("dsl");

pub const Options = struct {
    gap: u32 = 2,
    reverse: bool = false,
};

//TODO: Multi-column layout: a row whose children are laid out side by side.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, if (o.reverse) .row_reverse else .row);
    try g.setGap(row, .all, @floatFromInt(o.gap));
    try g.setFlexGrow(row, 1);
    return row;
}
