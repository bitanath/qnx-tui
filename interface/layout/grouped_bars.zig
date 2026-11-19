//! `grouped_bars` — grouped horizontal bars, one row per group.
//! Port of Queen's `interface/grouped-bars.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const width = @import("width");

pub const Cell = struct { value: f64, color: ?dsl.Color = null };
pub const Row = struct { label: []const u8, cells: []const Cell };

pub const Options = struct {
    rows: []const Row,
    width: usize = 40,
    col_labels: []const []const u8 = &.{},
    primary: dsl.Color,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);

    if (o.rows.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var n_cells: usize = 0;
    var label_w: usize = 0;
    for (o.rows) |r| {
        n_cells = @max(n_cells, r.cells.len);
        label_w = @max(label_w, width.displayWidth(r.label));
    }
    label_w = @min(16, label_w);
    const gap: usize = 1;
    const denom = @max(1, n_cells);
    const inner = if (o.width > label_w + (n_cells - 1) * gap) o.width - label_w - (n_cells - 1) * gap else 0;
    const bar_w: usize = @max(2, (inner / denom) -| gap);

    var max: f64 = 1;
    for (o.rows) |r| {
        for (r.cells) |c| max = @max(max, @abs(c.value));
    }

    for (o.rows, 0..) |r, ri| {
        const t = try g.node(.text, col, @intCast(ri));
        var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
        var bytes: std.ArrayList(u8) = .empty;

        const label = try width.padDisplay(arena, try width.truncateDisplay(arena, r.label, label_w), label_w, .left);
        try bytes.appendSlice(arena, label);
        try chunks.append(arena, .{ .byte_count = @intCast(label.len), .foreground = o.muted });

        for (0..n_cells) |ci| {
            const cell: ?Cell = if (ci < r.cells.len) r.cells[ci] else null;
            const value = if (cell) |c| c.value else 0;
            const color = if (cell) |c| (c.color orelse o.primary) else o.primary;
            const filled: usize = @intFromFloat(@round((@abs(value) / max) * @as(f64, @floatFromInt(bar_w))));
            var run: std.ArrayList(u8) = .empty;
            try run.append(arena, ' ');
            for (0..filled) |_| try run.appendSlice(arena, if (value >= 0) "\u{2588}" else "\u{2592}"); // █ / ▒
            for (0..(bar_w -| filled)) |_| try run.appendSlice(arena, "\u{2591}"); // ░
            const start = bytes.items.len;
            try bytes.appendSlice(arena, run.items);
            try chunks.append(arena, .{ .byte_count = @intCast(bytes.items.len - start), .foreground = color });
        }
        try g.setStyledText(t, bytes.items, chunks.items);
    }

    if (o.col_labels.len > 0) {
        const t = try g.node(.text, col, @intCast(o.rows.len));
        var bytes: std.ArrayList(u8) = .empty;
        for (0..label_w) |_| try bytes.append(arena, ' ');
        const n = @min(o.col_labels.len, n_cells);
        for (o.col_labels[0..n]) |label| {
            const trunc = try width.truncateDisplay(arena, label, bar_w);
            const pad = try width.padDisplay(arena, trunc, bar_w + 1, .center);
            try bytes.appendSlice(arena, pad);
        }
        try g.setFgText(t, bytes.items, o.muted);
    }
    return col;
}
