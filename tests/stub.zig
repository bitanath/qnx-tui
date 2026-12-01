const std = @import("std");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

fn out(m: []const u8) void {
    _ = std.c.write(1, m.ptr, m.len);
}

const LINES = [_][]const u8{
    "stub: alpha",
    "stub: bravo",
    "stub: charlie",
    "stub: delta",
    "stub: echo",
};

export fn main() c_int {
    for (LINES) |l| {
        out(l);
        out("\n");
    }
    return 0;
}
