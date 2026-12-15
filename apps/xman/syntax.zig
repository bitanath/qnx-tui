//TODO Line/Code highlighter -> basically `xman FILE` can colour code (and markdown/reST) like a better `cat`.
const std = @import("std");
const dsl = @import("dsl");
const tf = @import("table_format");

pub const Run = struct { bytes: []const u8, fg: dsl.Color, attrs: u32 = 0 };
pub const Line = []const Run;

pub fn isInlineCodeRun(run: Run) bool {
    return std.meta.eql(run.fg, C_STR);
}

//MARK: - A small One-Dark-ish palette.
const C_KW = dsl.rgb(0xc7, 0x92, 0xea, 0xff);
const C_STR = dsl.rgb(0xa6, 0xe3, 0xa1, 0xff);
const C_COM = dsl.rgb(0x6b, 0x72, 0x80, 0xff);
const C_NUM = dsl.rgb(0xf9, 0xc4, 0x4f, 0xff);
const C_TYP = dsl.rgb(0x82, 0xaa, 0xff, 0xff);
const C_FUN = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const C_TXT = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const C_OP = dsl.rgb(0x89, 0xdd, 0xff, 0xff);
const C_LIT = dsl.rgb(0xff, 0x9e, 0x64, 0xff);
const C_HEAD = dsl.rgb(0xff, 0xd7, 0xa8, 0xff);
const C_BAR = dsl.rgb(0x4a, 0x4a, 0x4a, 0xff);
const C_MD_BOLD = dsl.rgb(0xff, 0xc6, 0x70, 0xff);
const C_MD_ITALIC = dsl.rgb(0xc7, 0x92, 0xea, 0xff);
const C_MD_BOLD_ITALIC = dsl.rgb(0x82, 0xaa, 0xff, 0xff);
const C_MD_STRIKE = dsl.rgb(0xe0, 0x6c, 0x75, 0xff);
const C_MD_LINK = dsl.rgb(0x89, 0xdd, 0xff, 0xff);

pub const Lang = enum {
    c,
    cpp,
    css,
    go,
    html,
    ini,
    java,
    js,
    json,
    kotlin,
    lua,
    make,
    md,
    plain,
    py,
    rs,
    rst,
    ruby,
    sh,
    sql,
    toml,
    ts,
    yaml,
    zig,

    pub fn name(self: Lang) []const u8 {
        return switch (self) {
            .c => "c",
            .cpp => "c++",
            .css => "css",
            .go => "go",
            .html => "html",
            .ini => "ini",
            .java => "java",
            .js => "javascript",
            .json => "json",
            .kotlin => "kotlin",
            .lua => "lua",
            .make => "make",
            .md => "markdown",
            .plain => "text",
            .py => "python",
            .rs => "rust",
            .rst => "restructuredtext",
            .ruby => "ruby",
            .sh => "shell",
            .sql => "sql",
            .toml => "toml",
            .ts => "typescript",
            .yaml => "yaml",
            .zig => "zig",
        };
    }
};

fn eqlExt(ext: []const u8, want: []const u8) bool {
    return std.ascii.eqlIgnoreCase(ext, want);
}

pub fn detect(path: []const u8) Lang {
    const dot = std.mem.lastIndexOfScalar(u8, path, '.') orelse return .plain;
    const ext = path[dot + 1 ..];
    if (eqlExt(ext, "c")) return .c;
    if (eqlExt(ext, "h")) return .c;
    if (eqlExt(ext, "cpp") or eqlExt(ext, "cc") or eqlExt(ext, "cxx") or eqlExt(ext, "hpp")) return .cpp;
    if (eqlExt(ext, "zig")) return .zig;
    if (eqlExt(ext, "py") or eqlExt(ext, "pyi")) return .py;
    if (eqlExt(ext, "rs")) return .rs;
    if (eqlExt(ext, "go")) return .go;
    if (eqlExt(ext, "js") or eqlExt(ext, "mjs") or eqlExt(ext, "jsx")) return .js;
    if (eqlExt(ext, "ts") or eqlExt(ext, "tsx")) return .ts;
    if (eqlExt(ext, "sh") or eqlExt(ext, "bash") or eqlExt(ext, "zsh")) return .sh;
    if (eqlExt(ext, "json") or eqlExt(ext, "jsonc") or eqlExt(ext, "jsonl")) return .json;
    if (eqlExt(ext, "toml")) return .toml;
    if (eqlExt(ext, "yaml") or eqlExt(ext, "yml")) return .yaml;
    if (eqlExt(ext, "mk") or eqlExt(ext, "make")) return .make;
    if (eqlExt(ext, "ini") or eqlExt(ext, "cfg") or eqlExt(ext, "conf")) return .ini;
    if (eqlExt(ext, "html") or eqlExt(ext, "htm") or eqlExt(ext, "xml")) return .html;
    if (eqlExt(ext, "css")) return .css;
    if (eqlExt(ext, "sql")) return .sql;
    if (eqlExt(ext, "java")) return .java;
    if (eqlExt(ext, "kt") or eqlExt(ext, "kts")) return .kotlin;
    if (eqlExt(ext, "rb")) return .ruby;
    if (eqlExt(ext, "lua")) return .lua;
    if (eqlExt(ext, "md") or eqlExt(ext, "markdown")) return .md;
    if (eqlExt(ext, "rst") or eqlExt(ext, "rest")) return .rst;
    return .plain;
}

pub fn isMarkup(l: Lang) bool {
    return l == .md or l == .rst;
}

pub fn fromName(name: []const u8) Lang {
    const n = std.mem.trim(u8, name, " \t");
    if (eqlExt(n, "py") or eqlExt(n, "python") or eqlExt(n, "pyi")) return .py;
    if (eqlExt(n, "js") or eqlExt(n, "javascript") or eqlExt(n, "jsx")) return .js;
    if (eqlExt(n, "ts") or eqlExt(n, "typescript") or eqlExt(n, "tsx")) return .ts;
    if (eqlExt(n, "rs") or eqlExt(n, "rust")) return .rs;
    if (eqlExt(n, "go") or eqlExt(n, "golang")) return .go;
    if (eqlExt(n, "c")) return .c;
    if (eqlExt(n, "cpp") or eqlExt(n, "c++")) return .cpp;
    if (eqlExt(n, "zig")) return .zig;
    if (eqlExt(n, "sh") or eqlExt(n, "bash") or eqlExt(n, "shell") or eqlExt(n, "zsh")) return .sh;
    if (eqlExt(n, "json")) return .json;
    if (eqlExt(n, "toml")) return .toml;
    if (eqlExt(n, "yaml") or eqlExt(n, "yml")) return .yaml;
    if (eqlExt(n, "make") or eqlExt(n, "makefile")) return .make;
    if (eqlExt(n, "ini")) return .ini;
    if (eqlExt(n, "html") or eqlExt(n, "xml")) return .html;
    if (eqlExt(n, "css")) return .css;
    if (eqlExt(n, "sql")) return .sql;
    if (eqlExt(n, "java")) return .java;
    if (eqlExt(n, "kotlin") or eqlExt(n, "kt")) return .kotlin;
    if (eqlExt(n, "ruby") or eqlExt(n, "rb")) return .ruby;
    if (eqlExt(n, "lua")) return .lua;
    if (eqlExt(n, "md") or eqlExt(n, "markdown")) return .md;
    if (eqlExt(n, "rst") or eqlExt(n, "rest")) return .rst;
    return .plain;
}

pub fn isTable(ext_path: []const u8) ?u8 {
    const dot = std.mem.lastIndexOfScalar(u8, ext_path, '.') orelse return null;
    const ext = ext_path[dot + 1 ..];
    if (eqlExt(ext, "csv")) return ',';
    if (eqlExt(ext, "tsv") or eqlExt(ext, "tab")) return '\t';
    return null;
}

const Cfg = struct {
    line_comments: []const []const u8 = &.{},
    block_open: ?[]const u8 = null,
    block_close: ?[]const u8 = null,
    keywords: []const []const u8 = &.{},
    types: []const []const u8 = &.{},
    literals: []const []const u8 = &.{},
    triple: bool = false,
};

fn cfgFor(lang: Lang) Cfg {
    return switch (lang) {
        .c, .cpp, .java, .kotlin => .{
            .line_comments = &.{"//"},
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "return", "class", "struct", "enum", "union", "typedef", "static", "const", "extern", "inline", "void", "public", "private", "protected", "package", "import", "using", "namespace", "template", "typename", "new", "delete", "this", "super", "extends", "implements", "interface", "abstract", "final", "try", "catch", "throw", "throws", "synchronized", "volatile", "virtual", "override", "fn", "val", "var", "fun", "when", "object", "data" },
            .types = &.{ "int", "char", "long", "short", "float", "double", "bool", "wchar_t", "size_t", "ssize_t", "uint8_t", "uint16_t", "uint32_t", "uint64_t", "int8_t", "int16_t", "int32_t", "int64_t", "unsigned", "signed", "String", "Object", "Integer", "Boolean", "Double", "Float", "Long", "Byte", "Short", "Character", "List", "Map", "Set", "HashMap", "ArrayList", "Any", "Unit" },
            .literals = &.{ "true", "false", "null", "nullptr", "NULL" },
        },
        .zig => .{
            .line_comments = &.{"//"},
            .keywords = &.{ "const", "var", "pub", "fn", "return", "if", "else", "while", "for", "switch", "break", "continue", "defer", "errdefer", "try", "catch", "unreachable", "and", "or", "not", "struct", "enum", "union", "error", "test", "comptime", "inline", "extern", "export", "opaque", "async", "await", "resume", "suspend", "usingnamespace", "asm", "volatile", "align", "linksection", "noinline", "packed", "threadlocal", "orelse", "as", "anytype", "anyframe" },
            .types = &.{ "u8", "u16", "u32", "u64", "u128", "usize", "i8", "i16", "i32", "i64", "i128", "isize", "f16", "f32", "f64", "f80", "f128", "bool", "void", "noreturn", "type", "anyerror", "c_int", "c_uint", "c_long", "c_ulong", "c_char", "c_void" },
            .literals = &.{ "true", "false", "null", "undefined" },
        },
        .py => .{
            .line_comments = &.{"#"},
            .keywords = &.{ "def", "class", "return", "if", "elif", "else", "for", "while", "break", "continue", "pass", "import", "from", "as", "try", "except", "finally", "raise", "with", "lambda", "yield", "global", "nonlocal", "assert", "del", "in", "is", "not", "and", "or", "async", "await", "match", "case" },
            .types = &.{ "int", "float", "str", "bool", "bytes", "list", "dict", "set", "tuple", "frozenset", "object", "type", "None", "Optional", "List", "Dict", "Set", "Tuple", "Any", "Union", "Callable" },
            .literals = &.{ "True", "False", "None" },
            .triple = true,
        },
        .rs => .{
            .line_comments = &.{"//"},
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "fn", "let", "mut", "const", "static", "pub", "use", "mod", "struct", "enum", "trait", "impl", "for", "while", "loop", "if", "else", "match", "return", "break", "continue", "as", "in", "where", "ref", "move", "dyn", "async", "await", "unsafe", "extern", "crate", "super", "self", "Self", "type", "trait" },
            .types = &.{ "i8", "i16", "i32", "i64", "i128", "isize", "u8", "u16", "u32", "u64", "u128", "usize", "f32", "f64", "bool", "char", "str", "String", "Vec", "Option", "Result", "Box", "Rc", "Arc", "HashMap", "HashSet", "BTreeMap" },
            .literals = &.{ "true", "false", "None", "Some", "Ok", "Err" },
        },
        .go => .{
            .line_comments = &.{"//"},
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "func", "var", "const", "type", "struct", "interface", "map", "chan", "package", "import", "return", "if", "else", "for", "range", "switch", "case", "default", "break", "continue", "go", "defer", "select", "fallthrough", "goto" },
            .types = &.{ "int", "int8", "int16", "int32", "int64", "uint", "uint8", "uint16", "uint32", "uint64", "float32", "float64", "complex64", "complex128", "byte", "rune", "string", "bool", "error", "any", "uintptr" },
            .literals = &.{ "true", "false", "nil", "iota" },
        },
        .js, .ts => .{
            .line_comments = &.{"//"},
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "function", "const", "let", "var", "return", "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "class", "extends", "new", "this", "super", "import", "export", "from", "as", "try", "catch", "finally", "throw", "async", "await", "yield", "typeof", "instanceof", "in", "of", "delete", "void", "interface", "type", "enum", "implements", "public", "private", "protected", "readonly", "declare", "namespace", "abstract" },
            .types = &.{ "number", "string", "boolean", "object", "any", "unknown", "never", "void", "null", "undefined", "bigint", "symbol", "Promise", "Array", "Map", "Set", "Record" },
            .literals = &.{ "true", "false", "null", "undefined", "NaN", "Infinity" },
        },
        .sh => .{
            .line_comments = &.{"#"},
            .keywords = &.{ "if", "then", "else", "elif", "fi", "for", "while", "until", "do", "done", "case", "esac", "in", "function", "return", "local", "export", "readonly", "declare", "echo", "printf", "read", "source", "exit", "set", "unset", "trap", "eval", "exec", "shift", "test" },
            .literals = &.{ "true", "false" },
        },
        .json => .{
            .literals = &.{ "true", "false", "null" },
        },
        .toml, .ini => .{
            .line_comments = &.{ "#", ";" },
            .literals = &.{ "true", "false" },
        },
        .yaml => .{
            .line_comments = &.{"#"},
            .literals = &.{ "true", "false", "null", "yes", "no", "on", "off" },
        },
        .make => .{
            .line_comments = &.{"#"},
            .keywords = &.{ "ifeq", "ifneq", "ifdef", "ifndef", "else", "endif", "include", "define", "endef", "export", "unexport", "override", "vpath" },
        },
        .css => .{
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "important", "media", "supports", "keyframes", "import", "charset", "namespace", "font-face", "root", "hover", "focus", "active", "visited", "before", "after" },
        },
        .html => .{
            .block_open = "<!--",
            .block_close = "-->",
            .keywords = &.{ "doctype", "html", "head", "body", "div", "span", "a", "p", "script", "style", "link", "meta", "title", "section", "header", "footer", "nav", "main", "ul", "ol", "li", "table", "tr", "td", "th", "form", "input", "button", "img", "br", "hr" },
        },
        .sql => .{
            .line_comments = &.{"--"},
            .block_open = "/*",
            .block_close = "*/",
            .keywords = &.{ "SELECT", "FROM", "WHERE", "INSERT", "INTO", "VALUES", "UPDATE", "SET", "DELETE", "CREATE", "TABLE", "DROP", "ALTER", "ADD", "INDEX", "JOIN", "LEFT", "RIGHT", "INNER", "OUTER", "ON", "GROUP", "BY", "ORDER", "HAVING", "LIMIT", "OFFSET", "AS", "AND", "OR", "NOT", "NULL", "IS", "IN", "BETWEEN", "LIKE", "DISTINCT", "UNION", "ALL", "CASE", "WHEN", "THEN", "ELSE", "END", "select", "from", "where", "insert", "update", "delete", "create", "table", "join", "group", "order", "by", "and", "or", "not", "null", "as" },
            .literals = &.{ "TRUE", "FALSE", "NULL", "true", "false", "null" },
        },
        .ruby => .{
            .line_comments = &.{"#"},
            .keywords = &.{ "def", "class", "module", "end", "if", "elsif", "else", "unless", "while", "until", "for", "do", "begin", "rescue", "ensure", "return", "yield", "require", "include", "extend", "attr_accessor", "attr_reader", "attr_writer", "then", "case", "when", "and", "or", "not", "nil", "self", "new", "lambda", "proc" },
            .literals = &.{ "true", "false", "nil" },
        },
        .lua => .{
            .line_comments = &.{"--"},
            .block_open = "--[[",
            .block_close = "]]",
            .keywords = &.{ "function", "local", "return", "if", "then", "else", "elseif", "end", "for", "while", "repeat", "until", "do", "break", "in", "and", "or", "not", "nil", "true", "false", "goto" },
            .literals = &.{ "true", "false", "nil" },
        },
        .md, .rst => .{},
        .plain => .{},
    };
}

fn has(list: []const []const u8, w: []const u8) bool {
    for (list) |x| if (std.mem.eql(u8, x, w)) return true;
    return false;
}

fn add(arena: std.mem.Allocator, runs: *std.ArrayList(Run), b: []const u8, fg: dsl.Color, attrs: u32) !void {
    if (b.len == 0) return;
    try runs.append(arena, .{ .bytes = b, .fg = fg, .attrs = attrs });
}

const State = struct { block_close: ?[]const u8 = null, triple: ?[]const u8 = null };

fn tokenize(arena: std.mem.Allocator, c: Cfg, ln: []const u8, st: *State, runs: *std.ArrayList(Run)) !void {
    var i: usize = 0;
    if (st.block_close) |close| {
        if (std.mem.indexOf(u8, ln, close)) |p| {
            try add(arena, runs, ln[0 .. p + close.len], C_COM, 0);
            i = p + close.len;
            st.block_close = null;
        } else {
            try add(arena, runs, ln, C_COM, 0);
            return;
        }
    }
    if (st.triple) |q| {
        if (std.mem.indexOf(u8, ln[i..], q)) |p| {
            try add(arena, runs, ln[i .. i + p + q.len], C_STR, 0);
            i = i + p + q.len;
            st.triple = null;
        } else {
            try add(arena, runs, ln[i..], C_STR, 0);
            return;
        }
    }
    while (i < ln.len) {
        var matched = false;
        for (c.line_comments) |lc| {
            if (std.mem.startsWith(u8, ln[i..], lc)) {
                try add(arena, runs, ln[i..], C_COM, 0);
                i = ln.len;
                matched = true;
                break;
            }
        }
        if (matched) break;

        if (c.block_open) |bo| {
            if (std.mem.startsWith(u8, ln[i..], bo)) {
                if (std.mem.indexOf(u8, ln[i + bo.len ..], c.block_close.?)) |p| {
                    const end = i + bo.len + p + c.block_close.?.len;
                    try add(arena, runs, ln[i..end], C_COM, 0);
                    i = end;
                    continue;
                } else {
                    try add(arena, runs, ln[i..], C_COM, 0);
                    st.block_close = c.block_close;
                    i = ln.len;
                    break;
                }
            }
        }

        const ch = ln[i];
        if (ch == '"' or ch == '\'') {
            if (c.triple and i + 2 < ln.len and ln[i + 1] == ch and ln[i + 2] == ch) {
                const q = ln[i .. i + 3];
                if (std.mem.indexOf(u8, ln[i + 3 ..], q)) |p| {
                    const end = i + 3 + p + 3;
                    try add(arena, runs, ln[i..end], C_STR, 0);
                    i = end;
                    continue;
                } else {
                    try add(arena, runs, ln[i..], C_STR, 0);
                    st.triple = q;
                    i = ln.len;
                    break;
                }
            }
            var j = i + 1;
            var closed = false;
            while (j < ln.len) : (j += 1) {
                if (ln[j] == '\\') {
                    j += 1;
                    continue;
                }
                if (ln[j] == ch) {
                    closed = true;
                    break;
                }
            }
            const end = if (closed) j + 1 else ln.len;
            try add(arena, runs, ln[i..end], C_STR, 0);
            i = end;
            continue;
        }

        if (std.ascii.isDigit(ch)) {
            var j = i;
            while (j < ln.len and (std.ascii.isAlphanumeric(ln[j]) or ln[j] == '.' or ln[j] == '_')) j += 1;
            try add(arena, runs, ln[i..j], C_NUM, 0);
            i = j;
            continue;
        }

        if (std.ascii.isAlphabetic(ch) or ch == '_') {
            var j = i;
            while (j < ln.len and (std.ascii.isAlphanumeric(ln[j]) or ln[j] == '_')) j += 1;
            const w = ln[i..j];
            var fg = C_TXT;
            var attrs: u32 = 0;
            if (has(c.literals, w)) {
                fg = C_LIT;
            } else if (has(c.keywords, w)) {
                fg = C_KW;
                attrs = dsl.Attr.bold;
            } else if (has(c.types, w)) {
                fg = C_TYP;
            } else {
                var k = j;
                while (k < ln.len and ln[k] == ' ') k += 1;
                if (k < ln.len and ln[k] == '(') fg = C_FUN;
            }
            try add(arena, runs, w, fg, attrs);
            i = j;
            continue;
        }

        try add(arena, runs, ln[i .. i + 1], C_OP, 0);
        i += 1;
    }
}

// --- inline (shared by markdown source + rendered markdown) ----------------
const InlineStyle = struct { fg: dsl.Color, attrs: u32 = 0 };
const InlineKind = enum { bold, italic, strike };
const MAX_INLINE_DEPTH = 12;

fn isEscaped(s: []const u8, at: usize) bool {
    var slashes: usize = 0;
    var i = at;
    while (i > 0 and s[i - 1] == '\\') : (i -= 1) slashes += 1;
    return slashes % 2 != 0;
}

fn isWordByte(ch: u8) bool {
    return std.ascii.isAlphanumeric(ch) or ch == '_';
}

fn canOpen(s: []const u8, at: usize, delim: []const u8) bool {
    if (at + delim.len >= s.len or isEscaped(s, at)) return false;
    if (std.ascii.isWhitespace(s[at + delim.len])) return false;
    if (delim[0] == '_' and at > 0 and isWordByte(s[at - 1])) return false;
    return true;
}

fn canClose(s: []const u8, at: usize, delim: []const u8) bool {
    if (at == 0 or isEscaped(s, at)) return false;
    if (std.ascii.isWhitespace(s[at - 1])) return false;
    if (delim[0] == '_' and at + delim.len < s.len and isWordByte(s[at + delim.len])) return false;
    //FIXME A single star/underscore must not consume one character from a longer strong/emphasis run.
    if (delim.len == 1) {
        if (s[at - 1] == delim[0] or (at + 1 < s.len and s[at + 1] == delim[0])) return false;
    }
    return true;
}

fn closingDelimiter(s: []const u8, from: usize, delim: []const u8) ?usize {
    if (from >= s.len) return null;
    var search = from;
    while (std.mem.indexOfPos(u8, s, search, delim)) |at| {
        if (canClose(s, at, delim)) return at;
        search = at + 1;
    }
    return null;
}

fn closingBackticks(s: []const u8, from: usize, count: usize) ?usize {
    var search = from;
    while (std.mem.indexOfScalarPos(u8, s, search, '`')) |at| {
        if (isEscaped(s, at)) {
            search = at + 1;
            continue;
        }
        var end = at + 1;
        while (end < s.len and s[end] == '`') : (end += 1) {}
        if (end - at == count) return at;
        search = end;
    }
    return null;
}

fn styleFor(parent: InlineStyle, kind: InlineKind) InlineStyle {
    const attrs = parent.attrs | switch (kind) {
        .bold => dsl.Attr.bold,
        .italic => dsl.Attr.italic,
        .strike => dsl.Attr.strikethrough,
    };
    const fg = if ((attrs & dsl.Attr.bold != 0) and (attrs & dsl.Attr.italic != 0)) C_MD_BOLD_ITALIC else switch (kind) {
        .bold => C_MD_BOLD,
        .italic => C_MD_ITALIC,
        .strike => C_MD_STRIKE,
    };
    return .{ .fg = fg, .attrs = attrs };
}

fn inlineStyled(arena: std.mem.Allocator, s: []const u8, style: InlineStyle, runs: *std.ArrayList(Run), depth: usize) anyerror!void {
    if (depth >= MAX_INLINE_DEPTH) {
        try add(arena, runs, s, style.fg, style.attrs);
        return;
    }

    var i: usize = 0;
    var plain_start: usize = 0;
    while (i < s.len) {
        if (s[i] == '`' and !isEscaped(s, i)) {
            var ticks: usize = 1;
            while (i + ticks < s.len and s[i + ticks] == '`') : (ticks += 1) {}
            if (closingBackticks(s, i + ticks, ticks)) |close| {
                try add(arena, runs, s[plain_start..i], style.fg, style.attrs);
                try add(arena, runs, s[i + ticks .. close], C_STR, style.attrs);
                i = close + ticks;
                plain_start = i;
                continue;
            }
        }

        // FIXME Render links as a colored underlined label followed by its visible target instead of Markdown brackets and parentheses
        if (s[i] == '[' and !isEscaped(s, i)) {
            if (std.mem.indexOfScalarPos(u8, s, i + 1, ']')) |close| {
                if (close + 1 < s.len and s[close + 1] == '(') {
                    var nest: usize = 0;
                    var p = close + 2;
                    while (p < s.len) : (p += 1) {
                        if (s[p] == '(' and !isEscaped(s, p)) nest += 1 else if (s[p] == ')' and !isEscaped(s, p)) {
                            if (nest == 0) break;
                            nest -= 1;
                        }
                    }
                    if (p < s.len) {
                        try add(arena, runs, s[plain_start..i], style.fg, style.attrs);
                        try inlineStyled(arena, s[i + 1 .. close], .{ .fg = C_MD_LINK, .attrs = style.attrs | dsl.Attr.underline }, runs, depth + 1);
                        const url = std.mem.trim(u8, s[close + 2 .. p], " \t");
                        if (url.len != 0) {
                            try add(arena, runs, " (", style.fg, style.attrs);
                            try add(arena, runs, url, C_MD_LINK, style.attrs | dsl.Attr.underline);
                            try add(arena, runs, ")", style.fg, style.attrs);
                        }
                        i = p + 1;
                        plain_start = i;
                        continue;
                    }
                }
            }
        }

        var delim: []const u8 = "";
        var kind: InlineKind = .italic;
        var combined = false;
        if (std.mem.startsWith(u8, s[i..], "***") or std.mem.startsWith(u8, s[i..], "___")) {
            delim = s[i .. i + 3];
            kind = .bold;
            combined = true;
        } else if (std.mem.startsWith(u8, s[i..], "**") or std.mem.startsWith(u8, s[i..], "__")) {
            delim = s[i .. i + 2];
            kind = .bold;
        } else if (std.mem.startsWith(u8, s[i..], "~~")) {
            delim = "~~";
            kind = .strike;
        } else if (s[i] == '*' or s[i] == '_') {
            delim = s[i .. i + 1];
            kind = .italic;
        }

        if (delim.len != 0 and canOpen(s, i, delim)) {
            if (closingDelimiter(s, i + delim.len, delim)) |close| {
                const inner = s[i + delim.len .. close];
                if (inner.len != 0) {
                    try add(arena, runs, s[plain_start..i], style.fg, style.attrs);
                    var nested = styleFor(style, kind);
                    if (combined) {
                        nested.attrs |= dsl.Attr.italic;
                        nested.fg = C_MD_BOLD_ITALIC;
                    }
                    try inlineStyled(arena, inner, nested, runs, depth + 1);
                    i = close + delim.len;
                    plain_start = i;
                    continue;
                }
            }
        }
        i += 1;
    }
    try add(arena, runs, s[plain_start..], style.fg, style.attrs);
}

pub fn inlineMd(arena: std.mem.Allocator, s: []const u8, base: dsl.Color, runs: *std.ArrayList(Run)) !void {
    try inlineStyled(arena, s, .{ .fg = base }, runs, 0);
}

fn findRun(runs: []const Run, text: []const u8) ?Run {
    for (runs) |run| if (std.mem.eql(u8, run.bytes, text)) return run;
    return null;
}

test "JSONL uses the JSON syntax highlighter" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const lang = detect("events.JSONL");
    try std.testing.expectEqual(Lang.json, lang);
    const lines = try highlight(a, lang, "{\n  \"name\": \"xman\",\n  \"count\": 2,\n  \"ok\": true\n}");
    try std.testing.expectEqual(C_STR, findRun(lines[1], "\"name\"").?.fg);
    try std.testing.expectEqual(C_NUM, findRun(lines[2], "2").?.fg);
    try std.testing.expectEqual(C_LIT, findRun(lines[3], "true").?.fg);
}

test "inline Markdown renders emphasis, strike, code, links, and nesting" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var runs: std.ArrayList(Run) = .empty;
    const source = "**bold** __also bold__ *italic* _also italic_ ~~strike~~ ***bold italic*** **outer _nested italic_** `code` [docs](https://example.com) snake_case";
    try inlineMd(a, source, C_TXT, &runs);

    var rendered: std.ArrayList(u8) = .empty;
    for (runs.items) |run| try rendered.appendSlice(a, run.bytes);
    try std.testing.expectEqualStrings("bold also bold italic also italic strike bold italic outer nested italic code docs (https://example.com) snake_case", rendered.items);

    const bold = findRun(runs.items, "bold").?;
    try std.testing.expectEqual(C_MD_BOLD, bold.fg);
    try std.testing.expect(bold.attrs & dsl.Attr.bold != 0);
    const italic = findRun(runs.items, "italic").?;
    try std.testing.expectEqual(C_MD_ITALIC, italic.fg);
    try std.testing.expect(italic.attrs & dsl.Attr.italic != 0);
    const strike = findRun(runs.items, "strike").?;
    try std.testing.expectEqual(C_MD_STRIKE, strike.fg);
    try std.testing.expect(strike.attrs & dsl.Attr.strikethrough != 0);
    const both = findRun(runs.items, "bold italic").?;
    try std.testing.expectEqual(C_MD_BOLD_ITALIC, both.fg);
    try std.testing.expect(both.attrs & (dsl.Attr.bold | dsl.Attr.italic) == (dsl.Attr.bold | dsl.Attr.italic));
    const nested = findRun(runs.items, "nested italic").?;
    try std.testing.expectEqual(C_MD_BOLD_ITALIC, nested.fg);
    try std.testing.expect(nested.attrs & (dsl.Attr.bold | dsl.Attr.italic) == (dsl.Attr.bold | dsl.Attr.italic));
    try std.testing.expectEqual(C_STR, findRun(runs.items, "code").?.fg);
    const link = findRun(runs.items, "docs").?;
    try std.testing.expectEqual(C_MD_LINK, link.fg);
    try std.testing.expect(link.attrs & dsl.Attr.underline != 0);
}

fn isRule(t: []const u8) bool {
    if (t.len < 3) return false;
    const c = t[0];
    if (c != '-' and c != '=' and c != '*' and c != '_' and c != '~') return false;
    for (t) |x| if (x != c) return false;
    return true;
}

fn listMarker(t: []const u8) ?usize {
    if (t.len >= 2 and (t[0] == '-' or t[0] == '*' or t[0] == '+') and t[1] == ' ') return 2;
    var i: usize = 0;
    while (i < t.len and std.ascii.isDigit(t[i])) i += 1;
    if (i > 0 and i + 1 < t.len and (t[i] == '.' or t[i] == ')') and t[i + 1] == ' ') return i + 2;
    return null;
}

fn mdLine(arena: std.mem.Allocator, ln: []const u8, runs: *std.ArrayList(Run)) !void {
    const t = std.mem.trimStart(u8, ln, " ");
    if (t.len != 0 and t[0] == '#') {
        try add(arena, runs, ln, C_HEAD, dsl.Attr.bold);
        return;
    }
    if (isRule(t)) {
        try add(arena, runs, ln, C_COM, 0);
        return;
    }
    if (t.len != 0 and t[0] == '>') {
        try add(arena, runs, ln, C_COM, 0);
        return;
    }
    if (listMarker(t)) |m| {
        const indent = ln.len - t.len;
        try add(arena, runs, ln[0 .. indent + m], C_FUN, 0);
        try inlineMd(arena, ln[indent + m ..], C_TXT, runs);
        return;
    }
    try inlineMd(arena, ln, C_TXT, runs);
}

fn rstLine(arena: std.mem.Allocator, ln: []const u8, runs: *std.ArrayList(Run)) !void {
    const t = std.mem.trimStart(u8, ln, " ");
    //TODO directive or comment:  .. name::  /  .. comment
    if (std.mem.startsWith(u8, t, "..")) {
        if (std.mem.indexOf(u8, t, "::")) |p| {
            try add(arena, runs, ln[0 .. (ln.len - t.len) + p + 2], C_KW, dsl.Attr.bold);
            try inlineMd(arena, ln[(ln.len - t.len) + p + 2 ..], C_TXT, runs);
            return;
        }
        try add(arena, runs, ln, C_COM, 0);
        return;
    }
    try inlineRst(arena, ln, runs);
}

fn inlineRst(arena: std.mem.Allocator, s: []const u8, runs: *std.ArrayList(Run)) !void {
    var i: usize = 0;
    var start: usize = 0;
    while (i < s.len) {
        if (s[i] == '`' and i + 1 < s.len and s[i + 1] == '`') {
            if (std.mem.indexOf(u8, s[i + 2 ..], "``")) |p| {
                try add(arena, runs, s[start..i], C_TXT, 0);
                try add(arena, runs, s[i .. i + 2 + p + 2], C_STR, 0);
                i += p + 4;
                start = i;
                continue;
            }
        } else if (s[i] == ':') {
            if (std.mem.indexOfScalar(u8, s[i + 1 ..], ':')) |p| {
                const end = i + 1 + p + 1;
                const inner = s[i + 1 .. i + 1 + p];
                var allword = inner.len != 0;
                for (inner) |x| if (!(std.ascii.isAlphanumeric(x) or x == '_' or x == '-' or x == '+')) {
                    allword = false;
                    break;
                };
                if (allword) {
                    try add(arena, runs, s[start..i], C_TXT, 0);
                    try add(arena, runs, s[i..end], C_FUN, 0);
                    i = end;
                    start = i;
                    continue;
                }
            }
        }
        i += 1;
    }
    try add(arena, runs, s[start..], C_TXT, 0);
}

fn markup(arena: std.mem.Allocator, src: []const u8, kind: Lang) ![]Line {
    var lines: std.ArrayList(Line) = .empty;
    var it = std.mem.splitScalar(u8, src, '\n');
    var prev_underline = false;
    while (it.next()) |ln| {
        var runs: std.ArrayList(Run) = .empty;
        if (kind == .md) {
            try mdLine(arena, ln, &runs);
        } else {
            try rstLine(arena, ln, &runs);
        }
        // reST: a title is the line above a run of punctuation underlines.
        if (kind == .rst and prev_underline and lines.items.len != 0) {
            lines.items[lines.items.len - 1] = try joinLine(arena, ln, C_HEAD, dsl.Attr.bold);
        }
        prev_underline = isRule(std.mem.trim(u8, ln, " "));
        try lines.append(arena, try runs.toOwnedSlice(arena));
    }
    return lines.toOwnedSlice(arena);
}

fn joinLine(arena: std.mem.Allocator, text: []const u8, fg: dsl.Color, attrs: u32) !Line {
    const one = try arena.alloc(Run, 1);
    one[0] = .{ .bytes = text, .fg = fg, .attrs = attrs };
    return one;
}

pub fn highlight(arena: std.mem.Allocator, lang: Lang, src: []const u8) ![]Line {
    if (isMarkup(lang)) return markup(arena, src, lang);

    const c = cfgFor(lang);
    const trivial = lang == .plain or lang == .md or lang == .rst;
    var lines: std.ArrayList(Line) = .empty;
    var st = State{};
    var it = std.mem.splitScalar(u8, src, '\n');
    while (it.next()) |ln| {
        var runs: std.ArrayList(Run) = .empty;
        if (trivial) {
            try add(arena, &runs, ln, C_TXT, 0);
        } else {
            try tokenize(arena, c, ln, &st, &runs);
        }
        try lines.append(arena, try runs.toOwnedSlice(arena));
    }
    return lines.toOwnedSlice(arena);
}

// MARK: - Markdown document rendering (fenced code, tables, headings, lists, prose)
pub fn renderMarkdown(arena: std.mem.Allocator, src: []const u8) ![]Line {
    var out: std.ArrayList(Line) = .empty;

    var lines: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, src, '\n');
    while (it.next()) |ln| try lines.append(arena, ln);

    var i: usize = 0;
    while (i < lines.items.len) : (i += 1) {
        const ln = lines.items[i];
        const t = std.mem.trimStart(u8, ln, " ");

        if (std.mem.startsWith(u8, t, "```")) {
            const info = std.mem.trim(u8, t[3..], " \t");
            var code: std.ArrayList(u8) = .empty;
            var j = i + 1;
            while (j < lines.items.len and !std.mem.startsWith(u8, std.mem.trimStart(u8, lines.items[j], " "), "```")) : (j += 1) {
                try code.appendSlice(arena, lines.items[j]);
                try code.append(arena, '\n');
            }
            const code_lines = try highlight(arena, fromName(info), code.items);
            for (code_lines) |cl| {
                var runs: std.ArrayList(Run) = .empty;
                try add(arena, &runs, "│ ", C_BAR, 0);
                try runs.appendSlice(arena, cl);
                try out.append(arena, try runs.toOwnedSlice(arena));
            }
            i = j; // the loop's i += 1 skips the closing fence
            continue;
        }

        if (std.mem.startsWith(u8, t, "|")) {
            var block: std.ArrayList(u8) = .empty;
            var j = i;
            while (j < lines.items.len and std.mem.startsWith(u8, std.mem.trimStart(u8, lines.items[j], " "), "|")) : (j += 1) {
                try block.appendSlice(arena, std.mem.trim(u8, lines.items[j], " \t\r"));
                try block.append(arena, '\n');
            }
            if (try tf.parseMarkdownTable(arena, block.items)) |tbl| {
                const rendered = try tf.renderAligned(arena, tbl.headers, tbl.aligns, tbl.rows);
                var k: usize = 0;
                var rit = std.mem.splitScalar(u8, rendered, '\n');
                while (rit.next()) |rl| : (k += 1) {
                    const fg = if (k == 0) C_HEAD else if (k == 1) C_COM else C_TXT;
                    var runs: std.ArrayList(Run) = .empty;
                    try add(arena, &runs, rl, fg, if (k == 0) dsl.Attr.bold else 0);
                    try out.append(arena, try runs.toOwnedSlice(arena));
                }
                i = j - 1;
                continue;
            }
        }

        if (t.len != 0 and t[0] == '#') {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_HEAD, dsl.Attr.bold);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (isRule(t)) {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_COM, 0);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (t.len != 0 and t[0] == '>') {
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln, C_COM, 0);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }
        if (listMarker(t)) |m| {
            const indent = ln.len - t.len;
            var runs: std.ArrayList(Run) = .empty;
            try add(arena, &runs, ln[0 .. indent + m], C_FUN, 0);
            try inlineMd(arena, ln[indent + m ..], C_TXT, &runs);
            try out.append(arena, try runs.toOwnedSlice(arena));
            continue;
        }

        var runs: std.ArrayList(Run) = .empty;
        try inlineMd(arena, ln, C_TXT, &runs);
        try out.append(arena, try runs.toOwnedSlice(arena));
    }

    return out.toOwnedSlice(arena);
}
