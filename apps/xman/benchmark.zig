//! benchmark.zig — GLiDE-2B decision harness.
//!
//! Two things in one run:
//!   1. per-pass timing for the prompt shapes the cascade uses (noul / choice),
//!   2. the full 4-stage cascade over a set of questions (with diagnostics).
//!
const std = @import("std");
const a = @import("agents");
const cascade = @import("cascade.zig");

const Handle = @typeInfo(@TypeOf(a.model_decision)).@"fn".param_types[0].?;

extern "c" fn open(path: [*:0]const u8, flags: c_int, ...) c_int;
extern "c" fn read(fd: c_int, buf: [*]u8, n: usize) isize;
extern "c" fn close(fd: c_int) c_int;
extern "c" fn clock_gettime(clk: c_int, ts: *Timespec) c_int;

const Timespec = extern struct { sec: c_long, nsec: c_long };
const CLOCK_MONOTONIC: c_int = 6; // macOS

fn nowNs() u64 {
    var ts: Timespec = undefined;
    _ = clock_gettime(CLOCK_MONOTONIC, &ts);
    return @as(u64, @intCast(ts.sec)) * 1_000_000_000 + @as(u64, @intCast(ts.nsec));
}

fn readAll(alloc: std.mem.Allocator, path: []const u8) ![]u8 {
    const z = try alloc.dupeSentinel(u8, path, 0);
    const fd = open(z.ptr, 0);
    if (fd < 0) return error.OpenFailed;
    defer _ = close(fd);
    const buf = try alloc.alloc(u8, 2 << 30);
    var total: usize = 0;
    while (total < buf.len) {
        const want = @min(buf.len - total, 64 << 20);
        const n = read(fd, buf.ptr + total, want);
        if (n <= 0) break;
        total += @intCast(n);
    }
    return buf[0..total];
}

// --- synthetic prompts for the timing half ---------------------------------

fn buildChoice(al: std.mem.Allocator, state: []const u8, n: usize, desc_len: usize) ![:0]u8 {
    var b: std.ArrayList(u8) = .empty;
    try b.appendSlice(al, "{\"state\":\"");
    try b.appendSlice(al, state);
    try b.appendSlice(al, "\",\"questions\":{\"q\":{\"type\":\"choice\",\"instructions\":\"Which QNX utility should handle this request?\",\"criteria\":{");
    for (0..n) |i| {
        if (i != 0) try b.append(al, ',');
        try b.appendSlice(al, try std.fmt.allocPrint(al, "\"opt{d}\":\"", .{i}));
        var k: usize = 0;
        while (k < desc_len) : (k += 1) try b.append(al, 'x');
        try b.appendSlice(al, "\"");
    }
    try b.appendSlice(al, "}}}}");
    return al.dupeSentinel(u8, b.items, 0);
}

fn buildNoul(al: std.mem.Allocator, state: []const u8) ![:0]u8 {
    var b: std.ArrayList(u8) = .empty;
    try b.appendSlice(al, "{\"state\":\"");
    try b.appendSlice(al, state);
    try b.appendSlice(al, "\",\"questions\":{\"q\":{\"type\":\"noul\",\"instructions\":\"Does the user want to run a command?\",\"criteria\":{\"true\":\"Run a command to accomplish the task\",\"false\":\"Only explain a utility or show its help\"}}}}");
    return al.dupeSentinel(u8, b.items, 0);
}

fn timePass(m: Handle, req: [*:0]const u8, label: []const u8, reps: usize) void {
    var probs: [64]f32 = undefined;
    const rc = a.model_decision(m, req, &probs, probs.len); // warm
    const t0 = nowNs();
    for (0..reps) |_| _ = a.model_decision(m, req, &probs, probs.len);
    const ns = nowNs() - t0;
    std.debug.print("  {s:22} rc={d} {d} reps  {d:.1} ms/pass\n", .{ label, rc, reps, @as(f64, @floatFromInt(ns)) / 1e6 / @as(f64, @floatFromInt(reps)) });
}

const bench_state = "list all dirs including hidden ones in a list format";

// --- the cascade half -------------------------------------------------------

const questions = [_][]const u8{
    "adjust ability permissions",
    "set the ACL for a file",
    "extract files from an ar archive",
    "list all dirs including hidden ones in a list format",
    "kill a hung process",
    "show the latest system log entries",
    "what does ar do?",
};

pub fn main() !void {
    const gpa = std.heap.page_allocator;
    const gguf = try readAll(gpa, @import("root_gguf").path);
    const db = try readAll(gpa, @import("root_db").path);

    a.model_set_data(gguf.ptr, gguf.len);
    const m = a.model_create("");
    if (m == null) {
        std.debug.print("model_create FAILED\n", .{});
        return;
    }
    a.model_set_threads(m, 0);
    const mm: Handle = m.?;
    std.debug.print("model={s} is_decision={} gguf={d} db={d}\n", .{
        a.model_name(m)[0..a.model_name_len(m)], a.model_is_decision(m), gguf.len, db.len,
    });

    var arena_state = std.heap.ArenaAllocator.init(gpa);
    const ar = arena_state.allocator();

    // 1) per-pass timing
    std.debug.print("\n== per-pass timing ==\n", .{});
    const noul = try buildNoul(ar, bench_state);
    timePass(mm, noul.ptr, "noul (~110 tok)", 5);
    const c5 = try buildChoice(ar, bench_state, 5, 96);
    timePass(mm, c5.ptr, "choice 5 opt", 5);
    const c24 = try buildChoice(ar, bench_state, 24, 96);
    timePass(mm, c24.ptr, "choice 24 opt", 5);
    const c30 = try buildChoice(ar, bench_state, 30, 96);
    timePass(mm, c30.ptr, "choice 30 opt", 3);

    // 2) full cascade
    std.debug.print("\n== cascade ==\n", .{});
    for (questions) |q| {
        _ = arena_state.reset(.retain_capacity);
        var buf: std.ArrayList(u8) = .empty;
        std.debug.print("Q: {s}\n", .{q});
        _ = cascade.ask(mm, db, q, true, &buf, ar) catch |err| {
            std.debug.print("  ERR {s}\n\n", .{@errorName(err)});
            continue;
        };
        std.debug.print("{s}\n", .{buf.items});
    }
}
