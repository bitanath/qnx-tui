const std = @import("std");
const dsl = @import("dsl");

pub const Model = struct {
    name: []const u8,
    provider: ?[]const u8 = null,
    context_window: ?u64 = null,
    description: ?[]const u8 = null,
};

pub const Options = struct {
    models: []const Model,
    selected: usize = 0,
    heading: ?[]const u8 = null,
    show_context: bool = true,
    foreground: dsl.Color,
    muted: dsl.Color,
    primary: dsl.Color,
    selection: ?dsl.Color = null,
};

fn humanContext(arena: std.mem.Allocator, n: u64) ![]u8 {
    if (n >= 1_000_000) return std.fmt.allocPrint(arena, "{d}M", .{n / 1_000_000});
    if (n >= 1000) return std.fmt.allocPrint(arena, "{d}K", .{n / 1000});
    return std.fmt.allocPrint(arena, "{d}", .{n});
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var child: u32 = 0;
    if (o.heading) |h| {
        const t = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(t, h, o.foreground, dsl.Attr.bold);
    }

    for (o.models, 0..) |m, i| {
        const on = i == o.selected;
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);
        var c: u32 = 0;
        if (on) {
            if (o.selection) |sel| try g.fill(row, sel);
            const caret = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(caret, "●", o.primary);
        }

        if (m.provider) |p| {
            const t = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(t, try std.fmt.allocPrint(arena, "{s}/", .{p}), o.muted);
        }
        const name = try g.node(.text, row, c);
        c += 1;
        try g.setFgAttrText(name, m.name, if (on) o.foreground else o.muted, if (on) dsl.Attr.bold else dsl.Attr.none);

        if (o.show_context) {
            if (m.context_window) |cw| {
                const t = try g.node(.text, row, c);
                c += 1;
                try g.setFgText(t, try humanContext(arena, cw), o.muted);
            }
        }
        if (m.description) |d| {
            const t = try g.node(.text, row, c);
            try g.setFgText(t, d, o.muted);
        }
    }
    return col;
}
