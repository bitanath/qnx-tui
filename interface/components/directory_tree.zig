const std = @import("std");
const dsl = @import("dsl");

pub const Entry = struct {
    name: []const u8,
    depth: u32 = 0,
    is_dir: bool = false,
    expanded: bool = false,
    selected: bool = false,
    last: bool = false,
    ancestors_last: []const bool = &.{},
};

pub const Options = struct {
    entries: []const Entry,
    heading: ?[]const u8 = null,
    icon_dir: []const u8 = "▸",
    icon_open: []const u8 = "▾",
    icon_file: []const u8 = "·",
    folder_color: dsl.Color,
    file_color: dsl.Color,
    selected_fg: dsl.Color,
    selected_bg: ?dsl.Color = null,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var child: u32 = 0;
    if (o.heading) |h| {
        const t = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(t, h, o.folder_color, dsl.Attr.bold);
    }

    for (o.entries) |entry| {
        const row = try g.node(.box, col, child);
        child += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        if (entry.selected) {
            if (o.selected_bg) |bg| try g.fill(row, bg);
        }

        var prefix: std.ArrayList(u8) = .empty;
        const depth: usize = entry.depth;
        for (0..depth) |d| {
            const was_last = d < entry.ancestors_last.len and entry.ancestors_last[d];
            try prefix.appendSlice(arena, if (was_last) "   " else "│  ");
        }
        if (entry.depth > 0) try prefix.appendSlice(arena, if (entry.last) "└─ " else "├─ ");

        const p = try g.node(.text, row, 0);
        try g.setFgText(p, prefix.items, o.muted);

        const icon = try g.node(.text, row, 1);
        if (entry.is_dir) {
            try g.setFgText(icon, if (entry.expanded) o.icon_open else o.icon_dir, o.folder_color);
        } else {
            try g.setFgText(icon, o.icon_file, o.muted);
        }

        const name = try g.node(.text, row, 2);
        const fg = if (entry.selected) o.selected_fg else if (entry.is_dir) o.folder_color else o.file_color;
        try g.setFgAttrText(name, entry.name, fg, if (entry.selected) dsl.Attr.bold else dsl.Attr.none);
    }
    return col;
}
