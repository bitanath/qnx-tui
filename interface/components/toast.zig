//! `toast` — a transient notice with a countdown bar.
//!
//! Port of Queen's `components/toast.tsx`. The countdown timer is not driven here (no event
//! loop yet); the caller passes the remaining time, so the render is deterministic.

const std = @import("std");
const dsl = @import("dsl");

pub const Variant = enum { success, @"error", warning, info };

fn iconFor(v: Variant) []const u8 {
    return switch (v) {
        .@"error" => "✗",
        .info => "ℹ",
        .success => "✓",
        .warning => "⚠",
    };
}

pub const bar_width: usize = 20;

pub const Options = struct {
    message: []const u8,
    variant: Variant = .info,
    /// Variant colour (Queen: success/error/warning/info).
    color: dsl.Color,
    fg: dsl.Color,
    /// Queen uses `theme.colors.muted` for the remaining-seconds text.
    muted_fg: dsl.Color,
    bg: dsl.Color,
    icon: ?[]const u8 = null,
    /// Milliseconds left before dismissal (Queen counts down from `duration`).
    remaining_ms: u64 = 3000,
    duration_ms: u64 = 3000,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.border(box, o.color, 15, .rounded);
    try g.fill(box, o.bg);
    try g.setPadding(box, .horizontal, 1);
    try g.setPadding(box, .vertical, 1);

    const top = try g.node(.box, box, 0);
    try g.setFlexDirection(top, .row);
    try g.setGap(top, .all, 1);
    const ic = try g.node(.text, top, 0);
    try g.setFgAttrText(ic, o.icon orelse iconFor(o.variant), o.color, dsl.Attr.bold);
    const msg = try g.node(.text, top, 1);
    try g.setFgText(msg, o.message, o.fg);

    const bottom = try g.node(.box, box, 1);
    try g.setFlexDirection(bottom, .row);
    try g.setGap(bottom, .all, 1);

    const progress: f64 = if (o.duration_ms == 0)
        0.0
    else
        @min(1.0, @as(f64, @floatFromInt(o.remaining_ms)) / @as(f64, @floatFromInt(o.duration_ms)));
    const filled_f = @round(progress * @as(f64, @floatFromInt(bar_width)));
    const filled: usize = @intFromFloat(@max(0.0, @min(@as(f64, @floatFromInt(bar_width)), filled_f)));

    var bar: std.ArrayList(u8) = .empty;
    for (0..filled) |_| try bar.appendSlice(arena, "\u{2588}"); // █
    for (0..(bar_width - filled)) |_| try bar.appendSlice(arena, "\u{2591}"); // ░
    const bar_text = try g.node(.text, bottom, 0);
    try g.setFgText(bar_text, bar.items, o.color);

    const secs = try std.fmt.allocPrint(arena, "{d:.1}s", .{@as(f64, @floatFromInt(o.remaining_ms)) / 1000.0});
    const secs_text = try g.node(.text, bottom, 1);
    try g.setFgText(secs_text, secs, o.muted_fg);

    return box;
}
