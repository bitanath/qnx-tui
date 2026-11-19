//! `matrix` — a signed-value grid (correlations, deltas) with per-cell colour.
//!
//! Port of Queen's `components/matrix.tsx`. Each row is one text node made of styled runs
//! (label, then cells), which is what `dsl.setStyledText` is for.

const std = @import("std");
const dsl = @import("dsl");
const width = @import("width");

pub const Options = struct {
    row_labels: []const []const u8,
    col_labels: []const []const u8,
    data: []const []const f64,
    show_values: bool = true,
    total_width: usize = 80,
    label_width: ?usize = null,
    highlight_col: i32 = -1,
    primary: dsl.Color,
    success: dsl.Color,
    error_fg: dsl.Color,
    muted: dsl.Color,
};

pub const Layout = struct { lw: usize, cell_w: usize, width: usize };

/// `matrixLayout`: label column width, per-cell width, total width.
pub fn matrixLayout(row_labels: []const []const u8, col_labels: []const []const u8, total_width: usize, label_width: ?usize) Layout {
    const lw = label_width orelse blk: {
        var m: usize = 4;
        for (row_labels) |l| m = @max(m, width.displayWidth(l));
        break :blk @min(14, m);
    };
    const cols = col_labels.len;
    const avail = if (total_width > lw + 1) total_width - lw - 1 else 0;
    const available = @max(cols * 3, avail);
    const cell_w = @max(3, @min(16, available / @max(1, cols)));
    return .{ .lw = lw, .cell_w = cell_w, .width = lw + cols * cell_w };
}

/// `fmt(v)`: `(+|-)` then `Math.abs(v).toFixed(2)` with a leading `0` dropped.
fn fmt(arena: std.mem.Allocator, v: f64) ![]u8 {
    const abs = @abs(v);
    const raw = try std.fmt.allocPrint(arena, "{d:.2}", .{abs});
    const trimmed = if (raw.len > 0 and raw[0] == '0') raw[1..] else raw;
    return std.fmt.allocPrint(arena, "{s}{s}", .{ if (v >= 0) "+" else "-", trimmed });
}

/// Accumulates a text node's runs.
const Runs = struct {
    bytes: std.ArrayList(u8) = .empty,
    chunks: std.ArrayList(dsl.StyledTextChunk) = .empty,

    fn add(self: *Runs, arena: std.mem.Allocator, text: []const u8, fg: dsl.Color, attributes: u32) !void {
        if (text.len == 0) return;
        try self.bytes.appendSlice(arena, text);
        try self.chunks.append(arena, .{
            .byte_count = @intCast(text.len),
            .foreground = fg,
            .attributes = attributes,
        });
    }

    fn apply(self: *Runs, g: *dsl.Ui, h: dsl.Node) !void {
        try g.setStyledText(h, self.bytes.items, self.chunks.items);
    }
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const layout = matrixLayout(o.row_labels, o.col_labels, o.total_width, o.label_width);

    const mutedCol = struct {
        fn f(o_: Options, c: usize) bool {
            return o_.highlight_col >= 0 and c != @as(usize, @intCast(o_.highlight_col));
        }
    }.f;

    // header row
    {
        const header = try g.node(.text, col, 0);
        var runs: Runs = .{};
        const pad = try arena.alloc(u8, layout.lw);
        @memset(pad, ' ');
        try runs.add(arena, pad, o.muted, 0);
        for (o.col_labels, 0..) |c, i| {
            const truncated = try width.truncateDisplay(arena, c, layout.cell_w);
            const cell = try width.padDisplay(arena, truncated, layout.cell_w, .center);
            const fg = if (mutedCol(o, i)) o.muted else o.primary;
            const attrs: u32 = if (!mutedCol(o, i) and o.highlight_col >= 0) dsl.Attr.bold else 0;
            try runs.add(arena, cell, fg, attrs);
        }
        try runs.apply(g, header);
    }

    // value rows
    for (o.row_labels, 0..) |label, r| {
        const row = try g.node(.text, col, @intCast(r + 1));
        var runs: Runs = .{};
        try runs.add(arena, try width.padDisplay(arena, label, layout.lw, .left), o.primary, 0);
        const cells = if (r < o.data.len) o.data[r] else &[_]f64{};
        for (cells, 0..) |v, c| {
            const muted = mutedCol(o, c);
            const fg: dsl.Color = if (muted or @abs(v) < 0.1) o.muted else if (v >= 0) o.success else o.error_fg;
            const attrs: u32 = if (!muted and @abs(v) >= 0.3) dsl.Attr.bold else 0;
            const content = if (o.show_values)
                try fmt(arena, v)
            else
                (if (@abs(v) >= 0.3) "\u{2588}" else "\u{2592}"); // █ / ▒
            const cell = try width.padDisplay(arena, content, layout.cell_w, .center);
            try runs.add(arena, cell, fg, attrs);
        }
        try runs.apply(g, row);
    }
    return col;
}
