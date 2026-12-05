const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    height: u32 = 10,
    width: ?u32 = null,
    grow: bool = false,
    border: ?dsl.Color = null,
    /// Visual scrollbar state (0..total).
    offset: u32 = 0,
    total: u32 = 0,
    thumb: ?dsl.Color = null,
    track: ?dsl.Color = null,
};

//MARK: - Deterministic viewport: a fixed-height bordered box that clips its children with an optional rendered scrollbar thumb on the right edge
pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    _ = arena;
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);

    const viewport = try g.node(.box, row, 0);
    try g.setFlexDirection(viewport, .column);
    try g.setHeight(viewport, dsl.Dim.cells(@floatFromInt(o.height)));
    if (o.width) |w| try g.setWidth(viewport, dsl.Dim.cells(@floatFromInt(w)));
    if (o.grow) try g.setFlexGrow(viewport, 1);
    try g.style(viewport, 0, 8, 0, 0, 2, 0); // overflow: scroll
    if (o.border) |c| try g.border(viewport, c, 15, .single);

    if (o.total > o.height and o.thumb != null) {
        const track_fg = o.track orelse o.thumb.?;
        const visible: f64 = @floatFromInt(o.height);
        const total: f64 = @floatFromInt(o.total);
        const thumb_h: usize = @intFromFloat(@max(1.0, @round((visible / total) * visible)));
        const max_offset: usize = @as(usize, o.total) - @as(usize, o.height);
        const start: usize = if (max_offset == 0) 0 else @intFromFloat(@round((@as(f64, @floatFromInt(o.offset)) / @as(f64, @floatFromInt(max_offset))) * @as(f64, @floatFromInt(@as(usize, o.height) -| thumb_h))));
        const bar = try g.node(.box, row, 1);
        try g.setFlexDirection(bar, .column);
        try g.setFlexShrink(bar, 0);
        for (0..o.height) |r| {
            const t = try g.node(.text, bar, @intCast(r));
            const in_thumb = r >= start and r < start + thumb_h;
            try g.setFgText(t, if (in_thumb) "\u{2588}" else "\u{2502}", if (in_thumb) o.thumb.? else track_fg);
        }
    }
    return viewport;
}
