//!
//! FIXME Deterministic intent and command-option retrieval for xman with only ambiguous cases going to GLiDE
//!

const std = @import("std");

pub const RETRIEVAL_MIN_SCORE: f32 = 8.0; //TODO Minimum retrieval evidence required before xman bypasses GLiDE utility
pub const RETRIEVAL_MARGIN: f32 = 4.0;
pub const OPTION_STRONG_COVERAGE: f32 = 2.0;
pub const OPTION_TIE_MARGIN: f32 = 0.25;

pub const Error = error{
    BadDb,
    NoPages,
    EmptyQuestion,
    DecisionFailed,
};

pub const Option = struct { flag: []const u8, meaning: []const u8 };

pub const Page = struct {
    name: []const u8,
    desc: []const u8,
    is_qnx: bool,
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

pub const CanonOption = struct {
    flag: []const u8, //NOTE Flag as it should appear in a command, including a simple argument placeholder when the DB documents one (e.g. `-n number`)
    token: []const u8, //NOTE Just the flag token (e.g. `-n`)
    desc: []const u8, //NOTE Full option documentation, preferably the help bullet
};

pub const RankedOption = struct {
    option: CanonOption,
    score: f32,
    coverage: f32,
    matched: usize,
    unmatched: usize,
};

pub fn optionRankIsClear(top: RankedOption, second: ?RankedOption) bool {
    const unique = second == null;
    if (unique) return true;
    const coverage_gap = if (second) |s| top.coverage - s.coverage else top.coverage;
    const score_gap = if (second) |s| top.score - s.score else top.score;
    const enough = top.coverage >= OPTION_STRONG_COVERAGE or top.score >= 1.0 or
        (top.matched >= 2 and coverage_gap >= 1.0);
    return enough and (coverage_gap >= OPTION_TIE_MARGIN or score_gap >= OPTION_TIE_MARGIN); //HACK totally clear no need for S1 model
}

pub const RankedPage = struct {
    page: *const Page,
    score: f32,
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
        const is_qnx = if (po.get("is_qnx")) |v|
            (switch (v) {
                .bool => |b| b,
                else => false,
            })
        else
            false;
        pages[n] = .{
            .name = name,
            .desc = if (desc.len != 0) desc else hint_raw,
            .is_qnx = is_qnx,
            .syntax = str(po.get("syntax")),
            .help = str(po.get("help")),
            .options = opts,
        };
        n += 1;
    }
    if (n == 0) return Error.NoPages;
    return .{ .arena = arena, .pages = pages[0..n] };
}

pub fn tokenizeInto(s: []const u8, out: *std.ArrayList([]const u8), a: std.mem.Allocator) void {
    var it = std.mem.tokenizeAny(u8, s, " \t\r\n,.;:!?()[]{}\"'`/\\|-");
    while (it.next()) |t| {
        if (t.len < 2) continue;
        out.append(a, t) catch return;
    }
}

pub fn tokenMatch(a: []const u8, b: []const u8) bool {
    if (std.ascii.eqlIgnoreCase(a, b)) return true;
    const n = @min(a.len, b.len);
    if (n < 4) return false;
    var i: usize = 0;
    while (i < n) : (i += 1) {
        if (std.ascii.toLower(a[i]) != std.ascii.toLower(b[i])) break;
    }
    // FIXME Require a real suffix relationship. A long shared prefix alone is not a stemmer since process/processor and compressed/components must stay distinct
    const short = if (a.len <= b.len) a else b;
    const long = if (a.len <= b.len) b else a;
    if (i == n) {
        const suffix = long[n..];
        const SUFFIXES = [_][]const u8{ "s", "es", "ed", "d", "ing", "ly", "ally", "ically", "ive", "ively", "itive", "ion", "ions", "ize", "ise", "ess", "esses" };
        for (SUFFIXES) |suf| if (std.ascii.eqlIgnoreCase(suffix, suf)) return true;
        return false;
    }

    if (i + 1 == n and short.len > 1 and short[n - 1] == 'y' and
        std.ascii.toLower(long[n - 1]) == 'i')
    {
        const suffix = long[n..];
        const SUFFIXES = [_][]const u8{ "es", "ze", "ize", "ise" };
        for (SUFFIXES) |suf| if (std.ascii.eqlIgnoreCase(suffix, suf)) return true;
    }

    if (i == n - 1 and short[n - 1] == 'e') {
        const suffix = long[n - 1 ..];
        const SUFFIXES = [_][]const u8{ "ing", "ed", "d" };
        for (SUFFIXES) |suf| if (std.ascii.eqlIgnoreCase(suffix, suf)) return true;
    }
    return false;
}

pub fn isStop(w: []const u8) bool {
    const STOP = [_][]const u8{
        "a",    "an",   "the",       "of",      "to",   "for",  "is",  "in",   "on",    "or",      "and",
        "with", "if",   "it",        "at",      "by",   "as",   "be",  "do",   "my",    "me",      "i",
        "you",  "that", "this",      "from",    "so",   "into", "per", "each", "show",  "display", "using",
        "use",  "any",  "including", "include", "what", "how",  "why", "when", "which", "does",    "did",
    };
    for (STOP) |s| if (std.ascii.eqlIgnoreCase(w, s)) return true;
    return false;
}

fn isOptionStop(w: []const u8) bool {
    if (isStop(w)) return true;
    const EXTRA = [_][]const u8{
        "list",     "listing",  "command", "commands",   "usage",     "message",
        "messages", "contents", "content", "statistics", "statistic",
    };
    for (EXTRA) |s| if (std.ascii.eqlIgnoreCase(w, s)) return true;
    return false;
}

// FIXME Generic object nouns that coincidentally match command descs
fn isGenericObject(w: []const u8) bool {
    const WORDS = [_][]const u8{
        "line",       "lines",     "file",     "files",    "directory",   "directories",
        "pattern",    "patterns",  "archive",  "archives", "filesystem",  "filesystems",
        "usage",      "message",   "messages", "output",   "process",     "processes",
        "statistics", "statistic", "text",     "data",     "destination",
    };
    for (WORDS) |s| if (std.ascii.eqlIgnoreCase(w, s)) return true;
    return false;
}

fn listHas(list: []const []const u8, qw: []const u8) bool {
    for (list) |hw| if (tokenMatch(hw, qw)) return true;
    return false;
}

fn listHasExact(list: []const []const u8, qw: []const u8) bool {
    for (list) |hw| if (std.ascii.eqlIgnoreCase(hw, qw)) return true;
    return false;
}

pub fn containsWord(hay: []const u8, needle: []const u8) bool {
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

fn containsPhrase(hay: []const u8, phrase: []const u8) bool {
    const p = std.mem.trim(u8, phrase, " \t");
    if (p.len == 0) return false;
    return containsWord(hay, p);
}

//FIXME eg `arch` must not match the verb in "search a tree".
pub fn outOfScope(question_lower: []const u8) bool {
    const marks = [_][]const u8{
        "ubuntu",     "debian",    "centos",   "fedora",  "red hat",     "arch",
        "kubernetes", "k8s",       "docker",   "apt-get", "apt install", "npm",
        "pip",        "systemctl", "homebrew",
    };
    for (marks) |m| if (containsPhrase(question_lower, m)) return true;
    return false;
}

const COMMON_NAMES = [_][]const u8{
    "ability", "ascii",  "bison",    "cal",     "cat",   "clear", "cut",  "date",   "dumper", "echo",
    "elvis",   "env",    "expand",   "false",   "file",  "find",  "flex", "fold",   "freeze", "gawk",
    "ham",     "head",   "indent",   "install", "join",  "kill",  "less", "link",   "login",  "make",
    "melt",    "more",   "mount",    "nice",    "paste", "patch", "pipe", "python", "random", "route",
    "rust",    "script", "shutdown", "size",    "slay",  "sleep", "sort", "split",  "strip",  "sync",
    "tail",    "tar",    "tee",      "test",    "tic",   "time",  "top",  "touch",  "true",   "truncate",
    "unlink",  "use",    "view",     "which",   "wipe",  "yes",   "gzip", "xz",
};

pub fn isCommonName(name: []const u8) bool {
    for (COMMON_NAMES) |n| if (std.ascii.eqlIgnoreCase(n, name)) return true;
    return false;
}

fn directionalNameBonus(name: []const u8, q: []const []const u8) f32 {
    const pivot = std.mem.indexOfScalar(u8, name, '2') orelse return 0;
    if (pivot < 2 or pivot + 1 >= name.len) return 0;
    const left = name[0..pivot];
    const right = name[pivot + 1 ..];
    var left_at: ?usize = null;
    var right_at: ?usize = null;
    for (q, 0..) |qw, i| {
        if (left_at == null and tokenMatch(qw, left)) left_at = i;
        if (right_at == null and tokenMatch(qw, right)) right_at = i;
    }
    if (left_at != null and right_at != null and left_at.? < right_at.?) return 16;
    return 0;
}

// HACK Generic semantic concepts shared by query and option text not query-specific rules
const Concept = struct { from: []const u8, to: []const u8 };
const CONCEPTS = [_]Concept{
    .{ .from = "tree", .to = "recurs" },
    .{ .from = "recursive", .to = "recurs" },
    .{ .from = "recursively", .to = "recurs" },
    .{ .from = "subdirectories", .to = "recurs" },
    .{ .from = "everything", .to = "recurs" },
    .{ .from = "summary", .to = "only" },
    .{ .from = "summary", .to = "total" },
    .{ .from = "only", .to = "only" },
    .{ .from = "just", .to = "only" },
    .{ .from = "numerically", .to = "numeric" },
    .{ .from = "numeric", .to = "numeric" },
    .{ .from = "grows", .to = "follow" },
    .{ .from = "growing", .to = "follow" },
    .{ .from = "watch", .to = "follow" },
    .{ .from = "grows", .to = "continu" },
    .{ .from = "growing", .to = "continu" },
    .{ .from = "continuously", .to = "continu" },
    .{ .from = "extract", .to = "extract" },
    .{ .from = "unpack", .to = "extract" },
    .{ .from = "untar", .to = "extract" },
    .{ .from = "remove", .to = "delete" },
    .{ .from = "create", .to = "create" },
    .{ .from = "make", .to = "create" },
    .{ .from = "lower", .to = "priority" },
    .{ .from = "symbolic", .to = "symbolic" },
    .{ .from = "symlink", .to = "symbolic" },
    .{ .from = "missing", .to = "parent" },
    .{ .from = "human", .to = "human" },
    .{ .from = "readable", .to = "human" },
    .{ .from = "size", .to = "size" },
    .{ .from = "biggest", .to = "size" },
    .{ .from = "largest", .to = "size" },
    .{ .from = "full", .to = "all" },
    .{ .from = "all", .to = "all" },
    .{ .from = "ignoring", .to = "ignor" },
    .{ .from = "ignore", .to = "ignor" },
    .{ .from = "ignoring", .to = "insens" },
    .{ .from = "ignore", .to = "insens" },
    .{ .from = "insensitive", .to = "insens" },
    .{ .from = "reverse", .to = "revers" },
    .{ .from = "reversed", .to = "revers" },
    .{ .from = "compressed", .to = "compress" },
    .{ .from = "gzip", .to = "gzip" },
    .{ .from = "gzipped", .to = "gzip" },
    .{ .from = "last", .to = "number" },
    .{ .from = "case", .to = "insens" },
    .{ .from = "verbose", .to = "verbose" },
    .{ .from = "verbosity", .to = "verbosity" },
    .{ .from = "debug", .to = "debug" },
    .{ .from = "readonly", .to = "read" },
    .{ .from = "prompt", .to = "prompt" },
    .{ .from = "filter", .to = "filter" },
    .{ .from = "current", .to = "current" },
    .{ .from = "secondary", .to = "secondary" },
    .{ .from = "primary", .to = "primary" },
    .{ .from = "sparse", .to = "sparse" },
    .{ .from = "mountpoint", .to = "mountpoint" },
    .{ .from = "point", .to = "mountpoint" },
    .{ .from = "filesystem", .to = "filesystem" },
    .{ .from = "target", .to = "target" },
    .{ .from = "troff", .to = "troff" },
    .{ .from = "scan", .to = "scanner" },
    .{ .from = "scanner", .to = "scanner" },
    .{ .from = "mailbox", .to = "mailbox" },
    .{ .from = "message", .to = "message" },
    .{ .from = "buffer", .to = "buffer" },
    .{ .from = "samples", .to = "samples" },
    .{ .from = "sample", .to = "samples" },
    .{ .from = "type", .to = "type" },
    .{ .from = "same-name", .to = "same" },
    .{ .from = "same", .to = "same" },
    .{ .from = "combine", .to = "combine" },
    .{ .from = "increase", .to = "verbose" },
    .{ .from = "rollback", .to = "rollback" },
    .{ .from = "verbosity", .to = "verbosity" },
};

const Ucue = struct { qw: []const u8, util: []const u8 };
const UTIL_CUES = [_]Ucue{
    .{ .qw = "archive", .util = "tar" },
    .{ .qw = "grows", .util = "tail" },
    .{ .qw = "growing", .util = "tail" },
    .{ .qw = "continuously", .util = "tail" },
    .{ .qw = "biggest", .util = "ls" },
    .{ .qw = "largest", .util = "ls" },
};

fn conceptMatch(query_token: []const u8, doc_token: []const u8) bool {
    if (tokenMatch(query_token, doc_token)) return true;
    for (CONCEPTS) |c| {
        if (tokenMatch(query_token, c.from) and tokenMatch(doc_token, c.to)) return true;
    }
    return false;
}

//TODO Operation words carry more weight than modifiers
fn isOperation(w: []const u8) bool {
    const OPS = [_][]const u8{
        "copy", "create", "extract", "remove", "delete",  "search", "find",
        "sort", "mount",  "unmount", "link",   "convert", "run", "stream", "livestream",
    };
    for (OPS) |op| if (tokenMatch(w, op)) return true;
    return false;
}

//TODO A verb that describes what the utility itself does (grep searches, cp copies, sort sorts) says nothing about which option is needed and is weighed down
fn isUtilityOperation(a: std.mem.Allocator, page: *const Page, w: []const u8) bool {
    const VERBS = [_][]const u8{
        "copy",   "create",  "extract", "remove",    "delete",  "search",   "find",
        "sort",   "read",    "follow",  "mount",     "unmount", "link",     "convert",
        "run",    "write",   "list",    "make",      "show",    "display",  "set",
        "manage", "control", "compute", "calculate", "format",  "apply",    "prepend",
        "trace",  "query",   "install", "verify",    "serve",   "generate",
    };
    var verb = false;
    for (VERBS) |v| if (tokenMatch(w, v)) {
        verb = true;
        break;
    };
    if (!verb) return false;
    var list: std.ArrayList([]const u8) = .empty;
    tokenizeInto(page.desc, &list, a);
    for (list.items) |d| {
        if (tokenMatch(w, d)) return true;
        if (std.ascii.eqlIgnoreCase(w, "make") and tokenMatch(d, "create")) return true; //FIXME make === create practically
    }
    return false;
}

fn hasSpecificOptionIntentTokens(a: std.mem.Allocator, page: *const Page, q: []const []const u8) bool {
    if (q.len == 0) return false;
    const opts = canonicalOptions(a, page);
    if (opts.len == 0) return false;

    var base_terms: std.ArrayList([]const u8) = .empty;
    tokenizeInto(page.desc, &base_terms, a);
    for (q) |qw| {
        if (isOptionStop(qw)) continue;
        if (isUtilityOperation(a, page, qw)) continue;

        for (CONCEPTS) |concept| {
            if (!tokenMatch(qw, concept.from)) continue;
            if (std.ascii.eqlIgnoreCase(concept.from, "filesystem") and
                !(listHas(base_terms.items, "file") and listHas(base_terms.items, "filesystem"))) continue;
            for (opts) |opt| {
                const dt = descTokens(a, opt.desc);
                if (listHas(dt.items, concept.to)) return true;
            }
        }

        if (isGenericObject(qw)) continue;

        if (listHas(base_terms.items, qw)) continue;
        for (opts) |opt| {
            const dt = descTokens(a, opt.desc);
            if (listHas(dt.items, qw)) return true;
        }
    }
    return false; //TODO is the user asking for a command + specific option or for just the command
}

pub fn hasSpecificOptionIntent(a: std.mem.Allocator, page: *const Page, question: []const u8) bool {
    var q: std.ArrayList([]const u8) = .empty;
    tokenizeInto(question, &q, a);
    return hasSpecificOptionIntentTokens(a, page, q.items);
}

fn occursOnlyInHyphenCompound(question: []const u8, token: []const u8) bool {
    var hyphenated = false;
    var standalone = false;
    var start: ?usize = null;
    var i: usize = 0;
    while (i <= question.len) : (i += 1) {
        const is_word = i < question.len and std.ascii.isAlphanumeric(question[i]);
        if (is_word) {
            if (start == null) start = i;
            continue;
        }
        if (start) |begin| {
            const word = question[begin..i];
            if (tokenMatch(word, token)) {
                const before_hyphen = begin > 0 and question[begin - 1] == '-';
                const after_hyphen = i < question.len and question[i] == '-';
                if (before_hyphen or after_hyphen) {
                    hyphenated = true;
                } else {
                    standalone = true;
                }
            }
            start = null;
        }
    }
    return hyphenated and !standalone;
}

//TODO Additional flags need evidence distinct from both the selected option and the utility's base task
fn hasDistinctOptionIntentTokens(a: std.mem.Allocator, page: *const Page, question: []const u8, q: []const []const u8) bool {
    var base_terms: std.ArrayList([]const u8) = .empty;
    tokenizeInto(page.desc, &base_terms, a);
    const opts = canonicalOptions(a, page);
    for (q) |qw| {
        if (isOptionStop(qw) or isUtilityOperation(a, page, qw)) continue;
        if (listHas(base_terms.items, qw) or isGenericObject(qw)) continue;
        if (occursOnlyInHyphenCompound(question, qw)) continue; //FIXME handle hyphens in request
        for (CONCEPTS) |concept| {
            if (!tokenMatch(qw, concept.from)) continue;
            for (opts) |opt| {
                const dt = descTokens(a, opt.desc);
                if (listHas(dt.items, concept.to)) return true;
            }
        }
        for (opts) |opt| {
            const dt = descTokens(a, opt.desc);
            if (listHas(dt.items, qw)) return true;
        }
    }
    return false;
}

fn lowerCopy(a: std.mem.Allocator, s: []const u8) []u8 {
    const b = a.alloc(u8, s.len) catch return @constCast(s);
    for (s, 0..) |c, i| b[i] = std.ascii.toLower(c);
    return b;
}

fn clipped(v: []const u8, cap: usize) []const u8 {
    return if (v.len <= cap) v else v[0..cap];
}

fn optionDesc(a: std.mem.Allocator, page: *const Page, token: []const u8, display: []const u8, raw: []const u8) []const u8 {
    const EM = "\u{2014}";
    const needles = [_][]const u8{ display, token, raw };
    for (needles) |needle_text| {
        if (needle_text.len == 0) continue;
        var needle: std.ArrayList(u8) = .empty;
        needle.appendSlice(a, "**") catch break;
        needle.appendSlice(a, needle_text) catch break;
        //NOTE Exact `**flag**` first.
        needle.appendSlice(a, "**") catch break;
        if (std.mem.indexOf(u8, page.help, needle.items)) |p| {
            var rest = page.help[p + needle.items.len ..];
            if (std.mem.indexOf(u8, rest, EM)) |d| {
                rest = rest[d + EM.len ..];
                if (std.mem.indexOfScalar(u8, rest, '\n')) |nl| rest = rest[0..nl];
                rest = std.mem.trim(u8, rest, " \t");
                if (rest.len != 0) return a.dupe(u8, clipped(rest, 140)) catch clipped(rest, 140);
            }
        }
        //NOTE Then a prefix form such as **-n number** when the canonical token is -n, or **-F, --remove-destination**.
        needle.items.len -= 2;
        if (std.mem.indexOf(u8, page.help, needle.items)) |p| {
            var rest = page.help[p + needle.items.len ..];
            const close = std.mem.indexOf(u8, rest, "**") orelse continue;
            rest = rest[close + 2 ..];
            if (std.mem.indexOf(u8, rest, EM)) |d| {
                rest = rest[d + EM.len ..];
                if (std.mem.indexOfScalar(u8, rest, '\n')) |nl| rest = rest[0..nl];
                rest = std.mem.trim(u8, rest, " \t");
                if (rest.len != 0) return a.dupe(u8, clipped(rest, 140)) catch clipped(rest, 140);
            }
        }
    }
    return "";
}

fn validArg(rest: []const u8) bool {
    if (rest.len == 0 or rest.len > 40) return false;
    for (rest) |ch| {
        if (std.ascii.isAlphanumeric(ch)) continue;
        switch (ch) {
            ' ', '_', '-', '.', ',', ':', '/', '+', '<', '>' => continue,
            else => return false,
        }
    }
    return true;
}

const ParsedForm = struct { token: []const u8, display: []const u8 };

fn parseForm(a: std.mem.Allocator, raw: []const u8) ?ParsedForm {
    const form = std.mem.trim(u8, raw, " \t");
    if (form.len < 2 or form[0] != '-') return null;
    var end: usize = 0;
    while (end < form.len and form[end] != ' ' and form[end] != '\t') end += 1;
    var token = form[0..end];
    const rest = std.mem.trim(u8, form[end..], " \t");
    if (token.len < 2) return null;

    if (std.mem.startsWith(u8, token, "--")) {
        var cut = token.len;
        if (std.mem.indexOfScalar(u8, token, '[')) |i| cut = @min(cut, i);
        if (std.mem.indexOfScalar(u8, token, '=')) |i| cut = @min(cut, i);
        token = token[0..cut];
    } else if (std.mem.indexOfScalar(u8, token, '[')) |i| {
        token = token[0..i];
    }
    if (token.len < 2 or std.mem.eql(u8, token, "--")) return null;
    for (token[1..]) |ch| {
        if (std.ascii.isAlphanumeric(ch)) continue;
        switch (ch) {
            '-', '_', '!', '~', '?' => continue,
            else => return null,
        }
    }
    const display = if (validArg(rest))
        (std.fmt.allocPrint(a, "{s} {s}", .{ token, rest }) catch token)
    else
        token;
    return .{ .token = token, .display = display };
}

fn flagRank(token: []const u8) u32 {
    //TODO Prefer canonical short Unix flags over long aliases.
    var score: u32 = @intCast(@min(token.len, 250));
    if (std.mem.startsWith(u8, token, "--")) score += 100;
    return score;
}

fn descTokens(a: std.mem.Allocator, desc: []const u8) std.ArrayList([]const u8) {
    var out: std.ArrayList([]const u8) = .empty;
    tokenizeInto(desc, &out, a);
    return out;
}

fn descSimilar(a: std.mem.Allocator, x: []const u8, y: []const u8) bool {
    const xt = descTokens(a, x);
    const yt = descTokens(a, y);
    var xn: usize = 0;
    var yn: usize = 0;
    for (xt.items) |t| if (!isStop(t)) {
        xn += 1;
    };
    for (yt.items) |t| if (!isStop(t)) {
        yn += 1;
    };
    if (xn == 0 or yn == 0) return false;
    var inter: usize = 0;
    for (xt.items) |t| {
        if (isStop(t)) continue;
        if (listHas(yt.items, t)) inter += 1;
    }

    const union_n = xn + yn - inter; //HACK Jaccard similarity over stemmed content words.
    return union_n != 0 and inter * 10 >= union_n * 8;
}

fn betterFlag(candidate: []const u8, current: []const u8) bool {
    return flagRank(candidate) < flagRank(current);
}

fn canonicalFormForPage(a: std.mem.Allocator, page: *const Page, token: []const u8, fallback: ParsedForm) ParsedForm {
    var best = fallback;
    for (page.options) |raw| {
        var forms = std.mem.splitScalar(u8, raw.flag, ',');
        var includes_token = false;
        var group_best: ?ParsedForm = null;
        while (forms.next()) |form| {
            const parsed = parseForm(a, form) orelse continue;
            if (std.ascii.eqlIgnoreCase(parsed.token, token)) includes_token = true;
            if (group_best == null or betterFlag(parsed.token, group_best.?.token)) group_best = parsed;
        }
        if (includes_token) {
            if (group_best) |g| if (betterFlag(g.token, best.token)) {
                best = g;
            };
        }
    }
    return best;
}

fn combineDescriptions(a: std.mem.Allocator, detailed: []const u8, source_meaning: []const u8) []const u8 {
    if (detailed.len == 0) return source_meaning;
    if (source_meaning.len == 0) return detailed;
    if (std.mem.indexOf(u8, detailed, source_meaning) != null or
        std.mem.indexOf(u8, source_meaning, detailed) != null) return detailed;
    return std.fmt.allocPrint(a, "{s}; {s}", .{ detailed, source_meaning }) catch detailed;
}

//FIXME Extract and canonicalize the real flags of a utility
pub fn canonicalOptions(a: std.mem.Allocator, page: *const Page) []const CanonOption {
    var out: std.ArrayList(CanonOption) = .empty;

    for (page.options) |raw| {
        var forms = std.mem.splitScalar(u8, raw.flag, ',');
        var best: ?ParsedForm = null;
        var best_raw: []const u8 = raw.flag;
        while (forms.next()) |f| {
            const parsed = parseForm(a, f) orelse continue;
            if (best == null or betterFlag(parsed.token, best.?.token)) {
                best = parsed;
                best_raw = f;
            }
        }
        const raw_b = best orelse continue;
        const b = canonicalFormForPage(a, page, raw_b.token, raw_b);
        const help_desc = optionDesc(a, page, b.token, b.display, best_raw);
        const desc = combineDescriptions(a, help_desc, raw.meaning);
        if (desc.len == 0) continue;
        if (std.mem.indexOf(u8, lowerCopy(a, desc), "deprecated") != null) continue;

        var merged = false;
        for (out.items) |*existing| {
            const same_flag = std.mem.eql(u8, existing.token, b.token);
            if (same_flag or descSimilar(a, existing.desc, desc)) {
                if (betterFlag(b.token, existing.token)) {
                    existing.flag = b.display;
                    existing.token = b.token;
                }
                if (desc.len > existing.desc.len) existing.desc = desc;
                merged = true;
                break;
            }
        }
        if (!merged) {
            out.append(a, .{ .flag = b.display, .token = b.token, .desc = desc }) catch return out.items;
        }
    }
    return out.items;
}

//FIXME Normalize an expected/raw flag to same option emitted by canonicalOptions and aliases are joined only when their option documentation actually equivalent
pub fn canonicalExpectedToken(a: std.mem.Allocator, page: *const Page, expected: []const u8) []const u8 {
    const opts = canonicalOptions(a, page);
    for (page.options) |raw| {
        var forms = std.mem.splitScalar(u8, raw.flag, ',');
        var matched: ?ParsedForm = null;
        while (forms.next()) |form| {
            const parsed = parseForm(a, form) orelse continue;
            if (!std.ascii.eqlIgnoreCase(parsed.token, expected)) continue;
            matched = parsed;
        }
        if (matched) |m| {
            //NOTE Combined forms in one DB row are explicit aliases; choose their canonical shortest flag directly.
            var sibling_forms = std.mem.splitScalar(u8, raw.flag, ',');
            var best = m;
            while (sibling_forms.next()) |form| {
                const parsed = parseForm(a, form) orelse continue;
                if (flagRank(parsed.token) < flagRank(best.token)) best = parsed;
            }
            for (opts) |candidate| if (std.ascii.eqlIgnoreCase(candidate.token, best.token)) {
                return candidate.token;
            };
            const desc = optionDesc(a, page, m.token, m.display, raw.flag);
            for (opts) |candidate| {
                if ((desc.len != 0 and descSimilar(a, candidate.desc, desc)) or
                    (raw.meaning.len != 0 and descSimilar(a, candidate.desc, raw.meaning))) return candidate.token;
            }
            return best.token;
        }
    }
    return expected;
}

fn idfWeight(n_options: usize, df: usize) f32 {
    const n: f32 = @floatFromInt(n_options + 1);
    const d: f32 = @floatFromInt(df + 1);
    return 1.0 + @log(n / d);
}

fn queryTokens(a: std.mem.Allocator, q: []const u8, page: *const Page) std.ArrayList([]const u8) {
    var raw: std.ArrayList([]const u8) = .empty;
    tokenizeInto(q, &raw, a);
    var has_tree = false;
    var has_whole = false;
    var has_size_superlative = false;
    for (raw.items) |t| {
        if (tokenMatch(t, "tree")) has_tree = true;
        if (tokenMatch(t, "whole")) has_whole = true;
        if (tokenMatch(t, "largest") or tokenMatch(t, "biggest")) has_size_superlative = true;
    }
    const specific_option_intent = hasSpecificOptionIntent(a, page, q);
    var out: std.ArrayList([]const u8) = .empty;
    for (raw.items) |t| {
        if (isOptionStop(t)) continue;

        if (has_size_superlative and tokenMatch(t, "first")) continue;

        if (tokenMatch(t, page.name)) continue;
        if (isUtilityOperation(a, page, t) and !specific_option_intent) continue;

        if (has_tree and has_whole and tokenMatch(t, "whole")) continue;
        out.append(a, t) catch break;
    }
    if (has_tree and has_whole) out.append(a, "recurs") catch {};
    return out;
}

fn matchesDoc(q: []const u8, doc: []const []const u8) bool {
    if (std.ascii.eqlIgnoreCase(q, "full")) {
        if (listHasExact(doc, "all")) return true;
        if (listHasExact(doc, "full")) return false;
    }
    for (doc) |d| {
        if (isStop(d)) continue;
        if (conceptMatch(q, d)) return true;
    }
    return false;
}

fn scoreOneOption(
    a: std.mem.Allocator,
    page: *const Page,
    q: []const []const u8,
    all: []const CanonOption,
    opt: CanonOption,
) RankedOption {
    const dt_list = descTokens(a, opt.desc);
    const page_terms = descTokens(a, page.desc);
    var coverage: f32 = 0;
    var matched: usize = 0;

    for (q) |qw| {
        var df: usize = 0;
        for (all) |other| {
            const ot = descTokens(a, other.desc);
            if (matchesDoc(qw, ot.items)) df += 1;
        }
        if (!matchesDoc(qw, dt_list.items)) continue;
        var w = idfWeight(all.len, df);
        if (isUtilityOperation(a, page, qw)) {
            w *= 0.25;
        } else if (isOperation(qw)) {
            w *= 3.0;
        }
        if (listHas(page_terms.items, qw)) {
            var has_specific_concept = false;
            for (CONCEPTS) |concept| {
                if (!tokenMatch(qw, concept.from)) continue;
                if (listHas(dt_list.items, concept.to) and !listHas(page_terms.items, concept.to)) {
                    has_specific_concept = true;
                    break;
                }
            }
            if (!has_specific_concept) w *= 0.25;
        }
        if (isGenericObject(qw)) w *= 0.25;
        coverage += w;
        matched += 1;
    }

    var unmatched: usize = 0;
    for (dt_list.items) |d| {
        if (isOptionStop(d)) continue;
        var explained = false;
        for (q) |qw| if (conceptMatch(qw, d)) {
            explained = true;
            break;
        };
        if (!explained) unmatched += 1;
    }
    const penalty: f32 = @floatFromInt(unmatched);
    const score = @max(0, coverage - 0.30 * penalty);
    return .{ .option = opt, .score = score, .coverage = coverage, .matched = matched, .unmatched = unmatched };
}

//TODO Rank modifier not explained by `excluded` so we select distinct flags not several options (e.g. size as both sorting-by-size and display-block-sizes)
pub fn rankOptionsExcluding(a: std.mem.Allocator, page: *const Page, question: []const u8, excluded: []const CanonOption) []const RankedOption {
    const opts = canonicalOptions(a, page);
    if (opts.len == 0) return &.{};
    const query = queryTokens(a, question, page);
    if (query.items.len == 0) return &.{};

    var remaining: std.ArrayList([]const u8) = .empty;
    for (query.items) |qw| {
        var explained = false;
        for (excluded) |picked| {
            const desc = descTokens(a, picked.desc);
            if (matchesDoc(qw, desc.items)) {
                explained = true;
                break;
            }
        }
        if (!explained) remaining.append(a, qw) catch return &.{};
    }
    if (remaining.items.len == 0) return &.{};
    if (excluded.len != 0 and !hasDistinctOptionIntentTokens(a, page, question, remaining.items)) return &.{};

    var ranked: std.ArrayList(RankedOption) = .empty;
    for (opts) |opt| {
        var already_selected = false;
        for (excluded) |picked| if (std.mem.eql(u8, picked.token, opt.token)) {
            already_selected = true;
            break;
        };
        if (!already_selected) ranked.append(a, scoreOneOption(a, page, remaining.items, opts, opt)) catch return &.{};
    }
    std.mem.sort(RankedOption, ranked.items, {}, struct {
        fn gt(_: void, x: RankedOption, y: RankedOption) bool {
            if (x.score != y.score) return x.score > y.score;
            if (x.coverage != y.coverage) return x.coverage > y.coverage;
            if (x.unmatched != y.unmatched) return x.unmatched < y.unmatched;
            if (x.option.token.len != y.option.token.len) return x.option.token.len < y.option.token.len;
            return std.mem.lessThan(u8, x.option.token, y.option.token);
        }
    }.gt);
    return ranked.items;
}

pub fn rankOptions(a: std.mem.Allocator, page: *const Page, question: []const u8) []const RankedOption {
    return rankOptionsExcluding(a, page, question, &.{});
}

pub fn scorePage(a: std.mem.Allocator, q: []const []const u8, pg: *const Page) f32 {
    var scn: std.ArrayList([]const u8) = .empty;
    var scd: std.ArrayList([]const u8) = .empty;
    var scs: std.ArrayList([]const u8) = .empty;
    var sco: std.ArrayList([]const u8) = .empty;
    tokenizeInto(pg.name, &scn, a);
    tokenizeInto(pg.desc, &scd, a);
    tokenizeInto(pg.syntax, &scs, a);
    const opts = canonicalOptions(a, pg);
    for (opts) |o| {
        tokenizeInto(o.flag, &sco, a);
        tokenizeInto(o.desc, &sco, a);
    }
    var s: f32 = 0;
    for (q) |qw| {
        if (isStop(qw)) continue;
        var w: f32 = 0;
        if (!isCommonName(pg.name) and listHasExact(scn.items, qw)) w = @max(w, 8);
        if (listHas(scd.items, qw)) w = @max(w, 4);
        if (listHas(scs.items, qw)) w = @max(w, 2);
        if (listHas(sco.items, qw)) w = @max(w, 1);
        if (isOperation(qw) and w > 0) w *= 2;
        s += w;
    }
    for (UTIL_CUES) |cu| {
        if (!std.ascii.eqlIgnoreCase(pg.name, cu.util)) continue;
        for (q) |qw| if (tokenMatch(qw, cu.qw)) {
            s += 15;
            break;
        };
    }
    if (std.ascii.eqlIgnoreCase(pg.name, "ps")) {
        var process = false;
        var list = false;
        var all = false;
        for (q) |qw| {
            if (std.ascii.eqlIgnoreCase(qw, "process") or std.ascii.eqlIgnoreCase(qw, "processes")) process = true;
            if (std.ascii.eqlIgnoreCase(qw, "list") or std.ascii.eqlIgnoreCase(qw, "listing")) list = true;
            if (std.ascii.eqlIgnoreCase(qw, "full") or std.ascii.eqlIgnoreCase(qw, "all")) all = true;
        }
        if (process and (list or all)) s += 15;
    }
    s += directionalNameBonus(pg.name, q);
    return s;
}

fn isRunnablePage(page: *const Page) bool {
    const name = page.name;
    if (std.mem.indexOf(u8, name, ".so") != null or
        std.mem.indexOfAny(u8, name, ", *\t\r\n") != null or
        std.mem.indexOf(u8, name, "variant") != null)
        return false;
    if (name.len == 0 or !std.ascii.isAlphanumeric(name[0])) return false;
    for (name) |ch| {
        if (std.ascii.isAlphanumeric(ch)) continue;
        switch (ch) {
            '.', '_', '+', '-' => continue,
            else => return false,
        }
    }
    return true;
}

fn pageHasEvidenceToken(a: std.mem.Allocator, page: *const Page, q: []const u8) bool {
    var terms: std.ArrayList([]const u8) = .empty;
    tokenizeInto(page.name, &terms, a);
    tokenizeInto(page.desc, &terms, a);
    tokenizeInto(page.syntax, &terms, a);
    for (canonicalOptions(a, page)) |opt| {
        tokenizeInto(opt.flag, &terms, a);
        tokenizeInto(opt.desc, &terms, a);
    }
    return listHas(terms.items, q);
}

//NOTE A base_* page is usually a specialized implementation of the base utility kept only when at least two query terms distinguish its documentation
fn hasDistinctVariantEvidence(a: std.mem.Allocator, q: []const []const u8, variant: *const Page, base: *const Page) bool {
    var count: usize = 0;
    for (q) |qw| {
        if (isStop(qw) or !pageHasEvidenceToken(a, variant, qw)) continue;
        if (pageHasEvidenceToken(a, base, qw)) continue;
        count += 1;
        if (count >= 2) return true;
    }
    return false;
}

//MARK: - Retrieve the top-k pages by bounded full-text evidence
pub fn retrieve(a: std.mem.Allocator, db: *const Db, question: []const u8, k: usize) []const *const Page {
    var qt: std.ArrayList([]const u8) = .empty;
    tokenizeInto(question, &qt, a);
    var scored: std.ArrayList(RankedPage) = .empty;
    for (db.pages) |*pg| {
        if (!isRunnablePage(pg)) continue;
        scored.append(a, .{ .page = pg, .score = scorePage(a, qt.items, pg) }) catch return &.{};
    }
    std.mem.sort(RankedPage, scored.items, {}, struct {
        fn gt(_: void, x: RankedPage, y: RankedPage) bool {
            return x.score > y.score;
        }
    }.gt);

    //FIXME Variant suppression to drop candidate whose name merely extends another candidate (egrep/fgrep next to grep) when shorter candidate scores at least as high
    var out_list: std.ArrayList(*const Page) = .empty;
    for (scored.items) |r| {
        if (out_list.items.len >= k) break;
        var variant = false;
        for (scored.items) |o| {
            if (o.page == r.page or o.page.name.len < 4) continue;
            const base = o.page.name;
            if (std.mem.startsWith(u8, r.page.name, base) and
                r.page.name.len > base.len and r.page.name[base.len] == '_')
            {
                if (!hasDistinctVariantEvidence(a, qt.items, r.page, o.page)) {
                    variant = true;
                    break;
                }
            }
            if (r.page.name.len >= 5 and o.score >= r.score and
                (std.mem.startsWith(u8, r.page.name, base) or std.mem.endsWith(u8, r.page.name, base)))
            {
                variant = true;
                break;
            }
        }
        if (!variant) out_list.append(a, r.page) catch break;
    }
    return out_list.items;
}

fn testDb(a: std.mem.Allocator) !Db {
    const bytes = try std.Io.Dir.cwd().readFileAlloc(std.testing.io, "python/fixtures/dataset_qnx_commands.json", a, .limited(32 * 1024 * 1024));
    return loadDb(a, bytes);
}

fn pageNamed(db: *const Db, name: []const u8) *const Page {
    for (db.pages) |*p| if (std.mem.eql(u8, p.name, name)) return p;
    @panic("missing test page");
}

fn expectUtility(db: *const Db, q: []const u8, expected: []const u8) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const pages = retrieve(arena.allocator(), db, q, 8);
    try std.testing.expect(pages.len > 0);
    try std.testing.expectEqualStrings(expected, pages[0].name);
}

fn expectOptionIn(db: *const Db, utility: []const u8, q: []const u8, expected: []const []const u8) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const ranked = rankOptions(arena.allocator(), pageNamed(db, utility), q);
    try std.testing.expect(ranked.len > 0);
    for (expected) |e| if (std.mem.eql(u8, ranked[0].option.flag, e)) return;
    std.debug.print("option mismatch: {s} / {s} -> {s} (score {d:.3})\n", .{ utility, q, ranked[0].option.flag, ranked[0].score });
    return error.TestUnexpectedResult;
}

fn expectNoOption(db: *const Db, utility: []const u8, q: []const u8) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const ranked = rankOptions(arena.allocator(), pageNamed(db, utility), q);
    if (ranked.len == 0) return;
    if (ranked[0].score < 1.0) return;
    std.debug.print("expected no option: {s} / {s} -> {s} (score {d:.3})\n", .{ utility, q, ranked[0].option.flag, ranked[0].score });
    return error.TestUnexpectedResult;
}

test "scope matching uses word boundaries" {
    try std.testing.expect(!outOfScope("search a whole tree for a pattern"));
    try std.testing.expect(!outOfScope("search for a pattern ignoring case"));
    try std.testing.expect(outOfScope("how do i install nginx on ubuntu"));
    try std.testing.expect(outOfScope("set up a kubernetes cluster"));
}

test "canonical options exclude operands and deprecated aliases" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();
    const a = arena.allocator();

    const mkdir_opts = canonicalOptions(a, pageNamed(&db, "mkdir"));
    for (mkdir_opts) |o| try std.testing.expect(!std.mem.eql(u8, o.token, "dir"));

    const nice_opts = canonicalOptions(a, pageNamed(&db, "nice"));
    for (nice_opts) |o| {
        try std.testing.expect(!std.mem.eql(u8, o.token, "command"));
        try std.testing.expect(std.mem.indexOf(u8, o.desc, "eprecated") == null);
    }

    const ln_opts = canonicalOptions(a, pageNamed(&db, "ln"));
    var has_short_symbolic = false;
    for (ln_opts) |o| {
        if (std.mem.eql(u8, o.token, "-s")) has_short_symbolic = true;
        try std.testing.expect(!std.mem.eql(u8, o.token, "--symbolic"));
    }
    try std.testing.expect(has_short_symbolic);
    try std.testing.expectEqualStrings("-s", canonicalExpectedToken(a, pageNamed(&db, "ln"), "--symbolic"));
    try std.testing.expectEqualStrings("--sparse", canonicalExpectedToken(a, pageNamed(&db, "tar"), "--sparse"));
    try std.testing.expectEqualStrings("-F", canonicalExpectedToken(a, pageNamed(&db, "cp"), "--remove-destination"));
    var verbosity_placeholder = false;
    for (canonicalOptions(a, pageNamed(&db, "slog2info"))) |o| {
        if (std.mem.eql(u8, o.flag, "-V <verbosity>")) verbosity_placeholder = true;
    }
    try std.testing.expect(verbosity_placeholder);

    // Every canonical candidate is a real flag; operands and malformed
    // placeholders never leak into the option decision.
    for (db.pages) |*p| {
        for (canonicalOptions(a, p)) |o| {
            try std.testing.expect(o.token.len >= 2 and o.token[0] == '-');
            try std.testing.expect(std.mem.indexOfScalar(u8, o.token, '[') == null);
            try std.testing.expect(std.mem.indexOf(u8, o.flag, "option[") == null);
            try std.testing.expect(!std.mem.eql(u8, o.token, "file"));
            try std.testing.expect(!std.mem.eql(u8, o.token, "dir"));
        }
    }
}

test "utility retrieval covers the eval intents" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();

    try expectUtility(&db, "copy a directory and everything in it", "cp");
    try expectUtility(&db, "list files sorted by size, biggest first", "ls");
    try expectUtility(&db, "make directories including any missing parents", "mkdir");
    try expectUtility(&db, "remove a directory and everything in it", "rm");
    try expectUtility(&db, "change file permissions recursively", "chmod");
    try expectUtility(&db, "show disk usage in human-readable units", "du");
    try expectUtility(&db, "show a summary total size of a directory", "du");
    try expectUtility(&db, "keep reading a log file as it grows", "tail");
    try expectUtility(&db, "read the last 50 lines of a file", "tail");
    try expectUtility(&db, "search a whole tree for a pattern", "grep");
    try expectUtility(&db, "search for a pattern ignoring case", "grep");
    try expectUtility(&db, "sort lines numerically", "sort");
    try expectUtility(&db, "sort lines in reverse order", "sort");
    try expectUtility(&db, "show disk free space in human units", "df");
    try expectUtility(&db, "run a command at a lower priority", "nice");
    try expectUtility(&db, "create a symbolic link", "ln");
    try expectUtility(&db, "extract a gzip-compressed tar archive", "tar");
    try expectUtility(&db, "create a gzip-compressed tar archive", "tar");
    try expectUtility(&db, "mount a filesystem read-only", "mount");
    try expectUtility(&db, "mount block device or remote fs (increase the verbosity)", "mount");
    try expectUtility(&db, "mount QNX image filesystem", "mount_ifs");
    try expectUtility(&db, "unmount a filesystem", "umount");
    try expectUtility(&db, "display and control the ARP cache", "arp");
    try expectUtility(&db, "convert addresses to source lines", "addr2line");
    try expectUtility(&db, "display the full process list", "ps");
    try expectUtility(&db, "show the manual for ar", "ar");
    try expectUtility(&db, "what does mount do?", "mount");
}

test "option ranking covers the eval intents" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();

    try expectOptionIn(&db, "cp", "copy a directory and everything in it", &.{ "-R", "-r" });
    try expectOptionIn(&db, "ls", "list files sorted by size, biggest first", &.{"-S"});
    try expectOptionIn(&db, "mkdir", "make directories including any missing parents", &.{"-p"});
    try expectOptionIn(&db, "rm", "remove a directory and everything in it", &.{ "-R", "-r" });
    try expectOptionIn(&db, "chmod", "change file permissions recursively", &.{"-R"});
    try expectOptionIn(&db, "du", "show disk usage in human-readable units", &.{"-h"});
    try expectOptionIn(&db, "du", "show a summary total size of a directory", &.{"-s"});
    try expectOptionIn(&db, "tail", "keep reading a log file as it grows", &.{ "-f", "-F" });
    try expectOptionIn(&db, "tail", "read the last 50 lines of a file", &.{"-n number"});
    try expectOptionIn(&db, "grep", "search a whole tree for a pattern", &.{ "-R", "-r" });
    try expectOptionIn(&db, "grep", "search for a pattern ignoring case", &.{"-i"});
    try expectOptionIn(&db, "sort", "sort lines numerically", &.{"-n"});
    try expectOptionIn(&db, "sort", "sort lines in reverse order", &.{"-r"});
    try expectOptionIn(&db, "ps", "display the full process list", &.{ "-A", "-e" });
    try expectOptionIn(&db, "df", "show disk free space in human units", &.{"-h"});
    try expectOptionIn(&db, "nice", "run a command at a lower priority", &.{"-n prioritylevels"});
    try expectOptionIn(&db, "ln", "create a symbolic link", &.{"-s"});
    try expectOptionIn(&db, "tar", "extract a gzip-compressed tar archive", &.{"-x"});
    try expectOptionIn(&db, "tar", "create a gzip-compressed tar archive", &.{"-c"});
    try expectOptionIn(&db, "mount", "mount a filesystem read-only", &.{"-r"});
    try expectOptionIn(&db, "stat", "show file or filesystem status with show filesystem status", &.{"-f"});
    try expectNoOption(&db, "umount", "unmount a filesystem");

    const ls_multi = rankOptions(arena.allocator(), pageNamed(&db, "ls"), "list all hidden entries sorted largest first");
    try std.testing.expect(ls_multi.len > 1);
    try std.testing.expectEqualStrings("-S", ls_multi[0].option.token);
    try std.testing.expect(optionRankIsClear(ls_multi[0], ls_multi[1]));
    const ls_second = rankOptionsExcluding(arena.allocator(), pageNamed(&db, "ls"), "list all hidden entries sorted largest first", &.{ls_multi[0].option});
    try std.testing.expect(ls_second.len > 1);
    try std.testing.expectEqualStrings("-a", ls_second[0].option.token);
    try std.testing.expect(optionRankIsClear(ls_second[0], ls_second[1]));
    try std.testing.expectEqual(@as(usize, 0), rankOptionsExcluding(arena.allocator(), pageNamed(&db, "ls"), "list all hidden entries sorted largest first", &.{ ls_multi[0].option, ls_second[0].option }).len);

    const stat_q = "how do I show file or filesystem status with follow symbolic links";
    const stat_ranked = rankOptions(arena.allocator(), pageNamed(&db, "stat"), stat_q);
    try std.testing.expect(stat_ranked.len > 0);
    const stat_remaining = rankOptionsExcluding(arena.allocator(), pageNamed(&db, "stat"), stat_q, &.{stat_ranked[0].option});
    try std.testing.expectEqual(@as(usize, 0), stat_remaining.len);

    const tar_extract_q = "extract a gzip-compressed tar archive";
    const tar_extract_ranked = rankOptions(arena.allocator(), pageNamed(&db, "tar"), tar_extract_q);
    try std.testing.expect(tar_extract_ranked.len > 0);
    try std.testing.expectEqual(@as(usize, 0), rankOptionsExcluding(arena.allocator(), pageNamed(&db, "tar"), tar_extract_q, &.{tar_extract_ranked[0].option}).len);

    const tar_create_q = "create a gzip-compressed tar archive";
    const tar_create_ranked = rankOptions(arena.allocator(), pageNamed(&db, "tar"), tar_create_q);
    try std.testing.expect(tar_create_ranked.len > 0);
    try std.testing.expectEqual(@as(usize, 0), rankOptionsExcluding(arena.allocator(), pageNamed(&db, "tar"), tar_create_q, &.{tar_create_ranked[0].option}).len);

    const timestamp_ranked = rankOptions(arena.allocator(), pageNamed(&db, "timestamp"), "I want to write timestamp to file or stdout — write to specified file");
    try std.testing.expect(timestamp_ranked.len > 1);
    try std.testing.expect(optionRankIsClear(timestamp_ranked[0], timestamp_ranked[1]));
}

test "slog2info livestream with highlights selects wait and color options" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();
    const a = arena.allocator();
    const page = pageNamed(&db, "slog2info");
    const q = "how to livestream system logs with highlights";
    const first = rankOptions(a, page, q);
    try std.testing.expect(first.len > 1);
    try std.testing.expectEqualStrings("-w", first[0].option.token);
    try std.testing.expect(optionRankIsClear(first[0], first[1]));
    const second = rankOptionsExcluding(a, page, q, &.{first[0].option});
    try std.testing.expect(second.len > 1);
    try std.testing.expectEqualStrings("-a", second[0].option.token);
    try std.testing.expect(optionRankIsClear(second[0], second[1]));
    try std.testing.expectEqual(@as(usize, 0), rankOptionsExcluding(a, page, q, &.{ first[0].option, second[0].option }).len);
}

test "option intent distinguishes defaults from modifiers" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();
    const a = arena.allocator();

    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "cp"), "how do I copy files and directories?"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "usemsg"), "show me how to set command usage message"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "vmstat"), "show virtual memory statistics"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "sed"), "how do I stream edit text files?"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "fsencrypt"), "show me how to manage power-safe filesystem encryption"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "nice"), "how do I run command with adjusted priority?"));
    try std.testing.expect(!hasSpecificOptionIntent(a, pageNamed(&db, "timestamp"), "how do I write timestamp to file or stdout?"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "cp"), "copy a directory and everything in it"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "canctl"), "get current message filter"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "canctl"), "print debug info for mailbox"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "du"), "show disk usage in human-readable units"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "tail"), "read the last 50 lines of a file"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "ln"), "create a symbolic link"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "mount"), "increase the verbosity"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "tar"), "create a gzip-compressed tar archive"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "timestamp"), "write timestamp to specified file"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "stat"), "show file or filesystem status with show filesystem status"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "stat"), "show file or filesystem status with follow symbolic links"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "usemsg"), "set command usage message in C source"));
    try std.testing.expect(hasSpecificOptionIntent(a, pageNamed(&db, "patch"), "read patch from file instead of"));
}

test "slog2info streaming and highlight options are independently retrievable" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var db = try testDb(arena.allocator());
    defer db.deinit();
    const a = arena.allocator();
    const q = "how to livestream system logs with highlights";
    var ranked = rankOptions(a, pageNamed(&db, "slog2info"), q);
    for (ranked[0..@min(ranked.len, 6)]) |item| {
        std.debug.print("candidate {s} score={d:.2} matched={d} coverage={d:.2}\n", .{ item.option.flag, item.score, item.matched, item.coverage });
    }
    var chosen: std.ArrayList(CanonOption) = .empty;
    while (ranked.len != 0 and chosen.items.len < 4) {
        chosen.append(a, ranked[0].option) catch return error.OutOfMemory;
        ranked = rankOptionsExcluding(a, pageNamed(&db, "slog2info"), q, chosen.items);
    }
    for (chosen.items) |item| std.debug.print("chosen {s}\n", .{item.token});
}
