// TODO: - Default is always a paged view like TUI interface
const std = @import("std");
const dsl = @import("dsl");
const width = @import("width");
const terminal = @import("terminal");
const session = @import("session");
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

fn render(
    ui: *dsl.Ui,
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
    try ui.setStyledText(body_node, bytes.items, chunks.items);

    const cur: usize = offset / body_h + 1;
    var fb: std.ArrayList(u8) = .empty;
    var fc: std.ArrayList(dsl.StyledTextChunk) = .empty;
    const page = try std.fmt.allocPrint(fa, " Page {d}/{d}", .{ @min(cur, pages), pages });
    try appendStyled(fa, &fb, &fc, page, dim, 0);
    try appendStyled(fa, &fb, &fc, "    ↑↓ scroll", faint, 0);
    try appendStyled(fa, &fb, &fc, "    prev ←", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    next →", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    ^q quit", dim, 0);
    try ui.setStyledText(footer_node, fb.items, fc.items);
}

const PagerCtx = struct {
    ui: *dsl.Ui,
    body_node: dsl.Node,
    footer_node: dsl.Node,
    disp: []const Disp,
    o: Options,
    body_h: usize,
    pages: usize,
    max_top: usize,
    offset: usize = 0,

    fn redraw(self: *PagerCtx, s: *session.Session) void {
        render(self.ui, s.scratch(), self.body_node, self.footer_node, self.disp, self.offset, self.body_h, self.pages, self.o) catch {};
    }

    pub fn handleKey(self: *PagerCtx, s: *session.Session, key: terminal.Key) bool {
        switch (key) {
            .up => self.offset = if (self.offset > 0) self.offset - 1 else 0,
            .down => self.offset = @min(self.offset + 1, self.max_top),
            .left => self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0,
            .right => self.offset = @min(self.offset + self.body_h, self.max_top),
            .esc, .ctrl_c, .ctrl_q => return false,
            .char => |c| switch (c) {
                'q' => return false,
                'g' => self.offset = 0,
                'G' => self.offset = self.max_top,
                ' ' => self.offset = @min(self.offset + self.body_h, self.max_top),
                'b' => self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0,
                else => {},
            },
            .mouse => |m| self.handleMouse(m),
            else => {},
        }
        self.redraw(s);
        return true;
    }

    fn handleMouse(self: *PagerCtx, m: terminal.Mouse) void {
        if (m.wheel) {
            if (m.button == 0) {
                self.offset = if (self.offset > 3) self.offset - 3 else 0;
            } else {
                self.offset = @min(self.offset + 3, self.max_top);
            }
            return;
        }
        if (!m.press) return;
        const x: f32 = @floatFromInt(m.x -| 1);
        const y: f32 = @floatFromInt(m.y -| 1);
        if (!session.hit(self.ui, self.footer_node, x, y)) return;
        const rect = self.ui.rect(self.footer_node) catch return;
        if (x < rect.screenX + rect.width / 2.0) {
            self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0;
        } else {
            self.offset = @min(self.offset + self.body_h, self.max_top);
        }
    }
};

pub fn run(gpa: std.mem.Allocator, io: std.Io, size: terminal.Size, o: Options) !void {
    var s = try session.Session.open(gpa, io, size);
    defer s.deinit();

    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const ui = s.ui();
    const root = try s.root();
    try ui.setFlexDirection(root, .column);

    const term_w: usize = size.w;
    const term_h: usize = size.h;
    const header_h: usize = if (o.header) 1 else 0;
    const body_h: usize = if (term_h > header_h + 1) term_h - header_h - 1 else 1;

    var idx: u32 = 0;
    if (o.header) {
        const hn = try ui.node(.text, root, idx);
        idx += 1;
        const title = try std.fmt.allocPrint(arena, " {s}   {s}   {d} lines", .{ o.title, o.lang, o.lines.len });
        try ui.setFgText(hn, title, accent);
    }
    const body_node = try ui.node(.text, root, idx);
    const footer_node = try ui.node(.text, root, idx + 1);

    const gutter: usize = if (o.line_numbers) digits(o.lines.len) + 2 else 0;
    const content_w: usize = if (term_w > gutter) term_w - gutter else 1;

    const disp = try wrapAll(arena, o.lines, content_w);
    const pages: usize = if (disp.len == 0) 1 else (disp.len + body_h - 1) / body_h;
    const max_top: usize = if (pages > 0) (pages - 1) * body_h else 0;

    var ctx = PagerCtx{
        .ui = ui,
        .body_node = body_node,
        .footer_node = footer_node,
        .disp = disp,
        .o = o,
        .body_h = body_h,
        .pages = pages,
        .max_top = max_top,
    };
    ctx.redraw(&s); // initial frame's content
    try session.loop(PagerCtx, &s, &ctx, bg);
}
