// TODO: Thin FFI wrapper over the system `libslog2parse` (linked with `-lslog2parse`). This is the *only* file that knows the slog2 wire format. `libslog2parse` does the heavy lifting
const std = @import("std");

pub const PARSE_FLAGS_DYNAMIC: u32 = 0x00000001; // live streaming
pub const PARSE_FLAGS_CURRENT: u32 = 0x00000002; // start live from now

pub const SETTINGS_NOTIFY_POLL_INTERVAL: u32 = 2;

//MARK: - Mirror of `slog2_packet_info_t` from <slog2_parse.h> from the pure C.
pub const PacketInfo = extern struct {
    size: u32,
    sequence_number: u16,
    data_size: u16,
    timestamp: u64,
    data_type: c_int,
    thread_id: u16,
    code: u16,
    severity: u8,
    file_name: [2 * 64]u8,
    buffer_name: [64]u8,
    owner_pid: u32,
    flags: u32,
    register_flags: u32,
};

pub const LogInfo = extern struct {
    size: u32,
    num_buffers: u32,
    owner_pid: u32,
    buffer_set_name: ?[*:0]const u8,
    verbosity_level: u8,
};

pub const BufferInfo = extern struct {
    size: u32,
    buffer_size: u32,
    buffer_name: ?[*:0]const u8,
};

const Callback = *const fn (*PacketInfo, ?*anyopaque, ?*anyopaque) callconv(.c) c_int;

extern "c" fn slog2_parse_all(
    flags: u32,
    directory_path: ?[*:0]const u8,
    match_list: ?[*:0]const u8,
    packet_info: *PacketInfo,
    callback: Callback,
    param: ?*anyopaque,
) c_int;

extern "c" fn slog2_parse_settings(setting: u32, ...) c_int;

pub const Record = struct {
    severity: u8,
    timestamp: u64,
    pid: u32,
    buffer: []const u8,
    payload: []const u8,
};

pub fn severityName(s: u8) []const u8 {
    return switch (s) {
        0 => "SHUTDOWN",
        1 => "CRITICAL",
        2 => "ERROR",
        3 => "WARNING",
        4 => "NOTICE",
        5 => "INFO",
        6 => "DEBUG1",
        7 => "DEBUG2",
        else => "?",
    };
}

const Collector = struct {
    arena: std.mem.Allocator,
    records: std.ArrayList(Record) = .empty,
    max: usize,
    failed: bool = false,
};

fn collect(info: *PacketInfo, payload: ?*anyopaque, param: ?*anyopaque) callconv(.c) c_int {
    const c: *Collector = @ptrCast(@alignCast(param.?));
    //HACK The payload pointer is only valid for the duration of this callback
    const bytes: [*]const u8 = @ptrCast(payload.?);
    const buffer = c.arena.dupe(u8, std.mem.sliceTo(&info.buffer_name, 0)) catch {
        c.failed = true;
        return 1;
    };
    const body = c.arena.dupe(u8, bytes[0..info.data_size]) catch {
        c.failed = true;
        return 1;
    };
    c.records.append(c.arena, .{
        .severity = info.severity,
        .timestamp = info.timestamp,
        .pid = info.owner_pid,
        .buffer = buffer,
        .payload = body,
    }) catch {
        c.failed = true;
        return 1;
    };
    return if (c.records.items.len >= c.max) 1 else 0; // non-zero stops parsing
}

pub fn parseAll(arena: std.mem.Allocator, match: ?[]const u8, max: usize) ![]Record {
    return parseWithFlags(arena, 0, match, max);
}

//TODO Live-stream the slog2 buffers, stopping after `max` records.
pub fn live(arena: std.mem.Allocator, match: ?[]const u8, max: usize) ![]Record {
    return parseWithFlags(arena, PARSE_FLAGS_DYNAMIC, match, max);
}

fn parseWithFlags(arena: std.mem.Allocator, flags: u32, match: ?[]const u8, max: usize) ![]Record {
    var collector = Collector{ .arena = arena, .max = max };
    var packet: PacketInfo = std.mem.zeroes(PacketInfo);
    packet.size = @sizeOf(PacketInfo);

    const match_z = if (match) |m| try arena.dupeSentinel(u8, m, 0) else null;
    const rc = slog2_parse_all(
        flags,
        null,
        if (match_z) |z| z.ptr else null,
        &packet,
        collect,
        &collector,
    );
    if (collector.failed) return error.Slog2Parse;
    if (rc != 0 and collector.records.items.len == 0) return error.Slog2Parse;
    return collector.records.items;
}

//TODO Best-effort: ask the parser to poll less aggressively during live streams.
pub fn setPollInterval(ms: c_uint) void {
    _ = slog2_parse_settings(SETTINGS_NOTIFY_POLL_INTERVAL, ms);
}
