const dsl = @import("dsl");

pub const Item = struct { label: []const u8, description: ?[]const u8 = null };

pub const Options = struct {
    items: []const Item,
    selected: usize = 0,
    heading: ?[]const u8 = null,
    fg: dsl.Color,
    muted_fg: dsl.Color,
    accent: dsl.Color,
};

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
        const on = i == o.selected;
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);

        const dot = try g.node(.text, row, 0);
        try g.setFgAttrText(dot, if (on) "(●)" else "( )", o.accent, if (on) dsl.Attr.bold else dsl.Attr.none);

        const label = try g.node(.text, row, 1);
        try g.setFgAttrText(label, item.label, if (on) o.fg else o.muted_fg, if (on) dsl.Attr.bold else dsl.Attr.none);

        if (item.description) |d| {
            const desc = try g.node(.text, row, 2);
            try g.setFgText(desc, d, o.muted_fg);
        }
    }
    return col;
}
