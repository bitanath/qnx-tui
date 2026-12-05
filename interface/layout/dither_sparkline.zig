const std = @import("std");
const dsl = @import("dsl");
const dither = @import("dither_utils");

pub const Options = struct {
    data: []const f64,
    width: usize = 20,
    height: usize = 4,
    variant: dither.DitherVariant = .gradient,
    color: dsl.Color,
    muted: dsl.Color,
    label: ?[]const u8 = null,
};

fn sample(data: []const f64, x: usize, width: usize) f64 {
    if (data.len == 1 or width == 1) return data[0];
    const pos = (@as(f64, @floatFromInt(x)) / @as(f64, @floatFromInt(width - 1))) * @as(f64, @floatFromInt(data.len - 1));
    const lo: usize = @intFromFloat(@floor(pos));
    const hi: usize = @intFromFloat(@min(@as(f64, @floatFromInt(data.len - 1)), @ceil(pos)));
    const t = pos - @floor(pos);
    return data[lo] + (data[hi] - data[lo]) * t;
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var c: u32 = 0;
    if (o.label) |l| {
        const t = try g.node(.text, col, c);
        c += 1;
        try g.setFgText(t, l, o.muted);
    }

    const width = @max(1, o.width);
    const height = @max(1, o.height);
    if (o.data.len == 0) {
        const t = try g.node(.text, col, c);
        var dash: std.ArrayList(u8) = .empty;
        for (0..width) |_| try dash.appendSlice(arena, "\u{2500}");
        try g.setFgText(t, dash.items, o.muted);
        return col;
    }

    var max: f64 = 1;
    for (o.data) |v| max = @max(max, v);

    for (0..height) |r| {
        const t = try g.node(.text, col, c);
        c += 1;
        var bytes: std.ArrayList(u8) = .empty;
        for (0..width) |x| {
            const value = sample(o.data, x, width);
            const top_i: i64 = @as(i64, @intCast(height - 1)) - @as(i64, @intFromFloat(@round((value / max) * @as(f64, @floatFromInt(height - 1)))));
            const top: usize = @intCast(@max(0, top_i));
            if (r < top) {
                try bytes.append(arena, ' ');
            } else {
                const span: f64 = @floatFromInt(@max(1, height - top));
                const density = 0.92 - ((@as(f64, @floatFromInt(r - top)) / span) * 0.58);
                try bytes.appendSlice(arena, dither.ditherChar(density, o.variant, x, r));
            }
        }
        try g.setFgText(t, bytes.items, o.color);
    }

    // x axis
    {
        const axis = try g.node(.box, col, c);
        c += 1;
        try g.setFlexDirection(axis, .row);
        var abuf: std.ArrayList(u8) = .empty;
        try abuf.appendSlice(arena, "\u{2514}");
        for (0..width) |_| try abuf.appendSlice(arena, "\u{2500}");
        try g.setFgText(try g.node(.text, axis, 0), abuf.items, o.muted);

        const lbl = try g.node(.box, col, c);
        try g.setFlexDirection(lbl, .row);
        var lbuf: std.ArrayList(u8) = .empty;
        try lbuf.appendSlice(arena, "0");
        const last = try std.fmt.allocPrint(arena, "{d}", .{o.data.len - 1});
        const target = width + 1;
        if (1 + last.len < target) for (0..(target - 1 - last.len)) |_| try lbuf.append(arena, ' ');
        try lbuf.appendSlice(arena, last);
        try g.setFgText(try g.node(.text, lbl, 0), lbuf.items, o.muted);
    }
    return col;
}
