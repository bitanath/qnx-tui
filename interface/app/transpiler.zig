//! `.html` -> Zig transpiler: the authoring half of the substrate.
//!
//! ## Source language
//!
//! Plain HTML — a strict subset, so VS Code's built-in HTML support (highlighting,
//! completion, bracket matching, auto-indent, Emmet, Ctrl+/) works with no plugin and
//! the tag/attribute vocabulary comes from `.vscode/qnx-tui-html-data.json`:
//!
//! ```html
//! <!-- HTML comments -->
//! <column grow="1" padding="1" gap="1">
//!   <text fg="#cdd6f4" grow="1">{title}</text>
//!   <row gap="2" justify="end">
//!     <text fg="#a6e3a1">ready</text>
//!   </row>
//! </column>
//! ```
//!
//! * exactly one root element per file;
//! * containers (`box` / `column` / `row` / `spacer`) hold child *elements*;
//! * `<text>` holds *runs*: literal text and `{placeholder}` holes;
//! * attribute values are **quoted** (`grow="1"`, `fg="#cdd6f4"`, `justify="end"`) or a
//!   hole (`fg="{accent}"`) — unquoted values are rejected, which is what keeps the
//!   sources valid HTML;
//! * `<spacer></spacer>` and `<spacer/>` are both accepted (spacer has no children);
//! * diagnostics carry a line number.
//!
//! ## Output
//!
//! A Zig module driving `app/dsl.zig` with real layout:
//!
//! ```zig
//! pub const Args = struct { title: []const u8 };
//! pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, a: std.mem.Allocator, args: Args, views: *Views) !dsl.Node { ... }
//! ```
//!
//! `/column` and `/row` push a flex direction, `/spacer` grows, sizes accept
//! cells/percent/auto, and paint goes through `fill`/`border`.
//!
//! Output is deterministic (no timestamps, first-use ordering preserved). scripts/build.sh
//! regenerates it into `interface/build/` before each compile; nothing is committed.
//!
//! ## Command line
//!
//! The same file is the `transpile-ui` program build.sh runs:
//!
//!   transpile-ui [--out-dir <dir>] [--module <name>] <file.html>...
//!
//! It writes one .zig per input plus a `views.zig` index of them; `--out-dir` defaults to
//! `build`. `--module` is the import specifier the generated code uses for the substrate: a
//! *module name* rather than a relative path, because a file may not `@import` outside its
//! own module's directory and the generated files live one level down.

const std = @import("std");

pub const Diagnostic = struct {
    line: u32 = 1,
    col: u32 = 1,
    message: []const u8 = "",
};

// ---------------------------------------------------------------------------
// syntax tree
// ---------------------------------------------------------------------------

pub const AttrValue = union(enum) {
    string: []const u8,
    number: []const u8,
    ident: []const u8,
    hole: []const u8,
};

pub const Attr = struct {
    name: []const u8,
    value: AttrValue,
    line: u32,
};

pub const Run = union(enum) {
    literal: []const u8,
    hole: []const u8,
};

pub const Node = struct {
    tag: []const u8,
    attrs: []const Attr = &.{},
    children: []const Node = &.{},
    runs: []const Run = &.{},
    line: u32 = 1,

    pub fn attr(self: Node, name: []const u8) ?Attr {
        for (self.attrs) |a| {
            if (std.mem.eql(u8, a.name, name)) return a;
        }
        return null;
    }
};

pub const Document = struct {
    root: Node,
};

// ---------------------------------------------------------------------------
// parser
// ---------------------------------------------------------------------------

fn isNameStart(c: u8) bool {
    return std.ascii.isAlphabetic(c) or c == '_';
}

fn isNameChar(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_' or c == '-';
}

const Parser = struct {
    src: []const u8,
    i: usize = 0,
    line: u32 = 1,
    col: u32 = 1,
    arena: std.mem.Allocator,
    diag: *Diagnostic,

    fn fail(self: *Parser, comptime msg: []const u8) error{ParseFailed} {
        self.diag.* = .{ .line = self.line, .col = self.col, .message = msg };
        return error.ParseFailed;
    }

    fn advance(self: *Parser) u8 {
        const c = self.src[self.i];
        self.i += 1;
        if (c == '\n') {
            self.line += 1;
            self.col = 1;
        } else {
            self.col += 1;
        }
        return c;
    }

    fn at(self: *Parser, offset: usize) ?u8 {
        return if (self.i + offset < self.src.len) self.src[self.i + offset] else null;
    }

    fn skipTrivia(self: *Parser) void {
        while (self.i < self.src.len) {
            const c = self.src[self.i];
            switch (c) {
                ' ', '\t', '\r', '\n' => _ = self.advance(),
                '<' => {
                    // `<!-- ... -->`
                    if (self.at(1) != '!' or self.at(2) != '-' or self.at(3) != '-') return;
                    _ = self.advance();
                    _ = self.advance();
                    _ = self.advance();
                    _ = self.advance();
                    while (self.i < self.src.len) {
                        if (self.src[self.i] == '-' and self.at(1) == '-' and self.at(2) == '>') {
                            _ = self.advance();
                            _ = self.advance();
                            _ = self.advance();
                            break;
                        }
                        _ = self.advance();
                    }
                },
                else => return,
            }
        }
    }

    fn takeName(self: *Parser) error{ParseFailed}![]const u8 {
        if (self.i >= self.src.len or !isNameStart(self.src[self.i])) return self.fail("expected a name");
        const start = self.i;
        while (self.i < self.src.len and isNameChar(self.src[self.i])) _ = self.advance();
        return self.src[start..self.i];
    }

    fn expect(self: *Parser, c: u8, comptime msg: []const u8) error{ParseFailed}!void {
        if (self.i >= self.src.len or self.src[self.i] != c) return self.fail(msg);
        _ = self.advance();
    }

    fn parseAttrValue(self: *Parser) error{ ParseFailed, OutOfMemory }!AttrValue {
        if (self.i >= self.src.len) return self.fail("expected an attribute value");
        const c = self.src[self.i];
        if (c == '"' or c == '\'') {
            const quote = c;
            _ = self.advance();
            var buf: std.ArrayList(u8) = .empty;
            while (true) {
                if (self.i >= self.src.len) return self.fail("unterminated string");
                const ch = self.advance();
                if (ch == quote) break;
                if (ch == '\\') {
                    const esc = self.advance();
                    try buf.append(self.arena, switch (esc) {
                        'n' => '\n',
                        't' => '\t',
                        else => esc,
                    });
                    continue;
                }
                try buf.append(self.arena, ch);
            }
            const text = buf.items;
            // A quoted value that is exactly one `{placeholder}` is a hole, so the
            // HTML-valid `fg="{accent}"` form works.
            if (text.len >= 3 and text[0] == '{' and text[text.len - 1] == '}') {
                const inner = text[1 .. text.len - 1];
                var ok = isNameStart(inner[0]);
                for (inner) |n| ok = ok and isNameChar(n);
                if (ok) return .{ .hole = inner };
            }
            return .{ .string = text };
        }
        // HTML attribute values must be quoted; that is what keeps the sources valid HTML
        // (and therefore editor-friendly). Bare tokens are deliberately not accepted.
        return self.fail("attribute values must be quoted, e.g. grow=\"1\"");
    }

    fn parseElement(self: *Parser) error{ ParseFailed, OutOfMemory }!Node {
        const line = self.line;
        try self.expect('<', "expected `<`");
        const tag = try self.takeName();

        var attrs: std.ArrayList(Attr) = .empty;
        var self_closing = false;
        while (true) {
            self.skipTrivia();
            if (self.i >= self.src.len) return self.fail("unterminated element");
            if (self.src[self.i] == '/') {
                _ = self.advance();
                try self.expect('>', "expected `>` after `/`");
                self_closing = true;
                break;
            }
            if (self.src[self.i] == '>') {
                _ = self.advance();
                break;
            }
            const attr_line = self.line;
            const name = try self.takeName();
            self.skipTrivia();
            var value: AttrValue = .{ .ident = "true" };
            if (self.i < self.src.len and self.src[self.i] == '=') {
                _ = self.advance();
                self.skipTrivia();
                value = try self.parseAttrValue();
            }
            for (attrs.items) |a| {
                if (std.mem.eql(u8, a.name, name)) {
                    self.diag.* = .{ .line = attr_line, .col = self.col, .message = "duplicate attribute" };
                    return error.ParseFailed;
                }
            }
            try attrs.append(self.arena, .{ .name = name, .value = value, .line = attr_line });
        }

        if (self_closing) return .{ .tag = tag, .attrs = attrs.items, .line = line };

        // `<spacer>` has no children. Accept HTML-style `<spacer></spacer>` as well as a
        // bare `<spacer>`, so neither form needs the (HTML-invalid) self-closing slash.
        if (std.mem.eql(u8, tag, "spacer")) {
            self.skipTrivia();
            if (self.at(0) == '<' and self.at(1) == '/') {
                _ = self.advance();
                _ = self.advance();
                const close = try self.takeName();
                if (!std.mem.eql(u8, close, tag)) return self.fail("mismatched close tag");
                self.skipTrivia();
                try self.expect('>', "expected `>`");
            }
            return .{ .tag = tag, .attrs = attrs.items, .line = line };
        }

        if (std.mem.eql(u8, tag, "text")) {
            return .{ .tag = tag, .attrs = attrs.items, .runs = try self.parseRuns(tag), .line = line };
        }

        var children: std.ArrayList(Node) = .empty;
        while (true) {
            self.skipTrivia();
            if (self.i >= self.src.len) return self.fail("unterminated element: missing close tag");
            if (self.at(0) == '<' and self.at(1) == '/') {
                _ = self.advance();
                _ = self.advance();
                const close = try self.takeName();
                if (!std.mem.eql(u8, close, tag)) return self.fail("mismatched close tag");
                self.skipTrivia();
                try self.expect('>', "expected `>`");
                break;
            }
            if (self.at(0) != '<') return self.fail("only `<text>` may contain text");
            try children.append(self.arena, try self.parseElement());
        }
        return .{ .tag = tag, .attrs = attrs.items, .children = children.items, .line = line };
    }

    fn parseRuns(self: *Parser, tag: []const u8) error{ ParseFailed, OutOfMemory }![]const Run {
        var runs: std.ArrayList(Run) = .empty;
        var lit: std.ArrayList(u8) = .empty;

        while (true) {
            if (self.i >= self.src.len) return self.fail("unterminated `<text>`");
            if (self.at(0) == '<' and self.at(1) == '/') {
                _ = self.advance();
                _ = self.advance();
                const close = try self.takeName();
                if (!std.mem.eql(u8, close, tag)) return self.fail("mismatched close tag");
                self.skipTrivia();
                try self.expect('>', "expected `>`");
                break;
            }
            const c = self.at(0).?;
            if (c == '{' and self.at(1) == '{') { // escaped literal brace
                _ = self.advance();
                _ = self.advance();
                try lit.append(self.arena, '{');
                continue;
            }
            if (c == '}' and self.at(1) == '}') {
                _ = self.advance();
                _ = self.advance();
                try lit.append(self.arena, '}');
                continue;
            }
            if (c == '{') {
                if (lit.items.len != 0) {
                    try runs.append(self.arena, .{ .literal = lit.items });
                    lit = .empty;
                }
                _ = self.advance();
                const name = try self.takeName();
                try self.expect('}', "expected `}` to close the placeholder");
                try runs.append(self.arena, .{ .hole = name });
                continue;
            }
            try lit.append(self.arena, self.advance());
        }
        if (lit.items.len != 0) try runs.append(self.arena, .{ .literal = lit.items });

        // trim the outer whitespace that indentation in the source contributes
        if (runs.items.len != 0) {
            if (runs.items[0] == .literal) {
                runs.items[0] = .{ .literal = std.mem.trimStart(u8, runs.items[0].literal, " \t\r\n") };
            }
            const last = runs.items.len - 1;
            if (runs.items[last] == .literal) {
                runs.items[last] = .{ .literal = std.mem.trimEnd(u8, runs.items[last].literal, " \t\r\n") };
            }
        }
        return runs.items;
    }
};

pub fn parse(arena: std.mem.Allocator, src: []const u8, diag: *Diagnostic) !Document {
    var p = Parser{ .src = src, .arena = arena, .diag = diag };
    p.skipTrivia();
    if (p.i >= p.src.len) {
        diag.* = .{ .line = 1, .col = 1, .message = "empty document" };
        return error.ParseFailed;
    }
    const root = try p.parseElement();
    p.skipTrivia();
    if (p.i < p.src.len) {
        diag.* = .{ .line = p.line, .col = p.col, .message = "an `.html` view must have exactly one root element" };
        return error.ParseFailed;
    }
    return .{ .root = root };
}

// ---------------------------------------------------------------------------
// element / attribute vocabulary
// ---------------------------------------------------------------------------

const ElementKind = enum { box, text, spacer };

const AttrKind = enum { color, dim, number, int, dir, justify, align_items, id, border_style };

fn elementKind(tag: []const u8) ?ElementKind {
    const eq = std.mem.eql;
    if (eq(u8, tag, "box") or eq(u8, tag, "column") or eq(u8, tag, "row")) return .box;
    if (eq(u8, tag, "text")) return .text;
    if (eq(u8, tag, "spacer")) return .spacer;
    return null;
}

fn attrKind(tag: []const u8, name: []const u8) ?AttrKind {
    const eq = std.mem.eql;
    if (eq(u8, name, "id")) return .id;
    if (eq(u8, name, "fill") or eq(u8, name, "border")) return .color;
    if (eq(u8, name, "fg")) return if (eq(u8, tag, "text")) .color else null;
    if (eq(u8, name, "border-sides")) return .int;
    if (eq(u8, name, "border-style")) return .border_style;
    if (eq(u8, name, "width") or eq(u8, name, "height")) return .dim;
    if (eq(u8, name, "grow") or eq(u8, name, "shrink") or eq(u8, name, "gap") or
        eq(u8, name, "padding") or eq(u8, name, "padding-x") or eq(u8, name, "padding-y") or
        eq(u8, name, "margin") or eq(u8, name, "margin-x") or eq(u8, name, "margin-y")) return .number;
    if (eq(u8, name, "dir")) return .dir;
    if (eq(u8, name, "justify")) return .justify;
    if (eq(u8, name, "align")) return .align_items;
    return null;
}

fn enumMembers(kind: AttrKind) []const []const u8 {
    return switch (kind) {
        .dir => &.{ "column", "column_reverse", "row", "row_reverse" },
        .justify => &.{ "flex_start", "center", "flex_end", "space_between", "space_around", "space_evenly" },
        .align_items => &.{ "auto", "flex_start", "center", "flex_end", "stretch", "baseline" },
        else => &.{},
    };
}

const ArgType = enum {
    text,
    color,
    dim,
    number,
    int,
    dir,
    justify,
    align_items,

    fn zigName(self: ArgType) []const u8 {
        return switch (self) {
            .text => "[]const u8",
            .color => "dsl.Color",
            .dim => "dsl.Dim",
            .number => "f32",
            .int => "u32",
            .dir => "dsl.Dir",
            .justify => "dsl.Justify",
            .align_items => "dsl.AlignItems",
        };
    }
};

const Arg = struct { name: []const u8, type: ArgType };

const Emitter = struct {
    gpa: std.mem.Allocator,
    arena: std.mem.Allocator,
    out: *std.ArrayList(u8),
    diag: *Diagnostic,
    args: std.ArrayList(Arg) = .empty,
    /// `id="name"` attributes, in first-use order.
    views: std.ArrayList([]const u8) = .empty,
    next_var: u32 = 0,
    next_tmp: u32 = 0,
    depth: u32 = 0,
    uses_alloc: bool = false,

    fn line(self: *Emitter, text: []const u8) !void {
        for (0..self.depth) |_| try self.out.appendSlice(self.gpa, "    ");
        try self.out.appendSlice(self.gpa, text);
        try self.out.append(self.gpa, '\n');
    }

    fn bad(self: *Emitter, line_no: u32, comptime msg: []const u8) anyerror {
        self.diag.* = .{ .line = line_no, .col = 1, .message = msg };
        return error.BadAttributeValue;
    }

    fn arg(self: *Emitter, name: []const u8, ty: ArgType, line_no: u32) ![]const u8 {
        for (self.args.items) |a| {
            if (std.mem.eql(u8, a.name, name)) {
                if (a.type != ty) {
                    self.diag.* = .{
                        .line = line_no,
                        .col = 1,
                        .message = "placeholder is used with two different types",
                    };
                    return error.PlaceholderTypeConflict;
                }
                return a.name;
            }
        }
        try self.args.append(self.arena, .{ .name = name, .type = ty });
        return name;
    }

    fn colorLiteral(self: *Emitter, text: []const u8, line_no: u32) ![]const u8 {
        const hex = if (text.len > 0 and text[0] == '#') text[1..] else text;
        if (hex.len != 6 and hex.len != 8) return self.bad(line_no, "colour must be #rrggbb or #rrggbbaa");
        for (hex) |c| {
            if (!std.ascii.isHex(c)) return self.bad(line_no, "colour must be hexadecimal");
        }
        const r = try std.fmt.parseInt(u8, hex[0..2], 16);
        const g = try std.fmt.parseInt(u8, hex[2..4], 16);
        const b = try std.fmt.parseInt(u8, hex[4..6], 16);
        const a: u8 = if (hex.len == 8) try std.fmt.parseInt(u8, hex[6..8], 16) else 255;
        return std.fmt.allocPrint(self.arena, "dsl.rgb(0x{x:0>2}, 0x{x:0>2}, 0x{x:0>2}, 0x{x:0>2})", .{ r, g, b, a });
    }

    fn numberLiteral(self: *Emitter, text: []const u8, line_no: u32) ![]const u8 {
        _ = std.fmt.parseFloat(f32, text) catch return self.bad(line_no, "expected a number");
        return text;
    }

    fn dimValue(self: *Emitter, value: AttrValue, line_no: u32) ![]const u8 {
        switch (value) {
            .hole => |name| return std.fmt.allocPrint(self.arena, "args.{s}", .{try self.arg(name, .dim, line_no)}),
            .string, .ident, .number => |text| {
                if (text.len == 0) return self.bad(line_no, "a size is 20, 50% or auto");
                if (std.mem.eql(u8, text, "auto")) return "dsl.Dim.auto";
                if (text[text.len - 1] == '%') {
                    const pct = try self.numberLiteral(text[0 .. text.len - 1], line_no);
                    return std.fmt.allocPrint(self.arena, "dsl.Dim.percent({s})", .{pct});
                }
                return std.fmt.allocPrint(self.arena, "dsl.Dim.cells({s})", .{try self.numberLiteral(text, line_no)});
            },
        }
    }

    fn numberValue(self: *Emitter, value: AttrValue, line_no: u32) ![]const u8 {
        return switch (value) {
            .hole => |name| std.fmt.allocPrint(self.arena, "args.{s}", .{try self.arg(name, .number, line_no)}),
            .string, .number => |text| self.numberLiteral(text, line_no),
            .ident => self.bad(line_no, "expected a number"),
        };
    }

    /// `border-style="rounded"`, or the OpenTUI index 0..3.
    fn borderStyleValue(self: *Emitter, value: AttrValue, line_no: u32) ![]const u8 {
        const names = [_][]const u8{ "single", "double", "rounded", "heavy" };
        const text = switch (value) {
            .ident, .string, .number => |t| t,
            .hole => return self.bad(line_no, "border-style must be a literal"),
        };
        if (std.fmt.parseInt(u32, text, 10)) |n| {
            if (n < names.len) return std.fmt.allocPrint(self.arena, ".{s}", .{names[n]});
        } else |_| {}
        for (names) |n| {
            if (std.mem.eql(u8, n, text)) return std.fmt.allocPrint(self.arena, ".{s}", .{n});
        }
        return self.bad(line_no, "border style is single, double, rounded or heavy");
    }

    fn intValue(self: *Emitter, value: AttrValue, line_no: u32) ![]const u8 {
        return switch (value) {
            .hole => |name| std.fmt.allocPrint(self.arena, "args.{s}", .{try self.arg(name, .int, line_no)}),
            .string, .number => |text| blk: {
                _ = std.fmt.parseInt(u32, text, 10) catch return self.bad(line_no, "expected a whole number");
                break :blk text;
            },
            .ident => self.bad(line_no, "expected a whole number"),
        };
    }

    fn enumValue(self: *Emitter, value: AttrValue, kind: AttrKind, line_no: u32) ![]const u8 {
        const ty: ArgType = switch (kind) {
            .dir => .dir,
            .justify => .justify,
            .align_items => .align_items,
            else => unreachable,
        };
        switch (value) {
            .hole => |name| return std.fmt.allocPrint(self.arena, "args.{s}", .{try self.arg(name, ty, line_no)}),
            .string, .ident => |raw| {
                var buf: std.ArrayList(u8) = .empty;
                for (raw) |c| try buf.append(self.arena, if (c == '-') '_' else c);
                var s: []const u8 = buf.items;
                if (std.mem.eql(u8, s, "start")) s = "flex_start";
                if (std.mem.eql(u8, s, "end")) s = "flex_end";
                for (enumMembers(kind)) |m| {
                    if (std.mem.eql(u8, m, s)) return std.fmt.allocPrint(self.arena, ".{s}", .{s});
                }
                return self.bad(line_no, "not a valid value for this attribute");
            },
            else => return self.bad(line_no, "expected an identifier"),
        }
    }

    fn colorValue(self: *Emitter, value: AttrValue, line_no: u32) ![]const u8 {
        return switch (value) {
            .string, .ident => |text| self.colorLiteral(text, line_no),
            .hole => |name| std.fmt.allocPrint(self.arena, "args.{s}", .{try self.arg(name, .color, line_no)}),
            .number => self.bad(line_no, "expected a #rrggbb colour"),
        };
    }

    fn emitNode(self: *Emitter, node: Node, parent: []const u8, index_expr: []const u8, is_root: bool) anyerror![]const u8 {
        const kind = elementKind(node.tag) orelse {
            self.diag.* = .{ .line = node.line, .col = 1, .message = "unknown element" };
            return error.UnsupportedElement;
        };
        for (node.attrs) |a| {
            if (attrKind(node.tag, a.name) == null) {
                self.diag.* = .{ .line = a.line, .col = 1, .message = "unknown attribute for this element" };
                return error.UnsupportedAttribute;
            }
        }

        const id = try std.fmt.allocPrint(self.arena, "n{d}", .{self.next_var});
        self.next_var += 1;

        try self.line(try std.fmt.allocPrint(self.arena, "const {s} = try g.node(.{s}, {s}, {s});", .{
            id,
            switch (kind) {
                .box, .spacer => "box",
                .text => "text",
            },
            parent,
            index_expr,
        }));

        // `id="name"` publishes the handle on the generated `Views` struct, which is how
        // a live view updates a node (e.g. a streaming transcript) without rebuilding.
        if (node.attr("id")) |a| {
            const name = switch (a.value) {
                .string, .ident => |t| t,
                else => return self.bad(a.line, "`id` must be a literal name"),
            };
            if (name.len == 0 or !isNameStart(name[0])) return self.bad(a.line, "`id` must be a Zig identifier");
            for (name) |c| {
                if (!isNameChar(c)) return self.bad(a.line, "`id` must be a Zig identifier");
            }
            for (self.views.items) |seen| {
                if (std.mem.eql(u8, seen, name)) return self.bad(a.line, "duplicate `id`");
            }
            try self.views.append(self.arena, name);
            try self.line(try std.fmt.allocPrint(self.arena, "views.{s} = {s};", .{ name, id }));
        }

        // Everything from here on may (or may not) reference `id`.
        const mark = self.out.items.len;

        const is_column = std.mem.eql(u8, node.tag, "column");
        const is_row = std.mem.eql(u8, node.tag, "row");
        if ((is_column or is_row) and node.attr("dir") == null) {
            try self.line(try std.fmt.allocPrint(self.arena, "try g.setFlexDirection({s}, .{s});", .{
                id, if (is_column) "column" else "row",
            }));
        }
        if (kind == .spacer and node.attr("grow") == null) {
            try self.line(try std.fmt.allocPrint(self.arena, "try g.setFlexGrow({s}, 1);", .{id}));
        }

        const layout_order = [_][]const u8{
            "dir",     "justify", "align",    "grow",     "shrink", "width",
            "height",  "gap",     "padding",  "padding-x", "padding-y",
            "margin",  "margin-x", "margin-y",
        };
        for (layout_order) |name| {
            const a = node.attr(name) orelse continue;
            const value: []const u8 = switch (attrKind(node.tag, name).?) {
                .dir, .justify, .align_items => |k| try self.enumValue(a.value, k, a.line),
                .dim => try self.dimValue(a.value, a.line),
                else => try self.numberValue(a.value, a.line),
            };
            const eq = std.mem.eql;
            const stmt = if (eq(u8, name, "gap"))
                try std.fmt.allocPrint(self.arena, "try g.setGap({s}, .all, {s});", .{ id, value })
            else if (eq(u8, name, "padding"))
                try std.fmt.allocPrint(self.arena, "try g.setPadding({s}, .all, {s});", .{ id, value })
            else if (eq(u8, name, "padding-x"))
                try std.fmt.allocPrint(self.arena, "try g.setPadding({s}, .horizontal, {s});", .{ id, value })
            else if (eq(u8, name, "padding-y"))
                try std.fmt.allocPrint(self.arena, "try g.setPadding({s}, .vertical, {s});", .{ id, value })
            else if (eq(u8, name, "margin"))
                try std.fmt.allocPrint(self.arena, "try g.setMargin({s}, .all, {s});", .{ id, value })
            else if (eq(u8, name, "margin-x"))
                try std.fmt.allocPrint(self.arena, "try g.setMargin({s}, .horizontal, {s});", .{ id, value })
            else if (eq(u8, name, "margin-y"))
                try std.fmt.allocPrint(self.arena, "try g.setMargin({s}, .vertical, {s});", .{ id, value })
            else if (eq(u8, name, "grow"))
                try std.fmt.allocPrint(self.arena, "try g.setFlexGrow({s}, {s});", .{ id, value })
            else if (eq(u8, name, "shrink"))
                try std.fmt.allocPrint(self.arena, "try g.setFlexShrink({s}, {s});", .{ id, value })
            else if (eq(u8, name, "width"))
                try std.fmt.allocPrint(self.arena, "try g.setWidth({s}, {s});", .{ id, value })
            else if (eq(u8, name, "height"))
                try std.fmt.allocPrint(self.arena, "try g.setHeight({s}, {s});", .{ id, value })
            else if (eq(u8, name, "dir"))
                try std.fmt.allocPrint(self.arena, "try g.setFlexDirection({s}, {s});", .{ id, value })
            else if (eq(u8, name, "justify"))
                try std.fmt.allocPrint(self.arena, "try g.setJustifyContent({s}, {s});", .{ id, value })
            else
                try std.fmt.allocPrint(self.arena, "try g.setAlignItems({s}, {s});", .{ id, value });
            try self.line(stmt);
        }

        if (node.attr("fill")) |a| {
            try self.line(try std.fmt.allocPrint(self.arena, "try g.fill({s}, {s});", .{
                id, try self.colorValue(a.value, a.line),
            }));
        }
        if (node.attr("border")) |a| {
            const c = try self.colorValue(a.value, a.line);
            const sides = if (node.attr("border-sides")) |s| try self.intValue(s.value, s.line) else "15";
            const style = if (node.attr("border-style")) |s| try self.borderStyleValue(s.value, s.line) else ".single";
            try self.line(try std.fmt.allocPrint(self.arena, "try g.border({s}, {s}, {s}, {s});", .{ id, c, sides, style }));
        }

        if (kind == .text) try self.emitText(node, id);

        for (node.children, 0..) |child, i| {
            _ = try self.emitNode(child, id, try std.fmt.allocPrint(self.arena, "{d}", .{i}), false);
        }

        // Zig rejects an unused local, and a bare `<box/>` legitimately emits no call
        // of its own, so discard the handle explicitly when nothing referenced it.
        if (!is_root and !mentions(self.out.items[mark..], id)) {
            try self.line(try std.fmt.allocPrint(self.arena, "_ = {s};", .{id}));
        }
        return id;
    }

    fn emitText(self: *Emitter, node: Node, id: []const u8) !void {
        const fg: ?[]const u8 = if (node.attr("fg")) |a| try self.colorValue(a.value, a.line) else null;

        var holes: usize = 0;
        var literal_len: usize = 0;
        for (node.runs) |r| switch (r) {
            .hole => holes += 1,
            .literal => |lit| literal_len += lit.len,
        };

        if (holes == 0) {
            const text: []const u8 = if (literal_len == 0) "" else node.runs[0].literal;
            const expr = try std.fmt.allocPrint(self.arena, "\"{s}\"", .{try zigEscape(self.arena, text, false)});
            try self.setText(id, expr, fg);
            return;
        }

        if (holes == 1 and literal_len == 0) {
            for (node.runs) |r| switch (r) {
                .hole => |name| try self.setText(id, try std.fmt.allocPrint(self.arena, "args.{s}", .{
                    try self.arg(name, .text, node.line),
                }), fg),
                .literal => {},
            };
            return;
        }

        // mixed literal/placeholder runs: format the pieces on the fly
        self.uses_alloc = true;
        var fmt: std.ArrayList(u8) = .empty;
        var arglist: std.ArrayList(u8) = .empty;
        for (node.runs) |r| switch (r) {
            .literal => |lit| try fmt.appendSlice(self.arena, try zigEscape(self.arena, lit, true)),
            .hole => |name| {
                _ = try self.arg(name, .text, node.line);
                try fmt.appendSlice(self.arena, "{s}");
                if (arglist.items.len != 0) try arglist.appendSlice(self.arena, ", ");
                try arglist.appendSlice(self.arena, try std.fmt.allocPrint(self.arena, "args.{s}", .{name}));
            },
        };
        const tmp = try std.fmt.allocPrint(self.arena, "s{d}", .{self.next_tmp});
        self.next_tmp += 1;
        try self.line(try std.fmt.allocPrint(self.arena, "const {s} = try std.fmt.allocPrint(a, \"{s}\", .{{{s}}});", .{
            tmp, fmt.items, arglist.items,
        }));
        try self.setText(id, tmp, fg);
    }

    fn setText(self: *Emitter, id: []const u8, value: []const u8, fg: ?[]const u8) !void {
        if (fg) |c| {
            try self.line(try std.fmt.allocPrint(self.arena, "try g.setFgText({s}, {s}, {s});", .{ id, value, c }));
        } else {
            try self.line(try std.fmt.allocPrint(self.arena, "try g.setText({s}, {s});", .{ id, value }));
        }
    }
};

/// True when `name` appears in `haystack` as a whole token (so `n1` does not match `n10`).
fn mentions(haystack: []const u8, name: []const u8) bool {
    var i: usize = 0;
    while (std.mem.indexOfPos(u8, haystack, i, name)) |p| {
        const end = p + name.len;
        if (end >= haystack.len or !std.ascii.isAlphanumeric(haystack[end])) return true;
        i = p + 1;
    }
    return false;
}

fn zigEscape(arena: std.mem.Allocator, bytes: []const u8, for_format: bool) ![]const u8 {
    var buf: std.ArrayList(u8) = .empty;
    for (bytes) |c| {
        switch (c) {
            '\\' => try buf.appendSlice(arena, "\\\\"),
            '"' => try buf.appendSlice(arena, "\\\""),
            '\n' => try buf.appendSlice(arena, "\\n"),
            '\t' => try buf.appendSlice(arena, "\\t"),
            '\r' => try buf.appendSlice(arena, "\\r"),
            '{' => try buf.appendSlice(arena, if (for_format) "{{" else "{"),
            '}' => try buf.appendSlice(arena, if (for_format) "}}" else "}"),
            else => {
                if (c < 0x20) {
                    try buf.appendSlice(arena, try std.fmt.allocPrint(arena, "\\x{x:0>2}", .{c}));
                } else {
                    try buf.append(arena, c);
                }
            },
        }
    }
    return buf.items;
}

// ---------------------------------------------------------------------------
// top level
// ---------------------------------------------------------------------------

pub const Options = struct {
    source_name: []const u8 = "<stdin>",
    /// Import specifier for the substrate. A *module name*, because a file may not
    /// `@import` outside its own module's directory and generated files sit one level down.
    module_path: []const u8 = "dsl",
    fn_name: []const u8 = "build",
};

/// Emit `doc` as Zig source appended to `out`.
pub fn emit(gpa: std.mem.Allocator, arena: std.mem.Allocator, doc: Document, options: Options, out: *std.ArrayList(u8), diag: *Diagnostic) !void {
    var e = Emitter{ .gpa = gpa, .arena = arena, .out = out, .diag = diag };

    // The body is emitted first because the header needs the final parameter list.
    var body: std.ArrayList(u8) = .empty;
    defer body.deinit(gpa);
    e.out = &body;
    e.depth = 1;
    _ = try e.emitNode(doc.root, "parent", "index", true);

    var head: std.ArrayList(u8) = .empty;
    defer head.deinit(gpa);
    e.out = &head;
    e.depth = 0;
    try e.line(try std.fmt.allocPrint(arena, "//! Generated from {s} by interface/app/transpiler.zig -- do not edit.", .{options.source_name}));
    try e.line("//! Regenerate with scripts/build.sh.");
    try e.line("");
    try e.line(try std.fmt.allocPrint(arena, "const dsl = @import(\"{s}\");", .{options.module_path}));
    try e.line("const std = @import(\"std\");");
    try e.line("");
    try e.line("/// Handles for elements tagged `id=\"name\"`, so a live view can update them.");
    try e.line("pub const Views = struct {");
    e.depth = 1;
    for (e.views.items) |v| {
        try e.line(try std.fmt.allocPrint(arena, "{s}: ?dsl.Node = null,", .{v}));
    }
    e.depth = 0;
    try e.line("};");
    try e.line("");
    try e.line("/// Values substituted for `{placeholders}` in the markup.");
    try e.line("pub const Args = struct {");
    e.depth = 1;
    for (e.args.items) |a| {
        try e.line(try std.fmt.allocPrint(arena, "{s}: {s},", .{ a.name, a.type.zigName() }));
    }
    e.depth = 0;
    try e.line("};");
    try e.line("");
    try e.line(try std.fmt.allocPrint(arena, "pub fn {s}(g: *dsl.Ui, parent: dsl.Node, index: u32, a: std.mem.Allocator, args: Args, views: *Views) !dsl.Node {{", .{options.fn_name}));
    if (!e.uses_alloc or e.views.items.len == 0) {
        e.depth = 1;
        if (!e.uses_alloc) try e.line("_ = a;");
        if (e.views.items.len == 0) try e.line("_ = views;");
        e.depth = 0;
    }

    try out.appendSlice(gpa, head.items);
    try out.appendSlice(gpa, body.items);
    try out.appendSlice(gpa, "    return n0;\n}\n");
}

/// Parse and emit in one step. `gpa` owns `out` (call `out.deinit(gpa)`).
pub fn transpile(gpa: std.mem.Allocator, src: []const u8, options: Options, out: *std.ArrayList(u8), diag: *Diagnostic) !void {
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const doc = try parse(arena, src, diag);
    try emit(gpa, arena, doc, options, out, diag);
}

// ---------------------------------------------------------------------------
// command line (the `transpile-ui` program)
// ---------------------------------------------------------------------------

fn toStderr(io: std.Io, bytes: []const u8) void {
    std.Io.File.stderr().writeStreamingAll(io, bytes) catch {};
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const argv = init.minimal.args.vector;

    var out_dir: []const u8 = "build";
    var module: []const u8 = "dsl";
    var inputs: std.ArrayList([]const u8) = .empty;
    defer inputs.deinit(gpa);

    var i: usize = 1;
    while (i < argv.len) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--out-dir")) {
            i += 1;
            if (i >= argv.len) return error.BadArgs;
            out_dir = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--module")) {
            i += 1;
            if (i >= argv.len) return error.BadArgs;
            module = std.mem.span(argv[i]);
        } else if (std.mem.startsWith(u8, a, "--")) {
            toStderr(io, "transpile-ui: unknown flag\n");
            return error.BadArgs;
        } else {
            try inputs.append(gpa, a);
        }
    }

    if (inputs.items.len == 0) {
        toStderr(io, "usage: transpile-ui [--out-dir build] [--module dsl] <file.html>...\n");
        return error.BadArgs;
    }

    cwd.createDirPath(io, out_dir) catch {};

    // The index module is generated too: callers must import it because a file may not
    // `@import` outside its own module directory, and the generated views sit in `out_dir`.
    var index: std.ArrayList(u8) = .empty;
    defer index.deinit(gpa);
    index.appendSlice(gpa, "//! Generated index of the .html views -- do not edit.\n") catch {};

    var failures: usize = 0;
    for (inputs.items) |in_path| {
        const src = cwd.readFileAlloc(io, in_path, gpa, .unlimited) catch |err| {
            report(io, in_path, 0, "cannot read", err);
            failures += 1;
            continue;
        };
        defer gpa.free(src);

        var out: std.ArrayList(u8) = .empty;
        defer out.deinit(gpa);

        var diag = Diagnostic{};
        transpile(gpa, src, .{
            .source_name = in_path,
            .module_path = module,
        }, &out, &diag) catch |err| {
            report(io, in_path, diag.line, diag.message, err);
            failures += 1;
            continue;
        };

        const stem = std.fs.path.stem(in_path);
        const out_path = try std.fmt.allocPrint(gpa, "{s}/{s}.zig", .{ out_dir, stem });
        defer gpa.free(out_path);

        // `pub const tool_call = @import("tool_call.zig");` — dash -> underscore.
        const ident = try gpa.dupe(u8, stem);
        defer gpa.free(ident);
        for (ident) |*c| {
            if (c.* == '-') c.* = '_';
        }
        const line = try std.fmt.allocPrint(gpa, "pub const {s} = @import(\"{s}.zig\");\n", .{ ident, stem });
        defer gpa.free(line);
        try index.appendSlice(gpa, line);

        cwd.writeFile(io, .{ .sub_path = out_path, .data = out.items }) catch |err| {
            report(io, out_path, 0, "cannot write", err);
            failures += 1;
        };
    }

    const index_path = try std.fmt.allocPrint(gpa, "{s}/views.zig", .{out_dir});
    defer gpa.free(index_path);
    cwd.writeFile(io, .{ .sub_path = index_path, .data = index.items }) catch |err| {
        report(io, index_path, 0, "cannot write", err);
        failures += 1;
    };

    if (failures != 0) std.process.exit(1);
}

fn report(io: std.Io, path: []const u8, line: u32, message: []const u8, err: anyerror) void {
    var buf: [1024]u8 = undefined;
    const msg = std.fmt.bufPrint(&buf, "{s}:{d}: {s} ({s})\n", .{ path, line, message, @errorName(err) }) catch
        "transpile-ui: error\n";
    toStderr(io, msg);
}
