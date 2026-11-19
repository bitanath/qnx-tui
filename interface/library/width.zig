//! Display-width helpers, ported from Queen's `tui/src/libraries/table-format.ts`.
//!
//! Queen's TS delegates width to `Bun.stringWidth`. Here we mirror OpenTUI's own
//! `src/utf8.zig` implementation (same `uucode` Unicode tables), so the same inputs
//! measure the same way the renderer will draw them.

const std = @import("std");
const uucode = @import("uucode");

/// Strip invisible formatting characters (C0/C1 controls except tab/LF/CR, bidi
/// controls, zero-width and BOM) so measured width matches what a terminal draws.
/// Mirrors the TS `CONTROL_CHARS` class.
pub fn isStripped(cp: u21) bool {
    return switch (cp) {
        0x0000...0x0008, 0x000B, 0x000C, 0x000E...0x001F, 0x007F...0x009F => true,
        0x200B...0x200F, 0x202A...0x202E, 0x2066...0x2069, 0xFEFF => true,
        else => false,
    };
}

/// Width of one code point in terminal columns (0 for combining/ignorable marks).
pub fn codepointWidth(cp: u21) u2 {
    if (cp == 0) return 0;
    // C0/C1 controls are sanitized away, but be defensive.
    if (cp < 0x20 or (cp >= 0x7f and cp < 0xa0)) return 0;

    switch (uucode.get(.general_category, cp)) {
        .mark_nonspacing, .mark_spacing_combining, .mark_enclosing => return 0,
        else => {},
    }
    // Terminals draw a default-ignorable code point in no cell, except soft hyphen;
    // conjoining jamo fillers keep their width (they start a Hangul cluster).
    if (cp != 0x00AD and cp != 0x115F and cp != 0x1160 and uucode.get(.is_default_ignorable, cp)) return 0;

    const eaw = uucode.get(.east_asian_width, cp);
    return if (eaw == .fullwidth or eaw == .wide) 2 else 1;
}

/// Terminal display width of a string. Sanitizes first, then sums code-point widths.
pub fn displayWidth(value: []const u8) usize {
    var width: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(value);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        if (isStripped(@intCast(cp))) continue;
        width += codepointWidth(@intCast(cp));
    }
    return width;
}

/// Append `value` without its stripped formatting characters.
fn appendSanitized(out: *std.ArrayList(u8), allocator: std.mem.Allocator, value: []const u8) !void {
    var view = std.unicode.Utf8View.initUnchecked(value);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        if (isStripped(@intCast(cp))) continue;
        var buf: [4]u8 = undefined;
        const n = std.unicode.utf8Encode(@intCast(cp), &buf) catch continue;
        try out.appendSlice(allocator, buf[0..n]);
    }
}

/// Sanitized copy of `value` (caller owns).
pub fn sanitize(allocator: std.mem.Allocator, value: []const u8) ![]u8 {
    var out = std.ArrayList(u8).empty;
    try appendSanitized(&out, allocator, value);
    return out.toOwnedSlice(allocator);
}

/// Truncate to at most `width` display columns, never splitting a wide glyph.
pub fn truncateDisplay(allocator: std.mem.Allocator, value: []const u8, width: usize) ![]u8 {
    if (width == 0) return allocator.dupe(u8, "");
    var out = std.ArrayList(u8).empty;
    var w: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(value);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        if (isStripped(@intCast(cp))) continue;
        const cw = codepointWidth(@intCast(cp));
        if (w + cw > width) break;
        var buf: [4]u8 = undefined;
        const n = std.unicode.utf8Encode(@intCast(cp), &buf) catch continue;
        try out.appendSlice(allocator, buf[0..n]);
        w += cw;
    }
    return out.toOwnedSlice(allocator);
}

/// Truncate with a trailing ellipsis that fits inside `width`.
pub fn ellipsizeDisplay(allocator: std.mem.Allocator, value: []const u8, width: usize) ![]u8 {
    if (width <= 1) return allocator.dupe(u8, "\u{2026}");
    if (displayWidth(value) <= width) return allocator.dupe(u8, value);
    const head = try truncateDisplay(allocator, value, width - 1);
    defer allocator.free(head);
    return std.mem.concat(allocator, u8, &.{ head, "\u{2026}" });
}

/// Pad/truncate a cell to `width` display columns with the given alignment (caller owns).
pub fn padDisplay(
    allocator: std.mem.Allocator,
    value: []const u8,
    width: usize,
    alignment: Align,
) ![]u8 {
    const s = try truncateDisplay(allocator, value, width);
    defer allocator.free(s);
    const w = displayWidth(s);
    if (w >= width) return allocator.dupe(u8, s);
    const diff = width - w;

    var out = std.ArrayList(u8).empty;
    var left: usize = 0;
    var right: usize = 0;
    switch (alignment) {
        .right => left = diff,
        .center => {
            left = diff / 2;
            right = diff - left;
        },
        .left => right = diff,
    }
    for (0..left) |_| try out.append(allocator, ' ');
    try out.appendSlice(allocator, s);
    for (0..right) |_| try out.append(allocator, ' ');
    return out.toOwnedSlice(allocator);
}

pub const Align = enum { left, right, center };

/// Word-wrap into lines no wider than `width` display columns. Words wider than the
/// column are hard-broken. Caller owns the outer slice and every line.
pub fn wrapDisplay(allocator: std.mem.Allocator, value: []const u8, width: usize) ![][]u8 {
    const clean = try sanitize(allocator, value);
    defer allocator.free(clean);

    if (width == 0) return allocator.dupe([]u8, &.{try allocator.dupe(u8, "")});

    // Collapse whitespace runs and trim, mirroring `replace(/\s+/g," ").trim()`.
    var out = std.ArrayList([]u8).empty;
    errdefer {
        for (out.items) |line| allocator.free(line);
        out.deinit(allocator);
    }

    const Collapse = struct {
        fn run(a: std.mem.Allocator, s: []const u8) ![]u8 {
            var buf = std.ArrayList(u8).empty;
            var pending_space = false;
            var view = std.unicode.Utf8View.initUnchecked(s);
            var it = view.iterator();
            while (it.nextCodepoint()) |cp| {
                if (cp == ' ' or cp == '\t' or cp == '\n' or cp == '\r' or cp == 0x0b or cp == 0x0c) {
                    pending_space = buf.items.len != 0;
                    continue;
                }
                if (pending_space) {
                    try buf.append(a, ' ');
                    pending_space = false;
                }
                var b4: [4]u8 = undefined;
                const n = std.unicode.utf8Encode(@intCast(cp), &b4) catch continue;
                try buf.appendSlice(a, b4[0..n]);
            }
            return buf.toOwnedSlice(a);
        }
    };

    const collapsed = try Collapse.run(allocator, clean);
    defer allocator.free(collapsed);
    if (collapsed.len == 0) return allocator.dupe([]u8, &.{try allocator.dupe(u8, "")});

    var current = std.ArrayList(u8).empty;
    defer current.deinit(allocator);

    var words = std.mem.tokenizeScalar(u8, collapsed, ' ');
    while (words.next()) |word| {
        var rest = word;
        if (current.items.len != 0 and displayWidth(current.items) + 1 + displayWidth(rest) <= width) {
            try current.append(allocator, ' ');
            try current.appendSlice(allocator, rest);
            continue;
        }
        if (current.items.len != 0) {
            try out.append(allocator, try current.toOwnedSlice(allocator));
            current = .empty;
        }
        while (displayWidth(rest) > width) {
            const cut = try truncateDisplay(allocator, rest, width);
            if (cut.len == 0) {
                try out.append(allocator, try ellipsizeDisplay(allocator, rest, width));
                rest = "";
                break;
            }
            try out.append(allocator, cut);
            rest = rest[cut.len..];
        }
        try current.appendSlice(allocator, rest);
    }
    if (current.items.len != 0) {
        try out.append(allocator, try current.toOwnedSlice(allocator));
        current = .empty;
    }
    if (out.items.len == 0) return allocator.dupe([]u8, &.{try allocator.dupe(u8, "")});
    return out.toOwnedSlice(allocator);
}

// ---------------------------------------------------------------------------

test "displayWidth matches terminal cells for ASCII, CJK and combining marks" {
    const t = std.testing;
    try t.expectEqual(@as(usize, 3), displayWidth("abc"));
    try t.expectEqual(@as(usize, 2), displayWidth("\u{6f22}")); // 漢 — wide
    try t.expectEqual(@as(usize, 1), displayWidth("a\u{0301}")); // a + combining acute (mark is zero-width)
    try t.expectEqual(@as(usize, 0), displayWidth("\u{200b}")); // zero-width space is stripped
}

test "truncate/ellipsize/pad never split a wide glyph" {
    const t = std.testing;
    const a = t.allocator;

    const cut = try truncateDisplay(a, "ab\u{6f22}cd", 3);
    defer a.free(cut);
    try t.expectEqualStrings("ab", cut); // the wide glyph needs 2 columns and only 1 remains

    const ell = try ellipsizeDisplay(a, "abcdef", 4);
    defer a.free(ell);
    try t.expectEqualStrings("abc\u{2026}", ell);

    const right = try padDisplay(a, "42", 5, .right);
    defer a.free(right);
    try t.expectEqualStrings("   42", right);

    const center = try padDisplay(a, "x", 5, .center);
    defer a.free(center);
    try t.expectEqualStrings("  x  ", center);
}

test "wrapDisplay hard-breaks overlong words and honours width" {
    const t = std.testing;
    const a = t.allocator;
    const lines = try wrapDisplay(a, "the quick brown fox jumps", 9);
    defer {
        for (lines) |l| a.free(l);
        a.free(lines);
    }
    for (lines) |l| try t.expect(displayWidth(l) <= 9);
    try t.expectEqualStrings("the quick", lines[0]);
}
