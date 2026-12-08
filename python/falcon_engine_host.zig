// falcon_engine_host.zig — run the agents Falcon-Perception GGUF engine on the HOST.
//
// This is the macOS/native twin of the `--falcon-parity` harness in
// `interface/app/main.zig`. It links the same engine (`interface/agents/index.zig`)
// and drives `cyclops_detect` directly, so the detection fixtures in `python/fixtures/`
// can be produced without booting the QNX guest.
//
// Usage:
//   falcon_engine_host <model.gguf> <frame.ppm> <width> <height> <query> <max_new>
//
// Emits the engine detections as JSON on stdout (the engine's token trace goes to
// stderr via std.debug.print):
//   {"detections":[{"xy":[x,y],"hw":[h,w]}, ...]}
//
// Build (from the repo root):
//   zig build-exe -OReleaseFast -lc \
//     --dep agents     -Mroot=python/falcon_engine_host.zig \
//     --dep build_opts -Magents=interface/agents/index.zig \
//     -Mbuild_opts=libraries/qnx/build_opts.zig

const std = @import("std");
const e = @import("agents");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

/// Skip the PPM (P6) header and return the raw pixel bytes.
fn ppmPixels(data: []const u8) ?[]const u8 {
    var i: usize = 0;
    var tok: usize = 0;
    while (tok < 4 and i < data.len) {
        while (i < data.len and (data[i] == ' ' or data[i] == '\n' or data[i] == '\r' or data[i] == '\t')) i += 1;
        if (i < data.len and data[i] == '#') {
            while (i < data.len and data[i] != '\n') i += 1;
            continue;
        }
        while (i < data.len and data[i] != ' ' and data[i] != '\n' and data[i] != '\r' and data[i] != '\t') i += 1;
        tok += 1;
    }
    if (i < data.len) i += 1;
    return data[i..];
}

pub fn main(init: std.process.Init) !void {
    const a = init.gpa;
    const io = init.io;
    const argv = try std.process.Args.toSlice(init.minimal.args, a);
    if (argv.len < 7) {
        std.debug.print("usage: falcon_engine_host <gguf> <ppm> <w> <h> <query> <max_new>\n", .{});
        return error.BadArgs;
    }
    const gguf_path = argv[1];
    const ppm_path = argv[2];
    const w = try std.fmt.parseInt(usize, argv[3], 10);
    const h = try std.fmt.parseInt(usize, argv[4], 10);
    const query = argv[5];
    const max_new = try std.fmt.parseInt(usize, argv[6], 10);

    const gd = try std.Io.Dir.cwd().readFileAlloc(io, gguf_path, a, .unlimited);
    e.model_set_data(gd.ptr, gd.len);
    const model = e.model_create_ex("", 16, 0.0, 0.9, 40) orelse return error.ModelCreate;
    defer e.model_free(model);

    const pv = try std.Io.Dir.cwd().readFileAlloc(io, ppm_path, a, .unlimited);
    const rgb = ppmPixels(pv) orelse return error.BadPpm;

    const qbuf = try a.alloc(u8, query.len + 1);
    @memcpy(qbuf[0..query.len], query);
    qbuf[query.len] = 0;

    var boxes: [256]e.Box = undefined;
    const n = e.cyclops_detect(model, rgb.ptr, w, h, @ptrCast(qbuf.ptr), &boxes, boxes.len, max_new);
    if (n < 0) return error.Detect;

    var buf: [65536]u8 = undefined;
    var off: usize = 0;
    off += (try std.fmt.bufPrint(buf[off..], "{{\"detections\":[", .{})).len;
    var i: usize = 0;
    while (i < @as(usize, @intCast(n))) : (i += 1) {
        off += (try std.fmt.bufPrint(buf[off..], "{s}{{\"xy\":[{d},{d}],\"hw\":[{d},{d}]}}", .{
            if (i > 0) "," else "",
            boxes[i].x,
            boxes[i].y,
            boxes[i].h,
            boxes[i].w,
        })).len;
    }
    off += (try std.fmt.bufPrint(buf[off..], "]}}\n", .{})).len;
    _ = std.c.write(1, buf[0..off].ptr, off);
}
