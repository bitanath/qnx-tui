//! The `--tui` interaction harness.
//!
//! This is not a chat: it exists to exercise what a real TUI needs on QNX — shortcut keys, a
//! selection, live updates, and **clicks**. Everything on screen is hardcoded except the state
//! this file owns (selected section, current theme, refresh counter, last event).
//!
//! Clicks are hit-tested against the *engine's* computed layout (`sceneGetLayout`), not against
//! guessed coordinates, so a click selects exactly what it covers.
//!
//!   ↑ ↓ j k    move the selection          1..6   jump to a section
//!   t / T      next / previous theme       r      refresh
//!   q Esc ^C   quit
//!   click       a section row, or a chip in the bottom bar

const std = @import("std");
const dsl = @import("dsl");
const views = @import("views");
const theme = @import("theme");
const scene_mod = @import("scene");
const terminal = @import("terminal");

const amber = dsl.rgb(0xfa, 0xb2, 0x83, 0xff);
const grey = dsl.rgb(0x80, 0x80, 0x80, 0xff);
const ink = dsl.rgb(0xee, 0xee, 0xee, 0xff);
const green = dsl.rgb(0x7f, 0xd8, 0x8f, 0xff);
const bg = dsl.rgb(0x0a, 0x0a, 0x0a, 0xff);

const Section = struct {
    name: []const u8,
    body: []const u8,
};

const SECTIONS = [_]Section{
    .{ .name = "Today", .body = "08:10  standup\n09:30  review the QNX port\n14:00  bench LFM3 vs Qwen" },
    .{ .name = "Activity", .body = "3 conversations, 12 facts, 2 todos\nlast: 4 minutes ago" },
    .{ .name = "Search", .body = "type to search Bee conversations\n↑↓ to walk the hits" },
    .{ .name = "Facts", .body = "42 facts\nmost recent: \"runs on QNX aarch64le\"" },
    .{ .name = "Insights", .body = "weekly: decode is the bottleneck\nprefill is ~3x faster than decode" },
    .{ .name = "Settings", .body = "model: chosen at build time\nthink: off   context: 4096" },
};

/// The theme cycle comes straight from the registry, so this doubles as a themes check.
fn themeAt(index: usize) theme.Theme {
    return theme.themes[index % theme.themes.len];
}

const State = struct {
    gpa: std.mem.Allocator,
    arena: std.mem.Allocator,
    sc: *scene_mod.Scene,
    v: *views.tui.Views,
    term: *terminal.Terminal,

    section: usize = 0,
    theme_index: usize = 0,
    refreshes: usize = 0,
};

pub fn run(gpa: std.mem.Allocator, io: std.Io, size: terminal.Size, status: []const u8) !void {
    // Keys come from the terminal; when stdin carries data (a pipe/command) that is not a tty,
    // read them from the controlling terminal instead.
    const key_fd: c_int = if (terminal.isTty(0)) 0 else (terminal.openTty() orelse 0);
    var term = try terminal.Terminal.enter(key_fd);
    defer term.leave();

    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var sc = try scene_mod.open(gpa, io, size);
    defer sc.deinit();

    const root = try scene_mod.root(&sc.g);
    var v = views.tui.Views{};
    _ = try views.tui.build(&sc.g, root, 0, arena, .{
        .status = status,
        .pane_title = SECTIONS[0].name,
        .body = SECTIONS[0].body,
        .theme = themeAt(0).name,
    }, &v);

    var st = State{ .gpa = gpa, .arena = arena, .sc = &sc, .v = &v, .term = &term };

    // One frame before anything else: the first paint is also what solves the layout that
    // clicks are hit-tested against.
    sync(&st, "ready — try ↑↓, 1-6, t, r, q, or click");
    frame(&st);

    while (true) {
        const key = (try readMaybe(&st)) orelse break;
        if (!handleKey(&st, key)) return;
        frame(&st);
    }
}

/// Reads one key, refreshing nothing: the loop repaints after each event.
fn readMaybe(st: *State) !?terminal.Key {
    while (true) {
        if (st.term.readKey()) |key| return key;
        if (st.term.pollKey(250)) continue;
        return null;
    }
}

fn handleKey(st: *State, key: terminal.Key) bool {
    switch (key) {
        .up => moveSelection(st, -1),
        .down => moveSelection(st, 1),
        .char => |c| switch (c) {
            'j' => moveSelection(st, 1),
            'k' => moveSelection(st, -1),
            '1'...'6' => select(st, c - '1'),
            't' => cycleTheme(st, 1),
            'T' => cycleTheme(st, -1),
            'r' => {
                st.refreshes += 1;
                log(st, std.fmt.allocPrint(st.arena, "key r → refresh #{d}", .{st.refreshes}) catch "key r → refresh");
            },
            'q' => return false,
            else => log(st, std.fmt.allocPrint(st.arena, "key {c} (unbound)", .{c}) catch "key"),
        },
        .enter, .tab, .left, .right => log(st, "key (unbound)"),
        .backspace => log(st, "key backspace (unbound)"),
        .mouse => |m| handleMouse(st, m),
        .esc, .ctrl_c => return false,
    }
    return true;
}

/// Mouse events carry SGR coordinates, which are **1-based**, while the engine's layout rects are
/// **0-based** — hence the -1. (Verified against a rendered frame: the row drawn at terminal
/// row 12 has `screenY == 11`.)
fn handleMouse(st: *State, m: terminal.Mouse) void {
    if (!m.press or m.wheel) return;
    const x: f32 = @floatFromInt(m.x -| 1);
    const y: f32 = @floatFromInt(m.y -| 1);

    if (hit(st, st.v.sec_today, x, y, 0) or hit(st, st.v.sec_activity, x, y, 1) or
        hit(st, st.v.sec_search, x, y, 2) or hit(st, st.v.sec_facts, x, y, 3) or
        hit(st, st.v.sec_insights, x, y, 4) or hit(st, st.v.sec_settings, x, y, 5))
    {
        return; // select() logged it
    }
    if (hit(st, st.v.chip_theme, x, y, 0)) {
        cycleTheme(st, 1);
        log(st, "click [t] theme");
        return;
    }
    if (hit(st, st.v.chip_refresh, x, y, 0)) {
        st.refreshes += 1;
        log(st, std.fmt.allocPrint(st.arena, "click [r] refresh #{d}", .{st.refreshes}) catch "click refresh");
        return;
    }
    if (hit(st, st.v.chip_quit, x, y, 0)) {
        st.term.leave();
        std.process.exit(0);
    }
    log(st, std.fmt.allocPrint(st.arena, "click {d},{d} → nothing", .{ m.x, m.y }) catch "click");
}

/// `slot` >= 0 means a sidebar row: the click selects that section.
fn hit(st: *State, node_opt: ?dsl.Node, x: f32, y: f32, slot: i32) bool {
    const node = node_opt orelse return false;
    const rect = st.sc.g.rect(node) catch return false;
    const inside = x >= rect.screenX and x < rect.screenX + @as(f64, rect.width) and
        y >= rect.screenY and y < rect.screenY + @as(f64, rect.height);
    if (!inside) return false;
    if (slot >= 0) select(st, @intCast(slot));
    return true;
}

fn select(st: *State, index: usize) void {
    st.section = @min(index, SECTIONS.len - 1);
    log(st, std.fmt.allocPrint(st.arena, "select → {s}", .{SECTIONS[st.section].name}) catch "select");
}

fn moveSelection(st: *State, delta: i32) void {
    const last: i32 = @intCast(SECTIONS.len - 1);
    const next = std.math.clamp(@as(i32, @intCast(st.section)) + delta, 0, last);
    st.section = @intCast(next);
    log(st, std.fmt.allocPrint(st.arena, "key {s} → {s}", .{
        if (delta < 0) "↑" else "↓", SECTIONS[st.section].name,
    }) catch "move");
}

fn cycleTheme(st: *State, delta: i32) void {
    const n: i32 = @intCast(theme.themes.len);
    st.theme_index = @intCast(@mod(@as(i32, @intCast(st.theme_index)) + delta, n));
    log(st, std.fmt.allocPrint(st.arena, "theme → {s}", .{themeAt(st.theme_index).name}) catch "theme");
}

fn log(st: *State, text: []const u8) void {
    if (st.v.event) |node| st.sc.g.setFgText(node, std.fmt.allocPrint(st.arena, "last: {s}", .{text}) catch text, green) catch {};
    sync(st, text);
}

/// Push the state into the scene: selection styling, pane body, theme name + swatches.
fn sync(st: *State, event: []const u8) void {
    _ = event;
    for (SECTIONS, 0..) |sec, i| {
        const node = switch (i) {
            0 => st.v.sec_today,
            1 => st.v.sec_activity,
            2 => st.v.sec_search,
            3 => st.v.sec_facts,
            4 => st.v.sec_insights,
            else => st.v.sec_settings,
        } orelse continue;
        const selected = i == st.section;
        st.sc.g.setFgText(node, std.fmt.allocPrint(st.arena, "{s} {s}", .{
            if (selected) "▸" else "·", sec.name,
        }) catch sec.name, if (selected) amber else grey) catch {};
    }
    if (st.v.pane_title) |node| st.sc.g.setFgText(node, SECTIONS[st.section].name, amber) catch {};
    if (st.v.body) |node| st.sc.g.setFgText(node, SECTIONS[st.section].body, ink) catch {};

    const t = themeAt(st.theme_index);
    if (st.v.theme) |node| st.sc.g.setFgText(node, std.fmt.allocPrint(st.arena, "theme: {s}  #{d}", .{
        t.name, st.theme_index,
    }) catch t.name, grey) catch {};
    if (st.v.swatch) |node| setSwatches(st, node, t);
}

/// Four blocks coloured from the theme's palette — proof the registry is real, and that styled
/// runs work.
fn setSwatches(st: *State, node: dsl.Node, t: theme.Theme) void {
    const bytes = "███ ███ ███ ███";
    const chunks = [_]dsl.StyledTextChunk{
        .{ .byte_count = 3, .foreground = dsl.rgb(t.colors.primary.r, t.colors.primary.g, t.colors.primary.b, 255) },
        .{ .byte_count = 1, .foreground = grey },
        .{ .byte_count = 3, .foreground = dsl.rgb(t.colors.accent.r, t.colors.accent.g, t.colors.accent.b, 255) },
        .{ .byte_count = 1, .foreground = grey },
        .{ .byte_count = 3, .foreground = dsl.rgb(t.colors.success.r, t.colors.success.g, t.colors.success.b, 255) },
        .{ .byte_count = 1, .foreground = grey },
        .{ .byte_count = 3, .foreground = dsl.rgb(t.colors.warning.r, t.colors.warning.g, t.colors.warning.b, 255) },
    };
    st.sc.g.setStyledText(node, bytes, &chunks) catch {};
}

fn frame(st: *State) void {
    const bytes = scene_mod.renderFrame(st.sc, st.arena, bg);
    if (bytes.len != 0) st.term.write(bytes);
}
