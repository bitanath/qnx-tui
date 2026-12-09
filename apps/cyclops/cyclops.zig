// cyclops — generic open-vocabulary camera app for QNX Screen.
//
// Type a freeform instruction in the window (e.g. "Alert me when you spot a
// bike", "highlight all cars", "highlight the red bike"). On Enter the baked
// LFM parses it into {action, query, message}; Falcon-Perception detects
// `query` on the live camera frames; boxes are drawn and, for "alert", a slog2
// line is written. The camera is the QNX Camera Library (libcam) — real cameras
// or the demo's `file_camera` virtual camera are consumed identically.

const std = @import("std");
const e = @import("agents");
const build_model = @import("model");
const llms = @import("llms");
const slog = @import("qnx_slog2");

pub const std_options: std.Options = .{ .page_size_min = 4096, .page_size_max = 4096 };

var io_threaded: std.Io.Threaded = .init_single_threaded;
pub const io = io_threaded.io();

// 8x8 monochrome font, U+0000..U+007F. Public domain (Daniel Hepper / IBM VGA).
const FONT8X8: [128][8]u8 = .{
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x18, 0x3C, 0x3C, 0x18, 0x18, 0x00, 0x18, 0x00 },
    .{ 0x36, 0x36, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x36, 0x36, 0x7F, 0x36, 0x7F, 0x36, 0x36, 0x00 },
    .{ 0x0C, 0x3E, 0x03, 0x1E, 0x30, 0x1F, 0x0C, 0x00 },
    .{ 0x00, 0x63, 0x33, 0x18, 0x0C, 0x66, 0x63, 0x00 },
    .{ 0x1C, 0x36, 0x1C, 0x6E, 0x3B, 0x33, 0x6E, 0x00 },
    .{ 0x06, 0x06, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x18, 0x0C, 0x06, 0x06, 0x06, 0x0C, 0x18, 0x00 },
    .{ 0x06, 0x0C, 0x18, 0x18, 0x18, 0x0C, 0x06, 0x00 },
    .{ 0x00, 0x66, 0x3C, 0xFF, 0x3C, 0x66, 0x00, 0x00 },
    .{ 0x00, 0x0C, 0x0C, 0x3F, 0x0C, 0x0C, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C, 0x06 },
    .{ 0x00, 0x00, 0x00, 0x3F, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C, 0x00 },
    .{ 0x60, 0x30, 0x18, 0x0C, 0x06, 0x03, 0x01, 0x00 },
    .{ 0x3E, 0x63, 0x73, 0x7B, 0x6F, 0x67, 0x3E, 0x00 },
    .{ 0x0C, 0x0E, 0x0C, 0x0C, 0x0C, 0x0C, 0x3F, 0x00 },
    .{ 0x1E, 0x33, 0x30, 0x1C, 0x06, 0x33, 0x3F, 0x00 },
    .{ 0x1E, 0x33, 0x30, 0x1C, 0x30, 0x33, 0x1E, 0x00 },
    .{ 0x38, 0x3C, 0x36, 0x33, 0x7F, 0x30, 0x78, 0x00 },
    .{ 0x3F, 0x03, 0x1F, 0x30, 0x30, 0x33, 0x1E, 0x00 },
    .{ 0x1C, 0x06, 0x03, 0x1F, 0x33, 0x33, 0x1E, 0x00 },
    .{ 0x3F, 0x33, 0x30, 0x18, 0x0C, 0x0C, 0x0C, 0x00 },
    .{ 0x1E, 0x33, 0x33, 0x1E, 0x33, 0x33, 0x1E, 0x00 },
    .{ 0x1E, 0x33, 0x33, 0x3E, 0x30, 0x18, 0x0E, 0x00 },
    .{ 0x00, 0x0C, 0x0C, 0x00, 0x00, 0x0C, 0x0C, 0x00 },
    .{ 0x00, 0x0C, 0x0C, 0x00, 0x00, 0x0C, 0x0C, 0x06 },
    .{ 0x18, 0x0C, 0x06, 0x03, 0x06, 0x0C, 0x18, 0x00 },
    .{ 0x00, 0x00, 0x3F, 0x00, 0x00, 0x3F, 0x00, 0x00 },
    .{ 0x06, 0x0C, 0x18, 0x30, 0x18, 0x0C, 0x06, 0x00 },
    .{ 0x1E, 0x33, 0x30, 0x18, 0x0C, 0x00, 0x0C, 0x00 },
    .{ 0x3E, 0x63, 0x7B, 0x7B, 0x7B, 0x03, 0x1E, 0x00 },
    .{ 0x0C, 0x1E, 0x33, 0x33, 0x3F, 0x33, 0x33, 0x00 },
    .{ 0x3F, 0x66, 0x66, 0x3E, 0x66, 0x66, 0x3F, 0x00 },
    .{ 0x3C, 0x66, 0x03, 0x03, 0x03, 0x66, 0x3C, 0x00 },
    .{ 0x1F, 0x36, 0x66, 0x66, 0x66, 0x36, 0x1F, 0x00 },
    .{ 0x7F, 0x46, 0x16, 0x1E, 0x16, 0x46, 0x7F, 0x00 },
    .{ 0x7F, 0x46, 0x16, 0x1E, 0x16, 0x06, 0x0F, 0x00 },
    .{ 0x3C, 0x66, 0x03, 0x03, 0x73, 0x66, 0x7C, 0x00 },
    .{ 0x33, 0x33, 0x33, 0x3F, 0x33, 0x33, 0x33, 0x00 },
    .{ 0x1E, 0x0C, 0x0C, 0x0C, 0x0C, 0x0C, 0x1E, 0x00 },
    .{ 0x78, 0x30, 0x30, 0x30, 0x33, 0x33, 0x1E, 0x00 },
    .{ 0x67, 0x66, 0x36, 0x1E, 0x36, 0x66, 0x67, 0x00 },
    .{ 0x0F, 0x06, 0x06, 0x06, 0x46, 0x66, 0x7F, 0x00 },
    .{ 0x63, 0x77, 0x7F, 0x7F, 0x6B, 0x63, 0x63, 0x00 },
    .{ 0x63, 0x67, 0x6F, 0x7B, 0x73, 0x63, 0x63, 0x00 },
    .{ 0x1C, 0x36, 0x63, 0x63, 0x63, 0x36, 0x1C, 0x00 },
    .{ 0x3F, 0x66, 0x66, 0x3E, 0x06, 0x06, 0x0F, 0x00 },
    .{ 0x1E, 0x33, 0x33, 0x33, 0x3B, 0x1E, 0x38, 0x00 },
    .{ 0x3F, 0x66, 0x66, 0x3E, 0x36, 0x66, 0x67, 0x00 },
    .{ 0x1E, 0x33, 0x07, 0x0E, 0x38, 0x33, 0x1E, 0x00 },
    .{ 0x3F, 0x2D, 0x0C, 0x0C, 0x0C, 0x0C, 0x1E, 0x00 },
    .{ 0x33, 0x33, 0x33, 0x33, 0x33, 0x33, 0x3F, 0x00 },
    .{ 0x33, 0x33, 0x33, 0x33, 0x33, 0x1E, 0x0C, 0x00 },
    .{ 0x63, 0x63, 0x63, 0x6B, 0x7F, 0x77, 0x63, 0x00 },
    .{ 0x63, 0x63, 0x36, 0x1C, 0x1C, 0x36, 0x63, 0x00 },
    .{ 0x33, 0x33, 0x33, 0x1E, 0x0C, 0x0C, 0x1E, 0x00 },
    .{ 0x7F, 0x63, 0x31, 0x18, 0x4C, 0x66, 0x7F, 0x00 },
    .{ 0x1E, 0x06, 0x06, 0x06, 0x06, 0x06, 0x1E, 0x00 },
    .{ 0x03, 0x06, 0x0C, 0x18, 0x30, 0x60, 0x40, 0x00 },
    .{ 0x1E, 0x18, 0x18, 0x18, 0x18, 0x18, 0x1E, 0x00 },
    .{ 0x08, 0x1C, 0x36, 0x63, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF },
    .{ 0x0C, 0x0C, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x1E, 0x30, 0x3E, 0x33, 0x6E, 0x00 },
    .{ 0x07, 0x06, 0x06, 0x3E, 0x66, 0x66, 0x3B, 0x00 },
    .{ 0x00, 0x00, 0x1E, 0x33, 0x03, 0x33, 0x1E, 0x00 },
    .{ 0x38, 0x30, 0x30, 0x3e, 0x33, 0x33, 0x6E, 0x00 },
    .{ 0x00, 0x00, 0x1E, 0x33, 0x3f, 0x03, 0x1E, 0x00 },
    .{ 0x1C, 0x36, 0x06, 0x0f, 0x06, 0x06, 0x0F, 0x00 },
    .{ 0x00, 0x00, 0x6E, 0x33, 0x33, 0x3E, 0x30, 0x1F },
    .{ 0x07, 0x06, 0x36, 0x6E, 0x66, 0x66, 0x67, 0x00 },
    .{ 0x0C, 0x00, 0x0E, 0x0C, 0x0C, 0x0C, 0x1E, 0x00 },
    .{ 0x30, 0x00, 0x30, 0x30, 0x30, 0x33, 0x33, 0x1E },
    .{ 0x07, 0x06, 0x66, 0x36, 0x1E, 0x36, 0x67, 0x00 },
    .{ 0x0E, 0x0C, 0x0C, 0x0C, 0x0C, 0x0C, 0x1E, 0x00 },
    .{ 0x00, 0x00, 0x33, 0x7F, 0x7F, 0x6B, 0x63, 0x00 },
    .{ 0x00, 0x00, 0x1F, 0x33, 0x33, 0x33, 0x33, 0x00 },
    .{ 0x00, 0x00, 0x1E, 0x33, 0x33, 0x33, 0x1E, 0x00 },
    .{ 0x00, 0x00, 0x3B, 0x66, 0x66, 0x3E, 0x06, 0x0F },
    .{ 0x00, 0x00, 0x6E, 0x33, 0x33, 0x3E, 0x30, 0x78 },
    .{ 0x00, 0x00, 0x3B, 0x6E, 0x66, 0x06, 0x0F, 0x00 },
    .{ 0x00, 0x00, 0x3E, 0x03, 0x1E, 0x30, 0x1F, 0x00 },
    .{ 0x08, 0x0C, 0x3E, 0x0C, 0x0C, 0x2C, 0x18, 0x00 },
    .{ 0x00, 0x00, 0x33, 0x33, 0x33, 0x33, 0x6E, 0x00 },
    .{ 0x00, 0x00, 0x33, 0x33, 0x33, 0x1E, 0x0C, 0x00 },
    .{ 0x00, 0x00, 0x63, 0x6B, 0x7F, 0x7F, 0x36, 0x00 },
    .{ 0x00, 0x00, 0x63, 0x36, 0x1C, 0x36, 0x63, 0x00 },
    .{ 0x00, 0x00, 0x33, 0x33, 0x33, 0x3E, 0x30, 0x1F },
    .{ 0x00, 0x00, 0x3F, 0x19, 0x0C, 0x26, 0x3F, 0x00 },
    .{ 0x38, 0x0C, 0x0C, 0x07, 0x0C, 0x0C, 0x38, 0x00 },
    .{ 0x18, 0x18, 0x18, 0x00, 0x18, 0x18, 0x18, 0x00 },
    .{ 0x07, 0x0C, 0x0C, 0x38, 0x0C, 0x0C, 0x07, 0x00 },
    .{ 0x6E, 0x3B, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
    .{ 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
};

const LFM_SYSTEM =
    "You convert a camera instruction into one JSON object and nothing else. " ++
    "Schema: {\"action\":\"alert\"|\"highlight\",\"query\":\"<object>\",\"message\":\"<short alert>\"}. " ++
    "Use action \"alert\" when the user wants to be notified (alert/notify/watch/tell me when), " ++
    "otherwise \"highlight\". query is the object phrase to detect, verbatim and without " ++
    "articles (e.g. bike, red bike, cars). message is one short sentence logged when the " ++
    "object is seen (for alert). No prose, no code fences.";

//MARK: - camera (libcam, guest-only: bound at runtime)

// Cap on the detector input's longer side. The official processor's max_dimension is
// 1024; lowering it cuts the image-token count (and the O(L^2) attention that dominates
// a frame) at some detection-detail cost. 448 -> 448x256 (465 tokens vs 897 at full
// res, ~1.9x) keeps bike/car counts on the fixtures; below that car detection collapses.
const DETECT_MAX_DIM: usize = 448;

const CameraBuffer = extern struct {    frametype: i32,
    _pad0: u32 = 0,
    framesize: u64,
    framebuf: ?[*]u8,
    framemetasize: u64,
    framemeta: ?*anyopaque,
    frametimestamp: i64,
    frameorientation: i32,
    reserved: [4]u32,
    // The framedesc union (camera_framedesc_t) is 8-byte aligned (int64_t
    // members), so 4 bytes of padding precede it; without this, height/width/
    // stride read from the wrong offsets.
    _pad1: u32 = 0,
    height: u32,
    width: u32,
    stride: u32,
};

extern "c" fn sleep(seconds: c_uint) c_uint;
extern "c" fn dlopen(file: [*:0]const u8, mode: c_int) ?*anyopaque;
extern "c" fn dlsym(handle: ?*anyopaque, name: [*:0]const u8) ?*anyopaque;

// camera_handle_t is int32_t (not a pointer); units are int enums.
const CamOpenFn = *const fn (i32, u32, *i32) callconv(.c) i32;
const CamCloseFn = *const fn (i32) callconv(.c) i32;
const CamStartFn = *const fn (i32, ?*const fn (i32, ?*anyopaque, ?*anyopaque) callconv(.c) void, ?*const anyopaque, ?*anyopaque) callconv(.c) i32;
const CamReturnFn = *const fn (i32, ?*anyopaque) callconv(.c) i32;

const Libcam = struct { open: CamOpenFn, close: CamCloseFn, start: CamStartFn, ret: CamReturnFn };

fn loadLibcam() ?Libcam {
    // The QNX Camera Library is libcamapi.so.1 (the file_camera/USB camera API);
    // libcam.so.2 is the unrelated SCSI CAM library and does not export camera_open.
    const names = [_][:0]const u8{ "libcamapi.so.1", "libcamapi.so", "/data/qnxgui/usr/lib/libcamapi.so.1", "/usr/lib/libcamapi.so.1", "/data/qnxgui/libcamapi.so.1" };
    var h: ?*anyopaque = null;
    for (names) |n| {
        h = dlopen(n.ptr, 1);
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

//MARK: - Screen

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
extern "c" fn screen_create_event(ev: *?*anyopaque) i32;
extern "c" fn screen_destroy_event(ev: ?*anyopaque) i32;
extern "c" fn screen_get_event(ctx: ?*anyopaque, ev: ?*anyopaque, timeout: u64) i32;
extern "c" fn screen_get_event_property_iv(ev: ?*anyopaque, pname: i32, pval: *i32) i32;

const SCREEN_APPLICATION_CONTEXT: i32 = 0;
const SCREEN_PROPERTY_FORMAT: i32 = 14;
const SCREEN_FORMAT_RGBA8888: i32 = 8;
const SCREEN_PROPERTY_USAGE: i32 = 48;
const SCREEN_USAGE_READ: i32 = 1 << 1;
const SCREEN_USAGE_WRITE: i32 = 1 << 2;
const SCREEN_PROPERTY_BUFFERS: i32 = 168;
const SCREEN_PROPERTY_POINTER: i32 = 34;
const SCREEN_PROPERTY_STRIDE: i32 = 44;
const SCREEN_PROPERTY_SIZE: i32 = 40;
const SCREEN_PROPERTY_VISIBLE: i32 = 51;
const SCREEN_PROPERTY_TYPE: i32 = 47;
const SCREEN_PROPERTY_FLAGS: i32 = 25;
const SCREEN_PROPERTY_SYM: i32 = 28;
const SCREEN_EVENT_KEYBOARD: i32 = 7;

// keycodes (sys/keycodes.h): SYM < PUA is a Unicode codepoint; above is a KEYCODE_*.
const KEY_DOWN: i32 = 0x1;
const UNICODE_PUA_FIRST: i32 = 0xe000;
const KEYCODE_PC_KEYS: i32 = UNICODE_PUA_FIRST + 0x1000;
const KEYCODE_RETURN: i32 = KEYCODE_PC_KEYS + 0x0D;
const KEYCODE_BACKSPACE: i32 = KEYCODE_PC_KEYS + 0x08;
const KEYCODE_ESCAPE: i32 = KEYCODE_PC_KEYS + 0x1B;

//MARK: - app state

const Action = enum { highlight, alert };

const App = struct {
    falcon: ?llms.Model = null,
    lfm: ?llms.Model = null,
    ctx: ?*anyopaque = null,
    win: ?*anyopaque = null,
    cam: i32 = -1,
    log: slog.Logger = .{},
    mutex: std.atomic.Mutex = .unlocked,

    // detector target + last alert text (guarded by mutex)
    query_z: [65]u8 = undefined, // null-terminated
    query_len: usize = 0,
    action: Action = .highlight,
    alert_msg: [160]u8 = undefined,
    alert_len: usize = 0,

    // input line (guarded by mutex)
    input: [96]u8 = undefined,
    input_len: usize = 0,

    // detection results (camera thread only)
    boxes: [64]e.Box = undefined,
    n_boxes: usize = 0,
    frame_idx: usize = 0,
    infer_every: usize = 24,
};

var g_app: App = .{};

/// The QNX-patched std has no std.Thread.Mutex; std.atomic.Mutex is spin-only.
/// The lock is only ever held for a short snapshot/copy, so spinning is fine.
fn lockMutex(m: *std.atomic.Mutex) void {
    while (!m.tryLock()) std.atomic.spinLoopHint();
}

// Latest camera frame, filled by the viewfinder callback and rendered on the
// main thread: Screen calls must come from the thread that owns the context.
const MAX_FRAME_W = 1280;
const MAX_FRAME_H = 720;
var g_frame: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;
var g_frame_w: usize = 0;
var g_frame_h: usize = 0;
var g_frame_len: usize = 0;
var g_frame_gen: u32 = 0; // bumped by the callback (release)
var g_frame_seen: u32 = 0; // consumed by the main loop
// The callback writes g_frame under this lock; the main loop snapshots it so
// inference/render read a stable frame (the callback keeps writing at 24fps).
var g_frame_lock: std.atomic.Mutex = .unlocked;
var g_snap: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;

//MARK: - drawing

fn putPixel(buf: [*]u8, stride: usize, w: usize, h: usize, x: usize, y: usize, r: u8, g: u8, b: u8) void {
    if (x >= w or y >= h) return;
    const o = y * stride + x * 4;
    buf[o] = r;
    buf[o + 1] = g;
    buf[o + 2] = b;
    buf[o + 3] = 255;
}

fn fillRect(buf: [*]u8, stride: usize, w: usize, h: usize, x0: usize, y0: usize, x1: usize, y1: usize, r: u8, g: u8, b: u8) void {
    var y = y0;
    while (y < y1 and y < h) : (y += 1) {
        var x = x0;
        while (x < x1 and x < w) : (x += 1) putPixel(buf, stride, w, h, x, y, r, g, b);
    }
}

fn drawText(buf: [*]u8, stride: usize, w: usize, h: usize, x0: usize, y0: usize, text: []const u8, scale: usize, r: u8, g: u8, b: u8) void {
    var i: usize = 0;
    while (i < text.len) : (i += 1) {
        const ch = text[i];
        if (ch < 32 or ch > 126) continue;
        const glyph = FONT8X8[ch];
        const cx = x0 + i * 8 * scale;
        var gy: usize = 0;
        while (gy < 8) : (gy += 1) {
            var gx: usize = 0;
            while (gx < 8) : (gx += 1) {
                if (((glyph[gy] >> @intCast(gx)) & 1) == 0) continue;
                var sy: usize = 0;
                while (sy < scale) : (sy += 1) {
                    var sx: usize = 0;
                    while (sx < scale) : (sx += 1) {
                        putPixel(buf, stride, w, h, cx + gx * scale + sx, y0 + gy * scale + sy, r, g, b);
                    }
                }
            }
        }
    }
}

fn drawBox(buf: [*]u8, stride: usize, w: usize, h: usize, bx: e.Box) void {
    const ww: f32 = @floatFromInt(w);
    const hh: f32 = @floatFromInt(h);
    const left: f32 = (bx.x - bx.w / 2.0) * ww;
    const top: f32 = (bx.y - bx.h / 2.0) * hh;
    const right: f32 = (bx.x + bx.w / 2.0) * ww;
    const bot: f32 = (bx.y + bx.h / 2.0) * hh;
    const x0: usize = @intFromFloat(std.math.clamp(left, 0, ww - 1));
    const y0: usize = @intFromFloat(std.math.clamp(top, 0, hh - 1));
    const x1: usize = @intFromFloat(std.math.clamp(right, 0, ww - 1));
    const y1: usize = @intFromFloat(std.math.clamp(bot, 0, hh - 1));
    var x = x0;
    while (x <= x1) : (x += 1) {
        putPixel(buf, stride, w, h, x, y0, 255, 0, 255);
        putPixel(buf, stride, w, h, x, y1, 255, 0, 255);
    }
    var y = y0;
    while (y <= y1) : (y += 1) {
        putPixel(buf, stride, w, h, x0, y, 255, 0, 255);
        putPixel(buf, stride, w, h, x1, y, 255, 0, 255);
    }
}

fn drawHud(buf: [*]u8, stride: usize, w: usize, h: usize, query: []const u8, input: []const u8, action: Action) void {
    if (h < 24) return;
    // top status bar: action + active query
    fillRect(buf, stride, w, h, 0, 0, w, 22, 0, 0, 0);
    var top: [160]u8 = undefined;
    const verb = if (action == .alert) "ALERT" else "HIGHLIGHT";
    const line = std.fmt.bufPrint(&top, "{s}: {s}", .{ verb, query }) catch "";
    drawText(buf, stride, w, h, 4, 5, line, 2, 120, 240, 120);

    // bottom input line
    const bar_top = h - 24;
    fillRect(buf, stride, w, h, 0, bar_top, w, h, 0, 0, 0);
    drawText(buf, stride, w, h, 4, bar_top + 5, "> ", 2, 255, 220, 80);
    drawText(buf, stride, w, h, 36, bar_top + 5, input, 2, 240, 240, 240);
}

//MARK: - render (main thread)

fn render(rgb: []const u8, w: usize, h: usize, query: []const u8, input: []const u8, action: Action) void {
    var arr: ?*anyopaque = null;
    _ = screen_get_window_property_pv(g_app.win, SCREEN_PROPERTY_BUFFERS, @ptrCast(&arr));
    if (arr == null) return;
    const buf = arr;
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
    while (i < g_app.n_boxes) : (i += 1) drawBox(dst, stride, w, h, g_app.boxes[i]);
    drawHud(dst, stride, w, h, query, input, action);
    var rect = [4]i32{ 0, 0, @intCast(w), @intCast(h) };
    _ = screen_post_window(g_app.win, buf, 1, @ptrCast(&rect), 0);
}

//MARK: - camera callback (copies the frame; no Screen calls from here)

fn viewfinderCb(_: i32, buf: ?*anyopaque, arg: ?*anyopaque) callconv(.c) void {
    _ = arg;
    const b: *CameraBuffer = @ptrCast(@alignCast(buf.?));
    const w: usize = @intCast(b.width);
    const h: usize = @intCast(b.height);
    const stride: usize = @intCast(b.stride);
    const fb: [*]u8 = b.framebuf.?;

    const n_px = w * h;
    if (n_px * 3 > g_frame.len) {
        _ = g_cam.ret(g_app.cam, buf);
        return;
    }
    // The file_camera delivers the uncompressed MOV frame as A,R,G,B (labelled
    // BGR8888, frametype 31); a real camera reports RGB8888 (R,G,B,A). Pick the
    // right triplet, else the engine is fed a channel-swapped (blue) image.
    const roff: usize = if (b.frametype == 31) 1 else 0;
    lockMutex(&g_frame_lock);
    var y: usize = 0;
    while (y < h) : (y += 1) {
        var x: usize = 0;
        while (x < w) : (x += 1) {
            const s = y * stride + x * 4;
            const d = (y * w + x) * 3;
            g_frame[d] = fb[s + roff];
            g_frame[d + 1] = fb[s + roff + 1];
            g_frame[d + 2] = fb[s + roff + 2];
        }
    }
    g_frame_w = w;
    g_frame_h = h;
    g_frame_len = n_px * 3;
    g_frame_lock.unlock();
    _ = @atomicRmw(u32, &g_frame_gen, .Add, 1, .release);
    // NOTE: do not call camera_return_buffer here; the Camera Library's own
    // callback wrapper returns the buffer after this returns (calling it too
    // makes the library's return fail with EINVAL and starves the pool).
}

//MARK: - instruction parsing (main thread)

const CollectSink = struct {
    list: *std.ArrayList(u8),
    alloc: std.mem.Allocator,
    pub fn emit(self: *CollectSink, event: llms.Event) !void {
        switch (event) {
            .token => |chunk| try self.list.appendSlice(self.alloc, chunk),
            else => {},
        }
    }
};

fn trim(s: []const u8) []const u8 {
    var a: usize = 0;
    var b: usize = s.len;
    while (a < b and (s[a] == ' ' or s[a] == '\t' or s[a] == '"' or s[a] == '\'')) a += 1;
    while (b > a and (s[b - 1] == ' ' or s[b - 1] == '\t' or s[b - 1] == '"' or s[b - 1] == '\'' or s[b - 1] == '.')) b -= 1;
    return s[a..b];
}

fn extractJson(s: []const u8) ?[]const u8 {
    const start = std.mem.indexOfScalar(u8, s, '{') orelse return null;
    const end = std.mem.lastIndexOfScalar(u8, s, '}') orelse return null;
    if (end <= start) return null;
    return s[start .. end + 1];
}

fn jsonStr(v: ?std.json.Value) []const u8 {
    if (v) |val| switch (val) {
        .string => |s| return s,
        else => {},
    };
    return "";
}

fn applyInstruction(query: []const u8, action: []const u8, message: []const u8) void {
    const q = trim(query);
    lockMutex(&g_app.mutex);
    const nq = @min(q.len, g_app.query_z.len - 1);
    @memcpy(g_app.query_z[0..nq], q[0..nq]);
    g_app.query_z[nq] = 0;
    g_app.query_len = nq;
    g_app.action = if (std.mem.eql(u8, action, "alert")) .alert else .highlight;
    const nm = @min(message.len, g_app.alert_msg.len);
    @memcpy(g_app.alert_msg[0..nm], message[0..nm]);
    g_app.alert_len = nm;
    const act = g_app.action;
    g_app.mutex.unlock();
    g_app.log.log(slog.Severity.info, "cyclops: instruction -> {s} \"{s}\"", .{ @tagName(act), q });
}

fn parseInstruction(text: []const u8) void {
    const lfm = g_app.lfm orelse {
        applyInstruction(text, "highlight", "");
        return;
    };
    var arena = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena.deinit();
    const a = arena.allocator();

    var out: std.ArrayList(u8) = .empty;
    var sink = CollectSink{ .list = &out, .alloc = a };
    _ = llms.run(a, io, lfm, .{
        .messages = &.{.{ .role = "user", .content = text }},
        .system = LFM_SYSTEM,
        .max_tokens = 96,
        .temperature = 0.0,
    }, &sink) catch |err| {
        g_app.log.log(slog.Severity.warning, "cyclops: parse failed ({s})", .{@errorName(err)});
        applyInstruction(text, "highlight", "");
        return;
    };

    if (extractJson(out.items)) |js| {
        if (std.json.parseFromSliceLeaky(std.json.Value, a, js, .{}) catch null) |value| {
            switch (value) {
                .object => |obj| {
                    const action = jsonStr(obj.get("action"));
                    const query = jsonStr(obj.get("query"));
                    const message = jsonStr(obj.get("message"));
                    applyInstruction(if (query.len > 0) query else text, action, message);
                    return;
                },
                else => {},
            }
        }
    }
    applyInstruction(text, "highlight", "");
}

//MARK: - input line

fn appendInput(ch: u8) void {
    lockMutex(&g_app.mutex);
    defer g_app.mutex.unlock();
    if (g_app.input_len < g_app.input.len) {
        g_app.input[g_app.input_len] = ch;
        g_app.input_len += 1;
    }
}

fn backspaceInput() void {
    lockMutex(&g_app.mutex);
    defer g_app.mutex.unlock();
    if (g_app.input_len > 0) g_app.input_len -= 1;
}

fn clearInput() void {
    lockMutex(&g_app.mutex);
    defer g_app.mutex.unlock();
    g_app.input_len = 0;
}

fn submitInput() void {
    var text: [96]u8 = undefined;
    var len: usize = 0;
    lockMutex(&g_app.mutex);
    len = g_app.input_len;
    @memcpy(text[0..len], g_app.input[0..len]);
    g_app.input_len = 0;
    g_app.mutex.unlock();
    if (len == 0) return;
    parseInstruction(text[0..len]);
}

fn handleEvent(ev: ?*anyopaque) void {
    var typ: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_TYPE, &typ) != 0) return;
    if (typ != SCREEN_EVENT_KEYBOARD) return;
    var flags: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_FLAGS, &flags) != 0) return;
    if ((flags & KEY_DOWN) == 0) return;
    var sym: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_SYM, &sym) != 0) return;
    if (sym < UNICODE_PUA_FIRST) {
        if (sym >= 0x20 and sym < 0x7f) appendInput(@intCast(sym));
    } else if (sym == KEYCODE_RETURN) {
        submitInput();
    } else if (sym == KEYCODE_BACKSPACE) {
        backspaceInput();
    } else if (sym == KEYCODE_ESCAPE) {
        clearInput();
    }
}

//MARK: - main

pub export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    var unit: i32 = 2; // 2 = the demo's file_camera; USB UVC is usually 5
    var infer_every: usize = 24;
    var seed: ?[]const u8 = null;
    var i: usize = 1;
    const n: usize = @intCast(argc);
    while (i < n) : (i += 1) {
        const a = std.mem.span(argv[i]);
        if (std.mem.eql(u8, a, "--unit") and i + 1 < n) {
            i += 1;
            unit = std.fmt.parseInt(i32, std.mem.span(argv[i]), 10) catch unit;
        } else if (std.mem.eql(u8, a, "--infer-every") and i + 1 < n) {
            i += 1;
            infer_every = std.fmt.parseInt(usize, std.mem.span(argv[i]), 10) catch infer_every;
        } else if (std.mem.eql(u8, a, "--instruction") and i + 1 < n) {
            i += 1;
            seed = std.mem.span(argv[i]);
        }
    }
    if (infer_every == 0) infer_every = 1;

    @memset(&g_app.query_z, 0);
    @memset(&g_app.alert_msg, 0);
    @memset(&g_app.input, 0);
    g_app.infer_every = infer_every;

    _ = g_app.log.register("cyclops", 4);
    g_app.log.log(slog.Severity.info, "cyclops: starting ({s})", .{build_model.name});

    const falcon = e.model_create_ex_named("falcon", "", 32, 0.0, 0.9, 40) orelse {
        g_app.log.log(slog.Severity.err, "cyclops: falcon model load failed", .{});
        return 1;
    };
    g_app.falcon = falcon;

    // Cap the detector input (image-token / speed trade-off; see cyclops_set_max_dim).
    e.cyclops_set_max_dim(DETECT_MAX_DIM);

    g_app.lfm = e.model_create_ex_named("lfm", LFM_SYSTEM, 96, 0.0, 0.9, 40);
    if (g_app.lfm == null) g_app.log.log(slog.Severity.warning, "cyclops: lfm model load failed (UI parse disabled)", .{});

    g_cam = loadLibcam() orelse {
        g_app.log.log(slog.Severity.err, "cyclops: could not load libcam", .{});
        return 1;
    };

    var ctx: ?*anyopaque = null;
    _ = screen_create_context(&ctx, SCREEN_APPLICATION_CONTEXT);
    g_app.ctx = ctx;
    var win: ?*anyopaque = null;
    _ = screen_create_window(&win, ctx);
    var fmt = SCREEN_FORMAT_RGBA8888;
    var usage = SCREEN_USAGE_READ | SCREEN_USAGE_WRITE;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_FORMAT, &fmt);
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_USAGE, &usage);
    var size = [2]i32{ 640, 360 };
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_SIZE, @ptrCast(&size));
    const cbrc = screen_create_window_buffers(win, 2);
    g_app.log.log(slog.Severity.info, "cyclops: window buffers rc={d}", .{cbrc});
    var vis: i32 = 1;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_VISIBLE, &vis);
    g_app.win = win;

    var cam: i32 = -1;
    const rc = g_cam.open(unit, CAMERA_MODE_RW, &cam);
    if (rc != 0) {
        g_app.log.log(slog.Severity.err, "cyclops: camera_open(unit {d}) rc={d}", .{ unit, rc });
    } else {
        g_app.cam = cam;
        _ = g_cam.start(cam, &viewfinderCb, null, null);
        g_app.log.log(slog.Severity.info, "cyclops: viewfinder on unit {d} (handle {d})", .{ unit, cam });
    }

    if (seed) |s| parseInstruction(s);

    var ev: ?*anyopaque = null;
    _ = screen_create_event(&ev);
    while (true) {
        if (screen_get_event(ctx, ev, 0) != -1) handleEvent(ev);

        const gen = @atomicLoad(u32, &g_frame_gen, .acquire);
        if (gen != g_frame_seen and g_frame_len != 0) {
            g_frame_seen = gen;

            // Snapshot the latest frame so inference/render read a stable image.
            lockMutex(&g_frame_lock);
            const sw = g_frame_w;
            const sh = g_frame_h;
            const sl = g_frame_len;
            @memcpy(g_snap[0..sl], g_frame[0..sl]);
            g_frame_lock.unlock();

            var qz: [65]u8 = undefined;
            var alert: [160]u8 = undefined;
            var input: [96]u8 = undefined;
            var input_len: usize = 0;
            var alert_len: usize = 0;
            var action: Action = .highlight;
            lockMutex(&g_app.mutex);
            qz = g_app.query_z;
            alert = g_app.alert_msg;
            alert_len = g_app.alert_len;
            input = g_app.input;
            input_len = g_app.input_len;
            action = g_app.action;
            g_app.mutex.unlock();

            if (qz[0] != 0 and g_app.frame_idx % g_app.infer_every == 0) {
                const ndet = e.cyclops_detect(g_app.falcon, &g_snap, sw, sh, @ptrCast(&qz), &g_app.boxes, g_app.boxes.len, 96);
                g_app.log.log(slog.Severity.info, "cyclops: det n={d}", .{ndet});
                if (ndet >= 0) g_app.n_boxes = @intCast(ndet);
                if (ndet > 0 and action == .alert) {
                    g_app.log.log(slog.Severity.notice, "cyclops: \"{s}\" detected ({d}) — {s}", .{
                        std.mem.sliceTo(&qz, 0), ndet, alert[0..alert_len],
                    });
                }
            }
            g_app.frame_idx +%= 1;

            render(g_snap[0..sl], sw, sh, std.mem.sliceTo(&qz, 0), input[0..input_len], action);
        }
        std.Io.sleep(io, .fromMilliseconds(5), .awake) catch {};
    }
    return 0;
}
