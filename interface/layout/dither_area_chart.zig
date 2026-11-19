//! `dither_area_chart` — dithered area chart with axes/grid/legend-free runs.
//! Port of Queen's `interface/dither-area-chart.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const dither = @import("dither_area_utils");

pub const Point = struct { value: f64, label: []const u8 = "" };

pub const Options = struct {
    data: []const Point,
    color: ?dsl.Color = null,
    variant: dither.AreaVariant = .gradient,
    width: usize = 56,
    height: usize = 10,
    show_grid: bool = true,
    show_axes: bool = true,
    primary: dsl.Color,
    muted: dsl.Color,
    border: dsl.Color,
};

// Sentinels handed to the rasteriser so the component can map cells back to colours.
const SERIES = "S";
const AXIS = "A";
const GRID = "G";

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    if (o.data.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    const series = o.color orelse o.primary;

    const values = try arena.alloc(f64, o.data.len);
    const labels = try arena.alloc([]const u8, o.data.len);
    for (o.data, 0..) |p, i| {
        values[i] = p.value;
        labels[i] = p.label;
    }

    const rows = try dither.renderDitherArea(arena, .{
        .values = values,
        .labels = labels,
        .width = o.width,
        .height = o.height,
        .variant = o.variant,
        .show_grid = o.show_grid,
        .show_axes = o.show_axes,
        .series_color = SERIES,
        .axis_color = AXIS,
        .grid_color = GRID,
    });

    for (rows, 0..) |cells, r| {
        const line = try g.node(.text, col, @intCast(r));
        // Merge consecutive cells with the same colour+weight into runs.
        var bytes: std.ArrayList(u8) = .empty;
        var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
        var run_color: dsl.Color = series;
        var run_bold = false;
        var run_len: usize = 0;
        for (cells) |cell| {
            const c = colorFor(cell.color, series, o);
            const b = cell.bold;
            if (run_len > 0 and (!std.meta.eql(c, run_color) or b != run_bold)) {
                try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color, .attributes = if (run_bold) dsl.Attr.bold else 0 });
                run_len = 0;
            }
            run_color = c;
            run_bold = b;
            try bytes.appendSlice(arena, cell.char);
            run_len += cell.char.len;
        }
        if (run_len > 0) {
            try chunks.append(arena, .{ .byte_count = @intCast(run_len), .foreground = run_color, .attributes = if (run_bold) dsl.Attr.bold else 0 });
        }
        try g.setStyledText(line, bytes.items, chunks.items);
    }
    return col;
}

fn colorFor(sentinel: ?[]const u8, series: dsl.Color, o: Options) dsl.Color {
    const s = sentinel orelse return series;
    if (std.mem.eql(u8, s, SERIES)) return series;
    if (std.mem.eql(u8, s, AXIS)) return o.muted;
    if (std.mem.eql(u8, s, GRID)) return o.border;
    return series;
}
