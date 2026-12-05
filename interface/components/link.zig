const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    label: []const u8,
    url: []const u8,
    fg: dsl.Color,
    underline: bool = true,
    show_url: bool = false,
    muted_fg: dsl.Color,
};

//FIXME: - A hyperlink label is drawn underlined and the URL can be shown alongside.
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    _ = arena;
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 1);
    try g.setFlexShrink(row, 0);

    const t = try g.node(.text, row, 0);
    try g.setFgAttrText(t, o.label, o.fg, if (o.underline) dsl.Attr.underline else dsl.Attr.none);

    if (o.show_url) {
        const u = try g.node(.text, row, 1);
        try g.setFgText(u, o.url, o.muted_fg);
    }
    return row;
}
