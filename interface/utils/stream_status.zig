//! Port of Queen's `tui/src/utils/stream-status.ts` — the pure helpers shared by the CLI
//! status spinner and the TUI's one-line/thinking views. Dependency-free (std only), so it
//! builds for QNX and is coverable by the QNX test harness.
//!
//! `replyUnprocessed` (the failure/refusal/login heuristic) is not ported here yet; it is
//! agent/answer logic, not layout.

const std = @import("std");

const THINK_OPEN = "<think>";
const THINK_CLOSE = "</think>";

/// UTF-16 code-unit length, matching JavaScript's `String.length` (the spinner's width
/// budget is computed in JS code units).
pub fn utf16Len(s: []const u8) usize {
    var n: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| n += if (cp > 0xffff) 2 else 1;
    return n;
}

fn isWs(c: u8) bool {
    return c == ' ' or c == '\t' or c == '\n' or c == '\r' or c == 0x0b or c == 0x0c;
}

/// Collapse runs of whitespace to a single space and trim both ends (JS `replace(/\s+/g," ").trim()`).
pub fn collapseWs(allocator: std.mem.Allocator, text: []const u8) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    var pending = false;
    var started = false;
    for (text) |c| {
        if (isWs(c)) {
            pending = true;
            continue;
        }
        if (started and pending) try out.append(allocator, ' ');
        try out.append(allocator, c);
        started = true;
        pending = false;
    }
    return out.toOwnedSlice(allocator);
}

/// Byte offset where the last `units` UTF-16 code units begin (clamped to 0).
fn lastUnitsStart(s: []const u8, units: usize) usize {
    var total: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| total += if (cp > 0xffff) 2 else 1;

    const drop = if (total > units) total - units else 0;
    var acc: usize = 0;
    var bi: usize = 0;
    var v2 = std.unicode.Utf8View.initUnchecked(s);
    var it2 = v2.iterator();
    while (it2.nextCodepoint()) |cp| {
        const u: usize = if (cp > 0xffff) 2 else 1;
        if (acc + u > drop) break;
        acc += u;
        bi += std.unicode.utf8CodepointSequenceLength(cp) catch 1;
    }
    return bi;
}

/// Byte offset just past the first `units` UTF-16 code units (clamped to `s.len`).
fn firstUnitsEnd(s: []const u8, units: usize) usize {
    var acc: usize = 0;
    var bi: usize = 0;
    var view = std.unicode.Utf8View.initUnchecked(s);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const u: usize = if (cp > 0xffff) 2 else 1;
        if (acc + u > units) break;
        acc += u;
        bi += std.unicode.utf8CodepointSequenceLength(cp) catch 1;
    }
    return bi;
}

/// `tailClip`: one line, whitespace collapsed, keeping the *live end* (leading text clipped).
/// Caller owns the result.
pub fn tailClip(allocator: std.mem.Allocator, text: []const u8, width: usize) ![]u8 {
    const clean = try collapseWs(allocator, text);
    defer allocator.free(clean);
    if (width <= 1) return allocator.dupe(u8, "");
    const len = utf16Len(clean);
    if (len <= width) return allocator.dupe(u8, clean);
    const start = lastUnitsStart(clean, width - 1);
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    try out.appendSlice(allocator, "\u{2026}"); // …
    try out.appendSlice(allocator, clean[start..]);
    return out.toOwnedSlice(allocator);
}

/// `headClip`: one line keeping the *start* (trailing text clipped).
pub fn headClip(allocator: std.mem.Allocator, text: []const u8, width: usize) ![]u8 {
    const clean = try collapseWs(allocator, text);
    defer allocator.free(clean);
    if (width <= 1) return allocator.dupe(u8, "");
    const len = utf16Len(clean);
    if (len <= width) return allocator.dupe(u8, clean);
    var end = firstUnitsEnd(clean, width - 1);
    while (end > 0 and isWs(clean[end - 1])) end -= 1;
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    try out.appendSlice(allocator, clean[0..end]);
    try out.appendSlice(allocator, "\u{2026}");
    return out.toOwnedSlice(allocator);
}

/// Body of the most recent `<think>…` block (closed or still streaming), or null.
pub fn lastThink(text: []const u8) ?[]const u8 {
    var i: usize = 0;
    var last: ?[]const u8 = null;
    while (std.mem.indexOfPos(u8, text, i, THINK_OPEN)) |s| {
        const body = s + THINK_OPEN.len;
        if (std.mem.indexOfPos(u8, text, body, THINK_CLOSE)) |e| {
            last = text[body..e];
            i = e + THINK_CLOSE.len;
        } else {
            last = text[body..];
            break;
        }
    }
    return last;
}

/// Replace every think block (tags included) with a single space, keeping surrounding text.
pub fn stripThinking(allocator: std.mem.Allocator, text: []const u8) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    var i: usize = 0;
    while (std.mem.indexOfPos(u8, text, i, THINK_OPEN)) |s| {
        try out.appendSlice(allocator, text[i..s]);
        try out.append(allocator, ' ');
        const body = s + THINK_OPEN.len;
        if (std.mem.indexOfPos(u8, text, body, THINK_CLOSE)) |e| {
            i = e + THINK_CLOSE.len;
        } else {
            i = text.len;
        }
    }
    try out.appendSlice(allocator, text[i..]);
    return out.toOwnedSlice(allocator);
}

/// The final reply: thinking removed, whitespace collapsed and trimmed.
pub fn finalReply(allocator: std.mem.Allocator, text: []const u8) ![]u8 {
    const stripped = try stripThinking(allocator, text);
    defer allocator.free(stripped);
    return collapseWs(allocator, stripped);
}
