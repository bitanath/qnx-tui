const std = @import("std");
const dsl = @import("dsl");

pub const Role = enum { user, assistant, system, tool };

pub const Options = struct {
    role: Role = .user,
    content: []const u8,
    name: ?[]const u8 = null,
    timestamp: ?[]const u8 = null,
    streaming: bool = false,
    collapsed: bool = false,
    border: ?dsl.Color = null,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
    user_color: dsl.Color,
    assistant_color: dsl.Color,
};

fn roleLabel(r: Role) []const u8 {
    return switch (r) {
        .user => "You",
        .assistant => "Assistant",
        .system => "System",
        .tool => "Tool",
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.setFlexShrink(box, 0);
    if (o.border) |b| try g.border(box, b, 15, .rounded);

    const role_color = switch (o.role) {
        .user => o.user_color,
        .assistant => o.assistant_color,
        else => o.muted,
    };

    const header = try g.node(.box, box, 0);
    try g.setFlexDirection(header, .row);
    try g.setGap(header, .all, 1);
    try g.setFlexShrink(header, 0);

    const caret = try g.node(.text, header, 0);
    const glyph = switch (o.role) {
        .user => "❯",
        .assistant => "◆",
        .system => "ℹ",
        .tool => "⚙",
    };
    try g.setFgAttrText(caret, glyph, role_color, dsl.Attr.bold);

    const label = try g.node(.text, header, 1);
    try g.setFgAttrText(label, o.name orelse roleLabel(o.role), role_color, dsl.Attr.bold);

    if (o.timestamp) |ts| {
        const t = try g.node(.text, header, 2);
        try g.setFgText(t, ts, o.muted);
    }
    if (o.streaming) {
        const s = try g.node(.text, header, 3);
        try g.setFgText(s, "● streaming", o.primary);
    }

    if (!o.collapsed) {
        const body = try g.node(.box, box, 1);
        try g.setFlexDirection(body, .column);
        try g.setPadding(body, .left, 2);
        const content = try g.node(.text, body, 0);
        try g.setFgText(content, o.content, o.foreground);
        if (o.streaming) {
            const cur = try g.node(.text, body, 1);
            try g.setFgAttrText(cur, "▏", o.primary, dsl.Attr.bold);
        }
        _ = arena;
    }
    return box;
}
