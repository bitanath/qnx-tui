//! `bar_chart` — horizontal or vertical bars. Port of Queen's `interface/bar-chart.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const width = @import("width");

pub const Item = struct { label: []const u8, value: f64, color: ?dsl.Color = null };
pub const Direction = enum { horizontal, vertical };

pub const Options = struct {
    data: []const Item,
    direction: Direction = .horizontal,
    width: usize = 30,
    height: usize = 10,
    show_values: bool = true,
    title: ?[]const u8 = null,
    primary: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
};

fn numStr(arena: std.mem.Allocator, v: f64) ![]u8 {
    if (v == @floor(v)) return std.fmt.allocPrint(arena, "{d}", .{@as(i64, @intFromFloat(v))});
    return std.fmt.allocPrint(arena, "{d}", .{v});
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    if (o.data.len == 0) {
        const t = try g.node(.text, col, 0);
        try g.setFgText(t, "No data", o.muted);
        return col;
    }

    var max_value: f64 = 0;
    for (o.data) |d| {
        max_value = @max(max_value, d.value);
    }

    var child: u32 = 0;
    if (o.title) |t| {
        const h = try g.node(.text, col, child);
        child += 1;
        try g.setFgAttrText(h, t, o.primary, dsl.Attr.bold);
    }

    switch (o.direction) {
        .horizontal => {
            var max_label: usize = 0;
            var max_val: usize = 0;
            for (o.data) |d| {
                max_label = @max(max_label, d.label.len);
                max_val = @max(max_val, (try numStr(arena, d.value)).len);
            }
            const bar_width = @max(1, o.width -| max_label -| max_val -| 3);

            for (o.data) |d| {
                const row = try g.node(.box, col, child);
                child += 1;
                try g.setFlexDirection(row, .row);
                try g.setGap(row, .all, 1);
                try g.setFlexShrink(row, 0);

                const label = try width.padDisplay(arena, d.label, max_label, .left);
                try g.setFgText(try g.node(.text, row, 0), label, o.foreground);

                const filled: usize = if (max_value == 0) 0 else @intFromFloat(@round((d.value / max_value) * @as(f64, @floatFromInt(@max(1, bar_width)))));
                const f = @min(filled, bar_width);
                var bar: std.ArrayList(u8) = .empty;
                for (0..f) |_| try bar.appendSlice(arena, "\u{2588}"); // █
                for (0..(bar_width - f)) |_| try bar.appendSlice(arena, "\u{2591}"); // ░
                try g.setFgText(try g.node(.text, row, 1), bar.items, d.color orelse o.primary);

                if (o.show_values) {
                    const v = try numStr(arena, d.value);
                    try g.setFgText(try g.node(.text, row, 2), try width.padDisplay(arena, v, max_val, .right), o.muted);
                }
            }
        },
        .vertical => {
            const bar_w = @max(3, o.width / o.data.len);
            const grid_h = o.height;

            // rows top→bottom
            var rr: usize = 0;
            while (rr < grid_h) : (rr += 1) {
                const row_from_bottom = grid_h - 1 - rr;
                const threshold: f64 = if (grid_h > 1) (@as(f64, @floatFromInt(row_from_bottom)) / @as(f64, @floatFromInt(grid_h - 1))) * max_value else max_value;
                const row = try g.node(.box, col, child);
                child += 1;
                try g.setFlexDirection(row, .row);
                try g.setFlexShrink(row, 0);
                for (o.data, 0..) |d, ci| {
                    const is_filled = d.value >= threshold;
                    var cell: std.ArrayList(u8) = .empty;
                    if (is_filled) {
                        for (0..bar_w) |_| try cell.appendSlice(arena, "\u{2588}");
                    } else {
                        for (0..bar_w) |_| try cell.append(arena, ' ');
                    }
                    try g.setFgText(try g.node(.text, row, @intCast(ci)), cell.items, if (is_filled) (d.color orelse o.primary) else o.muted);
                }
            }
            if (o.show_values) {
                const row = try g.node(.box, col, child);
                child += 1;
                try g.setFlexDirection(row, .row);
                try g.setFlexShrink(row, 0);
                for (o.data, 0..) |d, ci| {
                    const v = try numStr(arena, d.value);
                    try g.setFgText(try g.node(.text, row, @intCast(ci)), try width.padDisplay(arena, v, bar_w, .left), d.color orelse o.primary);
                }
            }
            const row = try g.node(.box, col, child);
            try g.setFlexDirection(row, .row);
            try g.setFlexShrink(row, 0);
            for (o.data, 0..) |d, ci| {
                try g.setFgText(try g.node(.text, row, @intCast(ci)), try width.padDisplay(arena, d.label, bar_w, .left), o.muted);
            }
        },
    }
    return col;
}
