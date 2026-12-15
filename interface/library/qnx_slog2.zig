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

//MARK: - writer (slog2_register + slog2c); link with -lslog2
// The read side above uses libslog2parse; this side uses libslog2. Both are
// thin FFI over the system slog2 API (<sys/slog2.h>).

pub const Buffer = ?*anyopaque; // slog2_buffer_t

pub const Severity = struct {
    pub const shutdown: u8 = 0;
    pub const critical: u8 = 1;
    pub const err: u8 = 2;
    pub const warning: u8 = 3;
    pub const notice: u8 = 4;
    pub const info: u8 = 5;
    pub const debug1: u8 = 6;
    pub const debug2: u8 = 7;
};

const BufferConfig = extern struct {
    buffer_name: ?[*:0]const u8,
    num_pages: c_int,
};

const SLOG2_MAX_BUFFERS = 4;

const BufferSetConfig = extern struct {
    num_buffers: c_int,
    buffer_set_name: ?[*:0]const u8,
    verbosity_level: u8,
    buffer_config: [SLOG2_MAX_BUFFERS]BufferConfig,
    max_retries: u32,
};

extern "c" fn slog2_register(config: *const BufferSetConfig, handles: [*]Buffer, flags: u32) c_int;
extern "c" fn slog2c(buffer: Buffer, code: u16, severity: u8, data: [*:0]const u8) c_int;
extern "c" fn slog2_set_default_buffer(buffer: Buffer) Buffer;

pub const Logger = struct {
    buffer: Buffer = null,
    registered: bool = false,

    /// Register a slog2 buffer set named `name` and make it the default.
    pub fn register(self: *Logger, name: [*:0]const u8, pages: c_int) bool {
        return self.registerVerbose(name, pages, Severity.debug2);
    }

    /// Register a slog2 buffer set that only stores records whose severity is at
    /// most `verbosity` (0 = shutdown, 4 = notice, 7 = debug2). Pass a low value
    /// (for example `Severity.notice`) to keep a set alert-focused instead of
    /// storing every diagnostic.
    pub fn registerVerbose(self: *Logger, name: [*:0]const u8, pages: c_int, verbosity: u8) bool {
        var cfg = std.mem.zeroes(BufferSetConfig);
        cfg.num_buffers = 1;
        cfg.buffer_set_name = name;
        cfg.verbosity_level = verbosity;
        cfg.buffer_config[0] = .{ .buffer_name = name, .num_pages = pages };
        cfg.max_retries = 0;
        var handles: [SLOG2_MAX_BUFFERS]Buffer = .{ null, null, null, null };
        if (slog2_register(&cfg, &handles, 0) != 0) return false;
        self.buffer = handles[0];
        _ = slog2_set_default_buffer(self.buffer);
        self.registered = true;
        return true;
    }

    /// printf-style log via a stack buffer + slog2c (avoids varargs FFI).
    /// No-op until register() succeeds, so callers can log unconditionally.
    pub fn log(self: *Logger, severity: u8, comptime fmt: []const u8, args: anytype) void {
        self.logCode(0, severity, fmt, args);
    }

    /// Like `log`, but tags the record with an event `code` so `slog2info -e`
    /// can select it (for example only the alert records).
    pub fn logCode(self: *Logger, code: u16, severity: u8, comptime fmt: []const u8, args: anytype) void {
        if (!self.registered) return;
        var buf: [512]u8 = undefined;
        const msg = std.fmt.bufPrint(buf[0 .. buf.len - 1], fmt, args) catch return;
        buf[msg.len] = 0;
        _ = slog2c(self.buffer, code, severity, @ptrCast(&buf));
    }
};
