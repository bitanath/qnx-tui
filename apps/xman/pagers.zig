// TODO: - Default is always a paged view like TUI interface
const std = @import("std");
const dsl = @import("dsl");
const agents = @import("agents");
const llms = @import("llms");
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
    md: []const u8 = "", // Original command help, file text, or extracted document.
    translation_markdown: bool = true,
    translation_status: []const u8 = "",
    model_name: []const u8 = "qwen",
    translation_enabled: bool = true,
    translation_language: syntax.Lang = .plain,
    translation_policy: TranslationPolicy = .prose,
};

pub const TranslationPolicy = enum { prose, markdown, command_help, document, json };

pub const Language = struct { name: []const u8, label: []const u8 };

const LANGS = [_]Language{
    .{ .name = "", .label = "English" },
    .{ .name = "French", .label = "Français" },
    .{ .name = "German", .label = "Deutsch" },
    .{ .name = "Spanish", .label = "Español" },
    .{ .name = "Italian", .label = "Italiano" },
};

const TRANSLATE_BASE: [:0]const u8 = "You are a professional technical translator. Translate the COMPLETE supplied page into the requested language. Output only the translation, with no commentary, explanation, or summary. Do not omit any content.";

fn translationSystem(policy: TranslationPolicy) []const u8 {
    return switch (policy) {
        .prose => TRANSLATE_BASE ++ " Preserve paragraph and line-break structure. Leave literal command names, code, and option tokens such as -v, -W, and --help unchanged.",
        .markdown => TRANSLATE_BASE ++ " Translate prose and heading text. Preserve Markdown syntax, heading levels, table/list structure, code spans and fenced code exactly. Keep literal command names and option tokens such as -v, -W, and --help unchanged.",
        .command_help => TRANSLATE_BASE ++ " Translate all help prose, headings, and option descriptions. Preserve the Markdown/document structure, code blocks and command names. Copy every option token (for example -v, -W, --help) exactly; never drop, alter, or invent flags.",
        .document => TRANSLATE_BASE ++ " Translate all readable content, including headings, captions, table cells, and footnotes. Preserve heading hierarchy, paragraph/table/list structure, ordering, numbering, and code formatting.",
        .json => TRANSLATE_BASE ++ " Translate human-readable JSON string values, while preserving JSON/JSONL syntax, object keys, punctuation, numbers, booleans, and null values. Return only the translated JSON content.",
    };
}

const TRANSLATION_MAX_TOKENS: usize = 1024;

const Xlate = struct {
    allocator: std.mem.Allocator = std.heap.page_allocator,
    thread: ?std.Thread = null,
    refs: std.atomic.Value(usize) = std.atomic.Value(usize).init(2),
    cancel: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),
    done: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),
    ok: bool = false,
    lang: []const u8 = "",
    source: []const u8 = "",
    model_name: []const u8 = "",
    page: PageId = .{ .source_page = false, .index = 0 },
    policy: TranslationPolicy = .prose,
    tokens_generated: std.atomic.Value(usize) = std.atomic.Value(usize).init(0),
    tokens_requested: usize = TRANSLATION_MAX_TOKENS,
    failure: []const u8 = "Translation failed; original text retained",
    out: std.ArrayList(u8) = .empty,

    fn create(a: std.mem.Allocator, source: []const u8, model_name: []const u8, lang: []const u8, page: PageId, policy: TranslationPolicy) !*Xlate {
        const x = try a.create(Xlate);
        errdefer a.destroy(x);
        const owned_source = try a.dupe(u8, source);
        errdefer a.free(owned_source);
        const owned_model = try a.dupe(u8, model_name);
        x.* = .{ .allocator = a, .source = owned_source, .model_name = owned_model, .lang = lang, .page = page, .policy = policy };
        return x;
    }

    fn release(self: *Xlate) void {
        if (self.refs.fetchSub(1, .acq_rel) != 1) return;
        const a = self.allocator;
        a.free(self.source);
        a.free(self.model_name);
        self.out.deinit(a);
        a.destroy(self);
    }
};

const XlateJob = struct { x: *Xlate, io: std.Io };

var g_model: ?llms.Model = null;
var g_model_tried: bool = false;
var g_model_busy: std.atomic.Value(bool) = std.atomic.Value(bool).init(false);

extern "c" fn open(path: [*:0]const u8, flags: c_int, ...) c_int;

/// The shared blob loader falls back to the baked model when an env path cannot
/// be mapped. xman treats an explicit, invalid override as an error instead.
/// Call only before the pager opens or on its inference worker, never UI/render.
pub fn modelOverrideValid() bool {
    const path = std.c.getenv("QNX_AGENT_MODEL_QWEN") orelse return true;
    const fd = open(path, 0);
    if (fd < 0) return false;
    defer _ = std.c.close(fd);
    var magic: [4]u8 = undefined;
    return std.c.read(fd, &magic, magic.len) == magic.len and std.mem.eql(u8, &magic, "GGUF");
}

fn ensureModel(name: []const u8) ?llms.Model {
    if (std.mem.eql(u8, name, "qwen") and !modelOverrideValid()) return null;
    if (g_model) |m| return m;
    if (g_model_tried) return null;
    g_model_tried = true;
    // The named-blob cache retains its key; keep custom keys alive for the
    // process lifetime instead of freeing them after model creation.
    const z: [:0]const u8 = if (std.mem.eql(u8, name, "qwen")) "qwen" else
        std.heap.page_allocator.dupeSentinel(u8, name, 0) catch return null;
    g_model = agents.model_create_ex_named(z.ptr, TRANSLATE_BASE.ptr, @intCast(TRANSLATION_MAX_TOKENS), 0.0, 0.9, 40);
    if (g_model) |m| {
        agents.model_set_think(m, false);
        agents.model_set_sampling(m, 1.1, 64, 0, 7);
    }
    return g_model;
}

fn xlateWorker(job: XlateJob) void {
    defer job.x.release();
    defer job.x.done.store(true, .release);
    const gpa = std.heap.page_allocator;
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const a = arena_state.allocator();

    // A dismissed pager may still be cancelling its worker while another opens.
    // Serialize shared-model access off the UI thread, including model loading.
    while (g_model_busy.cmpxchgStrong(false, true, .acquire, .monotonic) != null) {
        if (job.x.cancel.load(.acquire)) return;
        std.Io.sleep(job.io, .fromMilliseconds(2), .awake) catch return;
    }
    defer g_model_busy.store(false, .release);
    if (job.x.cancel.load(.acquire)) return;
    const model = ensureModel(job.x.model_name) orelse {
        job.x.failure = "Qwen model could not load; original text retained";
        return;
    };

    // Keep each request within the model's 4096-token context; never silently
    // translate only a prefix of a large file or publish truncated output.
    if (job.x.source.len > 12000) {
        job.x.failure = "Text too long; translate a smaller file or excerpt";
        return;
    }
    const system = translationSystem(job.x.policy);
    const system_z = a.dupeSentinel(u8, system, 0) catch return;
    const user = std.fmt.allocPrintSentinel(a, "Translate this complete page into {s}.\n\n{s}", .{ job.x.lang, job.x.source }, 0) catch return;
    const messages = [_]llms.ChatMessageC{.{ .role = "user", .content = user.ptr }};
    if (!(agents.model_chat_fits(model, &messages, system, TRANSLATION_MAX_TOKENS) catch return)) {
        job.x.failure = "Text exceeds translation context; original text retained";
        return;
    }
    if (job.x.cancel.load(.acquire)) return;
    agents.model_reset_cache(model);
    const stream = agents.stream_start_model_ex(model, &messages, messages.len, system_z.ptr, "", @intCast(TRANSLATION_MAX_TOKENS), 0.0, 0.9, 40) orelse return;
    defer agents.stream_free(stream); // Cancellation/join happens on the worker.
    var buf: [8192]u8 = undefined;
    while (!job.x.cancel.load(.acquire)) {
        const n = agents.stream_poll(stream, &buf, buf.len);
        job.x.tokens_generated.store(agents.stream_generated_tokens(stream), .release);
        if (n == -2) return;
        if (n == -1) {
            if (agents.stream_hit_length_limit(stream)) {
                job.x.failure = "Translation exceeded output limit; original text retained";
                return;
            }
            job.x.ok = job.x.out.items.len != 0;
            return;
        }
        if (n == 0) {
            std.Io.sleep(job.io, .fromMilliseconds(2), .awake) catch return;
        } else job.x.out.appendSlice(gpa, buf[0..@intCast(n)]) catch return;
    }
}

const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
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

pub const SourcePage = struct { title: []const u8, markdown: []const u8 = "", lines: []const syntax.Line };

const PageId = struct {
    source_page: bool,
    index: usize,

    fn eql(a: PageId, b: PageId) bool {
        return a.source_page == b.source_page and a.index == b.index;
    }
};

const TranslatedPage = struct { id: PageId, disp: []const Disp };

fn displayTokenCount(generated: usize, specified: usize) usize {
    return @min(generated, specified);
}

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

/// Reconstruct the source text for the display rows `[top, top + rows)`. The
/// translation request is always bounded to what is on screen, so a page-sized
/// source (a document page, or a command/man page) never sends a whole file and
/// always finishes fast.
fn pagerPageText(a: std.mem.Allocator, lines: []const syntax.Line, disp: []const Disp, top: usize, rows: usize, markdown: bool) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    const start = @min(top, disp.len);
    const end = @min(start + rows, disp.len);
    var previous: ?usize = null;
    var in_fenced_code = false;
    for (disp[start..end]) |row| {
        if (previous != null and previous.? == row.logical) continue;
        previous = row.logical;
        if (row.logical >= lines.len) continue;
        const line = lines[row.logical];
        const rendered_code = markdown and line.len != 0 and std.mem.startsWith(u8, line[0].bytes, "│ ");
        if (rendered_code) {
            var content_len: usize = 0;
            for (line, 0..) |styled, i| content_len += if (i == 0) styled.bytes.len -| "│ ".len else styled.bytes.len;
            if (content_len == 0) continue; // renderMarkdown's trailing empty code row is not source content.
            if (!in_fenced_code) {
                try out.appendSlice(a, "```text\n");
                in_fenced_code = true;
            }
            for (line, 0..) |styled, i| {
                const bytes = if (i == 0) styled.bytes["│ ".len..] else styled.bytes;
                try out.appendSlice(a, bytes);
            }
            try out.append(a, '\n');
        } else {
            if (in_fenced_code) {
                try out.appendSlice(a, "```\n");
                in_fenced_code = false;
            }
            for (line) |styled| {
                if (markdown and syntax.isInlineCodeRun(styled)) {
                    try out.append(a, '`');
                    try out.appendSlice(a, styled.bytes);
                    try out.append(a, '`');
                } else try out.appendSlice(a, styled.bytes);
            }
            try out.append(a, '\n');
        }
    }
    if (in_fenced_code) try out.appendSlice(a, "```\n");
    return out.toOwnedSlice(a);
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
    // Put progress/errors before navigation so they remain visible on narrow terminals.
    if (o.translation_status.len != 0) try appendStyled(fa, &fb, &fc, o.translation_status, accent, 0);
    try appendStyled(fa, &fb, &fc, "    ↑↓ scroll", faint, 0);
    try appendStyled(fa, &fb, &fc, "    prev ←", accent, dsl.Attr.bold);
    try appendStyled(fa, &fb, &fc, "    next →", accent, dsl.Attr.bold);
    if (o.paste.len != 0) {
        try appendStyled(fa, &fb, &fc, "    Enter [show command]", accent, dsl.Attr.bold);
    }
    if (o.translation_enabled and o.md.len != 0) {
        try appendStyled(fa, &fb, &fc, "    Ctrl+T Translate", accent, dsl.Attr.bold);
    }
    try appendStyled(fa, &fb, &fc, "    Esc/Ctrl+Q quit", dim, 0);
    try ui.setStyledText(footer_node, fb.items, fc.items);
}

const PagerCtx = struct {
    ui: *dsl.Ui,
    root: dsl.Node,
    body_node: dsl.Node,
    footer_node: dsl.Node,
    modal_index: u32,
    disp: []const Disp,
    source_ranges: []const PageRange,
    o: Options,
    io: std.Io,
    arena: std.mem.Allocator,
    content_w: usize,
    body_h: usize,
    pages: usize,
    max_top: usize,
    offset: usize = 0,
    source_index: usize = 0,
    paste: bool = false,
    modal: bool = false,
    lang_sel: usize = 0,
    overlay: ?dsl.Node = null,
    progress_overlay: ?dsl.Node = null,
    progress_view: views.progress.Views = .{},
    lg: views.langue.Views = .{},
    xlate: ?*Xlate = null,
    translated_page: ?TranslatedPage = null,
    translated_offset: usize = 0,

    fn redraw(self: *PagerCtx, s: *session.Session) void {
        if (self.modal) self.updateModal(s);
        const source_page = self.source_ranges.len != 0;
        const current_page = if (source_page) self.source_index + 1 else @min(self.offset / self.body_h + 1, self.pages);
        const page_id = self.currentPageId();
        if (self.translated_page) |translated| {
            if (translated.id.eql(page_id)) {
                render(self.ui, s.scratch(), self.body_node, self.footer_node, translated.disp, 0, translated.disp.len, self.translated_offset, self.body_h, current_page, self.pages, self.o) catch {};
                return;
            }
        }
        const range = if (source_page) self.source_ranges[self.source_index] else PageRange{ .start = 0, .end = self.disp.len };
        render(self.ui, s.scratch(), self.body_node, self.footer_node, self.disp, range.start, range.end, self.offset, self.body_h, current_page, self.pages, self.o) catch {};
    }

    fn currentPageId(self: *const PagerCtx) PageId {
        if (self.source_ranges.len != 0) return .{ .source_page = true, .index = self.source_index };
        return .{ .source_page = false, .index = @min(self.offset / self.body_h, self.pages - 1) };
    }

    fn showingTranslation(self: *const PagerCtx) bool {
        const translated = self.translated_page orelse return false;
        return translated.id.eql(self.currentPageId());
    }

    fn viewOffset(self: *const PagerCtx) usize {
        return if (self.showingTranslation()) self.translated_offset else self.offset;
    }

    fn setViewOffset(self: *PagerCtx, value: usize) void {
        if (self.showingTranslation()) {
            self.translated_offset = value;
        } else {
            self.offset = value;
        }
    }

    fn pageText(self: *PagerCtx, a: std.mem.Allocator, id: PageId) ![]const u8 {
        // Translate exactly the rows currently visible on this page. Command and
        // plain-text pages are already screen-paged; doing the same for documents
        // keeps a single-page extraction (docx without page breaks, odt, epub,
        // rtf) from being sent whole.
        if (id.source_page) {
            const range = self.source_ranges[id.index];
            const page = self.o.source_pages[id.index];
            return pagerPageText(a, page.lines, self.disp[range.start..range.end], self.offset, self.body_h, self.o.translation_markdown);
        }

        return pagerPageText(a, self.o.lines, self.disp, self.offset, self.body_h, self.o.translation_markdown);
    }

    fn openProgress(self: *PagerCtx, s: *session.Session) !void {
        const size = terminal.size();
        const overlay = try self.ui.node(.box, self.root, self.modal_index);
        errdefer self.ui.destroy(overlay);
        try self.ui.setPositionAbsolute(overlay);
        try self.ui.setZIndex(overlay, 300);
        try self.ui.setWidth(overlay, dsl.Dim.cells(@floatFromInt(size.w)));
        try self.ui.setHeight(overlay, dsl.Dim.cells(@floatFromInt(size.h)));
        try self.ui.setFlexDirection(overlay, .column);
        try self.ui.setJustifyContent(overlay, .center);
        try self.ui.setAlignItems(overlay, .center);
        self.progress_overlay = overlay;
        self.progress_view = .{};
        errdefer {
            self.progress_overlay = null;
            self.progress_view = .{};
        }
        try self.refreshProgressView(s);
    }

    fn advanceProgress(self: *PagerCtx, s: *session.Session) void {
        if (self.progress_overlay == null) return;
        self.refreshProgressView(s) catch {};
    }

    fn refreshProgressView(self: *PagerCtx, s: *session.Session) !void {
        const overlay = self.progress_overlay orelse return error.NoProgressOverlay;
        if (self.progress_view.root) |old| self.ui.destroy(old);
        self.progress_view = .{};
        const x = self.xlate orelse return error.NoTranslation;
        const a = s.scratch();
        const generated = displayTokenCount(x.tokens_generated.load(.acquire), x.tokens_requested);
        _ = try views.progress.build(self.ui, overlay, 0, a, .{
            .generated = try std.fmt.allocPrint(a, "{d}", .{generated}),
            .specified = try std.fmt.allocPrint(a, "{d}", .{x.tokens_requested}),
        }, &self.progress_view);
    }

    fn closeProgress(self: *PagerCtx) void {
        if (self.progress_overlay) |node| self.ui.destroy(node);
        self.progress_overlay = null;
        self.progress_view = .{};
    }

    fn updateModal(self: *PagerCtx, s: *session.Session) void {
        const a = s.scratch();
        const nodes = [_]?dsl.Node{ self.lg.lg_0, self.lg.lg_1, self.lg.lg_2, self.lg.lg_3, self.lg.lg_4 };
        for (nodes, 0..) |maybe, i| {
            const n = maybe orelse continue;
            const on = i == self.lang_sel;
            var buf: [64]u8 = undefined;
            const txt = std.fmt.bufPrint(&buf, "{s} {s}", .{ if (on) "(●)" else "( )", LANGS[i].label }) catch continue;
            const color = if (on) accent else dsl.rgb(0xee, 0xee, 0xee, 0xff);
            self.ui.setFgAttrText(n, a.dupe(u8, txt) catch txt, color, if (on) dsl.Attr.bold else dsl.Attr.none) catch {};
        }
    }

    fn openModal(self: *PagerCtx, s: *session.Session) void {
        const size = terminal.size();
        const a = s.scratch();
        self.lang_sel = 0;
        self.closeModal();
        self.lg = .{};
        const nodes = components.modal.build(self.ui, self.root, self.modal_index, a, .{
            .title = "Translate text",
            .width = 46,
            .height = 12,
            .cols = size.w,
            .rows = size.h,
            .background = bg,
            .focus_ring = accent,
            .primary = accent,
        }) catch {
            self.o.translation_status = "  Could not open language selector";
            return;
        };
        self.overlay = nodes.overlay;
        _ = views.langue.build(self.ui, nodes.panel, 1, a, .{}, &self.lg) catch {
            self.closeModal();
            self.o.translation_status = "  Could not build language selector";
            return;
        };
        self.modal = true;
    }

    fn closeModal(self: *PagerCtx) void {
        self.modal = false;
        if (self.overlay) |o| {
            self.ui.destroy(o);
            self.overlay = null;
        }
    }

    fn startTranslation(self: *PagerCtx, s: *session.Session) void {
        if (self.lang_sel == 0) {
            self.translated_page = null;
            self.translated_offset = 0;
            self.o.translation_status = "";
            self.redraw(s);
            return;
        }
        const page_id = self.currentPageId();
        const source = self.pageText(s.scratch(), page_id) catch {
            self.o.translation_status = "  Could not read the current page";
            self.redraw(s);
            return;
        };
        if (source.len > 12000) {
            self.o.translation_status = "  Text too long; translate a smaller file/excerpt";
            self.redraw(s);
            return;
        }
        const x = Xlate.create(std.heap.page_allocator, source, self.o.model_name, LANGS[self.lang_sel].name, page_id, self.o.translation_policy) catch {
            self.o.translation_status = "  Could not allocate translation request";
            self.redraw(s);
            return;
        };
        const job = XlateJob{ .x = x, .io = self.io };
        x.thread = std.Thread.spawn(.{ .stack_size = 1 << 28 }, xlateWorker, .{job}) catch {
            x.release();
            x.release();
            self.o.translation_status = "  Could not start translation";
            return;
        };
        self.xlate = x;
        self.o.translation_status = "";
        self.openProgress(s) catch {
            self.o.translation_status = "  Translating current page...";
        };
    }

    fn applyTranslation(self: *PagerCtx, s: *session.Session) void {
        const x = self.xlate orelse return;
        if (x.thread) |t| t.join();
        self.xlate = null;
        self.closeProgress();
        if (x.ok) {
            // Keep exactly one translated page; the base pager pages remain intact.
            if (self.arena.dupe(u8, x.out.items)) |owned| {
                const lines = if (self.o.translation_markdown) syntax.renderMarkdown(self.arena, owned) else syntax.highlight(self.arena, self.o.translation_language, owned);
                if (lines) |rendered| {
                    const page_disp = wrapAll(self.arena, rendered, self.content_w, self.o.justify) catch {
                        self.o.translation_status = "  Could not lay out translated page";
                        x.release();
                        self.redraw(s);
                        return;
                    };
                    self.translated_page = .{ .id = x.page, .disp = page_disp };
                    self.translated_offset = 0;
                    self.o.translation_status = "";
                } else |_| self.o.translation_status = "  Could not render translated page";
            } else |_| self.o.translation_status = "  Could not retain translation";
        } else {
            self.o.translation_status = x.failure;
        }
        x.release();
        self.redraw(s);
    }

    fn maxOffset(self: *const PagerCtx) usize {
        if (self.showingTranslation()) {
            const translated = self.translated_page.?;
            return if (translated.disp.len > self.body_h) translated.disp.len - self.body_h else 0;
        }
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
        self.translated_offset = 0;
    }

    pub fn handleKey(self: *PagerCtx, s: *session.Session, key: terminal.Key) bool {
        if (self.xlate != null) {
            switch (key) {
                .esc, .ctrl_c, .ctrl_q => return false,
                .char => |c| if (c == 'q') return false,
                else => {},
            }
            // Translation is page-scoped, so keep that page fixed until it ends.
            return true;
        }
        if (self.modal) {
            switch (key) {
                .up => self.lang_sel = if (self.lang_sel == 0) LANGS.len - 1 else self.lang_sel - 1,
                .down => self.lang_sel = (self.lang_sel + 1) % LANGS.len,
                .enter => {
                    self.closeModal();
                    self.startTranslation(s);
                    self.redraw(s);
                    return true;
                },
                .esc, .ctrl_c, .ctrl_q => self.closeModal(),
                .char => |c| switch (c) {
                    'k' => self.lang_sel = if (self.lang_sel == 0) LANGS.len - 1 else self.lang_sel - 1,
                    'j' => self.lang_sel = (self.lang_sel + 1) % LANGS.len,
                    '1'...'5' => |d| self.lang_sel = @as(usize, d - '1'),
                    else => {},
                },
                else => {},
            }
            self.redraw(s);
            return true;
        }
        switch (key) {
            .ctrl_t => {
                if (self.o.translation_enabled and self.o.md.len != 0) self.openModal(s);
                self.redraw(s);
                return true;
            },
            .enter => {
                if (self.o.paste.len != 0) {
                    self.paste = true;
                    return false;
                }
                return true;
            },
            .up => self.setViewOffset(if (self.viewOffset() > 0) self.viewOffset() - 1 else 0),
            .down => self.setViewOffset(@min(self.viewOffset() + 1, self.maxOffset())),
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
                'g' => self.setViewOffset(0),
                'G' => self.setViewOffset(self.maxOffset()),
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
                    self.setViewOffset(if (self.viewOffset() > 3) self.viewOffset() - 3 else 0);
                } else self.setViewOffset(if (self.viewOffset() > 3) self.viewOffset() - 3 else 0);
            } else {
                self.setViewOffset(@min(self.viewOffset() + 3, self.maxOffset()));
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
    const ranges = try source_ranges.toOwnedSlice(arena);

    var ctx = PagerCtx{
        .ui = ui,
        .root = root,
        .body_node = body_node,
        .footer_node = footer_node,
        .modal_index = idx + 2,
        .disp = disp,
        .source_ranges = ranges,
        .o = o,
        .io = io,
        .arena = arena,
        .content_w = content_w,
        .body_h = body_h,
        .pages = pages,
        .max_top = max_top,
    };
    ctx.redraw(&s); // initial frame's content
    pagerLoop(&s, &ctx, bg);
    if (ctx.xlate) |x| {
        x.cancel.store(true, .release);
        if (x.thread) |t| t.detach();
        x.release(); // Worker owns source/results until cancellation finishes.
    }
    ctx.closeProgress();
    return ctx.paste;
}

// Redraw-on-event loop with a poll so an in-flight translation is applied without
// blocking the render loop (inference never runs on this thread).
fn pagerLoop(s: *session.Session, ctx: *PagerCtx, background: dsl.Color) void {
    s.frame(background);
    while (true) {
        if (ctx.xlate) |x| {
            if (x.done.load(.acquire)) {
                ctx.applyTranslation(s);
                s.frame(background);
                continue;
            }
            ctx.advanceProgress(s);
            s.frame(background);
        }
        if (!s.term.pollKey(50)) continue;
        const key = s.readKey() orelse break;
        if (!ctx.handleKey(s, key)) break;
        s.frame(background);
    }
}

test "translation job owns its source after UI releases it" {
    const a = std.heap.page_allocator;
    const x = try a.create(Xlate);
    x.* = .{ .source = try a.dupe(u8, "owned source") };
    x.release(); // UI reference goes away; worker reference keeps source alive.
    try std.testing.expectEqualStrings("owned source", x.source);
    try x.out.appendSlice(a, "translated");
    x.release();
}

test "pager translation selects exactly one displayed page" {
    const a = std.testing.allocator;
    const first = [_]syntax.Run{.{ .bytes = "page one", .fg = ink }};
    const second = [_]syntax.Run{.{ .bytes = "page two", .fg = ink }};
    const lines = [_]syntax.Line{ &first, &second };
    const disp = [_]Disp{
        .{ .runs = &first, .logical = 0 },
        .{ .runs = &second, .logical = 1 },
    };
    const text = try pagerPageText(a, &lines, &disp, 1, 1, false);
    defer a.free(text);
    try std.testing.expectEqualStrings("page two\n", text);
}

test "source page translation extracts only its visible rows" {
    const a = std.testing.allocator;
    const one = [_]syntax.Run{.{ .bytes = "doc page one", .fg = ink }};
    const two = [_]syntax.Run{.{ .bytes = "doc page two", .fg = ink }};
    const three = [_]syntax.Run{.{ .bytes = "doc page three", .fg = ink }};
    const lines = [_]syntax.Line{ &one, &two, &three };
    // The whole page as wrapped rows, then the slice visible in the viewport.
    const disp = [_]Disp{
        .{ .runs = &one, .logical = 0 },
        .{ .runs = &two, .logical = 1 },
        .{ .runs = &three, .logical = 2 },
    };
    const text = try pagerPageText(a, &lines, disp[1..2], 0, 1, false);
    defer a.free(text);
    try std.testing.expectEqualStrings("doc page two\n", text);
}

test "current Markdown page retains inline and fenced code for translation masking" {
    var state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer state.deinit();
    const a = state.allocator();
    const lines = try syntax.renderMarkdown(a, "Use `pidin`.\n```sh\npidin -a\n```");
    const disp = try wrapAll(a, lines, 80, false);
    const text = try pagerPageText(a, lines, disp, 0, disp.len, true);
    try std.testing.expectEqualStrings("Use `pidin`.\n```text\npidin -a\n```\n", text);
}

test "translation cancellation remains available for pager shutdown" {
    var x = Xlate{};
    try std.testing.expect(!x.cancel.load(.acquire));
    x.cancel.store(true, .release);
    try std.testing.expect(x.cancel.load(.acquire));
}

test "progress token count is capped only for display" {
    try std.testing.expectEqual(@as(usize, 1024), displayTokenCount(2048, 1024));
    try std.testing.expectEqual(@as(usize, 17), displayTokenCount(17, 1024));
}

test "translation request cleans up every allocation failure" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, struct {
        fn run(a: std.mem.Allocator) !void {
            const x = try Xlate.create(a, "source", "qwen", "French", .{ .source_page = false, .index = 0 }, .prose);
            x.release();
            x.release();
        }
    }.run, .{});
}
