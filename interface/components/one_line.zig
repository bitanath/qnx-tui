const std = @import("std");
const dsl = @import("dsl");
const stream = @import("streaming_status");

pub const Options = struct {
    text: []const u8,
    width: usize,
    fg: ?dsl.Color = null,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, options: Options) !dsl.Node {
    const clipped = try stream.tailClip(arena, options.text, options.width);
    const h = try g.node(.text, parent, index);
    try g.setFlexShrink(h, 0);
    if (options.fg) |c| {
        try g.setFgText(h, clipped, c);
    } else {
        try g.setText(h, clipped);
    }
    return h;
}
