//! `autocomplete` — a slash-command dropdown, windowed so the selected item stays visible.
//!
//! Port of Queen's `components/autocomplete.tsx`. Selection is a parameter (keyboard lives
//! in the dashboard, which is not built yet).

const std = @import("std");
const dsl = @import("dsl");

pub const Option = struct { name: []const u8, label: []const u8, description: []const u8 };

pub const Options = struct {
    options: []const Option,
    selected: usize,
    max_height: usize = 10,
    border_color: dsl.Color,
    fg: dsl.Color,
    muted_fg: dsl.Color,
    /// Background (also the active row's foreground), and the active row's background.
    background: dsl.Color,
    primary: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.border(box, o.border_color, 15, .rounded);
    try g.setFlexShrink(box, 0);

    const total = o.options.len;
    const size = @min(o.max_height, @max(1, total));
    const start: usize = if (o.selected >= size) o.selected - size + 1 else 0;
    const end = @min(total, start + size);
    const visible = o.options[start..end];
    const hidden_above = start;
    const hidden_below = if (total > start + visible.len) total - start - visible.len else 0;

    var idx: u32 = 0;
    if (hidden_above > 0) {
        const row = try g.node(.box, box, idx);
        idx += 1;
        try g.setPadding(row, .horizontal, 1);
        const t = try g.node(.text, row, 0);
        try g.setFgText(t, try std.fmt.allocPrint(arena, "\u{2191} {d} more", .{hidden_above}), o.muted_fg);
    }

    if (visible.len == 0) {
        const row = try g.node(.box, box, idx);
        try g.setPadding(row, .horizontal, 1);
        const t = try g.node(.text, row, 0);
        try g.setFgText(t, "No matching items", o.muted_fg);
    } else {
        for (visible, 0..) |opt, i| {
            const absolute = start + i;
            const active = absolute == o.selected;
            const row = try g.node(.box, box, idx);
            idx += 1;
            try g.setFlexDirection(row, .row);
            try g.setPadding(row, .horizontal, 1);
            if (active) try g.fill(row, o.primary);

            const label = try g.node(.text, row, 0);
            try g.setFlexShrink(label, 0);
            try g.setFgText(label, try std.fmt.allocPrint(arena, "/{s}", .{opt.label}), if (active) o.background else o.fg);

            const desc = try g.node(.text, row, 1);
            try g.setFgText(desc, try std.fmt.allocPrint(arena, "  {s}", .{opt.description}), if (active) o.background else o.muted_fg);
        }
    }

    if (hidden_below > 0) {
        const row = try g.node(.box, box, idx);
        try g.setPadding(row, .horizontal, 1);
        const t = try g.node(.text, row, 0);
        try g.setFgText(t, try std.fmt.allocPrint(arena, "\u{2193} {d} more", .{hidden_below}), o.muted_fg);
    }
    return box;
}
