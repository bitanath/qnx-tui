const dsl = @import("dsl");

pub const Options = struct {
    text: []const u8,
    streaming: bool = false,
    cursor: bool = true,
    cursor_fg: dsl.Color,
    fg: dsl.Color,
};

// MARK: For the AI -> Token-by-token streaming text with a blinking-cursor cell
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);

    const t = try g.node(.text, row, 0);
    try g.setFgText(t, o.text, o.fg);

    if (o.streaming and o.cursor) {
        const cur = try g.node(.text, row, 1);
        try g.setFgAttrText(cur, "▏", o.cursor_fg, dsl.Attr.bold);
    }
    return row;
}
