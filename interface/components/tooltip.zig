const dsl = @import("dsl");

pub const Placement = enum { top, bottom, left, right };

pub const Options = struct {
    text: []const u8,
    placement: Placement = .bottom,
    foreground: dsl.Color,
    background: dsl.Color,
    border: dsl.Color,
};

fn arrow(placement: Placement) []const u8 {
    return switch (placement) {
        .top => "▼",
        .bottom => "▲",
        .left => "▶",
        .right => "◀",
    };
}

//MARK : - A small contextual callout renders the bubble (and its pointer)
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, if (o.placement == .left or o.placement == .right) .row else .column);
    try g.setAlignItems(col, .center);
    try g.setGap(col, .all, 0);
    try g.setFlexShrink(col, 0);

    const bubble = try g.node(.box, col, 0);
    try g.setFlexDirection(bubble, .row);
    try g.setFlexShrink(bubble, 0);
    try g.setPadding(bubble, .horizontal, 1);
    try g.fill(bubble, o.background);
    try g.border(bubble, o.border, 15, .rounded);
    const t = try g.node(.text, bubble, 0);
    try g.setFgText(t, o.text, o.foreground);

    const a = try g.node(.text, col, 1);
    try g.setFgText(a, arrow(o.placement), o.border);
    return col;
}
