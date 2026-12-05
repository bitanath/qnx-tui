const std = @import("std");
const dsl = @import("dsl");

pub const Kind = enum { context, add, delete, hunk, meta };
pub const Line = struct { kind: Kind = .context, text: []const u8 };

pub const Options = struct {
    lines: []const Line,
    show_line_numbers: bool = true,
    foreground: dsl.Color,
    muted: dsl.Color,
    add: dsl.Color,
    del: dsl.Color,
    accent: dsl.Color,
};

fn marker(k: Kind) []const u8 {
    return switch (k) {
        .add => "+",
        .delete => "-",
        .context => " ",
        .hunk => "@",
        .meta => " ",
    };
}

fn colorFor(o: Options, k: Kind) dsl.Color {
    return switch (k) {
        .add => o.add,
        .delete => o.del,
        .hunk => o.accent,
        .context => o.foreground,
        .meta => o.muted,
    };
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var left: i64 = 0;
    var right: i64 = 0;
    for (o.lines, 0..) |line, i| {
        const row = try g.node(.box, col, @intCast(i));
        try g.setFlexDirection(row, .row);
        try g.setFlexShrink(row, 0);

        var c: u32 = 0;
        if (o.show_line_numbers) {
            const ln = try g.node(.text, row, c);
            c += 1;
            const label = try std.fmt.allocPrint(arena, "{s}{d:>4} {s}{d:>4} ", .{
                if (left > 0) "" else "    ",
                left,
                if (right > 0) "" else "    ",
                right,
            });
            try g.setFgText(ln, label, o.muted);
            switch (line.kind) {
                .add => right += 1,
                .delete => left += 1,
                .context => {
                    left += 1;
                    right += 1;
                },
                else => {},
            }
        }

        const m = try g.node(.text, row, c);
        c += 1;
        try g.setFgText(m, marker(line.kind), colorFor(o, line.kind));

        const t = try g.node(.text, row, c);
        try g.setFgText(t, line.text, colorFor(o, line.kind));
    }
    return col;
}
