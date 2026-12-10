//! session.zig — the shared interactive-session layer for TUI screens.
//!
//! The single home for terminal input + hit-testing + frame rendering, so any
//! screen (the xman shell, the pager, a future panel) drives input the same way:
//!
//!     var s = try Session.open(gpa, io, size);
//!     defer s.deinit();
//!     const root = try s.root();
//!     ... build the view with s.ui() ...
//!     try session.loop(Ctx, &s, &ctx, bg);   // Ctx.handleKey(s, key) -> bool
//!
//! Redraws on every event. No app-specific view lives here.
const std = @import("std");
const dsl = @import("dsl");
const scene_mod = @import("scene");
const terminal = @import("terminal");

/// True if the terminal cell (x, y) — mouse coords, 1-based — is inside `node`.
pub fn hit(ui: *dsl.Ui, node: ?dsl.Node, x: f32, y: f32) bool {
    const n = node orelse return false;
    const rect = ui.rect(n) catch return false;
    return x >= rect.screenX and x < rect.screenX + @as(f64, rect.width) and
        y >= rect.screenY and y < rect.screenY + @as(f64, rect.height);
}

pub const Session = struct {
    gpa: std.mem.Allocator,
    sc: scene_mod.Scene,
    term: terminal.Terminal,
    arena: std.heap.ArenaAllocator,

    pub fn open(gpa: std.mem.Allocator, io: std.Io, size: terminal.Size) !Session {
        const key_fd: c_int = if (terminal.isTty(0)) 0 else (terminal.openTty() orelse 0);
        var term = try terminal.Terminal.enter(key_fd);
        errdefer term.leave();
        const sc = try scene_mod.open(gpa, io, size);
        errdefer sc.deinit();
        return .{ .gpa = gpa, .sc = sc, .term = term, .arena = std.heap.ArenaAllocator.init(gpa) };
    }

    pub fn deinit(self: *Session) void {
        self.arena.deinit();
        self.sc.deinit();
        self.term.leave();
    }

    pub fn ui(self: *Session) *dsl.Ui {
        return &self.sc.g;
    }

    pub fn root(self: *Session) !dsl.Node {
        return scene_mod.root(&self.sc.g);
    }

    /// Per-frame scratch allocator (reset on every `frame`).
    pub fn scratch(self: *Session) std.mem.Allocator {
        return self.arena.allocator();
    }

    pub fn readKey(self: *Session) ?terminal.Key {
        return self.term.readKey();
    }

    pub fn frame(self: *Session, bg: dsl.Color) void {
        _ = self.arena.reset(.retain_capacity);
        const bytes = scene_mod.renderFrame(&self.sc, self.arena.allocator(), bg);
        if (bytes.len != 0) self.term.write(bytes);
    }
};

/// Redraw-on-event loop: draw once, then read a key/mouse event, dispatch it, redraw.
/// `ctx.handleKey(s, key)` returns false to stop.
pub fn loop(comptime Ctx: type, s: *Session, ctx: *Ctx, bg: dsl.Color) !void {
    s.frame(bg);
    while (true) {
        const key = s.readKey() orelse break;
        if (!ctx.handleKey(s, key)) return;
        s.frame(bg);
    }
}
