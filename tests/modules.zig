//! QNX-only test binary for the dependency-free modules (`theme`, `card_spec`).
//!
//! No OpenTUI and no `std.testing`: the stock test runner needs `std.debug.print`, which
//! pulls `std.Io` (unimplemented on `other`). This is a plain program — manual asserts,
//! results via raw write(2), nonzero exit on failure — built and run by `scripts/build.sh` (see README).
//!
//!   ./modules_aarch64le  →  "ok: …" lines, then "ALL OK", exit 0
//!                            or "FAIL: …", exit 1

const std = @import("std");
const theme = @import("theme");
const card_spec = @import("card_spec");
const stream = @import("stream_status");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

extern "c" fn _exit(code: c_int) noreturn;

fn say(msg: []const u8) void {
    _ = std.c.write(1, msg.ptr, msg.len);
}

fn fail(what: []const u8) noreturn {
    say("FAIL: ");
    say(what);
    say("\n");
    _exit(1);
}

fn ok(what: []const u8) void {
    say("ok: ");
    say(what);
    say("\n");
}

fn expectEq(comptime T: type, a: T, b: T, what: []const u8) void {
    if (!std.meta.eql(a, b)) fail(what);
}

fn expectStr(a: []const u8, b: []const u8, what: []const u8) void {
    if (!std.mem.eql(u8, a, b)) fail(what);
}

var scratch: [8192]u8 = undefined;
var scratch2: [8192]u8 = undefined;

fn checks() void {
    // ---- theme ------------------------------------------------------------
    const t = theme.default;
    expectStr(t.name, "default", "theme.name");
    expectEq(theme.BorderStyle, t.border.style, theme.BorderStyle.rounded, "theme.border.style");
    expectEq(u8, t.colors.primary.r, 0xfa, "theme.primary.r");
    expectEq(u8, t.colors.primary.g, 0xb2, "theme.primary.g");
    expectEq(u8, t.colors.primary.b, 0x83, "theme.primary.b");
    expectEq(theme.Rgb, t.colors.background, theme.hex("#0a0a0a"), "theme.colors.background");
    expectEq(theme.Rgb, t.colors.foreground, theme.hex("#eeeeee"), "theme.colors.foreground");
    expectEq(theme.Rgb, t.colors.success, theme.hex("#7fd88f"), "theme.colors.success");
    expectEq(theme.Rgb, t.border.color, theme.hex("#808080"), "theme.border.color");
    expectEq(usize, theme.Spacing.at(6), 6, "theme.spacing.at(6)");
    expectStr(t.typography.sm, "dim", "theme.typography.sm");
    ok("theme.default matches Queen's palette");

    // ---- theme registry (themes.ts) --------------------------------------
    expectEq(usize, theme.themes.len, 6, "theme.themes.len");
    expectStr(theme.themes[0].name, "default", "themes[0]");
    expectStr(theme.themes[1].name, "purple", "themes[1]");
    expectStr(theme.themes[2].name, "gruvbox", "themes[2]");
    expectStr(theme.themes[3].name, "nord", "themes[3]");
    expectStr(theme.themes[4].name, "catppuccin", "themes[4]");
    expectStr(theme.themes[5].name, "tokyo-night", "themes[5]");
    expectStr(theme.DEFAULT_THEME_NAME, "default", "DEFAULT_THEME_NAME");
    expectStr(theme.themeByName("tokyo-night").name, "tokyo-night", "themeByName hit");
    expectStr(theme.themeByName("nope").name, "default", "themeByName fallback");
    expectEq(theme.Rgb, theme.purple.colors.success, theme.hex("#10B981"), "purple.success");
    expectEq(theme.Rgb, theme.gruvbox.border.focus_color, theme.hex("#fabd2f"), "gruvbox.focusColor");
    expectEq(theme.Rgb, theme.nord.colors.primary, theme.hex("#88c0d0"), "nord.primary");
    expectEq(theme.Rgb, theme.catppuccin.colors.primary, theme.hex("#cba6f7"), "catppuccin.primary");
    expectEq(theme.Rgb, theme.tokyo_night.colors.primary, theme.hex("#7aa2f7"), "tokyo-night.primary");
    ok("theme registry (6 palettes) matches Queen");

    // ---- card_spec --------------------------------------------------------
    var fba = std.heap.FixedBufferAllocator.init(&scratch);
    const a = fba.allocator();

    const table = card_spec.Table{
        .columns = &.{ "stage", "tok/s" },
        .rows = &.{
            &.{ "prefill", "104" },
            &.{ "decode", "36" },
        },
    };
    const rendered = card_spec.formatTable(a, table) catch fail("formatTable OOM");
    expectStr(rendered,
        \\stage    tok/s
        \\-------  -----
        \\prefill  104
        \\decode   36
    , "card_spec.formatTable layout");
    ok("card_spec.formatTable layout");

    const meter = card_spec.bar(a, 0.5, 10) catch fail("bar OOM");
    expectStr(meter, "\u{2588}\u{2588}\u{2588}\u{2588}\u{2588}\u{2591}\u{2591}\u{2591}\u{2591}\u{2591}", "card_spec.bar");
    ok("card_spec.bar meter");

    // ---- stream_status (CLI spinner + one-line helpers) -------------------
    var fba2 = std.heap.FixedBufferAllocator.init(&scratch2);
    const a2 = fba2.allocator();

    const tail = stream.tailClip(a2, "hello world", 5) catch fail("tailClip");
    expectStr(tail, "\u{2026}orld", "tailClip narrow");
    const tail_wide = stream.tailClip(a2, "hi   there", 20) catch fail("tailClip wide");
    expectStr(tail_wide, "hi there", "tailClip wide collapses ws");
    const head = stream.headClip(a2, "hello world", 5) catch fail("headClip");
    expectStr(head, "hell\u{2026}", "headClip");
    const stripped = stream.stripThinking(a2, "a\x3cthink\x3ex\x3c/think\x3eb") catch fail("stripThinking");
    expectStr(stripped, "a b", "stripThinking");
    const reply = stream.finalReply(a2, "  \x3cthink\x3ehidden\x3c/think\x3ehello   world ") catch fail("finalReply");
    expectStr(reply, "hello world", "finalReply");
    expectStr(stream.lastThink("A\x3cthink\x3efoo\x3c/think\x3eB\x3cthink\x3ebar").?, "bar", "lastThink");
    ok("stream_status helpers (tailClip/headClip/stripThinking/finalReply)");
}

export fn main() c_int {
    checks();
    say("ALL OK\n");
    return 0;
}
