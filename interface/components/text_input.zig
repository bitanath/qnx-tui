const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    value: []const u8 = "",
    placeholder: []const u8 = "",
    prompt: []const u8 = "❯ ",
    label: ?[]const u8 = null,
    focused: bool = true,
    cursor: ?usize = null,
    width: ?u32 = null,
    label_fg: dsl.Color,
    fg: dsl.Color,
    placeholder_fg: dsl.Color,
    prompt_fg: dsl.Color,
    cursor_fg: dsl.Color,
    bg: ?dsl.Color = null,
    border: ?dsl.Color = null,
};

// MARK: - Single-line text input for AI prompting with an opencode like UI idk if this will be used ever
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var c: u32 = 0;
    if (o.label) |l| {
        const h = try g.node(.text, col, c);
        c += 1;
        try g.setFgText(h, l, o.label_fg);
    }

    const row = try g.node(.box, col, c);
    try g.setFlexDirection(row, .row);
    try g.setFlexShrink(row, 0);
    try g.setGap(row, .all, 1);
    if (o.width) |w| try g.setWidth(row, dsl.Dim.cells(@floatFromInt(w)));
    if (o.bg) |bg| try g.fill(row, bg);
    if (o.border) |b| try g.border(row, b, 15, .rounded);
    try g.setPadding(row, .horizontal, 1);

    const prompt = try g.node(.text, row, 0);
    try g.setFgText(prompt, o.prompt, o.prompt_fg);

    if (o.value.len == 0) {
        const ph = try g.node(.text, row, 1);
        const shown = try std.fmt.allocPrint(arena, "{s}", .{o.placeholder});
        if (o.focused) {
            try g.setFgAttrText(ph, shown, o.placeholder_fg, dsl.Attr.dim);
        } else {
            try g.setFgText(ph, shown, o.placeholder_fg);
        }
        return col;
    }

    if (o.focused and o.cursor != null and o.cursor.? <= o.value.len) {
        const at = o.cursor.?;
        const before = o.value[0..@min(at, o.value.len)];
        const cur: []const u8 = if (at < o.value.len) o.value[at .. at + 1] else " ";
        const after = if (at < o.value.len) o.value[at + 1 ..] else "";
        const b = try g.node(.text, row, 1);
        try g.setFgText(b, before, o.fg);
        const cu = try g.node(.text, row, 2);
        try g.setFgAttrText(cu, cur, o.cursor_fg, dsl.Attr.bold);
        if (after.len > 0) {
            const a = try g.node(.text, row, 3);
            try g.setFgText(a, after, o.fg);
        }
    } else {
        const v = try g.node(.text, row, 1);
        try g.setFgText(v, o.value, o.fg);
    }
    return col;
}
