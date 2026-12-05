const std = @import("std");
const dsl = @import("dsl");

const GLYPHS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.:!/";

fn glyph(c: u8) ?*const [5][]const u8 {
    return switch (c) {
        'A' => &[_][]const u8{ " ### ", "#   #", "#####", "#   #", "#   #" },
        'B' => &[_][]const u8{ "#### ", "#   #", "#### ", "#   #", "#### " },
        'C' => &[_][]const u8{ " ####", "#    ", "#    ", "#    ", " ####" },
        'D' => &[_][]const u8{ "#### ", "#   #", "#   #", "#   #", "#### " },
        'E' => &[_][]const u8{ "#####", "#    ", "#### ", "#    ", "#####" },
        'F' => &[_][]const u8{ "#####", "#    ", "#### ", "#    ", "#    " },
        'G' => &[_][]const u8{ " ####", "#    ", "#  ##", "#   #", " ####" },
        'H' => &[_][]const u8{ "#   #", "#   #", "#####", "#   #", "#   #" },
        'I' => &[_][]const u8{ "#####", "  #  ", "  #  ", "  #  ", "#####" },
        'J' => &[_][]const u8{ "    #", "    #", "    #", "#   #", " ### " },
        'K' => &[_][]const u8{ "#   #", "#  # ", "###  ", "#  # ", "#   #" },
        'L' => &[_][]const u8{ "#    ", "#    ", "#    ", "#    ", "#####" },
        'M' => &[_][]const u8{ "#   #", "## ##", "# # #", "#   #", "#   #" },
        'N' => &[_][]const u8{ "#   #", "##  #", "# # #", "#  ##", "#   #" },
        'O' => &[_][]const u8{ " ### ", "#   #", "#   #", "#   #", " ### " },
        'P' => &[_][]const u8{ "#### ", "#   #", "#### ", "#    ", "#    " },
        'Q' => &[_][]const u8{ " ### ", "#   #", "#   #", "#  ##", " ####" },
        'R' => &[_][]const u8{ "#### ", "#   #", "#### ", "#  # ", "#   #" },
        'S' => &[_][]const u8{ " ####", "#    ", " ### ", "    #", "#### " },
        'T' => &[_][]const u8{ "#####", "  #  ", "  #  ", "  #  ", "  #  " },
        'U' => &[_][]const u8{ "#   #", "#   #", "#   #", "#   #", " ### " },
        'V' => &[_][]const u8{ "#   #", "#   #", "#   #", " # # ", "  #  " },
        'W' => &[_][]const u8{ "#   #", "#   #", "# # #", "## ##", "#   #" },
        'X' => &[_][]const u8{ "#   #", " # # ", "  #  ", " # # ", "#   #" },
        'Y' => &[_][]const u8{ "#   #", " # # ", "  #  ", "  #  ", "  #  " },
        'Z' => &[_][]const u8{ "#####", "   # ", "  #  ", " #   ", "#####" },
        '0' => &[_][]const u8{ " ### ", "#  ##", "# # #", "##  #", " ### " },
        '1' => &[_][]const u8{ "  #  ", " ##  ", "  #  ", "  #  ", " ### " },
        '2' => &[_][]const u8{ " ### ", "#   #", "   # ", "  #  ", "#####" },
        '3' => &[_][]const u8{ "#### ", "    #", " ### ", "    #", "#### " },
        '4' => &[_][]const u8{ "#  # ", "#  # ", "#####", "   # ", "   # " },
        '5' => &[_][]const u8{ "#####", "#    ", "#### ", "    #", "#### " },
        '6' => &[_][]const u8{ " ### ", "#    ", "#### ", "#   #", " ### " },
        '7' => &[_][]const u8{ "#####", "   # ", "  #  ", " #   ", "#    " },
        '8' => &[_][]const u8{ " ### ", "#   #", " ### ", "#   #", " ### " },
        '9' => &[_][]const u8{ " ### ", "#   #", " ####", "    #", " ### " },
        ' ' => &[_][]const u8{ "     ", "     ", "     ", "     ", "     " },
        '-' => &[_][]const u8{ "     ", "     ", " ### ", "     ", "     " },
        '.' => &[_][]const u8{ "     ", "     ", "     ", "     ", "  #  " },
        ':' => &[_][]const u8{ "     ", "  #  ", "     ", "  #  ", "     " },
        '!' => &[_][]const u8{ "  #  ", "  #  ", "  #  ", "     ", "  #  " },
        '/' => &[_][]const u8{ "    #", "   # ", "  #  ", " #   ", "#    " },
        '?' => &[_][]const u8{ " ### ", "#   #", "   # ", "     ", "  #  " },
        else => null,
    };
}

pub const Options = struct {
    text: []const u8,
    fg: dsl.Color,
    letter_spacing: u32 = 1,
};

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !dsl.Node {
    const col = try g.node(.box, parent, index);
    try g.setFlexDirection(col, .column);
    try g.setFlexShrink(col, 0);

    var rows: [5]std.ArrayList(u8) = .{ .empty, .empty, .empty, .empty, .empty };
    for (o.text) |ch| {
        const glyph_rows = glyph(std.ascii.toUpper(ch)) orelse continue;
        for (0..5) |r| {
            if (rows[r].items.len != 0) {
                for (0..o.letter_spacing) |_| try rows[r].append(arena, ' ');
            }
            try rows[r].appendSlice(arena, glyph_rows[r]);
        }
    }
    for (rows, 0..) |row, r| {
        const t = try g.node(.text, col, @intCast(r));
        try g.setFgText(t, row.items, o.fg);
    }
    return col;
}
