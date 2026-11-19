//! `alert` — a bordered notice with an icon, title and message.
//!
//! Port of Queen's `components/alert.tsx`. The variant colour is resolved by the caller
//! (from the theme), so this stays theme-agnostic like the other components.

const dsl = @import("dsl");

pub const Variant = enum { success, @"error", warning, info };

fn iconFor(v: Variant) []const u8 {
    return switch (v) {
        .success => "✓",
        .@"error" => "✗",
        .warning => "⚠",
        .info => "ℹ",
    };
}

pub const Options = struct {
    variant: Variant = .info,
    /// Variant colour (Queen: `theme.colors.success` / `.error` / `.warning` / `.info`).
    color: dsl.Color,
    muted_fg: dsl.Color,
    body_fg: dsl.Color,
    title: ?[]const u8 = null,
    message: ?[]const u8 = null,
    appendix: ?[]const u8 = null,
    /// Overrides the variant's default icon.
    icon: ?[]const u8 = null,
    bordered: bool = true,
    border_style: dsl.BorderStyle = .rounded,
    padding_x: u32 = 1,
    padding_y: u32 = 0,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, options: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    if (options.padding_y != 0) try g.setPadding(box, .vertical, @floatFromInt(options.padding_y));
    if (options.padding_x != 0) try g.setPadding(box, .horizontal, @floatFromInt(options.padding_x));
    if (options.bordered) try g.border(box, options.color, 15, options.border_style);

    // header row: bold icon, optional bold title
    const row = try g.node(.box, box, 0);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 1);
    try g.setFlexShrink(row, 0);

    const icon = try g.node(.text, row, 0);
    try g.setFgAttrText(icon, options.icon orelse iconFor(options.variant), options.color, dsl.Attr.bold);

    if (options.title) |t| {
        const title = try g.node(.text, row, 1);
        try g.setFgAttrText(title, t, options.color, dsl.Attr.bold);
    }

    var child: u32 = 1;
    if (options.message) |m| {
        const msg = try g.node(.text, box, child);
        child += 1;
        try g.setFlexShrink(msg, 0);
        try g.setFgText(msg, m, options.body_fg);
    }
    if (options.appendix) |a| {
        const app = try g.node(.text, box, child);
        try g.setFlexShrink(app, 0);
        try g.setFgText(app, a, options.muted_fg);
    }
    return box;
}
