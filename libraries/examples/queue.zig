// queue.zig — a longer Zig sample for swatcat. Not meant to compile; it exists
// so the viewer has plenty of lines, types, keywords, comments and strings.
const std = @import("std");

pub const Kind = enum(u8) { low, normal, high };

pub const Item = struct {
    id: u64,
    kind: Kind = .normal,
    payload: []const u8,
};

pub const Stats = struct {
    pushed: usize = 0,
    popped: usize = 0,
    dropped: usize = 0,

    pub fn summary(self: Stats) []const u8 {
        return std.fmt.allocPrint(std.heap.page_allocator, "push={d} pop={d} drop={d}", .{
            self.pushed, self.popped, self.dropped,
        }) catch "?";
    }
};

pub const QueueError = error{ Empty, Full, OutOfMemory };

pub fn Queue(comptime T: type) type {
    return struct {
        const Self = @This();

        buffer: []T,
        head: usize = 0,
        tail: usize = 0,
        count: usize = 0,
        stats: Stats = .{},

        pub fn init(allocator: std.mem.Allocator, capacity: usize) !Self {
            return .{ .buffer = try allocator.alloc(T, capacity) };
        }

        pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
            allocator.free(self.buffer);
            self.* = undefined;
        }

        pub fn capacity(self: *const Self) usize {
            return self.buffer.len;
        }

        pub fn len(self: *const Self) usize {
            return self.count;
        }

        pub fn isEmpty(self: *const Self) bool {
            return self.count == 0;
        }

        pub fn isFull(self: *const Self) bool {
            return self.count == self.buffer.len;
        }

        pub fn push(self: *Self, value: T) QueueError!void {
            if (self.isFull()) {
                self.stats.dropped += 1;
                return error.Full;
            }
            self.buffer[self.tail] = value;
            self.tail = (self.tail + 1) % self.buffer.len;
            self.count += 1;
            self.stats.pushed += 1;
        }

        pub fn pop(self: *Self) QueueError!T {
            if (self.isEmpty()) return error.Empty;
            const value = self.buffer[self.head];
            self.head = (self.head + 1) % self.buffer.len;
            self.count -= 1;
            self.stats.popped += 1;
            return value;
        }

        pub fn peek(self: *const Self) QueueError!T {
            if (self.isEmpty()) return error.Empty;
            return self.buffer[self.head];
        }
    };
}

pub fn drain(self: anytype) usize {
    var n: usize = 0;
    while (true) {
        _ = self.pop() catch |err| switch (err) {
            error.Empty => break,
            else => return n,
        };
        n += 1;
    }
    return n;
}

test "queue push/pop keeps fifo order" {
    var q = try Queue(u32).init(std.testing.allocator, 4);
    defer q.deinit(std.testing.allocator);

    try q.push(1);
    try q.push(2);
    try q.push(3);
    try std.testing.expectEqual(@as(usize, 3), q.len());
    try std.testing.expectEqual(@as(u32, 1), try q.pop());
    try std.testing.expectEqual(@as(u32, 2), try q.pop());
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var q = try Queue(Item).init(allocator, 16);
    defer q.deinit(allocator);

    const kinds = [_]Kind{ .low, .normal, .high };
    var i: u64 = 0;
    while (i < 32) : (i += 1) {
        const item = Item{ .id = i, .kind = kinds[i % kinds.len], .payload = "row" };
        q.push(item) catch |err| {
            std.debug.print("push {d} failed: {s}\n", .{ i, @errorName(err) });
        };
    }

    while (q.pop()) |item| {
        if (item.kind == .high) {
            std.debug.print("! {d} {s}\n", .{ item.id, item.payload });
        }
    } else |_| {}

    std.debug.print("{s}\n", .{q.stats.summary()});
}
