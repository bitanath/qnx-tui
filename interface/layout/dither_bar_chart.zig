const std = @import("std");
const dsl = @import("dsl");
const width_lib = @import("width");
const dither = @import("dither_utils");

pub const Mode = enum { grouped, stacked, percent };
pub const Cell = struct { value: f64, color: ?dsl.Color = null };
pub const Row = struct { label: []const u8, cells: []const Cell };

pub const Options = struct {
    rows: []const Row,
    width: usize = 40,
    mode: Mode = .grouped,
    col_labels: []const []const u8 = &.{},
    variant: dither.DitherVariant = .gradient,
    primary: dsl.Color,
    muted: dsl.Color,
    default_colors: []const dsl.Color = &.{},
};

fn colorAt(o: Options, cell: Cell, i: usize) dsl.Color {
    if (cell.color) |c| return c;
    if (o.default_colors.len > 0) return o.default_colors[i % o.default_colors.len];
    return o.primary;
}

fn fill(arena: std.mem.Allocator, o: Options, n: usize, filled: usize, row: usize) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    const f = @min(filled, n);
    for (0..n) |i| {
        if (i < f) {
            try out.appendSlice(arena, dither.ditherChar(0.95, o.variant, i, row));
        } else {
            try out.append(arena, ' ');
        }
    }
    return out.toOwnedSlice(arena);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    if (o.rows.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var label_w: usize = 0;
    var n_cells: usize = 0;
    for (o.rows) |r| {
        label_w = @max(label_w, width_lib.displayWidth(r.label));
        n_cells = @max(n_cells, r.cells.len);
    }
    label_w = @min(16, label_w);
    const gap: usize = 1;

    switch (o.mode) {
        .grouped => {
            const denom = @max(1, n_cells);
            const inner = if (o.width > label_w + (n_cells - 1) * gap) o.width - label_w - (n_cells - 1) * gap else 0;
            const bar_w: usize = @max(2, (inner / denom) -| gap);
            var max: f64 = 1;
            for (o.rows) |r| {
                for (r.cells) |c| max = @max(max, @abs(c.value));
            }
            for (o.rows, 0..) |r, ri| {
                const t = try g.node(.text, col, @intCast(ri));
                var bytes: std.ArrayList(u8) = .empty;
                var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
                const label = try width_lib.padDisplay(arena, try width_lib.truncateDisplay(arena, r.label, label_w), label_w, .left);
                try bytes.appendSlice(arena, label);
                try chunks.append(arena, .{ .byte_count = @intCast(label.len), .foreground = o.muted });
                for (0..n_cells) |ci| {
                    const cell: ?Cell = if (ci < r.cells.len) r.cells[ci] else null;
                    const value = if (cell) |c| c.value else 0;
                    const color = if (cell) |c| colorAt(o, c, ci) else o.primary;
                    const filled: usize = @intFromFloat(@round((@abs(value) / max) * @as(f64, @floatFromInt(bar_w))));
                    const run = try fill(arena, o, bar_w, filled, ri);
                    const start = bytes.items.len;
                    try bytes.append(arena, ' ');
                    try bytes.appendSlice(arena, run);
                    try chunks.append(arena, .{ .byte_count = @intCast(bytes.items.len - start), .foreground = color });
                }
                try g.setStyledText(t, bytes.items, chunks.items);
            }
        },
        .stacked, .percent => {
            const bar_w: usize = @max(4, o.width -| label_w -| 2);
            for (o.rows, 0..) |r, ri| {
                const t = try g.node(.text, col, @intCast(ri));
                var bytes: std.ArrayList(u8) = .empty;
                var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
                const label = try width_lib.padDisplay(arena, try width_lib.truncateDisplay(arena, r.label, label_w), label_w, .left);
                try bytes.appendSlice(arena, label);
                try chunks.append(arena, .{ .byte_count = @intCast(label.len), .foreground = o.muted });

                var total: f64 = 0;
                for (r.cells) |c| total += @abs(c.value);
                if (total == 0) total = 1;
                const span_total: usize = if (o.mode == .percent) bar_w else blk: {
                    var m: f64 = 1;
                    for (o.rows) |rr| {
                        var s: f64 = 0;
                        for (rr.cells) |c| s += @abs(c.value);
                        m = @max(m, s);
                    }
                    break :blk @intFromFloat(@round((total / m) * @as(f64, @floatFromInt(bar_w))));
                };
                for (r.cells, 0..) |c, ci| {
                    const seg: usize = @intFromFloat(@round((@abs(c.value) / total) * @as(f64, @floatFromInt(span_total))));
                    const run = try fill(arena, o, seg, seg, ri);
                    const start = bytes.items.len;
                    try bytes.append(arena, ' ');
                    try bytes.appendSlice(arena, run);
                    try chunks.append(arena, .{ .byte_count = @intCast(bytes.items.len - start), .foreground = colorAt(o, c, ci) });
                }
                try g.setStyledText(t, bytes.items, chunks.items);
            }
        },
    }

    if (o.col_labels.len > 0 and o.mode == .grouped) {
        const denom = @max(1, n_cells);
        const inner = if (o.width > label_w + (n_cells - 1) * gap) o.width - label_w - (n_cells - 1) * gap else 0;
        const bar_w: usize = @max(2, (inner / denom) -| gap);
        const t = try g.node(.text, col, @intCast(o.rows.len));
        var bytes: std.ArrayList(u8) = .empty;
        for (0..label_w) |_| try bytes.append(arena, ' ');
        const n = @min(o.col_labels.len, n_cells);
        for (o.col_labels[0..n]) |label| {
            const trunc = try width_lib.truncateDisplay(arena, label, bar_w);
            try bytes.append(arena, ' ');
            try bytes.appendSlice(arena, try width_lib.padDisplay(arena, trunc, bar_w, .left));
        }
        try g.setFgText(t, bytes.items, o.muted);
    }
    return col;
}
