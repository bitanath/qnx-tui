const e = @import("agents");
const std = @import("std");
const intent = @import("intent");
const Handle = @typeInfo(@TypeOf(e.model_decision)).@"fn".param_types[0].?;

//   MARK: - The Glide command cascade to ensure correct commanding
//   1. explicit help/manual intent     (word-boundary rule)
//   2. which command                   (retrieval first, GLiDE on ambiguity)
//   3. canonical option retrieval      (modifier gate, deterministic)
//   4. GLiDE arbitrates only real ties (margin-gated)

const CHUNK: usize = 24;
const LOW_CONF: f32 = 0.50;
const MARGIN: f32 = 0.15; //FIXME GLiDE is overconfident, so accept only when the top option wins by a margin.

const RETRIEVE_K: usize = 8;
const MAX_SELECTED_OPTIONS: usize = 8;

pub const Error = intent.Error;
pub const Option = intent.Option;
pub const Page = intent.Page;
pub const Db = intent.Db;
pub const loadDb = intent.loadDb;
pub const retrieve = intent.retrieve;

pub fn errorMessage(err: Error) []const u8 {
    return switch (err) {
        Error.BadDb => "command database is malformed",
        Error.NoPages => "command database has no pages",
        Error.EmptyQuestion => "empty question",
        Error.DecisionFailed => "decision failed (model or prompt)",
    };
}

const Cand = struct { key: []const u8, desc: []const u8 };
const Choice = struct { idx: usize, p1: f32, p2: f32 };

pub const Answer = struct {
    kind: enum { help, command } = .command,
    page: []const u8 = "",
    options: []const Option = &.{},
    option: ?Option = null, //FIXME Backward-compatible convenience for callers expecting at most one flag
    command_confidence: f32 = 0,
    option_confidence: f32 = 0,
    need_option: f32 = 0,
    calls: usize = 0,
    literal: bool = false,
    paste: []const u8 = "", //TODO adds that command to the shell prompt after exit
    convinced: bool = true,
    alert: []const u8 = "", //FIXME show reason if not convinced
};

pub const GenResult = union(enum) {
    command: []const u8,
    not_convinced: []const u8,
};

pub const Generator = struct {
    ctx: *anyopaque,
    run: *const fn (ctx: *anyopaque, pages: []const *const Page, options: []const Option, question: []const u8, a: std.mem.Allocator) GenResult,
}; //TODO generation is probably no longer used we default to heuristics + Glide chooser

fn appendEsc(b: *std.ArrayList(u8), a: std.mem.Allocator, s: []const u8) void {
    for (s) |ch| switch (ch) {
        '"' => b.appendSlice(a, "\\\"") catch return,
        '\\' => b.appendSlice(a, "\\\\") catch return,
        '\n' => b.appendSlice(a, "\\n") catch return,
        '\r' => b.appendSlice(a, "\\r") catch return,
        '\t' => b.appendSlice(a, "\\t") catch return,
        else => b.append(a, ch) catch return,
    };
}

fn buildReq(a: std.mem.Allocator, state: []const u8, kind: []const u8, instructions: []const u8, pairs: []const Cand) Error![:0]u8 {
    var b: std.ArrayList(u8) = .empty;
    b.appendSlice(a, "{\"state\":\"") catch return Error.DecisionFailed;
    appendEsc(&b, a, state);
    b.appendSlice(a, "\",\"questions\":{\"q\":{\"type\":\"") catch return Error.DecisionFailed;
    b.appendSlice(a, kind) catch return Error.DecisionFailed;
    b.appendSlice(a, "\",\"instructions\":\"") catch return Error.DecisionFailed;
    appendEsc(&b, a, instructions);
    b.appendSlice(a, "\",\"criteria\":{") catch return Error.DecisionFailed;
    for (pairs, 0..) |p, i| {
        if (i != 0) b.append(a, ',') catch return Error.DecisionFailed;
        b.append(a, '"') catch return Error.DecisionFailed;
        appendEsc(&b, a, p.key);
        b.appendSlice(a, "\":\"") catch return Error.DecisionFailed;
        appendEsc(&b, a, p.desc);
        b.append(a, '"') catch return Error.DecisionFailed;
    }
    b.appendSlice(a, "}}}}") catch return Error.DecisionFailed;
    return a.dupeSentinel(u8, b.items, 0) catch return Error.DecisionFailed;
}

fn decide(handle: Handle, a: std.mem.Allocator, state: []const u8, kind: []const u8, instructions: []const u8, pairs: []const Cand, probs: []f32) Error!usize {
    const req = try buildReq(a, state, kind, instructions, pairs);
    var buf: [255]f32 = undefined;
    const cap = @min(buf.len, probs.len);
    const n = e.model_decision(handle, req.ptr, &buf, cap);
    if (n < 0) return Error.DecisionFailed;
    const nn: usize = @intCast(n);
    for (0..nn) |i| probs[i] = buf[i];
    return nn;
}

fn argmax(probs: []const f32) usize {
    var best: usize = 0;
    for (probs, 0..) |p, i| if (p > probs[best]) {
        best = i;
    };
    return best;
}

fn choose(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, cands: []const Cand) Error!struct { idx: usize, prob: f32 } {
    var probs: [255]f32 = undefined;
    const n = try decide(handle, a, state, "choice", instructions, cands, &probs);
    if (n == 0) return Error.DecisionFailed;
    const best = argmax(probs[0..n]);
    return .{ .idx = best, .prob = probs[best] };
}

//MARK: - Choose among arbitrary number of candidates if all fit in one call else every chunk is scored and the candidates are ranked globally by probability.
fn route(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, cands: []const Cand) Error!struct { idx: usize, prob: f32, passes: usize } {
    if (cands.len <= CHUNK) {
        const r = try choose(handle, a, state, instructions, cands);
        return .{ .idx = r.idx, .prob = r.prob, .passes = 1 };
    }
    var best_idx: usize = 0;
    var best_prob: f32 = -std.math.inf(f32);
    var passes: usize = 0;
    var i: usize = 0;
    while (i < cands.len) : (i += CHUNK) {
        const end = @min(i + CHUNK, cands.len);
        const r = try choose(handle, a, state, instructions, cands[i..end]);
        passes += 1;
        if (r.prob > best_prob) {
            best_prob = r.prob;
            best_idx = i + r.idx;
        }
    }
    return .{ .idx = best_idx, .prob = best_prob, .passes = passes };
}

//FIXME Top-2 probabilities of a choice question: the winner and the runner-up
fn choiceTop2(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, cands: []const Cand) Error!Choice {
    var probs: [255]f32 = undefined;
    const n = try decide(handle, a, state, "choice", instructions, cands, &probs);
    if (n == 0) return Error.DecisionFailed;
    var best: usize = 0;
    for (0..n) |i| if (probs[i] > probs[best]) {
        best = i;
    };
    var p2: f32 = 0;
    for (0..n) |i| if (i != best and probs[i] > p2) {
        p2 = probs[i];
    };
    return .{ .idx = best, .p1 = probs[best], .p2 = p2 };
}

fn chooseGated(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, cands: []const Cand) Error!Choice {
    if (cands.len <= 26) return choiceTop2(handle, a, state, instructions, cands);
    const r = try route(handle, a, state, instructions, cands);
    return .{ .idx = r.idx, .p1 = r.prob, .p2 = 0 };
}

fn lowerCopy(a: std.mem.Allocator, s: []const u8) []u8 {
    const b = a.alloc(u8, s.len) catch return @constCast(s);
    for (s, 0..) |c, i| b[i] = std.ascii.toLower(c);
    return b;
}

fn wantsHelp(ql: []const u8) bool {
    const phrases = [_][]const u8{
        "what is", "what does", "what are", "how does", "man page",
    };
    for (phrases) |c| if (std.mem.indexOf(u8, ql, c) != null) return true;
    const words = [_][]const u8{ "manual", "explain", "documentation", "describe", "help" };
    for (words) |w| if (intent.containsWord(ql, w)) return true;
    return false;
}

fn firstToken(s: []const u8) []const u8 {
    var i: usize = 0;
    while (i < s.len and s[i] != ' ' and s[i] != '\t') i += 1;
    return s[0..i];
}

fn clipped(v: []const u8, cap: usize) []const u8 {
    return if (v.len <= cap) v else v[0..cap];
}

//FIXME Compact, discriminative evidence for one candidate: desc + syntax line.
fn evidence(a: std.mem.Allocator, pg: *const Page) []const u8 {
    const d = clipped(pg.desc, 96);
    if (pg.syntax.len == 0) return d;
    var b: std.ArrayList(u8) = .empty;
    b.appendSlice(a, d) catch return d;
    b.appendSlice(a, " — ") catch return d;
    b.appendSlice(a, clipped(pg.syntax, 120)) catch return d;
    return b.items;
}

fn findPage(db: *const Db, name: []const u8) ?*const Page {
    for (db.pages) |*pg| if (std.mem.eql(u8, pg.name, name)) return pg;
    return null;
}

fn findPageCi(db: *const Db, name: []const u8) ?*const Page {
    for (db.pages) |*pg| if (std.ascii.eqlIgnoreCase(pg.name, name)) return pg;
    for (db.pages) |*pg| {
        const comma = std.mem.indexOfScalar(u8, pg.name, ',') orelse continue;
        const first = std.mem.trim(u8, pg.name[0..comma], " \t");
        if (std.ascii.eqlIgnoreCase(first, name)) return pg;
    }
    return null;
}

fn flagAllowed(a: std.mem.Allocator, page: *const Page, tok: []const u8) bool {
    if (tok.len > 2 and tok[0] == '-' and tok[1] != '-') {
        for (tok[1..]) |ch| {
            const one = [_]u8{ '-', ch };
            if (!flagAllowed(a, page, &one)) return false;
        }
        return true;
    }
    if (std.mem.eql(u8, tok, "-h") or std.mem.eql(u8, tok, "--help") or
        std.mem.eql(u8, tok, "-v") or std.mem.eql(u8, tok, "--version")) return true;
    for (page.options) |o| {
        if (std.mem.eql(u8, firstToken(o.flag), tok)) return true;
    }
    for (intent.canonicalOptions(a, page)) |o| {
        if (std.mem.eql(u8, o.token, tok)) return true;
    }
    return false;
}

const Verdict = struct { ok: bool, page: ?*const Page = null, reason: []const u8 = "" };

//TODO Verify an emitted command against the DB as a doublecheck confirm every segment's utility and every flag must be a documented option of that page
fn verify(a: std.mem.Allocator, db: *const Db, cmd: []const u8) Verdict {
    const t = std.mem.trim(u8, cmd, " \t\r\n");
    if (t.len == 0) return .{ .ok = false, .reason = "the model returned nothing" };
    if (std.mem.indexOf(u8, t, "NOT_CONVINCED") != null) return .{ .ok = false, .reason = "the model declined to compose a command" };
    var segs = std.mem.tokenizeAny(u8, t, "|;\n");
    var first_page: ?*const Page = null;
    while (segs.next()) |seg_raw| {
        const seg = std.mem.trim(u8, seg_raw, " \t");
        if (seg.len == 0) continue;
        const util = firstToken(seg);
        const page = findPageCi(db, util) orelse
            return .{ .ok = false, .reason = std.fmt.allocPrint(a, "`{s}` is not a QNX utility in the database", .{util}) catch "unknown utility" };
        if (first_page == null) first_page = page;
        var it = std.mem.tokenizeAny(u8, seg, " \t");
        _ = it.next();
        while (it.next()) |tok| {
            if (tok.len == 0 or tok[0] != '-') continue;
            if (!flagAllowed(a, page, tok))
                return .{ .ok = false, .page = page, .reason = std.fmt.allocPrint(a, "`{s}` is not a documented option of {s}", .{ tok, util }) catch "unknown option" };
        }
    }
    if (first_page == null) return .{ .ok = false, .reason = "no QNX utility found in the command" };
    return .{ .ok = true, .page = first_page };
}

fn simpleShortFlag(flag: []const u8) ?u8 {
    if (flag.len == 2 and flag[0] == '-' and std.ascii.isAlphanumeric(flag[1])) return flag[1];
    return null;
}

fn invocation(a: std.mem.Allocator, page: *const Page, options: []const Option, buf: []u8) []const u8 {
    if (options.len == 0) return page.name;
    const canonical = intent.canonicalOptions(a, page);
    var ordered: [MAX_SELECTED_OPTIONS]Option = undefined;
    var count: usize = 0;
    for (canonical) |co| {
        for (options) |o| {
            if (!std.mem.eql(u8, co.token, firstToken(o.flag))) continue;
            if (count < ordered.len) {
                ordered[count] = .{ .flag = co.flag, .meaning = co.desc };
                count += 1;
            }
            break;
        }
    }
    if (count == 0) return page.name;

    var pos: usize = 0;
    const put = struct {
        fn bytes(dst: []u8, used: *usize, src: []const u8) bool {
            if (src.len > dst.len -| used.*) return false;
            @memcpy(dst[used.* .. used.* + src.len], src);
            used.* += src.len;
            return true;
        }
    }.bytes;
    if (!put(buf, &pos, page.name)) return page.name;

    var all_simple = true;
    for (ordered[0..count]) |o| if (simpleShortFlag(o.flag) == null) {
        all_simple = false;
        break;
    };
    if (all_simple) {
        if (!put(buf, &pos, " -")) return page.name;
        for (ordered[0..count]) |o| {
            const ch = simpleShortFlag(o.flag).?;
            if (pos >= buf.len) return page.name;
            buf[pos] = ch;
            pos += 1;
        }
    } else {
        for (ordered[0..count]) |o| {
            if (!put(buf, &pos, " ") or !put(buf, &pos, o.flag)) return page.name;
        }
    }
    return buf[0..pos];
}

const HelpOptionBlock = struct { start: usize, end: usize, flag_field: []const u8 };

fn headingLevel(line: []const u8) usize {
    const t = std.mem.trimStart(u8, line, " \t");
    var n: usize = 0;
    while (n < t.len and t[n] == '#') : (n += 1) {}
    if (n == 0 or (n < t.len and !std.ascii.isWhitespace(t[n]))) return 0;
    return n;
}

fn isOptionsHeading(a: std.mem.Allocator, line: []const u8) bool {
    const level = headingLevel(line);
    if (level == 0) return false;
    const t = std.mem.trimStart(u8, line, " \t");
    const title = std.mem.trim(u8, t[level..], " \t:#");
    const lower = lowerCopy(a, title);
    return std.mem.startsWith(u8, lower, "options");
}

fn optionFieldHas(field: []const u8, token: []const u8) bool {
    if (token.len == 0) return false;
    var search: usize = 0;
    while (std.mem.indexOfPos(u8, field, search, token)) |at| {
        const end = at + token.len;
        const before_ok = at == 0 or field[at - 1] == ',' or std.ascii.isWhitespace(field[at - 1]);
        const after_ok = end == field.len or field[end] == ',' or field[end] == '[' or field[end] == '=' or field[end] == '|' or std.ascii.isWhitespace(field[end]);
        if (before_ok and after_ok) return true;
        search = at + 1;
    }
    return false;
}

fn activeCommandFlags(a: std.mem.Allocator, page: *const Page, command: []const u8) []const []const u8 {
    const canonical = intent.canonicalOptions(a, page);
    var flags: std.ArrayList([]const u8) = .empty;
    var words = std.mem.tokenizeAny(u8, command, " \t\r\n|");
    _ = words.next(); // the utility name
    while (words.next()) |word| {
        if (word.len < 2 or word[0] != '-') continue;
        var exact = false;
        for (canonical) |opt| if (std.mem.eql(u8, opt.token, word)) {
            exact = true;
            break;
        };
        if (exact) {
            flags.append(a, word) catch return flags.items;
            continue;
        }

        //FIXME Expand a compact short-option group into command order (e.g. -laS becomes -l, -a, -S) so a documented multi-character flag wins above
        if (word.len > 2 and word[1] != '-') {
            var can_expand = true;
            for (word[1..]) |ch| {
                const one = [_]u8{ '-', ch };
                var found = false;
                for (canonical) |opt| if (std.mem.eql(u8, opt.token, &one)) {
                    found = true;
                    break;
                };
                if (!found) {
                    can_expand = false;
                    break;
                }
            }
            if (can_expand) {
                for (word[1..]) |ch| {
                    const one = a.alloc(u8, 2) catch return flags.items;
                    one[0] = '-';
                    one[1] = ch;
                    flags.append(a, one) catch return flags.items;
                }
                continue;
            }
        }
        flags.append(a, word) catch return flags.items;
    }
    return flags.items;
}

fn orderedFallbackOptions(a: std.mem.Allocator, page: *const Page, command: []const u8) []const Option {
    const active = activeCommandFlags(a, page, command);
    if (active.len == 0 or page.options.len < 2) return page.options;
    const placed = a.alloc(bool, page.options.len) catch return page.options;
    @memset(placed, false);
    var ordered: std.ArrayList(Option) = .empty;
    for (active) |flag| {
        for (page.options, 0..) |opt, i| {
            if (placed[i] or !optionFieldHas(opt.flag, flag)) continue;
            ordered.append(a, opt) catch return page.options;
            placed[i] = true;
        }
    }
    for (page.options, 0..) |opt, i| if (!placed[i]) {
        ordered.append(a, opt) catch return page.options;
    };
    return ordered.items;
}

fn runsOnHeading(line: []const u8) ?usize {
    const level = headingLevel(line);
    if (level == 0) return null;
    const trimmed = std.mem.trimStart(u8, line, " \t");
    const title = std.mem.trim(u8, trimmed[level..], " \t:#");
    return if (std.ascii.eqlIgnoreCase(title, "runs on")) level else null;
}

fn platformLabel(page: *const Page) []const u8 {
    return if (page.is_qnx) "QNX OS" else "QNX OS, Linux";
}

//FIXME man may describe only the QNX build even when the command is also available on Linux
fn normalizeRunsOn(a: std.mem.Allocator, page: *const Page) []const u8 {
    const help = page.help;
    var start: usize = 0;
    var content_start: usize = 0;
    var section_end: usize = help.len;
    var section_level: usize = 0;
    var found = false;

    while (start <= help.len) {
        const end = std.mem.indexOfScalarPos(u8, help, start, '\n') orelse help.len;
        const line = help[start..end];
        const level = headingLevel(line);
        if (!found) {
            if (runsOnHeading(line)) |runs_level| {
                found = true;
                section_level = runs_level;
                content_start = if (end < help.len) end + 1 else end;
            }
        } else if (level != 0 and level <= section_level) {
            section_end = start;
            break;
        }
        if (end == help.len) break;
        start = end + 1;
    }

    var normalized: std.ArrayList(u8) = .empty;
    if (!found) {
        normalized.appendSlice(a, "## Runs on:\n\n") catch return help;
        normalized.appendSlice(a, platformLabel(page)) catch return help;
        normalized.appendSlice(a, "\n\n") catch return help;
        normalized.appendSlice(a, help) catch return help;
        return normalized.items;
    }

    normalized.appendSlice(a, help[0..content_start]) catch return help;
    normalized.append(a, '\n') catch return help;
    normalized.appendSlice(a, platformLabel(page)) catch return help;
    normalized.appendSlice(a, "\n\n") catch return help;
    normalized.appendSlice(a, help[section_end..]) catch return help;
    return normalized.items;
}

//TODO resort option bullets named by the emitted Run command to the front of the Options section preserving order below
fn prioritizeRunOptions(a: std.mem.Allocator, page: *const Page, command: []const u8) []const u8 {
    const active = activeCommandFlags(a, page, command);
    if (active.len == 0 or page.help.len == 0) return page.help;

    var section_start: ?usize = null;
    var section_content: usize = 0;
    var section_end = page.help.len;
    var section_level: usize = 0;
    var line_start: usize = 0;
    while (line_start <= page.help.len) {
        const line_end = std.mem.indexOfScalarPos(u8, page.help, line_start, '\n') orelse page.help.len;
        const line = page.help[line_start..line_end];
        const level = headingLevel(line);
        if (section_start == null) {
            if (isOptionsHeading(a, line)) {
                section_start = line_start;
                section_content = if (line_end < page.help.len) line_end + 1 else line_end;
                section_level = level;
            }
        } else if (level != 0 and level <= section_level) {
            section_end = line_start;
            break;
        }
        if (line_end == page.help.len) break;
        line_start = line_end + 1;
    }
    _ = section_start orelse return page.help;

    var blocks: std.ArrayList(HelpOptionBlock) = .empty;
    line_start = section_content;
    while (line_start < section_end) {
        const line_end = std.mem.indexOfScalarPos(u8, page.help, line_start, '\n') orelse section_end;
        const line = page.help[line_start..line_end];
        const trimmed = std.mem.trimStart(u8, line, " \t");
        if (std.mem.startsWith(u8, trimmed, "- **")) {
            const flag_start = 4;
            if (std.mem.indexOfPos(u8, trimmed, flag_start, "**")) |flag_end| {
                blocks.append(a, .{ .start = line_start, .end = section_end, .flag_field = trimmed[flag_start..flag_end] }) catch return page.help;
            }
        }
        if (line_end == section_end) break;
        line_start = line_end + 1;
    }
    if (blocks.items.len < 2) return page.help;

    for (blocks.items, 0..) |*block, i| {
        if (i + 1 < blocks.items.len) block.end = blocks.items[i + 1].start;
    }

    var order: std.ArrayList(usize) = .empty;
    const placed = a.alloc(bool, blocks.items.len) catch return page.help;
    @memset(placed, false);
    var matched = false;
    for (active) |flag| {
        for (blocks.items, 0..) |block, i| {
            if (placed[i] or !optionFieldHas(block.flag_field, flag)) continue;
            order.append(a, i) catch return page.help;
            placed[i] = true;
            matched = true;
        }
    }
    if (!matched) return page.help;
    for (blocks.items, 0..) |_, i| if (!placed[i]) {
        order.append(a, i) catch return page.help;
    };

    var reordered: std.ArrayList(u8) = .empty;
    reordered.appendSlice(a, page.help[0..blocks.items[0].start]) catch return page.help;
    for (order.items) |i| reordered.appendSlice(a, page.help[blocks.items[i].start..blocks.items[i].end]) catch return page.help;
    reordered.appendSlice(a, page.help[section_end..]) catch return page.help;
    return reordered.items;
}

fn renderPageMd(out: *std.ArrayList(u8), page: *const Page, run_cmd: ?[]const u8, a: std.mem.Allocator) void {
    out.appendSlice(a, "# ") catch {};
    out.appendSlice(a, page.name) catch {};
    if (page.syntax.len != 0) {
        out.appendSlice(a, "\n\n> ") catch {};
        out.appendSlice(a, page.syntax) catch {};
    }
    if (run_cmd) |cmd| {
        out.appendSlice(a, "\n\n**Run:** `") catch {};
        out.appendSlice(a, cmd) catch {};
        out.appendSlice(a, "`") catch {};
    }
    out.appendSlice(a, "\n\n") catch {};
    if (page.help.len != 0) {
        const display_page = Page{ .name = page.name, .desc = page.desc, .is_qnx = page.is_qnx, .syntax = page.syntax, .help = normalizeRunsOn(a, page), .options = page.options };
        const help = if (run_cmd) |cmd| prioritizeRunOptions(a, &display_page, cmd) else display_page.help;
        out.appendSlice(a, help) catch {};
    } else {
        out.appendSlice(a, "## Runs on:\n\n") catch {};
        out.appendSlice(a, platformLabel(page)) catch {};
        out.appendSlice(a, "\n\n") catch {};
        out.appendSlice(a, page.desc) catch {};
        if (page.options.len > 0) {
            out.appendSlice(a, "\n\n## Options\n\n") catch {};
            const options = if (run_cmd) |cmd| orderedFallbackOptions(a, page, cmd) else page.options;
            for (options) |o| {
                out.appendSlice(a, "- **") catch {};
                out.appendSlice(a, o.flag) catch {};
                out.appendSlice(a, "** — ") catch {};
                out.appendSlice(a, o.meaning) catch {};
                out.appendSlice(a, "\n") catch {};
            }
        }
    }
    out.appendSlice(a, "\n") catch {};
}

fn renderHelp(out: *std.ArrayList(u8), page: *const Page, a: std.mem.Allocator) void {
    renderPageMd(out, page, null, a);
}

fn renderCommand(out: *std.ArrayList(u8), page: *const Page, cmd: ?[]const u8, a: std.mem.Allocator) void {
    renderPageMd(out, page, cmd, a);
}

fn diagnostics(out: *std.ArrayList(u8), a: std.mem.Allocator, ans: *const Answer, p_cmd: f32) void {
    const w = struct {
        fn f(list: *std.ArrayList(u8), al: std.mem.Allocator, comptime fmt: []const u8, args: anytype) void {
            const s = std.fmt.allocPrint(al, fmt, args) catch return;
            list.appendSlice(al, s) catch {};
        }
    };
    out.appendSlice(a, "\n# stages: cmd-vs-help P(true)= ") catch {};
    w.f(out, a, "{d:.3}", .{p_cmd});
    out.appendSlice(a, " | command ") catch {};
    out.appendSlice(a, ans.page) catch {};
    out.appendSlice(a, " conf=") catch {};
    w.f(out, a, "{d:.3}", .{ans.command_confidence});
    out.appendSlice(a, " calls=") catch {};
    w.f(out, a, "{d}", .{ans.calls});
    if (ans.literal) out.appendSlice(a, " | literal") catch {};
    if (ans.kind == .command) {
        out.appendSlice(a, " | need-option P(true)=") catch {};
        w.f(out, a, "{d:.3}", .{ans.need_option});
        if (ans.options.len != 0) {
            out.appendSlice(a, " | option ") catch {};
            for (ans.options, 0..) |o, i| {
                if (i != 0) out.appendSlice(a, ",") catch {};
                out.appendSlice(a, o.flag) catch {};
            }
            out.appendSlice(a, " conf=") catch {};
            w.f(out, a, "{d:.3}", .{ans.option_confidence});
        }
    }
    if (ans.command_confidence < LOW_CONF) out.appendSlice(a, " | LOW CONFIDENCE") catch {};
    out.appendSlice(a, "\n") catch {};
}

fn canonicalToOption(c: intent.CanonOption) Option {
    return .{ .flag = c.flag, .meaning = c.desc };
}

//HACK GLiDE-arbitrated lookup by deterministic retrieval to build a clean candidate set and arbitrating only options that are genuinely ambiguous
pub fn askGlide(handle: Handle, db_bytes: []const u8, question: []const u8, out: *std.ArrayList(u8), a: std.mem.Allocator, gen: ?Generator, debug: bool) Error!Answer {
    const q = std.mem.trim(u8, question, " \t\r\n");
    if (q.len == 0) return Error.EmptyQuestion;
    if (db_bytes.len == 0) return Error.BadDb;

    var db = try loadDb(a, db_bytes);
    defer db.deinit();

    var ans = Answer{};

    const ql = lowerCopy(a, q);
    if (intent.outOfScope(ql)) {
        ans.convinced = false;
        ans.alert = "this request isn't a QNX task"; //HACK Non-QNX request -> abstain before doing any selection.
        ans.page = "none";
        if (debug) diagnostics(out, a, &ans, 1.0);
        return ans;
    }

    // MARK: - stage 1: retrieve the shortlist. Explicit help/manual phrasing is a documentation lookup, not a command decision (e.g. "show the manual for ar")
    const pages = retrieve(a, &db, q, RETRIEVE_K);
    if (pages.len == 0) return Error.NoPages;
    if (wantsHelp(ql)) {
        const page = pages[0];
        ans.kind = .help;
        ans.page = a.dupe(u8, page.name) catch page.name;
        ans.paste = a.dupe(u8, page.name) catch page.name;
        renderHelp(out, page, a);
        if (debug) diagnostics(out, a, &ans, 0.0);
        return ans;
    }

    const p_cmd: f32 = 1.0;

    // MARK: - stage 2: use deterministic retrieval when it has a large score margin and let GLiDE arbitrate only ambiguous shortlists
    var qtokens: std.ArrayList([]const u8) = .empty;
    intent.tokenizeInto(q, &qtokens, a);
    const top_score = intent.scorePage(a, qtokens.items, pages[0]);
    var second_score: f32 = 0;
    for (pages[1..]) |candidate| second_score = @max(second_score, intent.scorePage(a, qtokens.items, candidate));
    const retrieval_confident = top_score >= intent.RETRIEVAL_MIN_SCORE and
        (pages.len == 1 or top_score - second_score >= intent.RETRIEVAL_MARGIN);

    var page: *const Page = pages[0];
    var confident = retrieval_confident;
    if (!retrieval_confident) {
        var cands: std.ArrayList(Cand) = .empty;
        for (pages) |pg| cands.append(a, .{ .key = pg.name, .desc = evidence(a, pg) }) catch return Error.DecisionFailed;
        const c2 = try chooseGated(handle, a, q, "Which QNX utility should handle this request?", cands.items);
        ans.calls += 1;
        page = pages[c2.idx];
        ans.command_confidence = c2.p1;
        confident = c2.p1 >= LOW_CONF and (c2.p1 - c2.p2) >= MARGIN;
    } else {
        ans.command_confidence = 1.0;
    }
    ans.page = a.dupe(u8, page.name) catch page.name;

    ans.kind = .command;

    //MARK: - stage 3: canonical retrieval no invented option because description mentions the same object as request (e.g. choosing cp -R for "copy files and directories")
    var chosen: std.ArrayList(Option) = .empty;
    var chosen_canonical: std.ArrayList(intent.CanonOption) = .empty;
    if (page.options.len > 0) {
        var ranked = intent.rankOptions(a, page, q);
        if (ranked.len != 0 and ranked[0].matched > 0 and intent.hasSpecificOptionIntent(a, page, q)) {
            ans.need_option = 1.0;

            while (ranked.len != 0 and chosen.items.len < MAX_SELECTED_OPTIONS) {
                const top = ranked[0];
                if (top.matched == 0) break;
                const second = if (ranked.len > 1) ranked[1] else null;
                var picked: ?intent.RankedOption = null;

                if (intent.optionRankIsClear(top, second)) {
                    picked = top;
                    ans.option_confidence = 1.0;
                } else {
                    var oc: std.ArrayList(Cand) = .empty;
                    var tied: std.ArrayList(intent.RankedOption) = .empty;
                    for (ranked) |r| {
                        if (tied.items.len >= 6) break;
                        if (r.score < top.score - intent.OPTION_TIE_MARGIN) break;
                        if (r.matched == 0) continue;
                        oc.append(a, .{ .key = r.option.flag, .desc = r.option.desc }) catch return Error.DecisionFailed;
                        tied.append(a, r) catch return Error.DecisionFailed;
                    }
                    if (oc.items.len == 0) break;
                    var obuf: [128]u8 = undefined;
                    const oinstr = std.fmt.bufPrint(&obuf, "Which option of `{s}` does this request need, if any?", .{page.name}) catch "Which option does this request need?";
                    const c4 = try chooseGated(handle, a, q, oinstr, oc.items);
                    ans.calls += 1;
                    ans.option_confidence = c4.p1;
                    if (c4.p1 >= LOW_CONF and (c4.p1 - c4.p2) >= MARGIN) picked = tied.items[c4.idx];
                }

                const selected = picked orelse break;
                chosen.append(a, canonicalToOption(selected.option)) catch return Error.DecisionFailed;
                chosen_canonical.append(a, selected.option) catch return Error.DecisionFailed;
                ranked = intent.rankOptionsExcluding(a, page, q, chosen_canonical.items);
            }
            ans.options = chosen.items;
            if (chosen.items.len == 1) ans.option = chosen.items[0];
        }
    }
    //MARK: - stage 4 unconvinced escape
    if (!confident) {
        ans.convinced = false;
        ans.alert = std.fmt.allocPrint(a, "best guess `{s}` isn't a confident match", .{page.name}) catch "the model is not convinced";
        renderPageMd(out, page, null, a);
        if (debug) diagnostics(out, a, &ans, p_cmd);
        return ans;
    }

    //MARK: - stage 5: compose, then verify against the DB
    const g = gen orelse {
        var pb: [256]u8 = undefined;
        const cmd = invocation(a, page, chosen.items, &pb);
        ans.paste = a.dupe(u8, cmd) catch cmd;
        renderCommand(out, page, cmd, a);
        if (debug) diagnostics(out, a, &ans, p_cmd);
        return ans;
    };
    const one = [_]*const Page{page};
    switch (g.run(g.ctx, &one, chosen.items, q, a)) {
        .command => |cmd| {
            const v = verify(a, &db, cmd);
            if (v.ok and v.page != null) {
                ans.paste = a.dupe(u8, cmd) catch cmd;
                renderCommand(out, v.page.?, cmd, a);
            } else {
                ans.convinced = false;
                ans.alert = v.reason;
                renderPageMd(out, page, null, a);
            }
        },
        .not_convinced => |why| {
            ans.convinced = false;
            ans.alert = if (why.len != 0) why else "the model declined to compose a command";
            renderPageMd(out, page, null, a);
        },
    }
    if (debug) diagnostics(out, a, &ans, p_cmd);
    return ans;
}

pub fn askGen(db_bytes: []const u8, question: []const u8, out: *std.ArrayList(u8), a: std.mem.Allocator, gen: ?Generator, debug: bool) Error!Answer {
    const q = std.mem.trim(u8, question, " \t\r\n");
    if (q.len == 0) return Error.EmptyQuestion;
    if (db_bytes.len == 0) return Error.BadDb;

    var db = try loadDb(a, db_bytes);
    defer db.deinit();

    var ans = Answer{};
    const pages = retrieve(a, &db, q, 3);
    if (pages.len == 0) return Error.NoPages;
    const top = pages[0];
    ans.page = a.dupe(u8, top.name) catch top.name;

    const ql = lowerCopy(a, q);
    if (wantsHelp(ql)) {
        ans.kind = .help;
        ans.paste = a.dupe(u8, top.name) catch top.name;
        renderHelp(out, top, a);
        if (debug) diagnostics(out, a, &ans, 1.0);
        return ans;
    }

    const g = gen orelse {
        ans.paste = a.dupe(u8, top.name) catch top.name;
        renderCommand(out, top, top.name, a);
        return ans;
    };

    ans.calls = 1;
    switch (g.run(g.ctx, pages, &.{}, q, a)) {
        .command => |cmd| {
            const v = verify(a, &db, cmd);
            if (v.ok and v.page != null) {
                const pg = v.page.?;
                ans.page = a.dupe(u8, pg.name) catch pg.name;
                ans.command_confidence = 1.0;
                ans.paste = a.dupe(u8, cmd) catch cmd;
                renderCommand(out, pg, cmd, a);
            } else {
                ans.convinced = false;
                ans.alert = v.reason;
                renderPageMd(out, top, null, a);
            }
        },
        .not_convinced => |why| {
            ans.convinced = false;
            ans.alert = if (why.len != 0) why else "the model declined to compose a command";
            renderPageMd(out, top, null, a);
        },
    } //TODO verify against the DB after the choice
    if (debug) diagnostics(out, a, &ans, 1.0);
    return ans;
}

pub fn ask(handle: Handle, db_bytes: []const u8, question: []const u8, debug: bool, out: *std.ArrayList(u8), a: std.mem.Allocator, gen: ?Generator) Error!Answer {
    return askGlide(handle, db_bytes, question, out, a, gen, debug); //NOTE entrypoint for benchmark
}

pub fn renderManPage(db_bytes: []const u8, name: []const u8, out: *std.ArrayList(u8), a: std.mem.Allocator) ?[]const u8 {
    if (db_bytes.len == 0 or name.len == 0) return null;
    var db = loadDb(a, db_bytes) catch return null;
    defer db.deinit();
    const trimmed = std.mem.trim(u8, name, " \t\r\n");
    for (db.pages) |*pg| {
        if (std.ascii.eqlIgnoreCase(pg.name, trimmed)) {
            renderHelp(out, pg, a);
            return a.dupe(u8, pg.name) catch pg.name;
        }
    }
    //HACK we look for an exact match before trying to look for partial matches eg. aliases like dir,vdir etc in the man
    for (db.pages) |*pg| {
        const comma = std.mem.indexOfScalar(u8, pg.name, ',') orelse continue;
        const first = std.mem.trim(u8, pg.name[0..comma], " \t");
        if (std.ascii.eqlIgnoreCase(first, trimmed)) {
            renderHelp(out, pg, a);
            return a.dupe(u8, trimmed) catch trimmed;
        }
    }
    return null;
}

test "buildReq emits valid decision JSON" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const req = try buildReq(a, "state", "noul", "instructions", &.{
        .{ .key = "true", .desc = "yes" },
        .{ .key = "false", .desc = "no" },
    });
    const parsed = try std.json.parseFromSliceLeaky(std.json.Value, a, req, .{});
    try std.testing.expect(parsed == .object);
    const questions = parsed.object.get("questions").?.object;
    try std.testing.expect(questions.get("q") != null);
}

test "help intent uses word boundaries" {
    try std.testing.expect(wantsHelp("show the manual for ar"));
    try std.testing.expect(wantsHelp("what does mount do?"));
    try std.testing.expect(!wantsHelp("manually copy files"));
    try std.testing.expect(!wantsHelp("search a whole tree for a pattern"));
}

test "multi-option request composes compact short flags" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const db_bytes = try std.Io.Dir.cwd().readFileAlloc(std.testing.io, "python/fixtures/dataset_qnx_commands.json", a, .limited(32 * 1024 * 1024));
    var db = try loadDb(a, db_bytes);
    defer db.deinit();
    var storage: u8 = 0;
    const handle: Handle = @ptrCast(&storage);
    const cases = [_]struct { question: []const u8, expected: []const u8 }{
        .{ .question = "list all hidden entries sorted largest first", .expected = "ls -aS" },
        .{ .question = "search files recursively and ignore case", .expected = "grep -ir" },
        .{ .question = "create an archive and compress it with gzip", .expected = "tar -cz" },
        .{ .question = "copy a directory recursively and preserve timestamps and permissions", .expected = "cp -pR" },
        .{ .question = "show total disk usage only using human readable units", .expected = "du -hs" },
        .{ .question = "install files with verbose output and create leading directories", .expected = "install -Dv" },
        .{ .question = "mount a filesystem, increase verbosity, and skip fstab lookup", .expected = "mount -bv" },
        .{ .question = "in sed, suppress default output and treat files separately", .expected = "sed -ns" },
        .{ .question = "extract a gzip-compressed tar archive", .expected = "tar -x" },
        .{ .question = "create a gzip-compressed tar archive", .expected = "tar -c" },
    };
    for (cases) |case| {
        var out: std.ArrayList(u8) = .empty;
        const ans = try askGlide(handle, db_bytes, case.question, &out, a, null, false);
        try std.testing.expectEqualStrings(case.expected, ans.paste);
        try std.testing.expect(verify(a, &db, ans.paste).ok);
    }
}

test "Run flags lead the matching Options bullets in command order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const db_bytes = try std.Io.Dir.cwd().readFileAlloc(std.testing.io, "python/fixtures/dataset_qnx_commands.json", a, .limited(32 * 1024 * 1024));
    var db = try loadDb(a, db_bytes);
    defer db.deinit();
    const page = findPageCi(&db, "ls").?;
    var rendered: std.ArrayList(u8) = .empty;
    renderPageMd(&rendered, page, "ls -laS", a);

    const pos_l = std.mem.indexOf(u8, rendered.items, "- **-l**") orelse return error.MissingLongListing;
    const pos_a = std.mem.indexOf(u8, rendered.items, "- **-a**") orelse return error.MissingAllEntries;
    const pos_s = std.mem.indexOf(u8, rendered.items, "- **-S**") orelse return error.MissingSizeSort;
    const pos_one = std.mem.indexOf(u8, rendered.items, "- **-1**") orelse return error.MissingOnePerLine;
    try std.testing.expect(pos_l < pos_a);
    try std.testing.expect(pos_a < pos_s);
    try std.testing.expect(pos_s < pos_one);
}
