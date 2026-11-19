//! `banner` — an accented single-line notice with an optional title.
//!
//! Port of Queen's `components/banner.tsx`. `dismissible` renders Queen's "press Esc to
//! dismiss" hint; the Esc handling itself belongs to the (unbuilt) event loop.

const std = @import("std");
const dsl = @import("dsl");

pub const Variant = enum { info, warning, @"error", success, neutral };

fn iconFor(v: Variant) []const u8 {
    return switch (v) {
        .@"error" => "✗",
        .info => "ℹ",
        .neutral => "·",
        .success => "✓",
        .warning => "⚠",
    };
}

pub const Options = struct {
    variant: Variant = .info,
    /// Variant colour (Queen: success/error/warning/muted/info).
    color: dsl.Color,
    muted_fg: dsl.Color,
    /// The body text (Queen's `children`).
    text: []const u8,
    icon: ?[]const u8 = null,
    title: ?[]const u8 = null,
    dismissible: bool = false,
    accent_char: []const u8 = "┃",
    gap: u32 = 1,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, options: Options) !dsl.Node {
    const outer = try g.node(.box, parent, index);
    try g.setFlexDirection(outer, .column);
    try g.setFlexShrink(outer, 0);

    const row = try g.node(.box, outer, 0);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, @floatFromInt(options.gap));

    const accent = try g.node(.text, row, 0);
    try g.setFgText(accent, options.accent_char, options.color);

    const body = try g.node(.box, row, 1);
    try g.setFlexDirection(body, .column);

    const line = try g.node(.box, body, 0);
    try g.setFlexDirection(line, .row);
    try g.setGap(line, .all, 1);

    const icon = try g.node(.text, line, 0);
    try g.setFgText(icon, options.icon orelse iconFor(options.variant), options.color);

    var child: u32 = 1;
    if (options.title) |t| {
        const title = try g.node(.text, line, child);
        child += 1;
        const composed = try std.fmt.allocPrint(arena, "{s}:", .{t});
        try g.setFgAttrText(title, composed, options.color, dsl.Attr.bold);
    }

    const text = try g.node(.text, line, child);
    try g.setFlexShrink(text, 0);
    try g.setFgText(text, options.text, options.color);

    if (options.dismissible) {
        const hint = try g.node(.text, body, 1);
        try g.setFgText(hint, "press Esc to dismiss", options.muted_fg);
    }
    return outer;
}
