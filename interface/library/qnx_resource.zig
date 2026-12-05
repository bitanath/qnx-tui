//TODO Generic read access to any QNX pathname-space resource. Every resource manager lives in one namespace (`/dev`, `/proc`, `/net/...`), and bytes come out of `open()` + `read()`. Care taken to ensure no OOMs on large resources.
const std = @import("std");

extern "c" fn open(path: [*:0]const u8, oflag: c_int, ...) c_int;
extern "c" fn close(fd: c_int) c_int;

const O_RDONLY: c_int = 0;

//XXX Default ceiling for `readAll` is  8 MiB.
pub const default_cap: usize = 8 << 20;

pub const Resource = struct {
    fd: c_int,

    pub fn init(arena: std.mem.Allocator, path: []const u8) !Resource {
        const z = try arena.dupeSentinel(u8, path, 0);
        const fd = open(z.ptr, O_RDONLY, @as(c_int, 0));
        if (fd < 0) return error.OpenFailed;
        return .{ .fd = fd };
    }

    pub fn deinit(self: Resource) void {
        if (self.fd >= 0) _ = close(self.fd);
    }

    pub fn readAll(self: Resource, arena: std.mem.Allocator, cap: usize) ![]u8 {
        var out: std.ArrayList(u8) = .empty;
        var tmp: [8192]u8 = undefined;
        while (out.items.len < cap) {
            const want = @min(tmp.len, cap - out.items.len);
            const n = std.c.read(self.fd, &tmp, want);
            if (n <= 0) break;
            try out.appendSlice(arena, tmp[0..@intCast(n)]);
        }
        return out.items;
    }

    pub fn stream(self: Resource, tmp: []u8, ctx: anytype, onChunk: fn (@TypeOf(ctx), []const u8) bool) void {
        while (true) {
            const n = std.c.read(self.fd, tmp.ptr, tmp.len);
            if (n <= 0) break;
            if (!onChunk(ctx, tmp[0..@intCast(n)])) break;
        }
    }
};

pub fn read(arena: std.mem.Allocator, path: []const u8, cap: usize) ![]u8 {
    const r = try Resource.init(arena, path);
    defer r.deinit();
    return r.readAll(arena, cap); //NOTE: Convenience: open `path`, read up to `cap`, close.
}
