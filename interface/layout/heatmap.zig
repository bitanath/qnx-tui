const std = @import("std");
const dsl = @import("dsl");

const SHADES = [_][]const u8{ "\u{00b7}", "\u{2591}", "\u{2592}", "\u{2593}", "\u{2588}" };

pub const Options = struct {
    data: []const []const f64,
    row_labels: []const []const u8 = &.{},
    col_labels: []const []const u8 = &.{},
    label_width: usize = 6,
    primary: dsl.Color,
    muted: dsl.Color,
};

fn level(v: f64, min: f64, max: f64) usize {
    const t = if (max == min) 0.5 else (v - min) / (max - min);
    const scaled = @round(t * @as(f64, @floatFromInt(SHADES.len - 1)));
    return @intFromFloat(@max(0, @min(@as(f64, @floatFromInt(SHADES.len - 1)), scaled)));
}

//MARK: - A column-label row (X axis), aligned over the 2-char cells.
fn xLabels(g: *dsl.Ui, col: dsl.Node, arena: std.mem.Allocator, child: u32, o: Options) !u32 {
    const row = try g.node(.box, col, child);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);
    const spacer = try g.node(.box, row, 0);
    try g.setWidth(spacer, dsl.Dim.cells(@floatFromInt(o.label_width)));
    try g.setFlexShrink(spacer, 0);
    var bytes: std.ArrayList(u8) = .empty;
    for (o.col_labels) |lab| {
        const trunc = if (lab.len > 3) lab[0..3] else lab;
        try bytes.appendSlice(arena, trunc);
        for (trunc.len..3) |_| try bytes.append(arena, ' ');
    }
    try g.setFgText(try g.node(.text, row, 1), bytes.items, o.muted);
    return child + 1;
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

    var child: u32 = 0;
    if (o.col_labels.len > 0) child = try xLabels(g, col, arena, child, o);

    for (o.data, 0..) |row, r| {
        const rowbox = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(rowbox, .row);
        try g.setMargin(rowbox, .bottom, 1);

        var cc: u32 = 0;
        if (r < o.row_labels.len) {
            const lbl = try g.node(.box, rowbox, cc);
            cc += 1;
            try g.setWidth(lbl, dsl.Dim.cells(@floatFromInt(o.label_width)));
            const t = try g.node(.text, lbl, 0);
            try g.setFgText(t, o.row_labels[r], o.muted);
        }

        var shades: std.ArrayList(u8) = .empty;
        for (row, 0..) |v, ci| {
            if (ci != 0) try shades.appendSlice(arena, "  ");
            try shades.appendSlice(arena, SHADES[level(v, min, max)]);
        }
        const t = try g.node(.text, rowbox, cc);
        try g.setFgText(t, shades.items, o.primary);
    }

    if (o.col_labels.len > 0) _ = try xLabels(g, col, arena, child, o);
    return col;
}
