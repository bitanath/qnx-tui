const std = @import("std");
const dsl = @import("dsl");
const diff = @import("diff_view.zig");

pub const Status = enum { added, modified, deleted };

pub const File = struct {
    path: []const u8,
    status: Status = .modified,
    additions: usize = 0,
    deletions: usize = 0,
    expanded: bool = false,
    diff_lines: []const diff.Line = &.{},
};

pub const Options = struct {
    files: []const File,
    heading: ?[]const u8 = null,
    foreground: dsl.Color,
    muted: dsl.Color,
    add: dsl.Color,
    del: dsl.Color,
    accent: dsl.Color,
};

fn statusGlyph(s: Status) []const u8 {
    return switch (s) {
        .added => "A",
        .modified => "M",
        .deleted => "D",
    };
}

fn statusColor(o: Options, s: Status) dsl.Color {
    return switch (s) {
        .added => o.add,
        .modified => o.accent,
        .deleted => o.del,
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var child: u32 = 0;
    if (o.heading) |h| {
        const t = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(t, h, o.foreground, dsl.Attr.bold);
    }

    for (o.files) |file| {
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);

        const caret = try g.node(.text, row, 0);
        try g.setFgText(caret, if (file.expanded) "▾" else "▸", o.muted);

        const st = try g.node(.text, row, 1);
        try g.setFgAttrText(st, statusGlyph(file.status), statusColor(o, file.status), dsl.Attr.bold);

        const path = try g.node(.text, row, 2);
        try g.setFgText(path, file.path, o.foreground);

        var c: u32 = 3;
        if (file.additions > 0) {
            const a = try g.node(.text, row, c);
            c += 1;
            try g.setFgText(a, try std.fmt.allocPrint(arena, "+{d}", .{file.additions}), o.add);
        }
        if (file.deletions > 0) {
            const d = try g.node(.text, row, c);
            try g.setFgText(d, try std.fmt.allocPrint(arena, "-{d}", .{file.deletions}), o.del);
        }

        if (file.expanded and file.diff_lines.len > 0) {
            const body = try g.node(.box, col, child);
            child += 1;
            try g.setFlexDirection(body, .column);
            try g.setPadding(body, .left, 3);
            _ = try diff.build(g, body, 0, arena, .{
                .lines = file.diff_lines,
                .show_line_numbers = false,
                .foreground = o.foreground,
                .muted = o.muted,
                .add = o.add,
                .del = o.del,
                .accent = o.accent,
            });
        }
    }
    return col;
}
