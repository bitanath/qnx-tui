const dsl = @import("dsl");

pub const Options = struct {
    label: []const u8,
    fg: dsl.Color,
    bg: ?dsl.Color = null,
    border: ?dsl.Color = null,
    muted_fg: dsl.Color,
    style: dsl.BorderStyle = .rounded,
    padding_x: u32 = 1,
    removable: bool = false,
    remove_char: []const u8 = "×",
};


pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .row);
    try g.setFlexShrink(box, 0);
    try g.setGap(box, .all, 1);
    try g.setPadding(box, .horizontal, @floatFromInt(o.padding_x));
    if (o.bg) |c| try g.fill(box, c);
    if (o.border) |c| try g.border(box, c, 15, o.style);

    const label = try g.node(.text, box, 0);
    try g.setFgText(label, o.label, o.fg);

    if (o.removable) {
        const x = try g.node(.text, box, 1);
        try g.setFgText(x, o.remove_char, o.muted_fg);
    }
    return box;
}
