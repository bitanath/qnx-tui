const dsl = @import("dsl");

pub const Options = struct {
    color: dsl.Color,
    sides: u32 = 0x8,
    style: dsl.BorderStyle = .single,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const h = try g.node(.box, parent, index);
    try g.setHeight(h, dsl.Dim.cells(1));
    try g.setFlexShrink(h, 0);
    try g.border(h, options.color, options.sides, options.style);
    return h;
}
