const std = @import("std");
const e = @import("agents");
const slog = @import("qnx_slog2");
const track_geometry = @import("tracker.zig");

const MAX_FRAME_W = 1280;
const MAX_FRAME_H = 720;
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
var g_catchup_next_gen: u32 = 0;
var g_catchup_remaining: u32 = 0;
pub var g_track_input: [TRACK_FRAME_BYTES]u8 = undefined;
pub var g_track_anchor: [TRACK_FRAME_BYTES]u8 = undefined;

//FIXME: - NanoTrack V3 trackers as an aux for the Falcon Perception 0.5 fps detector... keeps boxes looking smooth as butter
pub const MAX_VT = 24;
pub const VTrack = struct {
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
pub var g_vtracks: [MAX_VT]VTrack = @splat(VTrack{});
pub var g_n_vt: usize = 0;
pub var g_batch_on = false; //FIXME batch the search backbone (false here) but CYCLOPS_BATCH=1 enables
pub var g_vis: [MAX_VT]usize = @splat(0);
pub var g_n_vis: usize = 0;

var g_det_serial: u32 = 0;

var g_prof_frames: u64 = 0;
var g_prof_track_ns: u64 = 0;
var g_prof_catchup_ns: u64 = 0;
var g_prof_catchup_frames: u64 = 0;
var g_prof_frame_ns: u64 = 0;
var g_prof_conf_sum: f64 = 0;
var g_prof_tracks: u64 = 0;
var g_prof_last_ns: u64 = 0;
//MARK: - box tracker (per-frame NCC patch match, main thread)
pub var g_trk_scale: usize = 1; // 1 = full res; 2/4 = 1/2, 1/4 res
const TRK_MAX = 64;
const TRK_PATCH_MAX = 48; // max patch edge, in tracker px (use most of the box)
const TRK_MIN_SRC: usize = 24; // min patch edge, in *source* px (below this too little texture)
const TRK_R_SRC: usize = 10; // per-frame search radius, in source px (~ the px/frame a car moves)
const TRK_R_ACQ_SRC: usize = 320; // NEW-track acquire radius, in source px (near-global)
const TRK_ACQ_STEP: isize = 12; // coarse-acquire step (px); a fine pass follows
pub const TRACK_CONF_MIN: f32 = 0.9; // suppress uncertain tracks in association, updates, and rendering
pub const NMS_IOU: f32 = 0.5; // tracked boxes overlapping more than this are duplicates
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

var g_tmpl_refresh = true;
pub fn clearNanoTrackers() void {
    cancelTrackerCatchup();
    var i: usize = 0;
    while (i < g_n_vt) : (i += 1) {
        if (g_vtracks[i].st.zf.len > 0) std.heap.c_allocator.free(g_vtracks[i].st.zf);
        g_vtracks[i].st.zf = &.{};
    }
    g_n_vt = 0; //TODO Free every tracker's template buffer.
}

const TrackFrame = struct { bytes: []const u8, w: usize, h: usize, time_ns: u64 };

pub fn detectionAgeSeconds(done_ns: u64, now_ns: u64) f32 {
    if (done_ns == 0) return 0;
    return if (now_ns > done_ns) @as(f32, @floatFromInt(now_ns - done_ns)) / 1e9 else 0;
}

pub const HistoryStoreResult = enum { stored, disabled, allocation_failed };

pub fn storeTrackHistory(gen: u32, time_ns: u64, image: []const u8, w: usize, h: usize) HistoryStoreResult {
    if (g_track_history_disabled) return .disabled;
    const len = w * h * 3;
    if (w == 0 or h == 0 or w > TRACK_FRAME_W or h > TRACK_FRAME_H or len > TRACK_FRAME_BYTES or image.len < len) return .disabled;
    if (g_track_history_stride != 0 and g_track_history_stride != len) {
        std.heap.c_allocator.free(g_track_history_data);
        g_track_history_data = &.{};
        g_track_history_stride = 0;
        @memset(&g_track_history_meta, .{});
    }
    if (g_track_history_data.len == 0) {
        g_track_history_data = std.heap.c_allocator.alloc(u8, TRACK_HISTORY_CAP * len) catch {
            g_track_history_disabled = true;
            return .allocation_failed;
        };
        g_track_history_stride = len;
        @memset(&g_track_history_meta, .{});
    }
    const slot: usize = @as(usize, @intCast(gen)) % TRACK_HISTORY_CAP;
    const dst = g_track_history_data[slot * g_track_history_stride ..][0..len];
    @memcpy(dst, image[0..len]);
    g_track_history_meta[slot] = .{ .valid = true, .gen = gen, .time_ns = time_ns, .w = w, .h = h, .len = len };
    return .stored;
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
pub fn reinitTrackers(anchor_img: []const u8, W: usize, H: usize, boxes: []const e.Box, t_s: f32, now_s: f32, query_generation: u32, query: []const u8) void {
    const vt = g_vt orelse return;
    cancelTrackerCatchup();
    const wf: f32 = @floatFromInt(W);
    const hf: f32 = @floatFromInt(H);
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
pub fn trackStep(img: []const u8, W: usize, H: usize, now: u64) void {
    var ids: [MAX_VT]usize = undefined;
    var n: usize = 0;
    for (g_vtracks[0..g_n_vt], 0..) |track, i| {
        // Catch-up tracks are being advanced through historical frames. Do not
        // move them to a newer live frame until that ordered replay completes.
        if (!track.active or track.catchup) continue;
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

const CatchupRange = struct { first_gen: u32, frame_count: u32 };

fn historyCatchupRange(anchor_gen: u32, current_gen: u32) ?CatchupRange {
    const delta = current_gen -% anchor_gen;
    if (delta == 0) return null;
    const cap: u32 = @intCast(TRACK_HISTORY_CAP);
    const first_offset = if (delta >= cap) delta - (cap - 1) else 1;
    return .{
        .first_gen = anchor_gen +% first_offset,
        .frame_count = delta - first_offset + 1,
    };
}

pub fn scheduleTrackerHistoryCatchup(anchor_gen: u32, current_gen: u32) void {
    // reinitTrackers has already replaced the previous track set; reset only
    // the cursor here so its newly seeded `catchup` flags remain intact.
    g_catchup_remaining = 0;
    const range = historyCatchupRange(anchor_gen, current_gen) orelse {
        cancelTrackerCatchup();
        return;
    };
    if (g_track_history_data.len == 0) {
        cancelTrackerCatchup();
        return;
    }
    var pending = false;
    for (g_vtracks[0..g_n_vt]) |track| pending = pending or (track.active and track.catchup);
    if (!pending) return;
    g_catchup_next_gen = range.first_gen;
    g_catchup_remaining = range.frame_count;
}

/// Advance at most `max_frames` historical frames. This is intentionally a
/// small, explicit budget so callers can put it after rendering and avoid a
/// detector-result-sized pause in the UI loop.
pub fn advanceTrackerHistoryCatchup(max_frames: usize) usize {
    if (g_catchup_remaining == 0 or max_frames == 0) return 0;
    var processed: usize = 0;
    while (processed < max_frames and g_catchup_remaining > 0) : (processed += 1) {
        if (trackHistoryFrame(g_catchup_next_gen)) |frame| {
            trackCatchupStep(frame.bytes, frame.w, frame.h, frame.time_ns);
        }
        g_catchup_next_gen +%= 1;
        g_catchup_remaining -= 1;
    }
    if (g_catchup_remaining == 0) cancelTrackerCatchup();
    return processed;
}

fn setTemplate(t: *Track, gray: []const u8, gw: usize, gh: usize, cx: isize, cy: isize, tw: usize, th: usize) void {
    const ox = track_geometry.clampUsize(cx - @as(isize, @intCast(tw / 2)), 0, gw - tw);
    const oy = track_geometry.clampUsize(cy - @as(isize, @intCast(th / 2)), 0, gh - th);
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
    const ox = track_geometry.clampUsize(cx - @as(isize, @intCast(t.tpx / 2)), 0, gw - t.tpx);
    const oy = track_geometry.clampUsize(cy - @as(isize, @intCast(t.tpy / 2)), 0, gh - t.tpy);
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

    track_geometry.fillGray(g_gray[0 .. gw * gh], anchor_rgb, aw, ah, g_trk_scale);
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
    track_geometry.fillGray(g_gray[0 .. gw * gh], rgb, w, h, g_trk_scale);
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

pub fn initNanoTrackers(model: []const u8) usize {
    for (0..VT_POOL) |pi| {
        g_vt_pool[pi] = e.vis.init(std.heap.c_allocator, model) catch null;
        if (g_vt_pool[pi] == null) break;
    }
    g_vt = g_vt_pool[0];
    var count: usize = 0;
    for (g_vt_pool) |item| if (item != null) {
        count += 1;
    };
    return count;
}

pub fn clearTemplateTrackers() void {
    g_n_tracks = 0;
}

pub fn cancelTrackerCatchup() void {
    g_catchup_remaining = 0;
    for (g_vtracks[0..g_n_vt]) |*track| track.catchup = false;
}

pub fn selectVisibleTracks(det_n: isize) void {
    g_n_vis = 0;
    var cand: [MAX_VT]usize = undefined;
    var nc: usize = 0;
    var i: usize = 0;
    while (i < g_n_vt) : (i += 1) {
        if (g_vtracks[i].active and g_vtracks[i].conf >= TRACK_CONF_MIN) {
            cand[nc] = i;
            nc += 1;
        }
    }
    var s: usize = 1;
    while (s < nc) : (s += 1) {
        const ci = cand[s];
        var b: usize = s;
        while (b > 0 and g_vtracks[cand[b - 1]].conf < g_vtracks[ci].conf) : (b -= 1) cand[b] = cand[b - 1];
        cand[b] = ci;
    }
    const cap: usize = if (det_n < 0) nc else @min(nc, @as(usize, @intCast(det_n)));
    for (cand[0..nc]) |ci| {
        if (g_n_vis >= cap) break;
        const bx = e.Box{ .x = g_vtracks[ci].cx, .y = g_vtracks[ci].cy, .h = g_vtracks[ci].h, .w = g_vtracks[ci].w, .score = 0 };
        var dup = false;
        for (g_vis[0..g_n_vis]) |kj| {
            const kb = e.Box{ .x = g_vtracks[kj].cx, .y = g_vtracks[kj].cy, .h = g_vtracks[kj].h, .w = g_vtracks[kj].w, .score = 0 };
            if (track_geometry.boxIou(bx, kb) > NMS_IOU) {
                dup = true;
                break;
            }
        }
        if (dup) continue;
        g_vis[g_n_vis] = ci;
        g_n_vis += 1;
    }
}

pub fn profileTick(track_ns: u64, catchup_ns: u64, catchup_frames: usize, n_tracks: usize, conf_sum: f64, now: u64, log: *slog.Logger) void {
    g_prof_frames += 1;
    g_prof_track_ns += track_ns;
    g_prof_catchup_ns += catchup_ns;
    g_prof_catchup_frames += catchup_frames;
    g_prof_conf_sum += conf_sum;
    g_prof_tracks += n_tracks;
    if (g_prof_last_ns == 0) {
        g_prof_last_ns = now;
        return;
    }
    if (now - g_prof_last_ns < 2 * std.time.ns_per_s) return;
    const dt: f64 = @floatFromInt(now - g_prof_last_ns);
    const frames: f64 = @floatFromInt(g_prof_frames);
    const fps = frames * 1e9 / dt;
    const trk_ms = @as(f64, @floatFromInt(g_prof_track_ns)) / 1e6 / frames;
    const catchup_ms = @as(f64, @floatFromInt(g_prof_catchup_ns)) / 1e6 / frames;
    const avg_conf = if (g_prof_tracks == 0) 0 else g_prof_conf_sum / @as(f64, @floatFromInt(g_prof_tracks));
    const avg_tracks = @divTrunc(g_prof_tracks, g_prof_frames);
    log.log(slog.Severity.info, "cyclops: fps={d:.1} trk={d:.2}ms catchup={d:.2}ms replay={d:.2}/frame tracks={d} conf={d:.2} scale={d}", .{
        fps, trk_ms, catchup_ms, @as(f64, @floatFromInt(g_prof_catchup_frames)) / frames, avg_tracks, avg_conf, g_trk_scale,
    });
    g_prof_frames = 0;
    g_prof_track_ns = 0;
    g_prof_catchup_ns = 0;
    g_prof_catchup_frames = 0;
    g_prof_conf_sum = 0;
    g_prof_tracks = 0;
    g_prof_last_ns = now;
}

test "tracker history catch-up skips the anchor and caps replay length" {
    const short = historyCatchupRange(40, 47).?;
    try std.testing.expectEqual(@as(u32, 41), short.first_gen);
    try std.testing.expectEqual(@as(u32, 7), short.frame_count);

    const long = historyCatchupRange(10, 410).?;
    try std.testing.expectEqual(@as(u32, 111), long.first_gen);
    try std.testing.expectEqual(@as(u32, 300), long.frame_count);

    const wrapped = historyCatchupRange(std.math.maxInt(u32) - 2, 2).?;
    try std.testing.expectEqual(std.math.maxInt(u32) - 1, wrapped.first_gen);
    try std.testing.expectEqual(@as(u32, 5), wrapped.frame_count);
    try std.testing.expect(historyCatchupRange(9, 9) == null);
}
