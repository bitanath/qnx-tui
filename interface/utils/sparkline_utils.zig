const std = @import("std");
const dither = @import("dither_utils");

pub const DitherColor = dither.DitherColor;
pub const DitherVariant = dither.DitherVariant;

pub const DitherCell = struct { char: []const u8 };

//TODO ummm imma build a custom sparkline since the normal sparklines all kinda suck
pub const SparklineRenderOptions = struct {
    width: usize,
    height: usize,
    variant: DitherVariant = .gradient,
    marker_index: ?usize = null,
};

fn sample(data: []const f64, x: usize, width: usize) f64 {
    if (data.len == 1 or width == 1) return data[0];
    const pos = (@as(f64, @floatFromInt(x)) / @as(f64, @floatFromInt(width - 1))) * @as(f64, @floatFromInt(data.len - 1));
    const lo: usize = @intFromFloat(@floor(pos));
    const hi: usize = @intFromFloat(@min(@as(f64, @floatFromInt(data.len - 1)), @ceil(pos)));
    const t = pos - @floor(pos);
    const a = data[lo];
    const b = data[hi];
    return a + (b - a) * t;
}

pub fn renderSparkline(allocator: std.mem.Allocator, data: []const f64, opts: SparklineRenderOptions) ![][]DitherCell {
    const width = @max(1, opts.width);
    const height = @max(1, opts.height);

    const frame = try allocator.alloc([]DitherCell, height);
    for (frame) |*row| {
        row.* = try allocator.alloc(DitherCell, width);
        for (row.*) |*c| c.* = .{ .char = " " };
    }
    if (data.len == 0) return frame;

    var max: f64 = 1;
    for (data) |v| {
        max = @max(max, v);
    }

    var marker_col: i64 = -1;
    if (opts.marker_index) |mi| {
        if (data.len > 1) {
            const clamped = dither.clampF(@floatFromInt(mi), 0, @floatFromInt(data.len - 1));
            marker_col = @intFromFloat(@round((clamped / @as(f64, @floatFromInt(data.len - 1))) * @as(f64, @floatFromInt(width - 1))));
        }
    }

    for (0..width) |x| {
        const value = sample(data, x, width);
        const top_i: i64 = @as(i64, @intCast(height - 1)) - @as(i64, @intFromFloat(@round((value / max) * @as(f64, @floatFromInt(height - 1)))));
        const top: usize = @intCast(@max(0, top_i));
        const span: f64 = @floatFromInt(@max(1, height - top));
        for (top..height) |y| {
            const density = 0.92 - ((@as(f64, @floatFromInt(y - top)) / span) * 0.58);
            const ch = dither.ditherChar(density, opts.variant, x, y);
            if (!std.mem.eql(u8, ch, " ")) frame[y][x] = .{ .char = ch };
        }
        frame[top][x] = .{ .char = if (@as(i64, @intCast(x)) == marker_col) "\u{25c9}" else "\u{2022}" };
    }
    return frame;
}
