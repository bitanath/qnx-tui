//! `factor_bars` — labelled value bars (e.g. sentiment factors).
//!
//! Port of Queen's `components/factor-bars.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const width = @import("width");

pub const Row = struct { label: []const u8, value: f64, highlight: bool = false };

pub const Options = struct {
    rows: []const Row,
    width: usize,
    label_width: ?usize = null,
    suffix: []const u8 = "%",
    primary: dsl.Color,
    muted: dsl.Color,
};

const Runs = struct {
    bytes: std.ArrayList(u8) = .empty,
    chunks: std.ArrayList(dsl.StyledTextChunk) = .empty,

    fn add(self: *Runs, arena: std.mem.Allocator, text: []const u8, fg: dsl.Color) !void {
        if (text.len == 0) return;
        try self.bytes.appendSlice(arena, text);
        try self.chunks.append(arena, .{ .byte_count = @intCast(text.len), .foreground = fg });
    }
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !?dsl.Node {
    if (o.rows.len == 0) return null;

    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const lw = o.label_width orelse blk: {
        var m: usize = 4;
        for (o.rows) |r| m = @max(m, width.displayWidth(r.label));
        break :blk @min(14, m);
    };

    var value_w: usize = 3;
    for (o.rows) |r| {
        const s = try std.fmt.allocPrint(arena, "{d}{s}", .{ @as(i64, @intFromFloat(r.value)), o.suffix });
        value_w = @max(value_w, width.displayWidth(s));
    }

    var max: f64 = 1.0;
    for (o.rows) |r| max = @max(max, r.value);

    const bar_w: usize = if (o.width > lw + value_w + 2) o.width - lw - value_w - 2 else 3;
    const bar_w_final = @max(3, bar_w);

    for (o.rows, 0..) |r, i| {
        const filled_f = @round((r.value / max) * @as(f64, @floatFromInt(bar_w_final)));
        const filled: usize = @intFromFloat(@max(0.0, @min(@as(f64, @floatFromInt(bar_w_final)), filled_f)));
        const color = if (r.highlight) o.primary else o.muted;

        var runs: Runs = .{};
        try runs.add(arena, try width.padDisplay(arena, r.label, lw, .left), color);

        var bar: std.ArrayList(u8) = .empty;
        try bar.append(arena, ' ');
        for (0..filled) |_| try bar.appendSlice(arena, "\u{2588}"); // █
        for (0..(bar_w_final - filled)) |_| try bar.appendSlice(arena, "\u{2592}"); // ▒
        try bar.append(arena, ' ');
        try runs.add(arena, bar.items, color);

        const val = try std.fmt.allocPrint(arena, "{d}{s}", .{ @as(i64, @intFromFloat(r.value)), o.suffix });
        try runs.add(arena, try width.padDisplay(arena, val, value_w, .right), o.muted);

        const row = try g.node(.text, col, @intCast(i));
        try g.setFlexShrink(row, 0);
        try g.setStyledText(row, runs.bytes.items, runs.chunks.items);
    }
    return col;
}
