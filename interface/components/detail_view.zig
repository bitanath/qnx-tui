//! `detail_view` — drill-down detail: metadata, a body with headings rendered in cycling
//! colours + markdown runs, and a transcript.
//!
//! Port of Queen's `components/detail-view.tsx`, minus speaker inference (text-only
//! diarization is out of scope): transcript lines use their given speaker.

const std = @import("std");
const dsl = @import("dsl");
const key_value = @import("key_value.zig");
const divider = @import("divider.zig");
const markdown = @import("markdown.zig");

pub const MetaItem = key_value.Pair;
pub const TranscriptLine = struct { speaker: []const u8, text: []const u8 };
pub const Detail = struct {
    meta: []const MetaItem,
    body: ?[]const u8 = null,
    transcript: ?[]const TranscriptLine = null,
};

pub const Options = struct {
    detail: Detail,
    /// Six heading colours (Queen: accent, info, success, warning, error, secondary).
    heading_colors: []const dsl.Color,
    /// Speaker colours (Queen: success, warning, info).
    speaker_colors: []const dsl.Color,
    key_fg: dsl.Color,
    value_fg: dsl.Color,
    border: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
};

const Block = union(enum) {
    heading: struct { level: usize, text: []const u8, color: dsl.Color },
    markdown: []const u8,
};

fn splitBlocks(arena: std.mem.Allocator, body: []const u8, colors: []const dsl.Color) ![]Block {
    var blocks: std.ArrayList(Block) = .empty;
    var buf: std.ArrayList(u8) = .empty;
    var heading_index: usize = 0;

    const flush = struct {
        fn f(a: std.mem.Allocator, blocks_: *std.ArrayList(Block), buf_: *std.ArrayList(u8)) !void {
            const content = std.mem.trim(u8, buf_.items, " \t\r\n");
            if (content.len > 0) try blocks_.append(a, .{ .markdown = try a.dupe(u8, content) });
            buf_.clearRetainingCapacity();
        }
    }.f;

    var it = std.mem.splitScalar(u8, body, '\n');
    while (it.next()) |line| {
        var level: usize = 0;
        while (level < line.len and line[level] == '#') level += 1;
        if (level >= 1 and level <= 6 and level < line.len and line[level] == ' ') {
            try flush(arena, &blocks, &buf);
            const text = std.mem.trim(u8, line[level + 1 ..], " \t");
            const color = if (colors.len > 0) colors[heading_index % colors.len] else dsl.rgb(0xff, 0xff, 0xff, 0xff);
            try blocks.append(arena, .{ .heading = .{ .level = level, .text = text, .color = color } });
            heading_index += 1;
        } else {
            try buf.appendSlice(arena, line);
            try buf.append(arena, '\n');
        }
    }
    try flush(arena, &blocks, &buf);
    return blocks.toOwnedSlice(arena);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var c: u32 = 0;
    if (o.detail.meta.len > 0) {
        const meta = try g.node(.box, col, c);
        c += 1;
        try g.setMargin(meta, .bottom, 1);
        _ = try key_value.build(g, meta, 0, .{ .pairs = o.detail.meta, .key_fg = o.key_fg, .value_fg = o.value_fg });
    }

    if (o.detail.body) |body| {
        const blocks = try splitBlocks(arena, body, o.heading_colors);
        for (blocks, 0..) |block, i| {
            switch (block) {
                .heading => |h| {
                    const box = try g.node(.box, col, c);
                    c += 1;
                    if (i != 0) try g.setMargin(box, .top, 1);
                    const h_node = try g.node(.text, box, 0);
                    const attrs: u32 = if (h.level <= 2) dsl.Attr.bold | dsl.Attr.underline else dsl.Attr.bold;
                    try g.setFgAttrText(h_node, h.text, h.color, attrs);
                },
                .markdown => |content| {
                    _ = markdown.build(g, col, c, arena, .{ .content = content }) catch {};
                    c += 1;
                },
            }
        }
    }

    if (o.detail.transcript) |lines| {
        const wrap = try g.node(.box, col, c);
        c += 1;
        try g.setFlexDirection(wrap, .column);
        const dbox = try g.node(.box, wrap, 0);
        try g.setMargin(dbox, .top, 1);
        try g.setMargin(dbox, .bottom, 1);
        _ = try divider.build(g, dbox, 0, .{ .color = o.border, .style = .single });

        const tcol = try g.node(.box, wrap, 1);
        try g.setFlexDirection(tcol, .column);
        try g.setMargin(tcol, .top, 1);
        for (lines, 0..) |line, i| {
            // colour by first-appearance order of the speaker
            var idx: usize = 0;
            var seen: usize = 0;
            for (lines) |l| {
                if (std.mem.eql(u8, l.speaker, line.speaker)) {
                    idx = seen;
                    break;
                }
                var first = true;
                for (lines[0..i]) |p| if (std.mem.eql(u8, p.speaker, l.speaker)) {
                    first = false;
                };
                if (first) seen += 1;
            }
            const color = if (o.speaker_colors.len > 0) o.speaker_colors[idx % o.speaker_colors.len] else o.foreground;

            const t = try g.node(.text, tcol, @intCast(i));
            try g.setFlexShrink(t, 0);
            const name = line.speaker;
            const sep = ": ";
            const bytes = try std.fmt.allocPrint(arena, "{s}{s}{s}", .{ name, sep, line.text });
            const chunks = [_]dsl.StyledTextChunk{
                .{ .byte_count = @intCast(name.len), .foreground = color, .attributes = dsl.Attr.bold | dsl.Attr.italic },
                .{ .byte_count = @intCast(sep.len), .foreground = o.muted },
                .{ .byte_count = @intCast(line.text.len), .foreground = o.foreground },
            };
            try g.setStyledText(t, bytes, &chunks);
        }
    }
    return col;
}
