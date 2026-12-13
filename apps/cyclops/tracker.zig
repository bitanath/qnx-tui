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
