const dsl = @import("dsl");

pub const Options = struct {
    label: []const u8,
    fg: dsl.Color,
    bg: dsl.Color,
    border: ?dsl.Color = null,
    style: dsl.BorderStyle = .rounded,
    padding_x: u32 = 1,
    icon: ?[]const u8 = null,
    gap: u32 = 1,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .row);
    try g.setFlexShrink(box, 0);
    try g.setGap(box, .all, @floatFromInt(options.gap));
    try g.setPadding(box, .horizontal, @floatFromInt(options.padding_x));
    try g.fill(box, options.bg);
    if (options.border) |c| try g.border(box, c, 15, options.style);

    var child: u32 = 0;
    if (options.icon) |ic| {
        const icon = try g.node(.text, box, child);
        child += 1;
        try g.setFgAttrText(icon, ic, options.fg, dsl.Attr.bold);
    }

    const label = try g.node(.text, box, child);
    try g.setFgText(label, options.label, options.fg);
    return box;
}
