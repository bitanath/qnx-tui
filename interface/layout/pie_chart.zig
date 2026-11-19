//! `pie_chart` — block-rasterised pie with legend. Port of Queen's `interface/pie-chart.tsx`.

const std = @import("std");
const dsl = @import("dsl");

pub const Item = struct { label: []const u8, value: f64, color: ?dsl.Color = null };

pub const Options = struct {
    data: []const Item,
    radius: usize = 5,
    show_legend: bool = true,
    show_percentages: bool = true,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    /// Queen's `DEFAULT_COLORS`.
    default_colors: []const dsl.Color,
};

const FULL_BLOCK = "\u{2588}"; // █
const LEGEND_SQUARE = "\u{25a0}"; // ■

const Cell = struct { char: []const u8 = " ", color: dsl.Color };

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 2);
    try g.setFlexShrink(row, 0);

    if (o.data.len == 0) {
        const t = try g.node(.text, row, 0);
        try g.setFgText(t, "No data", o.muted);
        return row;
    }

    var total: f64 = 0;
    for (o.data) |d| total += d.value;

    const colors = try arena.alloc(dsl.Color, o.data.len);
    for (o.data, 0..) |d, i| colors[i] = d.color orelse o.default_colors[i % o.default_colors.len];

    const cols = o.radius * 4;
    const rows = o.radius * 2;
    const cx: f64 = @as(f64, @floatFromInt(cols)) / 2.0;
    const cy: f64 = @as(f64, @floatFromInt(rows)) / 2.0;

    const grid = try arena.alloc([]Cell, rows);
    for (grid) |*gr| {
        gr.* = try arena.alloc(Cell, cols);
        for (gr.*) |*c| c.* = .{ .char = " ", .color = o.primary };
    }

    const starts = try arena.alloc(f64, o.data.len);
    const ends = try arena.alloc(f64, o.data.len);
    var cumulative: f64 = 0;
    for (o.data, 0..) |d, i| {
        const slice = if (total > 0) (d.value / total) * std.math.tau else 0;
        starts[i] = cumulative;
        ends[i] = cumulative + slice;
        cumulative += slice;
    }

    for (0..rows) |r| {
        for (0..cols) |c| {
            const dx = (@as(f64, @floatFromInt(c)) - cx) / 2.0;
            const dy = @as(f64, @floatFromInt(r)) - cy;
            const dist = @sqrt(dx * dx + dy * dy);
            if (dist > @as(f64, @floatFromInt(o.radius))) continue;
            var angle = std.math.atan2(dy, dx) + std.math.pi / 2.0;
            if (angle < 0) angle += std.math.tau;
            var seg: ?usize = null;
            for (o.data, 0..) |_, i| {
                if (angle >= starts[i] and angle < ends[i]) {
                    seg = i;
                    break;
                }
            }
            if (seg == null) seg = o.data.len - 1;
            grid[r][c] = .{ .char = FULL_BLOCK, .color = colors[seg.?] };
        }
    }

    // pie
    const pie = try g.node(.box, row, 0);
    try g.setFlexDirection(pie, .column);
    try g.setFlexShrink(pie, 0);
    for (grid, 0..) |gr, r| {
        const line = try g.node(.box, pie, @intCast(r));
        try g.setFlexDirection(line, .row);
        try g.setFlexShrink(line, 0);
        for (gr, 0..) |cell, c| {
            const h = try g.node(.text, line, @intCast(c));
            if (std.mem.eql(u8, cell.char, " ")) {
                try g.setText(h, " ");
            } else {
                try g.setFgText(h, cell.char, cell.color);
            }
        }
    }

    if (o.show_legend) {
        const legend = try g.node(.box, row, 1);
        try g.setFlexDirection(legend, .column);
        try g.setJustifyContent(legend, .center);
        try g.setFlexShrink(legend, 0);
        for (o.data, 0..) |d, i| {
            const line = try g.node(.box, legend, @intCast(i));
            try g.setFlexDirection(line, .row);
            try g.setGap(line, .all, 1);
            try g.setFlexShrink(line, 0);
            try g.setFgText(try g.node(.text, line, 0), LEGEND_SQUARE, colors[i]);
            try g.setFgText(try g.node(.text, line, 1), d.label, o.foreground);
            if (o.show_percentages) {
                const pct = if (total > 0) (d.value / total) * 100.0 else 0.0;
                try g.setFgText(try g.node(.text, line, 2), try std.fmt.allocPrint(arena, "({d:.1}%)", .{pct}), o.muted);
            }
        }
    }
    return row;
}
