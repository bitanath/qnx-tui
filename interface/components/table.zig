//! `table` — a full-width bordered table with a header rule.
//!
//! Port of Queen's `components/table.tsx` (the static, non-keyboard variant). Column
//! widths come from `table_format.fitWidths`; cell padding uses display columns.

const std = @import("std");
const dsl = @import("dsl");
const tf = @import("table_format");
const width = @import("width");

pub const Align = width.Align;

pub const Column = struct {
    header: []const u8,
    width: ?usize = null,
    alignment: Align = .left,
};

pub const Options = struct {
    columns: []const Column,
    rows: []const []const []const u8,
    max_rows: usize = 20,
    total_width: ?usize = null,
    border_color: dsl.Color,
    header_fg: dsl.Color,
    body_fg: dsl.Color,
    muted_fg: dsl.Color,
};

const Chars = struct { left: []const u8, right: []const u8, cross: []const u8, line: []const u8 };

const top = Chars{ .left = "╭", .right = "╮", .cross = "┬", .line = "─" };
const sep = Chars{ .left = "├", .right = "┤", .cross = "┼", .line = "─" };
const bottom = Chars{ .left = "╰", .right = "╯", .cross = "┴", .line = "─" };
const sides = Chars{ .left = "│", .right = "│", .cross = "│", .line = " " };

fn addText(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color, bold: bool) !void {
    const h = try g.node(.text, parent, index);
    if (bold) {
        try g.setFgAttrText(h, bytes, fg, dsl.Attr.bold);
    } else {
        try g.setFgText(h, bytes, fg);
    }
}

/// One horizontal skeleton row: `left`, then alternating line/cross, then `right`.
fn skeletonRow(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, widths: []const usize, c: Chars, color: dsl.Color) !void {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);

    var child: u32 = 0;
    try addText(g, row, child, c.left, color, false);
    child += 1;
    for (widths, 0..) |w, i| {
        if (i != 0) {
            try addText(g, row, child, c.cross, color, false);
            child += 1;
        }
        var buf: std.ArrayList(u8) = .empty;
        for (0..(w + 2)) |_| try buf.appendSlice(arena, c.line);
        try addText(g, row, child, buf.items, color, false);
        child += 1;
    }
    try addText(g, row, child, c.right, color, false);
}

/// One cell row: `left`, then padded cells separated by `cross`, then `right`.
fn cellRow(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, widths: []const usize, cells: []const []const u8, aligns: []const Align, c: Chars, border_color: dsl.Color, text_color: dsl.Color, bold: bool) !void {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);

    var child: u32 = 0;
    try addText(g, row, child, c.left, border_color, false);
    child += 1;
    for (widths, 0..) |w, i| {
        if (i != 0) {
            try addText(g, row, child, c.cross, border_color, false);
            child += 1;
        }
        const text = if (i < cells.len) cells[i] else "";
        const alignment = if (i < aligns.len) aligns[i] else .left;
        const padded = try width.padDisplay(arena, text, w, alignment);
        const content = try std.fmt.allocPrint(arena, " {s} ", .{padded});
        try addText(g, row, child, content, text_color, bold);
        child += 1;
    }
    try addText(g, row, child, c.right, border_color, false);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const n = o.columns.len;
    const natural = try arena.alloc(usize, n);
    for (o.columns, 0..) |c, i| {
        if (c.width) |w| {
            natural[i] = w;
        } else {
            var w = tf.utf16Len(c.header);
            for (o.rows) |r| {
                if (i < r.len) w = @max(w, tf.utf16Len(r[i]));
            }
            natural[i] = w;
        }
    }

    const widths = if (o.total_width) |tw|
        if (tw > 0) try tf.fitWidths(arena, natural, tw, 3) else natural
    else
        natural;

    var aligns = try arena.alloc(Align, n);
    for (o.columns, 0..) |c, i| aligns[i] = c.alignment;

    var row_index: u32 = 0;
    try skeletonRow(g, col, row_index, arena, widths, top, o.border_color);
    row_index += 1;

    {
        const cells = try arena.alloc([]const u8, n);
        for (o.columns, 0..) |c, i| cells[i] = c.header;
        try cellRow(g, col, row_index, arena, widths, cells, aligns, sides, o.border_color, o.header_fg, true);
        row_index += 1;
    }

    try skeletonRow(g, col, row_index, arena, widths, sep, o.border_color);
    row_index += 1;

    const visible = @min(o.rows.len, o.max_rows);
    for (o.rows[0..visible]) |r| {
        try cellRow(g, col, row_index, arena, widths, r, aligns, sides, o.border_color, o.body_fg, false);
        row_index += 1;
    }

    if (o.rows.len > o.max_rows) {
        const msg = try std.fmt.allocPrint(arena, "\u{2026} {d} more rows", .{o.rows.len - o.max_rows});
        const row = try g.node(.box, col, row_index);
        row_index += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        try addText(g, row, 0, "│", o.border_color, false);
        var inner: usize = 0;
        for (widths) |w| inner += w;
        inner = inner + widths.len * 3 - 3;
        const padded = try width.padDisplay(arena, msg, inner, .left);
        try addText(g, row, 1, try std.fmt.allocPrint(arena, " {s} ", .{padded}), o.muted_fg, false);
        try addText(g, row, 2, "│", o.border_color, false);
    }

    try skeletonRow(g, col, row_index, arena, widths, bottom, o.border_color);
    return col;
}
