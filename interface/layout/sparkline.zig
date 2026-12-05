const std = @import("std");
const dsl = @import("dsl");
const spark = @import("sparkline_utils");

pub const Options = struct {
    data: []const f64,
    width: usize = 20,
    height: usize = 4,
    color: dsl.Color,
    muted: dsl.Color,
    label: ?[]const u8 = null,
    variant: spark.DitherVariant = .gradient,
    marker_index: ?usize = null,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    if (o.data.len == 0) {
        const row = try g.node(.box, parent, index);
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        var c: u32 = 0;
        if (o.label) |l| {
            const t = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(t, l, o.muted);
        }
        const t = try g.node(.text, row, c);
        var dash: std.ArrayList(u8) = .empty;
        for (0..o.width) |_| try dash.appendSlice(arena, "\u{2500}");
        try g.setFgText(t, dash.items, o.muted);
        return row;
    }

    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);

    var c: u32 = 0;
    if (o.label) |l| {
        const t = try g.node(.text, col, c);
        c += 1;
        try g.setFgText(t, l, o.muted);
    }

    const frame = try spark.renderSparkline(arena, o.data, .{
        .width = o.width,
        .height = o.height,
        .variant = o.variant,
        .marker_index = o.marker_index,
    });
    for (frame) |row| {
        var bytes: std.ArrayList(u8) = .empty;
        for (row) |cell| try bytes.appendSlice(arena, cell.char);
        const t = try g.node(.text, col, c);
        c += 1;
        try g.setFgText(t, bytes.items, o.color);
    }

    // x axis
    {
        const axis = try g.node(.box, col, c);
        c += 1;
        try g.setFlexDirection(axis, .row);
        var abuf: std.ArrayList(u8) = .empty;
        try abuf.appendSlice(arena, "\u{2514}");
        for (0..o.width) |_| try abuf.appendSlice(arena, "\u{2500}");
        try g.setFgText(try g.node(.text, axis, 0), abuf.items, o.muted);

        const lbl = try g.node(.box, col, c);
        try g.setFlexDirection(lbl, .row);
        var lbuf: std.ArrayList(u8) = .empty;
        try lbuf.appendSlice(arena, "0");
        const last = try std.fmt.allocPrint(arena, "{d}", .{o.data.len - 1});
        const target = o.width + 1;
        if (1 + last.len < target) for (0..(target - 1 - last.len)) |_| try lbuf.append(arena, ' ');
        try lbuf.appendSlice(arena, last);
        try g.setFgText(try g.node(.text, lbl, 0), lbuf.items, o.muted);
    }
    return col;
}
