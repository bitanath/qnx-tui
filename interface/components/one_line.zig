//! `one_line` — single-line, tail-clipped text.
//!
//! Port of Queen's `components/one-line.tsx` (`TailLine`). Use anywhere a dynamic
//! thinking/status string is rendered so it cannot wrap and push a sibling out of a
//! fixed-height box. Clipping is `stream_status.tailClip`.

const std = @import("std");
const dsl = @import("dsl");
const stream = @import("stream_status");

pub const Options = struct {
    text: []const u8,
    /// Width budget in cells (Queen measures in JS code units; `tailClip` matches).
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
