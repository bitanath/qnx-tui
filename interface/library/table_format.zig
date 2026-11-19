//! Port of Queen's `tui/src/libraries/table-format.ts`.
//!
//! Two width notions appear in the original and both are kept, because the rendered
//! output depends on which one a caller uses:
//!   * `naturalWidths`/`fitWidths`/`allocateWidths`/`padCell` use UTF-16 code-unit
//!     length (`String.length`) — kept exact so the output is byte-identical to Queen's.
//!   * `width.zig` provides the display-column versions (`padDisplay`, `wrapDisplay`, …).

const std = @import("std");
const display = @import("width");

pub const Align = display.Align;

/// UTF-16 code-unit length, matching JavaScript's `String.length`.
pub fn utf16Len(s: []const u8) usize {
    var n: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| n += if (cp > 0xffff) 2 else 1;
    return n;
}

pub const ParsedTable = struct {
    arena: std.heap.ArenaAllocator,
    headers: [][]const u8,
    aligns: []Align,
    rows: [][][]const u8,

    pub fn deinit(self: *ParsedTable) void {
        self.arena.deinit();
    }
};

/// `^:?-{1,}:?$`
fn isDelimCell(cell: []const u8) bool {
    var s = cell;
    if (s.len > 0 and s[0] == ':') s = s[1..];
    if (s.len > 0 and s[s.len - 1] == ':') s = s[0 .. s.len - 1];
    if (s.len == 0) return false;
    for (s) |c| if (c != '-') return false;
    return true;
}

fn alignOf(cell: []const u8) Align {
    const left = cell.len > 0 and cell[0] == ':';
    const right = cell.len > 0 and cell[cell.len - 1] == ':';
    if (left and right) return .center;
    if (right) return .right;
    return .left;
}

/// Split a markdown row on unescaped `|`, trimming each cell. `\|` becomes a literal `|`.
fn splitRow(allocator: std.mem.Allocator, line: []const u8) ![][]const u8 {
    var s = std.mem.trim(u8, line, " \t\r\n");
    if (s.len > 0 and s[0] == '|') s = s[1..];
    if (s.len > 0 and s[s.len - 1] == '|') s = s[0 .. s.len - 1];

    var cells = std.ArrayList([]const u8).empty;
    errdefer cells.deinit(allocator);

    var cur = std.ArrayList(u8).empty;
    defer cur.deinit(allocator);

    var i: usize = 0;
    while (i < s.len) : (i += 1) {
        const ch = s[i];
        if (ch == '\\' and i + 1 < s.len and s[i + 1] == '|') {
            try cur.append(allocator, '|');
            i += 1;
        } else if (ch == '|') {
            try cells.append(allocator, try allocator.dupe(u8, std.mem.trim(u8, cur.items, " \t\r\n")));
            cur.clearRetainingCapacity();
        } else {
            try cur.append(allocator, ch);
        }
    }
    try cells.append(allocator, try allocator.dupe(u8, std.mem.trim(u8, cur.items, " \t\r\n")));
    return cells.toOwnedSlice(allocator);
}

/// Parse a GitHub-flavoured markdown table. Returns null when the text is not a table.
pub fn parseMarkdownTable(backing: std.mem.Allocator, md: []const u8) !?ParsedTable {
    var arena = std.heap.ArenaAllocator.init(backing);
    errdefer arena.deinit();
    const a = arena.allocator();

    var lines = std.ArrayList([]const u8).empty;
    var it = std.mem.splitScalar(u8, md, '\n');
    while (it.next()) |raw| {
        const t = std.mem.trim(u8, raw, " \t\r");
        if (t.len != 0) try lines.append(a, t);
    }
    if (lines.items.len < 2) {
        arena.deinit();
        return null;
    }

    const headers = try splitRow(a, lines.items[0]);
    const delim = try splitRow(a, lines.items[1]);
    if (delim.len == 0) {
        arena.deinit();
        return null;
    }
    for (delim) |c| if (!isDelimCell(c)) {
        arena.deinit();
        return null;
    };

    const aligns = try a.alloc(Align, delim.len);
    for (delim, 0..) |c, i| aligns[i] = alignOf(c);

    var rows = std.ArrayList([][]const u8).empty;
    for (lines.items[2..]) |line| try rows.append(a, try splitRow(a, line));

    return ParsedTable{
        .arena = arena,
        .headers = headers,
        .aligns = aligns,
        .rows = try rows.toOwnedSlice(a),
    };
}

/// Natural content width per column: max(header, every cell), in UTF-16 units.
pub fn naturalWidths(allocator: std.mem.Allocator, headers: []const []const u8, rows: []const []const []const u8) ![]usize {
    const out = try allocator.alloc(usize, headers.len);
    for (headers, 0..) |h, i| {
        var w = utf16Len(h);
        for (rows) |row| {
            if (i < row.len) w = @max(w, utf16Len(row[i]));
        }
        out[i] = w;
    }
    return out;
}

/// Resize natural widths so the rendered table totals `total` columns.
/// Rendered width = sum(w) + 3n + 1. Grows round-robin, shrinks the widest first.
pub fn fitWidths(allocator: std.mem.Allocator, natural: []const usize, total: usize, min: usize) ![]usize {
    const n = natural.len;
    if (n == 0) return allocator.alloc(usize, 0);

    const widths = try allocator.alloc(usize, n);
    for (natural, 0..) |w, i| widths[i] = @max(min, w);
    const raw_space = @as(i64, @intCast(total)) - @as(i64, @intCast(3 * n + 1));
    const space: usize = @intCast(@max(@as(i64, @intCast(n * min)), raw_space));
    var sum: usize = 0;
    for (widths) |w| sum += w;

    if (sum < space) {
        var extra = space - sum;
        var i: usize = 0;
        while (extra > 0) : (extra -= 1) {
            widths[i % n] += 1;
            i += 1;
        }
    } else if (sum > space) {
        while (sum > space) {
            var widest: ?usize = null;
            for (widths, 0..) |w, i| {
                if (w > min and (widest == null or w > widths[widest.?])) widest = i;
            }
            if (widest == null) break;
            widths[widest.?] -= 1;
            sum -= 1;
        }
    }
    return widths;
}

const TEXTY_WIDTH: usize = 24;

/// Allocate column widths favouring text columns. Falls back to even distribution.
pub fn allocateWidths(allocator: std.mem.Allocator, natural: []const usize, total: usize, min: usize) ![]usize {
    const n = natural.len;
    if (n == 0) return allocator.alloc(usize, 0);

    const raw_budget = @as(i64, @intCast(total)) - @as(i64, @intCast(3 * n + 1));
    const budget: usize = @intCast(@max(@as(i64, @intCast(n * min)), raw_budget));

    const widths = try allocator.alloc(usize, n);
    const texty = try allocator.alloc(bool, n);
    defer allocator.free(texty);
    for (natural, 0..) |w, i| {
        texty[i] = w >= TEXTY_WIDTH;
        widths[i] = if (texty[i]) @min(w, 16) else @max(min, w);
    }

    var sum: usize = 0;
    for (widths) |w| sum += w;

    if (sum < budget) {
        var extra = budget - sum;
        // Indices of text columns.
        var text_idx = std.ArrayList(usize).empty;
        defer text_idx.deinit(allocator);
        for (texty, 0..) |t, i| if (t) try text_idx.append(allocator, i);

        if (text_idx.items.len > 0) {
            var wsum: usize = 0;
            for (text_idx.items) |i| wsum += natural[i];
            if (wsum == 0) wsum = 1;
            var distributed: usize = 0;
            for (text_idx.items) |i| {
                const add = extra * natural[i] / wsum;
                widths[i] += add;
                distributed += add;
            }
            var rem = extra - distributed;
            var k: usize = 0;
            while (rem > 0) : (rem -= 1) {
                widths[text_idx.items[k % text_idx.items.len]] += 1;
                k += 1;
            }
        } else {
            var i: usize = 0;
            while (extra > 0) : (extra -= 1) {
                widths[i % n] += 1;
                i += 1;
            }
        }
    } else if (sum > budget) {
        var over = sum - budget;
        while (over > 0) : (over -= 1) {
            var widest: ?usize = null;
            for (widths, 0..) |w, i| {
                if (w > min and (widest == null or w > widths[widest.?])) widest = i;
            }
            if (widest == null) break;
            widths[widest.?] -= 1;
        }
    }
    return widths;
}

/// Pad/truncate a cell to `width` UTF-16 units with the given alignment (caller owns).
pub fn padCell(allocator: std.mem.Allocator, value: []const u8, width: usize, alignment: Align) ![]u8 {
    const len = utf16Len(value);
    const body = if (len >= width) blk: {
        // Slice to `width` UTF-16 units.
        var count: usize = 0;
        var bytes: usize = 0;
        var view = std.unicode.Utf8View.initUnchecked(value);
        var it = view.iterator();
        while (it.nextCodepoint()) |cp| {
            const u: usize = if (cp > 0xffff) 2 else 1;
            if (count + u > width) break;
            count += u;
            bytes = it.i;
        }
        break :blk value[0..bytes];
    } else value;

    const used = utf16Len(body);
    if (used >= width) return allocator.dupe(u8, body);
    const diff = width - used;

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
    try out.appendSlice(allocator, body);
    for (0..right) |_| try out.append(allocator, ' ');
    return out.toOwnedSlice(allocator);
}

/// Render a GitHub-flavoured markdown table with every column padded to its widest cell
/// (UTF-16 length, matching Queen's `padCell`). Separator cells are `width + 2` dashes.
/// This is the "width-formatted" table: aligned pipes, like a formatter's output.
pub fn renderAligned(
    allocator: std.mem.Allocator,
    headers: []const []const u8,
    aligns: []const Align,
    rows: []const []const []const u8,
) ![]u8 {
    const n = headers.len;
    const widths = try allocator.alloc(usize, n);
    defer allocator.free(widths);
    for (headers, 0..) |h, i| widths[i] = utf16Len(h);
    for (rows) |r| {
        for (r, 0..) |c, i| {
            if (i < n) widths[i] = @max(widths[i], utf16Len(c));
        }
    }

    const align_at = struct {
        fn f(a: []const Align, i: usize) Align {
            return if (i < a.len) a[i] else .left;
        }
    }.f;

    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    const emitRow = struct {
        fn f(a: std.mem.Allocator, o: *std.ArrayList(u8), cells: []const []const u8, ws: []const usize, as: []const Align) !void {
            try o.append(a, '|');
            for (ws, 0..) |w, i| {
                const cell = if (i < cells.len) cells[i] else "";
                const pad = try padCell(a, cell, w, if (i < as.len) as[i] else .left);
                defer a.free(pad);
                try o.append(a, ' ');
                try o.appendSlice(a, pad);
                try o.append(a, ' ');
                try o.append(a, '|');
            }
        }
    }.f;

    try emitRow(allocator, &out, headers, widths, aligns);
    try out.append(allocator, '\n');

    try out.append(allocator, '|');
    for (widths) |w| {
        for (0..(w + 2)) |_| try out.append(allocator, '-');
        try out.append(allocator, '|');
    }
    try out.append(allocator, '\n');

    for (rows, 0..) |r, ri| {
        try emitRow(allocator, &out, r, widths, aligns);
        if (ri + 1 < rows.len) try out.append(allocator, '\n');
    }
    _ = align_at;
    return out.toOwnedSlice(allocator);
}

// ---------------------------------------------------------------------------

test "parseMarkdownTable reads headers, aligns and escaped pipes" {
    const t = std.testing;
    const a = t.allocator;

    var parsed = (try parseMarkdownTable(a, "| a | b |\n|:--|--:|\n| 1 | x \\| y |")).?;
    defer parsed.deinit();

    try t.expectEqual(@as(usize, 2), parsed.headers.len);
    try t.expectEqualStrings("a", parsed.headers[0]);
    try t.expectEqualStrings("b", parsed.headers[1]);
    try t.expectEqual(Align.left, parsed.aligns[0]);
    try t.expectEqual(Align.right, parsed.aligns[1]);
    try t.expectEqual(@as(usize, 1), parsed.rows.len);
    try t.expectEqualStrings("x | y", parsed.rows[0][1]);

    try t.expect((try parseMarkdownTable(a, "not a table")) == null);
}

test "fitWidths grows round-robin and shrinks the widest" {
    const t = std.testing;
    const a = t.allocator;

    const grown = try fitWidths(a, &.{ 3, 3 }, 20, 3);
    defer a.free(grown);
    var sum: usize = 0;
    for (grown) |w| sum += w;
    try t.expectEqual(@as(usize, 20 - (3 * 2 + 1)), sum);

    const shrunk = try fitWidths(a, &.{ 10, 4 }, 14, 3);
    defer a.free(shrunk);
    var sum2: usize = 0;
    for (shrunk) |w| sum2 += w;
    try t.expectEqual(@as(usize, 14 - (3 * 2 + 1)), sum2);
    try t.expect(shrunk[1] >= 3);
}

test "padCell and naturalWidths agree with JS string semantics" {
    const t = std.testing;
    const a = t.allocator;

    const right = try padCell(a, "42", 5, .right);
    defer a.free(right);
    try t.expectEqualStrings("   42", right);

    const center = try padCell(a, "x", 5, .center);
    defer a.free(center);
    try t.expectEqualStrings("  x  ", center);

    const truncated = try padCell(a, "abcdef", 4, .left);
    defer a.free(truncated);
    try t.expectEqualStrings("abcd", truncated);

    const nat = try naturalWidths(a, &.{ "name", "id" }, &.{&.{ "alice", "7" }});
    defer a.free(nat);
    try t.expectEqual(@as(usize, 5), nat[0]);
    try t.expectEqual(@as(usize, 2), nat[1]);
}
