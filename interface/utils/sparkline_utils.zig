//! Port of Queen's `tui/src/utils/sparkline-utils.ts` — a minimal Bayer-dithered
//! rasteriser for the dashboard sparkline. Dependency-free (std only).

const std = @import("std");

pub const DitherColor = enum { green, blue, purple, pink, orange, red, grey };

pub const DitherVariant = enum { gradient, dotted, hatched, solid };

pub const DitherCell = struct { char: []const u8 };

pub const SparklineRenderOptions = struct {
    width: usize,
    height: usize,
    variant: DitherVariant = .gradient,
    /// Data index to mark with an active dot (none by default).
    marker_index: ?usize = null,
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

fn ditherChar(density: f64, variant: DitherVariant, x: usize, y: usize) []const u8 {
    const threshold = (@as(f64, @floatFromInt(BAYER4[y % 4][x % 4])) + 0.5) / 16.0;
    const level = clampF(density * 1.2 - threshold * 0.2, 0, 1);
    if (variant == .solid) return "\u{2588}"; // █
    if (level <= threshold * 0.68) return " ";
    if (variant == .dotted) return if (level > 0.82) "\u{2022}" else "\u{00b7}"; // • / ·
    if (variant == .hatched) return if ((x + y) % 2 == 0) "\u{2571}" else "\u{2572}"; // ╱ / ╲
    if (level > 0.88) return "\u{2588}"; // █
    if (level > 0.68) return "\u{2593}"; // ▓
    if (level > 0.46) return "\u{2592}"; // ▒
    if (level > 0.26) return "\u{2591}"; // ░
    return "\u{00b7}"; // ·
}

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

/// Rasterise `data` into a `height`×`width` grid of cells. Caller owns the rows.
pub fn renderSparkline(allocator: std.mem.Allocator, data: []const f64, opts: SparklineRenderOptions) ![][]DitherCell {
    const width = @max(1, opts.width);
    const height = @max(1, opts.height);
    const variant = opts.variant;
    _ = variant;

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
            const clamped = clampF(@floatFromInt(mi), 0, @floatFromInt(data.len - 1));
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
            const ch = ditherChar(density, opts.variant, x, y);
            if (!std.mem.eql(u8, ch, " ")) frame[y][x] = .{ .char = ch };
        }
        frame[top][x] = .{ .char = if (@as(i64, @intCast(x)) == marker_col) "\u{25c9}" else "\u{2022}" }; // ◉ / •
    }
    return frame;
}
