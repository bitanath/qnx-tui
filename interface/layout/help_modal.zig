//! `help_modal` — the help overlay: commands, keys, about.
//! Port of Queen's `interface/help-modal.tsx`.

const std = @import("std");
const dsl = @import("dsl");
const components = @import("components");

pub const Entry = struct { label: []const u8, text: []const u8 };

/// Queen's `COMMANDS`.
pub const COMMANDS = [_]Entry{
    .{ .label = "/activity", .text = "recent Bee activity across conversations, summaries, notes, todos, insights" },
    .{ .label = "/today [--context]", .text = "today's brief (calendar + emails); --context for wearable context" },
    .{ .label = "/now", .text = "recent conversations with utterances" },
    .{ .label = "/changed", .text = "recently changed entities" },
    .{ .label = "/conversations", .text = "list developer conversations" },
    .{ .label = "/daily", .text = "list daily summaries" },
    .{ .label = "/facts", .text = "list developer facts" },
    .{ .label = "/insights", .text = "list Bee insights" },
    .{ .label = "/journals", .text = "list developer journals" },
    .{ .label = "/locations [--current]", .text = "location clusters, or the current location with --current" },
    .{ .label = "/me", .text = "fetch the developer profile" },
    .{ .label = "/search <q> [--limit N]", .text = "search Bee conversations" },
    .{ .label = "/refresh", .text = "re-fetch Bee data and rebuild the analytics dashboard" },
    .{ .label = "/factors", .text = "ask the local model to read the factor loadings" },
    .{ .label = "/status", .text = "auth + connection status" },
    .{ .label = "/login [--qr | --token <t>]", .text = "connect the Bee app" },
    .{ .label = "/logout", .text = "clear stored credentials" },
    .{ .label = "/theme", .text = "open the theme switcher" },
    .{ .label = "/help", .text = "this command reference" },
    .{ .label = "/commands", .text = "alias of /help" },
    .{ .label = "/quit", .text = "exit" },
};

const KEYS = [_]Entry{
    .{ .label = "ctrl+d", .text = "theme switcher" },
    .{ .label = "ctrl+t", .text = "actions/chat" },
    .{ .label = "ctrl+p", .text = "switch analytics page" },
    .{ .label = "ctrl+e", .text = "toggle simulated days" },
    .{ .label = "ctrl+r", .text = "refresh Bee data" },
    .{ .label = "mouse drag", .text = "select text · auto-copies" },
    .{ .label = "enter", .text = "send message" },
    .{ .label = "esc", .text = "clear input / cancel / close" },
    .{ .label = "ctrl+c", .text = "quit" },
};

pub const Options = struct {
    cols: usize,
    rows: usize,
    background: dsl.Color,
    focus_ring: dsl.Color,
    primary: dsl.Color,
    accent: dsl.Color,
    foreground: dsl.Color,
    muted: dsl.Color,
};

fn section(g: *dsl.Ui, parent: dsl.Node, index: u32, title: []const u8, o: Options) !void {
    const box = try g.node(.box, parent, index);
    try g.setMargin(box, .top, 1);
    const t = try g.node(.text, box, 0);
    try g.setFgAttrText(t, title, o.primary, dsl.Attr.bold);
}

fn row(g: *dsl.Ui, parent: dsl.Node, index: u32, e: Entry, o: Options) !void {
    const box = try g.node(.box, parent, index);
    try g.setFlexDirection(box, .row);
    try g.setGap(box, .all, 1);
    try g.setFlexShrink(box, 0);
    const lbl = try g.node(.box, box, 0);
    try g.setWidth(lbl, dsl.Dim.cells(24));
    try g.setFgText(try g.node(.text, lbl, 0), e.label, o.accent);
    try g.setFgText(try g.node(.text, box, 1), e.text, o.muted);
}

pub fn build(g: *dsl.Ui, parent: dsl.Node, index: u32, arena: std.mem.Allocator, o: Options) !void {
    const m = try components.modal.build(g, parent, index, arena, .{
        .title = "help",
        .width = 68,
        .height = 24,
        .cols = o.cols,
        .rows = o.rows,
        .background = o.background,
        .focus_ring = o.focus_ring,
        .primary = o.primary,
    });
    const body = m.panel;
    var c: u32 = 1;
    const intro = try g.node(.text, body, c);
    c += 1;
    try g.setFgText(intro, "queen — a single-file chat binary: local GGUF inference via the embedded elthur dylib.", o.foreground);

    try section(g, body, c, "commands", o);
    c += 1;
    for (COMMANDS) |e| {
        try row(g, body, c, e, o);
        c += 1;
    }
    try section(g, body, c, "keys", o);
    c += 1;
    for (KEYS) |e| {
        try row(g, body, c, e, o);
        c += 1;
    }
}
