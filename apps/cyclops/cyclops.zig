//TODO cyclops — generic open-vocabulary camera app for QNX Screen that can detect both "Car" and "Red BMW" using Falcon Perception-600M on pure CPU inference (0.5fps)
//NOTE Also logs to slog2info in order for downstream utilities to act on -> Utilizes LFM3 1.7B pure CPU (~100 tok/s prefill) to map user intents to keywords/actions

const std = @import("std");
const e = @import("agents");
const build_model = @import("model");
const llms = @import("llms");
const slog = @import("qnx_slog2");
const track_geometry = @import("tracker.zig");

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
    "Schema: {\"action\":\"alert\"|\"highlight\"|\"clear\",\"query\":\"<object>\",\"message\":\"<short alert>\"}. " ++
    "Use action \"alert\" when the user wants to be notified (alert/notify/watch/tell me when), " ++
    "\"clear\" when the user wants to stop or remove the detection boxes/tracking " ++
    "(clear, clear tracking, remove boxes, reset, stop detecting), otherwise \"highlight\". " ++
    "query is the object phrase to detect, verbatim and without articles (e.g. bike, red " ++
    "bike, red car, cars). Preserve every visual qualifier, especially colors; never reduce " ++
    "\"red car\" to just \"car\". For \"clear\" query may be empty. message is one short sentence logged when " ++
    "the object is seen (for alert). No prose, no code fences.";

//MARK: - camera (libcam, guest-only: bound at runtime) detector input capped at 512 to tradeoff accuracy/speed
const DETECT_MAX_DIM: usize = 512;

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
    //XXX camera_framedesc_t is 8-byte aligned (int64_t), so 4 bytes of padding precede it; without this, height/width/ stride read from the wrong offsets.
    _pad1: u32 = 0,
    height: u32,
    width: u32,
    stride: u32,
};

extern "c" fn sleep(seconds: c_uint) c_uint;
extern "c" fn dlopen(file: [*:0]const u8, mode: c_int) ?*anyopaque;
extern "c" fn dlsym(handle: ?*anyopaque, name: [*:0]const u8) ?*anyopaque;

//MARK: - camera functions
const CamOpenFn = *const fn (i32, u32, *i32) callconv(.c) i32;
const CamCloseFn = *const fn (i32) callconv(.c) i32;
const CamStartFn = *const fn (i32, ?*const fn (i32, ?*anyopaque, ?*anyopaque) callconv(.c) void, ?*const anyopaque, ?*anyopaque) callconv(.c) i32;
const CamReturnFn = *const fn (i32, ?*anyopaque) callconv(.c) i32;

const Libcam = struct { open: CamOpenFn, close: CamCloseFn, start: CamStartFn, ret: CamReturnFn };

fn loadLibcam() ?Libcam {
    // The QNX Camera Library is libcamapi.so.1 (file_camera/USB camera API)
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

//MARK: - Screen utilities for showing camera feed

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
extern "c" fn screen_manage_window(win: ?*anyopaque, data: [*:0]const u8) i32;
extern "c" fn screen_destroy_window_buffers(win: ?*anyopaque) i32;
extern "c" fn screen_get_window_property_iv(win: ?*anyopaque, pname: i32, pval: *i32) i32;
extern "c" fn screen_get_context_property_pv(ctx: ?*anyopaque, pname: i32, pval: *?*anyopaque) i32;
extern "c" fn screen_get_context_property_iv(ctx: ?*anyopaque, pname: i32, pval: *i32) i32;
extern "c" fn screen_get_display_property_iv(disp: ?*anyopaque, pname: i32, pval: *i32) i32;

const SCREEN_APPLICATION_CONTEXT: i32 = 0;
const SCREEN_PROPERTY_FORMAT: i32 = 14;
const SCREEN_FORMAT_RGBA8888: i32 = 8; //NOTE RGB is where its at but the screen by default flips it to BGR (handle display)
const SCREEN_PROPERTY_USAGE: i32 = 48;
const SCREEN_USAGE_READ: i32 = 1 << 1;
const SCREEN_USAGE_WRITE: i32 = 1 << 2;
const SCREEN_PROPERTY_BUFFERS: i32 = 168;
const SCREEN_PROPERTY_RENDER_BUFFERS: i32 = 37;
const SCREEN_PROPERTY_POINTER: i32 = 34;
const SCREEN_PROPERTY_STRIDE: i32 = 44;
const SCREEN_PROPERTY_SIZE: i32 = 40;
const SCREEN_PROPERTY_VISIBLE: i32 = 51;
const SCREEN_PROPERTY_TYPE: i32 = 47;
const SCREEN_PROPERTY_FLAGS: i32 = 25;
const SCREEN_PROPERTY_SYM: i32 = 28;
const SCREEN_PROPERTY_MODIFIERS: i32 = 26;
const SCREEN_PROPERTY_KEY_CAP: i32 = 24;
const SCREEN_EVENT_KEYBOARD: i32 = 7;
const SCREEN_PROPERTY_DISPLAY: i32 = 11;
const SCREEN_PROPERTY_DISPLAY_COUNT: i32 = 59;
const SCREEN_PROPERTY_DISPLAYS: i32 = 60;
const SCREEN_PROPERTY_NAME: i32 = 30;
const SCREEN_PROPERTY_BUFFER_SIZE: i32 = 5;
const SCREEN_PROPERTY_POSITION: i32 = 35;
const SCREEN_PROPERTY_SOURCE_SIZE: i32 = 42;
const SCREEN_EVENT_PROPERTY: i32 = 2;

const KEY_DOWN: i32 = 0x1;
const KEYMOD_CTRL: i32 = 1 << 1; // sys/keycodes.h
const UNICODE_PUA_FIRST: i32 = 0xe000;
const KEYCODE_PC_KEYS: i32 = UNICODE_PUA_FIRST + 0x1000;
const KEYCODE_RETURN: i32 = KEYCODE_PC_KEYS + 0x0D;
const KEYCODE_BACKSPACE: i32 = KEYCODE_PC_KEYS + 0x08;
const KEYCODE_ESCAPE: i32 = KEYCODE_PC_KEYS + 0x1B;

//MARK: - app state structs and options

const Action = enum { highlight, alert, clear };

const App = struct {
    falcon: ?llms.Model = null,
    lfm: ?llms.Model = null,
    ctx: ?*anyopaque = null,
    win: ?*anyopaque = null,
    cam: i32 = -1,
    log: slog.Logger = .{},
    mutex: std.atomic.Mutex = .unlocked,

    //MARK: detector target + last alert text (guarded by mutex)
    query_z: [65]u8 = undefined,
    query_len: usize = 0,
    action: Action = .highlight,
    alert_msg: [160]u8 = undefined,
    alert_len: usize = 0,

    //MARK:  input line (guarded by mutex)
    input: [96]u8 = undefined,
    input_len: usize = 0,
    refreshing: bool = false, //FIXME: placeholder activates immediately after a new query and immediately before first detect
    instruction_pending: bool = false,
    parsing_instruction: bool = false,
    request_generation: u32 = 0,
    query_generation: u32 = 0,
    pending_instruction: [96]u8 = undefined,
    pending_instruction_len: usize = 0,

    //MARK: detection results (camera thread only)
    boxes: [64]e.Box = undefined,
    n_boxes: usize = 0,
    frame_idx: usize = 0,
    infer_every: usize = 1,
};

var g_app: App = .{};

var g_quit = std.atomic.Value(bool).init(false); //TODO we do using either Esc or Ctrl+q
var g_ui_dirty = std.atomic.Value(bool).init(false);
var g_show_detection = false;

extern "c" fn setenv(name: [*:0]const u8, value: [*:0]const u8, overwrite: c_int) c_int;
extern "c" fn sysconf(name: c_int) c_long;
const SC_NPROCESSORS_ONLN: c_int = 91; // QNX <confname.h>

fn lockMutex(m: *std.atomic.Mutex) void {
    while (!m.tryLock()) std.atomic.spinLoopHint();
}

fn lockEngine() void {
    while (!g_engine_lock.tryLock()) sleepMs(2);
}

const MAX_FRAME_W = 1280;
const MAX_FRAME_H = 720;
const MAX_WIN_W = 1920; // blit map scratch (largest expected window)
const MAX_WIN_H = 1200;
var g_frame: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;
var g_frame_w: usize = 0;
var g_frame_h: usize = 0;
var g_frame_len: usize = 0;
var g_frame_gen: u32 = 0; // bumped by the callback (release)
var g_frame_seen: u32 = 0; // consumed by the main loop
var g_vf_logged: bool = false; // one-shot log of the camera format
var g_frame_lock: std.atomic.Mutex = .unlocked;
var g_snap: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;

const TRACK_FRAME_W: usize = MAX_FRAME_W;
const TRACK_FRAME_H: usize = MAX_FRAME_H;
const TRACK_FRAME_BYTES = TRACK_FRAME_W * TRACK_FRAME_H * 3;
const TRACK_HISTORY_CAP: usize = 300;
const TrackFrameMeta = struct {
    valid: bool = false,
    gen: u32 = 0,
    time_ns: u64 = 0,
    w: usize = 0,
    h: usize = 0,
    len: usize = 0,
};
var g_track_history_meta: [TRACK_HISTORY_CAP]TrackFrameMeta = @splat(.{});
var g_track_history_data: []u8 = &.{};
var g_track_history_stride: usize = 0;
var g_track_history_disabled = false;
var g_track_input: [TRACK_FRAME_BYTES]u8 = undefined;
var g_track_anchor: [TRACK_FRAME_BYTES]u8 = undefined;

//FIXME: - async (main loop <-> detect worker) since takes ~1.8s per detect it hands to worker thread and keeps rendering at camera rate worker publishes when done
var g_det_mutex: std.atomic.Mutex = .unlocked;
var g_det_req: u32 = 0;
var g_det_result: u32 = 0;
var g_det_busy: bool = false;
var g_det_submit_gen: u32 = 0;
var g_det_submit_query_gen: u32 = 0;
var g_det_done_query_gen: u32 = 0;
var g_det_submit_time_ns: u64 = 0;
var g_det_frame_idx: u32 = 0;
var g_det_time_s: f32 = 0;
var g_det_done_ns = std.atomic.Value(u64).init(0);
var g_frame_time_ns: u64 = 0;
var g_t0_ns: u64 = 0;
var g_detect_ms: u64 = 0;
var g_last_det_ns: u64 = 0;

//FIXME: - NanoTrack V3 trackers as an aux for the Falcon Perception 0.5 fps detector... keeps boxes looking smooth as butter
const MAX_VT = 24;
const VTrack = struct {
    st: e.vis.State = .{},
    active: bool = false,
    has_result: bool = false,
    t_s: f32 = 0,
    conf: f32 = 0,
    cx: f32 = 0,
    cy: f32 = 0,
    w: f32 = 0,
    h: f32 = 0,
    vx: f32 = 0,
    vy: f32 = 0,
    last_ns: u64 = 0,
    catchup: bool = false,
    query_generation: u32 = 0,
};
var g_vt: ?*e.vis.Tracker = null;

//FIXME pool of trackers to allow parallel across multiple cores
const VT_POOL = 6;
var g_vt_pool: [VT_POOL]?*e.vis.Tracker = @splat(null);
var g_vtracks: [MAX_VT]VTrack = @splat(VTrack{});
var g_n_vt: usize = 0;
var g_batch_on = false; //FIXME batch the search backbone (false here) but CYCLOPS_BATCH=1 enables
var g_vis: [MAX_VT]usize = @splat(0);
var g_n_vis: usize = 0;

var g_det_serial: u32 = 0;
var g_det_frame: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;
var g_det_w: usize = 0;
var g_det_h: usize = 0;
var g_det_qz: [65]u8 = undefined;
var g_det_qz_done: [65]u8 = @splat(0);
var g_refresh_spin: usize = 0;
var g_det_n: isize = -1;

var g_alert_armed = true;
var g_det_out: [64]e.Box = undefined;

var g_engine_lock: std.atomic.Mutex = .unlocked; //FIXME Lock between Falcon thread and LFM parse thread

//MARK: - box tracker (per-frame NCC patch match, main thread)
var g_trk_scale: usize = 1; // 1 = full res; 2/4 = 1/2, 1/4 res
const TRK_MAX = 64;
const TRK_PATCH_MAX = 48; // max patch edge, in tracker px (use most of the box)
const TRK_MIN_SRC: usize = 24; // min patch edge, in *source* px (below this too little texture)
const TRK_R_SRC: usize = 10; // per-frame search radius, in source px (~ the px/frame a car moves)
const TRK_R_ACQ_SRC: usize = 320; // NEW-track acquire radius, in source px (near-global)
const TRK_ACQ_STEP: isize = 12; // coarse-acquire step (px); a fine pass follows
const TRACK_CONF_MIN: f32 = 0.9; // suppress uncertain tracks in association, updates, and rendering
const DASH: usize = 4; // dashed detection-box pattern: 4 px drawn, 4 px skipped per edge
const NMS_IOU: f32 = 0.5; // tracked boxes overlapping more than this are duplicates
const MISS_MAX = 10; // frames an unconfident track coasts before it is dropped
const VEL_EMA: f32 = 0.45; // velocity smoothing
const TMPL_EMA: f32 = 0.12; // template refresh rate while confidently locked

const Track = struct {
    x: f32 = 0,
    y: f32 = 0,
    w: f32 = 0,
    h: f32 = 0,
    vx: f32 = 0,
    vy: f32 = 0,
    ax: f32 = 0, // anchor-time centre (for a latency-based velocity estimate)
    ay: f32 = 0,
    lat: f32 = 0, // detection latency in frames at the last (re)anchor
    age: u32 = 0,
    miss: u32 = 0,
    det_serial: u32 = 0, // last detection batch that confirmed this track
    conf: f32 = 0,
    tpx: usize = 0,
    tpy: usize = 0,
    tmean: f32 = 0,
    tnorm: f32 = 0, // sum of (template - mean)^2
    slot: usize = 0,
};

var g_tracks: [TRK_MAX]Track = @splat(Track{});
var g_n_tracks: usize = 0; // main thread owns this
var g_patch: [TRK_MAX * TRK_PATCH_MAX * TRK_PATCH_MAX]u8 = undefined;
var g_gray: [MAX_FRAME_W * MAX_FRAME_H]u8 = undefined;

//TODO Test hook: CYCLOPS_DUMP=<N> writes every Nth live render frame (tracks + the last Falcon boxes as a reference)
var g_dump_every: usize = 0;
var g_dump_i: usize = 0;
var g_dump_seq: usize = 0;
var g_dumpbuf: [1920 * 1080 * 3]u8 = undefined;

//TODO diagnostic with CYCLOPS_DUMP_SRC=N, every Nth detection saves the exact Falcon input as anchor_NNNNN.ppm and that same frame with Falcon boxes as detected_NNNNN.ppm.
var g_dump_src_every: usize = 0;
var g_dump_src_seq: usize = 0;
var g_dump_anchor_buf: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;

//TODO Diagnostic with CYCLOPS_PROFILE=1, log FPS + tracker ms + mean confidence to slog every ~2s (to verify the frame budget and tune resolution/patch size live).
var g_profile = false;
var g_prof_frames: u64 = 0;
var g_prof_track_ns: u64 = 0;
var g_prof_frame_ns: u64 = 0;
var g_prof_conf_sum: f64 = 0;
var g_prof_tracks: u64 = 0;
var g_prof_last_ns: u64 = 0;

var g_tmpl_refresh = true;

const InstructionResult = struct {
    generation: u32 = 0,
    action: Action = .highlight,
    query: [65]u8 = @splat(0),
    query_len: usize = 0,
    message: [160]u8 = @splat(0),
    message_len: usize = 0,
};

const InstructionJob = struct {
    generation: u32 = 0,
    text: [96]u8 = @splat(0),
    len: usize = 0,
};

var g_instruction_mutex: std.atomic.Mutex = .unlocked;
var g_instruction_req: u32 = 0;
var g_instruction_job: InstructionJob = .{};
var g_instruction_result: InstructionResult = .{};
var g_instruction_result_ready = false;

fn putPixel(buf: [*]u8, stride: usize, w: usize, h: usize, x: usize, y: usize, r: u8, g: u8, b: u8) void {
    if (x >= w or y >= h) return;
    const o = y * stride + x * 4;
    buf[o] = b;
    buf[o + 1] = g;
    buf[o + 2] = r;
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

//MARK Window dimensions ... `SCREEN_PROPERTY_SIZE` event updates these and recreates buffers.
var g_win_w: usize = 640;
var g_win_h: usize = 360;

const Dims = struct { w: usize, h: usize };

fn windowSize() Dims {
    var sz = [2]i32{ 0, 0 };
    if (screen_get_window_property_iv(g_app.win, SCREEN_PROPERTY_SIZE, @ptrCast(&sz)) == 0 and sz[0] > 0 and sz[1] > 0) {
        return .{ .w = @intCast(sz[0]), .h = @intCast(sz[1]) };
    }
    return .{ .w = g_win_w, .h = g_win_h };
}

//TODO Utility function to Draw a box with normalised coords inside letterboxed video rect (ox, oy, vw, vh).
fn drawBox(buf: [*]u8, stride: usize, w: usize, h: usize, ox: usize, oy: usize, vw: usize, vh: usize, bx: e.Box) void {
    drawBoxCol(buf, stride, w, h, ox, oy, vw, vh, bx, 255, 0, 255, 0);
}

fn boxIou(a: e.Box, b: e.Box) f32 {
    const ax0 = a.x - a.w * 0.5;
    const ax1 = a.x + a.w * 0.5;
    const ay0 = a.y - a.h * 0.5;
    const ay1 = a.y + a.h * 0.5;
    const bx0 = b.x - b.w * 0.5;
    const bx1 = b.x + b.w * 0.5;
    const by0 = b.y - b.h * 0.5;
    const by1 = b.y + b.h * 0.5;
    const ix = @max(0.0, @min(ax1, bx1) - @max(ax0, bx0));
    const iy = @max(0.0, @min(ay1, by1) - @max(ay0, by0));
    const inter = ix * iy;
    const uni = a.w * a.h + b.w * b.h - inter;
    return if (uni > 0) inter / uni else 0;
}

/// Draw a box outline in the letterboxed video rect. `dash == 0` is solid;
/// otherwise `dash` pixels are drawn then `dash` skipped along each edge.
fn drawBoxCol(buf: [*]u8, stride: usize, w: usize, h: usize, ox: usize, oy: usize, vw: usize, vh: usize, bx: e.Box, cr: u8, cg: u8, cb: u8, dash: usize) void {
    const vwf: f32 = @floatFromInt(vw);
    const vhf: f32 = @floatFromInt(vh);
    const left: f32 = @as(f32, @floatFromInt(ox)) + (bx.x - bx.w / 2.0) * vwf;
    const top: f32 = @as(f32, @floatFromInt(oy)) + (bx.y - bx.h / 2.0) * vhf;
    const right: f32 = @as(f32, @floatFromInt(ox)) + (bx.x + bx.w / 2.0) * vwf;
    const bot: f32 = @as(f32, @floatFromInt(oy)) + (bx.y + bx.h / 2.0) * vhf;
    const wf: f32 = @floatFromInt(w);
    const hf: f32 = @floatFromInt(h);
    const x0: usize = @intFromFloat(std.math.clamp(left, 0, wf - 1));
    const y0: usize = @intFromFloat(std.math.clamp(top, 0, hf - 1));
    const x1: usize = @intFromFloat(std.math.clamp(right, 0, wf - 1));
    const y1: usize = @intFromFloat(std.math.clamp(bot, 0, hf - 1));
    var x = x0;
    while (x <= x1) : (x += 1) {
        if (dash == 0 or ((x - x0) / dash) % 2 == 0) {
            putPixel(buf, stride, w, h, x, y0, cr, cg, cb);
            putPixel(buf, stride, w, h, x, y1, cr, cg, cb);
        }
    }
    var y = y0;
    while (y <= y1) : (y += 1) {
        if (dash == 0 or ((y - y0) / dash) % 2 == 0) {
            putPixel(buf, stride, w, h, x0, y, cr, cg, cb);
            putPixel(buf, stride, w, h, x1, y, cr, cg, cb);
        }
    }
}

fn drawTag(buf: [*]u8, stride: usize, w: usize, h: usize, bx: e.Box, ox: usize, oy: usize, vw: usize, vh: usize, text: []const u8, cr: u8, cg: u8, cb: u8) void {
    if (text.len == 0) return;
    const vwf: f32 = @floatFromInt(vw);
    const vhf: f32 = @floatFromInt(vh);
    const left: f32 = @as(f32, @floatFromInt(ox)) + (bx.x - bx.w / 2.0) * vwf;
    const top: f32 = @as(f32, @floatFromInt(oy)) + (bx.y - bx.h / 2.0) * vhf;
    const scale: usize = 1;
    const tw = text.len * 8 * scale;
    const th = 8 * scale;
    var x0: usize = if (left > 0) @intFromFloat(left) else 0;
    var y0: usize = if (top > @as(f32, @floatFromInt(th))) @intFromFloat(top - @as(f32, @floatFromInt(th))) else 0;
    if (x0 + tw > w) x0 = if (w > tw) w - tw else 0;
    if (y0 + th > h) y0 = if (h > th) h - th else 0;
    fillRect(buf, stride, w, h, x0, y0, x0 + tw, y0 + th, 0, 0, 0);
    drawText(buf, stride, w, h, x0, y0, text, scale, cr, cg, cb);
}

fn drawHud(buf: [*]u8, stride: usize, w: usize, h: usize, query: []const u8, input: []const u8, action: Action, refreshing: bool) void {
    if (h < 56) return;
    fillRect(buf, stride, w, h, 0, 0, w, 22, 0, 0, 0);
    var top: [220]u8 = undefined;
    const verb = switch (action) {
        .alert => "ALERT",
        .highlight => "HIGHLIGHT",
        .clear => "CLEAR",
    };
    const nbox: usize = if (g_n_vis > 0) g_n_vis else (if (g_n_vt == 0 and g_det_n > 0) @as(usize, @intCast(g_det_n)) else 0);
    const line = if (nbox > 0) blk: {
        const age = detectionAgeSeconds();
        break :blk std.fmt.bufPrint(&top, "{s}: {s}   |   {d:.0}s ago  ({d} boxes)", .{ verb, query, age, nbox }) catch "";
    } else std.fmt.bufPrint(&top, "{s}: {s}", .{ verb, query }) catch "";
    drawText(buf, stride, w, h, 4, 5, line, 2, 120, 240, 120);

    //TODO input line just above the footer and replace with an actual component
    const in_top = h - 48;
    fillRect(buf, stride, w, h, 0, in_top, w, in_top + 24, 0, 0, 0);
    drawText(buf, stride, w, h, 4, in_top + 5, "> ", 2, 255, 220, 80);
    drawText(buf, stride, w, h, 36, in_top + 5, input, 2, 240, 240, 240);

    //TODO footer: shortcut hints (like xman's footer but maybe we can replace with the HTML)
    const ft_top = h - 24;
    fillRect(buf, stride, w, h, 0, ft_top, w, h, 0x08, 0x08, 0x0c);
    const det_state = if (g_show_detection) "ON" else "OFF";
    var footer: [128]u8 = undefined;
    const footer_text = std.fmt.bufPrint(&footer, "Enter run | Ctrl+D detections {s} | Ctrl+C clear | Ctrl+Q/Esc quit", .{det_state}) catch "";
    drawText(buf, stride, w, h, 4, ft_top + 7, footer_text, 1, 150, 150, 170);

    //TODO modal "Refreshing" spinner but maybe we can replace this with an actual component
    if (refreshing) {
        const mw: usize = 260;
        const mh: usize = 48;
        const mx = if (w > mw) (w - mw) / 2 else 0;
        const my = if (h > mh) (h - mh) / 2 else 0;
        fillRect(buf, stride, w, h, mx, my, mx + mw, my + mh, 0x18, 0x18, 0x22);
        fillRect(buf, stride, w, h, mx, my, mx + mw, my + 2, 90, 200, 120);
        fillRect(buf, stride, w, h, mx, my + mh - 2, mx + mw, my + mh, 90, 200, 120);
        fillRect(buf, stride, w, h, mx, my, mx + 2, my + mh, 90, 200, 120);
        fillRect(buf, stride, w, h, mx + mw - 2, my, mx + mw, my + mh, 90, 200, 120);
        g_refresh_spin +%= 1;
        drawBraille(buf, stride, w, h, mx + 18, my + 7, BRAILLE[g_refresh_spin % BRAILLE.len], 3, 120, 240, 160);
        drawText(buf, stride, w, h, mx + 60, my + 16, "Refreshing", 2, 220, 240, 220);
    }
}

//MARK: - render (main thread) with some diagnostic dumps

fn dumpPPM(path: [*:0]const u8, rgb: []const u8, w: usize, h: usize) void {
    const fd = std.posix.openatZ(std.posix.AT.FDCWD, path, .{ .ACCMODE = .WRONLY, .CREAT = true, .TRUNC = true }, 0o644) catch return;
    defer _ = std.c.close(fd);
    var hdr: [32]u8 = undefined;
    const hh = std.fmt.bufPrint(&hdr, "P6\n{d} {d}\n255\n", .{ w, h }) catch return;
    _ = std.c.write(fd, hh.ptr, hh.len);
    const n = w * h * 3;
    _ = std.c.write(fd, rgb.ptr, @min(n, rgb.len));
}

fn setRgbPixel(rgb: []u8, w: usize, x: usize, y: usize) void {
    const i = (y * w + x) * 3;
    rgb[i] = 0;
    rgb[i + 1] = 255;
    rgb[i + 2] = 0;
}

fn drawBoxOnRgb(rgb: []u8, w: usize, h: usize, box: e.Box) void {
    if (w == 0 or h == 0 or box.w <= 0 or box.h <= 0 or
        !std.math.isFinite(box.x) or !std.math.isFinite(box.y) or
        !std.math.isFinite(box.w) or !std.math.isFinite(box.h)) return;
    const wf: f32 = @floatFromInt(w - 1);
    const hf: f32 = @floatFromInt(h - 1);
    const x0: usize = @intFromFloat(std.math.clamp((box.x - box.w / 2) * @as(f32, @floatFromInt(w)), 0, wf));
    const y0: usize = @intFromFloat(std.math.clamp((box.y - box.h / 2) * @as(f32, @floatFromInt(h)), 0, hf));
    const x1: usize = @intFromFloat(std.math.clamp((box.x + box.w / 2) * @as(f32, @floatFromInt(w)), 0, wf));
    const y1: usize = @intFromFloat(std.math.clamp((box.y + box.h / 2) * @as(f32, @floatFromInt(h)), 0, hf));
    var x = x0;
    while (x <= x1) : (x += 1) {
        setRgbPixel(rgb, w, x, y0);
        setRgbPixel(rgb, w, x, y1);
    }
    var y = y0;
    while (y <= y1) : (y += 1) {
        setRgbPixel(rgb, w, x0, y);
        setRgbPixel(rgb, w, x1, y);
    }
}

fn dumpPPMWithBoxes(path: [*:0]const u8, rgb: []const u8, w: usize, h: usize, boxes: []const e.Box) void {
    const n = w * h * 3;
    if (n > g_dump_anchor_buf.len or rgb.len < n) return;
    @memcpy(g_dump_anchor_buf[0..n], rgb[0..n]);
    for (boxes) |box| drawBoxOnRgb(g_dump_anchor_buf[0..n], w, h, box);
    dumpPPM(path, g_dump_anchor_buf[0..n], w, h);
}

fn maybeDumpFrame(dst: [*]const u8, stride: usize, w: usize, h: usize) void {
    if (g_dump_every == 0) return;
    if (w * h * 3 > g_dumpbuf.len) return; // window bigger than the dump buffer
    g_dump_i += 1;
    if (g_dump_i % g_dump_every != 0) return;
    if (g_dump_seq >= 99) return;
    var name: [64]u8 = undefined;
    const s = std.fmt.bufPrint(&name, "/data/qnxgui/shot_{d:0>5}.ppm", .{g_dump_seq}) catch return;
    if (s.len + 1 >= name.len) return;
    name[s.len] = 0;
    g_dump_seq += 1;
    const fd = std.posix.openatZ(std.posix.AT.FDCWD, @ptrCast(&name), .{ .ACCMODE = .WRONLY, .CREAT = true, .TRUNC = true }, 0o644) catch return;
    defer _ = std.c.close(fd);
    var hdr: [32]u8 = undefined;
    const hh = std.fmt.bufPrint(&hdr, "P6\n{d} {d}\n255\n", .{ w, h }) catch return;
    _ = std.c.write(fd, hh.ptr, hh.len);
    var o: usize = 0;
    var y: usize = 0;
    while (y < h) : (y += 1) {
        var x: usize = 0;
        while (x < w) : (x += 1) {
            const d = y * stride + x * 4;
            g_dumpbuf[o] = dst[d];
            g_dumpbuf[o + 1] = dst[d + 1];
            g_dumpbuf[o + 2] = dst[d + 2];
            o += 3;
        }
    }
    _ = std.c.write(fd, (g_dumpbuf[0..]).ptr, o);
}

//MARK: - NanoTrack V3 tracker always runs on the main thread and its nano so it doesnt matter lol

fn clearTrackers() void {
    var i: usize = 0;
    while (i < g_n_vt) : (i += 1) {
        if (g_vtracks[i].st.zf.len > 0) std.heap.c_allocator.free(g_vtracks[i].st.zf);
        g_vtracks[i].st.zf = &.{};
    }
    g_n_vt = 0; //TODO Free every tracker's template buffer.
}

const TrackImage = struct { w: usize, h: usize, len: usize };
const TrackFrame = struct { bytes: []const u8, w: usize, h: usize, time_ns: u64 };

fn resizeTrackRGB(dst: []u8, rgb: []const u8, w: usize, h: usize) TrackImage {
    if (w == 0 or h == 0) return .{ .w = 0, .h = 0, .len = 0 };
    const wf: f32 = @floatFromInt(w);
    const hf: f32 = @floatFromInt(h);
    const sx = @as(f32, @floatFromInt(TRACK_FRAME_W)) / wf;
    const sy = @as(f32, @floatFromInt(TRACK_FRAME_H)) / hf;
    const scale = @min(1.0, @min(sx, sy));
    const tw = @max(1, @as(usize, @intFromFloat(@floor(wf * scale + 0.5))));
    const th = @max(1, @as(usize, @intFromFloat(@floor(hf * scale + 0.5))));
    const len = tw * th * 3;
    if (tw == w and th == h) {
        @memcpy(dst[0..len], rgb[0..len]);
        return .{ .w = tw, .h = th, .len = len };
    }

    var oy: usize = 0;
    while (oy < th) : (oy += 1) {
        const y0 = oy * h / th;
        const y1 = @max(y0 + 1, (oy + 1) * h / th);
        var ox: usize = 0;
        while (ox < tw) : (ox += 1) {
            const x0 = ox * w / tw;
            const x1 = @max(x0 + 1, (ox + 1) * w / tw);
            var sum = [3]usize{ 0, 0, 0 };
            var n: usize = 0;
            var sy0 = y0;
            while (sy0 < y1) : (sy0 += 1) {
                var sx0 = x0;
                while (sx0 < x1) : (sx0 += 1) {
                    const p = (sy0 * w + sx0) * 3;
                    sum[0] += rgb[p];
                    sum[1] += rgb[p + 1];
                    sum[2] += rgb[p + 2];
                    n += 1;
                }
            }
            const d = (oy * tw + ox) * 3;
            dst[d] = @intCast(sum[0] / n);
            dst[d + 1] = @intCast(sum[1] / n);
            dst[d + 2] = @intCast(sum[2] / n);
        }
    }
    return .{ .w = tw, .h = th, .len = len };
}

fn storeTrackHistory(gen: u32, time_ns: u64, image: []const u8, w: usize, h: usize) void {
    if (g_track_history_disabled) return;
    const len = w * h * 3;
    if (w == 0 or h == 0 or w > TRACK_FRAME_W or h > TRACK_FRAME_H or len > TRACK_FRAME_BYTES or image.len < len) return;
    if (g_track_history_stride != 0 and g_track_history_stride != len) {
        std.heap.c_allocator.free(g_track_history_data);
        g_track_history_data = &.{};
        g_track_history_stride = 0;
        @memset(&g_track_history_meta, .{});
    }
    if (g_track_history_data.len == 0) {
        g_track_history_data = std.heap.c_allocator.alloc(u8, TRACK_HISTORY_CAP * len) catch {
            g_track_history_disabled = true;
            g_app.log.log(slog.Severity.warning, "cyclops: tracker frame history allocation failed; stale-anchor catch-up disabled", .{});
            return;
        };
        g_track_history_stride = len;
        @memset(&g_track_history_meta, .{});
    }
    const slot: usize = @as(usize, @intCast(gen)) % TRACK_HISTORY_CAP;
    const dst = g_track_history_data[slot * g_track_history_stride ..][0..len];
    @memcpy(dst, image[0..len]);
    g_track_history_meta[slot] = .{ .valid = true, .gen = gen, .time_ns = time_ns, .w = w, .h = h, .len = len };
}

fn trackHistoryFrame(gen: u32) ?TrackFrame {
    if (g_track_history_data.len == 0) return null;
    const slot: usize = @as(usize, @intCast(gen)) % TRACK_HISTORY_CAP;
    const meta = g_track_history_meta[slot];
    if (!meta.valid or meta.gen != gen or meta.len == 0) return null;
    const bytes = g_track_history_data[slot * g_track_history_stride ..][0..meta.len];
    return .{ .bytes = bytes, .w = meta.w, .h = meta.h, .time_ns = meta.time_ns };
}

fn seedNanoTrack(vt: *e.vis.Tracker, anchor_img: []const u8, W: usize, H: usize, b: e.Box, t_s: f32, query_generation: u32, color_vehicle: bool) ?VTrack {
    const wf: f32 = @floatFromInt(W);
    const hf: f32 = @floatFromInt(H);
    const seed = if (color_vehicle)
        track_geometry.paddedVehicleSeed(.{ .x = b.x, .y = b.y, .w = b.w, .h = b.h })
    else
        track_geometry.CenterBox{ .x = b.x, .y = b.y, .w = b.w, .h = b.h };
    const bw = seed.w * wf;
    const bh = seed.h * hf;
    if (bw < 8 or bh < 8) return null;
    const px = seed.x * wf - bw / 2;
    const py = seed.y * hf - bh / 2;
    const st = e.vis.initTemplate(vt, anchor_img, W, H, px, py, bw, bh, std.heap.c_allocator) catch return null;
    return .{
        .st = st,
        .active = true,
        .t_s = t_s,
        .conf = 0,
        .cx = seed.x,
        .cy = seed.y,
        .w = seed.w,
        .h = seed.h,
        .catchup = color_vehicle,
        .query_generation = query_generation,
    };
}

//FIXME Matched NanoTrack states stay at current positions instead of snapping back to the old detector frame
fn reinitTrackers(anchor_img: []const u8, W: usize, H: usize, boxes: []const e.Box, t_s: f32, query_generation: u32, query: []const u8) void {
    const vt = g_vt orelse return;
    const wf: f32 = @floatFromInt(W);
    const hf: f32 = @floatFromInt(H);
    const now = nowNs();
    const now_s = if (now > g_t0_ns) @as(f32, @floatFromInt(now - g_t0_ns)) / 1e9 else t_s;
    const latency_s = @max(0.0, now_s - t_s);
    const old_n = g_n_vt;
    var used: [MAX_VT]bool = @splat(false);
    var replaced: [MAX_VT]bool = @splat(false);
    var next: [MAX_VT]VTrack = @splat(VTrack{});
    var next_n: usize = 0;

    for (boxes) |b| {
        if (next_n >= MAX_VT) break;
        if (!track_geometry.validNormalizedBox(.{ .x = b.x, .y = b.y, .w = b.w, .h = b.h })) continue;
        const bw = b.w * wf;
        const bh = b.h * hf;
        if (bw < 8 or bh < 8) continue;
        const diag = @sqrt(b.w * b.w + b.h * b.h);
        const gate = std.math.clamp(0.7 * diag + 0.035 * @min(latency_s, 3.0), 0.07, 0.22);
        var best_idx: ?usize = null;
        var best_dist = gate;
        for (g_vtracks[0..old_n], 0..) |old, oi| {
            if (used[oi] or !old.active or old.conf < TRACK_CONF_MIN) continue;
            const dx = (old.cx - old.vx * latency_s) - b.x;
            const dy = (old.cy - old.vy * latency_s) - b.y;
            const dist = @sqrt(dx * dx + dy * dy);
            if (dist < best_dist) {
                best_idx = oi;
                best_dist = dist;
            }
        }
        if (best_idx) |oi| {
            used[oi] = true;
            if (track_geometry.isColorQualifiedVehicleQuery(query) and g_vtracks[oi].query_generation != query_generation) {
                if (seedNanoTrack(vt, anchor_img, W, H, b, t_s, query_generation, true)) |seeded| {
                    replaced[oi] = true;
                    next[next_n] = seeded;
                    next[next_n].vx = g_vtracks[oi].vx;
                    next[next_n].vy = g_vtracks[oi].vy;
                    next_n += 1;
                    continue;
                }
            }
            next[next_n] = g_vtracks[oi];
            next[next_n].t_s = t_s;
            next[next_n].catchup = false;
            next[next_n].query_generation = query_generation;
            next_n += 1;
            continue;
        }

        if (seedNanoTrack(vt, anchor_img, W, H, b, t_s, query_generation, track_geometry.isColorQualifiedVehicleQuery(query))) |seeded| {
            next[next_n] = seeded;
            next_n += 1;
        }
    }

    for (g_vtracks[0..old_n], 0..) |old, oi| {
        if ((!used[oi] or replaced[oi]) and old.st.zf.len > 0) std.heap.c_allocator.free(old.st.zf);
    }
    g_vtracks = next;
    g_n_vt = next_n;
}

fn updateVTrack(vt: *VTrack, r: e.vis.TrackResult, W: usize, H: usize, now: u64) void {
    if (!std.math.isFinite(r.x) or !std.math.isFinite(r.y) or !std.math.isFinite(r.w) or !std.math.isFinite(r.h) or !std.math.isFinite(r.score) or r.w < 8 or r.h < 8 or r.w > @as(f32, @floatFromInt(W)) * 1.2 or r.h > @as(f32, @floatFromInt(H)) * 1.2) {
        vt.conf = 0;
        vt.has_result = false;
        vt.last_ns = 0;
        return;
    }
    const wf: f32 = @floatFromInt(W);
    const hf: f32 = @floatFromInt(H);
    const nx = (r.x + r.w / 2) / wf;
    const ny = (r.y + r.h / 2) / hf;
    if (r.score < TRACK_CONF_MIN) {
        vt.conf = r.score;
        vt.has_result = true;
        vt.cx = nx;
        vt.cy = ny;
        vt.w = r.w / wf;
        vt.h = r.h / hf;
        vt.last_ns = 0;
        return;
    }
    if (vt.last_ns != 0 and now > vt.last_ns) {
        const dt = @as(f32, @floatFromInt(now - vt.last_ns)) / 1e9;
        if (dt > 0) {
            const svx = std.math.clamp((nx - vt.cx) / dt, -2.0, 2.0);
            const svy = std.math.clamp((ny - vt.cy) / dt, -2.0, 2.0);
            vt.vx = 0.65 * vt.vx + 0.35 * svx;
            vt.vy = 0.65 * vt.vy + 0.35 * svy;
        }
    }
    vt.conf = r.score;
    vt.has_result = true;
    vt.cx = nx;
    vt.cy = ny;
    vt.w = r.w / wf;
    vt.h = r.h / hf;
    vt.last_ns = now;
}

fn acceptTrackResult(vt: *VTrack, r: e.vis.TrackResult, W: usize, H: usize, now: u64) void {
    updateVTrack(vt, r, W, H, now);
}

//TODO Track a contiguous slice of the active trackers on one pool instance.
fn trackRange(pi: usize, ids: []const usize, lo: usize, hi: usize, img: []const u8, W: usize, H: usize, now: u64) void {
    const vt = g_vt_pool[pi] orelse return;
    var p = lo;
    while (p < hi) : (p += 1) {
        const i = ids[p];
        const r = e.vis.track(vt, &g_vtracks[i].st, img, W, H);
        acceptTrackResult(&g_vtracks[i], r, W, H, now);
    }
}

//TODO Run every active tracker on the current frame. Boxes are split across the tracker pool (one thread each) and joined before returning
fn trackStep(img: []const u8, W: usize, H: usize, now: u64) void {
    var ids: [MAX_VT]usize = undefined;
    var n: usize = 0;
    for (g_vtracks[0..g_n_vt], 0..) |track, i| {
        if (!track.active) continue;
        ids[n] = i;
        n += 1;
    }
    if (n == 0) return;
    if (g_batch_on) {
        const vt = g_vt_pool[0] orelse return;
        var states: [MAX_VT]e.vis.State = undefined;
        var results: [MAX_VT]e.vis.TrackResult = undefined;
        var base: usize = 0;
        while (base < n) {
            const count = @min(e.vis.BATCH_MAX, n - base);
            for (0..count) |j| states[j] = g_vtracks[ids[base + j]].st;
            e.vis.trackBatch(vt, img, W, H, states[0..count], results[0..count]);
            for (0..count) |j| {
                const i = ids[base + j];
                g_vtracks[i].st = states[j];
                acceptTrackResult(&g_vtracks[i], results[j], W, H, now);
            }
            base += count;
        }
        return;
    }
    const nthreads = @min(VT_POOL, n);
    if (nthreads <= 1) {
        trackRange(0, ids[0..n], 0, n, img, W, H, now);
        return;
    }
    var th: [VT_POOL]?std.Thread = @splat(null);
    var i: usize = 0;
    while (i < nthreads) : (i += 1) {
        const lo = i * n / nthreads;
        const hi = (i + 1) * n / nthreads;
        th[i] = std.Thread.spawn(.{ .stack_size = 4 * 1024 * 1024 }, trackRange, .{ i, ids[0..n], lo, hi, img, W, H, now }) catch null;
        if (th[i] == null) trackRange(i, ids[0..n], lo, hi, img, W, H, now);
    }
    i = 0;
    while (i < nthreads) : (i += 1) {
        if (th[i]) |t| t.join();
    }
}

//FIXME Catch up only trackers created from the stale detector anchor
fn trackCatchupStep(img: []const u8, W: usize, H: usize, now: u64) void {
    const vt = g_vt_pool[0] orelse return;
    var i: usize = 0;
    while (i < g_n_vt) : (i += 1) {
        if (!g_vtracks[i].catchup) continue;
        if (!g_vtracks[i].active) continue;
        const r = e.vis.track(vt, &g_vtracks[i].st, img, W, H);
        acceptTrackResult(&g_vtracks[i], r, W, H, now);
    }
}

fn replayTrackerHistory(anchor_gen: u32, current_gen: u32) void {
    const delta = current_gen -% anchor_gen;
    if (delta == 0 or g_track_history_data.len == 0) {
        for (g_vtracks[0..g_n_vt]) |*track| track.catchup = false;
        return;
    }
    var pending = false;
    for (g_vtracks[0..g_n_vt]) |track| pending = pending or (track.active and track.catchup);
    if (!pending) return;
    const first_offset: u32 = if (delta >= TRACK_HISTORY_CAP) delta - @as(u32, @intCast(TRACK_HISTORY_CAP - 1)) else 1;
    var offset = first_offset;
    while (offset <= delta) : (offset += 1) {
        const wanted_gen = anchor_gen +% offset;
        if (trackHistoryFrame(wanted_gen)) |frame| {
            trackCatchupStep(frame.bytes, frame.w, frame.h, frame.time_ns);
        }
    }
    for (g_vtracks[0..g_n_vt]) |*track| track.catchup = false;
}

fn render(rgb: []const u8, w: usize, h: usize, query: []const u8, input: []const u8, action: Action, refreshing: bool) void {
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
    const dims = windowSize();
    const ww = dims.w;
    const wh = dims.h;

    //FIXME Fill the whole window (letterbox background) and the source frame (w x h) into the window, preserving aspect, centred.
    fillRect(dst, stride, ww, wh, 0, 0, ww, wh, 0, 0, 0);

    var vw = ww;
    var vh = if (w != 0) ww * h / w else wh;
    if (vh > wh) {
        vh = wh;
        vw = if (h != 0) wh * w / h else ww;
    }
    const ox = (ww - vw) / 2;
    const oy = (wh - vh) / 2;

    var sxmap: [MAX_WIN_W]usize = undefined;
    var symap: [MAX_WIN_H]usize = undefined;
    if (vw <= sxmap.len and vh <= symap.len) {
        var x: usize = 0;
        while (x < vw) : (x += 1) sxmap[x] = if (vw != 0) (x * w / vw) * 3 else 0;
        var y: usize = 0;
        while (y < vh) : (y += 1) symap[y] = if (vh != 0) (y * h / vh) * w * 3 else 0;
        y = 0;
        while (y < vh) : (y += 1) {
            const srow = symap[y];
            const drow = (y + oy) * stride + ox * 4;
            x = 0;
            while (x < vw) : (x += 1) {
                const s = srow + sxmap[x];
                const d = drow + x * 4;
                // Screen's RGBA8888 path presents the red and blue channels swapped.
                // Convert only the display buffer; model snapshots stay RGB.
                dst[d] = rgb[s + 2];
                dst[d + 1] = rgb[s + 1];
                dst[d + 2] = rgb[s];
                dst[d + 3] = 255;
            }
        }
    }

    if (g_show_detection and !refreshing) {
        const age = detectionAgeSeconds();
        var bi: usize = 0;
        while (bi < g_det_n) : (bi += 1) {
            const bx = g_det_out[bi];
            drawBoxCol(dst, stride, ww, wh, ox, oy, vw, vh, bx, 255, 0, 255, DASH);
            var tagbuf: [128]u8 = undefined;
            const tagline = std.fmt.bufPrint(&tagbuf, "DETECTION: {s} | {d:.1}s | conf {d:.2}", .{ query, age, bx.score }) catch "";
            drawTag(dst, stride, ww, wh, bx, ox, oy, vw, vh, tagline, 255, 0, 255);
        }
    }

    g_n_vis = 0;
    if (query.len > 0 and !refreshing) {
        //TODO Candidate boxes: confident tracker boxes only.
        var cand: [MAX_VT]usize = undefined;
        var nc: usize = 0;
        var i: usize = 0;
        while (i < g_n_vt) : (i += 1) {
            if (g_vtracks[i].active and g_vtracks[i].conf >= TRACK_CONF_MIN) {
                cand[nc] = i;
                nc += 1;
            }
        }
        //TODO Highest confidence first (insertion sort; nc is tiny).
        var s: usize = 1;
        while (s < nc) : (s += 1) {
            const ci = cand[s];
            var b: usize = s;
            while (b > 0 and g_vtracks[cand[b - 1]].conf < g_vtracks[ci].conf) : (b -= 1) cand[b] = cand[b - 1];
            cand[b] = ci;
        }
        //FIXME Never paint more boxes than the detector reported (0 detections -> none) and drop overlaps so duplicate/drifted tracks cannot multiply.
        const cap: usize = if (g_det_n < 0) nc else @min(nc, @as(usize, @intCast(g_det_n)));
        for (cand[0..nc]) |ci| {
            if (g_n_vis >= cap) break;
            const bx = e.Box{ .x = g_vtracks[ci].cx, .y = g_vtracks[ci].cy, .h = g_vtracks[ci].h, .w = g_vtracks[ci].w, .score = 0 };
            var dup = false;
            for (g_vis[0..g_n_vis]) |kj| {
                const kb = e.Box{ .x = g_vtracks[kj].cx, .y = g_vtracks[kj].cy, .h = g_vtracks[kj].h, .w = g_vtracks[kj].w, .score = 0 };
                if (boxIou(bx, kb) > NMS_IOU) {
                    dup = true;
                    break;
                }
            }
            if (dup) continue;
            g_vis[g_n_vis] = ci;
            g_n_vis += 1;
        }
        for (g_vis[0..g_n_vis]) |ci| {
            const t = g_vtracks[ci];
            const bx = e.Box{ .x = t.cx, .y = t.cy, .h = t.h, .w = t.w, .score = 0 };
            drawBoxCol(dst, stride, ww, wh, ox, oy, vw, vh, bx, 0, 255, 200, 0);
            var tagbuf: [96]u8 = undefined;
            const tagline = std.fmt.bufPrint(&tagbuf, "TRACKING: {s} | {d:.2}", .{ query, t.conf }) catch "";
            drawTag(dst, stride, ww, wh, bx, ox, oy, vw, vh, tagline, 0, 255, 200);
        }
    }
    drawHud(dst, stride, ww, wh, query, input, action, refreshing);
    maybeDumpFrame(dst, stride, ww, wh);
    var rect = [4]i32{ 0, 0, @intCast(ww), @intCast(wh) };
    _ = screen_post_window(g_app.win, buf, 1, @ptrCast(&rect), 0);
}

//MARK: - async detect worker + tracking boxes post detection
fn clampUsize(v: isize, lo: usize, hi: usize) usize {
    if (v < 0) return lo;
    const u: usize = @intCast(v);
    if (u > hi) return hi;
    return u;
}

fn fillGray(gray: []u8, rgb: []const u8, w: usize, h: usize) void {
    if (w == 0 or h == 0) return;
    const s = if (g_trk_scale == 0) 1 else g_trk_scale;
    const gw = w / s;
    const gh = h / s;
    var gy: usize = 0;
    while (gy < gh) : (gy += 1) {
        var gx: usize = 0;
        while (gx < gw) : (gx += 1) {
            var rs: u32 = 0;
            var gs: u32 = 0;
            var bs: u32 = 0;
            var yy: usize = 0;
            while (yy < s) : (yy += 1) {
                const row = @min(gy * s + yy, h - 1) * w * 3;
                var xx: usize = 0;
                while (xx < s) : (xx += 1) {
                    const o = row + @min(gx * s + xx, w - 1) * 3;
                    rs += rgb[o];
                    gs += rgb[o + 1];
                    bs += rgb[o + 2];
                }
            }
            const cnt: u32 = @intCast(s * s);
            gray[gy * gw + gx] = @intCast((rs * 77 + gs * 150 + bs * 29) / (256 * cnt));
        }
    }
}

fn setTemplate(t: *Track, gray: []const u8, gw: usize, gh: usize, cx: isize, cy: isize, tw: usize, th: usize) void {
    const ox = clampUsize(cx - @as(isize, @intCast(tw / 2)), 0, gw - tw);
    const oy = clampUsize(cy - @as(isize, @intCast(th / 2)), 0, gh - th);
    const base = t.slot * TRK_PATCH_MAX * TRK_PATCH_MAX;
    var y: usize = 0;
    while (y < th) : (y += 1) {
        var x: usize = 0;
        while (x < tw) : (x += 1) {
            g_patch[base + y * TRK_PATCH_MAX + x] = gray[(oy + y) * gw + (ox + x)];
        }
    }
    t.tpx = tw;
    t.tpy = th;
    t.x = (@as(f32, @floatFromInt(ox)) + @as(f32, @floatFromInt(tw)) / 2.0) / @as(f32, @floatFromInt(gw));
    t.y = (@as(f32, @floatFromInt(oy)) + @as(f32, @floatFromInt(th)) / 2.0) / @as(f32, @floatFromInt(gh));
    templateStats(t);
}

fn templateStats(t: *Track) void {
    const base = t.slot * TRK_PATCH_MAX * TRK_PATCH_MAX;
    var sum: u64 = 0;
    var y: usize = 0;
    while (y < t.tpy) : (y += 1) {
        var x: usize = 0;
        while (x < t.tpx) : (x += 1) sum += g_patch[base + y * TRK_PATCH_MAX + x];
    }
    const n: f32 = @floatFromInt(t.tpx * t.tpy);
    const mean: f32 = @as(f32, @floatFromInt(sum)) / n;
    var dev: f32 = 0;
    y = 0;
    while (y < t.tpy) : (y += 1) {
        var x: usize = 0;
        while (x < t.tpx) : (x += 1) {
            const v: f32 = @floatFromInt(g_patch[base + y * TRK_PATCH_MAX + x]);
            const d = v - mean;
            dev += d * d;
        }
    }
    t.tmean = mean;
    t.tnorm = dev;
}

fn nccAt(gray: []const u8, gw: usize, gh: usize, t: *const Track, ox: isize, oy: isize) f32 {
    if (ox < 0 or oy < 0) return -1;
    const x0: usize = @intCast(ox);
    const y0: usize = @intCast(oy);
    if (x0 + t.tpx > gw or y0 + t.tpy > gh) return -1;
    const base = t.slot * TRK_PATCH_MAX * TRK_PATCH_MAX;
    var sum_i: u64 = 0;
    var sum_ii: u64 = 0;
    var cross: f32 = 0;
    var y: usize = 0;
    while (y < t.tpy) : (y += 1) {
        var x: usize = 0;
        while (x < t.tpx) : (x += 1) {
            const iv: u32 = gray[(y0 + y) * gw + (x0 + x)];
            sum_i += iv;
            sum_ii += @as(u64, iv) * @as(u64, iv);
            const tv: f32 = @floatFromInt(g_patch[base + y * TRK_PATCH_MAX + x]);
            cross += (tv - t.tmean) * @as(f32, @floatFromInt(iv));
        }
    }
    const n: f32 = @floatFromInt(t.tpx * t.tpy);
    const mean_i: f32 = @as(f32, @floatFromInt(sum_i)) / n;
    const var_i: f32 = @as(f32, @floatFromInt(sum_ii)) - n * mean_i * mean_i;
    const den = @sqrt(t.tnorm * var_i);
    if (den <= 1e-6) return 0;
    // numerator = sum((T - mT)(I - mI)) = sum((T - mT) I) since sum(T - mT) = 0
    return cross / den;
}

fn parabPeak(s0: f32, s1: f32, s2: f32) f32 {
    const den = s0 - 2.0 * s1 + s2;
    if (@abs(den) < 1e-6) return 0;
    return std.math.clamp(0.5 * (s0 - s2) / den, -0.5, 0.5);
}

fn refreshTemplate(t: *Track, gray: []const u8, gw: usize, gh: usize) void {
    const cx: isize = @intFromFloat(t.x * @as(f32, @floatFromInt(gw)));
    const cy: isize = @intFromFloat(t.y * @as(f32, @floatFromInt(gh)));
    const ox = clampUsize(cx - @as(isize, @intCast(t.tpx / 2)), 0, gw - t.tpx);
    const oy = clampUsize(cy - @as(isize, @intCast(t.tpy / 2)), 0, gh - t.tpy);
    const base = t.slot * TRK_PATCH_MAX * TRK_PATCH_MAX;
    var y: usize = 0;
    while (y < t.tpy) : (y += 1) {
        var x: usize = 0;
        while (x < t.tpx) : (x += 1) {
            const nv: f32 = @floatFromInt(gray[(oy + y) * gw + (ox + x)]);
            const ov: f32 = @floatFromInt(g_patch[base + y * TRK_PATCH_MAX + x]);
            const bv = ov * (1.0 - TMPL_EMA) + nv * TMPL_EMA;
            g_patch[base + y * TRK_PATCH_MAX + x] = @intFromFloat(std.math.clamp(bv, 0, 255) + 0.5);
        }
    }
    templateStats(t);
}

fn anchorTrack(t: *Track, anchor_gray: []const u8, gw: usize, gh: usize, b: e.Box, lat: f32, pvx: f32, pvy: f32, serial: u32) void {
    const s = if (g_trk_scale == 0) 1 else g_trk_scale;
    const min_trk: usize = @max(TRK_MIN_SRC / s, 3);
    var tw: usize = @intFromFloat(b.w * @as(f32, @floatFromInt(gw)) + 0.5);
    var th: usize = @intFromFloat(b.h * @as(f32, @floatFromInt(gh)) + 0.5);
    tw = std.math.clamp(tw, min_trk, TRK_PATCH_MAX);
    th = std.math.clamp(th, min_trk, TRK_PATCH_MAX);
    const cx: isize = @intFromFloat(b.x * @as(f32, @floatFromInt(gw)));
    const cy: isize = @intFromFloat(b.y * @as(f32, @floatFromInt(gh)));
    setTemplate(t, anchor_gray, gw, gh, cx, cy, tw, th);

    t.ax = t.x; // anchor-time centre (setTemplate put us there)
    t.ay = t.y;
    t.lat = lat;
    t.w = b.w;
    t.h = b.h;
    t.det_serial = serial;
    t.miss = 0;
    t.conf = 0;

    const vx0 = if (t.age > 0 and (t.vx != 0 or t.vy != 0)) t.vx else pvx;
    const vy0 = if (t.age > 0 and (t.vx != 0 or t.vy != 0)) t.vy else pvy;
    t.vx = vx0;
    t.vy = vy0;
    t.age = 0;
    if (lat > 0 and (vx0 != 0 or vy0 != 0)) {
        const gwf: f32 = @floatFromInt(gw);
        const ghf: f32 = @floatFromInt(gh);
        const halfw: f32 = @as(f32, @floatFromInt(t.tpx)) / 2.0;
        const halfh: f32 = @as(f32, @floatFromInt(t.tpy)) / 2.0;
        t.x = std.math.clamp(t.x + lat * vx0, halfw / gwf, 1.0 - halfw / gwf);
        t.y = std.math.clamp(t.y + lat * vy0, halfh / ghf, 1.0 - halfh / ghf);
    }
}

//TODO Create a new track for a detector box (see anchorTrack).
fn seedTrack(anchor_gray: []const u8, gw: usize, gh: usize, b: e.Box, lat: f32, pvx: f32, pvy: f32, serial: u32) bool {
    if (g_n_tracks >= TRK_MAX) return false;
    const slot = g_n_tracks;
    g_tracks[slot] = Track{ .slot = slot };
    anchorTrack(&g_tracks[slot], anchor_gray, gw, gh, b, lat, pvx, pvy, serial);
    g_n_tracks += 1;
    return true;
}

fn refreshFromAnchor(t: *Track, anchor_gray: []const u8, gw: usize, gh: usize, b: e.Box, serial: u32) void {
    const s = if (g_trk_scale == 0) 1 else g_trk_scale;
    const min_trk: usize = @max(TRK_MIN_SRC / s, 3);
    var tw: usize = @intFromFloat(b.w * @as(f32, @floatFromInt(gw)) + 0.5);
    var th: usize = @intFromFloat(b.h * @as(f32, @floatFromInt(gh)) + 0.5);
    tw = std.math.clamp(tw, min_trk, TRK_PATCH_MAX);
    th = std.math.clamp(th, min_trk, TRK_PATCH_MAX);
    const cx: isize = @intFromFloat(b.x * @as(f32, @floatFromInt(gw)));
    const cy: isize = @intFromFloat(b.y * @as(f32, @floatFromInt(gh)));
    const px = t.x;
    const py = t.y;
    setTemplate(t, anchor_gray, gw, gh, cx, cy, tw, th);
    t.x = px;
    t.y = py;
    t.w = b.w;
    t.h = b.h;
    t.det_serial = serial;
    t.miss = 0;
}

fn trackAssociate(anchor_rgb: []const u8, aw: usize, ah: usize, boxes: []const e.Box, n: usize, latency: u32, serial: u32) void {
    const s = if (g_trk_scale == 0) 1 else g_trk_scale;
    const gw = aw / s;
    const gh = ah / s;
    if (gw == 0 or gh == 0 or n == 0) return;

    fillGray(g_gray[0 .. gw * gh], anchor_rgb, aw, ah);
    const gray = g_gray[0 .. gw * gh];
    var used: [TRK_MAX]bool = @splat(false);
    const gate: f32 = 0.20; // normalized centre distance, at the anchor time
    const seed_gate: f32 = 0.10; // don't spawn a new track inside this of any track
    const lat: f32 = @floatFromInt(@min(latency, 240));

    var pvx: f32 = 0;
    var pvy: f32 = 0;
    var np: f32 = 0;
    var k: usize = 0;
    while (k < g_n_tracks) : (k += 1) {
        if (g_tracks[k].age == 0 or g_tracks[k].miss > 0) continue;
        pvx += g_tracks[k].vx;
        pvy += g_tracks[k].vy;
        np += 1;
    }
    if (np > 0) {
        pvx /= np;
        pvy /= np;
    }
    var d: usize = 0;
    while (d < n) : (d += 1) {
        const b = boxes[d];
        var bi: isize = -1;
        var bd: f32 = gate;
        var i: usize = 0;
        while (i < g_n_tracks) : (i += 1) {
            if (used[i]) continue;
            const t = g_tracks[i];
            // Predicted track centre back at the anchor time (t - latency*vel).
            const dx = (t.x - lat * t.vx) - b.x;
            const dy = (t.y - lat * t.vy) - b.y;
            const dist = @sqrt(dx * dx + dy * dy);
            if (dist < bd) {
                bd = dist;
                bi = @intCast(i);
            }
        }
        if (bi >= 0) {
            const idx: usize = @intCast(bi);
            used[idx] = true;
            // Refresh the template from the detection but keep the track's position
            // (see refreshFromAnchor) — no wide re-acquire.
            refreshFromAnchor(&g_tracks[idx], gray, gw, gh, b, serial);
        } else {
            // Only seed if no existing track (matched or not) already covers this
            // detection, else multiple/overlapping detections for one object would
            // each spawn a duplicate box.
            var near = false;
            var ci: usize = 0;
            while (ci < g_n_tracks) : (ci += 1) {
                const t2 = g_tracks[ci];
                const ex = (t2.x - lat * t2.vx) - b.x;
                const ey = (t2.y - lat * t2.vy) - b.y;
                if (@sqrt(ex * ex + ey * ey) < seed_gate) {
                    near = true;
                    break;
                }
            }
            if (!near) {
                if (seedTrack(gray, gw, gh, b, lat, pvx, pvy, serial)) used[g_n_tracks - 1] = true;
            }
        }
    }
}

fn removeTrack(i: usize) void {
    const last = g_n_tracks - 1;
    if (i != last) {
        g_tracks[i] = g_tracks[last];
        const np = TRK_PATCH_MAX * TRK_PATCH_MAX;
        const di = i * np;
        const si = last * np;
        @memcpy(g_patch[di .. di + np], g_patch[si .. si + np]);
        g_tracks[i].slot = i;
    }
    g_n_tracks -= 1;
}

const Match = struct { best: f32, bx: isize, by: isize };

fn searchBest(gray: []const u8, gw: usize, gh: usize, t: *const Track, ccx: isize, ccy: isize, R: isize, step: isize) Match {
    const st: isize = if (step < 1) 1 else step;
    const half_x = @as(isize, @intCast(t.tpx / 2));
    const half_y = @as(isize, @intCast(t.tpy / 2));
    var best: f32 = -2;
    var bx: isize = ccx;
    var by: isize = ccy;
    var dy: isize = -R;
    while (dy <= R) : (dy += st) {
        var dx: isize = -R;
        while (dx <= R) : (dx += st) {
            const sc = nccAt(gray, gw, gh, t, ccx + dx - half_x, ccy + dy - half_y);
            if (sc > best) {
                best = sc;
                bx = ccx + dx;
                by = ccy + dy;
            }
        }
    }
    return .{ .best = best, .bx = bx, .by = by };
}

//TODO predict with velocity, NCC-match a small window, sub-pixel refine, EMA-smooth, refresh/coast, then drop tracks that have failed to lock for MISS_MAX frames.
fn trackerStep(rgb: []const u8, w: usize, h: usize) void {
    const s = if (g_trk_scale == 0) 1 else g_trk_scale;
    const gw = w / s;
    const gh = h / s;
    if (gw == 0 or gh == 0) return;
    fillGray(g_gray[0 .. gw * gh], rgb, w, h);
    const gray = g_gray[0 .. gw * gh];
    const gwf: f32 = @floatFromInt(gw);
    const ghf: f32 = @floatFromInt(gh);
    const r_norm: isize = @max(@as(isize, @intCast(TRK_R_SRC / s)), 2);
    const r_acq: isize = @max(@as(isize, @intCast(TRK_R_ACQ_SRC / s)), r_norm);
    var i: usize = 0;
    while (i < g_n_tracks) : (i += 1) {
        const t = &g_tracks[i];
        if (t.tpx == 0 or t.tpy == 0) {
            t.miss = MISS_MAX + 1;
            continue;
        }
        const halfw: f32 = @as(f32, @floatFromInt(t.tpx)) / 2.0;
        const halfh: f32 = @as(f32, @floatFromInt(t.tpy)) / 2.0;
        const pcx: f32 = std.math.clamp((t.x + t.vx) * gwf, halfw, gwf - halfw);
        const pcy: f32 = std.math.clamp((t.y + t.vy) * ghf, halfh, ghf - halfh);
        const ccx: isize = @intFromFloat(pcx);
        const ccy: isize = @intFromFloat(pcy);
        const acquiring = (t.age == 0 and t.miss == 0);
        var best: f32 = -2;
        var bx: isize = ccx;
        var by: isize = ccy;
        if (acquiring) {
            //TODO First frame after a (re)anchor and coarse-to-fine wide acquire so detection found without an O(r^2) full-res sweep.
            const coarse = searchBest(gray, gw, gh, t, ccx, ccy, r_acq, TRK_ACQ_STEP);
            const fine = searchBest(gray, gw, gh, t, coarse.bx, coarse.by, TRK_ACQ_STEP + 1, 1);
            best = fine.best;
            bx = fine.bx;
            by = fine.by;
        } else {
            const R: isize = if (t.miss > 0) r_norm * 2 else r_norm;
            const m = searchBest(gray, gw, gh, t, ccx, ccy, R, 1);
            best = m.best;
            bx = m.bx;
            by = m.by;
        }
        if (best < TRACK_CONF_MIN) {
            t.x = std.math.clamp(t.x + t.vx, halfw / gwf, 1.0 - halfw / gwf);
            t.y = std.math.clamp(t.y + t.vy, halfh / ghf, 1.0 - halfh / ghf);
            t.conf = if (best > 0) best else 0;
            t.miss += 1;
            t.vx *= 0.85;
            t.vy *= 0.85;
            continue;
        }
        //TODO Sub-pixel refinement from the NCC peak and its 4 neighbours.
        const ptx = -@as(isize, @intCast(t.tpx / 2));
        const pty = -@as(isize, @intCast(t.tpy / 2));
        const sx0 = nccAt(gray, gw, gh, t, bx - 1 + ptx, by + pty);
        const sx2 = nccAt(gray, gw, gh, t, bx + 1 + ptx, by + pty);
        const sy0 = nccAt(gray, gw, gh, t, bx + ptx, by - 1 + pty);
        const sy2 = nccAt(gray, gw, gh, t, bx + ptx, by + 1 + pty);
        const dxs = parabPeak(sx0, best, sx2);
        const dys = parabPeak(sy0, best, sy2);
        const ncx = (@as(f32, @floatFromInt(bx)) + dxs) / gwf;
        const ncy = (@as(f32, @floatFromInt(by)) + dys) / ghf;

        if (acquiring) {
            if (t.lat > 0.5) {
                t.vx = (ncx - t.ax) / t.lat;
                t.vy = (ncy - t.ay) / t.lat;
            }
        } else {
            t.vx = VEL_EMA * t.vx + (1.0 - VEL_EMA) * (ncx - t.x);
            t.vy = VEL_EMA * t.vy + (1.0 - VEL_EMA) * (ncy - t.y);
        }
        t.x = ncx;
        t.y = ncy;
        t.conf = best;
        t.miss = 0;
        t.age +%= 1;
        if (g_tmpl_refresh and best > 0.85) refreshTemplate(t, gray, gw, gh);
    }
    //TODO Drop tracks that never re-locked or that the detector has not re-confirmed
    var j: usize = 0;
    while (j < g_n_tracks) {
        const t = g_tracks[j];
        const stale = (g_det_serial -% t.det_serial) >= 2;
        if (t.miss > MISS_MAX or stale) removeTrack(j) else j += 1;
    }
}

fn sleepMs(ms: u64) void {
    var ts = std.c.timespec{ .sec = @intCast(ms / 1000), .nsec = @intCast((ms % 1000) * 1_000_000) };
    _ = std.c.nanosleep(&ts, null);
}

fn nowNs() u64 {
    var tv: std.c.timeval = undefined;
    if (std.c.gettimeofday(&tv, null) != 0) return 0;
    return @as(u64, @intCast(tv.sec)) * std.time.ns_per_s + @as(u64, @intCast(tv.usec)) * std.time.ns_per_us;
}

fn detectionAgeSeconds() f32 {
    const done = g_det_done_ns.load(.acquire);
    if (done == 0) return 0;
    const now = nowNs();
    return if (now > done) @as(f32, @floatFromInt(now - done)) / 1e9 else 0;
}

//TODO just a profiler to accumulate tracker cost/confidence once per ~2s log FPS + tracker ms to resolve patch size/detection tradeoff
fn profileTick(track_ns: u64, n_tracks: usize, conf_sum: f64) void {
    g_prof_frames += 1;
    g_prof_track_ns += track_ns;
    g_prof_conf_sum += conf_sum;
    g_prof_tracks += n_tracks;
    const now = nowNs();
    if (g_prof_last_ns == 0) {
        g_prof_last_ns = now;
        return;
    }
    if (now - g_prof_last_ns < 2 * std.time.ns_per_s) return;
    const dt: f64 = @floatFromInt(now - g_prof_last_ns);
    const frames: f64 = @floatFromInt(g_prof_frames);
    const fps = frames * 1e9 / dt;
    const trk_ms = @as(f64, @floatFromInt(g_prof_track_ns)) / 1e6 / frames;
    const avg_conf = if (g_prof_tracks == 0) 0 else g_prof_conf_sum / @as(f64, @floatFromInt(g_prof_tracks));
    const avg_tracks = @divTrunc(g_prof_tracks, g_prof_frames);
    g_app.log.log(slog.Severity.info, "cyclops: fps={d:.1} trk={d:.2}ms tracks={d} conf={d:.2} scale={d}", .{
        fps, trk_ms, avg_tracks, avg_conf, g_trk_scale,
    });
    g_prof_frames = 0;
    g_prof_track_ns = 0;
    g_prof_conf_sum = 0;
    g_prof_tracks = 0;
    g_prof_last_ns = now;
}

fn detectWorker() void {
    var seen: u32 = 0;
    while (true) {
        var qz: [65]u8 = undefined;
        var w: usize = 0;
        var h: usize = 0;
        var query_gen: u32 = 0;
        var frame_gen: u32 = 0;
        var frame_time_ns: u64 = 0;
        var go = false;
        lockMutex(&g_det_mutex);
        if (g_det_req != seen) {
            seen = g_det_req;
            w = g_det_w;
            h = g_det_h;
            qz = g_det_qz;
            query_gen = g_det_submit_query_gen;
            frame_gen = g_det_submit_gen;
            frame_time_ns = g_det_submit_time_ns;
            go = true;
        }
        g_det_mutex.unlock();
        if (!go) {
            sleepMs(2);
            continue;
        }

        var boxes: [64]e.Box = undefined;
        const detect_started_ns = nowNs();

        lockEngine();

        const nd = e.cyclops_detect(g_app.falcon, &g_det_frame, w, h, @ptrCast(&qz), &boxes, boxes.len, 96);
        g_engine_lock.unlock();
        const detect_ended_ns = nowNs();
        const detect_elapsed_ns = if (detect_ended_ns > detect_started_ns) detect_ended_ns - detect_started_ns else 1_000_000;
        const detect_seconds: f32 = @as(f32, @floatFromInt(detect_elapsed_ns)) / 1e9;
        g_app.log.log(slog.Severity.info, "cyclops: detect query=\"{s}\" boxes={d} latency={d:.2}s rate={d:.2} fps", .{
            std.mem.sliceTo(&qz, 0), nd, detect_seconds, 1.0 / detect_seconds,
        });
        if (g_dump_src_every != 0 and g_dump_src_seq < 100 and (g_dump_src_seq % g_dump_src_every) == 0) {
            const nn: usize = if (nd > 0) @intCast(nd) else 0;
            var anchor_name: [64]u8 = undefined;
            const anchor_path = std.fmt.bufPrint(&anchor_name, "/data/qnxgui/anchor_{d:0>5}.ppm", .{g_dump_src_seq}) catch "";
            if (anchor_path.len + 1 < anchor_name.len) {
                anchor_name[anchor_path.len] = 0;
                const n3 = w * h * 3;
                if (n3 <= g_det_frame.len) {
                    dumpPPM(@ptrCast(&anchor_name), g_det_frame[0..n3], w, h);
                    var detected_name: [64]u8 = undefined;
                    const detected_path = std.fmt.bufPrint(&detected_name, "/data/qnxgui/detected_{d:0>5}.ppm", .{g_dump_src_seq}) catch "";
                    if (detected_path.len + 1 < detected_name.len) {
                        detected_name[detected_path.len] = 0;
                        dumpPPMWithBoxes(@ptrCast(&detected_name), g_det_frame[0..n3], w, h, boxes[0..nn]);
                    }
                }
            }
            g_app.log.log(slog.Severity.info, "cyclops: ANCHOR {d} gen={d} q={s} n={d}", .{ g_dump_src_seq, frame_gen, std.mem.sliceTo(&qz, 0), nd });
            var li: usize = 0;
            while (li < nn) : (li += 1) {
                const b = boxes[li];
                g_app.log.log(slog.Severity.info, "cyclops: BOXES {d} {d:.4} {d:.4} {d:.4} {d:.4}", .{ g_dump_src_seq, b.x, b.y, b.w, b.h });
            }
        }
        g_dump_src_seq += 1;
        lockMutex(&g_det_mutex);
        g_det_out = boxes;
        g_det_n = nd;
        g_det_frame_idx = frame_gen;
        g_det_qz_done = qz;
        g_det_done_query_gen = query_gen;
        g_det_time_s = if (frame_time_ns > g_t0_ns) @as(f32, @floatFromInt(frame_time_ns - g_t0_ns)) / 1e9 else 0;
        g_det_done_ns.store(detect_ended_ns, .release);
        g_det_result +%= 1;
        g_det_busy = false;
        g_det_mutex.unlock();
    }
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

    const filecam = (b.frametype == 31);
    const roff: usize = if (filecam) 1 else 0;
    const ro: usize = roff;
    const go: usize = roff + 1;
    const bo: usize = roff + 2;
    if (!g_vf_logged) {
        g_vf_logged = true;
        g_app.log.log(slog.Severity.info, "cyclops: vf frametype={d} stride={d} {d}x{d}", .{ b.frametype, b.stride, w, h });
    }
    lockMutex(&g_frame_lock);
    var y: usize = 0;
    while (y < h) : (y += 1) {
        var x: usize = 0;
        while (x < w) : (x += 1) {
            const s = y * stride + x * 4;
            const d = (y * w + x) * 3;
            g_frame[d] = fb[s + ro];
            g_frame[d + 1] = fb[s + go];
            g_frame[d + 2] = fb[s + bo];
        }
    }
    g_frame_w = w;
    g_frame_h = h;
    g_frame_len = n_px * 3;
    g_frame_time_ns = nowNs();
    g_frame_lock.unlock();
    _ = @atomicRmw(u32, &g_frame_gen, .Add, 1, .release);
    // XXX do not call camera_return_buffer here since Camera Library's callback wrapper returns buffer after this..calling it also makes library's return fail with EINVAL and starves the pool.
}

//MARK: - instruction parsing (background worker; results committed on main)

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

fn makeInstructionResult(query: []const u8, action: []const u8, message: []const u8) InstructionResult {
    var result = InstructionResult{};
    result.action = if (std.mem.eql(u8, action, "alert"))
        .alert
    else if (std.mem.eql(u8, action, "clear"))
        .clear
    else
        .highlight;
    const q = trim(query);
    if (result.action != .clear and q.len > 0) {
        result.query_len = @min(q.len, result.query.len - 1);
        @memcpy(result.query[0..result.query_len], q[0..result.query_len]);
    }
    result.message_len = @min(message.len, result.message.len);
    @memcpy(result.message[0..result.message_len], message[0..result.message_len]);
    return result;
}

fn applyInstruction(parsed: InstructionResult) void {
    lockMutex(&g_app.mutex);
    if (parsed.generation != g_app.request_generation) {
        g_app.mutex.unlock();
        return;
    }
    g_app.query_z = parsed.query;
    g_app.query_len = parsed.query_len;
    g_app.action = parsed.action;
    g_app.query_generation = parsed.generation;
    g_app.parsing_instruction = false;
    g_app.refreshing = (parsed.action != .clear and parsed.query_len > 0);
    @memset(&g_app.alert_msg, 0);
    @memcpy(g_app.alert_msg[0..parsed.message_len], parsed.message[0..parsed.message_len]);
    g_app.alert_len = parsed.message_len;
    g_app.mutex.unlock();

    g_refresh_spin = 0;
    g_alert_armed = true;

    if (parsed.action == .clear or parsed.query_len == 0) {
        g_n_tracks = 0;
        clearTrackers(); //FIXME clear tracking onlty on clear or on blank query keep all trackers otherwise
    }
    lockMutex(&g_det_mutex);
    g_det_n = 0;
    g_det_mutex.unlock();
    g_app.log.log(slog.Severity.info, "cyclops: instruction -> {s} \"{s}\"", .{
        @tagName(parsed.action), parsed.query[0..parsed.query_len],
    });
}

fn wordIn(s: []const u8, w: []const u8) bool {
    return std.mem.indexOf(u8, s, w) != null;
}

//FIXME Cheap keyword fallback so "clear tracking" / "remove boxes" just work no LFM
fn isClearInstruction(text: []const u8) bool {
    var lb: [96]u8 = undefined;
    const n = @min(text.len, lb.len);
    for (text[0..n], 0..) |ch, i| lb[i] = std.ascii.toLower(ch);
    const s = trim(lb[0..n]);
    var it = std.mem.tokenizeAny(u8, s, " \t");
    const first = it.next() orelse return false;
    const verb = std.mem.eql(u8, first, "clear") or std.mem.eql(u8, first, "remove") or
        std.mem.eql(u8, first, "reset") or std.mem.eql(u8, first, "hide") or
        std.mem.eql(u8, first, "stop") or std.mem.eql(u8, first, "cancel");
    if (!verb) return false;
    if (it.next() == null) return true;
    return wordIn(s, "box") or wordIn(s, "track") or wordIn(s, "detect") or
        wordIn(s, "overlay") or wordIn(s, "all") or wordIn(s, "every");
}

//TODO demo window shows detections ("show all cars") on first open
fn setDefaultInstruction() void {
    lockMutex(&g_app.mutex);
    const q = "cars";
    @memset(&g_app.query_z, 0);
    @memcpy(g_app.query_z[0..q.len], q);
    g_app.query_len = q.len;
    g_app.action = .highlight;
    const preset = "show me all cars";
    @memset(&g_app.input, 0);
    @memcpy(g_app.input[0..preset.len], preset);
    g_app.input_len = preset.len;
    g_app.refreshing = true;
    g_app.mutex.unlock();
    g_refresh_spin = 0;
    g_app.log.log(slog.Severity.info, "cyclops: default instruction -> highlight \"cars\"", .{});
}

fn parseInstruction(text: []const u8) InstructionResult {
    if (isClearInstruction(text)) {
        return makeInstructionResult("", "clear", "");
    }
    const lfm = g_app.lfm orelse {
        return makeInstructionResult(text, "highlight", "");
    };
    var arena = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena.deinit();
    const a = arena.allocator();

    var out: std.ArrayList(u8) = .empty;
    var sink = CollectSink{ .list = &out, .alloc = a };
    lockEngine();
    const run_res = llms.run(a, io, lfm, .{
        .messages = &.{.{ .role = "user", .content = text }},
        .system = LFM_SYSTEM,
        .max_tokens = 96,
        .temperature = 0.0,
    }, &sink);
    g_engine_lock.unlock();
    _ = run_res catch |err| {
        g_app.log.log(slog.Severity.warning, "cyclops: parse failed ({s})", .{@errorName(err)});
        return makeInstructionResult(text, "highlight", "");
    };

    if (extractJson(out.items)) |js| {
        if (std.json.parseFromSliceLeaky(std.json.Value, a, js, .{}) catch null) |value| {
            switch (value) {
                .object => |obj| {
                    const action = jsonStr(obj.get("action"));
                    const query = jsonStr(obj.get("query"));
                    const message = jsonStr(obj.get("message"));
                    return makeInstructionResult(if (query.len > 0) query else text, action, message);
                },
                else => {},
            }
        }
    }
    return makeInstructionResult(text, "highlight", "");
}

fn instructionWorker() void {
    var seen: u32 = 0;
    while (true) {
        var job = InstructionJob{};
        var run = false;
        lockMutex(&g_instruction_mutex);
        if (g_instruction_req != seen) {
            seen = g_instruction_req;
            job = g_instruction_job;
            run = true;
        }
        g_instruction_mutex.unlock();
        if (!run) {
            sleepMs(2);
            continue;
        }

        var parsed = parseInstruction(job.text[0..job.len]);
        parsed.generation = job.generation;
        lockMutex(&g_instruction_mutex);
        g_instruction_result = parsed;
        g_instruction_result_ready = true;
        g_instruction_mutex.unlock();
        g_ui_dirty.store(true, .release);
    }
}

fn takeInstructionResult() ?InstructionResult {
    lockMutex(&g_instruction_mutex);
    if (!g_instruction_result_ready) {
        g_instruction_mutex.unlock();
        return null;
    }
    const parsed = g_instruction_result;
    g_instruction_result_ready = false;
    g_instruction_mutex.unlock();
    return parsed;
}

//FIXME pending since we show a refreshing modal beforehand
fn dispatchPendingInstruction() void {
    var job = InstructionJob{};
    lockMutex(&g_app.mutex);
    if (!g_app.instruction_pending) {
        g_app.mutex.unlock();
        return;
    }
    job.generation = g_app.request_generation;
    job.len = g_app.pending_instruction_len;
    @memcpy(job.text[0..job.len], g_app.pending_instruction[0..job.len]);
    g_app.instruction_pending = false;
    g_app.mutex.unlock();

    lockMutex(&g_instruction_mutex);
    g_instruction_job = job;
    g_instruction_req +%= 1;
    g_instruction_mutex.unlock();
}

//MARK: - input line for parsing user intents/alerts

fn appendInput(ch: u8) void {
    lockMutex(&g_app.mutex);
    if (g_app.input_len < g_app.input.len) {
        g_app.input[g_app.input_len] = ch;
        g_app.input_len += 1;
    }
    g_app.mutex.unlock();
    g_ui_dirty.store(true, .release);
}

fn backspaceInput() void {
    lockMutex(&g_app.mutex);
    if (g_app.input_len > 0) g_app.input_len -= 1;
    g_app.mutex.unlock();
    g_ui_dirty.store(true, .release);
}

fn clearInput() void {
    lockMutex(&g_app.mutex);
    g_app.input_len = 0;
    g_app.mutex.unlock();
    g_ui_dirty.store(true, .release);
}

fn toggleDetectionBoxes() void {
    g_show_detection = !g_show_detection;
    g_ui_dirty.store(true, .release);
}

fn submitInput() void {
    var text: [96]u8 = undefined;
    var len: usize = 0;
    lockMutex(&g_app.mutex);
    len = g_app.input_len;
    @memcpy(text[0..len], g_app.input[0..len]);
    g_app.input_len = 0;
    if (len > 0) {
        g_app.refreshing = true;
        g_refresh_spin = 0;
        g_app.request_generation +%= 1;
        g_app.pending_instruction = @splat(0);
        @memcpy(g_app.pending_instruction[0..len], text[0..len]);
        g_app.pending_instruction_len = len;
        g_app.instruction_pending = true;
        g_app.parsing_instruction = true;
    }
    g_app.mutex.unlock();
    if (len == 0) return;
    g_ui_dirty.store(true, .release); //XXX The main loop must post this modal frame before it dispatches any model work.
}

fn handleEvent(ev: ?*anyopaque) void {
    var typ: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_TYPE, &typ) != 0) return;
    if (typ == SCREEN_EVENT_PROPERTY) {
        var name: i32 = 0;
        if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_NAME, &name) == 0 and name == SCREEN_PROPERTY_SIZE) {
            var sz = [2]i32{ 0, 0 };
            if (screen_get_window_property_iv(g_app.win, SCREEN_PROPERTY_SIZE, @ptrCast(&sz)) == 0 and sz[0] > 0 and sz[1] > 0) {
                g_win_w = @intCast(sz[0]);
                g_win_h = @intCast(sz[1]);
                _ = screen_set_window_property_iv(g_app.win, SCREEN_PROPERTY_BUFFER_SIZE, @ptrCast(&sz));
                _ = screen_set_window_property_iv(g_app.win, SCREEN_PROPERTY_SOURCE_SIZE, @ptrCast(&sz));
                g_ui_dirty.store(true, .release);
            }
        }
        return;
    }
    if (typ != SCREEN_EVENT_KEYBOARD) return;
    var flags: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_FLAGS, &flags) != 0) return;
    if ((flags & KEY_DOWN) == 0) return;
    var sym: i32 = 0;
    if (screen_get_event_property_iv(ev, SCREEN_PROPERTY_SYM, &sym) != 0) return;
    var modifiers: i32 = 0;
    _ = screen_get_event_property_iv(ev, SCREEN_PROPERTY_MODIFIERS, &modifiers);
    var cap: i32 = 0;
    _ = screen_get_event_property_iv(ev, SCREEN_PROPERTY_KEY_CAP, &cap);

    if ((modifiers & KEYMOD_CTRL) != 0) {
        if (cap >= 'a' and cap <= 'z') {
            const ctrl = cap - ('a' - 1); // Ctrl+A..Ctrl+Z -> 0x01..0x1A
            if (ctrl == 0x11) g_quit.store(true, .release) // Ctrl+Q
            else if (ctrl == 0x03) clearInput() // Ctrl+C
            else if (ctrl == 0x04) toggleDetectionBoxes(); // Ctrl+D
        }
        return;
    }
    if (sym < UNICODE_PUA_FIRST) {
        if (sym == 0x11) {
            g_quit.store(true, .release);
            return;
        }
        if (sym == 0x03) { // Ctrl+C reported as a control sym on some keyboards
            clearInput();
            return;
        }
        if (sym == 0x04) { // Ctrl+D reported as a control sym on some keyboards
            toggleDetectionBoxes();
            return;
        }
        if (sym >= 0x20 and sym < 0x7f) appendInput(@intCast(sym));
    } else if (sym == KEYCODE_RETURN) {
        submitInput();
    } else if (sym == KEYCODE_BACKSPACE) {
        backspaceInput();
    } else if (sym == KEYCODE_ESCAPE) {
        g_quit.store(true, .release);
    }
}

//MARK: - loader (models load on a worker thread; the main thread draws progress)
const BRAILLE = [_]u21{ 0x280B, 0x2819, 0x2839, 0x2838, 0x283C, 0x2834, 0x2826, 0x2827, 0x2807, 0x280F };

fn drawBraille(buf: [*]u8, stride: usize, w: usize, h: usize, x0: usize, y0: usize, cp: u21, scale: usize, r: u8, g: u8, b: u8) void {
    if (cp < 0x2800 or cp > 0x28FF or scale == 0) return;
    const bits: u8 = @intCast(cp - 0x2800);
    const dot: usize = 2 * scale;
    const gap: usize = scale;
    const map0 = [4]u3{ 0, 1, 2, 6 }; // col 0: dots 1 2 3 7
    const map1 = [4]u3{ 3, 4, 5, 7 }; // col 1: dots 4 5 6 8
    var col: usize = 0;
    while (col < 2) : (col += 1) {
        var row: usize = 0;
        while (row < 4) : (row += 1) {
            const bit: u3 = if (col == 0) map0[row] else map1[row];
            if ((bits & (@as(u8, 1) << bit)) == 0) continue;
            const dx = x0 + col * (dot + gap);
            const dy = y0 + row * (dot + gap);
            fillRect(buf, stride, w, h, dx, dy, dx + dot, dy + dot, r, g, b);
        }
    }
}

//NOTE: Worker thread models: Falcon Perception DETECT + NanoTrackv3 TRACK + LFM3 1.7B ALERT
fn loadModels(ok: *std.atomic.Value(bool), loaded: *std.atomic.Value(bool)) void {
    const falcon = e.model_create_ex_named("falcon", "", 32, 0.0, 0.9, 40) orelse {
        loaded.store(true, .release);
        return;
    };
    g_app.falcon = falcon;
    e.cyclops_set_max_dim(DETECT_MAX_DIM);

    var nlen: usize = 0;
    const nblob: ?[*]const u8 = e.model_blob("nanotrack", &nlen);
    if (nblob) |ptr| {
        for (0..VT_POOL) |pi| {
            g_vt_pool[pi] = e.vis.init(std.heap.c_allocator, ptr[0..nlen]) catch null;
            if (g_vt_pool[pi] == null) break;
        }
    }
    g_vt = g_vt_pool[0];
    if (g_vt == null) {
        g_app.log.log(slog.Severity.err, "cyclops: nanotrack v3 model load FAILED", .{});
        loaded.store(true, .release);
        return; // ok stays false -> the app exits
    }
    g_app.log.log(slog.Severity.info, "cyclops: nanotrack v3 tracker loaded ({d} bytes, {d} instances)", .{ nlen, VT_POOL });
    if (std.c.getenv("CYCLOPS_INT8")) |s| {
        e.vis.setInt8(!std.mem.eql(u8, std.mem.span(s), "0"));
    }
    if (std.c.getenv("CYCLOPS_BATCH")) |s| {
        g_batch_on = !std.mem.eql(u8, std.mem.span(s), "0");
    }
    g_app.lfm = e.model_create_ex_named("lfm", LFM_SYSTEM, 96, 0.0, 0.9, 40);
    if (g_app.lfm == null) g_app.log.log(slog.Severity.warning, "cyclops: lfm model load failed (UI parse disabled)", .{});
    ok.store(true, .release);
    loaded.store(true, .release);
}

fn renderLoader(step: usize) void {
    const win = g_app.win orelse return;
    var arr: ?*anyopaque = null;
    _ = screen_get_window_property_pv(win, SCREEN_PROPERTY_RENDER_BUFFERS, @ptrCast(&arr));
    if (arr == null) return;
    const buf = arr;
    var ptr: ?*anyopaque = null;
    var stride_i: i32 = 0;
    _ = screen_get_buffer_property_pv(buf, SCREEN_PROPERTY_POINTER, &ptr);
    _ = screen_get_buffer_property_iv(buf, SCREEN_PROPERTY_STRIDE, &stride_i);
    if (ptr == null) return;
    const dst: [*]u8 = @ptrCast(ptr.?);
    const stride: usize = @intCast(stride_i);
    const dims = windowSize();
    const w = dims.w;
    const h = dims.h;

    fillRect(dst, stride, w, h, 0, 0, w, h, 0x12, 0x12, 0x18);

    const ts: usize = 5;
    const title = "CYCLOPS";
    const tw = title.len * 8 * ts;
    const tx = if (w > tw) (w - tw) / 2 else 0;
    const ty = if (h > 220) h / 2 - 90 else 40;
    drawText(dst, stride, w, h, tx, ty, title, ts, 0x7a, 0xd0, 0xff);

    //TODO Braille spinner + label centred under the title to stop you guys panicking
    const cell = 2 * (2 * 5 + 5);
    const label = "loading models";
    const lw = label.len * 8 * 2;
    const row_w = cell + 8 + lw;
    const rx = if (w > row_w) (w - row_w) / 2 else 0;
    const ry = ty + 8 * ts + 28;
    const cp = BRAILLE[step % BRAILLE.len];
    drawBraille(dst, stride, w, h, rx, ry, cp, 5, 0xfa, 0xb2, 0x83);
    drawText(dst, stride, w, h, rx + cell + 8, ry, label, 2, 0xc8, 0xc8, 0xd0);

    // TODO Indeterminate bar that we can probably replace with a determinate for model load callbacks
    const bx0: usize = if (w > 200) w / 10 else 20;
    const bw: usize = if (w > 2 * bx0) w - 2 * bx0 else 40;
    const by = ry + 60;
    const bh: usize = 12;
    fillRect(dst, stride, w, h, bx0, by, bx0 + bw, by + bh, 0x2a, 0x2a, 0x30);
    const seg: usize = bw / 5;
    const pos: usize = step % bw;
    var i: usize = 0;
    while (i < seg) : (i += 1) {
        const x = bx0 + (pos + i) % bw;
        fillRect(dst, stride, w, h, x, by, x + 1, by + bh, 0xfa, 0xb2, 0x83);
    }

    var rect = [4]i32{ 0, 0, @intCast(w), @intCast(h) };
    _ = screen_post_window(win, buf, 1, @ptrCast(&rect), 0);
}

pub export fn main(argc: c_int, argv: [*]const [*:0]const u8) c_int {
    var unit: i32 = 2; // 2 = the demo's file_camera; USB UVC is usually 5
    var infer_every: usize = 1;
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

    //FIXME Cap slow det pool to leave a couple of cores for the render loop, so the video keeps playing at ~realtime while detection runs off-thread
    if (std.c.getenv("QNX_AGENT_THREADS") == null) {
        const rc = sysconf(SC_NPROCESSORS_ONLN);
        const total: usize = if (rc > 0) @intCast(rc) else 4;
        const nthreads = if (total > 2) total - 2 else 1;
        var tbuf: [16]u8 = undefined;
        const msg = std.fmt.bufPrint(tbuf[0 .. tbuf.len - 1], "{d}", .{nthreads}) catch null;
        if (msg) |m| {
            tbuf[m.len] = 0;
            _ = setenv("QNX_AGENT_THREADS", @ptrCast(&tbuf), 1);
        }
    }

    @memset(&g_app.query_z, 0);
    @memset(&g_app.alert_msg, 0);
    @memset(&g_app.input, 0);
    g_app.infer_every = infer_every;
    if (std.c.getenv("CYCLOPS_DUMP")) |s| {
        g_dump_every = std.fmt.parseInt(usize, std.mem.span(s), 10) catch 0;
    }
    if (std.c.getenv("CYCLOPS_PROFILE")) |s| {
        g_profile = !std.mem.eql(u8, std.mem.span(s), "0");
    }
    if (std.c.getenv("CYCLOPS_DUMP_SRC")) |s| {
        g_dump_src_every = std.fmt.parseInt(usize, std.mem.span(s), 10) catch 0;
    }
    if (std.c.getenv("CYCLOPS_DETECT_MS")) |s| {
        g_detect_ms = std.fmt.parseInt(u64, std.mem.span(s), 10) catch 0;
    }
    g_t0_ns = nowNs();

    _ = g_app.log.register("cyclops", 4);
    g_app.log.log(slog.Severity.info, "cyclops: starting ({s})", .{build_model.name});

    //FIXME Create the Screen window FIRST so we can show a loader while the (large) models load
    var ctx: ?*anyopaque = null;
    _ = screen_create_context(&ctx, SCREEN_APPLICATION_CONTEXT);
    g_app.ctx = ctx;
    var win: ?*anyopaque = null;
    _ = screen_create_window(&win, ctx);

    _ = screen_manage_window(win, "Frame=Y");
    var fmt = SCREEN_FORMAT_RGBA8888;
    var usage = SCREEN_USAGE_WRITE;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_FORMAT, &fmt);
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_USAGE, &usage);

    var size = [2]i32{ 640, 360 };
    var disp_count: i32 = 0;
    _ = screen_get_context_property_iv(ctx, SCREEN_PROPERTY_DISPLAY_COUNT, &disp_count);
    if (disp_count > 0) {
        var disps: [8]?*anyopaque = @splat(null);
        if (screen_get_context_property_pv(ctx, SCREEN_PROPERTY_DISPLAYS, @ptrCast(&disps)) == 0 and disps[0] != null) {
            _ = screen_get_display_property_iv(disps[0], SCREEN_PROPERTY_SIZE, @ptrCast(&size));
        }
    }
    if (size[0] <= 0) size[0] = 640;
    if (size[1] <= 0) size[1] = 360;
    g_win_w = @intCast(size[0]);
    g_win_h = @intCast(size[1]);
    var pos = [2]i32{ 0, 0 };
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_POSITION, @ptrCast(&pos));
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_SIZE, @ptrCast(&size));
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_SOURCE_SIZE, @ptrCast(&size));
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_BUFFER_SIZE, @ptrCast(&size));
    const cbrc = screen_create_window_buffers(win, 2);
    g_app.log.log(slog.Severity.info, "cyclops: window {d}x{d} buffers rc={d}", .{ size[0], size[1], cbrc });
    var vis: i32 = 1;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_VISIBLE, &vis);
    g_app.win = win;

    //TODO Load the models on a worker thread while the main thread animates the loader LFM 1.7B + Falcon 0.6B F16 are baked into the exe
    var loaded = std.atomic.Value(bool).init(false);
    var load_ok = std.atomic.Value(bool).init(false);
    const ldr = std.Thread.spawn(.{ .stack_size = 64 * 1024 * 1024 }, loadModels, .{ &load_ok, &loaded }) catch null;
    if (ldr == null) loadModels(&load_ok, &loaded); // no thread: load inline (still works)
    var lev: ?*anyopaque = null;
    _ = screen_create_event(&lev);
    var step: usize = 0;
    while (!loaded.load(.acquire)) {
        if (screen_get_event(ctx, lev, 0) != -1) handleEvent(lev); // pick up the WM resize
        renderLoader(step);
        step += 1;
        std.Io.sleep(io, .fromMilliseconds(90), .awake) catch {};
    }
    _ = screen_destroy_event(lev);
    if (ldr) |t| t.join();
    if (!load_ok.load(.acquire)) {
        g_app.log.log(slog.Severity.err, "cyclops: model load failed", .{});
        return 1;
    }
    g_cam = loadLibcam() orelse {
        g_app.log.log(slog.Severity.err, "cyclops: could not load libcam", .{});
        return 1;
    };

    var cam: i32 = -1;
    const rc = g_cam.open(unit, CAMERA_MODE_RW, &cam);
    if (rc != 0) {
        g_app.log.log(slog.Severity.err, "cyclops: camera_open(unit {d}) rc={d}", .{ unit, rc });
    } else {
        g_app.cam = cam;
        _ = g_cam.start(cam, &viewfinderCb, null, null);
        g_app.log.log(slog.Severity.info, "cyclops: viewfinder on unit {d} (handle {d})", .{ unit, cam });
    }

    if (seed) |s| applyInstruction(parseInstruction(s)) else setDefaultInstruction();

    //TODO Detector worker that keeps the main loop at the camera frame rate while the ~1.8s detect (0.5 fps) runs off-thread.
    _ = std.Thread.spawn(.{ .stack_size = 32 * 1024 * 1024 }, detectWorker, .{}) catch {
        g_app.log.log(slog.Severity.err, "cyclops: could not start detector worker", .{});
        return 1;
    };
    _ = std.Thread.spawn(.{ .stack_size = 32 * 1024 * 1024 }, instructionWorker, .{}) catch {
        g_app.log.log(slog.Severity.err, "cyclops: could not start instruction worker", .{});
        return 1;
    };

    var local_result: u32 = 0;
    var snap_w: usize = 0;
    var snap_h: usize = 0;
    var snap_len: usize = 0;
    var snap_time_ns: u64 = 0;
    var track_w: usize = 0;
    var track_h: usize = 0;
    var track_len: usize = 0;
    var ev: ?*anyopaque = null;
    _ = screen_create_event(&ev);
    while (true) {
        if (screen_get_event(ctx, ev, 0) != -1) handleEvent(ev);
        if (g_quit.load(.acquire)) break;

        const gen = @atomicLoad(u32, &g_frame_gen, .acquire);
        var frame_updated = false;
        if (gen != g_frame_seen) {
            // Snapshot the latest frame so inference/render read a stable image.
            lockMutex(&g_frame_lock);
            snap_w = g_frame_w;
            snap_h = g_frame_h;
            snap_len = g_frame_len;
            snap_time_ns = g_frame_time_ns;
            if (snap_len > 0) @memcpy(g_snap[0..snap_len], g_frame[0..snap_len]);
            g_frame_lock.unlock();
            g_frame_seen = gen;
            frame_updated = snap_len > 0;
        }
        const ui_dirty = g_ui_dirty.swap(false, .acq_rel);
        if (frame_updated or ui_dirty) {
            if (snap_len == 0) {
                g_ui_dirty.store(true, .release);
                std.Io.sleep(io, .fromMilliseconds(5), .awake) catch {};
                continue;
            }

            if (takeInstructionResult()) |parsed| applyInstruction(parsed);

            var qz: [65]u8 = undefined;
            var alert: [160]u8 = undefined;
            var input: [96]u8 = undefined;
            var input_len: usize = 0;
            var alert_len: usize = 0;
            var action: Action = .highlight;
            var refreshing: bool = false;
            var request_generation: u32 = 0;
            var query_generation: u32 = 0;
            var parsing_instruction: bool = false;
            lockMutex(&g_app.mutex);
            qz = g_app.query_z;
            alert = g_app.alert_msg;
            alert_len = g_app.alert_len;
            input = g_app.input;
            input_len = g_app.input_len;
            action = g_app.action;
            refreshing = g_app.refreshing;
            request_generation = g_app.request_generation;
            query_generation = g_app.query_generation;
            parsing_instruction = g_app.parsing_instruction;
            g_app.mutex.unlock();
            const query_text = std.mem.sliceTo(&qz, 0);
            var tracked_image = TrackImage{ .w = 0, .h = 0, .len = 0 };
            if (frame_updated) {
                tracked_image = resizeTrackRGB(&g_track_input, g_snap[0..snap_len], snap_w, snap_h);
                if (track_w != 0 and (track_w != tracked_image.w or track_h != tracked_image.h)) clearTrackers();
                track_w = tracked_image.w;
                track_h = tracked_image.h;
                track_len = tracked_image.len;
                storeTrackHistory(gen, snap_time_ns, g_track_input[0..tracked_image.len], tracked_image.w, tracked_image.h);
                const tt0 = if (g_profile) nowNs() else 0;
                trackStep(g_track_input[0..tracked_image.len], tracked_image.w, tracked_image.h, snap_time_ns);
                if (g_profile) profileTick(nowNs() - tt0, g_n_vt, 0);
            }

            // Collect a finished detection (and (re)seed the tracker from it),
            // then hand the worker the next frame if it's idle.
            lockMutex(&g_det_mutex);
            if (g_det_result != local_result) {
                local_result = g_det_result;
                const nd = g_det_n;
                const same = g_det_done_query_gen == request_generation and
                    query_generation == request_generation and
                    std.mem.eql(u8, std.mem.sliceTo(&g_det_qz_done, 0), std.mem.sliceTo(&qz, 0));
                if (!same) {
                    g_det_n = 0;
                } else if (qz[0] == 0) {
                    g_det_n = 0;
                    g_alert_armed = true;
                } else if (nd > 0) {
                    const nn: usize = @intCast(nd);
                    //FIXME Reconcile against current tracks using the detector's anchor timestamp so stable objects do not jump back to stale boxes.
                    const anchor_size = resizeTrackRGB(&g_track_anchor, g_det_frame[0 .. g_det_w * g_det_h * 3], g_det_w, g_det_h);
                    reinitTrackers(
                        g_track_anchor[0..anchor_size.len],
                        anchor_size.w,
                        anchor_size.h,
                        g_det_out[0..nn],
                        g_det_time_s,
                        query_generation,
                        query_text,
                    );
                    if (track_geometry.isColorQualifiedVehicleQuery(query_text)) {
                        replayTrackerHistory(g_det_frame_idx, g_frame_seen);
                    } else {
                        for (g_vtracks[0..g_n_vt]) |*track| track.catchup = false;
                    }

                    if (action == .alert and g_alert_armed) {
                        g_app.log.log(slog.Severity.notice, "cyclops: \"{s}\" detected ({d}) — {s}", .{
                            std.mem.sliceTo(&qz, 0), nn, alert[0..alert_len],
                        });
                        g_alert_armed = false;
                    }
                } else {
                    clearTrackers();
                    g_alert_armed = true;
                }

                if (same) {
                    lockMutex(&g_app.mutex);
                    g_app.refreshing = false;
                    g_app.mutex.unlock();
                }
            }

            if (frame_updated and qz[0] != 0 and !parsing_instruction and query_generation == request_generation and !g_det_busy and snap_len <= g_det_frame.len) {
                const now = nowNs();
                if (g_detect_ms == 0 or g_last_det_ns == 0 or (now -% g_last_det_ns) >= g_detect_ms * 1_000_000) {
                    @memcpy(g_det_frame[0..snap_len], g_snap[0..snap_len]);
                    g_det_w = snap_w;
                    g_det_h = snap_h;
                    g_det_qz = qz;
                    g_det_req +%= 1;
                    g_det_busy = true;
                    g_det_submit_gen = gen;
                    g_det_submit_query_gen = query_generation;
                    g_det_submit_time_ns = snap_time_ns;
                    g_last_det_ns = now;
                }
            }
            g_det_mutex.unlock();

            render(g_snap[0..snap_len], snap_w, snap_h, std.mem.sliceTo(&qz, 0), input[0..input_len], action, refreshing);
            dispatchPendingInstruction();
        }
        std.Io.sleep(io, .fromMilliseconds(5), .awake) catch {};
    }
    return 0;
}
