//! `gauge` — sm/md/lg percentage gauge. Port of Queen's `interface/gauge.tsx`.

const std = @import("std");
const dsl = @import("dsl");

pub const Size = enum { sm, md, lg };

const FILL = "\u{2588}"; // █
const EMPTY = "\u{2591}"; // ░

pub const Options = struct {
    value: f64,
    min: f64 = 0,
    max: f64 = 100,
    title: ?[]const u8 = null,
    label: ?[]const u8 = null,
    sub_label: ?[]const u8 = null,
    color: dsl.Color,
    muted: dsl.Color,
    foreground: dsl.Color,
    size: Size = .md,
};

fn repeat(allocator: std.mem.Allocator, s: []const u8, n: usize) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    for (0..n) |_| try out.appendSlice(allocator, s);
    return out.toOwnedSlice(allocator);
}

fn bar(allocator: std.mem.Allocator, pct: f64, width: usize) ![]u8 {
    const filled: usize = @intFromFloat(@round(pct * @as(f64, @floatFromInt(width))));
    const f = @min(filled, width);
    var out: std.ArrayList(u8) = .empty;
    for (0..f) |_| try out.appendSlice(allocator, FILL);
    for (0..(width - f)) |_| try out.appendSlice(allocator, EMPTY);
    return out.toOwnedSlice(allocator);
}

fn text(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color, bold: bool) !void {
    const h = try g.node(.text, parent, index);
    if (bold) try g.setFgAttrText(h, bytes, fg, dsl.Attr.bold) else try g.setFgText(h, bytes, fg);
}

fn padEnd(allocator: std.mem.Allocator, s: []const u8, width: usize) ![]u8 {
    if (s.len >= width) return allocator.dupe(u8, s);
    var out: std.ArrayList(u8) = .empty;
    try out.appendSlice(allocator, s);
    for (0..(width - s.len)) |_| try out.append(allocator, ' ');
    return out.toOwnedSlice(allocator);
}

fn padStart(allocator: std.mem.Allocator, s: []const u8, width: usize) ![]u8 {
    if (s.len >= width) return allocator.dupe(u8, s);
    const out = try allocator.alloc(u8, width);
    @memset(out[0 .. width - s.len], ' ');
    @memcpy(out[width - s.len ..], s);
    return out;
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const clamped = @max(o.min, @min(o.max, o.value));
    const pct: f64 = if (o.max == o.min) 0 else (clamped - o.min) / (o.max - o.min);

    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const pct_str = try std.fmt.allocPrint(arena, "{d}%", .{@as(i64, @intFromFloat(@round(pct * 100)))});

    switch (o.size) {
        .sm => {
            const row = try g.node(.box, col, 0);
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);
            try text(g, row, 0, "[", o.muted, false);
            try text(g, row, 1, try bar(arena, pct, 10), o.color, false);
            try text(g, row, 2, "]", o.muted, false);
            try text(g, row, 3, pct_str, o.color, false);
        },
        .md => {
            const w = 14;
            try text(g, col, 0, try std.fmt.allocPrint(arena, "\u{256d}{s}\u{256e}", .{try repeat(arena, "\u{2500}", w)}), o.muted, false);
            const row = try g.node(.box, col, 1);
            try g.setFlexDirection(row, .row);
            try text(g, row, 0, "\u{2502}", o.muted, false);
            try text(g, row, 1, try padEnd(arena, try std.fmt.allocPrint(arena, " {s} ", .{pct_str}), w), o.foreground, false);
            try text(g, row, 2, "\u{2502}", o.muted, false);
            const row2 = try g.node(.box, col, 2);
            try g.setFlexDirection(row2, .row);
            try text(g, row2, 0, "\u{2570}", o.muted, false);
            try text(g, row2, 1, try bar(arena, pct, w), o.color, false);
            try text(g, row2, 2, "\u{256f}", o.muted, false);
        },
        .lg => {
            const w = 22;
            try text(g, col, 0, try std.fmt.allocPrint(arena, " \u{256d}{s}\u{256e}", .{try repeat(arena, "\u{2500}", w)}), o.muted, false);
            try text(g, col, 1, try std.fmt.allocPrint(arena, "\u{2571}{s}\u{2572}", .{try repeat(arena, " ", w)}), o.muted, false);
            const row = try g.node(.box, col, 2);
            try g.setFlexDirection(row, .row);
            try text(g, row, 0, "\u{2502}", o.muted, false);
            const centered = try padEnd(arena, try padStart(arena, pct_str, @as(usize, @intFromFloat(@floor(@as(f64, @floatFromInt(w + pct_str.len)) / 2.0)))), w);
            try text(g, row, 1, centered, o.foreground, true);
            try text(g, row, 2, "\u{2502}", o.muted, false);
            try text(g, col, 3, try std.fmt.allocPrint(arena, "\u{2572}{s}\u{2571}", .{try repeat(arena, " ", w)}), o.muted, false);
            const row2 = try g.node(.box, col, 4);
            try g.setFlexDirection(row2, .row);
            try text(g, row2, 0, " \u{2570}", o.muted, false);
            try text(g, row2, 1, try bar(arena, pct, w), o.color, false);
            try text(g, row2, 2, "\u{256f}", o.muted, false);
        },
    }

    var c: u32 = 1;
    if (o.title) |t| {
        try text(g, col, c, t, o.foreground, true);
        c += 1;
    }
    if (o.label) |l| {
        try text(g, col, c, l, o.muted, false);
        c += 1;
    }
    if (o.sub_label) |s| try text(g, col, c, s, o.muted, false);
    return col;
}
