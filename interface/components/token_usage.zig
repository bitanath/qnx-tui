const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    prompt_tokens: u64 = 0,
    completion_tokens: u64 = 0,
    total_tokens: ?u64 = null,
    cost_usd: ?f64 = null,
    context_used: ?u64 = null, //TODO Optional context-window meter: used / max.
    context_max: ?u64 = null,
    meter_width: u32 = 16,
    show_meter: bool = false,
    prompt_fg: dsl.Color,
    completion_fg: dsl.Color,
    muted: dsl.Color,
    primary: dsl.Color,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 2);
    try g.setFlexShrink(row, 0);

    const p = try g.node(.text, row, 0);
    try g.setFgText(p, try std.fmt.allocPrint(arena, "↑{d}", .{o.prompt_tokens}), o.prompt_fg);

    const c = try g.node(.text, row, 1);
    try g.setFgText(c, try std.fmt.allocPrint(arena, "↓{d}", .{o.completion_tokens}), o.completion_fg);

    var next: u32 = 2;
    const total = o.total_tokens orelse (o.prompt_tokens + o.completion_tokens);
    const t = try g.node(.text, row, next);
    next += 1;
    try g.setFgText(t, try std.fmt.allocPrint(arena, "Σ{d}", .{total}), o.muted);

    if (o.cost_usd) |cost| {
        const cost_t = try g.node(.text, row, next);
        next += 1;
        try g.setFgText(cost_t, try std.fmt.allocPrint(arena, "${d:.4}", .{cost}), o.muted);
    }

    if (o.show_meter and o.context_used != null and o.context_max != null and o.context_max.? > 0) {
        const ratio = @min(1.0, @as(f64, @floatFromInt(o.context_used.?)) / @as(f64, @floatFromInt(o.context_max.?)));
        const w: usize = o.meter_width;
        const filled: usize = @intFromFloat(@round(ratio * @as(f64, @floatFromInt(w))));
        var bar: std.ArrayList(u8) = .empty;
        for (0..@min(filled, w)) |_| try bar.appendSlice(arena, "\u{2588}");
        for (0..(w - @min(filled, w))) |_| try bar.appendSlice(arena, "\u{2591}");
        const m = try g.node(.text, row, next);
        next += 1;
        try g.setFgText(m, try std.fmt.allocPrint(arena, "[{s}] {d}%", .{ bar.items, @as(i64, @intFromFloat(@round(ratio * 100))) }), o.primary);
    }
    return row;
}
