//! `cli_status` — the CLI's one-line progress spinner, ported from Queen's
//! `createSpinner()` in `tui/index.tsx`.
//!
//! Queen writes this line to **stderr** (not the OpenTUI scene), so it is a pure ANSI
//! formatter: a frame glyph, an elapsed-seconds counter, a status label, and a
//! `tailClip`'d slice of the live "thinking" text. Dependency-free apart from
//! `stream_status`.

const std = @import("std");
const stream = @import("stream_status");

/// Queen's dots spinner frames (`components/spinner.tsx`).
pub const frames = [_][]const u8{ "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" };

pub fn frame(index: usize) []const u8 {
    return frames[index % frames.len];
}

/// The orchestrator's status phase, as passed to `spinner.setStatus`.
pub const Status = struct {
    phase: []const u8,
    agent: ?[]const u8 = null,
    family: ?[]const u8 = null,
    detail: ?[]const u8 = null,
};

/// `setStatus` → the label string; empty means "not started a phase". Caller owns it.
pub fn statusLabel(allocator: std.mem.Allocator, s: Status) ![]u8 {
    if (std.mem.eql(u8, s.phase, "ask")) return allocator.dupe(u8, "Ask");
    if (std.mem.eql(u8, s.phase, "orchestrator")) return allocator.dupe(u8, "Orchestrator");
    if (std.mem.eql(u8, s.phase, "select")) {
        return std.fmt.allocPrint(allocator, "{s} · {s}", .{ s.agent orelse "agent", s.family orelse "tools" });
    }
    if (std.mem.eql(u8, s.phase, "agent")) {
        if (s.family) |f| return std.fmt.allocPrint(allocator, "{s} · {s}", .{ s.agent orelse "agent", f });
        return allocator.dupe(u8, s.agent orelse "agent");
    }
    if (std.mem.eql(u8, s.phase, "approval")) {
        return std.fmt.allocPrint(allocator, "approval · {s}", .{s.detail orelse "tool"});
    }
    return allocator.dupe(u8, "");
}

pub const RenderOptions = struct {
    frame_index: usize,
    seconds: u64,
    /// From `statusLabel`; empty → the line shows "Thinking".
    status: []const u8 = "",
    revealing: []const u8,
    /// Terminal columns (Queen defaults to 80).
    columns: usize = 80,
};

/// The exact bytes Queen writes on each tick: `\r\x1b[2K` + a dim prefix + a grey
/// `· thinking` suffix. Caller owns the result.
pub fn render(allocator: std.mem.Allocator, options: RenderOptions) ![]u8 {
    const icon = frame(options.frame_index);
    const label = if (options.status.len > 0) options.status else "Thinking";

    // Queen budgets with JS string length (UTF-16 code units) of the prefix + trailing " · ".
    const prefix = try std.fmt.allocPrint(allocator, "{s} queen · {d}s · {s} · ", .{ icon, options.seconds, label });
    defer allocator.free(prefix);
    const plen = stream.utf16Len(prefix);
    const budget = if (options.columns > plen + 1) options.columns - plen - 1 else 0;

    var thought_buf: ?[]u8 = null;
    defer if (thought_buf) |b| allocator.free(b);
    const thought: []const u8 = if (budget > 1) blk: {
        thought_buf = try stream.tailClip(allocator, options.revealing, budget);
        break :blk thought_buf.?;
    } else "";

    if (thought.len > 0) {
        return std.fmt.allocPrint(allocator, "\r\x1b[2K\x1b[2m{s} queen · {d}s · {s}\x1b[0m\x1b[90m · {s}\x1b[0m", .{
            icon, options.seconds, label, thought,
        });
    }
    return std.fmt.allocPrint(allocator, "\r\x1b[2K\x1b[2m{s} queen · {d}s · {s}\x1b[0m", .{
        icon, options.seconds, label,
    });
}
