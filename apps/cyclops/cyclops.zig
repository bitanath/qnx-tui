//TODO cyclops — generic open-vocabulary camera app for QNX Screen that can detect both "Car" and "Red BMW" using Falcon Perception-600M on pure CPU inference (0.5fps)
//NOTE Also logs to slog2info in order for downstream utilities to act on -> Utilizes LFM3 1.7B pure CPU (~100 tok/s prefill) to map user intents to keywords/actions

const std = @import("std");
const e = @import("agents");
const build_model = @import("model");
const llms = @import("llms");
const dsl = @import("dsl");
const components = @import("components");
const scene_mod = @import("scene");
const views = @import("views");
const width = @import("width");
const slog = @import("qnx_slog2");
const track_geometry = @import("tracker.zig");
const tracking = @import("utility.zig");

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

/// slog2 event code for alerts, so `slog2info -e 1` (or `-b cyclops -e 1`) can
/// select only the alert records from cyclops's buffer set.
const ALERT_CODE: u16 = 1;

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

//FIXME: - async (main loop <-> detect worker) since takes ~1.8s per detect it hands to worker thread and keeps rendering at camera rate worker publishes when done
var g_det_mutex: std.atomic.Mutex = .unlocked;
var g_det_req: u32 = 0;
var g_det_result: u32 = 0;
var g_det_busy: bool = false;
var g_det_submit_gen: u32 = 0;
var g_det_submit_query_gen: u32 = 0;
var g_det_done_query_gen: u32 = 0;
var g_det_submit_time_ns: u64 = 0;
var g_det_done_complete_ns: u64 = 0;
var g_det_frame_idx: u32 = 0;
var g_det_time_s: f32 = 0;
// HUD age starts when a validated result is accepted for display, never when
// an unvalidated worker result completes.
var g_det_ui_accept_ns = std.atomic.Value(u64).init(0);
var g_frame_time_ns: u64 = 0;
var g_t0_ns: u64 = 0;
var g_detect_ms: u64 = 0;
var g_last_det_ns: u64 = 0;

// Detection request/result storage stays with the detector worker lifecycle.
var g_det_frame: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;
var g_det_w: usize = 0;
var g_det_h: usize = 0;
var g_det_qz: [65]u8 = undefined;
var g_det_qz_done: [65]u8 = @splat(0);
var g_refresh_spin: usize = 0;
var g_det_result_out: [64]e.Box = undefined;
var g_det_result_n: isize = -1;
var g_det_n: isize = -1; // accepted/displayed detections; main thread only

var g_alert_armed = true;
var g_det_out: [64]e.Box = undefined;

var g_engine_lock: std.atomic.Mutex = .unlocked; //FIXME Lock between Falcon thread and LFM parse thread

//TODO Test hook: CYCLOPS_DUMP=<N> writes every Nth live render frame (tracks + the last Falcon boxes as a reference)
var g_dump_every: usize = 0;
var g_dump_i: usize = 0;
var g_dump_seq: usize = 0;
var g_dumpbuf: [1920 * 1080 * 3]u8 = undefined;

//TODO diagnostic with CYCLOPS_DUMP_SRC=N, every Nth detection saves the exact Falcon input as anchor_NNNNN.ppm and that same frame with Falcon boxes as detected_NNNNN.ppm.
var g_dump_src_every: usize = 0;
var g_dump_src_seq: usize = 0;
var g_dump_anchor_buf: [MAX_FRAME_W * MAX_FRAME_H * 3]u8 = undefined;

//TODO Diagnostic with CYCLOPS_PROFILE=1, log FPS, normal tracker time, history catch-up time, and mean confidence every ~2s.
var g_profile = false;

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

const DASH: usize = 4; // dashed detection-box pattern: 4 px drawn, 4 px skipped per edge

//TODO Utility function to Draw a box with normalised coords inside letterboxed video rect (ox, oy, vw, vh).
fn drawBox(buf: [*]u8, stride: usize, w: usize, h: usize, ox: usize, oy: usize, vw: usize, vh: usize, bx: e.Box) void {
    drawBoxCol(buf, stride, w, h, ox, oy, vw, vh, bx, 255, 0, 255, 0);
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
    const nbox: usize = if (tracking.g_n_vis > 0) tracking.g_n_vis else (if (tracking.g_n_vt == 0 and g_det_n > 0) @as(usize, @intCast(g_det_n)) else 0);
    const line = if (nbox > 0) blk: {
        const age = tracking.detectionAgeSeconds(g_det_ui_accept_ns.load(.acquire), monotonicNowNs());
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

fn dumpPPMWithBoxes(path: [*:0]const u8, rgb: []const u8, w: usize, h: usize, boxes: []const e.Box) void {
    const n = w * h * 3;
    if (n > g_dump_anchor_buf.len or rgb.len < n) return;
    @memcpy(g_dump_anchor_buf[0..n], rgb[0..n]);
    for (boxes) |box| track_geometry.drawBoxOnRgb(g_dump_anchor_buf[0..n], w, h, box);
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
        const age = tracking.detectionAgeSeconds(g_det_ui_accept_ns.load(.acquire), monotonicNowNs());
        var bi: usize = 0;
        while (bi < g_det_n) : (bi += 1) {
            const bx = g_det_out[bi];
            drawBoxCol(dst, stride, ww, wh, ox, oy, vw, vh, bx, 255, 0, 255, DASH);
            var tagbuf: [128]u8 = undefined;
            const tagline = std.fmt.bufPrint(&tagbuf, "DETECTION: {s} | {d:.1}s | conf {d:.2}", .{ query, age, bx.score }) catch "";
            drawTag(dst, stride, ww, wh, bx, ox, oy, vw, vh, tagline, 255, 0, 255);
        }
    }

    tracking.g_n_vis = 0;
    if (query.len > 0 and !refreshing) {
        tracking.selectVisibleTracks(g_det_n);
        for (tracking.g_vis[0..tracking.g_n_vis]) |ci| {
            const t = tracking.g_vtracks[ci];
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
fn sleepMs(ms: u64) void {
    var ts = std.c.timespec{ .sec = @intCast(ms / 1000), .nsec = @intCast((ms % 1000) * 1_000_000) };
    _ = std.c.nanosleep(&ts, null);
}

fn nowNs() u64 {
    var tv: std.c.timeval = undefined;
    if (std.c.gettimeofday(&tv, null) != 0) return 0;
    return @as(u64, @intCast(tv.sec)) * std.time.ns_per_s + @as(u64, @intCast(tv.usec)) * std.time.ns_per_us;
}

fn monotonicNowNs() u64 {
    var ts: std.c.timespec = undefined;
    if (std.c.clock_gettime(.MONOTONIC, &ts) != 0) return 0;
    return @as(u64, @intCast(ts.sec)) * std.time.ns_per_s + @as(u64, @intCast(ts.nsec));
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
        const detect_started_ns = monotonicNowNs();

        lockEngine();

        const nd = e.cyclops_detect(g_app.falcon, &g_det_frame, w, h, @ptrCast(&qz), &boxes, boxes.len, 96);
        g_engine_lock.unlock();
        const detect_ended_ns = monotonicNowNs();
        const detect_elapsed_ns = if (detect_ended_ns > detect_started_ns) detect_ended_ns - detect_started_ns else 1_000_000;
        const detect_seconds: f32 = @as(f32, @floatFromInt(detect_elapsed_ns)) / 1e9;
        g_app.log.log(slog.Severity.debug1, "cyclops: detect query=\"{s}\" boxes={d} latency={d:.2}s rate={d:.2} fps", .{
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
            g_app.log.log(slog.Severity.debug1, "cyclops: ANCHOR {d} gen={d} q={s} n={d}", .{ g_dump_src_seq, frame_gen, std.mem.sliceTo(&qz, 0), nd });
            var li: usize = 0;
            while (li < nn) : (li += 1) {
                const b = boxes[li];
                g_app.log.log(slog.Severity.debug1, "cyclops: BOXES {d} {d:.4} {d:.4} {d:.4} {d:.4}", .{ g_dump_src_seq, b.x, b.y, b.w, b.h });
            }
        }
        g_dump_src_seq += 1;
        lockMutex(&g_det_mutex);
        g_det_result_out = boxes;
        g_det_result_n = nd;
        g_det_frame_idx = frame_gen;
        g_det_qz_done = qz;
        g_det_done_query_gen = query_gen;
        g_det_time_s = if (frame_time_ns > g_t0_ns) @as(f32, @floatFromInt(frame_time_ns - g_t0_ns)) / 1e9 else 0;
        g_det_done_complete_ns = detect_ended_ns;
        g_det_result +%= 1;
        // Keep the submitted frame/result storage stable until the UI consumes
        // and acknowledges this result. The main thread clears g_det_busy.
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
        g_app.log.log(slog.Severity.debug1, "cyclops: vf frametype={d} stride={d} {d}x{d}", .{ b.frametype, b.stride, w, h });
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
    tracking.cancelTrackerCatchup();
    g_det_ui_accept_ns.store(0, .release);

    if (parsed.action == .clear or parsed.query_len == 0) {
        tracking.clearTemplateTrackers();
        tracking.clearNanoTrackers(); //FIXME clear tracking onlty on clear or on blank query keep all trackers otherwise
    }
    lockMutex(&g_det_mutex);
    g_det_n = 0;
    g_det_mutex.unlock();
    g_app.log.log(slog.Severity.debug1, "cyclops: instruction -> {s} \"{s}\"", .{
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
    g_app.log.log(slog.Severity.debug1, "cyclops: default instruction -> highlight \"cars\"", .{});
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

const LOADER_BACKGROUND: u32 = 0x121218;
const LOADER_FOREGROUND: u32 = 0xc8c8d0;
const LOADER_CELL_PIXELS: usize = 8;

const LoaderCell = struct {
    codepoint: u21 = ' ',
    foreground: u32 = LOADER_FOREGROUND,
    background: u32 = LOADER_BACKGROUND,
    bold: bool = false,
};

const AnsiParams = struct {
    values: [16]usize = @splat(0),
    len: usize = 0,
};

fn packRgb(r: usize, g: usize, b: usize) u32 {
    return (@as(u32, @intCast(@min(r, 255))) << 16) |
        (@as(u32, @intCast(@min(g, 255))) << 8) |
        @as(u32, @intCast(@min(b, 255)));
}

fn ansiColor(index: usize) u32 {
    const basic = [_]u32{
        0x000000, 0xaa0000, 0x00aa00, 0xaa5500, 0x0000aa, 0xaa00aa, 0x00aaaa, 0xaaaaaa,
        0x555555, 0xff5555, 0x55ff55, 0xffff55, 0x5555ff, 0xff55ff, 0x55ffff, 0xffffff,
    };
    if (index < basic.len) return basic[index];
    if (index < 232) {
        const cube = index - 16;
        const levels = [_]usize{ 0, 95, 135, 175, 215, 255 };
        return packRgb(levels[cube / 36], levels[(cube / 6) % 6], levels[cube % 6]);
    }
    const grey: usize = 8 + (index - 232) * 10;
    return packRgb(grey, grey, grey);
}

fn ansiParams(bytes: []const u8) AnsiParams {
    var params = AnsiParams{};
    var value: usize = 0;
    var have_digit = false;
    for (bytes) |ch| {
        if (std.ascii.isDigit(ch)) {
            value = @min(value * 10 + (ch - '0'), 1_000_000);
            have_digit = true;
        } else if (ch == ';' or ch == ':') {
            if (params.len < params.values.len) {
                params.values[params.len] = if (have_digit) value else 0;
                params.len += 1;
            }
            value = 0;
            have_digit = false;
        }
    }
    if (have_digit or params.len != 0) {
        if (params.len < params.values.len) {
            params.values[params.len] = if (have_digit) value else 0;
            params.len += 1;
        }
    }
    return params;
}

const LoadingUi = struct {
    gpa: std.mem.Allocator,
    canvas: scene_mod.Scene,
    root: dsl.Node,
    center: dsl.Node,
    progress_root: ?dsl.Node = null,
    cells: []LoaderCell,
    cols: usize,
    rows: usize,
    cursor_x: usize = 0,
    cursor_y: usize = 0,
    foreground: u32 = LOADER_FOREGROUND,
    background: u32 = LOADER_BACKGROUND,
    bold: bool = false,

    pub fn init(gpa: std.mem.Allocator, pixel_w: usize, pixel_h: usize) !LoadingUi {
        const cols = @max(1, pixel_w / LOADER_CELL_PIXELS);
        const rows = @max(1, pixel_h / LOADER_CELL_PIXELS);
        var canvas = try scene_mod.open(gpa, io, .{ .w = @intCast(cols), .h = @intCast(rows) });
        errdefer canvas.deinit();
        const root = try scene_mod.root(&canvas.g);
        try canvas.g.setFlexDirection(root, .column);
        try canvas.g.fill(root, dsl.rgb(0x12, 0x12, 0x18, 0xff));
        const center = try components.center.build(&canvas.g, root, 0, .{
            .horizontal = true,
            .vertical = true,
            .grow = true,
        });
        try canvas.g.setGap(center, .all, 2);

        var logo_views = views.logo.Views{};
        _ = try views.logo.build(&canvas.g, center, 0, gpa, .{}, &logo_views);
        var title_views = views.title.Views{};
        _ = try views.title.build(&canvas.g, center, 1, gpa, .{}, &title_views);

        const cells = try gpa.alloc(LoaderCell, cols * rows);
        @memset(cells, .{});
        return .{
            .gpa = gpa,
            .canvas = canvas,
            .root = root,
            .center = center,
            .cells = cells,
            .cols = cols,
            .rows = rows,
        };
    }

    pub fn deinit(self: *LoadingUi) void {
        self.canvas.deinit();
        self.gpa.free(self.cells);
    }

    pub fn render(self: *LoadingUi, frame: usize) !void {
        if (self.progress_root) |old| {
            self.canvas.owner.destroy(old) catch {};
            self.progress_root = null;
        }
        var frame_arena_state = std.heap.ArenaAllocator.init(self.gpa);
        defer frame_arena_state.deinit();
        const frame_arena = frame_arena_state.allocator();
        const frame_text = try std.fmt.allocPrint(frame_arena, "{d}", .{frame});
        var progress_views = views.progress.Views{};
        self.progress_root = try views.progress.build(&self.canvas.g, self.center, 2, frame_arena, .{ .frame = frame_text }, &progress_views);

        var sink = dsl.MemorySink.init(frame_arena);
        defer sink.deinit();
        _ = try self.canvas.g.render(dsl.rgb(0x12, 0x12, 0x18, 0xff), &sink);
        self.applyAnsi(sink.slice());
    }

    fn clearAll(self: *LoadingUi) void {
        @memset(self.cells, .{});
    }

    fn writeCodepoint(self: *LoadingUi, cp: u21) void {
        if (self.cursor_y < self.rows and self.cursor_x < self.cols) {
            self.cells[self.cursor_y * self.cols + self.cursor_x] = .{
                .codepoint = cp,
                .foreground = self.foreground,
                .background = self.background,
                .bold = self.bold,
            };
        }
        const cell_width: usize = width.codepointWidth(cp);
        if (cell_width > 0) self.cursor_x = @min(self.cols, self.cursor_x + cell_width);
    }

    fn clearLine(self: *LoadingUi, from: usize, to: usize) void {
        if (self.cursor_y >= self.rows) return;
        const end = @min(to, self.cols);
        var col = @min(from, end);
        while (col < end) : (col += 1) {
            self.cells[self.cursor_y * self.cols + col] = .{
                .foreground = self.foreground,
                .background = self.background,
            };
        }
    }

    fn applySgr(self: *LoadingUi, params: AnsiParams) void {
        var i: usize = 0;
        while (i < params.len) : (i += 1) {
            const p = params.values[i];
            switch (p) {
                0 => {
                    self.foreground = LOADER_FOREGROUND;
                    self.background = LOADER_BACKGROUND;
                    self.bold = false;
                },
                1 => self.bold = true,
                22 => self.bold = false,
                30...37 => self.foreground = ansiColor(p - 30),
                39 => self.foreground = LOADER_FOREGROUND,
                40...47 => self.background = ansiColor(p - 40),
                49 => self.background = LOADER_BACKGROUND,
                90...97 => self.foreground = ansiColor(p - 90 + 8),
                100...107 => self.background = ansiColor(p - 100 + 8),
                38, 48 => {
                    if (i + 2 < params.len and params.values[i + 1] == 5) {
                        const color = ansiColor(params.values[i + 2]);
                        if (p == 38) self.foreground = color else self.background = color;
                        i += 2;
                    } else if (i + 4 < params.len and params.values[i + 1] == 2) {
                        const color = packRgb(params.values[i + 2], params.values[i + 3], params.values[i + 4]);
                        if (p == 38) self.foreground = color else self.background = color;
                        i += 4;
                    }
                },
                else => {},
            }
        }
    }

    fn applyCsi(self: *LoadingUi, raw: []const u8, final: u8) void {
        const params = ansiParams(raw);
        const first = if (params.len == 0 or params.values[0] == 0) 1 else params.values[0];
        switch (final) {
            'H', 'f' => {
                const row = if (params.len > 0 and params.values[0] > 0) params.values[0] - 1 else 0;
                const col = if (params.len > 1 and params.values[1] > 0) params.values[1] - 1 else 0;
                self.cursor_y = @min(row, self.rows);
                self.cursor_x = @min(col, self.cols);
            },
            'A' => self.cursor_y -|= first,
            'B' => self.cursor_y = @min(self.rows, self.cursor_y + first),
            'C' => self.cursor_x = @min(self.cols, self.cursor_x + first),
            'D' => self.cursor_x -|= first,
            'J' => if (params.len != 0 and params.values[0] == 2) {
                self.clearAll();
            } else if (params.len == 0 or params.values[0] == 0) {
                self.clearLine(self.cursor_x, self.cols);
                var row = self.cursor_y + 1;
                while (row < self.rows) : (row += 1) {
                    const old_y = self.cursor_y;
                    self.cursor_y = row;
                    self.clearLine(0, self.cols);
                    self.cursor_y = old_y;
                }
            },
            'K' => {
                const mode = if (params.len == 0) 0 else params.values[0];
                if (mode == 1) self.clearLine(0, self.cursor_x + 1) else if (mode == 2)
                    self.clearLine(0, self.cols)
                else
                    self.clearLine(self.cursor_x, self.cols);
            },
            'm' => self.applySgr(params),
            else => {},
        }
    }

    fn applyAnsi(self: *LoadingUi, bytes: []const u8) void {
        var i: usize = 0;
        while (i < bytes.len) {
            const ch = bytes[i];
            if (ch == 0x1b) {
                if (i + 1 >= bytes.len) break;
                if (bytes[i + 1] == '[') {
                    var end = i + 2;
                    while (end < bytes.len and !(bytes[end] >= 0x40 and bytes[end] <= 0x7e)) : (end += 1) {}
                    if (end >= bytes.len) break;
                    self.applyCsi(bytes[i + 2 .. end], bytes[end]);
                    i = end + 1;
                    continue;
                }
                if (bytes[i + 1] == ']') {
                    i += 2;
                    while (i < bytes.len and bytes[i] != 0x07) {
                        if (bytes[i] == 0x1b and i + 1 < bytes.len and bytes[i + 1] == '\\') {
                            i += 2;
                            break;
                        }
                        i += 1;
                    }
                    if (i < bytes.len and bytes[i] == 0x07) i += 1;
                    continue;
                }
                i += 2;
                continue;
            }
            switch (ch) {
                '\r' => self.cursor_x = 0,
                '\n' => self.cursor_y = @min(self.rows, self.cursor_y + 1),
                '\t' => self.cursor_x = @min(self.cols, (self.cursor_x + 8) & ~@as(usize, 7)),
                else => {
                    const seq_len = std.unicode.utf8ByteSequenceLength(ch) catch 1;
                    const end = @min(bytes.len, i + seq_len);
                    const cp: u21 = @intCast(std.unicode.utf8Decode(bytes[i..end]) catch 0xfffd);
                    self.writeCodepoint(cp);
                    i = end;
                    continue;
                },
            }
            i += 1;
        }
    }

    fn paint(self: *const LoadingUi, dst: [*]u8, stride: usize, pixel_w: usize, pixel_h: usize) void {
        const canvas_w = self.cols * LOADER_CELL_PIXELS;
        const canvas_h = self.rows * LOADER_CELL_PIXELS;
        const ox = if (pixel_w > canvas_w) (pixel_w - canvas_w) / 2 else 0;
        const oy = if (pixel_h > canvas_h) (pixel_h - canvas_h) / 2 else 0;
        for (self.cells, 0..) |cell, index| {
            const cell_x = ox + (index % self.cols) * LOADER_CELL_PIXELS;
            const cell_y = oy + (index / self.cols) * LOADER_CELL_PIXELS;
            const br: u8 = @truncate(cell.background >> 16);
            const bg: u8 = @truncate(cell.background >> 8);
            const bb: u8 = @truncate(cell.background);
            fillRect(dst, stride, pixel_w, pixel_h, cell_x, cell_y, cell_x + 8, cell_y + 8, br, bg, bb);
            const fr: u8 = @truncate(cell.foreground >> 16);
            const fg: u8 = @truncate(cell.foreground >> 8);
            const fb: u8 = @truncate(cell.foreground);
            switch (cell.codepoint) {
                0...31, 127 => {},
                32...126 => {
                    const glyph = FONT8X8[@intCast(cell.codepoint)];
                    for (0..8) |gy| for (0..8) |gx| {
                        if (((glyph[gy] >> @intCast(gx)) & 1) != 0) {
                            putPixel(dst, stride, pixel_w, pixel_h, cell_x + gx, cell_y + gy, fr, fg, fb);
                            if (cell.bold and gx + 1 < 8) putPixel(dst, stride, pixel_w, pixel_h, cell_x + gx + 1, cell_y + gy, fr, fg, fb);
                        }
                    };
                },
                0x2588 => fillRect(dst, stride, pixel_w, pixel_h, cell_x, cell_y, cell_x + 8, cell_y + 8, fr, fg, fb),
                0x2591 => {
                    for (0..8) |gy| for (0..8) |gx| {
                        if ((gx + gy) % 2 == 0) putPixel(dst, stride, pixel_w, pixel_h, cell_x + gx, cell_y + gy, fr, fg, fb);
                    };
                },
                0x2800...0x28ff => {
                    const bits: u8 = @intCast(cell.codepoint - 0x2800);
                    const left = [4]u3{ 0, 1, 2, 6 };
                    const right = [4]u3{ 3, 4, 5, 7 };
                    for (0..4) |row| {
                        if ((bits & (@as(u8, 1) << left[row])) != 0)
                            fillRect(dst, stride, pixel_w, pixel_h, cell_x + 1, cell_y + row * 2, cell_x + 3, cell_y + row * 2 + 2, fr, fg, fb);
                        if ((bits & (@as(u8, 1) << right[row])) != 0)
                            fillRect(dst, stride, pixel_w, pixel_h, cell_x + 5, cell_y + row * 2, cell_x + 7, cell_y + row * 2 + 2, fr, fg, fb);
                    }
                },
                else => {
                    const glyph = FONT8X8['?'];
                    for (0..8) |gy| for (0..8) |gx| {
                        if (((glyph[gy] >> @intCast(gx)) & 1) != 0)
                            putPixel(dst, stride, pixel_w, pixel_h, cell_x + gx, cell_y + gy, fr, fg, fb);
                    };
                },
            }
        }
    }
};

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
    const tracker_count = if (nblob) |ptr| tracking.initNanoTrackers(ptr[0..nlen]) else 0;
    if (tracker_count == 0) {
        g_app.log.log(slog.Severity.err, "cyclops: nanotrack v3 model load FAILED", .{});
        loaded.store(true, .release);
        return; // ok stays false -> the app exits
    }
    g_app.log.log(slog.Severity.debug1, "cyclops: nanotrack v3 tracker loaded ({d} bytes, {d} instances)", .{ nlen, tracker_count });
    if (std.c.getenv("CYCLOPS_INT8")) |s| {
        e.vis.setInt8(!std.mem.eql(u8, std.mem.span(s), "0"));
    }
    if (std.c.getenv("CYCLOPS_BATCH")) |s| {
        tracking.g_batch_on = !std.mem.eql(u8, std.mem.span(s), "0");
    }
    g_app.lfm = e.model_create_ex_named("lfm", LFM_SYSTEM, 96, 0.0, 0.9, 40);
    if (g_app.lfm == null) g_app.log.log(slog.Severity.warning, "cyclops: lfm model load failed (UI parse disabled)", .{});
    ok.store(true, .release);
    loaded.store(true, .release);
}

fn renderLoader(step: usize, loader: ?*LoadingUi) void {
    if (loader) |view| view.render(step) catch {};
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
    if (loader) |view| {
        view.paint(dst, stride, w, h);
    } else {
        // FIXME Keep a minimal native fallback if the declarative scene cannot start.
        const ts: usize = 5;
        const title = "CYCLOPS";
        const tw = title.len * 8 * ts;
        const tx = if (w > tw) (w - tw) / 2 else 0;
        const ty = if (h > 220) h / 2 - 90 else 40;
        drawText(dst, stride, w, h, tx, ty, title, ts, 0x7a, 0xd0, 0xff);
        const cell = 2 * (2 * 5 + 5);
        const label = "loading models";
        const lw = label.len * 8 * 2;
        const row_w = cell + 8 + lw;
        const rx = if (w > row_w) (w - row_w) / 2 else 0;
        const ry = ty + 8 * ts + 28;
        drawBraille(dst, stride, w, h, rx, ry, BRAILLE[step % BRAILLE.len], 5, 0xfa, 0xb2, 0x83);
        drawText(dst, stride, w, h, rx + cell + 8, ry, label, 2, 0xc8, 0xc8, 0xd0);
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

    _ = g_app.log.registerVerbose("cyclops", 4, slog.Severity.notice);
    g_app.log.log(slog.Severity.debug1, "cyclops: starting ({s})", .{build_model.name});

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
    g_app.log.log(slog.Severity.debug1, "cyclops: window {d}x{d} buffers rc={d}", .{ size[0], size[1], cbrc });
    g_app.win = win;

    var loading_ui: ?LoadingUi = LoadingUi.init(std.heap.c_allocator, g_win_w, g_win_h) catch |err| blk: {
        g_app.log.log(slog.Severity.warning, "cyclops: declarative loader unavailable ({s}); using native fallback", .{@errorName(err)});
        break :blk null;
    };
    defer if (loading_ui) |*view| view.deinit();

    // Post the first complete frame while hidden so the window is never shown with an uninitialized buffer.
    if (loading_ui) |*view| {
        renderLoader(0, view);
    } else {
        renderLoader(0, null);
    }
    var vis: i32 = 1;
    _ = screen_set_window_property_iv(win, SCREEN_PROPERTY_VISIBLE, &vis);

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
        if (loading_ui) |*view| {
            renderLoader(step, view);
        } else {
            renderLoader(step, null);
        }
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
        g_app.log.log(slog.Severity.debug1, "cyclops: viewfinder on unit {d} (handle {d})", .{ unit, cam });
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
            var tracked_image = track_geometry.TrackImage{ .w = 0, .h = 0, .len = 0 };
            if (frame_updated) {
                tracked_image = track_geometry.resizeRGB(&tracking.g_track_input, g_snap[0..snap_len], snap_w, snap_h, MAX_FRAME_W, MAX_FRAME_H);
                if (track_w != 0 and (track_w != tracked_image.w or track_h != tracked_image.h)) tracking.clearNanoTrackers();
                track_w = tracked_image.w;
                track_h = tracked_image.h;
                if (tracking.storeTrackHistory(gen, snap_time_ns, tracking.g_track_input[0..tracked_image.len], tracked_image.w, tracked_image.h) == .allocation_failed) {
                    g_app.log.log(slog.Severity.warning, "cyclops: tracker frame history allocation failed; stale-anchor catch-up disabled", .{});
                }
            }

            // Snapshot a finished result under the detector lock. The worker
            // leaves result storage untouched until the UI acknowledges it, so
            // tracker initialization and history scheduling can happen unlocked.
            var result_ready = false;
            var result_same = false;
            var result_nd: isize = 0;
            var result_frame_idx: u32 = 0;
            var result_completed_ns: u64 = 0;
            var result_time_s: f32 = 0;
            lockMutex(&g_det_mutex);
            if (g_det_result != local_result) {
                local_result = g_det_result;
                result_ready = true;
                result_nd = g_det_result_n;
                result_frame_idx = g_det_frame_idx;
                result_completed_ns = g_det_done_complete_ns;
                result_time_s = g_det_time_s;
                result_same = g_det_done_query_gen == request_generation and
                    query_generation == request_generation and
                    std.mem.eql(u8, std.mem.sliceTo(&g_det_qz_done, 0), std.mem.sliceTo(&qz, 0));

                if (!result_same) {
                    g_det_n = 0;
                }
            }
            g_det_mutex.unlock();

            if (result_ready) {
                if (result_same) {
                    g_det_n = if (result_nd > 0) result_nd else 0;
                    if (result_nd > 0) g_det_out = g_det_result_out;

                    if (qz[0] == 0) {
                        g_det_n = 0;
                        g_alert_armed = true;
                    } else if (result_nd > 0) {
                        const nn: usize = @intCast(result_nd);
                        const anchor_size = track_geometry.resizeRGB(&tracking.g_track_anchor, g_det_frame[0 .. g_det_w * g_det_h * 3], g_det_w, g_det_h, MAX_FRAME_W, MAX_FRAME_H);
                        tracking.reinitTrackers(
                            tracking.g_track_anchor[0..anchor_size.len],
                            anchor_size.w,
                            anchor_size.h,
                            g_det_out[0..nn],
                            result_time_s,
                            if (nowNs() > g_t0_ns) @as(f32, @floatFromInt(nowNs() - g_t0_ns)) / 1e9 else result_time_s,
                            query_generation,
                            query_text,
                        );
                        if (track_geometry.isColorQualifiedVehicleQuery(query_text)) {
                            tracking.scheduleTrackerHistoryCatchup(result_frame_idx, g_frame_seen);
                        } else {
                            tracking.cancelTrackerCatchup();
                        }

                        if (action == .alert and g_alert_armed) {
                            g_app.log.logCode(ALERT_CODE, slog.Severity.notice, "cyclops: ALERT \"{s}\" detected ({d}) — {s}", .{
                                std.mem.sliceTo(&qz, 0), nn, alert[0..alert_len],
                            });
                            g_alert_armed = false;
                        }
                    } else {
                        tracking.clearNanoTrackers();
                        g_alert_armed = true;
                    }

                    lockMutex(&g_app.mutex);
                    g_app.refreshing = false;
                    g_app.mutex.unlock();
                } else {
                    // A result from an earlier prompt must not leave boxes or
                    // tracker catch-up associated with the active prompt.
                    g_det_n = 0;
                    tracking.cancelTrackerCatchup();
                }
            }

            // Acknowledge the stable result only after consuming its source
            // frame and boxes, then queue the next detection if a fresh camera
            // frame is available.
            lockMutex(&g_det_mutex);
            if (result_ready) g_det_busy = false;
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

            // Start the HUD age immediately before rendering this accepted
            // result. Completion time is retained separately so UI delivery
            // delays can still be measured without making the HUD look stale.
            if (result_ready and result_same and result_nd >= 0 and qz[0] != 0) {
                const accepted_ns = monotonicNowNs();
                g_det_ui_accept_ns.store(accepted_ns, .release);
                if (g_profile and result_completed_ns != 0) {
                    const accept_delay_ns = if (accepted_ns > result_completed_ns) accepted_ns - result_completed_ns else 0;
                    g_app.log.log(slog.Severity.debug1, "cyclops: result accepted query=\"{s}\" ui-delay={d:.1}ms", .{
                        std.mem.sliceTo(&qz, 0), @as(f64, @floatFromInt(accept_delay_ns)) / 1e6,
                    });
                }
            }

            render(g_snap[0..snap_len], snap_w, snap_h, std.mem.sliceTo(&qz, 0), input[0..input_len], action, refreshing);

            // Render first, then perform tracker work. Catch-up is limited to
            // one historical frame per displayed camera frame; normal tracking
            // and catch-up have separate timings in CYCLOPS_PROFILE logs.
            var track_ns: u64 = 0;
            var catchup_ns: u64 = 0;
            var catchup_frames: usize = 0;
            if (frame_updated) {
                const track_started_ns = if (g_profile) nowNs() else 0;
                tracking.trackStep(tracking.g_track_input[0..tracked_image.len], tracked_image.w, tracked_image.h, snap_time_ns);
                if (g_profile) {
                    const track_ended_ns = nowNs();
                    track_ns = if (track_ended_ns > track_started_ns) track_ended_ns - track_started_ns else 0;
                }

                const catchup_started_ns = if (g_profile) nowNs() else 0;
                catchup_frames = tracking.advanceTrackerHistoryCatchup(1);
                if (g_profile) {
                    const catchup_ended_ns = nowNs();
                    catchup_ns = if (catchup_ended_ns > catchup_started_ns) catchup_ended_ns - catchup_started_ns else 0;
                    tracking.profileTick(track_ns, catchup_ns, catchup_frames, tracking.g_n_vt, 0, catchup_ended_ns, &g_app.log);
                }
            }

            dispatchPendingInstruction();
        }
        std.Io.sleep(io, .fromMilliseconds(5), .awake) catch {};
    }
    return 0;
}
