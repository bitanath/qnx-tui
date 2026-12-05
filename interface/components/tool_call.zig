const std = @import("std");
const dsl = @import("dsl");

pub const Status = enum { pending, running, success, @"error" };
pub const Arg = struct { key: []const u8, value: []const u8 };

pub const Options = struct {
    name: []const u8,
    status: Status = .success,
    args: []const Arg = &.{},
    result: ?[]const u8 = null,
    elapsed_ms: ?u64 = null,
    foreground: dsl.Color,
    muted: dsl.Color,
    primary: dsl.Color,
    success: dsl.Color,
    error_fg: dsl.Color,
};

fn statusGlyph(s: Status) []const u8 {
    return switch (s) {
        .pending => "○",
        .running => "◐",
        .success => "✔",
        .@"error" => "✘",
    };
}

fn statusColor(o: Options, s: Status) dsl.Color {
    return switch (s) {
        .pending => o.muted,
        .running => o.primary,
        .success => o.success,
        .@"error" => o.error_fg,
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    const head = try g.node(.box, col, 0);
    try g.setFlexDirection(head, .row);
    try g.setGap(head, .all, 1);
    try g.setFlexShrink(head, 0);

    const st = try g.node(.text, head, 0);
    try g.setFgAttrText(st, statusGlyph(o.status), statusColor(o, o.status), dsl.Attr.bold);
    const name = try g.node(.text, head, 1);
    try g.setFgAttrText(name, o.name, o.primary, dsl.Attr.bold);
    if (o.elapsed_ms) |ms| {
        const e = try g.node(.text, head, 2);
        try g.setFgText(e, try std.fmt.allocPrint(arena, "({d}ms)", .{ms}), o.muted);
    }

    if (o.args.len > 0) {
        const args_row = try g.node(.box, col, 1);
        try g.setFlexDirection(args_row, .row);
        try g.setGap(args_row, .all, 1);
        try g.setPadding(args_row, .left, 2);
        try g.setFlexShrink(args_row, 0);
        for (o.args, 0..) |a, i| {
            const t = try g.node(.text, args_row, @intCast(i));
            try g.setFgText(t, try std.fmt.allocPrint(arena, "{s}={s}", .{ a.key, a.value }), o.muted);
        }
    }

    if (o.result) |res| {
        const result = try g.node(.box, col, @intFromBool(o.args.len > 0) + 1);
        try g.setFlexDirection(result, .row);
        try g.setPadding(result, .left, 2);
        try g.setFlexShrink(result, 0);
        const t = try g.node(.text, result, 0);
        try g.setFgText(t, res, o.muted);
    }
    return col;
}
