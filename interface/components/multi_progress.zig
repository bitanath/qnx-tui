//! `multi_progress` — a list of labelled progress meters with a status colour.
//!
//! Port of Queen's `components/multi-progress.tsx`. The meter itself is `spec.bar`
//! (Queen's `█`/`░` rule); labels are clipped, not padded, so a row fits a narrow column.

const std = @import("std");
const dsl = @import("dsl");
const spec = @import("spec");

pub const Status = enum { pending, running, done, @"error" };

pub const Item = struct {
    label: []const u8,
    value: u64,
    total: u64,
    status: ?Status = null,
    status_text: ?[]const u8 = null,
};

pub const Options = struct {
    items: []const Item,
    bar_width: usize = 20,
    label_width: usize = 20,
    compact: bool = false,
    show_percent: bool = true,
    show_count: bool = true,
    success_fg: dsl.Color,
    error_fg: dsl.Color,
    muted_fg: dsl.Color,
    primary_fg: dsl.Color,
};

fn statusColor(o: Options, status: ?Status) dsl.Color {
    return switch (status orelse .running) {
        .done => o.success_fg,
        .@"error" => o.error_fg,
        .pending => o.muted_fg,
        .running => o.primary_fg,
    };
}

/// `clip(s, n)`: `s.length > n ? s.slice(0, n-1) + "…" : s`.
fn clip(arena: std.mem.Allocator, s: []const u8, n: usize) ![]u8 {
    if (spec.utf16Len(s) <= n) return arena.dupe(u8, s);
    const keep = if (n == 0) 0 else n - 1;
    // Byte offset after `keep` UTF-16 units.
    var acc: usize = 0;
    var bi: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const u: usize = if (cp > 0xffff) 2 else 1;
        if (acc + u > keep) break;
        acc += u;
        bi += std.unicode.utf8CodepointSequenceLength(cp) catch 1;
    }
    return std.fmt.allocPrint(arena, "{s}\u{2026}", .{s[0..bi]});
}

fn percent(item: Item) u64 {
    if (item.total == 0) return 0;
    const p = (@as(f64, @floatFromInt(item.value)) / @as(f64, @floatFromInt(item.total))) * 100.0;
    return @intFromFloat(@min(100.0, @round(p)));
}

fn text(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !dsl.Node {
    const h = try g.node(.text, parent, index);
    try g.setFgText(h, bytes, fg);
    return h;
}

fn boldText(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !dsl.Node {
    const h = try g.node(.text, parent, index);
    try g.setFgAttrText(h, bytes, fg, dsl.Attr.bold);
    return h;
}

/// `[` bar `]` as three runs in a tight row.
fn meter(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options, item: Item, color: dsl.Color) !void {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 0);

    const ratio: f64 = if (item.total == 0)
        0.0
    else
        @min(1.0, @as(f64, @floatFromInt(item.value)) / @as(f64, @floatFromInt(item.total)));
    const bar = try spec.bar(arena, ratio, o.bar_width);

    _ = try text(g, row, 0, "[", o.muted_fg);
    _ = try text(g, row, 1, bar, color);
    _ = try text(g, row, 2, "]", o.muted_fg);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, options: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);

    for (options.items, 0..) |item, i| {
        const color = statusColor(options, item.status);
        const label = try clip(arena, item.label, options.label_width);

        if (options.compact) {
            const row = try g.node(.box, col, @intCast(i));
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);

            _ = try text(g, row, 0, label, color);
            try meter(g, row, 1, arena, options, item, color);

            var c: u32 = 2;
            if (options.show_percent) {
                const pct = try std.fmt.allocPrint(arena, "{d:>3}%", .{percent(item)});
                _ = try text(g, row, c, pct, options.muted_fg);
                c += 1;
            }
            if (options.show_count) {
                const count = try std.fmt.allocPrint(arena, "{d}/{d}", .{ item.value, item.total });
                _ = try text(g, row, c, count, options.muted_fg);
                c += 1;
            }
            if (item.status_text) |st| {
                _ = try text(g, row, c, st, options.muted_fg);
            }
            continue;
        }

        // non-compact: two rows per item
        const outer = try g.node(.box, col, @intCast(i));
        try g.setFlexDirection(outer, .column);

        const top = try g.node(.box, outer, 0);
        try g.setFlexDirection(top, .row);
        try g.setGap(top, .all, 1);
        _ = try boldText(g, top, 0, label, color);
        if (item.status_text) |st| _ = try text(g, top, 1, st, options.muted_fg);

        const bot = try g.node(.box, outer, 1);
        try g.setFlexDirection(bot, .row);
        try g.setGap(bot, .all, 1);
        try meter(g, bot, 0, arena, options, item, color);

        var c: u32 = 1;
        if (options.show_percent) {
            const pct = try std.fmt.allocPrint(arena, "{d:>3}%", .{percent(item)});
            _ = try text(g, bot, c, pct, options.muted_fg);
            c += 1;
        }
        if (options.show_count) {
            const count = try std.fmt.allocPrint(arena, "{d}/{d}", .{ item.value, item.total });
            _ = try text(g, bot, c, count, options.muted_fg);
        }
    }
    return col;
}
