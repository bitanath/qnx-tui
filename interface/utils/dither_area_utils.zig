//! Port of Queen's `tui/src/utils/dither-area-utils.ts` — a Bayer-dithered area chart
//! rasteriser with axes, grid and labels. Dependency-free (std only).
//!
//! Colours are hex strings (as in Queen); the drawing component converts them.

const std = @import("std");

pub const DitherColor = enum { green, blue, purple, pink, orange, red, grey };

pub const DITHER_PALETTE = [_]struct { key: []const u8, hex: []const u8 }{
    .{ .key = "blue", .hex = "#3590f3" },
    .{ .key = "green", .hex = "#28d26e" },
    .{ .key = "grey", .hex = "#8c8c96" },
    .{ .key = "orange", .hex = "#ff9632" },
    .{ .key = "pink", .hex = "#f05abe" },
    .{ .key = "purple", .hex = "#966eff" },
    .{ .key = "red", .hex = "#f04646" },
};

pub const AreaVariant = enum { gradient, dotted, hatched, solid };

pub const DitherCell = struct {
    char: []const u8,
    color: ?[]const u8 = null,
    bold: bool = false,
};

pub const DitherAreaOptions = struct {
    values: []const f64,
    labels: []const []const u8 = &.{},
    width: usize,
    height: usize,
    variant: AreaVariant = .gradient,
    show_grid: bool = true,
    show_axes: bool = true,
    series_color: []const u8,
    axis_color: []const u8,
    grid_color: []const u8,
};

const BAYER4 = [4][4]u8{
    .{ 0, 8, 2, 10 },
    .{ 12, 4, 14, 6 },
    .{ 3, 11, 1, 9 },
    .{ 15, 7, 13, 5 },
};

fn clampF(v: f64, lo: f64, hi: f64) f64 {
    return @max(lo, @min(hi, v));
}

fn ditherChar(density: f64, variant: AreaVariant, x: usize, y: usize) []const u8 {
    const threshold = (@as(f64, @floatFromInt(BAYER4[y % 4][x % 4])) + 0.5) / 16.0;
    const level = clampF(density * 1.2 - threshold * 0.2, 0, 1);
    if (variant == .solid) return "\u{2588}";
    if (level <= threshold * 0.68) return " ";
    if (variant == .dotted) return if (level > 0.82) "\u{2022}" else "\u{00b7}";
    if (variant == .hatched) return if ((x + y) % 2 == 0) "\u{2571}" else "\u{2572}";
    if (level > 0.88) return "\u{2588}";
    if (level > 0.68) return "\u{2593}";
    if (level > 0.46) return "\u{2592}";
    if (level > 0.26) return "\u{2591}";
    return "\u{00b7}";
}

fn padStart(allocator: std.mem.Allocator, s: []const u8, width: usize) ![]u8 {
    if (s.len >= width) return allocator.dupe(u8, s);
    const out = try allocator.alloc(u8, width);
    @memset(out[0 .. width - s.len], ' ');
    @memcpy(out[width - s.len ..], s);
    return out;
}

/// Rasterise `values` into a `height`×`width` grid (axes/grid/labels as configured).
pub fn renderDitherArea(allocator: std.mem.Allocator, opts: DitherAreaOptions) ![][]DitherCell {
    const values: []const f64 = if (opts.values.len > 0) opts.values else &[_]f64{0};
    const labels = opts.labels;
    const show_grid = opts.show_grid;
    const show_axes = opts.show_axes;
    const width = @max(6, opts.width);
    const height = @max(2, opts.height);

    var max: f64 = 1;
    for (values) |v| {
        max = @max(max, v);
    }

    const max_str = try std.fmt.allocPrint(allocator, "{d}", .{@as(i64, @intFromFloat(@round(max)))});
    const y_axis_w: usize = if (show_axes) @max(3, max_str.len + 1) else 0;
    const has_labels = show_axes and labels.len > 0;
    const plot_h: usize = @max(1, height - @as(usize, if (has_labels) 1 else 0));
    const plot_w: usize = @max(1, width - y_axis_w);

    const plot = try allocator.alloc([]DitherCell, plot_h);
    for (plot) |*row| {
        row.* = try allocator.alloc(DitherCell, plot_w);
        for (row.*) |*c| c.* = .{ .char = " " };
    }

    if (show_grid and plot_h > 2) {
        const step: usize = @max(1, (plot_h - 1) / 2);
        var r: usize = 0;
        while (r < plot_h) : (r += step) {
            for (0..plot_w) |x| plot[r][x] = .{ .char = "\u{00b7}", .color = opts.grid_color };
        }
    }

    const sample = struct {
        fn f(vals: []const f64, x: usize, w: usize) f64 {
            if (vals.len == 1 or w == 1) return vals[0];
            const pos = (@as(f64, @floatFromInt(x)) / @as(f64, @floatFromInt(w - 1))) * @as(f64, @floatFromInt(vals.len - 1));
            const lo: usize = @intFromFloat(@floor(pos));
            const hi: usize = @intFromFloat(@min(@as(f64, @floatFromInt(vals.len - 1)), @ceil(pos)));
            const t = pos - @floor(pos);
            return vals[lo] + (vals[hi] - vals[lo]) * t;
        }
    }.f;

    for (0..plot_w) |x| {
        const v = sample(values, x, plot_w);
        const top_pre: i64 = @as(i64, @intCast(plot_h - 1)) - @as(i64, @intFromFloat(@round((v / max) * @as(f64, @floatFromInt(plot_h - 1)))));
        const top: usize = @intFromFloat(clampF(@floatFromInt(top_pre), 0, @floatFromInt(plot_h - 1)));
        const span: f64 = @floatFromInt(@max(1, plot_h - top));
        for (top..plot_h) |y| {
            const density = 0.92 - ((@as(f64, @floatFromInt(y - top)) / span) * 0.58);
            const ch = ditherChar(density, opts.variant, x, y);
            if (!std.mem.eql(u8, ch, " ")) plot[y][x] = .{ .char = ch, .color = opts.series_color };
        }
        plot[top][x] = .{ .char = "\u{2022}", .color = opts.series_color, .bold = true };
    }

    var out: std.ArrayList([]DitherCell) = .empty;
    const ticks = [_]usize{ 0, (plot_h - 1) / 2, plot_h - 1 };
    for (0..plot_h) |r| {
        var line: std.ArrayList(DitherCell) = .empty;
        if (show_axes) {
            const value = if (plot_h <= 1) max else max * (1.0 - @as(f64, @floatFromInt(r)) / @as(f64, @floatFromInt(plot_h - 1)));
            var is_tick = false;
            for (ticks) |t| if (t == r) {
                is_tick = true;
            };
            const text = if (is_tick) try std.fmt.allocPrint(allocator, "{d}", .{@as(i64, @intFromFloat(@round(value)))}) else "";
            const padded = try padStart(allocator, text, y_axis_w - 1);
            for (padded, 0..) |_, ci| try line.append(allocator, .{ .char = padded[ci .. ci + 1], .color = opts.axis_color });
            try line.append(allocator, .{ .char = " ", .color = opts.axis_color });
        }
        try line.appendSlice(allocator, plot[r]);
        try out.append(allocator, try line.toOwnedSlice(allocator));
    }

    if (has_labels) {
        var row: std.ArrayList(DitherCell) = .empty;
        if (show_axes) for (0..y_axis_w) |_| try row.append(allocator, .{ .char = " ", .color = opts.axis_color });
        const label_cells = try allocator.alloc([]const u8, plot_w);
        for (label_cells) |*c| c.* = " ";
        const cell = @as(f64, @floatFromInt(plot_w)) / @as(f64, @floatFromInt(labels.len));
        for (labels, 0..) |label, idx| {
            const start: usize = @intFromFloat(@round(@as(f64, @floatFromInt(idx)) * cell));
            for (label, 0..) |ch, j| {
                const x = start + j;
                if (x < plot_w) label_cells[x] = label[j .. j + 1];
                _ = ch;
            }
        }
        for (label_cells) |c| try row.append(allocator, .{ .char = c, .color = opts.axis_color });
        try out.append(allocator, try row.toOwnedSlice(allocator));
    }
    return out.toOwnedSlice(allocator);
}
