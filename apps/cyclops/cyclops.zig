// TODO - Let's abuse libcam to do some inferencing using falcon perception

const std = @import("std");
const e = @import("agents");
const build_model = @import("model");
const llms = @import("llms");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

const CameraBuffer = extern struct {
    frametype: i32,
    _pad0: u32 = 0,
    framesize: u64,
    framebuf: ?[*]u8,
    framemetasize: u64,
    framemeta: ?*anyopaque,
    frametimestamp: i64,
    frameorientation: i32,
    reserved: [4]u32,
    //FIXME: - framedesc union begins here (height, width, stride are the common prefix)
    height: u32,
    width: u32,
    stride: u32,
};

extern "c" fn sleep(seconds: c_uint) c_uint;
extern "c" fn dlopen(file: [*:0]const u8, mode: c_int) ?*anyopaque;
extern "c" fn dlsym(handle: ?*anyopaque, name: [*:0]const u8) ?*anyopaque;

const CamOpenFn = *const fn (i32, u32, *?*anyopaque) callconv(.c) i32; //HACK: - libcam is guest-only (not in the SDP) so we bind it at runtime
const CamCloseFn = *const fn (?*anyopaque) callconv(.c) i32;
const CamStartFn = *const fn (?*anyopaque, ?*const fn (?*anyopaque, ?*anyopaque, ?*anyopaque) callconv(.c) void, ?*const anyopaque, ?*anyopaque) callconv(.c) i32;
const CamReturnFn = *const fn (?*anyopaque, ?*anyopaque) callconv(.c) i32;

const Libcam = struct { open: CamOpenFn, close: CamCloseFn, start: CamStartFn, ret: CamReturnFn };

fn loadLibcam() ?Libcam {
    const names = [_][:0]const u8{ "libcam.so.2", "libcam.so", "/data/qnxgui/libcam.so.2", "/usr/lib/libcam.so.2" };
    var h: ?*anyopaque = null;
    for (names) |n| {
        h = dlopen(n.ptr, 2);
        if (h != null) break;
    }
    const hh = h orelse return null;
    const o = dlsym(hh, "camera_open") orelse return null;
    const cl = dlsym(hh, "camera_close") orelse return null;
    const s = dlsym(hh, "camera_start_viewfinder") orelse return null;
    const r = dlsym(hh, "camera_return_buffer") orelse return null;
    return .{ .open = @ptrCast(@alignCast(o)), .close = @ptrCast(@alignCast(cl)), .start = @ptrCast(@alignCast(s)), .ret = @ptrCast(@alignCast(r)) };
}

var g_cam: Libcam = undefined;

const CAMERA_MODE_RW: u32 = 15; // PREAD|PWRITE|DREAD|DWRITE
const CAMERA_FRAMETYPE_RGB8888: i32 = 2;

extern "c" fn screen_create_context(ctx: *?*anyopaque, flags: i32) i32;
extern "c" fn screen_create_window(win: *?*anyopaque, ctx: ?*anyopaque) i32;
extern "c" fn screen_create_window_buffers(win: ?*anyopaque, num: i32) i32;
extern "c" fn screen_set_window_property_iv(win: ?*anyopaque, pname: i32, pval: *const i32) i32;
extern "c" fn screen_get_window_property_pv(win: ?*anyopaque, pname: i32, pval: *?*anyopaque) i32;
extern "c" fn screen_get_buffer_property_pv(buf: ?*anyopaque, pname: i32, pval: *?*anyopaque) i32;
extern "c" fn screen_get_buffer_property_iv(buf: ?*anyopaque, pname: i32, pval: *i32) i32;
extern "c" fn screen_post_window(win: ?*anyopaque, buf: ?*anyopaque, nrects: i32, rect: *const i32, flags: i32) i32;
extern "c" fn screen_destroy_window(win: ?*anyopaque) i32;
extern "c" fn screen_destroy_context(ctx: ?*anyopaque) i32;

const SCREEN_APPLICATION_CONTEXT: i32 = 0;
const SCREEN_PROPERTY_FORMAT: i32 = 14;
const SCREEN_FORMAT_RGBA8888: i32 = 8;
const SCREEN_PROPERTY_USAGE: i32 = 48;
const SCREEN_USAGE_READ: i32 = 1 << 1;
const SCREEN_USAGE_WRITE: i32 = 1 << 2;
const SCREEN_PROPERTY_RENDER_BUFFERS: i32 = 37;
const SCREEN_PROPERTY_POINTER: i32 = 34;
const SCREEN_PROPERTY_STRIDE: i32 = 44;
const SCREEN_PROPERTY_SIZE: i32 = 40;
const SCREEN_PROPERTY_VISIBLE: i32 = 51;

const App = struct {
    model: ?llms.Model,
    win: ?*anyopaque,
    cam: ?*anyopaque,
    query_z: [:0]const u8,
    infer_every: usize,
    frame_idx: usize,
    boxes: [64]e.Box = undefined,
    n_boxes: usize = 0,
    volatile_dims: [2]usize = .{ 0, 0 },
};

var g_app: App = undefined;

fn drawBox(buf: [*]u8, stride: usize, w: usize, h: usize, bx: e.Box) void {
    const ww: f32 = @floatFromInt(w); //NOTE: - normalized center xy, normalized hw -> pixel rect
    const hh: f32 = @floatFromInt(h);
    const left: f32 = (bx.x - bx.w / 2.0) * ww;
    const top: f32 = (bx.y - bx.h / 2.0) * hh;
    const right: f32 = (bx.x + bx.w / 2.0) * ww;
    const bot: f32 = (bx.y + bx.h / 2.0) * hh;
    const x0: usize = @intFromFloat(std.math.clamp(left, 0, ww - 1));
    const y0: usize = @intFromFloat(std.math.clamp(top, 0, hh - 1));
    const x1: usize = @intFromFloat(std.math.clamp(right, 0, ww - 1));
    const y1: usize = @intFromFloat(std.math.clamp(bot, 0, hh - 1));
    const put = struct {
        fn p(b: [*]u8, s: usize, wd: usize, hgt: usize, x: usize, y: usize) void {
            if (x >= wd or y >= hgt) return;
            const o = y * s + x * 4;
            b[o] = 255; // R
            b[o + 1] = 0; // G
            b[o + 2] = 255; // B
            b[o + 3] = 255; // A
        }
    }.p;
    var x = x0;
    while (x <= x1) : (x += 1) {
        put(buf, stride, w, h, x, y0);
        put(buf, stride, w, h, x, y1);
    }
    var y = y0;
    while (y <= y1) : (y += 1) {
        put(buf, stride, w, h, x0, y);
        put(buf, stride, w, h, x1, y);
    }
}

fn render(app: *App, rgb: []const u8, w: usize, h: usize) void {
    var arr: ?[*]?*anyopaque = null;
    _ = screen_get_window_property_pv(app.win, SCREEN_PROPERTY_RENDER_BUFFERS, @ptrCast(&arr));
    if (arr == null) return;
    const buf = arr.?[0];
    if (buf == null) return;
    var ptr: ?*anyopaque = null;
    var stride_i: i32 = 0;
    _ = screen_get_buffer_property_pv(buf, SCREEN_PROPERTY_POINTER, &ptr);
    _ = screen_get_buffer_property_iv(buf, SCREEN_PROPERTY_STRIDE, &stride_i);
    if (ptr == null) return;
    const dst: [*]u8 = @ptrCast(ptr.?);
    const stride: usize = @intCast(stride_i);
    var y: usize = 0;
    while (y < h) : (y += 1) {
        var x: usize = 0;
        while (x < w) : (x += 1) {
            const s = (y * w + x) * 3;
            const d = y * stride + x * 4;
            dst[d] = rgb[s];
            dst[d + 1] = rgb[s + 1];
            dst[d + 2] = rgb[s + 2];
            dst[d + 3] = 255;
        }
    }
    var i: usize = 0;
    while (i < app.n_boxes) : (i += 1) drawBox(dst, stride, w, h, app.boxes[i]);
    var rect = [4]i32{ 0, 0, @intCast(w), @intCast(h) };
    _ = screen_post_window(app.win, buf, 1, @ptrCast(&rect), 0);
}

fn viewfinderCb(_: ?*anyopaque, buf: ?*anyopaque, arg: ?*anyopaque) callconv(.c) void {
    _ = arg;
    const b: *CameraBuffer = @ptrCast(@alignCast(buf.?));
    const w: usize = @intCast(b.width);
    const h: usize = @intCast(b.height);
    const stride: usize = @intCast(b.stride);
    const fb: [*]u8 = b.framebuf.?;

    var stack_buf: [640 * 360 * 3]u8 = undefined;
    const n_px = w * h;
    var rgb: []u8 = undefined;
    var heap: ?[]u8 = null;
    if (n_px * 3 <= stack_buf.len) {
        rgb = stack_buf[0 .. n_px * 3];
    } else {
        heap = std.heap.c_allocator.alloc(u8, n_px * 3) catch {
            _ = g_cam.ret(g_app.cam, buf);
            return;
        };
        rgb = heap.?;
    }
    defer if (heap) |hb| std.heap.c_allocator.free(hb);

    // RGB8888 framebuf -> packed RGB
    var y: usize = 0;
    while (y < h) : (y += 1) {
        var x: usize = 0;
        while (x < w) : (x += 1) {
            const s = y * stride + x * 4;
            const d = (y * w + x) * 3;
            rgb[d] = fb[s];
            rgb[d + 1] = fb[s + 1];
            rgb[d + 2] = fb[s + 2];
        }
    }

    if (g_app.frame_idx % g_app.infer_every == 0) {
        const n = e.cyclops_detect(g_app.model, rgb.ptr, w, h, g_app.query_z.ptr, &g_app.boxes, g_app.boxes.len, 96);
        if (n >= 0) g_app.n_boxes = @intCast(n);
    }
    g_app.frame_idx +%= 1;

    render(&g_app, rgb, w, h);
    _ = g_cam.ret(g_app.cam, buf);
}

pub export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    var unit: i32 = 5; // usb-camera per the QNX workshop; virtual file_camera unit differs
    var query: [:0]const u8 = "car";
    var infer_every: usize = 24;
    var i: usize = 1;
    const n: usize = @intCast(argc);
    while (i < n) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--unit") and i + 1 < n) {
            i += 1;
            unit = std.fmt.parseInt(i32, std.mem.span(argv[i]), 10) catch unit;
        } else if (std.mem.eql(u8, a, "--query") and i + 1 < n) {
            i += 1;
            query = std.mem.span(argv[i]);
        } else if (std.mem.eql(u8, a, "--infer-every") and i + 1 < n) {
            i += 1;
            infer_every = std.fmt.parseInt(usize, std.mem.span(argv[i]), 10) catch infer_every;
        }
    }
    if (infer_every == 0) infer_every = 1;

    std.debug.print("cyclops: model {s}\n", .{build_model.name});

    const model = e.model_create_ex("", 32, 0.0, 0.9, 40) orelse {
        std.debug.print("cyclops: model load failed (bake the GGUF or set --model)\n", .{});
        return 1;
    };

    g_cam = loadLibcam() orelse {
        std.debug.print("cyclops: could not load libcam (guest-only QNX camera library)\n", .{});
        e.model_free(model);
        return 1;
    };

    var ctx: ?*anyopaque = null;
    _ = screen_create_context(&ctx, SCREEN_APPLICATION_CONTEXT);
    var win: ?*anyopaque = null;
    _ = screen_create_window(&win, ctx);
    var fmt = SCREEN_FORMAT_RGBA8888;
    var usage = SCREEN_USAGE_READ | SCREEN_USAGE_WRITE;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_FORMAT, &fmt);
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_USAGE, &usage);
    _ = screen_create_window_buffers(win, 2);
    var vis: i32 = 1;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_VISIBLE, &vis);

    var cam: ?*anyopaque = null;
    if (g_cam.open(unit, CAMERA_MODE_RW, &cam) != 0 or cam == null) {
        std.debug.print("cyclops: camera_open(unit {d}) failed\n", .{unit});
    } else {
        g_app = .{ .model = model, .win = win, .cam = cam, .query_z = query, .infer_every = infer_every, .frame_idx = 0 };
        _ = g_cam.start(cam, &viewfinderCb, null, null);
    }

    while (true) _ = sleep(60); //FIXME AI suggested that the camera callbacks drive rendering; idle here until killed.

    _ = g_cam.close(cam);
    _ = screen_destroy_window(win);
    _ = screen_destroy_context(ctx);
    e.model_free(model);
    std.debug.print("cyclops: done\n", .{});
    return 0;
}
