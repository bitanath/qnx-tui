//TODO Follow a file or stream, and accumulate its lines in a bounded ring, basically tail but for downstream consumption
const std = @import("std");

const FdSet = extern struct { bits: [8]i32 };
const TimeVal = extern struct { sec: i64, usec: i32 };

extern "c" fn select(nfds: c_int, rfds: ?*FdSet, wfds: ?*FdSet, efds: ?*FdSet, tv: ?*TimeVal) c_int;
extern "c" fn usleep(usec: c_uint) c_int;

pub const Follower = struct {
    fd: c_int,

    poll_us: u32 = 100_000, //MARK: - How long to wait per poll (microseconds).

    pub fn init(fd: c_int) Follower {
        return .{ .fd = fd };
    }

    fn readable(self: Follower) bool {
        if (self.fd < 0 or self.fd >= 256) return false;
        var rfds = FdSet{ .bits = .{ 0, 0, 0, 0, 0, 0, 0, 0 } };
        const word: usize = @intCast(@divTrunc(self.fd, 32));
        const bit: u5 = @intCast(@mod(self.fd, 32));
        rfds.bits[word] |= @as(i32, 1) << bit;
        var tv = TimeVal{ .sec = 0, .usec = @intCast(self.poll_us) };
        return select(self.fd + 1, &rfds, null, null, &tv) > 0;
    }

    pub fn follow(self: Follower, tmp: []u8, ctx: anytype, on: fn (@TypeOf(ctx), []const u8) bool, max_idle: usize) void {
        var idle: usize = 0;
        while (true) {
            if (self.readable()) {
                const n = std.c.read(self.fd, tmp.ptr, tmp.len);
                if (n > 0) {
                    idle = 0;
                    if (!on(ctx, tmp[0..@intCast(n)])) return;
                    continue;
                }
            }
            idle += 1; //MARK: - Follow `fd`, calling `on` for each chunk, until `on` returns false or `max_idle` consecutive polls pass with no new data (then returns).
            if (idle >= max_idle) return;
            _ = usleep(self.poll_us);
        }
    }
};

pub const LineRing = struct {
    arena: std.mem.Allocator,
    lines: std.ArrayList([]u8) = .empty,
    partial: std.ArrayList(u8) = .empty,
    max: usize,

    //TODO A bounded queue of complete lines, fed byte chunks. Keeps at most `max` lines dropping oldest first
    pub fn init(arena: std.mem.Allocator, max: usize) LineRing {
        return .{ .arena = arena, .max = max };
    }

    pub fn push(self: *LineRing, chunk: []const u8) !void {
        for (chunk) |c| {
            if (c == '\n') {
                try self.emit();
            } else if (c != '\r') {
                try self.partial.append(self.arena, c);
            }
        }
    }

    fn emit(self: *LineRing) !void {
        const line = try self.partial.toOwnedSlice(self.arena);
        self.partial = .empty;
        try self.lines.append(self.arena, line);
        while (self.lines.items.len > self.max) _ = self.lines.orderedRemove(0);
    }

    pub fn flush(self: *LineRing) !void {
        if (self.partial.items.len != 0) try self.emit(); //FIXME Flush a trailing partial line (no newline yet).
    }

    pub fn items(self: *const LineRing) []const []u8 {
        return self.lines.items;
    }
};
