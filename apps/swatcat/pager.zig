// TODO: - Default is always a paged view
const std = @import("std");
const dsl = @import("dsl");
const scene_mod = @import("scene");
const terminal = @import("terminal");
const width = @import("width");
const syntax = @import("syntax.zig");

pub const Options = struct {
    title: []const u8,
    lang: []const u8,
    lines: []const syntax.Line,
    line_numbers: bool = false,
    header: bool = false,
};

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const dim = dsl.rgb(0x6b, 0x72, 0x80, 0xff);
const accent = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const faint = dsl.rgb(0x3a, 0x3a, 0x3a, 0xff);

const Disp = struct { runs: []const syntax.Run, logical: usize };

fn digits(n: usize) usize {
    var d: usize = 1;
    var v = n;
    while (v >= 10) : (v /= 10) d += 1;
    return d;
}

fn firstCpLen(b: []const u8) usize {
    if (b.len == 0) return 0;
    return std.unicode.utf8ByteSequenceLength(b[0]) catch 1;
}

fn takeWidth(s: []const u8, room: usize) usize {
    if (s.len == 0 or room == 0) return 0;
    var end: usize = 0;
    var w: usize = 0;
    var view = std.unicode.Utf8View.init(s) catch return firstCpLen(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const cw: usize = if (width.isStripped(cp)) 0 else width.codepointWidth(cp);
        if (end != 0 and w + cw > room) break;
        w += cw;
        end = it.i;
        if (w >= room) break;
    }
    return if (end == 0) firstCpLen(s) else end;
}

fn wrapAll(arena: std.mem.Allocator, lines: []const syntax.Line, content_w: usize) ![]Disp {
    var out: std.ArrayList(Disp) = .empty;
    for (lines, 0..) |ln, li| {
        var cur: std.ArrayList(syntax.Run) = .empty;
        var w: usize = 0;
        for (ln) |rn| {
            var rest = rn.bytes;
            while (rest.len != 0) {
                const room = if (w < content_w) content_w - w else 0;
                var take = takeWidth(rest, room);
                if (take == 0) {
                    try out.append(arena, .{ .runs = try cur.toOwnedSlice(arena), .logical = li });
                    cur = .empty;
                    w = 0;
                    take = takeWidth(rest, content_w);
                }
                try cur.append(arena, .{ .bytes = rest[0..take], .fg = rn.fg, .attrs = rn.attrs });
                w += width.displayWidth(rest[0..take]);
                rest = rest[take..];
            }
        }
        try out.append(arena, .{ .runs = try cur.toOwnedSlice(arena), .logical = li });
    }
    return out.toOwnedSlice(arena);
}

fn appendStyled(a: std.mem.Allocator, bytes: *std.ArrayList(u8), chunks: *std.ArrayList(dsl.StyledTextChunk), b: []const u8, fg: dsl.Color, attrs: u32) !void {
    if (b.len == 0) return;
    try bytes.appendSlice(a, b);
    try chunks.append(a, .{ .byte_count = @intCast(b.len), .foreground = fg, .attributes = attrs });
}

fn draw(
    sc: *scene_mod.Scene,
    fa: std.mem.Allocator,
    body_node: dsl.Node,
    footer_node: dsl.Node,
    disp: []const Disp,
    offset: usize,
    body_h: usize,
    pages: usize,
    o: Options,
) !void {
    var bytes: std.ArrayList(u8) = .empty;
    var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;

    var row: usize = 0;
    while (row < body_h) : (row += 1) {
        if (row != 0) try appendStyled(fa, &bytes, &chunks, "\n", dim, 0);
        const di = offset + row;
        if (di >= disp.len) continue;
        if (o.line_numbers) {
            const num = try std.fmt.allocPrint(fa, "{d:>4} ", .{disp[di].logical + 1});
            try appendStyled(fa, &bytes, &chunks, num, dim, 0);
            try appendStyled(fa, &bytes, &chunks, "│ ", faint, 0);
        }
        for (disp[di].runs) |rn| try appendStyled(fa, &bytes, &chunks, rn.bytes, rn.fg, rn.attrs);
    }
    try sc.g.setStyledText(body_node, bytes.items, chunks.items);

    const cur: usize = offset / body_h + 1;
    var fb: std.ArrayList(u8) = .empty;
    var fc: std.ArrayList(dsl.StyledTextChunk) = .empty;
    const page = try std.fmt.allocPrint(fa, " Page {d}/{d}", .{ @min(cur, pages), pages });
    try appendStyled(fa, &fb, &fc, page, dim, 0);
    try appendStyled(fa, &fb, &fc, "    ↑↓ scroll", faint, 0);
    try appendStyled(fa, &fb, &fc, "    prev ←", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    next →", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    ^q quit", dim, 0);
    try sc.g.setStyledText(footer_node, fb.items, fc.items);
}

//TODO: - Stream content with status bar
pub const LiveView = struct {
    gpa: std.mem.Allocator,
    size: terminal.Size = .{ .w = 80, .h = 24 },
    term: terminal.Terminal = undefined,
    sc: scene_mod.Scene = undefined,
    body: dsl.Node = undefined,
    foot: dsl.Node = undefined,
    frame_arena: std.heap.ArenaAllocator = undefined,
    content_w: usize = 80,
    body_h: usize = 1,
    active: bool = false,

    pub fn init(self: *LiveView, gpa: std.mem.Allocator, io: std.Io, size: terminal.Size) !void {
        const key_fd: c_int = if (terminal.isTty(0)) 0 else (terminal.openTty() orelse 0);
        self.* = .{ .gpa = gpa, .size = size };
        self.term = try terminal.Terminal.enter(key_fd);
        errdefer self.term.leave();
        self.sc = try scene_mod.open(gpa, io, size);
        errdefer self.sc.deinit();
        const root = try self.sc.g.node(.root, null, 0);
        try self.sc.g.setFlexDirection(root, .column);
        self.body = try self.sc.g.node(.text, root, 0);
        self.foot = try self.sc.g.node(.text, root, 1);
        self.frame_arena = std.heap.ArenaAllocator.init(gpa);
        self.content_w = size.w;
        self.body_h = if (size.h > 1) size.h - 1 else 1;
        self.active = true;
    }

    pub fn deinit(self: *LiveView) void {
        if (!self.active) return;
        self.active = false;
        self.frame_arena.deinit();
        self.sc.deinit();
        self.term.leave();
    }

    pub fn show(self: *LiveView, lines: []const syntax.Line, status: []const u8) !void {
        _ = self.frame_arena.reset(.retain_capacity);
        const fa = self.frame_arena.allocator();
        const disp = try wrapAll(fa, lines, self.content_w);
        const max_top: usize = if (disp.len > self.body_h) disp.len - self.body_h else 0;

        var bytes: std.ArrayList(u8) = .empty;
        var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;
        var row: usize = 0;
        while (row < self.body_h) : (row += 1) {
            if (row != 0) try appendStyled(fa, &bytes, &chunks, "\n", dim, 0);
            const di = max_top + row;
            if (di >= disp.len) continue;
            for (disp[di].runs) |rn| try appendStyled(fa, &bytes, &chunks, rn.bytes, rn.fg, rn.attrs);
        }
        try self.sc.g.setStyledText(self.body, bytes.items, chunks.items);

        var fb: std.ArrayList(u8) = .empty;
        var fc: std.ArrayList(dsl.StyledTextChunk) = .empty;
        try appendStyled(fa, &fb, &fc, status, accent, 0);
        try self.sc.g.setStyledText(self.foot, fb.items, fc.items);

        const frame = scene_mod.renderFrame(&self.sc, fa, bg);
        if (frame.len != 0) self.term.write(frame);
    }
};

pub fn run(gpa: std.mem.Allocator, io: std.Io, size: terminal.Size, o: Options) !void {
    const key_fd: c_int = if (terminal.isTty(0)) 0 else (terminal.openTty() orelse 0);
    var term = try terminal.Terminal.enter(key_fd);
    defer term.leave();

    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var frame_state = std.heap.ArenaAllocator.init(gpa);
    defer frame_state.deinit();

    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try sc.g.node(.root, null, 0);
    try sc.g.setFlexDirection(root, .column);

    const term_w: usize = size.w;
    const term_h: usize = size.h;
    const header_h: usize = if (o.header) 1 else 0;
    const body_h: usize = if (term_h > header_h + 1) term_h - header_h - 1 else 1;

    var idx: u32 = 0;
    if (o.header) {
        const hn = try sc.g.node(.text, root, idx);
        idx += 1;
        const title = try std.fmt.allocPrint(arena, " {s}   {s}   {d} lines", .{ o.title, o.lang, o.lines.len });
        try sc.g.setFgText(hn, title, accent);
    }
    const body_node = try sc.g.node(.text, root, idx);
    const footer_node = try sc.g.node(.text, root, idx + 1);

    const gutter: usize = if (o.line_numbers) digits(o.lines.len) + 2 else 0;
    const content_w: usize = if (term_w > gutter) term_w - gutter else 1;

    const disp = try wrapAll(arena, o.lines, content_w);
    const pages: usize = if (disp.len == 0) 1 else (disp.len + body_h - 1) / body_h;
    const max_top: usize = if (pages > 0) (pages - 1) * body_h else 0;

    var offset: usize = 0;
    while (true) {
        _ = frame_state.reset(.retain_capacity);
        const fa = frame_state.allocator();
        try draw(&sc, fa, body_node, footer_node, disp, offset, body_h, pages, o);

        const frame = scene_mod.renderFrame(&sc, fa, bg);
        if (frame.len != 0) term.write(frame);

        const key = term.readKey() orelse break;
        switch (key) {
            .up => offset = if (offset > 0) offset - 1 else 0,
            .down => offset = @min(offset + 1, max_top),
            .left => offset = if (offset > body_h) offset - body_h else 0,
            .right => offset = @min(offset + body_h, max_top),
            .esc, .ctrl_c, .ctrl_q => break,
            .char => |c| switch (c) {
                'q' => break,
                'g' => offset = 0,
                'G' => offset = max_top,
                ' ' => offset = @min(offset + body_h, max_top),
                'b' => offset = if (offset > body_h) offset - body_h else 0,
                else => {},
            },
            .mouse => |m| {
                if (m.wheel) {
                    if (m.button == 0) {
                        offset = if (offset > 3) offset - 3 else 0;
                    } else {
                        offset = @min(offset + 3, max_top);
                    }
                } else if (m.press) {
                    if (sc.g.rect(footer_node)) |rect| {
                        const x: f64 = @floatFromInt(m.x);
                        const y: f64 = @floatFromInt(m.y);
                        const rw = rect.width;
                        const rh = rect.height;
                        if (y >= rect.screenY and y < rect.screenY + rh and x >= rect.screenX and x < rect.screenX + rw) {
                            if (x < rect.screenX + rw / 2.0) {
                                offset = if (offset > body_h) offset - body_h else 0;
                            } else {
                                offset = @min(offset + body_h, max_top);
                            }
                        }
                    } else |_| {}
                }
            },
            else => {},
        }
    }
}
