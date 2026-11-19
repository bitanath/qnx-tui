//! `line_chart` — plotted line with axes. Port of Queen's `interface/line-chart.tsx`.

const std = @import("std");
const dsl = @import("dsl");

pub const Point = struct { value: f64, label: []const u8 = "" };

pub const Options = struct {
    data: []const Point,
    width: usize = 40,
    height: usize = 10,
    title: ?[]const u8 = null,
    color: dsl.Color,
    muted: dsl.Color,
    primary: dsl.Color,
    show_axes: bool = true,
};

const PLOT = "\u{25cf}"; // ●
const CONNECT_UP = "\u{2571}"; // ╱
const CONNECT_DOWN = "\u{2572}"; // ╲
const AXIS_V = "\u{2502}"; // │
const AXIS_H = "\u{2500}"; // ─
const AXIS_CORNER = "\u{2514}"; // └
const AXIS_TICK_V = "\u{2524}"; // ┤

fn numStr(arena: std.mem.Allocator, v: f64) ![]u8 {
    return std.fmt.allocPrint(arena, "{d}", .{@as(i64, @intFromFloat(@round(v)))});
}

fn normalize(value: f64, min: f64, max: f64, rows: usize) usize {
    if (max == min) return rows / 2;
    const t = ((value - min) / (max - min)) * @as(f64, @floatFromInt(rows - 1));
    return @intFromFloat(@round(t));
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);
    if (o.data.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var min_v = o.data[0].value;
    var max_v = o.data[0].value;
    for (o.data) |p| {
        min_v = @min(min_v, p.value);
        max_v = @max(max_v, p.value);
    }

    const max_str = try numStr(arena, max_v);
    const y_axis_w: usize = if (o.show_axes) max_str.len + 2 else 0;
    const chart_w: usize = @max(4, o.width -| y_axis_w);
    const height = o.height;

    const sampled_values = try arena.alloc(f64, chart_w);
    const sampled = try arena.alloc(Point, chart_w);
    for (0..chart_w) |i| {
        const si: usize = if (chart_w <= 1) 0 else @intFromFloat(@round((@as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(chart_w - 1))) * @as(f64, @floatFromInt(o.data.len - 1))));
        sampled_values[i] = o.data[si].value;
        sampled[i] = o.data[si];
    }

    const grid = try arena.alloc([][]const u8, height);
    for (grid) |*row| {
        row.* = try arena.alloc([]const u8, chart_w);
        for (row.*) |*c| c.* = " ";
    }

    const norm_rows = try arena.alloc(usize, chart_w);
    for (sampled_values, 0..) |v, i| norm_rows[i] = height - 1 - normalize(v, min_v, max_v, height);

    for (0..chart_w) |c| {
        const row = norm_rows[c];
        grid[row][c] = PLOT;
        if (c + 1 < chart_w) {
            const next_row = norm_rows[c + 1];
            if (next_row < row) {
                var r = row;
                while (r > 0 and r - 1 > next_row) {
                    r -= 1;
                    grid[r][c] = AXIS_V;
                }
                if (std.mem.eql(u8, grid[next_row][c], " ")) grid[next_row][c] = CONNECT_UP;
            } else {
                var r = row;
                while (r + 1 < next_row) {
                    r += 1;
                    grid[r][c] = AXIS_V;
                }
                if (std.mem.eql(u8, grid[next_row][c], " ")) grid[next_row][c] = CONNECT_DOWN;
            }
        }
    }

    var child: u32 = 0;
    if (o.title) |t| {
        const h = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(h, t, o.primary, dsl.Attr.bold);
    }

    for (0..height) |row_idx| {
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);

        if (o.show_axes) {
            const is_tick = row_idx == 0 or row_idx == height / 2 or row_idx == height - 1;
            var lbl: []const u8 = "";
            if (is_tick) {
                const row_val = min_v + (if (height > 1) (@as(f64, @floatFromInt(height - 1 - row_idx)) / @as(f64, @floatFromInt(height - 1))) * (max_v - min_v) else 0.0);
                lbl = try numStr(arena, row_val);
            }
            // left-pad to y_axis_w-1
            var buf: std.ArrayList(u8) = .empty;
            const want = y_axis_w -| 1;
            if (lbl.len < want) for (0..(want - lbl.len)) |_| try buf.append(arena, ' ');
            try buf.appendSlice(arena, lbl);
            try buf.appendSlice(arena, AXIS_TICK_V);
            try g.setFgText(try g.node(.text, row, 0), buf.items, o.muted);
        }

        for (0..chart_w) |c| {
            const cell = grid[row_idx][c];
            const is_plot = std.mem.eql(u8, cell, PLOT);
            const h = try g.node(.text, row, @intCast(c + 1));
            try g.setFgText(h, cell, if (is_plot) o.color else o.muted);
        }
    }

    if (o.show_axes) {
        const axis = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(axis, .row);
        try g.setFlexShrink(axis, 0);
        var buf: std.ArrayList(u8) = .empty;
        for (0..(y_axis_w -| 1)) |_| try buf.append(arena, ' ');
        try buf.appendSlice(arena, AXIS_CORNER);
        for (0..chart_w) |_| try buf.appendSlice(arena, AXIS_H);
        try g.setFgText(try g.node(.text, axis, 0), buf.items, o.muted);

        const labels = try g.node(.box, col, child);
        try g.setFlexDirection(labels, .row);
        try g.setFlexShrink(labels, 0);
        var lead: std.ArrayList(u8) = .empty;
        for (0..y_axis_w) |_| try lead.append(arena, ' ');
        try g.setFgText(try g.node(.text, labels, 0), lead.items, o.muted);
        for (0..chart_w) |i| {
            const show = i == 0 or i == chart_w / 2 or i == chart_w - 1;
            const lbl = if (show) (if (sampled[i].label.len > 0) sampled[i].label else try std.fmt.allocPrint(arena, "{d}", .{i})) else "";
            try g.setFgText(try g.node(.text, labels, @intCast(i + 1)), lbl, o.muted);
        }
    }
    return col;
}
