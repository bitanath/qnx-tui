//! `theme_modal` — theme picker. Port of Queen's `interface/theme-modal.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");
const theme = @import("theme");

const DESCRIPTIONS = [_]struct { name: []const u8, desc: []const u8 }{
    .{ .name = "default", .desc = "dark · warm orange + purple" },
    .{ .name = "purple", .desc = "dark · violet + gray" },
    .{ .name = "gruvbox", .desc = "dark · retro warm" },
    .{ .name = "nord", .desc = "dark · arctic blue" },
    .{ .name = "catppuccin", .desc = "dark · pastel mauve" },
    .{ .name = "tokyo-night", .desc = "dark · neon blue" },
};

fn descFor(name: []const u8) []const u8 {
    for (DESCRIPTIONS) |d| if (std.mem.eql(u8, d.name, name)) return d.desc;
    return "";
}

pub const Options = struct {
    cols: usize,
    rows: usize,
    selected: usize,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !void {
    const n = theme.themes.len;
    const height = @max(n * 2 + 12, 20);
    const m = try components.modal.build(g, parent, index, arena, .{
        .title = "theme",
        .width = 56,
        .height = height,
        .cols = o.cols,
        .rows = o.rows,
        .background = o.background,
        .focus_ring = o.focus_ring,
        .primary = o.primary,
    });

    var c: u32 = 1;
    try g.setFgText(try g.node(.text, m.panel, c), "Arrows preview \u{00b7} enter saves \u{00b7} esc cancels", o.muted);
    c += 1;

    for (theme.themes, 0..) |t, i| {
        const row = try g.node(.box, m.panel, c);
        c += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);
        if (i == o.selected) try g.fill(row, o.primary);
        const pc = t.colors.primary;
        const fg = if (i == o.selected) o.background else dsl.rgb(pc.r, pc.g, pc.b, 255);
        const dfg = if (i == o.selected) o.background else o.muted;
        try g.setFgText(try g.node(.text, row, 0), t.name, fg);
        try g.setFgText(try g.node(.text, row, 1), descFor(t.name), dfg);
    }
}
