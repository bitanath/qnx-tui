const std = @import("std");
const dsl = @import("dsl");

pub const Options = struct {
    value: f64 = 0,
    max: f64 = 100,
    width: u32 = 24,
    label: ?[]const u8 = null,
    show_percent: bool = true,
    show_value: bool = false,
    show_brackets: bool = true,
    indeterminate: bool = false, //TODO Optional indeterminate state ("working…").
    frame: usize = 0,
    fill: dsl.Color,
    track: dsl.Color,
    label_fg: dsl.Color,
    muted_fg: dsl.Color,
};

pub const LiveNodes = struct {
    row: dsl.Node,
    bar: dsl.Node,
    spinner: ?dsl.Node,
};

const SPIN = [_][]const u8{ "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" };

fn ratio(o: Options) f64 {
    if (o.max <= 0) return 0;
    return @max(0.0, @min(1.0, o.value / o.max));
}

fn bar(arena: std.mem.Allocator, o: Options, r: f64) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    const w: usize = o.width;
    if (o.indeterminate) {
        const pos: usize = o.frame % w;
        for (0..w) |i| {
            if (i == pos) try out.appendSlice(arena, "\u{2588}") else try out.appendSlice(arena, "\u{2591}");
        }
        return out.toOwnedSlice(arena);
    }
    const filled: usize = @intFromFloat(@round(r * @as(f64, @floatFromInt(w))));
    const f = @min(filled, w);
    for (0..f) |_| try out.appendSlice(arena, "\u{2588}");
    for (0..(w - f)) |_| try out.appendSlice(arena, "\u{2591}");
    return out.toOwnedSlice(arena);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    return (try buildLive(g, parent, index, arena, o)).row;
}

//TODO Build a progress bar whose frame can be advanced on subsequent UI frames
pub fn buildLive(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !LiveNodes {
    const row = try g.node(.box, parent, index);
    try g.setFlexDirection(row, .row);
    try g.setGap(row, .all, 1);
    try g.setFlexShrink(row, 0);

    var c: u32 = 0;
    if (o.label) |l| {
        const t = try g.node(.text, row, c);
        c += 1;
        try g.setFgText(t, l, o.label_fg);
    }

    const r = ratio(o);
    if (o.show_brackets) {
        const lb = try g.node(.text, row, c);
        c += 1;
        try g.setFgText(lb, "[", o.muted_fg);
    }
    const bar_node = try g.node(.text, row, c);
    c += 1;
    try g.setFgText(bar_node, try bar(arena, o, r), o.fill);
    if (o.show_brackets) {
        const rb = try g.node(.text, row, c);
        c += 1;
        try g.setFgText(rb, "]", o.muted_fg);
    }

    var spinner: ?dsl.Node = null;
    if (o.indeterminate) {
        const sp = try g.node(.text, row, c);
        try g.setFgText(sp, SPIN[o.frame % SPIN.len], o.fill);
        spinner = sp;
    } else if (o.show_percent) {
        const pct = try g.node(.text, row, c);
        c += 1;
        try g.setFgText(pct, try std.fmt.allocPrint(arena, "{d:>3}%", .{@as(i64, @intFromFloat(@round(r * 100)))}), o.muted_fg);
    }
    if (o.show_value and !o.indeterminate) {
        const v = try g.node(.text, row, c);
        try g.setFgText(v, try std.fmt.allocPrint(arena, "{d}/{d}", .{ @as(i64, @intFromFloat(o.value)), @as(i64, @intFromFloat(o.max)) }), o.muted_fg);
    }
    return .{ .row = row, .bar = bar_node, .spinner = spinner };
}

pub fn updateLive(g: *dsl.Ui, arena: std.mem.Allocator, nodes: LiveNodes, o: Options) !void {
    try g.setFgText(nodes.bar, try bar(arena, o, ratio(o)), o.fill);
    if (nodes.spinner) |spinner| try g.setFgText(spinner, SPIN[o.frame % SPIN.len], o.fill);
}
