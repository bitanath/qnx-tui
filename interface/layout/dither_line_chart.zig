const std = @import("std");
const dsl = @import("dsl");
const dither = @import("dither_utils");

pub const Series = struct { label: []const u8 = "", values: []const f64, color: ?dsl.Color = null };

pub const Options = struct {
    series: []const Series,
    width: usize = 40,
    height: usize = 10,
    title: ?[]const u8 = null,
    variant: dither.DitherVariant = .gradient,
    show_axes: bool = true,
    primary: dsl.Color,
    muted: dsl.Color,
};

fn sample(values: []const f64, i: usize, w: usize) f64 {
    if (values.len == 1 or w == 1) return values[0];
    const pos = (@as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(w - 1))) * @as(f64, @floatFromInt(values.len - 1));
    const lo: usize = @intFromFloat(@floor(pos));
    const hi: usize = @intFromFloat(@min(@as(f64, @floatFromInt(values.len - 1)), @ceil(pos)));
    const t = pos - @floor(pos);
    return values[lo] + (values[hi] - values[lo]) * t;
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    if (o.series.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var min_v: f64 = std.math.floatMax(f64);
    var max_v: f64 = -std.math.floatMax(f64);
    for (o.series) |s| for (s.values) |v| {
        min_v = @min(min_v, v);
        max_v = @max(max_v, v);
    };
    if (min_v > max_v) {
        min_v = 0;
        max_v = 1;
    }

    const height = @max(2, o.height);
    const chart_w: usize = @max(4, o.width -| if (o.show_axes) @as(usize, 5) else 0);

    const chars = try arena.alloc([]const u8, height * chart_w);
    for (chars) |*c| c.* = " ";
    const colors = try arena.alloc(?dsl.Color, height * chart_w);
    for (colors) |*c| c.* = null;

    for (o.series, 0..) |s, si| {
        const color = s.color orelse o.primary;
        var prev: i64 = -1;
        for (0..chart_w) |x| {
            const v = sample(s.values, x, chart_w);
            const t = if (max_v == min_v) 0.5 else (v - min_v) / (max_v - min_v);
            const row: usize = height - 1 - @as(usize, @intFromFloat(@round(t * @as(f64, @floatFromInt(height - 1)))));
            if (prev >= 0 and x > 0) {
                const a: i64 = prev;
                const b: i64 = @intCast(row);
                const step: i64 = if (b > a) 1 else -1;
                var rr = a + step;
                const col_x: i64 = @intCast(x - 1);
                while (if (step > 0) rr < b else rr > b) : (rr += step) {
                    const ch = if (step > 0) "\u{2572}" else "\u{2571}";
                    const idx: usize = @intCast(rr * @as(i64, @intCast(chart_w)) + col_x);
                    chars[idx] = ch;
                    colors[idx] = color;
                }
            }
            chars[row * chart_w + x] = dither.ditherChar(0.9, o.variant, x, si + row);
            colors[row * chart_w + x] = color;
            prev = @intCast(row);
        }
    }

    var child: u32 = 0;
    if (o.title) |t| {
        const h = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(h, t, o.primary, dsl.Attr.bold);
    }

    for (0..height) |r| {
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        if (o.show_axes) {
            const lbl: []const u8 = if (r == 0 or r == height - 1)
                try std.fmt.allocPrint(arena, "{d:>3} ", .{@as(i64, @intFromFloat(@round(max_v - (max_v - min_v) * @as(f64, @floatFromInt(r)) / @as(f64, @floatFromInt(height - 1)))))})
            else
                "    ";
            try g.setFgText(try g.node(.text, row, 0), lbl, o.muted);
        }
        var bytes: std.ArrayList(u8) = .empty;
        var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
        var run_color = o.muted;
        var run_len: usize = 0;
        for (0..chart_w) |x| {
            const c = colors[r * chart_w + x] orelse o.muted;
            if (run_len > 0 and !std.meta.eql(c, run_color)) {
                try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color });
                run_len = 0;
            }
            run_color = c;
            try bytes.appendSlice(arena, chars[r * chart_w + x]);
            run_len += chars[r * chart_w + x].len;
        }
        if (run_len > 0) try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color });
        try g.setStyledText(try g.node(.text, row, 1), bytes.items, chunks.items);
    }

    if (o.show_axes) {
        const axis = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(axis, .row);
        try g.setFlexShrink(axis, 0);
        var abuf: std.ArrayList(u8) = .empty;
        try abuf.appendSlice(arena, "    \u{2514}");
        for (0..chart_w) |_| try abuf.appendSlice(arena, "\u{2500}");
        try g.setFgText(try g.node(.text, axis, 0), abuf.items, o.muted);

        const lbl = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(lbl, .row);
        try g.setFlexShrink(lbl, 0);
        const total = 5 + chart_w;
        const cells = try arena.alloc(u8, total);
        @memset(cells, ' ');
        cells[5] = '0';
        const last = try std.fmt.allocPrint(arena, "{d}", .{chart_w - 1});
        const at = total -| last.len;
        for (last, 0..) |ch, i| {
            if (at + i < total) cells[at + i] = ch;
        }
        try g.setFgText(try g.node(.text, lbl, 0), cells, o.muted);
    }
    return col;
}
