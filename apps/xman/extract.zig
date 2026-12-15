// TODO extract.zig — read-only text extraction for document containers like EPUB, DOC(whatever)X etc
const std = @import("std");
const kits = @import("kits");

pub const Kind = enum { docx, pptx, xlsx, odt, epub, pdf, rtf };

pub const Page = struct {
    title: []const u8,
    markdown: []const u8,
};

pub const Document = struct { pages: []const Page };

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

//TODO Format JSON/JSONL for display only
pub fn isJsonPath(path: []const u8) bool {
    const dot = std.mem.lastIndexOfScalar(u8, path, '.') orelse return false;
    const ext = path[dot + 1 ..];
    return std.ascii.eqlIgnoreCase(ext, "json") or
        std.ascii.eqlIgnoreCase(ext, "jsonc") or
        std.ascii.eqlIgnoreCase(ext, "jsonl");
}

pub fn formatJsonPath(arena: std.mem.Allocator, path: []const u8, source: []const u8) ![]const u8 {
    const dot = std.mem.lastIndexOfScalar(u8, path, '.') orelse return source;
    const ext = path[dot + 1 ..];
    if (std.ascii.eqlIgnoreCase(ext, "jsonl")) return formatJsonLines(arena, source);
    if (!std.ascii.eqlIgnoreCase(ext, "json") and !std.ascii.eqlIgnoreCase(ext, "jsonc")) return source;
    const pretty = (try prettyJsonRecord(arena, source)) orelse return source;
    return std.fmt.allocPrint(arena, "{s}\n", .{pretty});
}

fn prettyJsonRecord(arena: std.mem.Allocator, source: []const u8) !?[]const u8 {
    const trimmed = std.mem.trim(u8, source, " \t\r\n");
    if (trimmed.len == 0) return null;
    const parsed = std.json.parseFromSlice(std.json.Value, arena, trimmed, .{}) catch return null;
    defer parsed.deinit();
    return try std.json.Stringify.valueAlloc(arena, parsed.value, .{ .whitespace = .indent_2 });
}

fn formatJsonLines(arena: std.mem.Allocator, source: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var lines = std.mem.splitScalar(u8, source, '\n');
    var wrote_record = false;
    while (lines.next()) |line| {
        if (std.mem.trim(u8, line, " \t\r").len == 0) continue;
        if (wrote_record) try out.appendSlice(arena, "\n\n");
        if (try prettyJsonRecord(arena, line)) |pretty| {
            try out.appendSlice(arena, pretty);
        } else {
            try out.appendSlice(arena, line);
        }
        wrote_record = true;
    }
    if (!wrote_record) return source;
    if (std.mem.endsWith(u8, source, "\n")) try out.append(arena, '\n');
    return out.toOwnedSlice(arena);
}

const inflate_cap: usize = 64 << 20;
const text_cap: usize = 16 << 20;

//FIXME Recognise a container by magic bytes. Cheap; no allocation.
pub fn sniff(b: []const u8) ?Kind {
    if (b.len >= 4 and std.mem.eql(u8, b[0..4], "%PDF")) return .pdf;
    const start = std.mem.trimStart(u8, b, "\xef\xbb\xbf \t\r\n");
    if (start.len >= 5 and std.mem.eql(u8, start[0..5], "{\\rtf")) return .rtf;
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
    return renderDocumentMarkdown(arena, try document(arena, b, kind));
}

pub fn document(arena: std.mem.Allocator, b: []const u8, kind: Kind) !Document {
    kits.dbg("extract: {s} ({d} bytes)\n", .{ kindName(kind), b.len });
    return switch (kind) {
        .docx => docxDocument(arena, b),
        .pptx => pptxDocument(arena, b),
        .xlsx => xlsxDocument(arena, b),
        .pdf => pdfDocument(arena, b),
        .odt => singlePage(arena, "Document", try zippedText(arena, b, &.{"content.xml"})),
        .epub => singlePage(arena, "Book", try zippedGlob(arena, b, "", ".xhtml", false)),
        .rtf => singlePage(arena, "Document", try rtfText(arena, b)),
    };
}

pub fn renderDocumentMarkdown(arena: std.mem.Allocator, doc: Document) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    for (doc.pages, 0..) |page, index| {
        if (index != 0) try out.appendSlice(arena, "\n---\n\n");
        if (page.title.len != 0) {
            try out.appendSlice(arena, "# ");
            try out.appendSlice(arena, page.title);
            try out.appendSlice(arena, "\n\n");
        }
        try out.appendSlice(arena, page.markdown);
        if (page.markdown.len != 0 and page.markdown[page.markdown.len - 1] != '\n') try out.append(arena, '\n');
    }
    return out.toOwnedSlice(arena);
}

fn singlePage(arena: std.mem.Allocator, title: []const u8, markdown: []const u8) !Document {
    const pages = try arena.alloc(Page, 1);
    pages[0] = .{ .title = title, .markdown = markdown };
    return .{ .pages = pages };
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

test "JSON files are pretty-printed without changing their source" {
    var state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer state.deinit();
    const a = state.allocator();
    const source = "{\"name\":\"xman\",\"enabled\":true,\"items\":[1,2]}";
    const formatted = try formatJsonPath(a, "random.json", source);
    try std.testing.expectEqualStrings(
        "{\n  \"name\": \"xman\",\n  \"enabled\": true,\n  \"items\": [\n    1,\n    2\n  ]\n}\n",
        formatted,
    );
}

test "JSONL records are formatted independently and invalid records survive" {
    var state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer state.deinit();
    const a = state.allocator();
    const formatted = try formatJsonPath(a, "events.jsonl", "{\"a\":1}\nnot-json\n{\"b\":true}\n");
    try std.testing.expectEqualStrings(
        "{\n  \"a\": 1\n}\n\nnot-json\n\n{\n  \"b\": true\n}\n",
        formatted,
    );
    try std.testing.expect(isJsonPath("/data/random.JSONL"));
    try std.testing.expect(!isJsonPath("/data/random.txt"));
}

test "malformed JSON falls back to its original bytes" {
    var state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer state.deinit();
    const source = "{not valid json";
    const formatted = try formatJsonPath(state.allocator(), "bad.json", source);
    try std.testing.expectEqualStrings(source, formatted);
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
        if (by_number) {
            try pptxSlideToText(arena, raw, &out);
        } else {
            try xmlToText(arena, raw, &out);
        }
    }
    return finish(arena, out.items);
}

fn xmlQName(tag: []const u8) []const u8 {
    const name = if (std.mem.startsWith(u8, tag, "/")) tag[1..] else tag;
    var end: usize = 0;
    while (end < name.len and name[end] != ' ' and name[end] != '\t' and name[end] != '/' and name[end] != '\r' and name[end] != '\n') end += 1;
    return name[0..end];
}

fn pptxSlideToText(arena: std.mem.Allocator, xml: []const u8, out: *std.ArrayList(u8)) !void {
    var in_text = false;
    var i: usize = 0;
    while (i < xml.len) {
        if (xml[i] == '<') {
            const end = std.mem.indexOfScalarPos(u8, xml, i + 1, '>') orelse break;
            const tag = xml[i + 1 .. end];
            const closing = std.mem.startsWith(u8, tag, "/");
            const name = xmlQName(tag);
            if (std.mem.eql(u8, name, "a:t")) {
                in_text = !closing;
            } else if (closing and std.mem.eql(u8, name, "a:p")) {
                if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
            } else if (!closing and std.mem.eql(u8, name, "a:br") and out.items.len != 0 and out.items[out.items.len - 1] != '\n') {
                try out.append(arena, '\n');
            }
            i = end + 1;
        } else if (xml[i] == '&') {
            const semi = std.mem.indexOfScalarPos(u8, xml, i + 1, ';');
            if (semi) |s| {
                if (s - i <= 10) {
                    if (in_text) try appendEntity(arena, out, xml[i + 1 .. s]);
                    i = s + 1;
                    continue;
                }
            }
            if (in_text) try out.append(arena, '&');
            i += 1;
        } else {
            var stop = i;
            while (stop < xml.len and xml[stop] != '<' and xml[stop] != '&') stop += 1;
            if (in_text) try out.appendSlice(arena, xml[i..stop]);
            i = stop;
        }
    }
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
    const name = if (std.mem.startsWith(u8, tag, "/")) tag[1..] else tag;
    var end: usize = 0;
    while (end < name.len and name[end] != ' ' and name[end] != '\t' and name[end] != '/' and name[end] != '\r' and name[end] != '\n') end += 1;
    const t = name[0..end];
    const colon = std.mem.lastIndexOfScalar(u8, t, ':') orelse return t;
    return t[colon + 1 ..];
}

const XmlElement = struct { tag: []const u8, inner: []const u8, after: usize };

fn xmlNextElement(xml: []const u8, wanted: []const u8, from: usize, limit: usize) ?XmlElement {
    var pos = from;
    const stop = @min(limit, xml.len);
    while (pos < stop) {
        const open = std.mem.indexOfScalarPos(u8, xml[0..stop], pos, '<') orelse return null;
        const close = std.mem.indexOfScalarPos(u8, xml[0..stop], open + 1, '>') orelse return null;
        const tag = xml[open + 1 .. close];
        const is_closing = tag.len != 0 and tag[0] == '/';
        const is_special = tag.len != 0 and (tag[0] == '!' or tag[0] == '?');
        if (!is_closing and !is_special and std.mem.eql(u8, localName(tag), wanted)) {
            if (std.mem.endsWith(u8, tag, "/")) return .{ .tag = tag, .inner = "", .after = close + 1 };
            var depth: usize = 1;
            var scan = close + 1;
            while (scan < stop) {
                const next_open = std.mem.indexOfScalarPos(u8, xml[0..stop], scan, '<') orelse return null;
                const next_close = std.mem.indexOfScalarPos(u8, xml[0..stop], next_open + 1, '>') orelse return null;
                const next = xml[next_open + 1 .. next_close];
                if (std.mem.eql(u8, localName(next), wanted)) {
                    if (next.len != 0 and next[0] == '/') {
                        depth -= 1;
                        if (depth == 0) return .{ .tag = tag, .inner = xml[close + 1 .. next_open], .after = next_close + 1 };
                    } else if (!std.mem.endsWith(u8, next, "/")) {
                        depth += 1;
                    }
                }
                scan = next_close + 1;
            }
            return null;
        }
        pos = close + 1;
    }
    return null;
}

fn xmlAttribute(tag: []const u8, wanted: []const u8) ?[]const u8 {
    var pos: usize = 0;
    while (pos < tag.len and !std.ascii.isWhitespace(tag[pos])) pos += 1;
    while (pos < tag.len) {
        while (pos < tag.len and (std.ascii.isWhitespace(tag[pos]) or tag[pos] == '/')) pos += 1;
        const start = pos;
        while (pos < tag.len and !std.ascii.isWhitespace(tag[pos]) and tag[pos] != '=' and tag[pos] != '/') pos += 1;
        if (start == pos) break;
        const key = tag[start..pos];
        while (pos < tag.len and std.ascii.isWhitespace(tag[pos])) pos += 1;
        if (pos >= tag.len or tag[pos] != '=') continue;
        pos += 1;
        while (pos < tag.len and std.ascii.isWhitespace(tag[pos])) pos += 1;
        if (pos >= tag.len or (tag[pos] != '\'' and tag[pos] != '"')) continue;
        const quote = tag[pos];
        pos += 1;
        const value_start = pos;
        while (pos < tag.len and tag[pos] != quote) pos += 1;
        const value = tag[value_start..pos];
        if (std.mem.eql(u8, key, wanted)) return value;
        if (pos < tag.len) pos += 1;
    }
    return null;
}

fn xmlTextOnly(arena: std.mem.Allocator, xml: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var pos: usize = 0;
    while (pos < xml.len) {
        if (xml[pos] == '<') {
            const end = std.mem.indexOfScalarPos(u8, xml, pos + 1, '>') orelse break;
            pos = end + 1;
        } else if (xml[pos] == '&') {
            if (std.mem.indexOfScalarPos(u8, xml, pos + 1, ';')) |semi| {
                if (semi - pos <= 10) {
                    try appendEntity(arena, &out, xml[pos + 1 .. semi]);
                    pos = semi + 1;
                    continue;
                }
            }
            try out.append(arena, xml[pos]);
            pos += 1;
        } else {
            const end = std.mem.indexOfAnyPos(u8, xml, pos, "<&") orelse xml.len;
            try out.appendSlice(arena, xml[pos..end]);
            pos = end;
        }
    }
    return out.toOwnedSlice(arena);
}

fn appendMarkdownText(arena: std.mem.Allocator, out: *std.ArrayList(u8), text: []const u8) !void {
    for (text) |ch| switch (ch) {
        '|' => try out.appendSlice(arena, "\\|"),
        '\r' => {},
        '\n' => try out.appendSlice(arena, "<br>"),
        else => try out.append(arena, ch),
    };
}

fn relationshipTarget(arena: std.mem.Allocator, xml: []const u8, id: []const u8, base: []const u8) !?[]const u8 {
    var pos: usize = 0;
    while (xmlNextElement(xml, "Relationship", pos, xml.len)) |rel| {
        pos = rel.after;
        const rel_id = xmlAttribute(rel.tag, "Id") orelse continue;
        if (!std.mem.eql(u8, rel_id, id)) continue;
        const target = xmlAttribute(rel.tag, "Target") orelse return null;
        return try normalizeZipPath(arena, base, target);
    }
    return null;
}

fn normalizeZipPath(arena: std.mem.Allocator, base: []const u8, target: []const u8) ![]const u8 {
    var parts: std.ArrayList([]const u8) = .empty;
    if (target.len == 0 or target[0] != '/') {
        var base_parts = std.mem.splitScalar(u8, base, '/');
        while (base_parts.next()) |part| if (part.len != 0) try parts.append(arena, part);
    }
    var target_parts = std.mem.splitScalar(u8, target, '/');
    while (target_parts.next()) |part| {
        if (part.len == 0 or std.mem.eql(u8, part, ".")) continue;
        if (std.mem.eql(u8, part, "..")) {
            if (parts.items.len != 0) _ = parts.pop();
        } else try parts.append(arena, part);
    }
    var out: std.ArrayList(u8) = .empty;
    for (parts.items, 0..) |part, i| {
        if (i != 0) try out.append(arena, '/');
        try out.appendSlice(arena, part);
    }
    return out.toOwnedSlice(arena);
}

fn sharedStrings(arena: std.mem.Allocator, entries: []const ZipEntry, b: []const u8) ![][]const u8 {
    const entry = zipFind(entries, "xl/sharedStrings.xml") orelse return &.{};
    const xml = try zipEntryBytes(arena, b, entry);
    var strings: std.ArrayList([]const u8) = .empty;
    var pos: usize = 0;
    while (xmlNextElement(xml, "si", pos, xml.len)) |si| {
        pos = si.after;
        try strings.append(arena, try xmlTextOnly(arena, si.inner));
    }
    return strings.toOwnedSlice(arena);
}

fn cellColumn(ref: []const u8) ?usize {
    var value: usize = 0;
    var digits_seen = false;
    for (ref) |c| {
        if (std.ascii.isAlphabetic(c)) {
            if (digits_seen) return null;
            const upper = std.ascii.toUpper(c);
            value = value * 26 + (upper - 'A' + 1);
        } else if (std.ascii.isDigit(c)) {
            digits_seen = true;
        } else return null;
    }
    return if (value == 0) null else value - 1;
}

fn cellValue(arena: std.mem.Allocator, cell: XmlElement, strings: []const []const u8) ![]const u8 {
    const kind = xmlAttribute(cell.tag, "t") orelse "";
    if (std.mem.eql(u8, kind, "inlineStr")) return xmlTextOnly(arena, cell.inner);
    if (xmlNextElement(cell.inner, "v", 0, cell.inner.len)) |value| {
        const raw = std.mem.trim(u8, try xmlTextOnly(arena, value.inner), " \t\r\n");
        if (std.mem.eql(u8, kind, "s") or (kind.len == 0 and xmlAttribute(cell.tag, "r") == null)) {
            const index = std.fmt.parseInt(usize, raw, 10) catch return "";
            return if (index < strings.len) strings[index] else "";
        }
        return raw;
    }
    return "";
}

fn worksheetRows(arena: std.mem.Allocator, xml: []const u8, strings: []const []const u8) ![][]const []const u8 {
    var rows: std.ArrayList([]const []const u8) = .empty;
    var row_pos: usize = 0;
    while (xmlNextElement(xml, "row", row_pos, xml.len)) |row| {
        row_pos = row.after;
        var cells: std.ArrayList([]const u8) = .empty;
        var cell_pos: usize = 0;
        var sequential_col: usize = 0;
        while (xmlNextElement(row.inner, "c", cell_pos, row.inner.len)) |cell| {
            cell_pos = cell.after;
            const col = if (xmlAttribute(cell.tag, "r")) |ref| cellColumn(ref) orelse sequential_col else sequential_col;
            while (cells.items.len <= col) try cells.append(arena, "");
            cells.items[col] = try cellValue(arena, cell, strings);
            sequential_col = col + 1;
        }
        try rows.append(arena, try cells.toOwnedSlice(arena));
    }
    return rows.toOwnedSlice(arena);
}

fn appendTableRow(arena: std.mem.Allocator, out: *std.ArrayList(u8), row: []const []const u8, columns: usize) !void {
    try out.append(arena, '|');
    for (0..columns) |col| {
        try out.append(arena, ' ');
        if (col < row.len) try appendMarkdownText(arena, out, row[col]);
        try out.appendSlice(arena, " |");
    }
    try out.append(arena, '\n');
}

fn sheetMarkdown(arena: std.mem.Allocator, rows: []const []const []const u8) ![]const u8 {
    if (rows.len == 0) return "*No cells in this sheet.*\n";
    var columns: usize = 0;
    for (rows) |row| columns = @max(columns, row.len);
    if (columns == 0) return "*No cells in this sheet.*\n";

    var header: std.ArrayList([]const u8) = .empty;
    for (0..columns) |col| {
        if (col < rows[0].len and rows[0][col].len != 0) {
            try header.append(arena, rows[0][col]);
        } else {
            try header.append(arena, try std.fmt.allocPrint(arena, "Column {d}", .{col + 1}));
        }
    }

    var out: std.ArrayList(u8) = .empty;
    try appendTableRow(arena, &out, header.items, columns);
    try out.append(arena, '|');
    for (0..columns) |_| try out.appendSlice(arena, " --- |");
    try out.append(arena, '\n');
    for (rows[1..]) |row| try appendTableRow(arena, &out, row, columns);
    return out.toOwnedSlice(arena);
}

fn xlsxDocument(arena: std.mem.Allocator, b: []const u8) !Document {
    const entries = try zipEntries(arena, b);
    const workbook_entry = zipFind(entries, "xl/workbook.xml") orelse return error.BadWorkbook;
    const workbook = try zipEntryBytes(arena, b, workbook_entry);
    const rels = if (zipFind(entries, "xl/_rels/workbook.xml.rels")) |entry|
        try zipEntryBytes(arena, b, entry)
    else
        "";
    const strings = try sharedStrings(arena, entries, b);
    var pages: std.ArrayList(Page) = .empty;
    var pos: usize = 0;
    while (xmlNextElement(workbook, "sheet", pos, workbook.len)) |sheet| {
        pos = sheet.after;
        const name = xmlAttribute(sheet.tag, "name") orelse "Sheet";
        const relation_id = xmlAttribute(sheet.tag, "r:id") orelse xmlAttribute(sheet.tag, "id");
        var path: ?[]const u8 = null;
        if (relation_id) |id| path = try relationshipTarget(arena, rels, id, "xl");
        if (path == null) {
            const sheet_id = xmlAttribute(sheet.tag, "sheetId") orelse "1";
            path = try std.fmt.allocPrint(arena, "xl/worksheets/sheet{s}.xml", .{sheet_id});
        }
        const worksheet = zipFind(entries, path.?) orelse continue;
        const xml = try zipEntryBytes(arena, b, worksheet);
        const rows = try worksheetRows(arena, xml, strings);
        try pages.append(arena, .{ .title = name, .markdown = try sheetMarkdown(arena, rows) });
    }
    if (pages.items.len == 0) try pages.append(arena, .{ .title = "Sheet 1", .markdown = "*No readable worksheet found.*\n" });
    return .{ .pages = try pages.toOwnedSlice(arena) };
}

const DocxStyle = struct { id: []const u8, level: u8 };

fn headingNumber(text: []const u8) ?u8 {
    var i = text.len;
    while (i > 0 and std.ascii.isDigit(text[i - 1])) : (i -= 1) {}
    if (i == text.len or i == 0) return null;
    const number = std.fmt.parseInt(u8, text[i..], 10) catch return null;
    return if (number > 0 and number <= 6) number else null;
}

fn docxStyles(arena: std.mem.Allocator, entries: []const ZipEntry, b: []const u8) ![]DocxStyle {
    const style_entry = zipFind(entries, "word/styles.xml") orelse return &.{};
    const xml = try zipEntryBytes(arena, b, style_entry);
    var styles: std.ArrayList(DocxStyle) = .empty;
    var pos: usize = 0;
    while (xmlNextElement(xml, "style", pos, xml.len)) |style| {
        pos = style.after;
        if (xmlAttribute(style.tag, "w:type")) |kind| {
            if (!std.mem.eql(u8, kind, "paragraph")) continue;
        }
        const id = xmlAttribute(style.tag, "w:styleId") orelse continue;
        var level = headingNumber(id);
        if (xmlNextElement(style.inner, "name", 0, style.inner.len)) |name| {
            if (xmlAttribute(name.tag, "w:val")) |value| {
                if (headingNumber(value)) |from_name| level = from_name;
            }
        }
        if (xmlNextElement(style.inner, "outlineLvl", 0, style.inner.len)) |outline| {
            if (xmlAttribute(outline.tag, "w:val")) |value| {
                const zero_based = std.fmt.parseInt(u8, value, 10) catch 255;
                if (zero_based < 6) level = zero_based + 1;
            }
        }
        if (level) |heading| try styles.append(arena, .{ .id = id, .level = heading });
    }
    return styles.toOwnedSlice(arena);
}

fn docxHeadingLevel(arena: std.mem.Allocator, paragraph: []const u8, styles: []const DocxStyle) !u8 {
    if (xmlNextElement(paragraph, "pPr", 0, paragraph.len)) |props| {
        if (xmlNextElement(props.inner, "outlineLvl", 0, props.inner.len)) |outline| {
            if (xmlAttribute(outline.tag, "w:val")) |value| {
                const zero_based = std.fmt.parseInt(u8, value, 10) catch 255;
                if (zero_based < 6) return zero_based + 1;
            }
        }
        if (xmlNextElement(props.inner, "pStyle", 0, props.inner.len)) |style| {
            if (xmlAttribute(style.tag, "w:val")) |style_id| {
                for (styles) |candidate| if (std.mem.eql(u8, style_id, candidate.id)) return candidate.level;
                if (headingNumber(style_id)) |level| return level;
            }
        }
    }
    _ = arena;
    return 0;
}

fn docxParagraphText(arena: std.mem.Allocator, xml: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var in_text = false;
    var pos: usize = 0;
    while (pos < xml.len) {
        if (xml[pos] == '<') {
            const end = std.mem.indexOfScalarPos(u8, xml, pos + 1, '>') orelse break;
            const tag = xml[pos + 1 .. end];
            const closing = tag.len != 0 and tag[0] == '/';
            const name = localName(tag);
            if (std.mem.eql(u8, name, "t")) {
                in_text = !closing;
            } else if (!closing and std.mem.eql(u8, name, "tab")) {
                try out.append(arena, '\t');
            } else if (!closing and std.mem.eql(u8, name, "lastRenderedPageBreak")) {
                try out.append(arena, 0x0c);
            } else if (!closing and std.mem.eql(u8, name, "br")) {
                const break_type = xmlAttribute(tag, "w:type") orelse "textWrapping";
                try out.append(arena, if (std.mem.eql(u8, break_type, "page")) 0x0c else '\n');
            }
            pos = end + 1;
        } else if (in_text and xml[pos] == '&') {
            if (std.mem.indexOfScalarPos(u8, xml, pos + 1, ';')) |semi| {
                if (semi - pos <= 10) {
                    try appendEntity(arena, &out, xml[pos + 1 .. semi]);
                    pos = semi + 1;
                    continue;
                }
            }
            try out.append(arena, xml[pos]);
            pos += 1;
        } else {
            const next = std.mem.indexOfAnyPos(u8, xml, pos, "<&") orelse xml.len;
            if (in_text) try out.appendSlice(arena, xml[pos..next]);
            pos = next;
        }
    }
    return std.mem.trim(u8, try out.toOwnedSlice(arena), " \t\r\n");
}

fn appendMarkdownParagraph(arena: std.mem.Allocator, out: *std.ArrayList(u8), text: []const u8, level: u8) !void {
    if (text.len == 0) return;
    if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
    try out.append(arena, '\n');
    if (level > 0) {
        for (0..level) |_| try out.append(arena, '#');
        try out.append(arena, ' ');
    }
    try out.appendSlice(arena, text);
    try out.append(arena, '\n');
}

fn pageTitle(arena: std.mem.Allocator, index: usize) ![]const u8 {
    return std.fmt.allocPrint(arena, "Page {d}", .{index + 1});
}

fn docxDocument(arena: std.mem.Allocator, b: []const u8) !Document {
    const entries = try zipEntries(arena, b);
    const document_entry = zipFind(entries, "word/document.xml") orelse return error.BadDocument;
    const xml = try zipEntryBytes(arena, b, document_entry);
    const styles = try docxStyles(arena, entries, b);
    var pages: std.ArrayList(Page) = .empty;
    var body: std.ArrayList(u8) = .empty;
    var page_no: usize = 0;
    var pos: usize = 0;

    const finish_page = struct {
        fn f(a: std.mem.Allocator, pages_out: *std.ArrayList(Page), contents: *std.ArrayList(u8), number: *usize) !void {
            try pages_out.append(a, .{ .title = try pageTitle(a, number.*), .markdown = try contents.toOwnedSlice(a) });
            contents.* = .empty;
            number.* += 1;
        }
    }.f;

    while (xmlNextElement(xml, "p", pos, xml.len)) |paragraph| {
        pos = paragraph.after;
        const text = try docxParagraphText(arena, paragraph.inner);
        const level = try docxHeadingLevel(arena, paragraph.inner, styles);
        var segments = std.mem.splitScalar(u8, text, 0x0c);
        var segment_index: usize = 0;
        while (segments.next()) |segment| : (segment_index += 1) {
            try appendMarkdownParagraph(arena, &body, segment, level);
            if (segment_index + 1 < std.mem.count(u8, text, "\x0c") + 1) try finish_page(arena, &pages, &body, &page_no);
        }
        if (std.mem.endsWith(u8, text, "\x0c")) try finish_page(arena, &pages, &body, &page_no);
    }
    if (body.items.len != 0 or pages.items.len == 0) try finish_page(arena, &pages, &body, &page_no);
    return .{ .pages = try pages.toOwnedSlice(arena) };
}

fn drawingParagraphText(arena: std.mem.Allocator, xml: []const u8) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var in_text = false;
    var pos: usize = 0;
    while (pos < xml.len) {
        if (xml[pos] == '<') {
            const end = std.mem.indexOfScalarPos(u8, xml, pos + 1, '>') orelse break;
            const tag = xml[pos + 1 .. end];
            const closing = tag.len != 0 and tag[0] == '/';
            const name = localName(tag);
            if (std.mem.eql(u8, name, "t")) {
                in_text = !closing;
            } else if (!closing and std.mem.eql(u8, name, "br")) {
                try out.append(arena, '\n');
            }
            pos = end + 1;
        } else if (in_text and xml[pos] == '&') {
            if (std.mem.indexOfScalarPos(u8, xml, pos + 1, ';')) |semi| {
                if (semi - pos <= 10) {
                    try appendEntity(arena, &out, xml[pos + 1 .. semi]);
                    pos = semi + 1;
                    continue;
                }
            }
            try out.append(arena, xml[pos]);
            pos += 1;
        } else {
            const next = std.mem.indexOfAnyPos(u8, xml, pos, "<&") orelse xml.len;
            if (in_text) try out.appendSlice(arena, xml[pos..next]);
            pos = next;
        }
    }
    return std.mem.trim(u8, try out.toOwnedSlice(arena), " \t\r\n");
}

fn pptxSlide(arena: std.mem.Allocator, xml: []const u8, slide_no: usize) !Page {
    var title: ?[]const u8 = null;
    var body: std.ArrayList(u8) = .empty;
    var shape_pos: usize = 0;
    while (xmlNextElement(xml, "sp", shape_pos, xml.len)) |shape| {
        shape_pos = shape.after;
        const placeholder = if (xmlNextElement(shape.inner, "ph", 0, shape.inner.len)) |ph|
            (xmlAttribute(ph.tag, "type") orelse "")
        else
            "";
        var paragraph_pos: usize = 0;
        const tx_body = xmlNextElement(shape.inner, "txBody", 0, shape.inner.len) orelse continue;
        while (xmlNextElement(tx_body.inner, "p", paragraph_pos, tx_body.inner.len)) |paragraph| {
            paragraph_pos = paragraph.after;
            const text = try drawingParagraphText(arena, paragraph.inner);
            if (text.len == 0) continue;
            if (std.mem.eql(u8, placeholder, "title") or std.mem.eql(u8, placeholder, "ctrTitle")) {
                if (title == null) title = text;
            } else if (std.mem.eql(u8, placeholder, "subTitle")) {
                try appendMarkdownParagraph(arena, &body, text, 2);
            } else {
                try appendMarkdownParagraph(arena, &body, text, 0);
            }
        }
    }
    const page_name = title orelse try std.fmt.allocPrint(arena, "Slide {d}", .{slide_no});
    return .{ .title = page_name, .markdown = try body.toOwnedSlice(arena) };
}

fn pptxDocument(arena: std.mem.Allocator, b: []const u8) !Document {
    const entries = try zipEntries(arena, b);
    const presentation_entry = zipFind(entries, "ppt/presentation.xml") orelse return error.BadPresentation;
    const presentation = try zipEntryBytes(arena, b, presentation_entry);
    const rels = if (zipFind(entries, "ppt/_rels/presentation.xml.rels")) |entry|
        try zipEntryBytes(arena, b, entry)
    else
        "";
    var slide_paths: std.ArrayList([]const u8) = .empty;
    var pos: usize = 0;
    while (xmlNextElement(presentation, "sldId", pos, presentation.len)) |slide| {
        pos = slide.after;
        const rel_id = xmlAttribute(slide.tag, "r:id") orelse continue;
        if (try relationshipTarget(arena, rels, rel_id, "ppt")) |path| try slide_paths.append(arena, path);
    }
    if (slide_paths.items.len == 0) {
        var candidates: std.ArrayList(ZipEntry) = .empty;
        for (entries) |entry| {
            if (std.mem.startsWith(u8, entry.name, "ppt/slides/slide") and std.mem.endsWith(u8, entry.name, ".xml"))
                try candidates.append(arena, entry);
        }
        sortByNumber(candidates.items);
        for (candidates.items) |candidate| try slide_paths.append(arena, candidate.name);
    }
    var pages: std.ArrayList(Page) = .empty;
    for (slide_paths.items, 0..) |path, i| {
        const entry = zipFind(entries, path) orelse continue;
        const xml = try zipEntryBytes(arena, b, entry);
        try pages.append(arena, try pptxSlide(arena, xml, i + 1));
    }
    return .{ .pages = try pages.toOwnedSlice(arena) };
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

const PdfObject = struct { id: u32, dict: []const u8, stream: ?[]const u8 = null };
const PdfGlyphMap = struct { font: []const u8, bytes: [256][]const u8 };
const PdfFontAlias = struct { alias: []const u8, font: []const u8 };
const PdfFontObject = struct { id: u32, font: []const u8 };

fn pdfSpace(c: u8) bool {
    return std.ascii.isWhitespace(c) or c == 0;
}

fn skipPdfSpace(b: []const u8, pos: *usize) void {
    while (pos.* < b.len) {
        if (pdfSpace(b[pos.*])) {
            pos.* += 1;
        } else if (b[pos.*] == '%') {
            while (pos.* < b.len and b[pos.*] != '\r' and b[pos.*] != '\n') pos.* += 1;
        } else break;
    }
}

fn pdfUnsigned(b: []const u8, pos: *usize) ?u32 {
    skipPdfSpace(b, pos);
    const start = pos.*;
    while (pos.* < b.len and std.ascii.isDigit(b[pos.*])) pos.* += 1;
    if (start == pos.*) return null;
    return std.fmt.parseInt(u32, b[start..pos.*], 10) catch null;
}

fn pdfKeyword(b: []const u8, word: []const u8, from: usize) ?usize {
    var at = from;
    while (std.mem.indexOfPos(u8, b, at, word)) |i| {
        const left_ok = i == 0 or pdfSpace(b[i - 1]) or std.mem.indexOfScalar(u8, "<>[]()/", b[i - 1]) != null;
        const end = i + word.len;
        const right_ok = end == b.len or pdfSpace(b[end]) or std.mem.indexOfScalar(u8, "<>[]()/", b[end]) != null;
        if (left_ok and right_ok) return i;
        at = i + 1;
    }
    return null;
}

fn pdfObjectHeader(b: []const u8, from: usize) ?struct { id: u32, body: usize } {
    var at = from;
    while (at < b.len) {
        const start = at;
        const id = pdfUnsigned(b, &at) orelse {
            at = start + 1;
            continue;
        };
        _ = pdfUnsigned(b, &at) orelse {
            at = start + 1;
            continue;
        };
        skipPdfSpace(b, &at);
        if (at + 3 <= b.len and std.mem.eql(u8, b[at .. at + 3], "obj") and
            (at + 3 == b.len or pdfSpace(b[at + 3]))) return .{ .id = id, .body = at + 3 };
        at = start + 1;
    }
    return null;
}

fn pdfNumberAfter(b: []const u8, key: []const u8) ?u32 {
    var search: usize = 0;
    while (std.mem.indexOfPos(u8, b, search, key)) |at| {
        const end = at + key.len;
        if (end < b.len and std.ascii.isAlphabetic(b[end])) {
            search = end;
            continue;
        }
        var pos = end;
        return pdfUnsigned(b, &pos);
    }
    return null;
}

fn pdfReferenceAfter(b: []const u8, key: []const u8) ?u32 {
    var search: usize = 0;
    while (std.mem.indexOfPos(u8, b, search, key)) |at| {
        var pos = at + key.len;
        const object_id = pdfUnsigned(b, &pos) orelse return null;
        if (pdfUnsigned(b, &pos) == null) return null;
        skipPdfSpace(b, &pos);
        if (pos < b.len and b[pos] == 'R') return object_id;
        search = at + key.len;
    }
    return null;
}

fn pdfReferences(arena: std.mem.Allocator, b: []const u8, key: []const u8) ![]u32 {
    const at = std.mem.indexOf(u8, b, key) orelse return &.{};
    var pos = at + key.len;
    skipPdfSpace(b, &pos);
    var end = b.len;
    const is_array = pos < b.len and b[pos] == '[';
    if (is_array) {
        pos += 1;
        end = std.mem.indexOfScalarPos(u8, b, pos, ']') orelse b.len;
    }
    var refs: std.ArrayList(u32) = .empty;
    while (pos < end) {
        const start = pos;
        const id = pdfUnsigned(b, &pos) orelse {
            pos = start + 1;
            continue;
        };
        if (pdfUnsigned(b, &pos) == null) continue;
        skipPdfSpace(b, &pos);
        if (pos < end and b[pos] == 'R') {
            try refs.append(arena, id);
            pos += 1;
            if (!is_array) break;
        }
    }
    return refs.toOwnedSlice(arena);
}

fn pdfObjectById(objects: []const PdfObject, id: u32) ?PdfObject {
    for (objects) |object| if (object.id == id) return object;
    return null;
}

fn pdfIsType(dict: []const u8, kind: []const u8) bool {
    var search: usize = 0;
    while (std.mem.indexOfPos(u8, dict, search, "/Type")) |at| {
        var pos = at + "/Type".len;
        skipPdfSpace(dict, &pos);
        if (pos < dict.len and dict[pos] == '/') {
            pos += 1;
            if (std.mem.startsWith(u8, dict[pos..], kind)) {
                const end = pos + kind.len;
                if (end == dict.len or !std.ascii.isAlphabetic(dict[end])) return true;
            }
        }
        search = at + "/Type".len;
    }
    return false;
}

fn collectPdfPages(arena: std.mem.Allocator, objects: []const PdfObject, node_id: u32, pages: *std.ArrayList(u32), depth: usize) anyerror!void {
    if (depth > 64) return error.PageTreeTooDeep;
    const node = pdfObjectById(objects, node_id) orelse return;
    if (pdfIsType(node.dict, "Page")) {
        try pages.append(arena, node_id);
        return;
    }
    if (!pdfIsType(node.dict, "Pages")) return;
    const children = try pdfReferences(arena, node.dict, "/Kids");
    for (children) |child| try collectPdfPages(arena, objects, child, pages, depth + 1);
}

fn pdfPageObjects(arena: std.mem.Allocator, objects: []const PdfObject) ![]u32 {
    for (objects) |object| {
        if (!pdfIsType(object.dict, "Catalog")) continue;
        if (pdfReferenceAfter(object.dict, "/Pages")) |root| {
            var pages: std.ArrayList(u32) = .empty;
            try collectPdfPages(arena, objects, root, &pages, 0);
            if (pages.items.len != 0) return pages.toOwnedSlice(arena);
        }
    }
    var pages: std.ArrayList(u32) = .empty;
    for (objects) |object| if (pdfIsType(object.dict, "Page") and !pdfIsType(object.dict, "Pages")) {
        try pages.append(arena, object.id);
    };
    return pages.toOwnedSlice(arena);
}

fn pdfDirectLength(b: []const u8) ?usize {
    var search: usize = 0;
    while (std.mem.indexOfPos(u8, b, search, "/Length")) |at| {
        var pos = at + "/Length".len;
        if (pos < b.len and std.ascii.isAlphanumeric(b[pos])) {
            search = pos;
            continue;
        }
        const len = pdfUnsigned(b, &pos) orelse return null;
        if (pdfUnsigned(b, &pos) != null) {
            skipPdfSpace(b, &pos);
            if (pos < b.len and b[pos] == 'R') return null;
        }
        return @intCast(len);
    }
    return null;
}

fn parsePdfObjects(arena: std.mem.Allocator, b: []const u8) ![]PdfObject {
    var objects: std.ArrayList(PdfObject) = .empty;
    var at: usize = 0;
    while (pdfObjectHeader(b, at)) |header| {
        const endobj = pdfKeyword(b, "endobj", header.body) orelse break;
        const stream_at = pdfKeyword(b, "stream", header.body) orelse endobj;
        if (stream_at < endobj) {
            const dict = b[header.body..stream_at];
            var data_start = stream_at + "stream".len;
            if (data_start < b.len and b[data_start] == '\r') data_start += 1;
            if (data_start < b.len and b[data_start] == '\n') data_start += 1;
            const direct_len = pdfDirectLength(dict);
            const endstream = pdfKeyword(b, "endstream", if (direct_len) |len| @min(data_start + len, b.len) else data_start) orelse break;
            const data_end = if (direct_len) |len| @min(data_start + len, endstream) else endstream;
            const raw = std.mem.trimEnd(u8, b[data_start..data_end], "\r\n");
            const decoded = if (std.mem.indexOf(u8, dict, "/FlateDecode") != null)
                try inflate(arena, raw, .zlib)
            else
                raw;
            try objects.append(arena, .{ .id = header.id, .dict = dict, .stream = decoded });
            at = (pdfKeyword(b, "endobj", endstream + "endstream".len) orelse break) + "endobj".len;
        } else {
            try objects.append(arena, .{ .id = header.id, .dict = b[header.body..endobj] });
            at = endobj + "endobj".len;
        }
    }

    const raw_count = objects.items.len;
    for (objects.items[0..raw_count]) |object| {
        if (object.stream == null or std.mem.indexOf(u8, object.dict, "/Type /ObjStm") == null) continue;
        const data = object.stream.?;
        const n = pdfNumberAfter(object.dict, "/N") orelse continue;
        const first = pdfNumberAfter(object.dict, "/First") orelse continue;
        if (first > data.len) continue;
        var pos: usize = 0;
        const ids = try arena.alloc(u32, n);
        const offsets = try arena.alloc(u32, n);
        var valid = true;
        for (0..n) |index| {
            ids[index] = pdfUnsigned(data, &pos) orelse {
                valid = false;
                break;
            };
            offsets[index] = pdfUnsigned(data, &pos) orelse {
                valid = false;
                break;
            };
        }
        if (!valid) continue;
        for (0..n) |index| {
            const start = @as(usize, first) + offsets[index];
            const end = if (index + 1 < n) @as(usize, first) + offsets[index + 1] else data.len;
            if (start <= end and end <= data.len) try objects.append(arena, .{ .id = ids[index], .dict = data[start..end] });
        }
    }
    return objects.toOwnedSlice(arena);
}

fn pdfNameAfter(b: []const u8, key: []const u8) ?[]const u8 {
    const at = std.mem.indexOf(u8, b, key) orelse return null;
    var pos = at + key.len;
    skipPdfSpace(b, &pos);
    if (pos >= b.len or b[pos] != '/') return null;
    pos += 1;
    const start = pos;
    while (pos < b.len and !pdfSpace(b[pos]) and std.mem.indexOfScalar(u8, "<>[]()/", b[pos]) == null) pos += 1;
    return b[start..pos];
}

fn pdfGlyphText(name: []const u8) ?[]const u8 {
    if (name.len == 1 and (std.ascii.isAlphanumeric(name[0]) or std.mem.indexOfScalar(u8, "!\"#$%&'()*+,-./:;<=>?@[]^_`{|}~", name[0]) != null)) return name;
    const names = [_][]const u8{
        "space",          "exclam",        "quotedbl",      "numbersign",   "dollar",        "percent",      "ampersand",     "quotesingle",
        "parenleft",      "parenright",    "asterisk",      "plus",         "comma",         "hyphen",       "period",        "slash",
        "colon",          "semicolon",     "less",          "equal",        "greater",       "question",     "at",            "bracketleft",
        "backslash",      "bracketright",  "asciicircum",   "underscore",   "grave",         "braceleft",    "bar",           "braceright",
        "asciitilde",     "endash",        "emdash",        "quotedblleft", "quotedblright", "quoteleft",    "quoteright",    "bullet",
        "periodcentered", "fi",            "fl",            "ff",           "ffi",           "ffl",          "Euro",          "approxequal",
        "arrowright",     "arrowdblleft",  "arrowdblright", "element",      "lessequal",     "greaterequal", "precedesequal", "followsequal",
        "reflexsubset",   "negationslash", "multiply",      "minus",        "infinity",      "alpha",        "beta",          "gamma",
        "delta",          "epsilon",       "theta",         "lambda",       "mu",            "pi",           "sigma",         "phi",
        "omega",
    };
    const values = [_][]const u8{
        " ",  "!",  "\"", "#",   "$",   "%", "&", "'", "(",  ")", "*", "+", ",", "-", ".", "/",
        ":",  ";",  "<",  "=",   ">",   "?", "@", "[", "\\", "]", "^", "_", "`", "{", "|", "}",
        "~",
        "–",
        "—",
        "“",
        "”",
        "‘",
        "’",
        "•",
        "·",
        "fi", "fl", "ff", "ffi", "ffl",
        "€",
        "≈",
        "→",
        "⇐",
        "⇒",
        "∈",
        "≤",
        "≥",
        "≼",
        "≽",
        "⊂",
        "∄",
        "×",
        "−",
        "∞",
        "α",
        "β",
        "γ",
        "δ",
        "ε",
        "θ",
        "λ",
        "μ",
        "π",
        "σ",
        "φ",
        "ω",
    };
    for (names, values) |candidate, value| if (std.mem.eql(u8, name, candidate)) return value;
    if (name.len >= 4 and std.mem.startsWith(u8, name, "zero")) return "0";
    if (name.len >= 3 and std.mem.startsWith(u8, name, "one")) return "1";
    if (std.mem.eql(u8, name, "two")) return "2";
    if (std.mem.eql(u8, name, "three")) return "3";
    if (std.mem.eql(u8, name, "four")) return "4";
    if (std.mem.eql(u8, name, "five")) return "5";
    if (std.mem.eql(u8, name, "six")) return "6";
    if (std.mem.eql(u8, name, "seven")) return "7";
    if (std.mem.eql(u8, name, "eight")) return "8";
    if (std.mem.eql(u8, name, "nine")) return "9";
    return null;
}

fn pdfFontProgramName(data: []const u8) ?[]const u8 {
    const at = std.mem.indexOf(u8, data, "%%Title:") orelse return null;
    var pos = at + "%%Title:".len;
    while (pos < data.len and (data[pos] == ' ' or data[pos] == '\t')) pos += 1;
    const start = pos;
    while (pos < data.len and !std.ascii.isWhitespace(data[pos])) pos += 1;
    return data[start..pos];
}

fn pdfBaseFontName(name: []const u8) []const u8 {
    return if (std.mem.indexOfScalar(u8, name, '+')) |plus| name[plus + 1 ..] else name;
}

fn pdfFontGlyphMap(arena: std.mem.Allocator, data: []const u8) !?PdfGlyphMap {
    const font = pdfFontProgramName(data) orelse return null;
    const enc_at = std.mem.indexOf(u8, data, "Encoding 256 array") orelse return null;
    var map: [256][]const u8 = undefined;
    @memset(&map, "");
    var pos = enc_at + "Encoding 256 array".len;
    const stop = std.mem.indexOfPos(u8, data, pos, "currentfile eexec") orelse data.len;
    while (std.mem.indexOfPos(u8, data[0..stop], pos, "dup")) |dup| {
        pos = dup + 3;
        const code = pdfUnsigned(data[0..stop], &pos) orelse continue;
        skipPdfSpace(data[0..stop], &pos);
        if (pos >= stop or data[pos] != '/') continue;
        pos += 1;
        const start = pos;
        while (pos < stop and !pdfSpace(data[pos]) and std.mem.indexOfScalar(u8, "<>[]()/", data[pos]) == null) pos += 1;
        const glyph = pdfGlyphText(data[start..pos]) orelse continue;
        if (code < map.len) map[code] = glyph;
    }
    _ = arena;
    return .{ .font = font, .bytes = map };
}

fn buildPdfFontMaps(arena: std.mem.Allocator, objects: []const PdfObject) ![]PdfGlyphMap {
    var maps: std.ArrayList(PdfGlyphMap) = .empty;
    for (objects) |object| {
        const data = object.stream orelse continue;
        if (pdfFontGlyphMap(arena, data) catch null) |map| try maps.append(arena, map);
    }
    return maps.toOwnedSlice(arena);
}

fn buildPdfFontAliases(arena: std.mem.Allocator, objects: []const PdfObject) ![]PdfFontAlias {
    var fonts: std.ArrayList(PdfFontObject) = .empty;
    for (objects) |object| {
        if (std.mem.indexOf(u8, object.dict, "/Type /Font") == null) continue;
        const name = pdfNameAfter(object.dict, "/BaseFont") orelse continue;
        try fonts.append(arena, .{ .id = object.id, .font = pdfBaseFontName(name) });
    }

    var aliases: std.ArrayList(PdfFontAlias) = .empty;
    for (objects) |object| {
        var search: usize = 0;
        while (std.mem.indexOfPos(u8, object.dict, search, "/Font")) |at| {
            var pos = at + "/Font".len;
            skipPdfSpace(object.dict, &pos);
            if (pos + 1 >= object.dict.len or !std.mem.eql(u8, object.dict[pos .. pos + 2], "<<")) {
                search = pos;
                continue;
            }
            pos += 2;
            while (pos + 1 < object.dict.len and !std.mem.eql(u8, object.dict[pos .. pos + 2], ">>")) {
                skipPdfSpace(object.dict, &pos);
                if (pos + 1 < object.dict.len and std.mem.eql(u8, object.dict[pos .. pos + 2], ">>")) break;
                if (pos >= object.dict.len or object.dict[pos] != '/') {
                    pos += 1;
                    continue;
                }
                pos += 1;
                const name_start = pos;
                while (pos < object.dict.len and !pdfSpace(object.dict[pos]) and std.mem.indexOfScalar(u8, "<>[]()/", object.dict[pos]) == null) pos += 1;
                const alias = object.dict[name_start..pos];
                const font_id = pdfUnsigned(object.dict, &pos) orelse continue;
                _ = pdfUnsigned(object.dict, &pos) orelse continue;
                skipPdfSpace(object.dict, &pos);
                if (pos >= object.dict.len or object.dict[pos] != 'R') continue;
                pos += 1;
                for (fonts.items) |font| {
                    if (font.id == font_id) try aliases.append(arena, .{ .alias = alias, .font = font.font });
                }
            }
            search = pos + 2;
        }
    }
    return aliases.toOwnedSlice(arena);
}

fn pdfGlyphsForAlias(alias: []const u8, aliases: []const PdfFontAlias, maps: []const PdfGlyphMap) ?*const [256][]const u8 {
    for (aliases) |font_alias| {
        if (!std.mem.eql(u8, alias, font_alias.alias)) continue;
        for (maps) |*map| if (std.mem.eql(u8, map.font, font_alias.font)) return &map.bytes;
    }
    return null;
}

fn pdfText(arena: std.mem.Allocator, b: []const u8) ![]const u8 {
    return renderDocumentMarkdown(arena, try pdfDocument(arena, b));
}

fn pdfDocument(arena: std.mem.Allocator, b: []const u8) !Document {
    const objects = try parsePdfObjects(arena, b);
    const maps = try buildPdfFontMaps(arena, objects);
    const aliases = try buildPdfFontAliases(arena, objects);
    const page_ids = try pdfPageObjects(arena, objects);
    var pages: std.ArrayList(Page) = .empty;
    for (page_ids, 0..) |page_id, index| {
        const page_object = pdfObjectById(objects, page_id) orelse continue;
        const content_ids = try pdfReferences(arena, page_object.dict, "/Contents");
        var lines: std.ArrayList(PdfTextLine) = .empty;
        for (content_ids) |content_id| {
            const content = pdfObjectById(objects, content_id) orelse continue;
            const stream = content.stream orelse continue;
            if (pdfIsType(content.dict, "ObjStm") or
                std.mem.indexOf(u8, content.dict, "/Subtype /Image") != null or
                std.mem.indexOf(u8, content.dict, "/Length1") != null) continue;
            try lines.appendSlice(arena, try pdfContentLines(arena, stream, aliases, maps));
        }
        try pages.append(arena, .{ .title = try pageTitle(arena, index), .markdown = try pdfLinesMarkdown(arena, lines.items) });
    }
    if (pages.items.len == 0) {
        const fallback = try pdfTextLegacy(arena, b);
        return singlePage(arena, "Page 1", fallback);
    }
    return .{ .pages = try pages.toOwnedSlice(arena) };
}

const PdfTextLine = struct { text: []const u8, font_size: f32 };

fn flushPdfLine(arena: std.mem.Allocator, lines: *std.ArrayList(PdfTextLine), current: *std.ArrayList(u8), size: f32) !void {
    const text = std.mem.trim(u8, current.items, " \t\r\n");
    if (text.len != 0) try lines.append(arena, .{ .text = try arena.dupe(u8, text), .font_size = size });
    current.clearRetainingCapacity();
}

fn pdfContentLines(arena: std.mem.Allocator, s: []const u8, aliases: []const PdfFontAlias, maps: []const PdfGlyphMap) ![]PdfTextLine {
    var lines: std.ArrayList(PdfTextLine) = .empty;
    var current: std.ArrayList(u8) = .empty;
    var line_size: f32 = 0;
    var font_size: f32 = 0;
    var raw_font_size: f32 = 0;
    var text_matrix_scale: f32 = 1;
    var i: usize = 0;
    var in_text = false;
    var in_tj_array = false;
    var operands: [6]f32 = undefined;
    var operand_n: usize = 0;
    var reading_name = false;
    var pending_font: ?[]const u8 = null;
    var glyphs: ?*const [256][]const u8 = null;
    while (i < s.len) {
        const c = s[i];
        if (c == '%') {
            while (i < s.len and s[i] != '\n' and s[i] != '\r') : (i += 1) {}
            continue;
        }
        if (c == '(') {
            const decoded = pdfLiteral(arena, s, &i) catch break;
            if (in_text) {
                try appendPdfBytes(arena, &current, decoded, glyphs);
                if (decoded.len != 0) line_size = @max(line_size, font_size);
            }
            continue;
        }
        if (c == '<' and i + 1 < s.len and s[i + 1] != '<') {
            const decoded = pdfHex(arena, s, &i) catch break;
            if (in_text) {
                try appendPdfBytes(arena, &current, decoded, glyphs);
                if (decoded.len != 0) line_size = @max(line_size, font_size);
            }
            continue;
        }
        if (c == '[') {
            in_tj_array = in_text;
            i += 1;
            continue;
        }
        if (c == ']') {
            in_tj_array = false;
            i += 1;
            continue;
        }
        if (c == '<' or c == '>') {
            i += 1;
            if (i < s.len and s[i] == c) i += 1;
            continue;
        }
        if (c == '/') {
            reading_name = true;
            i += 1;
            continue;
        }
        if (std.ascii.isWhitespace(c) or c == 0) {
            i += 1;
            continue;
        }

        const start = i;
        while (i < s.len and !std.ascii.isWhitespace(s[i]) and
            std.mem.indexOfScalar(u8, "()<>[]{}/%", s[i]) == null) : (i += 1)
        {}
        if (i == start) {
            i += 1;
            continue;
        }
        const token = s[start..i];
        if (reading_name) {
            pending_font = token;
            reading_name = false;
            continue;
        }
        const number = std.fmt.parseFloat(f32, token) catch std.math.nan(f32);
        if (std.math.isFinite(number)) {
            if (in_tj_array and number < -160 and current.items.len != 0 and
                current.items[current.items.len - 1] != ' ' and current.items[current.items.len - 1] != '\n')
            {
                try current.append(arena, ' ');
            }
            if (operand_n < operands.len) {
                operands[operand_n] = number;
                operand_n += 1;
            } else {
                for (0..operands.len - 1) |j| operands[j] = operands[j + 1];
                operands[operands.len - 1] = number;
            }
            continue;
        }

        if (std.mem.eql(u8, token, "BT")) {
            try flushPdfLine(arena, &lines, &current, line_size);
            line_size = 0;
            text_matrix_scale = 1;
            font_size = raw_font_size;
            in_text = true;
        } else if (std.mem.eql(u8, token, "ET")) {
            try flushPdfLine(arena, &lines, &current, line_size);
            line_size = 0;
            in_text = false;
        } else if (in_text and std.mem.eql(u8, token, "T*")) {
            try flushPdfLine(arena, &lines, &current, line_size);
            line_size = 0;
        } else if (in_text and (std.mem.eql(u8, token, "Td") or std.mem.eql(u8, token, "TD")) and operand_n >= 2) {
            const dx = operands[operand_n - 2];
            const dy = operands[operand_n - 1];
            if (@abs(dy) > 0.25) {
                try flushPdfLine(arena, &lines, &current, line_size);
                line_size = 0;
            } else if (dx > 1.5 and current.items.len != 0 and current.items[current.items.len - 1] != ' ' and current.items[current.items.len - 1] != '\n') {
                try current.append(arena, ' ');
            }
        } else if (in_text and std.mem.eql(u8, token, "Tm")) {
            try flushPdfLine(arena, &lines, &current, line_size);
            line_size = 0;
            if (operand_n >= 4) {
                const sx = @sqrt(operands[0] * operands[0] + operands[1] * operands[1]);
                const sy = @sqrt(operands[2] * operands[2] + operands[3] * operands[3]);
                text_matrix_scale = @max(sx, sy);
                font_size = raw_font_size * text_matrix_scale;
            }
        } else if (in_text and std.mem.eql(u8, token, "Tf")) {
            glyphs = if (pending_font) |font| pdfGlyphsForAlias(font, aliases, maps) else null;
            pending_font = null;
            if (operand_n != 0) {
                raw_font_size = @abs(operands[operand_n - 1]);
                font_size = raw_font_size * text_matrix_scale;
            }
        }
        operand_n = 0;
    }
    try flushPdfLine(arena, &lines, &current, line_size);
    return lines.toOwnedSlice(arena);
}

fn pdfLinesMarkdown(arena: std.mem.Allocator, lines: []const PdfTextLine) ![]const u8 {
    var sizes: std.ArrayList(f32) = .empty;
    for (lines) |line| if (line.font_size > 0) {
        try sizes.append(arena, line.font_size);
    };
    if (sizes.items.len != 0) {
        std.mem.sort(f32, sizes.items, {}, struct {
            fn less(_: void, left: f32, right: f32) bool {
                return left < right;
            }
        }.less);
    }
    const base_size = if (sizes.items.len == 0) 0 else sizes.items[sizes.items.len / 2];
    var out: std.ArrayList(u8) = .empty;
    var pending: std.ArrayList(u8) = .empty;
    var pending_size: f32 = 0;
    var bullet_pending = false;
    for (lines) |line| {
        var text = std.mem.trim(u8, line.text, " \t\r");
        if (text.len == 0) continue;
        if (std.mem.eql(u8, text, "¥") or std.mem.eql(u8, text, "•")) {
            try appendMarkdownParagraph(arena, &out, pending.items, 0);
            pending.clearRetainingCapacity();
            bullet_pending = true;
            continue;
        }
        const level: u8 = if (base_size == 0 or line.font_size < base_size * 1.2)
            0
        else if (line.font_size >= base_size * 1.6)
            1
        else
            2;
        if (bullet_pending) {
            if (level == 0) {
                text = try std.fmt.allocPrint(arena, "• {s}", .{text});
            } else {
                try appendMarkdownParagraph(arena, &out, "•", 0);
            }
            bullet_pending = false;
        }
        if (level != 0 or pdfListLine(text)) {
            try appendMarkdownParagraph(arena, &out, pending.items, 0);
            pending.clearRetainingCapacity();
            try appendMarkdownParagraph(arena, &out, text, level);
            continue;
        }
        if (pending.items.len == 0) {
            try pending.appendSlice(arena, text);
            pending_size = line.font_size;
        } else if (@abs(pending_size - line.font_size) < 0.1 and pdfShouldJoinLine(pending.items, text)) {
            if (pending.items[pending.items.len - 1] == '-') {
                pending.items.len -= 1;
            } else {
                try pending.append(arena, ' ');
            }
            try pending.appendSlice(arena, text);
        } else {
            try appendMarkdownParagraph(arena, &out, pending.items, 0);
            pending.clearRetainingCapacity();
            try pending.appendSlice(arena, text);
            pending_size = line.font_size;
        }
    }
    try appendMarkdownParagraph(arena, &out, pending.items, 0);
    if (bullet_pending) try appendMarkdownParagraph(arena, &out, "•", 0);
    return out.toOwnedSlice(arena);
}

fn pdfListLine(text: []const u8) bool {
    if (std.mem.startsWith(u8, text, "• ") or std.mem.startsWith(u8, text, "¥ ") or
        std.mem.startsWith(u8, text, "- ") or std.mem.startsWith(u8, text, "* ")) return true;
    var i: usize = 0;
    while (i < text.len and std.ascii.isDigit(text[i])) : (i += 1) {}
    return i != 0 and i + 1 < text.len and (text[i] == '.' or text[i] == ')') and text[i + 1] == ' ';
}

fn pdfShouldJoinLine(previous: []const u8, next: []const u8) bool {
    if (pdfListLine(previous) or pdfListLine(next) or previous.len == 0) return false;
    const last = previous[previous.len - 1];
    if (last == '-') return true;
    if (last == '.' or last == '?' or last == '!' or last == ';' or last == ':') return false;
    if (previous.len >= 36) return true;
    for (next) |ch| if (std.ascii.isAlphabetic(ch)) {
        return std.ascii.isLower(ch);
    };
    return false;
}

fn pdfTextLegacy(arena: std.mem.Allocator, b: []const u8) ![]const u8 {
    const objects = try parsePdfObjects(arena, b);
    const maps = try buildPdfFontMaps(arena, objects);
    const aliases = try buildPdfFontAliases(arena, objects);
    var out: std.ArrayList(u8) = .empty;
    for (objects) |object| {
        const data = object.stream orelse continue;
        if (pdfIsType(object.dict, "ObjStm") or
            std.mem.indexOf(u8, object.dict, "/Subtype /Image") != null or
            std.mem.indexOf(u8, object.dict, "/Length1") != null) continue;
        try pdfContentText(arena, data, &out, aliases, maps);
    }
    return finish(arena, out.items);
}

fn pdfContentText(arena: std.mem.Allocator, s: []const u8, out: *std.ArrayList(u8), aliases: []const PdfFontAlias, maps: []const PdfGlyphMap) !void {
    var i: usize = 0;
    var in_text = false;
    var in_tj_array = false;
    var operands: [6]f32 = undefined;
    var operand_n: usize = 0;
    var reading_name = false;
    var pending_font: ?[]const u8 = null;
    var glyphs: ?*const [256][]const u8 = null;
    while (i < s.len) {
        const c = s[i];
        if (c == '%') {
            while (i < s.len and s[i] != '\n' and s[i] != '\r') : (i += 1) {}
            continue;
        }
        if (c == '(') {
            const decoded = pdfLiteral(arena, s, &i) catch break;
            if (in_text) try appendPdfBytes(arena, out, decoded, glyphs);
            continue;
        }
        if (c == '<' and i + 1 < s.len and s[i + 1] != '<') {
            const decoded = pdfHex(arena, s, &i) catch break;
            if (in_text) try appendPdfBytes(arena, out, decoded, glyphs);
            continue;
        }
        if (c == '[') {
            in_tj_array = in_text;
            i += 1;
            continue;
        }
        if (c == ']') {
            in_tj_array = false;
            i += 1;
            continue;
        }
        if (c == '<' or c == '>') {
            i += 1;
            if (i < s.len and s[i] == c) i += 1;
            continue;
        }
        if (c == '/') {
            reading_name = true;
            i += 1;
            continue;
        }
        if (std.ascii.isWhitespace(c) or c == 0) {
            i += 1;
            continue;
        }

        const start = i;
        while (i < s.len and !std.ascii.isWhitespace(s[i]) and
            std.mem.indexOfScalar(u8, "()<>[]{}/%", s[i]) == null) : (i += 1)
        {}
        if (i == start) {
            i += 1;
            continue;
        }
        const token = s[start..i];
        if (reading_name) {
            pending_font = token;
            reading_name = false;
            continue;
        }
        const number = std.fmt.parseFloat(f32, token) catch std.math.nan(f32);
        if (std.math.isFinite(number)) {
            if (in_tj_array and number < -160 and out.items.len != 0 and
                out.items[out.items.len - 1] != ' ' and out.items[out.items.len - 1] != '\n')
            {
                try out.append(arena, ' ');
            }
            if (operand_n < operands.len) {
                operands[operand_n] = number;
                operand_n += 1;
            } else {
                for (0..operands.len - 1) |j| operands[j] = operands[j + 1];
                operands[operands.len - 1] = number;
            }
            continue;
        }

        if (std.mem.eql(u8, token, "BT")) {
            in_text = true;
            if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
        } else if (std.mem.eql(u8, token, "ET")) {
            if (in_text and out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
            in_text = false;
        } else if (in_text and std.mem.eql(u8, token, "T*")) {
            if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
        } else if (in_text and (std.mem.eql(u8, token, "Td") or std.mem.eql(u8, token, "TD")) and operand_n >= 2) {
            const dx = operands[operand_n - 2];
            const dy = operands[operand_n - 1];
            if (@abs(dy) > 0.25) {
                if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
            } else if (dx > 1.5 and out.items.len != 0 and out.items[out.items.len - 1] != ' ' and out.items[out.items.len - 1] != '\n') {
                try out.append(arena, ' ');
            }
        } else if (in_text and std.mem.eql(u8, token, "Tm")) {
            if (out.items.len != 0 and out.items[out.items.len - 1] != '\n') try out.append(arena, '\n');
        } else if (in_text and std.mem.eql(u8, token, "Tf")) {
            glyphs = if (pending_font) |font| pdfGlyphsForAlias(font, aliases, maps) else null;
            pending_font = null;
        }
        operand_n = 0;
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
    if (hi) |h| {
        try out.append(arena, h << 4);
    }
    return out.toOwnedSlice(arena);
}

fn appendPdfBytes(arena: std.mem.Allocator, out: *std.ArrayList(u8), bytes: []const u8, glyphs: ?*const [256][]const u8) !void {
    if (bytes.len >= 2 and bytes[0] == 0xfe and bytes[1] == 0xff) {
        var i: usize = 2;
        var high: ?u16 = null;
        while (i + 1 < bytes.len) : (i += 2) {
            const unit = (@as(u16, bytes[i]) << 8) | bytes[i + 1];
            try appendRtfCodeUnit(arena, out, unit, &high);
        }
        if (high != null) try appendCodepoint(arena, out, 0xfffd);
        return;
    }
    if (bytes.len >= 2 and bytes[0] == 0xff and bytes[1] == 0xfe) {
        var i: usize = 2;
        var high: ?u16 = null;
        while (i + 1 < bytes.len) : (i += 2) {
            const unit = (@as(u16, bytes[i + 1]) << 8) | bytes[i];
            try appendRtfCodeUnit(arena, out, unit, &high);
        }
        if (high != null) try appendCodepoint(arena, out, 0xfffd);
        return;
    }
    for (bytes) |byte| {
        if (glyphs) |map| {
            if (map[byte].len != 0) {
                try out.appendSlice(arena, map[byte]);
            } else if (byte == '\n' or byte == '\r' or byte == '\t') {
                try out.append(arena, byte);
            } else if (byte >= 0x20) {
                try appendRtfByte(arena, out, byte, 1252);
            }
            continue;
        }
        switch (byte) {
            0x00 => try appendCodepoint(arena, out, 0x2212),
            0x01 => try appendCodepoint(arena, out, 0x00b7),
            0x02 => try appendCodepoint(arena, out, 0x00d7),
            0x0b => try out.appendSlice(arena, "ff"),
            0x0c => try out.appendSlice(arena, "fi"),
            0x0f => try appendCodepoint(arena, out, 0x2022),
            0x12 => try appendCodepoint(arena, out, 0x2282),
            0x14 => try appendCodepoint(arena, out, 0x2264),
            0x15 => try appendCodepoint(arena, out, 0x2265),
            0x16 => try appendCodepoint(arena, out, 0x2286),
            0x17 => try appendCodepoint(arena, out, 0x2287),
            0x19 => try appendCodepoint(arena, out, 0x2248),
            0x21 => try appendCodepoint(arena, out, 0x2192),
            0x28 => try appendCodepoint(arena, out, 0x21d0),
            0x29 => try appendCodepoint(arena, out, 0x21d2),
            0x32 => try appendCodepoint(arena, out, 0x2208),
            0x36 => try appendCodepoint(arena, out, 0x2204),
            0x7f => {},
            else => try appendRtfByte(arena, out, byte, 1252),
        }
    }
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

const RtfState = struct {
    codepage: u32 = 1252,
    uc_skip: usize = 1,
};

fn appendCodepoint(arena: std.mem.Allocator, out: *std.ArrayList(u8), cp: u21) !void {
    var buf: [4]u8 = undefined;
    const n = std.unicode.utf8Encode(cp, &buf) catch return;
    try out.appendSlice(arena, buf[0..n]);
}

fn appendRtfByte(arena: std.mem.Allocator, out: *std.ArrayList(u8), byte: u8, codepage: u32) !void {
    if (byte < 0x80 or codepage == 65001) return out.append(arena, byte);
    if (codepage == 1252 and byte <= 0x9f) {
        const cp1252 = [_]u21{
            0x20ac, 0xfffd, 0x201a, 0x0192, 0x201e, 0x2026, 0x2020, 0x2021,
            0x02c6, 0x2030, 0x0160, 0x2039, 0x0152, 0xfffd, 0x017d, 0xfffd,
            0xfffd, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2013, 0x2014,
            0x02dc, 0x2122, 0x0161, 0x203a, 0x0153, 0xfffd, 0x017e, 0x0178,
        };
        return appendCodepoint(arena, out, cp1252[byte - 0x80]);
    }
    return appendCodepoint(arena, out, byte);
}

fn appendRtfCodeUnit(arena: std.mem.Allocator, out: *std.ArrayList(u8), unit: u16, high: *?u16) !void {
    if (unit >= 0xd800 and unit <= 0xdbff) {
        if (high.* != null) try appendCodepoint(arena, out, 0xfffd);
        high.* = unit;
    } else if (unit >= 0xdc00 and unit <= 0xdfff) {
        if (high.*) |h| {
            const cp: u21 = 0x10000 + (@as(u21, h - 0xd800) << 10) + (unit - 0xdc00);
            try appendCodepoint(arena, out, cp);
            high.* = null;
        } else {
            try appendCodepoint(arena, out, 0xfffd);
        }
    } else {
        if (high.* != null) {
            try appendCodepoint(arena, out, 0xfffd);
            high.* = null;
        }
        try appendCodepoint(arena, out, unit);
    }
}

fn skipRtfFallback(b: []const u8, start: usize) usize {
    if (start >= b.len or b[start] != '\\' or start + 1 >= b.len) return @min(start + 1, b.len);
    var i = start + 1;
    if (b[i] == '\'') return @min(i + 3, b.len);
    if (isAlpha(b[i])) {
        while (i < b.len and isAlpha(b[i])) : (i += 1) {}
        if (i < b.len and b[i] == '-') i += 1;
        while (i < b.len and std.ascii.isDigit(b[i])) : (i += 1) {}
        if (i < b.len and b[i] == ' ') i += 1;
        return i;
    }
    return i + 1;
}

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
    const source = std.mem.trimStart(u8, b, "\xef\xbb\xbf \t\r\n");
    var i: usize = 0;
    var skip: usize = 0; // inside an ignorable destination group
    var state = RtfState{};
    var scopes: std.ArrayList(RtfState) = .empty;
    var fallback: usize = 0;
    var high_surrogate: ?u16 = null;
    while (i < source.len) {
        const c = source[i];
        if (c == '{') {
            try scopes.append(arena, state);
            if (skip > 0) {
                skip += 1;
            } else if (i + 1 < source.len and isRtfDest(source, i + 1)) {
                skip = 1;
            }
            fallback = 0;
            i += 1;
            continue;
        }
        if (c == '}') {
            if (skip > 0) skip -= 1;
            if (scopes.pop()) |prior| state = prior;
            fallback = 0;
            i += 1;
            continue;
        }
        if (skip > 0) {
            i += 1;
            continue;
        }
        if (fallback != 0) {
            i = skipRtfFallback(source, i);
            fallback -= 1;
            continue;
        }
        if (c == '\\') {
            i += 1;
            if (i >= source.len) break;
            const e = source[i];
            if (e == '\'') {
                if (i + 2 < source.len) {
                    const v = (hexVal(source[i + 1]) orelse 0) << 4 | (hexVal(source[i + 2]) orelse 0);
                    try appendRtfByte(arena, &out, v, state.codepage);
                    i += 3;
                } else i += 1;
            } else if (isAlpha(e)) {
                var j = i;
                while (j < source.len and isAlpha(source[j])) j += 1;
                const word = source[i..j];
                var k = j;
                if (k < source.len and source[k] == '-') k += 1;
                while (k < source.len and std.ascii.isDigit(source[k])) k += 1;
                const parameter = if (k > j) std.fmt.parseInt(i32, source[j..k], 10) catch 0 else 0;
                if (std.mem.eql(u8, word, "par") or std.mem.eql(u8, word, "line")) {
                    try out.append(arena, '\n');
                } else if (std.mem.eql(u8, word, "tab")) {
                    try out.append(arena, '\t');
                } else if (std.mem.eql(u8, word, "ansicpg") and parameter > 0) {
                    state.codepage = @intCast(parameter);
                } else if (std.mem.eql(u8, word, "uc") and parameter >= 0) {
                    state.uc_skip = @intCast(parameter);
                } else if (std.mem.eql(u8, word, "u")) {
                    const signed: i64 = parameter;
                    const unit: u16 = @intCast(if (signed < 0) signed + 65536 else signed);
                    try appendRtfCodeUnit(arena, &out, unit, &high_surrogate);
                    fallback = state.uc_skip;
                } else if (std.mem.eql(u8, word, "bin") and parameter > 0) {
                    i = @min(k + @as(usize, @intCast(parameter)), source.len);
                    continue;
                }
                if (k < source.len and source[k] == ' ') k += 1;
                i = k;
            } else {
                switch (e) {
                    '{', '}', '\\' => try appendRtfByte(arena, &out, e, state.codepage),
                    '~' => try appendCodepoint(arena, &out, 0x00a0),
                    '_' => try appendCodepoint(arena, &out, 0x2011),
                    else => {},
                }
                i += 1;
            }
        } else {
            if (c != '\r' and c != '\n') try appendRtfByte(arena, &out, c, state.codepage);
            i += 1;
        }
    }
    if (high_surrogate != null) try appendCodepoint(arena, &out, 0xfffd);
    return finish(arena, out.items);
}
