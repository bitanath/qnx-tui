//! qnx-tui UI substrate: a thin, typed wrapper over OpenTUI's *native Zig* module.
//!
//! Base layer every ported Queen component builds on. Deliberately minimal: it maps
//! qnx-tui vocabulary (box / text / colour / layout) onto the exact calls of the pinned
//! OpenTUI revision, and nothing more.
//!
//! Verified against opentui v0.9.2 (commit 3a7a56c) from `src/context.zig`, `src/scene.zig`
//! and `examples/hello/src/acceptance_test.zig`:
//!   Context.init(alloc, io, .{ .object_capacity, .render_cells_max })
//!   createSession(.{ .chunk_size }), attachSessionRenderer(h, w, h, .{ .env_map }), destroy(h)
//!   sceneCreateNode(session, kind: u32, num: u32) !Handle
//!   sceneMoveNode(handle, parent: ?Handle, index: u32)
//!   sceneSetText(handle, bytes)
//!   sceneSetStyledText(handle, bytes, []const context.StyledTextChunk)
//!   sceneSetPaint(handle, scene.Paint)
//!   scenePaint(session, bg: RGBA, use_mouse: bool, excluded: u32) !scene.FrameRequest
//!   sceneFrameCommit(session, frame, force) !session.RenderStatus  (.pending/.presented/...)
//!   readOutput(session, out) !?session.OutputTicket, completeOutput(session, ticket, .written)
//!
//! Node kinds: 0 = root, 1 = box, 2 = text, 7 = text-view.
//!
//! `scene.Paint` carries `background` / `borderColor` / `borderSides` / `borderStyle` /
//! `opacity` / `zIndex` / `focusable` — there is **no** `fg`. Per-run text colour goes through
//! `sceneSetStyledText`, whose chunks are flat (`foreground` / `background` / `attributes`).

const std = @import("std");
const opentui = @import("opentui");

pub const Context = opentui.Context;
pub const Handle = opentui.context.Handle;
pub const Session = Handle;
pub const Node = Handle;
pub const Color = opentui.RGBA;
pub const StyledTextChunk = opentui.context.StyledTextChunk;
/// The engine's layout struct, recovered from `sceneGetLayout` (the module does not re-export it).
pub const Layout = blk: {
    const Ret = @typeInfo(@TypeOf(opentui.Context.sceneGetLayout)).@"fn".return_type.?;
    break :blk @typeInfo(Ret).error_union.payload;
};

/// Per-run text attributes, matching `opentui.h`'s `OT_ATTR_*` bits (`TextAttributes`
/// in `ansi.zig`). Combine with `|`. Needed for bold/dim/italic/underline runs, which are
/// the one thing the substrate otherwise cannot express.
pub const Attr = struct {
    pub const none: u32 = 0;
    pub const bold: u32 = 1;
    pub const dim: u32 = 2;
    pub const italic: u32 = 4;
    pub const underline: u32 = 8;
    pub const base_mask: u32 = 0xff;
};

/// `opentui.rgbColor(r, g, b, a)`
pub const rgb = opentui.rgbColor;

/// The pinned revision does not re-export `scene.zig`, so recover the `Paint` type from
/// the public setter's signature (self, handle, paint) instead of re-declaring its layout.
pub const Paint = @typeInfo(@TypeOf(Context.sceneSetPaint)).@"fn".param_types[2].?;

pub const Kind = enum(u32) {
    root = 0,
    box = 1,
    text = 2,
    text_view = 7,
};

// ---------------------------------------------------------------------------
// Layout vocabulary, grounded in OpenTUI's style ABI
// (packages/native/include/opentui.h).
//
//   sceneSetStyle(handle, group, kind, edge, unit, value: f32, flags)
//
//   group: 0 = enum, 1 = float, 2 = value
//   kind (enum):  1 = flexDirection, 2 = justifyContent, 4 = alignItems
//   kind (float): 1 = flexGrow, 2 = flexShrink
//   kind (value): 0 = width, 1 = height, 7 = margin, 8 = padding, 10 = gap
//   edge: 0..3 left/top/right/bottom, 4/5 start/end, 6/7 horizontal/vertical, 8 all
//   unit: 0 = undefined, 1 = point (display cells), 2 = percent, 3 = auto
//   gutter (for gap): 0 = column, 1 = row, 2 = all
// ---------------------------------------------------------------------------

/// Border glyph sets, in OpenTUI's order (`scene.zig`'s `borders` table):
/// single ┌┐└┘─│, double ╔╗╚╝═║, rounded ╭╮╰╯─│, heavy ┏┓┗┛━┃.
pub const BorderStyle = enum(u32) { single = 0, double = 1, rounded = 2, heavy = 3 };

pub const Dir = enum(u32) { column = 0, column_reverse = 1, row = 2, row_reverse = 3 };
pub const Justify = enum(u32) { flex_start = 0, center = 1, flex_end = 2, space_between = 3, space_around = 4, space_evenly = 5 };
pub const AlignItems = enum(u32) { auto = 0, flex_start = 1, center = 2, flex_end = 3, stretch = 4, baseline = 5 };
pub const Unit = enum(u32) { undefined = 0, point = 1, percent = 2, auto = 3 };
pub const Gutter = enum(u32) { column = 0, row = 1, all = 2 };
pub const Edge = enum(u32) { left = 0, top = 1, right = 2, bottom = 3, start = 4, end = 5, horizontal = 6, vertical = 7, all = 8 };

/// A length in the units the style ABI accepts.
pub const Dim = struct {
    unit: Unit = .point,
    value: f32 = 0,

    pub fn cells(n: f32) Dim {
        return .{ .unit = .point, .value = n };
    }
    pub fn percent(p: f32) Dim {
        return .{ .unit = .percent, .value = p };
    }
    pub const auto: Dim = .{ .unit = .auto, .value = 0 };
};

/// OpenTUI requires a unique, non-zero `num` per node (it is *not* a handle).
pub const Ids = struct {
    next_id: u32 = 1,

    pub fn take(self: *Ids) u32 {
        const n = self.next_id;
        self.next_id += 1;
        return n;
    }
};

/// Drawing surface: one Context + one Session.
pub const Ui = struct {
    ctx: *Context,
    session: Session,
    ids: Ids = .{},

    pub fn init(ctx: *Context, session: Session) Ui {
        return .{ .ctx = ctx, .session = session };
    }

    // ---- primitives -------------------------------------------------------

    /// Create a node of `kind`, attached to `parent` at `index`. A null parent creates a
    /// top-level node: OpenTUI returns a scene root directly and rejects moving it.
    pub fn node(self: *Ui, kind: Kind, parent: ?Node, index: u32) !Node {
        const h = try self.ctx.sceneCreateNode(self.session, @intFromEnum(kind), self.ids.take());
        if (parent) |p| {
            errdefer self.ctx.destroy(h) catch {};
            try self.ctx.sceneMoveNode(h, p, index);
        }
        return h;
    }

    pub fn box(self: *Ui, parent: ?Node, index: u32) !Node {
        return self.node(.box, parent, index);
    }

    /// Text node with OpenTUI's default styling.
    pub fn text(self: *Ui, parent: ?Node, index: u32, bytes: []const u8) !Node {
        const h = try self.node(.text, parent, index);
        try self.ctx.sceneSetText(h, bytes);
        return h;
    }

    /// Text node with an explicit foreground colour (one styled run).
    pub fn coloredText(self: *Ui, parent: ?Node, index: u32, bytes: []const u8, fg: Color) !Node {
        const h = try self.node(.text, parent, index);
        errdefer self.ctx.destroy(h) catch {};
        try self.setFgText(h, bytes, fg);
        return h;
    }

    /// Set the content of an existing node.
    pub fn setText(self: *Ui, h: Node, bytes: []const u8) !void {
        try self.ctx.sceneSetText(h, bytes);
    }

    /// Set the content of an existing node as a single styled run. Per-run colour has to
    /// go through `sceneSetStyledText` because `Paint` carries no `fg`.
    pub fn setFgText(self: *Ui, h: Node, bytes: []const u8, fg: Color) !void {
        // OpenTUI rejects a styled run with `byte_count == 0`, so an empty string has to
        // go through the plain setter (a freshly created node starts out empty).
        if (bytes.len == 0) return self.setText(h, bytes);
        const chunks = [_]StyledTextChunk{
            .{ .byte_count = @intCast(bytes.len), .foreground = fg },
        };
        try self.ctx.sceneSetStyledText(h, bytes, &chunks);
    }

    /// Like `setFgText`, but with text attributes (`Attr.bold`, …).
    pub fn setFgAttrText(self: *Ui, h: Node, bytes: []const u8, fg: Color, attributes: u32) !void {
        if (bytes.len == 0) return self.setText(h, bytes);
        const chunks = [_]StyledTextChunk{
            .{ .byte_count = @intCast(bytes.len), .foreground = fg, .attributes = attributes },
        };
        try self.ctx.sceneSetStyledText(h, bytes, &chunks);
    }

    /// Set the content as several styled runs in one text node (mixed colours/attributes).
    /// `bytes` is the concatenation the chunks describe; `chunk.byte_count` sizes each run.
    pub fn setStyledText(self: *Ui, h: Node, bytes: []const u8, chunks: []const StyledTextChunk) !void {
        if (bytes.len == 0) return self.setText(h, bytes);
        try self.ctx.sceneSetStyledText(h, bytes, chunks);
    }

    // ---- style ------------------------------------------------------------

    /// Full paint (background fill, border, opacity, z-order) — **replaces** every field,
    /// so prefer `fill`/`patchPaint` when setting more than one thing.
    pub fn setPaint(self: *Ui, h: Node, paint: Paint) !void {
        try self.ctx.sceneSetPaint(h, paint);
    }

    /// `Paint` field masks for OpenTUI's *partial* paint API, in `scene.paint_fields`
    /// order. Partial patches accumulate, which is what a widget wants: otherwise a later
    /// `border` call resets the `background` a previous `fill` set.
    pub const PaintField = struct {
        pub const z_index: u32 = 1 << 0;
        pub const opacity: u32 = 1 << 1;
        pub const translate_x: u32 = 1 << 2;
        pub const translate_y: u32 = 1 << 3;
        pub const border_sides: u32 = 1 << 4;
        pub const should_fill: u32 = 1 << 5;
        pub const background: u32 = 1 << 6;
        pub const border_color: u32 = 1 << 7;
        pub const border_style: u32 = 1 << 8;
        pub const focusable: u32 = 1 << 9;
        pub const focused_border_color: u32 = 1 << 10;
    };

    /// Apply only the named `Paint` fields, leaving the rest as already accepted.
    pub fn patchPaint(self: *Ui, h: Node, fields: u32, paint: Paint) !void {
        try self.ctx.scenePatchPaint(h, fields, paint);
    }

    /// Solid background fill on a box.
    ///
    /// `shouldFill` has to be set with the colour: OpenTUI only paints a background when
    /// `shouldFill != 0` (or the node has a border).
    pub fn fill(self: *Ui, h: Node, c: Color) !void {
        try self.patchPaint(h, PaintField.should_fill | PaintField.background, .{
            .shouldFill = 1,
            .background = c,
        });
    }

    /// Border. `sides` is a bitmask (all four = 15).
    pub fn border(self: *Ui, h: Node, c: Color, sides: u32, border_style: BorderStyle) !void {
        try self.patchPaint(h, PaintField.border_sides | PaintField.border_color | PaintField.border_style, .{
            .borderColor = c,
            .borderSides = sides,
            .borderStyle = @intFromEnum(border_style),
        });
    }

    /// One style property. `value` is always f32 on the wire.
    pub fn style(self: *Ui, h: Node, group: u32, kind: u32, edge: u32, unit: u32, value: f32, flags: u32) !void {
        try self.ctx.sceneSetStyle(h, group, kind, edge, unit, value, flags);
    }

    /// `position: absolute` (`OT_STYLE_ENUM_POSITION_TYPE` = 6, `OT_POSITION_ABSOLUTE` = 2).
    pub fn setPositionAbsolute(self: *Ui, h: Node) !void {
        try self.style(h, 0, 6, 0, 0, 2, 0);
    }

    /// Paint z-order (`scene.Paint.zIndex`).
    pub fn setZIndex(self: *Ui, h: Node, z: i32) !void {
        try self.patchPaint(h, PaintField.z_index, .{ .zIndex = z });
    }

    /// Paint opacity (`scene.Paint.opacity`).
    pub fn setOpacity(self: *Ui, h: Node, v: f32) !void {
        try self.patchPaint(h, PaintField.opacity, .{ .opacity = v });
    }

    /// Mark a node focusable (`scene.Paint.focusable`).
    pub fn setFocusable(self: *Ui, h: Node, on: bool) !void {
        try self.patchPaint(h, PaintField.focusable, .{ .focusable = on });
    }

    // ---- layout, as named helpers over `style` -------------------------

    pub fn setFlexDirection(self: *Ui, h: Node, d: Dir) !void {
        try self.style(h, 0, 1, 0, 0, @floatFromInt(@intFromEnum(d)), 0);
    }

    pub fn setJustifyContent(self: *Ui, h: Node, j: Justify) !void {
        try self.style(h, 0, 2, 0, 0, @floatFromInt(@intFromEnum(j)), 0);
    }

    pub fn setAlignItems(self: *Ui, h: Node, a: AlignItems) !void {
        try self.style(h, 0, 4, 0, 0, @floatFromInt(@intFromEnum(a)), 0);
    }

    pub fn setFlexGrow(self: *Ui, h: Node, v: f32) !void {
        try self.style(h, 1, 1, 0, 0, v, 0);
    }

    pub fn setFlexShrink(self: *Ui, h: Node, v: f32) !void {
        try self.style(h, 1, 2, 0, 0, v, 0);
    }

    pub fn setWidth(self: *Ui, h: Node, d: Dim) !void {
        try self.style(h, 2, 0, 0, @intFromEnum(d.unit), d.value, 0);
    }

    pub fn setHeight(self: *Ui, h: Node, d: Dim) !void {
        try self.style(h, 2, 1, 0, @intFromEnum(d.unit), d.value, 0);
    }

    pub fn setPadding(self: *Ui, h: Node, edge: Edge, v: f32) !void {
        try self.style(h, 2, 8, @intFromEnum(edge), @intFromEnum(Unit.point), v, 0);
    }

    pub fn setMargin(self: *Ui, h: Node, edge: Edge, v: f32) !void {
        try self.style(h, 2, 7, @intFromEnum(edge), @intFromEnum(Unit.point), v, 0);
    }

    pub fn setGap(self: *Ui, h: Node, gutter: Gutter, v: f32) !void {
        try self.style(h, 2, 10, @intFromEnum(gutter), @intFromEnum(Unit.point), v, 0);
    }

    /// Apply every layout property a `Props` carries.
    pub fn applyLayout(self: *Ui, h: Node, props: Props) !void {
        if (props.dir) |d| try self.setFlexDirection(h, d);
        if (props.justify) |j| try self.setJustifyContent(h, j);
        if (props.align_items) |a| try self.setAlignItems(h, a);
        if (props.grow) |g| try self.setFlexGrow(h, g);
        if (props.shrink) |s| try self.setFlexShrink(h, s);
        if (props.width) |d| try self.setWidth(h, d);
        if (props.height) |d| try self.setHeight(h, d);
        if (props.gap) |g| try self.setGap(h, .all, @floatFromInt(g));
        if (props.padding) |p| try self.setPadding(h, .all, @floatFromInt(p));
        if (props.padding_x) |p| try self.setPadding(h, .horizontal, @floatFromInt(p));
        if (props.padding_y) |p| try self.setPadding(h, .vertical, @floatFromInt(p));
    }

    // ---- frame ------------------------------------------------------------

    /// Lay out + paint, commit the frame, and drain its output into `sink`. Returns bytes written.
    /// The node's computed on-screen rectangle, as placed by the last layout pass. This is what
    /// makes clicks exact instead of guessed.
    pub fn rect(self: *Ui, h: Node) !Layout {
        return self.ctx.sceneGetLayout(h, false);
    }

    pub fn render(self: *Ui, background: Color, sink: anytype) !usize {
        const frame = try self.ctx.scenePaint(self.session, background, false, 0);
        const status = try self.ctx.sceneFrameCommit(self.session, frame, true);
        switch (status) {
            .pending, .presented => {},
            .skipped, .failed => return error.FrameNotAccepted,
        }
        var total: usize = 0;
        var buf: [16 * 1024]u8 = undefined;
        while (try self.ctx.readOutput(self.session, &buf)) |ticket| {
            try sink.write(buf[0..ticket.len]);
            total += ticket.len;
            try self.ctx.completeOutput(self.session, ticket, .written);
        }
        return total;
    }
};

/// Growable byte sink (Zig 0.17 ArrayList is unmanaged: the allocator travels with the call).
pub const MemorySink = struct {
    allocator: std.mem.Allocator,
    list: std.ArrayList(u8) = .empty,

    pub fn init(allocator: std.mem.Allocator) MemorySink {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *MemorySink) void {
        self.list.deinit(self.allocator);
    }

    pub fn write(self: *MemorySink, b: []const u8) !void {
        try self.list.appendSlice(self.allocator, b);
    }

    pub fn slice(self: *const MemorySink) []const u8 {
        return self.list.items;
    }
};

// ---------------------------------------------------------------------------
// Declarative builder — the `ui.el` / `ui.t` shape:
//
//   try g.build(parent, ui.el(.box, .{ .fill = theme.panel }, &.{
//       ui.t(.{ .fg = theme.key }, "key"),
//       ui.t(.{ .fg = theme.value }, "value"),
//   }));
//
// Pure sugar over the primitives above; walks a literal tree and issues calls.
// ---------------------------------------------------------------------------

pub const Props = struct {
    fill: ?Color = null,
    border_color: ?Color = null,
    border_sides: ?u32 = null,
    /// Foreground colour for text items (applied as a single styled run).
    fg: ?Color = null,

    // layout (applied via `applyLayout`)
    dir: ?Dir = null,
    justify: ?Justify = null,
    align_items: ?AlignItems = null,
    grow: ?f32 = null,
    shrink: ?f32 = null,
    width: ?Dim = null,
    height: ?Dim = null,
    gap: ?u32 = null,
    padding: ?u32 = null,
    padding_x: ?u32 = null,
    padding_y: ?u32 = null,
};

pub const Item = struct {
    kind: Kind,
    props: Props = .{},
    text_bytes: ?[]const u8 = null,
    children: []const Item = &.{},
};

pub fn el(kind: Kind, props: Props, children: []const Item) Item {
    return .{ .kind = kind, .props = props, .children = children };
}

pub fn t(props: Props, bytes: []const u8) Item {
    return .{ .kind = .text, .props = props, .text_bytes = bytes };
}

pub fn build(g: *Ui, parent: Node, item: Item) !Node {
    return buildAt(g, parent, item, 0);
}

fn buildAt(g: *Ui, parent: Node, item: Item, index: u32) !Node {
    const h = try g.node(item.kind, parent, index);

    try g.applyLayout(h, item.props);

    if (item.text_bytes) |bytes| {
        if (item.props.fg) |c| {
            const chunks = [_]StyledTextChunk{
                .{ .byte_count = @intCast(bytes.len), .foreground = c },
            };
            try g.ctx.sceneSetStyledText(h, bytes, &chunks);
        } else {
            try g.ctx.sceneSetText(h, bytes);
        }
    }

    if (item.props.fill) |c| {
        try g.fill(h, c);
    }
    if (item.props.border_color) |c| {
        try g.border(h, c, item.props.border_sides orelse 15, .single);
    }

    for (item.children, 0..) |child, i| {
        _ = try buildAt(g, h, child, @intCast(i));
    }
    return h;
}
