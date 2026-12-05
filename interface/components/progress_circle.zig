const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    value: f64 = 0,
    max: f64 = 100, //HACK Cells across; the ring is drawn on a braille dot grid
    size: u32 = 7,
    label: ?[]const u8 = null,
    show_percent: bool = true,
    fill: dsl.Color,
    track: dsl.Color,
    label_fg: dsl.Color,
};

fn ratio(o: Options) f64 {
    if (o.max <= 0) return 0;
    return @max(0.0, @min(1.0, o.value / o.max));
}

const BITS = [4][2]u5{ .{ 0, 3 }, .{ 1, 4 }, .{ 2, 5 }, .{ 6, 7 } };

// HACK: - A braille ring: each text cell is a 2x4 dot matrix there might be a better way to do this
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setAlignItems(col, .center);
    try g.setFlexShrink(col, 0);

    var child: u32 = 0;
    if (o.label) |l| {
        const t = try g.node(.text, col, child);
        child += 1;
        try g.setFgText(t, l, o.label_fg);
    }

    const cells: usize = @max(4, o.size);
    const dot_w: f64 = @floatFromInt(cells * 2);
    const dot_h: f64 = @floatFromInt(cells * 4);
    const cx = dot_w / 2.0;
    const cy = dot_h / 2.0;
    const radius = @min(cx, cy) - 0.5;
    const frac = ratio(o);

    for (0..cells) |cyi| {
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        for (0..cells) |cxi| {
            const t = try g.node(.text, row, @intCast(cxi));
            var bits: u21 = 0;
            var sum_ang: f64 = 0;
            var n: usize = 0;
            for (0..4) |dy| {
                for (0..2) |dx| {
                    const px = @as(f64, @floatFromInt(cxi * 2 + dx)) - cx;
                    const py = @as(f64, @floatFromInt(cyi * 4 + dy)) - cy;
                    const dist = @sqrt(px * px + py * py);
                    if (@abs(dist - radius) < 0.9) {
                        bits |= @as(u21, 1) << BITS[dy][dx];
                        var ang = std.math.atan2(px, -py);
                        if (ang < 0) ang += std.math.tau;
                        sum_ang += ang;
                        n += 1;
                    }
                }
            }
            if (bits == 0) {
                try g.setText(t, " ");
                continue;
            }
            var buf: [4]u8 = undefined;
            const len = std.unicode.utf8Encode(@as(u21, 0x2800) + bits, &buf) catch 0;
            const ang = sum_ang / @as(f64, @floatFromInt(n));
            const on = ang <= frac * std.math.tau;
            try g.setFgText(t, buf[0..len], if (on) o.fill else o.track);
        }
    }

    if (o.show_percent) {
        const t = try g.node(.text, col, child);
        try g.setFgAttrText(t, try std.fmt.allocPrint(arena, "{d}%", .{@as(i64, @intFromFloat(@round(frac * 100)))}), o.label_fg, dsl.Attr.bold);
    }
    return col;
}
