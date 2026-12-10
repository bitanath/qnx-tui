const e = @import("agents");
const std = @import("std");
const Handle = @typeInfo(@TypeOf(e.model_decision)).@"fn".param_types[0].?;

//   MARK: - The Glide command cascade to ensure correct commanding
//   1. command vs help                 (noul)
//   2. which command                   (choice, chunked + confirmed)
//   3. does the request need an option  (noul)
//   4. which option                    (choice, chunked + confirmed)
const CHUNK: usize = 24;
const HINT_CAP: usize = 96;
const TOPN: usize = 24;
const LOW_CONF: f32 = 0.50;
const DEFAULT_KEY = "(no option)";

pub const Error = error{
    BadDb,
    NoPages,
    EmptyQuestion,
    DecisionFailed,
};

pub fn errorMessage(err: Error) []const u8 {
    return switch (err) {
        Error.BadDb => "command database is malformed",
        Error.NoPages => "command database has no pages",
        Error.EmptyQuestion => "empty question",
        Error.DecisionFailed => "decision failed (model or prompt)",
    };
}

pub const Option = struct { flag: []const u8, meaning: []const u8 };

pub const Page = struct {
    name: []const u8,
    desc: []const u8,
    hint: []const u8,
    syntax: []const u8,
    help: []const u8,
    options: []const Option,
};

pub const Db = struct {
    arena: std.heap.ArenaAllocator,
    pages: []const Page,

    pub fn deinit(self: *Db) void {
        self.arena.deinit();
    }
};

const Cand = struct { key: []const u8, desc: []const u8 };
const Ranked = struct { pg: *const Page, s: f32 };

// HACK Prevent Utility names that are ordinary English words as a literal mention = resolution
const COMMON_NAMES = [_][]const u8{
    "ability", "ascii",  "bison",    "cal",     "cat",   "clear", "cut",  "date",   "dumper", "echo",
    "elvis",   "env",    "expand",   "false",   "file",  "find",  "flex", "fold",   "freeze", "gawk",
    "ham",     "head",   "indent",   "install", "join",  "kill",  "less", "link",   "login",  "make",
    "melt",    "more",   "mount",    "nice",    "paste", "patch", "pipe", "python", "random", "route",
    "rust",    "script", "shutdown", "size",    "slay",  "sleep", "sort", "split",  "strip",  "sync",
    "tail",    "tar",    "tee",      "test",    "tic",   "time",  "top",  "touch",  "true",   "truncate",
    "unlink",  "use",    "view",     "which",   "wipe",  "yes",
};

fn str(v: ?std.json.Value) []const u8 {
    const x = v orelse return "";
    return switch (x) {
        .string => |s| s,
        else => "",
    };
}

pub fn loadDb(alloc: std.mem.Allocator, bytes: []const u8) Error!Db {
    var arena = std.heap.ArenaAllocator.init(alloc);
    errdefer arena.deinit();
    const a = arena.allocator();

    const root = std.json.parseFromSliceLeaky(std.json.Value, a, bytes, .{}) catch return Error.BadDb;
    const obj = switch (root) {
        .object => |o| o,
        else => return Error.BadDb,
    };
    const arr = switch (obj.get("pages") orelse return Error.BadDb) {
        .array => |x| x,
        else => return Error.BadDb,
    };
    if (arr.items.len == 0) return Error.NoPages;

    const pages = a.alloc(Page, arr.items.len) catch return Error.BadDb;
    var n: usize = 0;
    for (arr.items) |item| {
        const po = switch (item) {
            .object => |o| o,
            else => continue,
        };
        const name = str(po.get("name"));
        if (name.len == 0) continue;
        const desc = str(po.get("desc"));
        var opts = a.alloc(Option, 0) catch return Error.BadDb;
        if (po.get("options")) |ov| {
            if (ov == .array) {
                const oitems = ov.array.items;
                const buf = a.alloc(Option, oitems.len) catch return Error.BadDb;
                var m: usize = 0;
                for (oitems) |oitem| {
                    if (oitem != .object) continue;
                    const flag = str(oitem.object.get("flag"));
                    if (flag.len == 0) continue;
                    buf[m] = .{ .flag = flag, .meaning = str(oitem.object.get("meaning")) };
                    m += 1;
                }
                opts = buf[0..m];
            }
        }
        const hint_raw = str(po.get("hint"));
        pages[n] = .{
            .name = name,
            .desc = desc,
            .hint = if (hint_raw.len != 0) hint_raw else desc,
            .syntax = str(po.get("syntax")),
            .help = str(po.get("help")),
            .options = opts,
        };
        n += 1;
    }
    if (n == 0) return Error.NoPages;
    return .{ .arena = arena, .pages = pages[0..n] };
}

fn clipped(v: []const u8) []const u8 {
    return if (v.len <= HINT_CAP) v else v[0..HINT_CAP];
}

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

// FIXME Score one question. Returns the number of options scored and fills `probs`.
fn decide(handle: Handle, a: std.mem.Allocator, state: []const u8, kind: []const u8, instructions: []const u8, pairs: []const Cand, probs: []f32) Error!usize {
    const req = try buildReq(a, state, kind, instructions, pairs);
    var buf: [64]f32 = undefined;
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
    var probs: [26]f32 = undefined;
    const n = try decide(handle, a, state, "choice", instructions, cands, &probs);
    if (n == 0) return Error.DecisionFailed;
    const best = argmax(probs[0..n]);
    return .{ .idx = best, .prob = probs[best] };
}

fn noul(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, true_desc: []const u8, false_desc: []const u8) Error!f32 {
    const pairs = [_]Cand{
        .{ .key = "true", .desc = true_desc },
        .{ .key = "false", .desc = false_desc },
    };
    var probs: [2]f32 = undefined;
    _ = try decide(handle, a, state, "noul", instructions, &pairs, &probs);
    return probs[0];
}

/// Choose among an arbitrary number of candidates: single call when they fit,
/// otherwise chunk + a confirming decision over the per-chunk winners.
fn route(handle: Handle, a: std.mem.Allocator, state: []const u8, instructions: []const u8, cands: []const Cand) Error!struct { idx: usize, prob: f32, passes: usize } {
    if (cands.len <= CHUNK) {
        const r = try choose(handle, a, state, instructions, cands);
        return .{ .idx = r.idx, .prob = r.prob, .passes = 1 };
    }
    var winners: std.ArrayList(Cand) = .empty;
    var passes: usize = 0;
    var i: usize = 0;
    while (i < cands.len) : (i += CHUNK) {
        const end = @min(i + CHUNK, cands.len);
        const r = try choose(handle, a, state, instructions, cands[i..end]);
        winners.append(a, cands[i + r.idx]) catch return Error.DecisionFailed;
        passes += 1;
    }
    const sub = try route(handle, a, state, instructions, winners.items);
    const wk = winners.items[sub.idx].key;
    var idx: usize = 0;
    for (cands, 0..) |cd, k| {
        if (std.mem.eql(u8, cd.key, wk)) {
            idx = k;
            break;
        }
    }
    return .{ .idx = idx, .prob = sub.prob, .passes = passes + sub.passes };
}

fn tokenizeInto(s: []const u8, out: *std.ArrayList([]const u8), a: std.mem.Allocator) void {
    var it = std.mem.tokenizeAny(u8, s, " \t\r\n,.;:!?()[]{}\"'`/\\|-");
    while (it.next()) |t| {
        if (t.len < 2) continue;
        out.append(a, t) catch return;
    }
}

fn containsWord(hay: []const u8, needle: []const u8) bool {
    if (needle.len == 0) return false;
    var i: usize = 0;
    while (std.mem.indexOfPos(u8, hay, i, needle)) |p| {
        const before_ok = p == 0 or !std.ascii.isAlphanumeric(hay[p - 1]);
        const end = p + needle.len;
        const after_ok = end >= hay.len or !std.ascii.isAlphanumeric(hay[end]);
        if (before_ok and after_ok) return true;
        i = p + 1;
    }
    return false;
}

fn isCommonName(name: []const u8) bool {
    for (COMMON_NAMES) |n| if (std.ascii.eqlIgnoreCase(n, name)) return true;
    return false;
}

fn scorePage(question_tokens: []const []const u8, question_lower: []const u8, pg: *const Page, scratch: *std.ArrayList([]const u8), a: std.mem.Allocator) f32 {
    var s: f32 = 0;
    if (!isCommonName(pg.name) and containsWord(question_lower, pg.name)) s += 100;
    scratch.clearRetainingCapacity();
    tokenizeInto(pg.name, scratch, a);
    tokenizeInto(pg.hint, scratch, a);
    for (scratch.items) |hw| {
        for (question_tokens) |qw| {
            if (std.ascii.eqlIgnoreCase(hw, qw)) s += 1;
        }
    }
    return s;
}

fn findPage(db: *const Db, name: []const u8) ?*const Page {
    for (db.pages) |*pg| if (std.mem.eql(u8, pg.name, name)) return pg;
    return null;
}

/// The page the user literally named (whole-word, distinctive). Longest match wins.
fn findLiteralPage(db: *const Db, ql: []const u8) ?*const Page {
    var best: ?*const Page = null;
    for (db.pages) |*pg| {
        const nm = pg.name;
        if (nm.len < 2) continue;
        if (std.mem.indexOfScalar(u8, nm, ',') != null) continue;
        if (std.mem.indexOfScalar(u8, nm, ' ') != null) continue;
        if (isCommonName(nm)) continue;
        if (containsWord(ql, nm)) {
            if (best == null or nm.len > best.?.name.len) best = pg;
        }
    }
    return best;
}

fn findOption(page: *const Page, flag: []const u8) ?Option {
    for (page.options) |o| if (std.mem.eql(u8, o.flag, flag)) return o;
    return null;
}

fn shortFlag(flag: []const u8) []const u8 {
    var i: usize = 0;
    while (i < flag.len and flag[i] != ' ' and flag[i] != '\t') i += 1;
    return flag[0..i];
}

pub const Answer = struct {
    kind: enum { help, command } = .command,
    page: []const u8 = "",
    option: ?Option = null,
    command_confidence: f32 = 0,
    option_confidence: f32 = 0,
    need_option: f32 = 0,
    calls: usize = 0,
    literal: bool = false,
};

//TODO: - Run the cascade and append the rendered answer to `out`.
pub fn ask(handle: Handle, db_bytes: []const u8, question: []const u8, debug: bool, out: *std.ArrayList(u8), a: std.mem.Allocator) Error!Answer {
    const q = std.mem.trim(u8, question, " \t\r\n");
    if (q.len == 0) return Error.EmptyQuestion;
    if (db_bytes.len == 0) return Error.BadDb;

    var db = try loadDb(a, db_bytes);
    defer db.deinit();

    var ans = Answer{};

    //MARK: - stage 1: command vs help
    const p_cmd = try noul(handle, a, q, "Does the user want to run a command to accomplish a task, or do they only want information or help about a utility?", "Run a command to accomplish the task", "Only explain a utility or show its help");
    ans.calls += 1;

    //MARK: - stage 2: which command. A literal utility-name mention wins; else a shortlist feeds GLiDE.
    var question_lower_buf = a.alloc(u8, q.len) catch return Error.DecisionFailed;
    for (q, 0..) |ch, i| question_lower_buf[i] = std.ascii.toLower(ch);
    const ql = question_lower_buf;

    var page: *const Page = undefined;
    if (findLiteralPage(&db, ql)) |lp| {
        page = lp;
        ans.command_confidence = 1.0;
        ans.literal = true;
    } else {
        var question_tokens: std.ArrayList([]const u8) = .empty;
        tokenizeInto(q, &question_tokens, a);
        var ranked: std.ArrayList(Ranked) = .empty;
        var scratch: std.ArrayList([]const u8) = .empty;
        for (db.pages) |*pg| ranked.append(a, .{ .pg = pg, .s = scorePage(question_tokens.items, ql, pg, &scratch, a) }) catch return Error.DecisionFailed;
        std.mem.sort(Ranked, ranked.items, {}, struct {
            fn gt(_: void, x: Ranked, y: Ranked) bool {
                return x.s > y.s;
            }
        }.gt);

        var cand: std.ArrayList(Cand) = .empty;
        const top = @min(TOPN, ranked.items.len);
        var have_signal = false;
        for (ranked.items[0..top]) |r| {
            if (r.s > 0) have_signal = true;
            cand.append(a, .{ .key = r.pg.name, .desc = clipped(r.pg.hint) }) catch return Error.DecisionFailed;
        }
        if (!have_signal or cand.items.len == 0) {
            cand = .empty;
            for (db.pages) |*pg| cand.append(a, .{ .key = pg.name, .desc = clipped(pg.hint) }) catch return Error.DecisionFailed;
        }
        const r2 = try route(handle, a, q, "Which QNX utility should handle this request?", cand.items);
        ans.command_confidence = r2.prob;
        ans.calls += r2.passes;
        page = findPage(&db, cand.items[r2.idx].key) orelse return Error.BadDb;
    }
    ans.page = page.name;
    ans.kind = if (p_cmd >= 0.5) .command else .help;

    if (ans.kind == .help) {
        renderHelp(out, page, a);
        if (debug) diagnostics(out, a, &ans, p_cmd);
        return ans;
    }

    //MARK: - stage 3: does it need an option
    var instr_buf: [160]u8 = undefined;
    const instr = std.fmt.bufPrint(&instr_buf, "Does this request need a specific option of `{s}`, or is the default invocation enough?", .{page.name}) catch "Does this request need a specific option?";
    const p_opt = try noul(handle, a, q, instr, "A specific option is required", "The default invocation is enough");
    ans.calls += 1;
    ans.need_option = p_opt;

    if (p_opt >= 0.5 and page.options.len > 0) {
        var oc: std.ArrayList(Cand) = .empty;
        oc.append(a, .{ .key = DEFAULT_KEY, .desc = "Use the utility's default behaviour with no option" }) catch return Error.DecisionFailed;
        for (page.options) |o| oc.append(a, .{ .key = o.flag, .desc = clipped(o.meaning) }) catch return Error.DecisionFailed;
        var oinstr_buf: [128]u8 = undefined;
        const oinstr = std.fmt.bufPrint(&oinstr_buf, "Which option of `{s}` does this request need?", .{page.name}) catch "Which option does this request need?";
        const r4 = try route(handle, a, q, oinstr, oc.items);
        ans.option_confidence = r4.prob;
        ans.calls += r4.passes;
        if (!std.mem.eql(u8, oc.items[r4.idx].key, DEFAULT_KEY) and r4.prob >= LOW_CONF) {
            ans.option = findOption(page, oc.items[r4.idx].key) orelse ans.option;
        }
    }

    renderCommand(out, page, ans, a);
    if (debug) diagnostics(out, a, &ans, p_cmd);
    return ans;
}

fn outStr(out: *std.ArrayList(u8), a: std.mem.Allocator, s: []const u8) void {
    out.appendSlice(a, s) catch {};
}

fn renderHelp(out: *std.ArrayList(u8), page: *const Page, a: std.mem.Allocator) void {
    out.appendSlice(a, page.name) catch {};
    outStr(out, a, " — ");
    out.appendSlice(a, page.hint) catch {};
    outStr(out, a, "\n\n");
    out.appendSlice(a, page.help) catch {};
    if (page.options.len > 0) {
        outStr(out, a, "\n\nOptions:\n");
        for (page.options) |o| {
            outStr(out, a, "  ");
            out.appendSlice(a, o.flag) catch {};
            outStr(out, a, "  ");
            out.appendSlice(a, o.meaning) catch {};
            outStr(out, a, "\n");
        }
    }
    outStr(out, a, "\ncommand: ");
    out.appendSlice(a, page.syntax) catch {};
    outStr(out, a, "\n");
}

fn renderCommand(out: *std.ArrayList(u8), page: *const Page, ans: Answer, a: std.mem.Allocator) void {
    out.appendSlice(a, page.name) catch {};
    outStr(out, a, " — ");
    out.appendSlice(a, page.hint) catch {};
    outStr(out, a, "\n\n");
    if (ans.option) |o| {
        outStr(out, a, "Use ");
        out.appendSlice(a, page.name) catch {};
        outStr(out, a, " with option ");
        out.appendSlice(a, shortFlag(o.flag)) catch {};
        outStr(out, a, " — ");
        out.appendSlice(a, o.meaning) catch {};
        outStr(out, a, ".\n\ncommand: ");
        out.appendSlice(a, page.name) catch {};
        outStr(out, a, " ");
        out.appendSlice(a, shortFlag(o.flag)) catch {};
        outStr(out, a, "\n");
    } else {
        outStr(out, a, "command: ");
        out.appendSlice(a, page.name) catch {};
        outStr(out, a, "\n");
    }
}

fn diagnostics(out: *std.ArrayList(u8), a: std.mem.Allocator, ans: *const Answer, p_cmd: f32) void {
    const w = struct {
        fn f(list: *std.ArrayList(u8), al: std.mem.Allocator, comptime fmt: []const u8, args: anytype) void {
            const s = std.fmt.allocPrint(al, fmt, args) catch return;
            list.appendSlice(al, s) catch {};
        }
    };
    outStr(out, a, "\n# stages: cmd-vs-help P(true)= ");
    w.f(out, a, "{d:.3}", .{p_cmd});
    outStr(out, a, " | command ");
    out.appendSlice(a, ans.page) catch {};
    outStr(out, a, " conf=");
    w.f(out, a, "{d:.3}", .{ans.command_confidence});
    outStr(out, a, " calls=");
    w.f(out, a, "{d}", .{ans.calls});
    if (ans.literal) outStr(out, a, " | literal");
    if (ans.kind == .command) {
        outStr(out, a, " | need-option P(true)=");
        w.f(out, a, "{d:.3}", .{ans.need_option});
        if (ans.option) |o| {
            outStr(out, a, " | option ");
            out.appendSlice(a, o.flag) catch {};
            outStr(out, a, " conf=");
            w.f(out, a, "{d:.3}", .{ans.option_confidence});
        }
    }
    if (ans.command_confidence < LOW_CONF) outStr(out, a, " | LOW CONFIDENCE");
    outStr(out, a, "\n");
}
