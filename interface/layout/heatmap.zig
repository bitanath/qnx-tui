//! `heatmap` — density heatmap. Port of Queen's `interface/heatmap.tsx`.

const std = @import("std");
const dsl = @import("dsl");

const SHADES = [_][]const u8{ "\u{00b7}", "\u{2591}", "\u{2592}", "\u{2593}", "\u{2588}" }; // · ░ ▒ ▓ █

pub const Options = struct {
    data: []const []const f64,
    row_labels: []const []const u8 = &.{},
    label_width: usize = 6,
    primary: dsl.Color,
    muted: dsl.Color,
};

fn level(v: f64, min: f64, max: f64) usize {
    const t = if (max == min) 0.5 else (v - min) / (max - min);
    const scaled = @round(t * @as(f64, @floatFromInt(SHADES.len - 1)));
    return @intFromFloat(@max(0, @min(@as(f64, @floatFromInt(SHADES.len - 1)), scaled)));
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    var empty = o.data.len == 0;
    if (!empty) {
        var any = false;
        for (o.data) |row| if (row.len != 0) {
            any = true;
        };
        empty = !any;
    }
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    if (empty) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var min: f64 = std.math.floatMax(f64);
    var max: f64 = -std.math.floatMax(f64);
    for (o.data) |row| for (row) |v| {
        min = @min(min, v);
        max = @max(max, v);
    };

    for (o.data, 0..) |row, r| {
        const rowbox = try g.node(.box, col, @intCast(r));
        try g.setFlexDirection(rowbox, .row);

        if (r < o.row_labels.len) {
            const lbl = try g.node(.box, rowbox, 0);
            try g.setWidth(lbl, dsl.Dim.cells(@floatFromInt(o.label_width)));
            const t = try g.node(.text, lbl, 0);
            try g.setFgText(t, o.row_labels[r], o.muted);
        }

        var shades: std.ArrayList(u8) = .empty;
        for (row) |v| try shades.appendSlice(arena, SHADES[level(v, min, max)]);
        const t = try g.node(.text, rowbox, 1);
        try g.setFgText(t, shades.items, o.primary);
    }
    return col;
}
