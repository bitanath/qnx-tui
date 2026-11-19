//! `tool_approval` — the "Tool Approval Required" dialog.
//!
//! Port of Queen's `components/tool-approval.tsx`. The y/n/a key handling belongs to the
//! (unbuilt) event loop; the countdown is a parameter.

const std = @import("std");
const dsl = @import("dsl");

pub const Risk = enum { low, medium, high };

pub const Arg = struct { key: []const u8, value: []const u8 };

pub const Options = struct {
    name: []const u8,
    description: ?[]const u8 = null,
    args: []const Arg = &.{},
    risk: Risk = .low,
    /// Seconds until auto-deny; null hides the hint.
    remaining: ?u64 = null,
    always_allow: bool = false,
    foreground: dsl.Color,
    muted: dsl.Color,
    primary: dsl.Color,
    accent: dsl.Color,
    success: dsl.Color,
    error_fg: dsl.Color,
    warning: dsl.Color,
};

fn riskColor(o: Options) dsl.Color {
    return switch (o.risk) {
        .low => o.success,
        .medium => o.warning,
        .high => o.error_fg,
    };
}

fn riskLabel(r: Risk) []const u8 {
    return switch (r) {
        .low => "LOW",
        .medium => "MEDIUM",
        .high => "HIGH",
    };
}

fn bold(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !void {
    const h = try g.node(.text, parent, index);
    try g.setFgAttrText(h, bytes, fg, dsl.Attr.bold);
}

fn plain(g: *dsl.Ui, parent: dsl.Node, index: u32, bytes: []const u8, fg: dsl.Color) !void {
    const h = try g.node(.text, parent, index);
    try g.setFgText(h, bytes, fg);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.border(box, riskColor(o), 15, .rounded);
    try g.setPadding(box, .horizontal, 1);

    // header row
    {
        const row = try g.node(.box, box, 0);
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 2);
        try bold(g, row, 0, "Tool Approval Required", o.foreground);
        try bold(g, row, 1, try std.fmt.allocPrint(arena, "[{s} RISK]", .{riskLabel(o.risk)}), riskColor(o));
        if (o.remaining) |r| {
            if (r > 0) try plain(g, row, 2, try std.fmt.allocPrint(arena, "Auto-deny in {d}s", .{r}), o.warning);
        }
    }

    // tool / description
    {
        const col = try g.node(.box, box, 1);
        try g.setFlexDirection(col, .column);
        try g.setMargin(col, .top, 1);
        {
            const row = try g.node(.box, col, 0);
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);
            try plain(g, row, 0, "Tool:", o.muted);
            try bold(g, row, 1, o.name, o.primary);
        }
        if (o.description) |d| {
            const row = try g.node(.box, col, 1);
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);
            try plain(g, row, 0, "Description:", o.muted);
            try plain(g, row, 1, d, o.muted);
        }
    }

    // arguments
    if (o.args.len > 0) {
        const col = try g.node(.box, box, 2);
        try g.setFlexDirection(col, .column);
        try g.setMargin(col, .top, 1);
        try plain(g, col, 0, "Arguments:", o.muted);
        for (o.args, 0..) |a, i| {
            const row = try g.node(.box, col, @intCast(i + 1));
            try g.setFlexDirection(row, .row);
            try g.setGap(row, .all, 1);
            try g.setPadding(row, .left, 2);
            try plain(g, row, 0, try std.fmt.allocPrint(arena, "{s}:", .{a.key}), o.accent);
            try plain(g, row, 1, a.value, o.muted);
        }
    }

    // actions
    {
        const row = try g.node(.box, box, 3);
        try g.setFlexDirection(row, .row);
        try g.setGap(row, .all, 2);
        try g.setMargin(row, .top, 1);
        try bold(g, row, 0, "[y] Approve", o.success);
        try bold(g, row, 1, "[n] Deny", o.error_fg);
        if (o.always_allow) try bold(g, row, 2, "[a] Always Allow", o.warning);
    }
    return box;
}
