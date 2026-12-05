const dsl = @import("dsl");

pub const State = enum { unchecked, checked, indeterminate };

pub const Options = struct {
    label: []const u8,
    state: State = .unchecked,
    focused: bool = false,
    fg: dsl.Color,
    muted_fg: dsl.Color,
    accent: dsl.Color,
    focus_fg: dsl.Color,
};

fn glyph(state: State) []const u8 {
    return switch (state) {
        .checked => "[x]",
        .indeterminate => "[-]",
        .unchecked => "[ ]",
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 1);
    try g.setFlexShrink(row, 0);

    const color = if (o.state == .checked) o.accent else if (o.state == .unchecked) o.muted_fg else o.accent;
    const box = try g.node(.text, row, 0);
    try g.setFgAttrText(box, glyph(o.state), if (o.focused) o.focus_fg else color, if (o.state == .checked) dsl.Attr.bold else dsl.Attr.none);

    const label = try g.node(.text, row, 1);
    const attrs: u32 = if (o.focused) dsl.Attr.bold else dsl.Attr.none;
    try g.setFgAttrText(label, o.label, if (o.state == .checked) o.fg else o.muted_fg, attrs);
    return row;
}
