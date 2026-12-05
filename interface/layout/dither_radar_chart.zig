const std = @import("std");
const dsl = @import("dsl");
const dither = @import("dither_utils");

pub const Series = struct { label: []const u8 = "", values: []const f64, color: ?dsl.Color = null };

pub const Options = struct {
    axes: []const []const u8,
    series: []const Series,
    radius: usize = 6,
    max: f64 = 1,
    variant: dither.DitherVariant = .gradient,
    show_grid: bool = true,
    show_legend: bool = true,
    grid_color: dsl.Color,
    muted: dsl.Color,
    foreground: dsl.Color,
    default_colors: []const dsl.Color = &.{},
    primary: dsl.Color,
};

const Cell = struct { ch: []const u8 = " ", color: dsl.Color, bold: bool = false };

fn angleAt(i: usize, count: usize) f64 {
    return (@as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(count))) * std.math.tau - std.math.pi / 2.0;
}

fn plot(grid: [][]Cell, cols: usize, rows: usize, x: f64, y: f64, ch: []const u8, color: dsl.Color, bold: bool) void {
    const ci: i64 = @intFromFloat(@round(x));
    const ri: i64 = @intFromFloat(@round(y));
    if (ci < 0 or ri < 0 or ci >= @as(i64, @intCast(cols)) or ri >= @as(i64, @intCast(rows))) return;
    grid[@intCast(ri)][@intCast(ci)] = .{ .ch = ch, .color = color, .bold = bold };
}

fn line(grid: [][]Cell, cols: usize, rows: usize, x0: f64, y0: f64, x1: f64, y1: f64, ch: []const u8, color: dsl.Color) void {
    const steps: usize = 24;
    var k: usize = 0;
    while (k <= steps) : (k += 1) {
        const t = @as(f64, @floatFromInt(k)) / @as(f64, @floatFromInt(steps));
        plot(grid, cols, rows, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, ch, color, false);
    }
}

// Write a short string into the cell grid (used for the value labels). Only
// characters present in SRC are used, so the slices stay valid.
const SRC = "0123456789.%";
fn putText(grid: [][]Cell, cols: usize, rows: usize, x: f64, y: f64, text: []const u8, color: dsl.Color) void {
    var start: i64 = @intFromFloat(@round(x));
    const len: i64 = @intCast(text.len);
    const c64: i64 = @intCast(cols);
    if (start + len > c64) start = c64 - len;
    if (start < 0) start = 0;
    const ri: i64 = @intFromFloat(@round(y));
    if (ri < 0 or ri >= @as(i64, @intCast(rows))) return;
    for (text, 0..) |ch, k| {
        const ci = start + @as(i64, @intCast(k));
        if (ci < 0 or ci >= c64) continue;
        const idx = std.mem.indexOfScalar(u8, SRC, ch) orelse continue;
        grid[@intCast(ri)][@intCast(ci)] = .{ .ch = SRC[idx .. idx + 1], .color = color };
    }
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 2);
    try g.setFlexShrink(row, 0);

    const n = @max(3, o.axes.len);
    const rad: f64 = @floatFromInt(o.radius);
    const cols = o.radius * 4 + 1;
    const rows = o.radius * 2 + 1;
    const cx: f64 = @as(f64, @floatFromInt(cols)) / 2.0 - 0.5;
    const cy: f64 = @as(f64, @floatFromInt(rows)) / 2.0 - 0.5;

    const grid = try arena.alloc([]Cell, rows);
    for (grid) |*gr| {
        gr.* = try arena.alloc(Cell, cols);
        for (gr.*) |*c| c.* = .{ .ch = " ", .color = o.grid_color };
    }

    const px = struct {
        fn f(i: usize, count: usize, cx_: f64, cy_: f64, r: f64) [2]f64 {
            const a = angleAt(i, count);
            return .{ cx_ + @cos(a) * r * 2.0, cy_ + @sin(a) * r };
        }
    }.f;

    if (o.show_grid) {
        for (0..n) |i| {
            const p = px(i, n, cx, cy, rad);
            line(grid, cols, rows, cx, cy, p[0], p[1], "\u{00b7}", o.grid_color);
        }
        const rings = [_]f64{ 1.0 / 3.0, 2.0 / 3.0, 1.0 };
        for (rings) |ring| {
            for (0..n) |i| {
                const a = px(i, n, cx, cy, rad * ring);
                const b = px((i + 1) % n, n, cx, cy, rad * ring);
                line(grid, cols, rows, a[0], a[1], b[0], b[1], "\u{00b7}", o.grid_color);
            }
        }
    }

    for (o.series, 0..) |s, si| {
        const color = s.color orelse (if (o.default_colors.len > 0) o.default_colors[si % o.default_colors.len] else o.primary);
        const count = @min(n, s.values.len);
        if (count == 0) continue;
        var prev: [2]f64 = undefined;
        var first: [2]f64 = undefined;
        for (0..count) |a| {
            const t = @max(0.0, @min(1.0, s.values[a] / o.max));
            const p = px(a, n, cx, cy, t * rad);
            if (a == 0) first = p else line(grid, cols, rows, prev[0], prev[1], p[0], p[1], dither.ditherChar(0.9, o.variant, a, si), color);
            prev = p;
        }
        line(grid, cols, rows, prev[0], prev[1], first[0], first[1], dither.ditherChar(0.9, o.variant, count, si), color);
        for (0..count) |a| {
            const t = @max(0.0, @min(1.0, s.values[a] / o.max));
            const p = px(a, n, cx, cy, t * rad);
            plot(grid, cols, rows, p[0], p[1], "\u{25c6}", color, true);
        }
    }

    // One grey label per axis: the maximum value across the series.
    for (0..n) |a| {
        var best: f64 = -1;
        for (o.series) |s| {
            if (a < s.values.len) best = @max(best, @abs(s.values[a]));
        }
        if (best < 0) continue;
        const t = @max(0.0, @min(1.0, best / o.max));
        const p = px(a, n, cx, cy, t * rad);
        const lab = try std.fmt.allocPrint(arena, "{d}%", .{@as(i64, @intFromFloat(@round(t * 100)))});
        const ang = angleAt(a, n);
        const lx = p[0] + (if (@cos(ang) >= 0) @as(f64, 2) else -@as(f64, @floatFromInt(lab.len)));
        const ly = p[1] + (if (@sin(ang) >= 0) @as(f64, 1) else -1);
        putText(grid, cols, rows, lx, ly, lab, o.muted);
    }

    const plot_col = try g.node(.box, row, 0);
    try g.setFlexDirection(plot_col, .column);
    try g.setFlexShrink(plot_col, 0);
    for (grid, 0..) |gr, r| {
        const t = try g.node(.text, plot_col, @intCast(r));
        var bytes: std.ArrayList(u8) = .empty;
        var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
        var run_color = o.grid_color;
        var run_bold = false;
        var run_len: usize = 0;
        for (gr) |cell| {
            if (run_len > 0 and (!std.meta.eql(cell.color, run_color) or cell.bold != run_bold)) {
                try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color, .attributes = if (run_bold) dsl.Attr.bold else 0 });
                run_len = 0;
            }
            run_color = cell.color;
            run_bold = cell.bold;
            try bytes.appendSlice(arena, cell.ch);
            run_len += cell.ch.len;
        }
        if (run_len > 0) try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color, .attributes = if (run_bold) dsl.Attr.bold else 0 });
        try g.setStyledText(t, bytes.items, chunks.items);
    }

    if (o.show_legend) {
        const legend = try g.node(.box, row, 1);
        try g.setFlexDirection(legend, .column);
        try g.setJustifyContent(legend, .center);
        try g.setFlexShrink(legend, 0);
        for (o.series, 0..) |s, si| {
            const color = s.color orelse (if (o.default_colors.len > 0) o.default_colors[si % o.default_colors.len] else o.primary);
            const lrow = try g.node(.box, legend, @intCast(si));
            try g.setFlexDirection(lrow, .row);
            try g.setGap(lrow, .all, 1);
            try g.setFlexShrink(lrow, 0);
            try g.setFgText(try g.node(.text, lrow, 0), "\u{25c6}", color);
            try g.setFgText(try g.node(.text, lrow, 1), s.label, o.foreground);
        }
    }
    return row;
}
