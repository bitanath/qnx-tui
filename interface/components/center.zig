const dsl = @import("dsl");

pub const Options = struct {
    horizontal: bool = true,
    vertical: bool = true,
    grow: bool = true,
};

//NOTE: - Centers its children as a pure container
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    if (o.horizontal) try g.setAlignItems(box, .center);
    if (o.vertical) try g.setJustifyContent(box, .center);
    if (o.grow) try g.setFlexGrow(box, 1);
    return box;
}
