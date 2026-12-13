// TODO: - Default is always a paged view like TUI interface
const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");
const width = @import("width");
const terminal = @import("terminal");
const session = @import("session");
const syntax = @import("syntax.zig");
const views = @import("views");

pub const Alert = struct {
    variant: components.alert.Variant = .warning,
    title: []const u8 = "",
    message: []const u8 = "", //HACK A single-line callout shown above the body with reason if unable to find the thing queried
};

pub const Options = struct {
    title: []const u8,
    lang: []const u8,
    lines: []const syntax.Line,
    line_numbers: bool = false,
    header: bool = false,
    paste: []const u8 = "", //TODO paste command if convinced so user can just copy its usage
    alert: ?Alert = null,
    justify: bool = false,
    source_pages: []const SourcePage = &.{},
};

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const dim = dsl.rgb(0x6b, 0x72, 0x80, 0xff);
const accent = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const faint = dsl.rgb(0x3a, 0x3a, 0x3a, 0xff);

fn isListBlock(text: []const u8) bool {
    if (std.mem.startsWith(u8, text, "- ") or std.mem.startsWith(u8, text, "* ") or std.mem.startsWith(u8, text, "+ ") or
        std.mem.startsWith(u8, text, "• ")) return true;
    var i: usize = 0;
    while (i < text.len and std.ascii.isDigit(text[i])) : (i += 1) {}
    return i > 0 and i + 1 < text.len and (text[i] == '.' or text[i] == ')') and text[i + 1] == ' ';
}

pub const SourcePage = struct { title: []const u8, lines: []const syntax.Line };

const ALERT_ROWS: usize = 3;

fn alertVariantName(v: components.alert.Variant) []const u8 {
    return switch (v) {
        .success => "success",
        .@"error" => "error",
        .warning => "warning",
        .info => "info",
    };
}

fn alertColorHex(v: components.alert.Variant) []const u8 {
    return switch (v) {
        .success => "#9ece6a",
        .@"error" => "#e06c75",
        .warning => "#fab283",
        .info => "#6b7280",
    };
}

const Disp = struct { runs: []const syntax.Run, logical: usize };
const PageRange = struct { start: usize, end: usize };

fn lineCount(o: Options) usize {
    var count = o.lines.len;
    for (o.source_pages) |page| count += page.lines.len;
    return count;
}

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

fn isJustifiableLine(runs: []const syntax.Run) bool {
    if (runs.len != 1 or runs[0].attrs & dsl.Attr.bold != 0) return false;
    const text = std.mem.trimStart(u8, runs[0].bytes, " \t");
    if (text.len == 0 or text[0] == '#' or text[0] == '>' or std.mem.startsWith(u8, text, "│") or text[0] == '|') return false;
    if (isListBlock(text) or std.mem.indexOf(u8, text, "  ") != null) return false;
    return true;
}

fn appendJustifiedRow(a: std.mem.Allocator, out: *std.ArrayList(Disp), li: usize, words: []const []const u8, first: usize, end: usize, natural_width: usize, content_w: usize, style: syntax.Run, justify: bool) !void {
    var row: std.ArrayList(u8) = .empty;
    const gaps = if (end > first) end - first - 1 else 0;
    const extra = if (justify and gaps != 0 and natural_width < content_w) content_w - natural_width else 0;
    const each = if (gaps != 0) extra / gaps else 0;
    var remainder = if (gaps != 0) extra % gaps else 0;
    for (words[first..end], 0..) |word, wi| {
        if (wi != 0) {
            try row.append(a, ' ');
            var count = each;
            if (remainder != 0) {
                count += 1;
                remainder -= 1;
            }
            for (0..count) |_| try row.append(a, ' ');
        }
        try row.appendSlice(a, word);
    }
    const runs = try a.alloc(syntax.Run, 1);
    runs[0] = .{ .bytes = try row.toOwnedSlice(a), .fg = style.fg, .attrs = style.attrs };
    try out.append(a, .{ .runs = runs, .logical = li });
}

fn wrapWordLine(arena: std.mem.Allocator, out: *std.ArrayList(Disp), li: usize, style: syntax.Run, content_w: usize, justify: bool) !void {
    var words: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeAny(u8, style.bytes, " \t");
    while (it.next()) |word| try words.append(arena, word);
    if (words.items.len == 0) {
        try out.append(arena, .{ .runs = &.{}, .logical = li });
        return;
    }

    var first: usize = 0;
    while (first < words.items.len) {
        var end = first;
        var row_width: usize = 0;
        while (end < words.items.len) : (end += 1) {
            const ww = width.displayWidth(words.items[end]);
            const gap: usize = if (end == first) 0 else 1;
            const next_width = row_width + ww + gap;
            if (end != first and next_width > content_w) break;
            if (end == first and ww > content_w) break;
            row_width = next_width;
        }

        if (end == first) {
            const word = words.items[first];
            var rest = word;
            while (rest.len != 0) {
                const take = takeWidth(rest, content_w);
                const chunk = rest[0..take];
                const one = try arena.alloc(syntax.Run, 1);
                one[0] = .{ .bytes = chunk, .fg = style.fg, .attrs = style.attrs };
                try out.append(arena, .{ .runs = one, .logical = li });
                rest = rest[take..];
            }
            first += 1;
            continue;
        }

        const has_more = end < words.items.len;
        try appendJustifiedRow(arena, out, li, words.items, first, end, row_width, content_w, style, justify and has_more);
        first = end;
    }
}

fn wrapAll(arena: std.mem.Allocator, lines: []const syntax.Line, content_w: usize, justify: bool) ![]Disp {
    var out: std.ArrayList(Disp) = .empty;
    for (lines, 0..) |ln, li| {
        if (justify and ln.len == 1 and isJustifiableLine(ln)) {
            try wrapWordLine(arena, &out, li, ln[0], content_w, true);
            continue;
        }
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
    start: usize,
    end: usize,
    offset: usize,
    body_h: usize,
    current_page: usize,
    pages: usize,
    o: Options,
) !void {
    var bytes: std.ArrayList(u8) = .empty;
    var chunks: std.ArrayList(dsl.StyledTextChunk) = .empty;

    var row: usize = 0;
    while (row < body_h) : (row += 1) {
        if (row != 0) try appendStyled(fa, &bytes, &chunks, "\n", dim, 0);
        const di = start + offset + row;
        if (di >= end or di >= disp.len) continue;
        if (o.line_numbers) {
            const num = try std.fmt.allocPrint(fa, "{d:>4} ", .{disp[di].logical + 1});
            try appendStyled(fa, &bytes, &chunks, num, dim, 0);
            try appendStyled(fa, &bytes, &chunks, "│ ", faint, 0);
        }
        for (disp[di].runs) |rn| try appendStyled(fa, &bytes, &chunks, rn.bytes, rn.fg, rn.attrs);
    }
    try ui.setStyledText(body_node, bytes.items, chunks.items);

    var fb: std.ArrayList(u8) = .empty;
    var fc: std.ArrayList(dsl.StyledTextChunk) = .empty;
    const page = try std.fmt.allocPrint(fa, " Page {d}/{d}", .{ current_page, pages });
    try appendStyled(fa, &fb, &fc, page, dim, 0);
    try appendStyled(fa, &fb, &fc, "    ↑↓ scroll", faint, 0);
    try appendStyled(fa, &fb, &fc, "    prev ←", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    next →", accent, dsl.Attr.bold);
    if (o.paste.len != 0) {
        try appendStyled(fa, &fb, &fc, "    Enter [show command]", accent, dsl.Attr.bold);
    }
    try appendStyled(fa, &fb, &fc, "    Esc/Ctrl+Q quit", dim, 0);
    try ui.setStyledText(footer_node, fb.items, fc.items);
}

const PagerCtx = struct {
    ui: *dsl.Ui,
    body_node: dsl.Node,
    footer_node: dsl.Node,
    disp: []const Disp,
    source_ranges: []const PageRange,
    o: Options,
    body_h: usize,
    pages: usize,
    max_top: usize,
    offset: usize = 0,
    source_index: usize = 0,
    paste: bool = false,

    fn redraw(self: *PagerCtx, s: *session.Session) void {
        const source_page = self.source_ranges.len != 0;
        const range = if (source_page) self.source_ranges[self.source_index] else PageRange{ .start = 0, .end = self.disp.len };
        const current_page = if (source_page) self.source_index + 1 else @min(self.offset / self.body_h + 1, self.pages);
        render(self.ui, s.scratch(), self.body_node, self.footer_node, self.disp, range.start, range.end, self.offset, self.body_h, current_page, self.pages, self.o) catch {};
    }

    fn maxOffset(self: *const PagerCtx) usize {
        if (self.source_ranges.len == 0) return self.max_top;
        const range = self.source_ranges[self.source_index];
        return if (range.end - range.start > self.body_h) range.end - range.start - self.body_h else 0;
    }

    fn moveSource(self: *PagerCtx, delta: isize) void {
        if (self.source_ranges.len == 0) return;
        if (delta < 0) {
            if (self.source_index != 0) self.source_index -= 1;
        } else if (self.source_index + 1 < self.source_ranges.len) {
            self.source_index += 1;
        }
        self.offset = 0;
    }

    pub fn handleKey(self: *PagerCtx, s: *session.Session, key: terminal.Key) bool {
        switch (key) {
            .enter => {
                if (self.o.paste.len != 0) {
                    self.paste = true;
                    return false;
                }
                return true;
            },
            .up => self.offset = if (self.offset > 0) self.offset - 1 else 0,
            .down => self.offset = @min(self.offset + 1, self.maxOffset()),
            .left => {
                if (self.source_ranges.len != 0) {
                    self.moveSource(-1);
                } else {
                    self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0;
                }
            },
            .right => {
                if (self.source_ranges.len != 0) {
                    self.moveSource(1);
                } else {
                    self.offset = @min(self.offset + self.body_h, self.max_top);
                }
            },
            .esc, .ctrl_c, .ctrl_q => return false,
            .char => |c| switch (c) {
                'q' => return false,
                'g' => self.offset = 0,
                'G' => self.offset = self.maxOffset(),
                ' ' => {
                    if (self.source_ranges.len != 0) {
                        self.moveSource(1);
                    } else {
                        self.offset = @min(self.offset + self.body_h, self.max_top);
                    }
                },
                'b' => {
                    if (self.source_ranges.len != 0) {
                        self.moveSource(-1);
                    } else {
                        self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0;
                    }
                },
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
                if (self.source_ranges.len != 0) {
                    self.offset = if (self.offset > 3) self.offset - 3 else 0;
                } else self.offset = if (self.offset > 3) self.offset - 3 else 0;
            } else {
                self.offset = @min(self.offset + 3, self.maxOffset());
            }
            return;
        }
        if (!m.press) return;
        const x: f32 = @floatFromInt(m.x -| 1);
        const y: f32 = @floatFromInt(m.y -| 1);
        if (!session.hit(self.ui, self.footer_node, x, y)) return;
        const rect = self.ui.rect(self.footer_node) catch return;
        if (x < rect.screenX + rect.width / 2.0) {
            if (self.source_ranges.len != 0) self.moveSource(-1) else self.offset = if (self.offset > self.body_h) self.offset - self.body_h else 0;
        } else {
            if (self.source_ranges.len != 0) self.moveSource(1) else self.offset = @min(self.offset + self.body_h, self.max_top);
        }
    }
};

pub fn run(gpa: std.mem.Allocator, io: std.Io, size: terminal.Size, o: Options) !bool {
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
    const alert_h: usize = if (o.alert != null) ALERT_ROWS else 0;
    const body_h: usize = if (term_h > header_h + alert_h + 1) term_h - header_h - alert_h - 1 else 1;

    var idx: u32 = 0;
    if (o.header) {
        const hn = try ui.node(.text, root, idx);
        idx += 1;
        const title = try std.fmt.allocPrint(arena, " {s}   {s}   {d} lines", .{ o.title, o.lang, lineCount(o) });
        try ui.setFgText(hn, title, accent);
    }
    if (o.alert) |al| {
        var alert_views = views.alert.Views{};
        _ = try views.alert.build(ui, root, idx, arena, .{
            .variant = alertVariantName(al.variant),
            .color = alertColorHex(al.variant),
            .title = al.title,
            .message = al.message,
        }, &alert_views);
        idx += 1;
    }
    const body_node = try ui.node(.text, root, idx);
    const footer_node = try ui.node(.text, root, idx + 1);

    const gutter: usize = if (o.line_numbers) digits(lineCount(o)) + 2 else 0;
    const content_w: usize = if (term_w > gutter) term_w - gutter else 1;

    var all_disp: std.ArrayList(Disp) = .empty;
    var source_ranges: std.ArrayList(PageRange) = .empty;
    if (o.source_pages.len != 0) {
        for (o.source_pages) |source_page| {
            const page_disp = try wrapAll(arena, source_page.lines, content_w, o.justify);
            const start = all_disp.items.len;
            try all_disp.appendSlice(arena, page_disp);
            try source_ranges.append(arena, .{ .start = start, .end = all_disp.items.len });
        }
    } else {
        try all_disp.appendSlice(arena, try wrapAll(arena, o.lines, content_w, o.justify));
    }
    const disp = try all_disp.toOwnedSlice(arena);
    const pages: usize = if (source_ranges.items.len != 0) source_ranges.items.len else if (disp.len == 0) 1 else (disp.len + body_h - 1) / body_h;
    const max_top: usize = if (pages > 0) (pages - 1) * body_h else 0;

    var ctx = PagerCtx{
        .ui = ui,
        .body_node = body_node,
        .footer_node = footer_node,
        .disp = disp,
        .source_ranges = try source_ranges.toOwnedSlice(arena),
        .o = o,
        .body_h = body_h,
        .pages = pages,
        .max_top = max_top,
    };
    ctx.redraw(&s); // initial frame's content
    try session.loop(PagerCtx, &s, &ctx, bg);
    return ctx.paste;
}
