//! `wrap_table` — a full-width bordered table whose header and cells wrap, with
//! value-based colouring.
//!
//! Port of Queen's `components/wrap-table.tsx`. Column widths come from
//! `table_format.allocateWidths`; wrapping/truncation from `width`.

const std = @import("std");
const dsl = @import("dsl");
const tf = @import("table_format");
const width = @import("width");

const CELL_NATURAL_CAP: usize = 40;
const MIN_COL_WIDTH: usize = 4;

pub const Column = struct { header: []const u8, alignment: width.Align = .left };

pub const Options = struct {
    columns: []const Column,
    rows: []const []const []const u8,
    total_width: usize,
    max_rows: ?usize = null,
    max_row_lines: ?usize = null,
    border_color: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    success: dsl.Color,
    warning: dsl.Color,
    error_fg: dsl.Color,
};

const Chars = struct { left: []const u8, right: []const u8, cross: []const u8, line: []const u8 };

const top = Chars{ .left = "╭", .right = "╮", .cross = "┬", .line = "─" };
const bottom = Chars{ .left = "╰", .right = "╯", .cross = "┴", .line = "─" };
const separator = Chars{ .left = "├", .right = "┤", .cross = "┼", .line = "─" };
const data_row = Chars{ .left = "│", .right = "│", .cross = "│", .line = " " };
const heading_row = data_row;

fn lower(arena: std.mem.Allocator, s: []const u8) ![]u8 {
    const out = try arena.dupe(u8, s);
    for (out) |*c| c.* = std.ascii.toLower(c.*);
    return out;
}

fn eqAny(v: []const u8, list: []const []const u8) bool {
    for (list) |x| if (std.mem.eql(u8, v, x)) return true;
    return false;
}

/// Value-based colouring, matching Queen's `colorFor`.
fn colorFor(o: Options, arena: std.mem.Allocator, value: []const u8) !?dsl.Color {
    const v = std.mem.trim(u8, try lower(arena, value), " \t\r\n");
    if (std.mem.eql(u8, v, "true")) return o.success;
    if (std.mem.eql(u8, v, "false")) return o.warning;
    if (eqAny(v, &.{ "completed", "ready", "done", "ok", "active", "confirmed", "success", "connected" })) return o.success;
    if (eqAny(v, &.{ "preparing", "analyzing", "pending", "processing", "in_progress", "degraded", "warn", "warning" })) return o.warning;
    if (eqAny(v, &.{ "failed", "error", "cancelled", "canceled", "blocked", "deleted", "dismissed", "denied" })) return o.error_fg;
    return null;
}

fn addText(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color, bold: bool) !void {
    const h = try g.node(.text, parent, index);
    if (bold) try g.setFgAttrText(h, bytes, fg, dsl.Attr.bold) else try g.setFgText(h, bytes, fg);
}

fn borderRow(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, widths: []const usize, c: Chars, color: dsl.Color) !void {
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

fn cellRow(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, widths: []const usize, cells: []const []const u8, colors: []const ?dsl.Color, c: Chars, o: Options, bold: bool) !void {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);
    var child: u32 = 0;
    try addText(g, row, child, c.left, o.border_color, false);
    child += 1;
    for (widths, 0..) |w, i| {
        if (i != 0) {
            try addText(g, row, child, c.cross, o.border_color, false);
            child += 1;
        }
        const text = if (i < cells.len) cells[i] else "";
        const alignment = if (i < o.columns.len) o.columns[i].alignment else .left;
        const padded = try width.padDisplay(arena, text, w, alignment);
        const content = try std.fmt.allocPrint(arena, " {s} ", .{padded});
        const fg = if (i < colors.len) (colors[i] orelse if (bold) o.primary else o.foreground) else o.foreground;
        try addText(g, row, child, content, fg, bold);
        child += 1;
    }
    try addText(g, row, child, c.right, o.border_color, false);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const n = o.columns.len;

    // natural widths (data), capped
    const data_nat = try arena.alloc(usize, n);
    for (o.columns, 0..) |c, i| {
        var w = MIN_COL_WIDTH;
        _ = c;
        for (o.rows) |r| if (i < r.len) {
            w = @max(w, width.displayWidth(r[i]));
        };
        data_nat[i] = @min(w, CELL_NATURAL_CAP);
    }

    const header_nat = try arena.alloc(usize, n);
    var header_sum: usize = 0;
    for (o.columns, 0..) |c, i| {
        header_nat[i] = @max(data_nat[i], width.displayWidth(c.header));
        header_sum += header_nat[i];
    }
    const overhead = 3 * n + 1;
    const head_fits = o.total_width > 0 and header_sum + overhead <= o.total_width;
    const natural = if (head_fits) header_nat else data_nat;

    const widths = if (o.total_width > 0)
        try tf.allocateWidths(arena, natural, o.total_width, MIN_COL_WIDTH)
    else
        natural;

    // header lines per column
    const header_lines = try arena.alloc([][]u8, n);
    var header_height: usize = 1;
    for (o.columns, 0..) |c, i| {
        const w = widths[i];
        var lines = try width.wrapDisplay(arena, c.header, w);
        if (lines.len == 1) {
            // Prefer a clean break before a trailing "%".
            const replaced = try replacePercent(arena, c.header);
            lines = try width.wrapDisplay(arena, replaced, w);
        }
        header_lines[i] = lines;
        header_height = @max(header_height, lines.len);
    }

    var row_index: u32 = 0;

    // top border
    try borderRow(g, col, row_index, arena, widths, top, o.border_color);
    row_index += 1;

    // header (may be multiple lines)
    {
        var li: usize = 0;
        while (li < header_height) : (li += 1) {
            const cells = try arena.alloc([]const u8, n);
            for (o.columns, 0..) |_, i| {
                const lines = header_lines[i];
                cells[i] = if (li < lines.len) lines[li] else "";
            }
            const colors = try arena.alloc(?dsl.Color, n);
            for (0..n) |i| colors[i] = o.primary;
            try cellRow(g, col, row_index, arena, widths, cells, colors, heading_row, o, true);
            row_index += 1;
        }
    }

    try borderRow(g, col, row_index, arena, widths, separator, o.border_color);
    row_index += 1;

    // data rows
    const visible = if (o.max_rows) |mr| @min(o.rows.len, mr) else o.rows.len;
    for (o.rows[0..visible], 0..) |r, ri| {
        const cell_lines = try arena.alloc([][]u8, n);
        var height: usize = 1;
        for (o.columns, 0..) |_, i| {
            const text = if (i < r.len) r[i] else "";
            var lines = try width.wrapDisplay(arena, text, widths[i]);
            if (o.max_row_lines) |mrl| {
                if (lines.len > mrl) {
                    const kept = try arena.alloc([]u8, mrl);
                    for (0..mrl) |k| kept[k] = lines[k];
                    kept[mrl - 1] = try width.ellipsizeDisplay(arena, lines[mrl - 1], widths[i]);
                    lines = kept;
                }
            }
            cell_lines[i] = lines;
            height = @max(height, lines.len);
        }
        const colors = try arena.alloc(?dsl.Color, n);
        for (o.columns, 0..) |_, i| {
            const text = if (i < r.len) r[i] else "";
            colors[i] = try colorFor(o, arena, text);
        }
        var li: usize = 0;
        while (li < height) : (li += 1) {
            const cells = try arena.alloc([]const u8, n);
            for (0..n) |i| cells[i] = if (li < cell_lines[i].len) cell_lines[i][li] else "";
            try cellRow(g, col, row_index, arena, widths, cells, colors, data_row, o, false);
            row_index += 1;
        }
        if (ri + 1 < visible) {
            try borderRow(g, col, row_index, arena, widths, separator, o.border_color);
            row_index += 1;
        }
    }

    // "N more rows"
    if (o.rows.len > visible) {
        const row = try g.node(.box, col, row_index);
        row_index += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        var inner: usize = 0;
        for (widths) |w| inner += w;
        inner = inner + widths.len * 3 - 3;
        const msg = try std.fmt.allocPrint(arena, "\u{2026} {d} more rows", .{o.rows.len - visible});
        try addText(g, row, 0, "│", o.border_color, false);
        try addText(g, row, 1, try std.fmt.allocPrint(arena, " {s} ", .{try width.padDisplay(arena, msg, inner, .left)}), o.muted, false);
        try addText(g, row, 2, "│", o.border_color, false);
    }

    try borderRow(g, col, row_index, arena, widths, bottom, o.border_color);
    return col;
}

/// `header.replace(/%/g, " %").trim()`.
fn replacePercent(arena: std.mem.Allocator, s: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    for (s) |c| {
        if (c == '%') try out.append(arena, ' ');
        try out.append(arena, c);
    }
    return std.mem.trim(u8, try out.toOwnedSlice(arena), " \t");
}
