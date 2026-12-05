const std = @import("std");
const dsl = @import("dsl");

pub const Item = struct {
    label: []const u8,
    description: ?[]const u8 = null,
    shortcut: ?[]const u8 = null,
    group: ?[]const u8 = null,
};

pub const Options = struct {
    query: []const u8 = "",
    placeholder: []const u8 = "Type a command…",
    items: []const Item,
    selected: usize = 0,
    cols: usize = 72,
    rows: usize = 20,
    open: bool = true,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    selection: ?dsl.Color = null,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    _ = arena;
    const overlay = try g.node(.box, parent, index);
    try g.setPositionAbsolute(overlay);
    try g.setZIndex(overlay, 100);
    try g.setWidth(overlay, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(overlay, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.setFlexDirection(overlay, .column);
    try g.setAlignItems(overlay, .center);
    try g.setJustifyContent(overlay, .flex_start);
    try g.setPadding(overlay, .top, 2);

    const dim = try g.node(.box, overlay, 0);
    try g.setPositionAbsolute(dim);
    try g.setWidth(dim, dsl.Dim.cells(@floatFromInt(o.cols)));
    try g.setHeight(dim, dsl.Dim.cells(@floatFromInt(o.rows)));
    try g.fill(dim, o.background);
    try g.setOpacity(dim, 0.8);

    const panel_w = @min(@as(usize, 64), @max(@as(usize, 30), o.cols -| 4));
    const panel = try g.node(.box, overlay, 1);
    try g.setWidth(panel, dsl.Dim.cells(@floatFromInt(panel_w)));
    try g.setFlexDirection(panel, .column);
    try g.setFlexShrink(panel, 0);
    try g.border(panel, o.focus_ring, 15, .rounded);
    try g.fill(panel, o.background);
    try g.setPadding(panel, .horizontal, 1);

    {
        const row = try g.node(.box, panel, 0);
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        const icon = try g.node(.text, row, 0);
        try g.setFgText(icon, "❯ ", o.primary);
        if (o.query.len > 0) {
            const q = try g.node(.text, row, 1);
            try g.setFgText(q, o.query, o.foreground);
        } else {
            const ph = try g.node(.text, row, 1);
            try g.setFgAttrText(ph, o.placeholder, o.muted, dsl.Attr.dim);
        }
    }
    {
        const rule = try g.node(.box, panel, 1);
        try g.setHeight(rule, dsl.Dim.cells(1));
        try g.setFlexShrink(rule, 0);
        try g.border(rule, o.muted, 8, .single);
    }

    const list = try g.node(.box, panel, 2);
    try g.setFlexDirection(list, .column);
    if (!o.open) return overlay;

    for (o.items, 0..) |item, i| {
        const row = try g.node(.box, list, @intCast(i));
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);
        const on = i == o.selected;
        var c: u32 = 0;
        if (on) {
            if (o.selection) |sel| try g.fill(row, sel);
            const caret = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(caret, "▸", o.primary);
        }

        const label = try g.node(.text, row, c);
        c += 1;
        try g.setFgAttrText(label, item.label, if (on) o.foreground else o.muted, if (on) dsl.Attr.bold else dsl.Attr.none);

        if (item.description) |d| {
            const desc = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(desc, d, o.muted);
        }
        if (item.shortcut) |s| {
            const sc = try g.node(.text, row, c);
            try g.setFgText(sc, s, o.muted);
        }
    }
    return overlay;
}
