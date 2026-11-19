//! `commands_modal` — command reference list. Port of Queen's `interface/commands-modal.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");
const help = @import("help_modal.zig");

pub const Options = struct {
    cols: usize,
    rows: usize,
    selected: usize = 0,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    accent: dsl.Color,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !void {
    const height = @max(help.COMMANDS.len * 2 + 8, 20);
    const m = try components.modal.build(g, parent, index, arena, .{
        .title = "commands",
        .width = 64,
        .height = height,
        .cols = o.cols,
        .rows = o.rows,
        .background = o.background,
        .focus_ring = o.focus_ring,
        .primary = o.primary,
    });

    var c: u32 = 1;
    try g.setFgText(try g.node(.text, m.panel, c), "\u{2191}\u{2193} scroll \u{00b7} \u{21b5} select", o.muted);
    c += 1;

    for (help.COMMANDS, 0..) |e, i| {
        const row = try g.node(.box, m.panel, c);
        c += 1;
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 1);
        try g.setFlexShrink(row, 0);
        if (i == o.selected) try g.fill(row, o.primary);
        const fg = if (i == o.selected) o.background else o.accent;
        const desc_fg = if (i == o.selected) o.background else o.muted;
        try g.setFgText(try g.node(.text, row, 0), e.label, fg);
        try g.setFgText(try g.node(.text, row, 1), e.text, desc_fg);
    }
}
