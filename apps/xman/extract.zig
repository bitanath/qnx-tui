// TODO extract.zig — read-only text extraction for document containers like EPUB, DOC(whatever)X etc
const std = @import("std");
const kits = @import("kits");

pub const Kind = enum { docx, pptx, xlsx, odt, epub, pdf, rtf };

pub fn kindName(k: Kind) []const u8 {
    return switch (k) {
        .docx => "docx",
        .pptx => "pptx",
        .xlsx => "xlsx",
        .odt => "odt",
        .epub => "epub",
        .pdf => "pdf",
        .rtf => "rtf",
    };
} //FIXME this is all we support for now and will ever support forever perhaps

const inflate_cap: usize = 64 << 20;
const text_cap: usize = 16 << 20;

//FIXME Recognise a container by magic bytes. Cheap; no allocation.
pub fn sniff(b: []const u8) ?Kind {
    if (b.len >= 4 and std.mem.eql(u8, b[0..4], "%PDF")) return .pdf;
    if (b.len >= 5 and std.mem.eql(u8, b[0..5], "{\\rtf")) return .rtf;
    if (isZip(b)) return sniffZip(b);
    return null;
}

fn isZip(b: []const u8) bool {
    return b.len >= 4 and b[0] == 'P' and b[1] == 'K' and
        ((b[2] == 3 and b[3] == 4) or (b[2] == 5 and b[3] == 6) or (b[2] == 1 and b[3] == 2));
}

const ZipEntry = struct {
    name: []const u8,
    method: u16,
    comp_size: u32,
    uncomp_size: u32,
    offset: u32,
};

fn findEocd(b: []const u8) ?usize {
    if (b.len < 22) return null;
    const max_back = 22 + 0xFFFF;
    const stop: usize = if (b.len > max_back) b.len - max_back else 0;
    var i: usize = b.len - 22;
    while (true) : (i -= 1) {
        if (b[i] == 'P' and b[i + 1] == 'K' and b[i + 2] == 5 and b[i + 3] == 6) return i;
        if (i == stop) break;
    }
    return null;
}

fn zipEntries(arena: std.mem.Allocator, b: []const u8) ![]ZipEntry {
    const e = findEocd(b) orelse return &.{};
    const count = std.mem.readInt(u16, b[e + 10 ..][0..2], .little);
    const cd_off = std.mem.readInt(u32, b[e + 16 ..][0..4], .little);
    var list: std.ArrayList(ZipEntry) = .empty;
    var p: usize = cd_off;
    var k: usize = 0;
    while (k < count and p + 46 <= b.len) : (k += 1) {
        if (!(b[p] == 'P' and b[p + 1] == 'K' and b[p + 2] == 1 and b[p + 3] == 2)) break;
        const method = std.mem.readInt(u16, b[p + 10 ..][0..2], .little);
        const comp = std.mem.readInt(u32, b[p + 20 ..][0..4], .little);
        const uncomp = std.mem.readInt(u32, b[p + 24 ..][0..4], .little);
        const fnlen = std.mem.readInt(u16, b[p + 28 ..][0..2], .little);
        const extralen = std.mem.readInt(u16, b[p + 30 ..][0..2], .little);
        const cmtlen = std.mem.readInt(u16, b[p + 32 ..][0..2], .little);
        const off = std.mem.readInt(u32, b[p + 42 ..][0..4], .little);
        const nend = @min(p + 46 + fnlen, b.len);
        try list.append(arena, .{
            .name = b[p + 46 .. nend],
            .method = method,
            .comp_size = comp,
            .uncomp_size = uncomp,
            .offset = off,
        });
        p += 46 + fnlen + extralen + cmtlen;
    }
    return list.toOwnedSlice(arena);
}

fn zipFind(entries: []const ZipEntry, name: []const u8) ?ZipEntry {
    for (entries) |e| if (std.mem.eql(u8, e.name, name)) return e;
    return null;
}

fn zipHas(entries: []const ZipEntry, name: []const u8) bool {
    return zipFind(entries, name) != null;
}

fn zipRaw(b: []const u8, e: ZipEntry) ?[]const u8 {
    const p: usize = e.offset;
    if (p + 30 > b.len) return null;
    if (!(b[p] == 'P' and b[p + 1] == 'K' and b[p + 2] == 3 and b[p + 3] == 4)) return null;
    const fnlen = std.mem.readInt(u16, b[p + 26 ..][0..2], .little);
    const extralen = std.mem.readInt(u16, b[p + 28 ..][0..2], .little);
    const start = p + 30 + fnlen + extralen;
    const end = @min(start + e.comp_size, b.len);
    if (start > b.len) return null;
    return b[start..end];
}

fn zipEntryBytes(arena: std.mem.Allocator, b: []const u8, e: ZipEntry) ![]const u8 {
    const raw = zipRaw(b, e) orelse return error.BadZip;
    return switch (e.method) {
        0 => raw,
        8 => inflate(arena, raw, .raw),
        else => error.UnsupportedCompression,
    };
}

fn inflate(arena: std.mem.Allocator, data: []const u8, container: std.compress.flate.Container) ![]u8 {
    var in = std.Io.Reader.fixed(data);
    var window: [std.compress.flate.max_window_len]u8 = undefined;
    var d = std.compress.flate.Decompress.init(&in, container, &window);
    return d.reader.allocRemaining(arena, std.Io.Limit.limited(inflate_cap)) catch |err| switch (err) {
        error.StreamTooLong => error.TooBig,
        else => |x| x,
    };
}

fn sniffZip(b: []const u8) ?Kind {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_state.deinit();
    const entries = zipEntries(arena_state.allocator(), b) catch return null;

    if (zipHas(entries, "[Content_Types].xml")) {
        if (zipHas(entries, "word/document.xml")) return .docx;
        if (zipHas(entries, "ppt/presentation.xml")) return .pptx;
        if (zipHas(entries, "xl/workbook.xml")) return .xlsx;
        return null;
    }
    if (zipHas(entries, "content.xml") and zipHas(entries, "META-INF/manifest.xml")) return .odt;
    if (zipHas(entries, "META-INF/container.xml")) return .epub;
    return null;
}

pub fn extract(arena: std.mem.Allocator, b: []const u8, kind: Kind) ![]const u8 {
    kits.dbg("extract: {s} ({d} bytes)\n", .{ kindName(kind), b.len });
    return switch (kind) {
        .pdf => pdfText(arena, b),
        .rtf => rtfText(arena, b),
        .docx => zippedText(arena, b, &.{"word/document.xml"}),
        .odt => zippedText(arena, b, &.{"content.xml"}),
        .pptx => zippedGlob(arena, b, "ppt/slides/slide", ".xml", true),
        .xlsx => xlsxText(arena, b),
        .epub => zippedGlob(arena, b, "", ".xhtml", false),
    };
}

fn zippedText(arena: std.mem.Allocator, b: []const u8, names: []const []const u8) ![]const u8 {
    const entries = try zipEntries(arena, b);
    var out: std.ArrayList(u8) = .empty;
    for (names) |n| {
        const e = zipFind(entries, n) orelse continue;
        const raw = zipEntryBytes(arena, b, e) catch continue;
        try xmlToText(arena, raw, &out);
    }
    return finish(arena, out.items);
}

//TODO: - Extract entries matching prefix+suffix; `by_number` sorts slide1<table..slide10.
fn zippedGlob(arena: std.mem.Allocator, b: []const u8, prefix: []const u8, suffix: []const u8, by_number: bool) ![]const u8 {
    const entries = try zipEntries(arena, b);
    var picked: std.ArrayList(ZipEntry) = .empty;
    for (entries) |e| {
        if (std.mem.startsWith(u8, e.name, prefix) and std.mem.endsWith(u8, e.name, suffix) and
            !std.mem.endsWith(u8, e.name, "/")) try picked.append(arena, e);
    }
    if (by_number) sortByNumber(picked.items);
    var out: std.ArrayList(u8) = .empty;
    for (picked.items) |e| {
        const raw = zipEntryBytes(arena, b, e) catch continue;
        try out.appendSlice(arena, "\n");
        try xmlToText(arena, raw, &out);
    }
    return finish(arena, out.items);
}

fn numInName(name: []const u8) usize {
    var n: usize = 0;
    for (name) |c| {
        if (c >= '0' and c <= '9') n = n * 10 + (c - '0');
    }
    return n;
}

fn sortByNumber(items: []ZipEntry) void {
    var i: usize = 1;
    while (i < items.len) : (i += 1) {
        const x = items[i];
        var j = i;
        while (j > 0 and numInName(items[j - 1].name) > numInName(x.name)) : (j -= 1) items[j] = items[j - 1];
        items[j] = x;
    }
}

fn xlsxText(arena: std.mem.Allocator, b: []const u8) ![]const u8 {
    const entries = try zipEntries(arena, b);
    var out: std.ArrayList(u8) = .empty;
    for (entries) |e| {
        const wanted = std.mem.eql(u8, e.name, "xl/sharedStrings.xml") or
            (std.mem.startsWith(u8, e.name, "xl/worksheets/") and std.mem.endsWith(u8, e.name, ".xml"));
        if (!wanted) continue;
        const raw = zipEntryBytes(arena, b, e) catch continue;
        try out.appendSlice(arena, "\n");
        try xmlToText(arena, raw, &out);
    }
    return finish(arena, out.items);
}

fn localName(tag: []const u8) []const u8 {
    //FIXME: - drop a trailing "/", attributes, and any namespace prefix
    var end: usize = 0;
    while (end < tag.len and tag[end] != ' ' and tag[end] != '\t' and tag[end] != '/' and tag[end] != '\r' and tag[end] != '\n') end += 1;
    const t = tag[0..end];
    const colon = std.mem.lastIndexOfScalar(u8, t, ':') orelse return t;
    return t[colon + 1 ..];
}

fn tagBreak(tag: []const u8) ?u8 {
    const n = localName(tag);
    if (std.mem.eql(u8, n, "tab")) return '\t';
    if (std.mem.eql(u8, n, "br")) return '\n';
    const breaks = [_][]const u8{ "p", "div", "tr", "row", "li", "para", "line", "h1", "h2", "h3", "h4", "h5", "h6", "title", "si", "entry" };
    for (breaks) |x| if (std.mem.eql(u8, n, x)) return '\n';
    return null;
}

fn appendEntity(arena: std.mem.Allocator, out: *std.ArrayList(u8), ent: []const u8) !void {
    if (std.mem.eql(u8, ent, "amp")) return out.append(arena, '&');
    if (std.mem.eql(u8, ent, "lt")) return out.append(arena, '<');
    if (std.mem.eql(u8, ent, "gt")) return out.append(arena, '>');
    if (std.mem.eql(u8, ent, "quot")) return out.append(arena, '"');
    if (std.mem.eql(u8, ent, "apos")) return out.append(arena, '\'');
    if (std.mem.eql(u8, ent, "nbsp")) return out.append(arena, ' ');
    if (ent.len >= 2 and ent[0] == '#') {
        const cp: u21 = if (ent[1] == 'x' or ent[1] == 'X')
            std.fmt.parseInt(u21, ent[2..], 16) catch return
        else
            std.fmt.parseInt(u21, ent[1..], 10) catch return;
        var buf: [4]u8 = undefined;
        const n = std.unicode.utf8Encode(cp, &buf) catch return;
        try out.appendSlice(arena, buf[0..n]);
    }
}

fn xmlToText(arena: std.mem.Allocator, xml: []const u8, out: *std.ArrayList(u8)) !void {
    var i: usize = 0;
    while (i < xml.len) {
        const c = xml[i];
        if (c == '<') {
            const end = std.mem.indexOfScalarPos(u8, xml, i + 1, '>') orelse break;
            const tag = xml[i + 1 .. end];
            if (tag.len != 0 and (tag[0] == '!' or tag[0] == '?')) {
                // comment / declaration / CDATA: CDATA carries text
                if (std.mem.startsWith(u8, tag, "![CDATA[")) {
                    const body = tag["![CDATA[".len..];
                    try out.appendSlice(arena, body);
                }
            } else if (tag.len != 0 and tag[0] != '/') {
                if (tagBreak(tag)) |ch| try out.append(arena, ch);
            }
            i = end + 1;
        } else if (c == '&') {
            const semi = std.mem.indexOfScalarPos(u8, xml, i + 1, ';');
            if (semi) |s| {
                if (s - i <= 10) {
                    try appendEntity(arena, out, xml[i + 1 .. s]);
                    i = s + 1;
                    continue;
                }
            }
            try out.append(arena, '&');
            i += 1;
        } else {
            const stop = blk: {
                var j = i;
                while (j < xml.len and xml[j] != '<' and xml[j] != '&') j += 1;
                break :blk j;
            };
            try out.appendSlice(arena, xml[i..stop]);
            i = stop;
        }
    }
}

fn finish(arena: std.mem.Allocator, raw: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var nl: usize = 0;
    var line: std.ArrayList(u8) = .empty;
    const flush = struct {
        fn f(a: std.mem.Allocator, dst: *std.ArrayList(u8), ln: *std.ArrayList(u8), blanks: *usize) !void {
            const t = std.mem.trimEnd(u8, ln.items, " \t\r");
            if (t.len == 0) {
                if (dst.items.len != 0) {
                    blanks.* += 1;
                    if (blanks.* <= 1) try dst.append(a, '\n');
                }
                ln.clearRetainingCapacity();
                return;
            }
            blanks.* = 0;
            try dst.appendSlice(a, t);
            try dst.append(a, '\n');
            ln.clearRetainingCapacity();
        }
    }.f;
    for (raw) |c| {
        if (out.items.len > text_cap) break;
        if (c == '\n') {
            try flush(arena, &out, &line, &nl);
        } else if (c == '\r') {} else {
            try line.append(arena, c);
        }
    }
    if (line.items.len != 0) try flush(arena, &out, &line, &nl);
    return out.toOwnedSlice(arena);
}

//MARK: - Pure PDF text extraction here... OCR what's that?

fn pdfText(arena: std.mem.Allocator, b: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (i + 6 <= b.len) {
        const s = std.mem.indexOfPos(u8, b, i, "stream") orelse break;
        var data_start = s + 6;
        if (data_start < b.len and b[data_start] == '\r') data_start += 1;
        if (data_start < b.len and b[data_start] == '\n') data_start += 1;
        const e = std.mem.indexOfPos(u8, b, data_start, "endstream") orelse break;
        var data = b[data_start..e];
        if (data.len != 0 and data[data.len - 1] == '\n') data = data[0 .. data.len - 1];
        if (data.len != 0 and data[data.len - 1] == '\r') data = data[0 .. data.len - 1];

        const dec: []const u8 = inflate(arena, data, .zlib) catch data; //HACK: - Most  streams are FlateDecode (zlib). If decodes, use else treat bytes as plain content
        try pdfContentText(arena, dec, &out);
        i = e + 9;
    }
    if (out.items.len == 0) {
        // Uncompressed content streams outside our scan: last resort, scan whole.
        try pdfContentText(arena, b, &out);
    }
    return finish(arena, out.items);
}

fn pdfContentText(arena: std.mem.Allocator, s: []const u8, out: *std.ArrayList(u8)) !void {
    var i: usize = 0;
    var in_text = false;
    while (i < s.len) {
        const c = s[i];
        if (c == 'B' and i + 2 < s.len and s[i + 1] == 'T' and !isAlpha(s[i + 2])) {
            in_text = true;
            try out.append(arena, '\n');
            i += 2;
            continue;
        }
        if (c == 'E' and i + 2 < s.len and s[i + 1] == 'T' and !isAlpha(s[i + 2])) {
            in_text = false;
            i += 2;
            continue;
        }
        if (c == '(') {
            const decoded = pdfLiteral(arena, s, &i) catch break;
            if (in_text) try out.appendSlice(arena, decoded);
            continue;
        }
        if (c == '<' and i + 1 < s.len and s[i + 1] != '<') {
            const decoded = pdfHex(arena, s, &i) catch break;
            if (in_text) try out.appendSlice(arena, decoded);
            continue;
        }
        i += 1;
    }
}

fn isAlpha(c: u8) bool {
    return (c >= 'A' and c <= 'Z') or (c >= 'a' and c <= 'z');
}

fn pdfLiteral(arena: std.mem.Allocator, s: []const u8, i: *usize) ![]const u8 {
    i.* += 1; // skip '('
    var out: std.ArrayList(u8) = .empty;
    var depth: usize = 1;
    while (i.* < s.len) {
        const c = s[i.*];
        i.* += 1;
        switch (c) {
            '(' => {
                depth += 1;
                try out.append(arena, '(');
            },
            ')' => {
                depth -= 1;
                if (depth == 0) break;
                try out.append(arena, ')');
            },
            '\\' => {
                if (i.* >= s.len) break;
                const e = s[i.*];
                i.* += 1;
                switch (e) {
                    'n' => try out.append(arena, '\n'),
                    'r' => try out.append(arena, '\r'),
                    't' => try out.append(arena, '\t'),
                    'b' => try out.append(arena, 8),
                    'f' => try out.append(arena, 12),
                    '(' => try out.append(arena, '('),
                    ')' => try out.append(arena, ')'),
                    '\\' => try out.append(arena, '\\'),
                    '\n' => {},
                    '\r' => {},
                    '0'...'7' => {
                        var v: u32 = e - '0';
                        var n: usize = 1;
                        while (n < 3 and i.* < s.len and s[i.*] >= '0' and s[i.*] <= '7') : (n += 1) {
                            v = v * 8 + (s[i.*] - '0');
                            i.* += 1;
                        }
                        try out.append(arena, @intCast(v & 0xff));
                    },
                    else => try out.append(arena, e),
                }
            },
            else => try out.append(arena, c),
        }
    }
    return out.toOwnedSlice(arena);
}

fn pdfHex(arena: std.mem.Allocator, s: []const u8, i: *usize) ![]const u8 {
    i.* += 1; // skip '<'
    var out: std.ArrayList(u8) = .empty;
    var hi: ?u8 = null;
    while (i.* < s.len and s[i.*] != '>') : (i.* += 1) {
        const d = hexVal(s[i.*]) orelse continue;
        if (hi) |h| {
            try out.append(arena, (h << 4) | d);
            hi = null;
        } else hi = d;
    }
    if (i.* < s.len) i.* += 1; // skip '>'
    //FIXME: UTF-16BE with BOM -> decode; otherwise treat as Latin-1 bytes
    if (out.items.len >= 2 and out.items[0] == 0xFE and out.items[1] == 0xFF) {
        var u: std.ArrayList(u8) = .empty;
        var j: usize = 2;
        while (j + 1 < out.items.len) : (j += 2) {
            const cp: u21 = (@as(u21, out.items[j]) << 8) | out.items[j + 1];
            var buf: [4]u8 = undefined;
            const n = std.unicode.utf8Encode(cp, &buf) catch continue;
            try u.appendSlice(arena, buf[0..n]);
        }
        return u.toOwnedSlice(arena);
    }
    return out.toOwnedSlice(arena);
}

fn hexVal(c: u8) ?u8 {
    return switch (c) {
        '0'...'9' => c - '0',
        'a'...'f' => c - 'a' + 10,
        'A'...'F' => c - 'A' + 10,
        else => null,
    };
}

const rtf_dests = [_][]const u8{
    "fonttbl",   "colortbl",           "stylesheet",        "info",      "pict",
    "object",    "header",             "footer",            "headerl",   "headerr",
    "footerl",   "footerr",            "footnote",          "field",     "filetbl",
    "revtbl",    "listtable",          "listoverridetable", "xmlnstbl",  "generator",
    "creatim",   "revtim",             "printim",           "comment",   "nonshppict",
    "themedata", "colorschememapping", "latentstyles",      "datastore", "pgptbl",
}; //TODO - AI generated list of RTF supported formats

fn isRtfDest(b: []const u8, i: usize) bool {
    if (i >= b.len or b[i] != '\\') return false;
    const j = i + 1;
    if (j < b.len and b[j] == '*') return true;
    var k = j;
    while (k < b.len and isAlpha(b[k])) k += 1;
    const w = b[j..k];
    for (rtf_dests) |d| if (std.mem.eql(u8, d, w)) return true;
    return false;
}

fn rtfText(arena: std.mem.Allocator, b: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    var skip: usize = 0; // inside an ignorable destination group
    while (i < b.len) {
        const c = b[i];
        if (c == '{') {
            if (skip > 0) {
                skip += 1;
            } else if (i + 1 < b.len and isRtfDest(b, i + 1)) {
                skip = 1;
            }
            i += 1;
            continue;
        }
        if (c == '}') {
            if (skip > 0) skip -= 1;
            i += 1;
            continue;
        }
        if (skip > 0) {
            i += 1;
            continue;
        }
        if (c == '\\') {
            i += 1;
            if (i >= b.len) break;
            const e = b[i];
            if (e == '\'') {
                if (i + 2 < b.len) {
                    const v = (hexVal(b[i + 1]) orelse 0) << 4 | (hexVal(b[i + 2]) orelse 0);
                    try out.append(arena, v);
                    i += 3;
                } else i += 1;
            } else if (isAlpha(e)) {
                var j = i;
                while (j < b.len and isAlpha(b[j])) j += 1;
                const word = b[i..j];
                var k = j;
                while (k < b.len and (b[k] == '-' or (b[k] >= '0' and b[k] <= '9'))) k += 1;
                if (std.mem.eql(u8, word, "par") or std.mem.eql(u8, word, "line")) {
                    try out.append(arena, '\n');
                } else if (std.mem.eql(u8, word, "tab")) {
                    try out.append(arena, '\t');
                }
                if (k < b.len and b[k] == ' ') k += 1;
                i = k;
            } else {
                if (e == '{' or e == '}' or e == '\\') try out.append(arena, e);
                i += 1;
            }
        } else {
            try out.append(arena, c);
            i += 1;
        }
    }
    return finish(arena, out.items);
}
