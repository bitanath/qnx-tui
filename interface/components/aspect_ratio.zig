const dsl = @import("dsl");

pub const Options = struct {
    ratio: f32 = 1.0,
};

//MARK: - Constrains its children to a width:height ratio.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.style(box, 1, 3, 0, 0, o.ratio, 0); // aspect-ratio
    try g.setFlexGrow(box, 1);
    return box;
}
