//! `bee_splash` — the launch splash: a centered bee mark, spinner and status line.
//!
//! Queen's `components/bee-splash.tsx` is a 384-line animated software rasteriser (160px
//! bee art with wings and blinking). This is the simplified port: the same composition
//! (spinner + one-line status under a bee mark) without the animated rasteriser.

const std = @import("std");
const dsl = @import("dsl");
const spinner = @import("spinner.zig");
const one_line = @import("one_line.zig");

pub const Options = struct {
    status: []const u8,
    frame: usize = 0,
    width: usize = 40,
    primary: dsl.Color,
    muted: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setJustifyContent(col, .center);
    try g.setAlignItems(col, .center);
    try g.setFlexGrow(col, 1);

    const mark = try g.node(.text, col, 0);
    try g.setFgAttrText(mark, "\u{1F41D} queen", o.primary, dsl.Attr.bold);

    _ = try spinner.build(g, col, 1, arena, .{
        .frame = o.frame,
        .label = "starting",
        .default_color = o.muted,
    });

    _ = try one_line.build(g, col, 2, arena, .{ .text = o.status, .width = o.width, .fg = o.muted });
    return col;
}
