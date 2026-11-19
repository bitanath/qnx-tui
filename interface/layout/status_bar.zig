//! `status_bar` — a one-row hint bar of centred `key · purpose` chips.
//!
//! Port of Queen's `interface/status-bar.tsx`. Queen wraps the chips in even
//! `Columns` with a leading/trailing `Spacer`; here the row grows the two spacers and
//! each chip is a padded box.

const std = @import("std");
const dsl = @import("dsl");

pub const Item = struct { key: []const u8, purpose: []const u8 };

/// Queen's default shortcuts.
pub const default_items = [_]Item{
    .{ .key = "tab", .purpose = "focus" },
    .{ .key = "enter", .purpose = "select" },
    .{ .key = "esc", .purpose = "cancel" },
    .{ .key = "ctrl+t", .purpose = "actions/chat" },
    .{ .key = "ctrl+d", .purpose = "theme" },
    .{ .key = "ctrl+c", .purpose = "quit" },
};

pub const Options = struct {
    items: []const Item = &default_items,
    /// Chip background (Queen: `theme.colors.secondary`).
    secondary: dsl.Color,
    /// Chip foreground (Queen: `theme.colors.secondaryForeground`).
    secondary_fg: dsl.Color,
};

fn spacer(g: *dsl.Ui, parent: dsl.Node, index: u32) !dsl.Node {
    const s = try g.node(.box, parent, index);
    try g.setFlexGrow(s, 1);
    return s;
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setHeight(row, dsl.Dim.cells(1));
    try g.setFlexShrink(row, 0);
    try g.setMargin(row, .top, 1);

    var child: u32 = 0;
    _ = try spacer(g, row, child);
    child += 1;

    for (o.items) |item| {
        const cell = try g.node(.box, row, child);
        child += 1;
        try g.setFlexDirection(cell, .row);
        try g.setJustifyContent(cell, .center);
        try g.setFlexShrink(cell, 0);

        const chip = try g.node(.box, cell, 0);
        try g.fill(chip, o.secondary);
        try g.setPadding(chip, .horizontal, 1);
        try g.setFlexShrink(chip, 0);

        const label = try std.fmt.allocPrint(arena, " {s} {s}", .{ "\u{00b7}", item.purpose });
        const bytes = try std.fmt.allocPrint(arena, "{s}{s}", .{ item.key, label });
        const chunks = [_]dsl.StyledTextChunk{
            .{ .byte_count = @intCast(item.key.len), .foreground = o.secondary_fg, .attributes = dsl.Attr.bold },
            .{ .byte_count = @intCast(label.len), .foreground = o.secondary_fg },
        };
        const text = try g.node(.text, chip, 0);
        try g.setStyledText(text, bytes, &chunks);
    }

    _ = try spacer(g, row, child);
    return row;
}
