//! `card` — the OpenTUI half of Queen's `buildCard`.
//!
//! `scrollback_card.zig` produces the *plain-text* card (character-compatible with Queen's
//! TypeScript). This produces the same card as real scene nodes: a bordered panel with a
//! title, and a body per `CardSpec` section — text, key/value rows, meters and table
//! blocks (via `scrollback_card.formatTable`, so the two renderings cannot drift).

const std = @import("std");
const dsl = @import("dsl");
const spec = @import("spec");

pub const Options = struct {
    title: []const u8,
    subtitle: ?[]const u8 = null,
    footer: ?[]const u8 = null,
    border: dsl.Color,
    title_fg: dsl.Color,
    body_fg: dsl.Color,
    muted_fg: dsl.Color,
    /// Rounded by default, matching the theme's `Border.style`.
    style: dsl.BorderStyle = .rounded,
    padding: u32 = 1,
    gap: u32 = 1,
    /// Width used to draw meters; 0 keeps the default.
    meter_width: usize = spec.bar_width_default,
};

/// A card built from the same `CardSpec` the plain-text card takes.
pub fn build(
    g: *dsl.Ui,
    arena: std.mem.Allocator,
    parent: dsl.Node,
    index: u32,
    options: Options,
    card: spec.CardSpec,
) !dsl.Node {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .column);
    try g.setPadding(box, .all, @floatFromInt(options.padding));
    try g.setGap(box, .all, @floatFromInt(options.gap));
    try g.setFlexShrink(box, 0);
    try g.border(box, options.border, 15, options.style);

    var child: u32 = 0;

    // Title (and optional subtitle), left-aligned on one row.
    {
        const title_row = try g.node(.box, box, child);
        child += 1;
        try g.setFlexDirection(title_row, .row);
        try g.setFlexShrink(title_row, 0);

        const title = try g.node(.text, title_row, 0);
        try g.setFgText(title, options.title, options.title_fg);

        if (options.subtitle orelse card.subtitle) |sub| {
            const gap_node = try g.node(.box, title_row, 1);
            try g.setWidth(gap_node, dsl.Dim.cells(1));
            try g.setFlexShrink(gap_node, 0);
            const subtitle = try g.node(.text, title_row, 2);
            try g.setFgText(subtitle, sub, options.muted_fg);
        }
    }

    for (card.sections) |section| {
        switch (section) {
            .heading => |h| {
                const n = try g.node(.text, box, child);
                child += 1;
                try g.setFgText(n, h, options.title_fg);
            },
            .text, .markdown => |t| {
                const n = try g.node(.text, box, child);
                child += 1;
                try g.setFgText(n, t, options.body_fg);
            },
            .key_values => |pairs| {
                const rows = try arena.alloc(comptime_key_value.Pair, pairs.len);
                for (pairs, 0..) |p, i| rows[i] = .{ .key = p.key, .value = p.value };
                _ = try comptime_key_value.build(g, box, child, .{
                    .pairs = rows,
                    .key_fg = options.muted_fg,
                    .value_fg = options.body_fg,
                });
                child += 1;
            },
            .table => |t| {
                const text = try spec.formatTable(arena, t);
                const n = try g.node(.text, box, child);
                child += 1;
                try g.setFgText(n, text, options.body_fg);
            },
            .gauge, .progress => |m| {
                const meter = try spec.bar(arena, m.ratio, options.meter_width);
                const pct: i64 = @intFromFloat(@round(m.ratio * 100));
                const detail = if (m.detail) |d|
                    try std.fmt.allocPrint(arena, "{s}: {d}% {s} {s}", .{ m.label, pct, meter, d })
                else
                    try std.fmt.allocPrint(arena, "{s}: {d}% {s}", .{ m.label, pct, meter });
                const n = try g.node(.text, box, child);
                child += 1;
                try g.setFgText(n, detail, options.muted_fg);
            },
        }
    }

    if (options.footer orelse card.footer) |f| {
        const n = try g.node(.text, box, child);
        child += 1;
        try g.setFgText(n, f, options.muted_fg);
    }

    return box;
}

const comptime_key_value = @import("key_value.zig");
