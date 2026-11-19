//! `badge` — a compact label pill: padded box, optional border, one coloured run.

const dsl = @import("dsl");

pub const Options = struct {
    label: []const u8,
    fg: dsl.Color,
    bg: dsl.Color,
    /// Border colour, or null for a borderless pill.
    border: ?dsl.Color = null,
    style: dsl.BorderStyle = .rounded,
    padding_x: u32 = 1,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexShrink(box, 0);
    try g.setPadding(box, .horizontal, @floatFromInt(options.padding_x));
    try g.fill(box, options.bg);
    if (options.border) |c| try g.border(box, c, 15, options.style);

    const label = try g.node(.text, box, 0);
    try g.setFgText(label, options.label, options.fg);
    return box;
}
