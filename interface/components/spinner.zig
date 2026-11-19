//! `spinner` — a small indeterminate spinner plus an optional label.
//!
//! Port of Queen's `components/spinner.tsx`. Queen ticks on a timer; the substrate has no
//! timer yet, so the frame is a parameter (deterministic render tests). The spinner is
//! dimmed when no explicit colour is given, exactly as Queen does.

const std = @import("std");
const dsl = @import("dsl");

pub const Type = enum { dots, earth };

const dots_frames = [_][]const u8{ "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" };
const earth_frames = [_][]const u8{ "🌍 ", "🌎 ", "🌏 " };

pub fn frames(t: Type) []const []const u8 {
    return if (t == .dots) &dots_frames else &earth_frames;
}

/// Queen's tick interval, for whoever drives the frame index.
pub fn intervalMs(t: Type) u32 {
    return if (t == .dots) 80 else 180;
}

pub fn glyph(t: Type, frame: usize) []const u8 {
    const f = frames(t);
    return f[frame % f.len];
}

pub const Options = struct {
    type: Type = .dots,
    /// Which animation frame to draw (Queen: `frame % frames.len`).
    frame: usize = 0,
    label: ?[]const u8 = null,
    /// Explicit run colour; when null the run is dimmed with `default_color`.
    color: ?dsl.Color = null,
    default_color: dsl.Color,
};

/// `glyph` or `glyph label`. Caller owns the result.
pub fn compose(allocator: std.mem.Allocator, t: Type, frame: usize, label: ?[]const u8) ![]u8 {
    const g = glyph(t, frame);
    if (label) |l| return std.fmt.allocPrint(allocator, "{s} {s}", .{ g, l });
    return allocator.dupe(u8, g);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, options: Options) !dsl.Node {
    const h = try g.node(.text, parent, index);
    try g.setFlexShrink(h, 0);
    const bytes = try compose(arena, options.type, options.frame, options.label);
    const fg = options.color orelse options.default_color;
    const attributes: u32 = if (options.color == null) dsl.Attr.dim else dsl.Attr.none;
    try g.setFgAttrText(h, bytes, fg, attributes);
    return h;
}
