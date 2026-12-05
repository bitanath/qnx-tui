//TODO: - Render markdown to styled lines for the pager, along with a dynamic element for streamed markdown
const std = @import("std");
const dsl = @import("dsl");
const tf = @import("table_format");
const syntax = @import("syntax.zig");

pub const Run = syntax.Run;
pub const Line = syntax.Line;

const C_TXT = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const C_HEAD = dsl.rgb(0xff, 0xd7, 0xa8, 0xff);
const C_COM = dsl.rgb(0x6b, 0x72, 0x80, 0xff);
const C_FUN = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const C_BAR = dsl.rgb(0x4a, 0x4a, 0x4a, 0xff);

fn add(arena: std.mem.Allocator, runs: *std.ArrayList(Run), b: []const u8, fg: dsl.Color, attrs: u32) !void {
    if (b.len == 0) return;
    try runs.append(arena, .{ .bytes = b, .fg = fg, .attrs = attrs });
}

fn isRule(t: []const u8) bool {
    if (t.len < 3) return false;
    const c = t[0];
    if (c != '-' and c != '=' and c != '*' and c != '_') return false;
    for (t) |x| if (x != c) return false;
    return true;
}

fn listMarker(t: []const u8) ?usize {
    if (t.len >= 2 and (t[0] == '-' or t[0] == '*' or t[0] == '+') and t[1] == ' ') return 2;
    var i: usize = 0;
    while (i < t.len and std.ascii.isDigit(t[i])) i += 1;
    if (i > 0 and i + 1 < t.len and (t[i] == '.' or t[i] == ')') and t[i + 1] == ' ') return i + 2;
    return null;
}

fn pushLines(arena: std.mem.Allocator, out: *std.ArrayList(Line), text: []const u8, fg: dsl.Color, attrs: u32) !void {
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |ln| {
        var runs: std.ArrayList(Run) = .empty;
        try add(arena, &runs, ln, fg, attrs);
        try out.append(arena, try runs.toOwnedSlice(arena));
    }
}

fn paraLine(arena: std.mem.Allocator, ln: []const u8, runs: *std.ArrayList(Run)) !void {
    try syntax.inlineMd(arena, ln, C_TXT, runs);
}

pub fn render(arena: std.mem.Allocator, src: []const u8) ![]Line {
    var out: std.ArrayList(Line) = .empty;

    //FIXME: - Materialize lines once (we index back and forth for fences/tables).
    var lines: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, src, '\n');
    while (it.next()) |ln| try lines.append(arena, ln);

    var i: usize = 0;
    while (i < lines.items.len) : (i += 1) {
        const ln = lines.items[i];
        const t = std.mem.trimStart(u8, ln, " ");

        //TODO fenced code block
        if (std.mem.startsWith(u8, t, "```")) {
            const info = std.mem.trim(u8, t[3..], " \t");
            var code: std.ArrayList(u8) = .empty;
            var j = i + 1;
            while (j < lines.items.len and !std.mem.startsWith(u8, std.mem.trimStart(u8, lines.items[j], " "), "```")) : (j += 1) {
                try code.appendSlice(arena, lines.items[j]);
                try code.append(arena, '\n');
            }
            const code_lines = try syntax.highlight(arena, syntax.fromName(info), code.items);
            for (code_lines) |cl| {
                var runs: std.ArrayList(Run) = .empty;
                try add(arena, &runs, "│ ", C_BAR, 0);
                try runs.appendSlice(arena, cl);
                try out.append(arena, try runs.toOwnedSlice(arena));
            }
            i = j; // the loop's i += 1 skips the closing fence
            continue;
        }

        //TODO pipe table
        if (std.mem.startsWith(u8, t, "|")) {
            var block: std.ArrayList(u8) = .empty;
            var j = i;
            while (j < lines.items.len and std.mem.startsWith(u8, std.mem.trimStart(u8, lines.items[j], " "), "|")) : (j += 1) {
                try block.appendSlice(arena, std.mem.trim(u8, lines.items[j], " \t\r"));
                try block.append(arena, '\n');
            }
            if (try tf.parseMarkdownTable(arena, block.items)) |tbl| {
                const rendered = try tf.renderAligned(arena, tbl.headers, tbl.aligns, tbl.rows);
                var k: usize = 0;
                var rit = std.mem.splitScalar(u8, rendered, '\n');
                while (rit.next()) |rl| : (k += 1) {
                    const fg = if (k == 0) C_HEAD else if (k == 1) C_COM else C_TXT;
                    var runs: std.ArrayList(Run) = .empty;
                    try add(arena, &runs, rl, fg, if (k == 0) dsl.Attr.bold else 0);
                    try out.append(arena, try runs.toOwnedSlice(arena));
                }
                i = j - 1;
                continue;
            }
        }

        if (t.len != 0 and t[0] == '#') {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_HEAD, dsl.Attr.bold);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (isRule(t)) {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_COM, 0);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (t.len != 0 and t[0] == '>') {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_COM, 0);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (listMarker(t)) |m| {
            const indent = ln.len - t.len;
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln[0 .. indent + m], C_FUN, 0);
            try syntax.inlineMd(arena, ln[indent + m ..], C_TXT, &runs);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }

        var runs: std.ArrayList(Run) = .empty;
        try paraLine(arena, ln, &runs);
        try out.append(arena, try runs.toOwnedSlice(arena));
    }

    return out.toOwnedSlice(arena);
}
