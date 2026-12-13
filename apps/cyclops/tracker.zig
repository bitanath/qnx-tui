const std = @import("std");

pub const CenterBox = struct {
    x: f32,
    y: f32,
    w: f32,
    h: f32,
};

pub fn validNormalizedBox(box: CenterBox) bool {
    if (!std.math.isFinite(box.x) or !std.math.isFinite(box.y) or !std.math.isFinite(box.w) or !std.math.isFinite(box.h)) return false;
    if (box.x < -0.1 or box.x > 1.1 or box.y < -0.1 or box.y > 1.1) return false;
    if (box.w < 0.005 or box.h < 0.005 or box.w > 1.2 or box.h > 1.2) return false;
    const area = box.w * box.h;
    if (area < 0.00004 or area > 0.9) return false;
    const aspect = box.w / box.h;
    return aspect >= 0.1 and aspect <= 10;
}

pub fn paddedVehicleSeed(box: CenterBox) CenterBox {
    return .{
        .x = box.x + 0.03 * box.w,
        .y = box.y + 0.17 * box.h,
        .w = box.w * 1.25,
        .h = box.h * 1.03,
    };
}

pub fn isColorQualifiedVehicleQuery(query: []const u8) bool {
    var color = false;
    var vehicle = false;
    var words = std.mem.tokenizeAny(u8, query, " \t,.;:!?()[]{}\"'`/\\|-");
    while (words.next()) |word| {
        color = color or isOneOf(word, &.{ "red", "blue", "green", "yellow", "orange", "brown", "black", "white", "gray", "grey", "silver", "gold", "pink", "purple" });
        vehicle = vehicle or isOneOf(word, &.{ "car", "cars", "automobile", "automobiles", "vehicle", "vehicles", "sedan", "sedans", "suv", "suvs", "truck", "trucks", "bus", "buses", "van", "vans", "bmw", "mercedes", "audi", "toyota", "ford", "honda" });
    }
    return color and vehicle;
}

pub const TrackImage = struct { w: usize, h: usize, len: usize };

pub fn clampUsize(v: isize, lo: usize, hi: usize) usize {
    if (v < 0) return lo;
    const u: usize = @intCast(v);
    if (u > hi) return hi;
    return u;
}

pub fn boxIou(a: anytype, b: @TypeOf(a)) f32 {
    const ax0 = a.x - a.w * 0.5;
    const ax1 = a.x + a.w * 0.5;
    const ay0 = a.y - a.h * 0.5;
    const ay1 = a.y + a.h * 0.5;
    const bx0 = b.x - b.w * 0.5;
    const bx1 = b.x + b.w * 0.5;
    const by0 = b.y - b.h * 0.5;
    const by1 = b.y + b.h * 0.5;
    const ix = @max(0.0, @min(ax1, bx1) - @max(ax0, bx0));
    const iy = @max(0.0, @min(ay1, by1) - @max(ay0, by0));
    const inter = ix * iy;
    const uni = a.w * a.h + b.w * b.h - inter;
    return if (uni > 0) inter / uni else 0;
}

pub fn drawBoxOnRgb(rgb: []u8, w: usize, h: usize, box: anytype) void {
    if (w == 0 or h == 0 or box.w <= 0 or box.h <= 0 or
        !std.math.isFinite(box.x) or !std.math.isFinite(box.y) or
        !std.math.isFinite(box.w) or !std.math.isFinite(box.h)) return;
    const wf: f32 = @floatFromInt(w - 1);
    const hf: f32 = @floatFromInt(h - 1);
    const x0: usize = @intFromFloat(std.math.clamp((box.x - box.w / 2) * @as(f32, @floatFromInt(w)), 0, wf));
    const y0: usize = @intFromFloat(std.math.clamp((box.y - box.h / 2) * @as(f32, @floatFromInt(h)), 0, hf));
    const x1: usize = @intFromFloat(std.math.clamp((box.x + box.w / 2) * @as(f32, @floatFromInt(w)), 0, wf));
    const y1: usize = @intFromFloat(std.math.clamp((box.y + box.h / 2) * @as(f32, @floatFromInt(h)), 0, hf));
    var x = x0;
    while (x <= x1) : (x += 1) {
        setRgbPixel(rgb, w, x, y0);
        setRgbPixel(rgb, w, x, y1);
    }
    var y = y0;
    while (y <= y1) : (y += 1) {
        setRgbPixel(rgb, w, x0, y);
        setRgbPixel(rgb, w, x1, y);
    }
}

fn setRgbPixel(rgb: []u8, w: usize, x: usize, y: usize) void {
    const i = (y * w + x) * 3;
    rgb[i] = 0;
    rgb[i + 1] = 255;
    rgb[i + 2] = 0;
}

/// Downscale RGB frames to fit the tracker's configured maximum dimensions.
pub fn resizeRGB(dst: []u8, rgb: []const u8, w: usize, h: usize, max_w: usize, max_h: usize) TrackImage {
    if (w == 0 or h == 0) return .{ .w = 0, .h = 0, .len = 0 };
    const wf: f32 = @floatFromInt(w);
    const hf: f32 = @floatFromInt(h);
    const sx = @as(f32, @floatFromInt(max_w)) / wf;
    const sy = @as(f32, @floatFromInt(max_h)) / hf;
    const scale = @min(1.0, @min(sx, sy));
    const tw = @max(1, @as(usize, @intFromFloat(@floor(wf * scale + 0.5))));
    const th = @max(1, @as(usize, @intFromFloat(@floor(hf * scale + 0.5))));
    const len = tw * th * 3;
    if (tw == w and th == h) {
        @memcpy(dst[0..len], rgb[0..len]);
        return .{ .w = tw, .h = th, .len = len };
    }

    var oy: usize = 0;
    while (oy < th) : (oy += 1) {
        const y0 = oy * h / th;
        const y1 = @max(y0 + 1, (oy + 1) * h / th);
        var ox: usize = 0;
        while (ox < tw) : (ox += 1) {
            const x0 = ox * w / tw;
            const x1 = @max(x0 + 1, (ox + 1) * w / tw);
            var sum = [3]usize{ 0, 0, 0 };
            var n: usize = 0;
            var sy0 = y0;
            while (sy0 < y1) : (sy0 += 1) {
                var sx0 = x0;
                while (sx0 < x1) : (sx0 += 1) {
                    const p = (sy0 * w + sx0) * 3;
                    sum[0] += rgb[p];
                    sum[1] += rgb[p + 1];
                    sum[2] += rgb[p + 2];
                    n += 1;
                }
            }
            const d = (oy * tw + ox) * 3;
            dst[d] = @intCast(sum[0] / n);
            dst[d + 1] = @intCast(sum[1] / n);
            dst[d + 2] = @intCast(sum[2] / n);
        }
    }
    return .{ .w = tw, .h = th, .len = len };
}

/// Convert RGB to grayscale, averaging each `scale` square of source pixels.
pub fn fillGray(gray: []u8, rgb: []const u8, w: usize, h: usize, scale: usize) void {
    if (w == 0 or h == 0) return;
    const s = if (scale == 0) 1 else scale;
    const gw = w / s;
    const gh = h / s;
    var gy: usize = 0;
    while (gy < gh) : (gy += 1) {
        var gx: usize = 0;
        while (gx < gw) : (gx += 1) {
            var rs: u32 = 0;
            var gs: u32 = 0;
            var bs: u32 = 0;
            var yy: usize = 0;
            while (yy < s) : (yy += 1) {
                const row = @min(gy * s + yy, h - 1) * w * 3;
                var xx: usize = 0;
                while (xx < s) : (xx += 1) {
                    const o = row + @min(gx * s + xx, w - 1) * 3;
                    rs += rgb[o];
                    gs += rgb[o + 1];
                    bs += rgb[o + 2];
                }
            }
            const cnt: u32 = @intCast(s * s);
            gray[gy * gw + gx] = @intCast((rs * 77 + gs * 150 + bs * 29) / (256 * cnt));
        }
    }
}

fn isOneOf(word: []const u8, comptime candidates: []const []const u8) bool {
    for (candidates) |candidate| if (std.ascii.eqlIgnoreCase(word, candidate)) return true;
    return false;
}

test "color-qualified vehicle prompts retain visual qualifiers" {
    try std.testing.expect(isColorQualifiedVehicleQuery("red BMW"));
    try std.testing.expect(isColorQualifiedVehicleQuery("show me a RED car"));
    try std.testing.expect(!isColorQualifiedVehicleQuery("show all cars"));
    try std.testing.expect(!isColorQualifiedVehicleQuery("red backpack"));
}

test "invalid normalized boxes are rejected before tracker initialization" {
    try std.testing.expect(validNormalizedBox(.{ .x = 0.55, .y = 0.42, .w = 0.08, .h = 0.09 }));
    try std.testing.expect(!validNormalizedBox(.{ .x = 0.5, .y = 0.5, .w = 0, .h = 0.1 }));
    try std.testing.expect(!validNormalizedBox(.{ .x = std.math.nan(f32), .y = 0.5, .w = 0.1, .h = 0.1 }));
    try std.testing.expect(!validNormalizedBox(.{ .x = 0.5, .y = 0.5, .w = 0.9, .h = 0.01 }));
}

test "box IoU and tracker index clamp handle boundaries" {
    const Box = struct { x: f32, y: f32, w: f32, h: f32 };
    const a = Box{ .x = 0.5, .y = 0.5, .w = 0.4, .h = 0.4 };
    try std.testing.expectApproxEqAbs(@as(f32, 1), boxIou(a, a), 0.0001);
    try std.testing.expectEqual(@as(usize, 0), clampUsize(-1, 0, 8));
    try std.testing.expectEqual(@as(usize, 8), clampUsize(10, 0, 8));
}
