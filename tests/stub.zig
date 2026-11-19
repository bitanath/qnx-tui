//! A tiny stub command for the pipe/command tests: prints five labelled lines to stdout.
//!
//! Built by `scripts/build.sh`, deployed as `/tmp/stub_aarch64le` by `tests/test.sh`, and used
//! as `oxtail -- /tmp/stub_aarch64le` / `swatcat -- /tmp/stub_aarch64le`.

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
