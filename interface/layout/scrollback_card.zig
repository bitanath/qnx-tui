//! Port of Queen's `tui/src/interface/scrollback-card.ts`.
//!
//! The TS module is in two halves: a pure card model + plain-text renderer (`plainCard`,
//! `bar`, width measurement) and an OpenTUI-renderable builder (`buildCard`) that needs
//! `TextTableRenderable`/`MarkdownRenderable`. This file is the first half, which is what
//! the smoke test compares byte-for-byte; the renderable half lands with the substrate.

const std = @import("std");
const display = @import("width");
const table_format = @import("table_format");

// The model plus the shared block rendering live in `card_spec.zig`, which is deliberately
// dependency-free so the OpenTUI card can use them too (an `opentui` build already vendors
// the Unicode tables, and one compilation may not carry a file in two modules).
const blocks = @import("card_spec.zig");

pub const CardAlign = blocks.CardAlign;
pub const KeyValue = blocks.KeyValue;
pub const Table = blocks.Table;
pub const Meter = blocks.Meter;
pub const Section = blocks.Section;
pub const CardSpec = blocks.CardSpec;
pub const bar_width_default = blocks.bar_width_default;
pub const formatTable = blocks.formatTable;

/// `bar(ratio, width)` — a block/light-shade meter.
pub const bar = blocks.bar;


fn textWidth(text: []const u8) usize {
    var max: usize = 0;
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| max = @max(max, display.displayWidth(line));
    return max;
}


/// Natural width of a section, in display columns (`sectionWidth`).
pub fn sectionWidth(allocator: std.mem.Allocator, section: Section) !usize {
    switch (section) {
        .heading, .text => |t| return textWidth(t),
        .markdown => |c| return textWidth(c),
        .key_values => |items| {
            var out = std.ArrayList(u8).empty;
            defer out.deinit(allocator);
            for (items, 0..) |item, i| {
                if (i != 0) try out.append(allocator, '\n');
                try out.appendSlice(allocator, item.key);
                try out.appendSlice(allocator, ": ");
                try out.appendSlice(allocator, item.value);
            }
            return textWidth(out.items);
        },
        .table => |t| {
            const natural = try table_format.naturalWidths(allocator, t.columns, t.rows);
            defer allocator.free(natural);
            var sum: usize = 0;
            for (natural) |w| sum += w;
            return sum + 3 * natural.len + 1;
        },
        .gauge => |m| {
            const b = try bar(allocator, m.ratio, bar_width_default);
            defer allocator.free(b);
            var out = std.ArrayList(u8).empty;
            defer out.deinit(allocator);
            try out.appendSlice(allocator, m.label);
            try out.append(allocator, ' ');
            try out.appendSlice(allocator, b);
            if (m.detail) |d| {
                try out.appendSlice(allocator, "  ");
                try out.appendSlice(allocator, d);
            }
            return display.displayWidth(out.items);
        },
        .progress => |m| {
            const b = try bar(allocator, m.ratio, bar_width_default);
            defer allocator.free(b);
            var buf: [64]u8 = undefined;
            const pct = try std.fmt.bufPrint(&buf, "{d}", .{@as(i64, @intFromFloat(@round(m.ratio * 100)))});
            var out = std.ArrayList(u8).empty;
            defer out.deinit(allocator);
            try out.appendSlice(allocator, m.label);
            try out.append(allocator, ' ');
            try out.appendSlice(allocator, b);
            try out.appendSlice(allocator, "  ");
            try out.appendSlice(allocator, pct);
            try out.append(allocator, '%');
            return display.displayWidth(out.items);
        },
    }
}

pub fn naturalWidth(allocator: std.mem.Allocator, spec: CardSpec) !usize {
    var max: usize = 0;
    if (spec.subtitle) |s| max = @max(max, textWidth(s));
    if (spec.footer) |f| max = @max(max, textWidth(f));
    for (spec.sections) |section| max = @max(max, try sectionWidth(allocator, section));
    return max;
}

/// `MIN_CARD_WIDTH` in the original.
pub const min_card_width: usize = 36;

/// `plainCard(spec)` — the dependency-free text rendering of a card.
pub fn plainCard(allocator: std.mem.Allocator, spec: CardSpec) ![]u8 {
    var out = std.ArrayList(u8).empty;
    errdefer out.deinit(allocator);

    try out.appendSlice(allocator, spec.title);
    try out.append(allocator, '\n');
    if (spec.subtitle) |s| {
        try out.appendSlice(allocator, s);
        try out.appendSlice(allocator, "\n\n");
    }

    for (spec.sections) |section| {
        switch (section) {
            .heading, .text => |t| try out.appendSlice(allocator, t),
            .markdown => |c| try out.appendSlice(allocator, c),
            .key_values => |items| {
                for (items, 0..) |item, i| {
                    if (i != 0) try out.append(allocator, '\n');
                    try out.appendSlice(allocator, item.key);
                    try out.appendSlice(allocator, ": ");
                    try out.appendSlice(allocator, item.value);
                }
            },
            .table => |t| {
                const formatted = try formatTable(allocator, t);
                defer allocator.free(formatted);
                try out.appendSlice(allocator, formatted);
            },
            .gauge => |m| {
                const pct: i64 = @intFromFloat(@round(m.ratio * 100));
                var buf: [256]u8 = undefined;
                const line = if (m.detail) |d|
                    try std.fmt.bufPrint(&buf, "{s}: {d}% ({s})", .{ m.label, pct, d })
                else
                    try std.fmt.bufPrint(&buf, "{s}: {d}%", .{ m.label, pct });
                try out.appendSlice(allocator, line);
            },
            .progress => |m| {
                const pct: i64 = @intFromFloat(@round(m.ratio * 100));
                var buf: [256]u8 = undefined;
                const line = try std.fmt.bufPrint(&buf, "{s}: {d}%", .{ m.label, pct });
                try out.appendSlice(allocator, line);
            },
        }
        try out.appendSlice(allocator, "\n\n");
    }

    if (spec.footer) |f| try out.appendSlice(allocator, f);
    blocks.trimEndInPlace(&out);
    return out.toOwnedSlice(allocator);
}


// ---------------------------------------------------------------------------

test "bar fills with blocks and pads with shade" {
    const t = std.testing;
    const a = t.allocator;
    const half = try bar(a, 0.5, 4);
    defer a.free(half);
    try t.expectEqualStrings("\u{2588}\u{2588}\u{2591}\u{2591}", half);

    const none = try bar(a, 0.0, 3);
    defer a.free(none);
    try t.expectEqualStrings("\u{2591}\u{2591}\u{2591}", none);
}

test "naturalWidth accounts for the widest section" {
    const t = std.testing;
    const a = t.allocator;
    const spec = CardSpec{
        .title = "x",
        .sections = &.{
            .{ .text = "short" },
            .{ .progress = .{ .label = "load", .ratio = 0.5 } },
        },
    };
    const w = try naturalWidth(a, spec);
    // "load " + 24 columns + "  50%" == 34
    try t.expectEqual(@as(usize, 34), w);
}
