const std = @import("std");
const dsl = @import("dsl");

pub const Type = enum { dots, earth };

const dots_frames = [_][]const u8{ "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" };
const earth_frames = [_][]const u8{ "🌍 ", "🌎 ", "🌏 " };

pub fn frames(t: Type) []const []const u8 {
    return if (t == .dots) &dots_frames else &earth_frames;
}

pub fn intervalMs(t: Type) u32 {
    return if (t == .dots) 80 else 180;
}

pub fn glyph(t: Type, frame: usize) []const u8 {
    const f = frames(t);
    return f[frame % f.len];
}

pub const Options = struct {
    type: Type = .dots,
    frame: usize = 0,
    label: ?[]const u8 = null,
    color: ?dsl.Color = null,
    default_color: dsl.Color,
};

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
