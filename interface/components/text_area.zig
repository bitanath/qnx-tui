const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    value: []const u8 = "",
    placeholder: []const u8 = "Write a message…",
    label: ?[]const u8 = null,
    rows: u32 = 4,
    width: ?u32 = null,
    focused: bool = true,
    show_line_numbers: bool = false,
    label_fg: dsl.Color,
    fg: dsl.Color,
    placeholder_fg: dsl.Color,
    muted_fg: dsl.Color,
    bg: ?dsl.Color = null,
    border: ?dsl.Color = null,
};

// MARK: - Multi-line text area for long AI prompts. State-driven and clipped to `rows` lines (the last line shows a cursor when focused).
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

    const box = try g.node(.box, col, c);
    try g.setFlexDirection(box, .column);
    if (o.width) |w| try g.setWidth(box, dsl.Dim.cells(@floatFromInt(w)));
    if (o.bg) |bg| try g.fill(box, bg);
    if (o.border) |b| try g.border(box, b, 15, .rounded);
    try g.setPadding(box, .horizontal, 1);

    if (o.value.len == 0) {
        const ph = try g.node(.text, box, 0);
        if (o.focused) {
            const composed = try std.fmt.allocPrint(arena, "{s}▏", .{o.placeholder});
            try g.setFgAttrText(ph, composed, o.placeholder_fg, dsl.Attr.dim);
        } else {
            try g.setFgText(ph, o.placeholder, o.placeholder_fg);
        }
        return col;
    }

    var it = std.mem.splitScalar(u8, o.value, '\n');
    var line_no: u32 = 0;
    var idx: u32 = 0;
    while (it.next()) |line| : (line_no += 1) {
        if (line_no >= o.rows) break;
        const row = try g.node(.box, box, idx);
        idx += 1;
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);
        if (o.show_line_numbers) {
            const n = try g.node(.text, row, 0);
            try g.setFgText(n, try std.fmt.allocPrint(arena, "{d:>3} ", .{line_no + 1}), o.muted_fg);
            const t = try g.node(.text, row, 1);
            try g.setFgText(t, line, o.fg);
        } else {
            const t = try g.node(.text, row, 0);
            try g.setFgText(t, line, o.fg);
        }
    }
    return col;
}
