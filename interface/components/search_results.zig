//! `search_results` — ranked hits as selectable cards.
//! Port of Queen's `components/search-results.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const badge = @import("badge.zig");

pub const Result = struct {
    type: []const u8,
    score: f64,
    when: []const u8,
    title: []const u8,
    snippet: []const u8,
};

pub const Options = struct {
    results: []const Result,
    selected: usize = 0,
    show_relevance: bool = false,
    info: dsl.Color,
    secondary: dsl.Color,
    success: dsl.Color,
    border: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    warning: dsl.Color,
    warning_fg: dsl.Color,
    badge_fg: dsl.Color,
};

const SCORE_CELLS: usize = 5;

fn accentFor(o: Options, type_: []const u8) dsl.Color {
    if (std.ascii.eqlIgnoreCase(type_, "fact")) return o.info;
    if (std.ascii.eqlIgnoreCase(type_, "daily")) return o.secondary;
    if (std.ascii.eqlIgnoreCase(type_, "conversation")) return o.success;
    return o.border;
}

/// Split `text` on `**match**` runs and append styled chunks (highlighted / plain).
fn addMatch(g: *dsl.Ui, h: dsl.Node, arena: std.mem.Allocator, text: []const u8, o: Options) !void {
    var bytes: std.ArrayList(u8) = .empty;
    var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
    var i: usize = 0;
    while (i < text.len) {
        if (i + 1 < text.len and text[i] == '*' and text[i + 1] == '*') {
            if (std.mem.indexOfPos(u8, text, i + 2, "**")) |end| {
                const body = text[i + 2 .. end];
                try bytes.appendSlice(arena, body);
                try chunks.append(arena, .{ .byte_count = @intCast(body.len), .foreground = o.warning_fg, .background = o.warning, .attributes = dsl.Attr.bold | dsl.Attr.italic });
                i = end + 2;
                continue;
            }
        }
        const start = i;
        while (i < text.len and !(i + 1 < text.len and text[i] == '*' and text[i + 1] == '*')) i += 1;
        const plain = text[start..i];
        try bytes.appendSlice(arena, plain);
        try chunks.append(arena, .{ .byte_count = @intCast(plain.len), .foreground = o.foreground });
    }
    if (bytes.items.len > 0) try g.setStyledText(h, bytes.items, chunks.items);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    if (o.results.len == 0) {
        try g.setPadding(col, .left, 1);
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No results", o.muted);
        return col;
    }

    var max_score: f64 = 1;
    for (o.results) |r| max_score = @max(max_score, r.score);

    var child: u32 = 0;
    {
        const hint = try g.node(.box, col, child);
        child += 1;
        try g.setPadding(hint, .horizontal, 1);
        try g.setMargin(hint, .bottom, 1);
        try g.setFgText(try g.node(.text, hint, 0), "\u{2191}\u{2193} select \u{00b7} \u{21b5} open", o.muted);
    }

    for (o.results, 0..) |r, i| {
        const active = i == o.selected;
        const accent = accentFor(o, r.type);
        const card = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(card, .column);
        try g.border(card, if (active) o.focus_ring else accent, 15, .rounded);
        try g.setPadding(card, .horizontal, 1);
        try g.setMargin(card, .bottom, 1);

        {
            const row = try g.node(.box, card, 0);
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);
            try g.setFlexShrink(row, 0);

            var c: u32 = 0;
            try g.setFgText(try g.node(.text, row, c), if (active) "\u{276f}" else " ", if (active) o.primary else o.muted);
            c += 1;
            try g.setFgText(try g.node(.text, row, c), try std.fmt.allocPrint(arena, "{d}.", .{i + 1}), o.muted);
            c += 1;
            _ = try badge.build(g, row, c, .{ .label = r.type, .fg = o.badge_fg, .bg = accent, .style = .rounded, .padding_x = 0 });
            c += 1;

            const filled = if (o.show_relevance) @max(@as(usize, 1), @as(usize, @intFromFloat(@round((r.score / max_score) * SCORE_CELLS)))) else 0;
            var bar: std.ArrayList(u8) = .empty;
            for (0..filled) |_| try bar.appendSlice(arena, "\u{25ae}"); // ▮
            for (0..(SCORE_CELLS -| filled)) |_| try bar.appendSlice(arena, "\u{25af}"); // ▯
            const meta = if (o.show_relevance)
                try std.fmt.allocPrint(arena, "\u{00b7} {s} \u{00b7} {s} {d:.2}", .{ r.when, bar.items, r.score })
            else
                try std.fmt.allocPrint(arena, "\u{00b7} {s}", .{r.when});
            try g.setFgText(try g.node(.text, row, c), meta, o.muted);
        }

        const title = try g.node(.text, card, 1);
        try setMatch(g, title, arena, r.title, o);

        if (r.snippet.len > 0 and !std.mem.eql(u8, r.snippet, r.title)) {
            const snip = try g.node(.text, card, 2);
            try setMatchMuted(g, snip, arena, r.snippet, o);
        }
    }
    return col;
}

fn setMatch(g: *dsl.Ui, h: dsl.Node, arena: std.mem.Allocator, text: []const u8, o: Options) !void {
    try addMatch(g, h, arena, text, o);
}

fn setMatchMuted(g: *dsl.Ui, h: dsl.Node, arena: std.mem.Allocator, text: []const u8, o: Options) !void {
    var o2 = o;
    o2.foreground = o.muted;
    try addMatch(g, h, arena, text, o2);
}
