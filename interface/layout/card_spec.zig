//! The card *vocabulary* and its block rendering, deliberately dependency-free.
//!
//! Ported from Queen's `tui/src/interface/scrollback-card.ts` alongside
//! `scrollback_card.zig`, which keeps the plain-text renderer and the display-width
//! measurement. This half holds what both renderers share — the `CardSpec` model, the
//! table block, and the meter — so the OpenTUI card (`components/card.zig`) can use them
//! without pulling in the Unicode tables (an `opentui` build already vendors those, and a
//! single compilation may not carry the same file in two modules).

const std = @import("std");

pub const CardAlign = enum { left, right, center };

pub const KeyValue = struct { key: []const u8, value: []const u8 };

pub const Table = struct {
    columns: []const []const u8,
    rows: []const []const []const u8,
    aligns: ?[]const CardAlign = null,
};

pub const Meter = struct { label: []const u8, ratio: f64, detail: ?[]const u8 = null };

pub const Section = union(enum) {
    heading: []const u8,
    text: []const u8,
    key_values: []const KeyValue,
    markdown: []const u8,
    table: Table,
    gauge: Meter,
    progress: Meter,
};

pub const CardSpec = struct {
    title: []const u8,
    subtitle: ?[]const u8 = null,
    sections: []const Section,
    footer: ?[]const u8 = null,
};

pub const bar_width_default: usize = 24;

/// UTF-16 code-unit length, matching JavaScript's `String.length` (and therefore the
/// padded column widths Queen's TypeScript produces).
pub fn utf16Len(s: []const u8) usize {
    var n: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| n += if (cp > 0xffff) 2 else 1;
    return n;
}

pub fn padEndUtf16(allocator: std.mem.Allocator, s: []const u8, width: usize) ![]u8 {
    const len = utf16Len(s);
    if (len >= width) return allocator.dupe(u8, s);
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    try out.appendSlice(allocator, s);
    for (0..(width - len)) |_| try out.append(allocator, ' ');
    return out.toOwnedSlice(allocator);
}

pub fn trimEndInPlace(out: *std.ArrayList(u8)) void {
    while (out.items.len > 0) {
        const c = out.items[out.items.len - 1];
        if (c == ' ' or c == '\n' or c == '\r' or c == '\t') out.items.len -= 1 else break;
    }
}

/// One table block: padded header, a `-` rule, padded rows, columns separated by two
/// spaces, no trailing whitespace. Shared by the plain-text card and the scene card so the
/// two renderings cannot drift.
pub fn formatTable(allocator: std.mem.Allocator, t: Table) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    const widths = try allocator.alloc(usize, t.columns.len);
    defer allocator.free(widths);
    for (t.columns, 0..) |col, i| {
        var w = utf16Len(col);
        for (t.rows) |row| {
            if (i < row.len) w = @max(w, utf16Len(row[i]));
        }
        widths[i] = w;
    }

    // Header row.
    for (t.columns, 0..) |col, i| {
        if (i != 0) try out.appendSlice(allocator, "  ");
        const padded = try padEndUtf16(allocator, col, widths[i]);
        defer allocator.free(padded);
        try out.appendSlice(allocator, padded);
    }
    trimEndInPlace(&out);
    try out.append(allocator, '\n');

    // Separator row.
    for (widths, 0..) |w, i| {
        if (i != 0) try out.appendSlice(allocator, "  ");
        for (0..w) |_| try out.append(allocator, '-');
    }
    try out.append(allocator, '\n');

    for (t.rows, 0..) |row, ri| {
        for (t.columns, 0..) |_, i| {
            if (i != 0) try out.appendSlice(allocator, "  ");
            const cell: []const u8 = if (i < row.len) row[i] else "";
            const padded = try padEndUtf16(allocator, cell, widths[i]);
            defer allocator.free(padded);
            try out.appendSlice(allocator, padded);
        }
        trimEndInPlace(&out);
        if (ri + 1 < t.rows.len) try out.append(allocator, '\n');
    }

    return out.toOwnedSlice(allocator);
}

/// `bar(ratio, width)` — a block/light-shade meter.
pub fn bar(allocator: std.mem.Allocator, ratio: f64, width: usize) ![]u8 {
    const clamped = std.math.clamp(ratio, 0.0, 1.0);
    const filled: usize = @intFromFloat(@round(clamped * @as(f64, @floatFromInt(width))));
    const f = @min(filled, width);

    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    for (0..f) |_| try out.appendSlice(allocator, "\u{2588}"); // █
    for (0..(width - f)) |_| try out.appendSlice(allocator, "\u{2591}"); // ░
    return out.toOwnedSlice(allocator);
}
