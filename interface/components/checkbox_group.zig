const dsl = @import("dsl");

pub const ItemState = enum { unchecked, checked, indeterminate };
pub const Item = struct { label: []const u8, state: ItemState = .unchecked };

pub const Options = struct {
    items: []const Item,
    min: ?usize = null,
    max: ?usize = null,
    focused: ?usize = null,
    heading: ?[]const u8 = null,
    fg: dsl.Color,
    muted_fg: dsl.Color,
    accent: dsl.Color,
    focus_fg: dsl.Color,
};

fn mark(state: ItemState) []const u8 {
    return switch (state) {
        .checked => "[x]",
        .indeterminate => "[-]",
        .unchecked => "[ ]",
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var child: u32 = 0;
    if (o.heading) |h| {
        const t = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(t, h, o.fg, dsl.Attr.bold);
    }

    for (o.items, 0..) |item, i| {
        const focused = o.focused != null and o.focused.? == i;
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);

        const color = if (item.state == .unchecked) o.muted_fg else o.accent;
        const box = try g.node(.text, row, 0);
        try g.setFgAttrText(box, mark(item.state), if (focused) o.focus_fg else color, if (item.state == .unchecked) dsl.Attr.none else dsl.Attr.bold);

        const label = try g.node(.text, row, 1);
        try g.setFgAttrText(label, item.label, if (item.state == .unchecked) o.muted_fg else o.fg, if (focused) dsl.Attr.bold else dsl.Attr.none);
    }
    return col;
}
