//TODO Falcon-Perception we use either 600M or 300M but skew towards accuracy.

const std = @import("std");
const c = @import("constants.zig");
const mt = @import("mats.zig");
const dm = @import("dequant.zig");
const hyper = @import("accelerator.zig");

const V8 = @Vector(8, f32);

pub const Box = extern struct { x: f32, y: f32, h: f32, w: f32, score: f32 };

const MAX_SEQ_CAP: usize = 2048;

const Cfg = struct {
    dim: usize = 1024,
    n_layers: usize = 28,
    n_heads: usize = 16,
    n_kv_heads: usize = 8,
    head_dim: usize = 128,
    ffn_dim: usize = 3072,
    vocab: usize = 65536,
    eps: f32 = 1e-5,
    rope_theta: f64 = 10000.0,
    max_seq: usize = 8192,
    patch: usize = 16,
    coord_enc_dim: usize = 512,
    coord_dec_dim: usize = 8192,
    coord_out_dim: usize = 2048,
    coord_token_id: i32 = 240,
    size_enc_dim: usize = 512,
    size_dec_dim: usize = 8192,
    size_out_dim: usize = 2048,
    size_token_id: i32 = 241,
    img_id: i32 = 227,
    image_cls_token_id: i32 = 244,
    image_reg_ids: [4]i32 = .{ 245, 246, 247, 248 },
    img_end_id: i32 = 230,
    eos_id: i32 = 11,
    end_of_query_id: i32 = 263,
    coord_bins: usize = 1024,
    size_bins: usize = 1024,
};

const Weights = struct {
    token_emb: c.QuantizedTensor = .{},
    output: c.QuantizedTensor = .{},
    final_norm: []const f32 = &.{},
    img_projector: c.QuantizedTensor = .{},
    coord_enc_embed: []const f32 = &.{},
    coord_enc_transform: c.QuantizedTensor = .{},
    coord_dec_w1: c.QuantizedTensor = .{},
    coord_dec_w2: c.QuantizedTensor = .{},
    size_enc_embed: []const f32 = &.{},
    size_enc_transform: c.QuantizedTensor = .{},
    size_dec_w1: c.QuantizedTensor = .{},
    size_dec_w2: c.QuantizedTensor = .{},
    golden: []const f32 = &.{},
    layers: []Layer = &.{},
};

const Layer = struct {
    wqkv: c.QuantizedTensor = .{},
    wo: c.QuantizedTensor = .{},
    w13: c.QuantizedTensor = .{},
    w2: c.QuantizedTensor = .{},
    sinks: []const f32 = &.{},
};

const State = struct {
    cap: usize = 0,
    pos: usize = 0,
    h: []f32 = &.{},
    xr: []f32 = &.{},
    qkv: []f32 = &.{},
    q: []f32 = &.{},
    att_out: []f32 = &.{},
    proj: []f32 = &.{},
    logits: []f32 = &.{},
    coord_logits: []f32 = &.{},
    scores: []f32 = &.{},
    kcache: []f32 = &.{},
    vcache: []f32 = &.{},
    rope_cos: []f32 = &.{},
    rope_sin: []f32 = &.{},
};

const F = struct {
    cfg: Cfg,
    w: Weights,
    s: State,
    rope_freq: []f32 = &.{},
    cur_sinks: []f32 = &.{},
    last_h: usize = 0,
    last_tok: i32 = 0,
    cur_pos_t: i64 = 0,
};

var g_falcon: ?*F = null;

// Cap on the longer side of the input image before patching (the official processor's
// max_dimension, default 1024). Lowering it cuts the image-token count — and therefore
// the O(L^2) attention — at some detection-detail cost.
var g_max_dim: usize = 1024;

pub fn setMaxDim(d: usize) void {
    if (d >= 64) g_max_dim = d;
}

// profiling (FALCON_PROFILE): emb,img,rope,norm,qkv,qkrope,attn,wo,ffnnorm,ffn,out
pub var g_prof: [12]u64 = [12]u64{ 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 };
pub var g_dec_ns: u64 = 0;
pub var g_dec_steps: u64 = 0;
pub var g_prep_ns: u64 = 0;

fn metaU32(gguf: *c.GGUFMetadata, name: []const u8, comptime def: usize) usize {
    return @intFromFloat(gguf.number_meta.get(name) orelse @as(f64, @floatFromInt(def)));
}

fn metaStr(gguf: *c.GGUFMetadata, name: []const u8, def: []const u8) []const u8 {
    return gguf.string_meta.get(name) orelse def;
}

fn readF32Tensor(allocator: std.mem.Allocator, ctx: *c.Context, base: usize, t: c.GGUFTensor) ![]f32 {
    const out = try allocator.alloc(f32, t.n_elements);
    const data = ctx.gguf_uint8.?;
    const off = base + t.offset;
    if (t.quant_type == .F32) {
        for (0..t.n_elements) |i| out[i] = @bitCast(std.mem.readInt(u32, data[off + i * 4 ..][0..4], .little));
    } else {
        dm.dequantizeRow(ctx, out, off, t.n_elements, t.quant_type);
    }
    return out;
}

fn loadQuant(ctx: *c.Context, gguf: *c.GGUFMetadata, name: []const u8, rows: usize, cols: usize) ?c.QuantizedTensor {
    const t = gguf.tensors.get(name) orelse return null;
    const base = gguf.tensor_data_offset;
    const row_sz = mt.getRowSize(cols, t.quant_type);
    const off = base + t.offset;
    var qt = c.QuantizedTensor{
        .data_offset = off,
        .quant_type = t.quant_type,
        .rows = rows,
        .cols = cols,
        .row_size = row_sz,
        .deq_row_func = dm.getDeqRowFunc(t.quant_type),
    };
    switch (t.quant_type) {
        .F32, .F16, .BF16 => {},
        else => {
            const total = rows * row_sz;
            qt.local_u8 = ctx.gguf_uint8.?[off..][0..total];
            qt.local_i8 = @ptrCast(ctx.gguf_uint8.?[off..][0..total]);
            qt.data_ptr = @intCast(off);
        },
    }
    return qt;
}

fn loadF32(ctx: *c.Context, gguf: *c.GGUFMetadata, allocator: std.mem.Allocator, name: []const u8) ![]f32 {
    const t = gguf.tensors.get(name) orelse return error.MissingTensor;
    return readF32Tensor(allocator, ctx, gguf.tensor_data_offset, t);
}

fn rmsNormNW(x: []f32, n: usize, eps: f32) void {
    var ss: f32 = 0.0;
    const n8 = n & ~@as(usize, 7);
    var i: usize = 0;
    while (i < n8) : (i += 8) {
        const v: V8 = x[i..][0..8].*;
        ss += @reduce(.Add, v * v);
    }
    while (i < n) : (i += 1) ss += x[i] * x[i];
    const inv = 1.0 / @sqrt(ss / @as(f32, @floatFromInt(n)) + eps);
    const iv: V8 = @splat(inv);
    i = 0;
    while (i < n8) : (i += 8) x[i..][0..8].* = x[i..][0..8].* * iv;
    while (i < n) : (i += 1) x[i] *= inv;
}

fn rmsNormW(x: []f32, w: []const f32, n: usize, eps: f32) void {
    var ss: f32 = 0.0;
    for (0..n) |i| ss += x[i] * x[i];
    const inv = 1.0 / @sqrt(ss / @as(f32, @floatFromInt(n)) + eps);
    for (0..n) |i| x[i] = w[i] * inv * x[i];
}

fn dot(a: []const f32, b: []const f32) f32 {
    var s: V8 = @splat(0.0);
    const n8 = a.len & ~@as(usize, 7);
    var i: usize = 0;
    while (i < n8) : (i += 8) s = @mulAdd(V8, a[i..][0..8].*, b[i..][0..8].*, s);
    var acc: f32 = @reduce(.Add, s);
    while (i < a.len) : (i += 1) acc += a[i] * b[i];
    return acc;
}

fn matvecF32(out: []f32, x: []const f32, w: []const f32, rows: usize, cols: usize) void {
    for (0..rows) |r| out[r] = dot(x, w[r * cols ..][0..cols]);
}

fn rotPair(x: []f32, base: usize, i: usize, cs: f32, sn: f32) void {
    const e = x[base + 2 * i];
    const o = x[base + 2 * i + 1];
    x[base + 2 * i] = e * cs - o * sn;
    x[base + 2 * i + 1] = e * sn + o * cs;
}

fn catmull(s: f32) f32 {
    const a = @abs(s);
    if (a <= 1.0) return 1.5 * a * a * a - 2.5 * a * a + 1.0;
    if (a < 2.0) return -0.5 * a * a * a + 2.5 * a * a - 4.0 * a + 2.0;
    return 0.0;
}

fn clampIdx(i: isize, n: usize) usize {
    if (i < 0) return 0;
    const nn: isize = @intCast(n);
    if (i >= nn) return n - 1;
    return @intCast(i);
}

fn resizeBicubic(dst: []u8, dw: usize, dh: usize, src: []const u8, sw: usize, sh: usize) void {
    const xr = @as(f32, @floatFromInt(sw)) / @as(f32, @floatFromInt(dw));
    const yr = @as(f32, @floatFromInt(sh)) / @as(f32, @floatFromInt(dh));
    var y: usize = 0;
    while (y < dh) : (y += 1) {
        const fy = (@as(f32, @floatFromInt(y)) + 0.5) * yr - 0.5;
        const y0: isize = @intFromFloat(@floor(fy));
        var x: usize = 0;
        while (x < dw) : (x += 1) {
            const fx = (@as(f32, @floatFromInt(x)) + 0.5) * xr - 0.5;
            const x0: isize = @intFromFloat(@floor(fx));
            for (0..3) |ch| {
                var acc: f32 = 0.0;
                var j: isize = -1;
                while (j <= 2) : (j += 1) {
                    const wy = catmull(fy - @as(f32, @floatFromInt(y0 + j)));
                    if (wy == 0.0) continue;
                    const sy = clampIdx(y0 + j, sh);
                    var i: isize = -1;
                    while (i <= 2) : (i += 1) {
                        const wx = catmull(fx - @as(f32, @floatFromInt(x0 + i)));
                        if (wx == 0.0) continue;
                        const sx = clampIdx(x0 + i, sw);
                        acc += wx * wy * @as(f32, @floatFromInt(src[(sy * sw + sx) * 3 + ch]));
                    }
                }
                dst[(y * dw + x) * 3 + ch] = @intFromFloat(std.math.clamp(@round(acc), 0, 255));
            }
        }
    }
}

fn resizeImageIfNecessary(w0: usize, h0: usize, shortest: usize, longest: usize) [2]usize {
    if (w0 >= shortest and w0 <= longest and h0 >= shortest and h0 <= longest) return .{ w0, h0 };
    const wf: f32 = @floatFromInt(w0);
    const hf: f32 = @floatFromInt(h0);
    const ar = wf / hf;
    var nw: usize = 0;
    var nh: usize = 0;
    if (w0 < shortest or h0 < shortest) {
        if (w0 < h0) {
            nw = shortest;
            nh = @intFromFloat(@as(f32, @floatFromInt(nw)) / ar);
        } else {
            nh = shortest;
            nw = @intFromFloat(@as(f32, @floatFromInt(nh)) * ar);
        }
    } else {
        if (w0 < h0) {
            nw = longest;
            nh = @intFromFloat(@as(f32, @floatFromInt(nw)) / ar);
        } else {
            nh = longest;
            nw = @intFromFloat(@as(f32, @floatFromInt(nh)) * ar);
        }
    }
    if (nw > longest) {
        nw = longest;
        nh = @intFromFloat(@as(f32, @floatFromInt(nw)) / ar);
    }
    if (nh > longest) {
        nh = longest;
        nw = @intFromFloat(@as(f32, @floatFromInt(nh)) * ar);
    }
    return .{ @max(1, nw), @max(1, nh) };
}

fn pyRound(x: f32) f32 {
    const f = @floor(x);
    const diff = x - f;
    if (diff < 0.5) return f;
    if (diff > 0.5) return f + 1.0;
    return if (@mod(f, 2.0) == 0.0) f else f + 1.0;
}

const Pre = struct { th: usize, tw: usize, pix: []u8 };

fn preprocess(allocator: std.mem.Allocator, rgb: []const u8, w: usize, h: usize, patch: usize) !Pre {
    const min_pixels: usize = 56 * 56;
    const max_pixels: usize = 28 * 28 * 1280;
    // step 1: keep within [256, max_dim] (matches processing_falcon_perception.resize_image_if_necessary)
    const s1 = resizeImageIfNecessary(w, h, 256, g_max_dim);
    var cur: []const u8 = rgb;
    var cw = w;
    var ch = h;
    var tmp: ?[]u8 = null;
    if (s1[0] != w or s1[1] != h) {
        tmp = try allocator.alloc(u8, s1[0] * s1[1] * 3);
        resizeBicubic(tmp.?, s1[0], s1[1], rgb, w, h);
        cur = tmp.?;
        cw = s1[0];
        ch = s1[1];
    }
    defer if (tmp) |t| allocator.free(t);

    // step 2: smart_resize to multiples of `patch` within [min_pixels, max_pixels] (Python round)
    const fp: f32 = @floatFromInt(patch);
    var th = @as(usize, @intFromFloat(pyRound(@as(f32, @floatFromInt(ch)) / fp))) * patch;
    var tw = @as(usize, @intFromFloat(pyRound(@as(f32, @floatFromInt(cw)) / fp))) * patch;
    if (th * tw > max_pixels) {
        const beta = @sqrt(@as(f32, @floatFromInt(ch * cw)) / @as(f32, @floatFromInt(max_pixels)));
        th = @as(usize, @intFromFloat(@floor(@as(f32, @floatFromInt(ch)) / beta / fp))) * patch;
        tw = @as(usize, @intFromFloat(@floor(@as(f32, @floatFromInt(cw)) / beta / fp))) * patch;
    } else if (th * tw < min_pixels) {
        const beta = @sqrt(@as(f32, @floatFromInt(min_pixels)) / @as(f32, @floatFromInt(ch * cw)));
        th = @as(usize, @intFromFloat(@ceil(@as(f32, @floatFromInt(ch)) * beta / fp))) * patch;
        tw = @as(usize, @intFromFloat(@ceil(@as(f32, @floatFromInt(cw)) * beta / fp))) * patch;
    }
    th = @max(th, patch);
    tw = @max(tw, patch);
    const pix = try allocator.alloc(u8, tw * th * 3);
    resizeBicubic(pix, tw, th, cur, cw, ch);
    return .{ .th = th, .tw = tw, .pix = pix };
}

const AttnJob = struct {
    f: *F,
    layer: usize,
    L: usize,
    pos0: usize,
    is_prefill: bool,
    img_end_idx: usize,
    next: *std.atomic.Value(usize),

    const QB = 4; // queries processed together so each K/V chunk is loaded once

    fn work(t: *AttnJob, _: usize, _: usize, _: usize) void {
        const f = t.f;
        const cfg = f.cfg;
        const nh = cfg.n_heads;
        const hd = cfg.head_dim;
        const qdim = nh * hd;
        const kvdim = nh * hd;
        const scale = 1.0 / @sqrt(@as(f32, @floatFromInt(hd)));
        const total = t.pos0 + t.L;
        const layer_k = f.s.kcache[t.layer * f.s.cap * kvdim ..];
        const layer_v = f.s.vcache[t.layer * f.s.cap * kvdim ..];
        const scores = f.s.scores;
        const qall = f.s.q;
        const oall = f.s.att_out;

        var qb0: usize = 0;
        while (true) {
            qb0 = t.next.fetchAdd(QB, .monotonic);
            if (qb0 >= t.L) break;
            const qn = @min(QB, t.L - qb0);
            for (0..nh) |hh| {
                var best: [QB]f32 = undefined;
                var inv: [QB]f32 = undefined;
                var lse: [QB]f32 = undefined;
                inline for (0..QB) |qi| best[qi] = -std.math.inf(f32);

                // Pass 1 — scores. Load each K chunk once and reuse it for all QB
                // queries (this is what makes the kernel bandwidth-bound otherwise).
                var kv: usize = 0;
                while (kv < total) : (kv += 1) {
                    const kseg = layer_k[kv * kvdim + hh * hd ..][0..hd];
                    var acc: [QB]V8 = undefined;
                    inline for (0..QB) |qi| acc[qi] = @splat(0.0);
                    var j: usize = 0;
                    while (j + 8 <= hd) : (j += 8) {
                        const kvv: V8 = @as(*const [8]f32, @ptrCast(&kseg[j])).*;
                        inline for (0..QB) |qi| {
                            if (qi < qn) {
                                const qseg = qall[(qb0 + qi) * qdim + hh * hd ..][0..hd];
                                acc[qi] = @mulAdd(V8, @as(*const [8]f32, @ptrCast(&qseg[j])).*, kvv, acc[qi]);
                            }
                        }
                    }
                    inline for (0..QB) |qi| {
                        if (qi < qn) {
                            const qt = qb0 + qi;
                            var allow = true;
                            if (t.is_prefill) allow = (kv <= qt) or (qt < t.img_end_idx and kv < t.img_end_idx);
                            if (!allow) {
                                scores[qt * total + kv] = -std.math.inf(f32);
                            } else {
                                const s = @reduce(.Add, acc[qi]) * scale;
                                scores[qt * total + kv] = s;
                                if (s > best[qi]) best[qi] = s;
                            }
                        }
                    }
                }
                // Pass 2 — softmax per query.
                inline for (0..QB) |qi| {
                    if (qi < qn) {
                        const srow = scores[(qb0 + qi) * total ..][0..total];
                        var sum: f32 = 0.0;
                        kv = 0;
                        while (kv < total) : (kv += 1) {
                            const e = @exp(srow[kv] - best[qi]);
                            srow[kv] = e;
                            sum += e;
                        }
                        inv[qi] = 1.0 / sum;
                        lse[qi] = best[qi] + @log(sum);
                    }
                }
                // Pass 3 — weighted sum. Load each V chunk once and reuse for all QB.
                inline for (0..QB) |qi| {
                    if (qi < qn) @memset(oall[(qb0 + qi) * qdim + hh * hd ..][0..hd], 0.0);
                }
                kv = 0;
                while (kv < total) : (kv += 1) {
                    const vseg = layer_v[kv * kvdim + hh * hd ..][0..hd];
                    var p: [QB]f32 = undefined;
                    inline for (0..QB) |qi| {
                        if (qi < qn) p[qi] = scores[(qb0 + qi) * total + kv] * inv[qi];
                    }
                    var j: usize = 0;
                    while (j + 8 <= hd) : (j += 8) {
                        const vv: V8 = @as(*const [8]f32, @ptrCast(&vseg[j])).*;
                        inline for (0..QB) |qi| {
                            if (qi < qn) {
                                if (p[qi] != 0.0) {
                                    const oseg = oall[(qb0 + qi) * qdim + hh * hd ..][0..hd];
                                    oseg[j..][0..8].* = @mulAdd(V8, @splat(p[qi]), vv, oseg[j..][0..8].*);
                                }
                            }
                        }
                    }
                }
                // attention sink
                inline for (0..QB) |qi| {
                    if (qi < qn) {
                        const sink = f.cur_sinks[hh];
                        const ss = 1.0 / (1.0 + @exp(-(lse[qi] - sink)));
                        const oseg = oall[(qb0 + qi) * qdim + hh * hd ..][0..hd];
                        var i: usize = 0;
                        while (i + 8 <= hd) : (i += 8) {
                            oseg[i..][0..8].* = @as(V8, oseg[i..][0..8].*) * @as(V8, @splat(ss));
                        }
                        while (i < hd) : (i += 1) oseg[i] *= ss;
                    }
                }
            }
        }
    }
};

const QkRopeJob = struct {
    f: *F,
    layer: usize,
    pos0: usize,
    pos_hw: ?[]const f32,
    L: usize,
    next: *std.atomic.Value(usize),

    fn work(t: *QkRopeJob, _: usize, _: usize, _: usize) void {
        const f = t.f;
        const cfg = f.cfg;
        const nh = cfg.n_heads;
        const nkv = cfg.n_kv_heads;
        const hd = cfg.head_dim;
        const nf = hd / 4;
        const qdim = nh * hd;
        const kv_dim = nkv * hd;
        const kvdim = nh * hd;
        const rep = nh / nkv;
        const qkv_dim = qdim + 2 * kv_dim;
        const eps = cfg.eps;
        const layer_k = f.s.kcache[t.layer * f.s.cap * kvdim ..];
        const layer_v = f.s.vcache[t.layer * f.s.cap * kvdim ..];
        const total_tokens = t.L;
        while (true) {
            const tt = t.next.fetchAdd(8, .monotonic);
            if (tt >= total_tokens) break;
            const hi = @min(tt + 8, total_tokens);
            for (tt..hi) |tt2| {
                const base = tt2 * qkv_dim;
                const q = f.s.qkv[base..][0..qdim];
                const k8 = f.s.qkv[base + qdim ..][0..kv_dim];
                const v8 = f.s.qkv[base + qdim + kv_dim ..][0..kv_dim];
                for (0..nh) |hh| rmsNormNW(q[hh * hd ..][0..hd], hd, eps);
                for (0..nkv) |kh| rmsNormNW(k8[kh * hd ..][0..hd], hd, eps);

                // temporal rope on q (all heads)
                for (0..nh) |hh| {
                    const b = hh * hd;
                    for (0..nf) |i| rotPair(q, b, i, f.s.rope_cos[tt2 * nf + i], f.s.rope_sin[tt2 * nf + i]);
                }
                // replicate k8/v8 to nh heads; rope the replicated k like the reference
                const kdst = layer_k[(t.pos0 + tt2) * kvdim ..][0..kvdim];
                const vdst = layer_v[(t.pos0 + tt2) * kvdim ..][0..kvdim];
                for (0..nh) |hh| {
                    const src = (hh / rep) * hd;
                    const kb = hh * hd;
                    @memcpy(kdst[kb..][0..hd], k8[src..][0..hd]);
                    @memcpy(vdst[kb..][0..hd], v8[src..][0..hd]);
                    for (0..nf) |i| rotPair(kdst, kb, i, f.s.rope_cos[tt2 * nf + i], f.s.rope_sin[tt2 * nf + i]);
                }
                // golden 2D rope (image tokens only), per head
                if (t.pos_hw) |hw| {
                    const yy = hw[tt2 * 2];
                    const xx = hw[tt2 * 2 + 1];
                    if (!std.math.isNan(yy)) {
                        const g = f.w.golden;
                        for (0..nh) |hh| {
                            const bq = hh * hd + hd / 2;
                            const bk = hh * hd + hd / 2;
                            for (0..nf) |i| {
                                const ang = yy * g[(hh * nf + i) * 2] + xx * g[(hh * nf + i) * 2 + 1];
                                rotPair(q, bq, i, @cos(ang), @sin(ang));
                                rotPair(kdst, bk, i, @cos(ang), @sin(ang));
                            }
                        }
                    }
                }
                @memcpy(f.s.q[tt2 * qdim ..][0..qdim], q);
            }
        }
    }
};

fn forward(f: *F, ctx: *c.Context, tokens: []const i32, is_prefill: bool, coord_xy: ?[]const f32, size_hw: ?[]const f32, pixel: ?Pre, pos_t: []const i64, pos_hw: ?[]const f32, want_logits: bool) void {
    const cfg = f.cfg;
    const dim = cfg.dim;
    const L = tokens.len;
    const nh = cfg.n_heads;
    const nkv = cfg.n_kv_heads;
    const hd = cfg.head_dim;
    const nf = hd / 4;
    const qdim = nh * hd;
    const kv_dim = nkv * hd;
    const qkv_dim = qdim + 2 * kv_dim;
    const ffn = cfg.ffn_dim;
    const eps = cfg.eps;
    const pos0 = f.s.pos;
    const total = pos0 + L;

    var _t = c.nowNs();
    for (0..L) |t| {
        dm.dequantizeRow(ctx, f.s.h[t * dim ..][0..dim], f.w.token_emb.data_offset + @as(usize, @intCast(tokens[t])) * f.w.token_emb.row_size, dim, f.w.token_emb.quant_type);
    }
    g_prof[0] += c.nowNs() - _t;

    const NI0 = 1 + cfg.image_reg_ids.len;
    var img_end_idx: usize = 0;
    if (pixel) |p| {
        _t = c.nowNs();
        const pw = p.tw / cfg.patch;
        const phh = p.th / cfg.patch;
        const npat = pw * phh;
        const pst = cfg.patch * cfg.patch * 3;
        img_end_idx = NI0 + npat;
        // Pack every patch into one [npat x 768] activation matrix and run the
        // image projector as a single batched GEMM, instead of one tiny
        // parallelFor per patch (465 of them).
        const xb = f.s.xr;
        var pi: usize = 0;
        for (0..phh) |yr| {
            for (0..pw) |xc| {
                const pv = xb[pi * pst ..][0..pst];
                for (0..cfg.patch) |dy| {
                    for (0..cfg.patch) |dx| {
                        for (0..3) |ch| {
                            const px = p.pix[((yr * cfg.patch + dy) * p.tw + (xc * cfg.patch + dx)) * 3 + ch];
                            pv[(dy * cfg.patch + dx) * 3 + ch] = @as(f32, @floatFromInt(px)) / 127.5 - 1.0;
                        }
                    }
                }
                pi += 1;
            }
        }
        matmulQuantedBatch(ctx, f.s.proj, dim, xb, pst, npat, f.w.img_projector);
        @memcpy(f.s.h[NI0 * dim ..][0 .. npat * dim], f.s.proj[0 .. npat * dim]);
        g_prof[1] += c.nowNs() - _t;
    }

    if (coord_xy) |xy| injectFourier(ctx, f, tokens, xy, cfg.coord_token_id, .coord);
    if (size_hw) |hw| injectFourier(ctx, f, tokens, hw, cfg.size_token_id, .size);

    _t = c.nowNs();
    for (0..L) |t| {
        const p: f32 = @floatFromInt(pos_t[t]);
        for (0..nf) |i| {
            const ang = p * f.rope_freq[i];
            f.s.rope_cos[t * nf + i] = @cos(ang);
            f.s.rope_sin[t * nf + i] = @sin(ang);
        }
    }
    g_prof[2] += c.nowNs() - _t;

    for (0..cfg.n_layers) |layer| {
        @memcpy(f.cur_sinks, f.w.layers[layer].sinks);

        _t = c.nowNs();
        for (0..L) |t| {
            const hh = f.s.h[t * dim ..][0..dim];
            const xr = f.s.xr[t * dim ..][0..dim];
            @memcpy(xr, hh);
            rmsNormNW(xr, dim, eps);
        }
        g_prof[3] += c.nowNs() - _t;

        _t = c.nowNs();
        matmulQuantedBatch(ctx, f.s.qkv, qkv_dim, f.s.xr, dim, L, f.w.layers[layer].wqkv);
        g_prof[4] += c.nowNs() - _t;

        _t = c.nowNs();
        var qcounter_qk = std.atomic.Value(usize).init(0);
        var qkjob = QkRopeJob{ .f = f, .layer = layer, .pos0 = pos0, .pos_hw = pos_hw, .L = L, .next = &qcounter_qk };
        hyper.init(ctx.n_threads);
        if (!hyper.run(QkRopeJob, L, QkRopeJob.work, &qkjob)) QkRopeJob.work(&qkjob, 0, 0, L);
        g_prof[5] += c.nowNs() - _t;

        var qcounter = std.atomic.Value(usize).init(0);
        var job = AttnJob{ .f = f, .layer = layer, .L = L, .pos0 = pos0, .is_prefill = is_prefill, .img_end_idx = img_end_idx, .next = &qcounter };
        _t = c.nowNs();
        hyper.init(ctx.n_threads);
        if (!hyper.run(AttnJob, L, AttnJob.work, &job)) AttnJob.work(&job, 0, 0, L);
        g_prof[6] += c.nowNs() - _t;

        _t = c.nowNs();
        matmulQuantedBatch(ctx, f.s.proj, dim, f.s.att_out, qdim, L, f.w.layers[layer].wo);
        for (0..L) |t| {
            const a = f.s.h[t * dim ..][0..dim];
            const b = f.s.proj[t * dim ..][0..dim];
            for (0..dim) |i| a[i] += b[i];
        }
        g_prof[7] += c.nowNs() - _t;

        _t = c.nowNs();
        for (0..L) |t| {
            const hh = f.s.h[t * dim ..][0..dim];
            const xr = f.s.xr[t * dim ..][0..dim];
            @memcpy(xr, hh);
            rmsNormNW(xr, dim, eps);
        }
        g_prof[8] += c.nowNs() - _t;

        // Batched: dequantize each w13 row once for all tokens; the SwiGLU gate is
        // computed in place in the first ffn lanes of each token's w13 output, then
        // w2 consumes that (att_out is free here, so it holds the w2 output).
        _t = c.nowNs();
        matmulQuantedBatch(ctx, f.s.proj, 2 * ffn, f.s.xr, dim, L, f.w.layers[layer].w13);
        for (0..L) |t| {
            const p2 = f.s.proj[t * (2 * ffn) ..][0 .. 2 * ffn];
            for (0..ffn) |i| {
                const g = p2[2 * i];
                const u = p2[2 * i + 1];
                const r = if (g > 0) g else 0.0;
                p2[i] = r * r * u;
            }
        }
        matmulQuantedBatch(ctx, f.s.att_out, dim, f.s.proj, 2 * ffn, L, f.w.layers[layer].w2);
        for (0..L) |t| {
            const a = f.s.h[t * dim ..][0..dim];
            const b = f.s.att_out[t * dim ..][0..dim];
            for (0..dim) |i| a[i] += b[i];
        }
        g_prof[9] += c.nowNs() - _t;
    }

    f.s.pos = total;
    f.last_h = (L - 1) * dim;
    if (want_logits) {
        const last = f.last_h;
        _t = c.nowNs();
        rmsNormW(f.s.h[last..][0..dim], f.w.final_norm, dim, cfg.eps);
        matmulQuantedBatch(ctx, f.s.logits, 1, f.s.h[last..], dim, 1, f.w.output);
        g_prof[10] += c.nowNs() - _t;
    }
}

fn matmulQuanted(ctx: *c.Context, out: []f32, x: []const f32, qt: c.QuantizedTensor) void {
    mt.matmulQuantized(ctx, out, x, qt);
}

fn matmulQuantedBatch(ctx: *c.Context, out: []f32, out_stride: usize, x: []const f32, x_stride: usize, n_tokens: usize, qt: c.QuantizedTensor) void {
    mt.matmulQuantizedBatch(ctx, out, out_stride, x, x_stride, n_tokens, qt);
}

fn injectFourier(ctx: *c.Context, f: *F, tokens: []const i32, vals: []const f32, tok_id: i32, comptime which: enum { coord, size }) void {
    const cfg = f.cfg;
    const dim = cfg.dim;
    const feat_dim = if (which == .coord) cfg.coord_enc_dim else cfg.size_enc_dim;
    const half = feat_dim / 2;
    const emb = if (which == .coord) f.w.coord_enc_embed else f.w.size_enc_embed;
    const transform = if (which == .coord) f.w.coord_enc_transform else f.w.size_enc_transform;
    for (tokens, 0..) |tk, t| {
        if (tk != tok_id) continue;
        var fv: [1024]f32 = undefined;
        for (0..half) |o| {
            const e = emb[o * 2] * vals[t * 2] + emb[o * 2 + 1] * vals[t * 2 + 1];
            const ang = 2.0 * std.math.pi * e;
            fv[o] = @cos(ang);
            fv[half + o] = @sin(ang);
        }
        matmulQuanted(ctx, f.s.proj[0..dim], fv[0..feat_dim], transform);
        @memcpy(f.s.h[t * dim ..][0..dim], f.s.proj[0..dim]);
    }
}

fn headDecode(ctx: *c.Context, f: *F, h: []const f32, w1: c.QuantizedTensor, w2: c.QuantizedTensor, hidden: usize, out_dim: usize) void {
    const tmp = f.s.coord_logits[0..hidden];
    matmulQuanted(ctx, tmp, h, w1);
    for (0..hidden) |i| {
        const r = if (tmp[i] > 0) tmp[i] else 0.0;
        tmp[i] = r * r;
    }
    matmulQuanted(ctx, f.s.logits[0..out_dim], tmp, w2);
}

fn pickCoord(f: *F, bins: usize, hist: []const [2]f32) [2]f32 {
    const logits = f.s.logits;
    const max_tries = 10;
    const thr = 0.01;
    var masked_x: [100]usize = undefined;
    var masked_y: [100]usize = undefined;
    var n_x: usize = 0;
    var n_y: usize = 0;
    var px: f32 = 0;
    var py: f32 = 0;
    var attempt: usize = 0;
    while (attempt < max_tries) : (attempt += 1) {
        var bx: usize = 0;
        var by: usize = 0;
        var vx: f32 = -std.math.inf(f32);
        var vy: f32 = -std.math.inf(f32);
        for (0..bins) |i| {
            var skip = false;
            for (masked_x[0..n_x]) |m| {
                if (m == i) {
                    skip = true;
                    break;
                }
            }
            if (!skip and logits[i] > vx) {
                vx = logits[i];
                bx = i;
            }
            skip = false;
            for (masked_y[0..n_y]) |m| {
                if (m == i) {
                    skip = true;
                    break;
                }
            }
            if (!skip and logits[bins + i] > vy) {
                vy = logits[bins + i];
                by = i;
            }
        }
        const d: f32 = @floatFromInt(bins - 1);
        px = @as(f32, @floatFromInt(bx)) / d;
        py = @as(f32, @floatFromInt(by)) / d;
        var dup = false;
        for (hist) |hd| {
            if (@abs(hd[0] - px) < thr and @abs(hd[1] - py) < thr) dup = true;
        }
        if (!dup) break;
        if (n_x >= masked_x.len) break;
        masked_x[n_x] = bx;
        n_x += 1;
        masked_y[n_y] = by;
        n_y += 1;
    }
    return .{ px, py };
}

fn pickSize(f: *F, bins: usize) [2]f32 {
    const logits = f.s.logits;
    const min_size = std.math.log2(@as(f32, 1.0) / @as(f32, @floatFromInt(bins)));
    var res: [2]f32 = undefined;
    for (0..2) |k| {
        var bi: usize = 0;
        var bv: f32 = logits[k * bins];
        for (0..bins) |i| {
            if (logits[k * bins + i] > bv) {
                bv = logits[k * bins + i];
                bi = i;
            }
        }
        var p = @as(f32, @floatFromInt(bi)) / @as(f32, @floatFromInt(bins - 1));
        p = p * (0.0 - min_size) + min_size;
        res[k] = std.math.pow(f32, 2.0, p);
    }
    return res;
}

fn argmax(x: []const f32) usize {
    var bi: usize = 0;
    var bv: f32 = x[0];
    for (x, 0..) |v, i| {
        if (v > bv) {
            bv = v;
            bi = i;
        }
    }
    return bi;
}

//TODO Probability of a generated structural token as useful per-box estimate to display on BBox
fn tokenProbability(logits: []const f32, token: usize) f32 {
    if (token >= logits.len or logits.len == 0) return 0;
    var max_logit: f32 = -std.math.inf(f32);
    for (logits) |v| {
        if (std.math.isFinite(v) and v > max_logit) max_logit = v;
    }
    if (!std.math.isFinite(max_logit)) return 0;
    if (!std.math.isFinite(logits[token])) return 0;
    var denom: f64 = 0;
    for (logits) |v| {
        if (!std.math.isFinite(v)) continue;
        denom += @exp(@as(f64, v) - @as(f64, max_logit));
    }
    if (!(denom > 0)) return 0;
    const numer = @exp(@as(f64, logits[token]) - @as(f64, max_logit));
    return @floatCast(std.math.clamp(numer / denom, 0.0, 1.0));
}

pub fn isFalcon(ctx: *c.Context) bool {
    if (ctx.config) |cfg| return cfg.is_falcon_perception;
    return false;
}

pub fn setup(ctx: *c.Context, gguf: *c.GGUFMetadata, allocator: std.mem.Allocator) !void {
    if (std.c.getenv("FALCON_MAX_DIM")) |s| {
        const n = std.fmt.parseInt(usize, std.mem.span(s), 10) catch 0;
        if (n >= 64) g_max_dim = n;
    }
    const a = "falcon_perception";
    var cfg = Cfg{};
    cfg.dim = metaU32(gguf, a ++ ".embedding_length", 1024);
    cfg.n_layers = metaU32(gguf, a ++ ".block_count", 28);
    cfg.n_heads = metaU32(gguf, a ++ ".attention.head_count", 16);
    cfg.n_kv_heads = metaU32(gguf, a ++ ".attention.head_count_kv", 8);
    cfg.head_dim = metaU32(gguf, a ++ ".attention.key_length", 128);
    cfg.ffn_dim = metaU32(gguf, a ++ ".feed_forward_length", 3072);
    cfg.vocab = metaU32(gguf, a ++ ".vocab_size", 65536);
    cfg.max_seq = metaU32(gguf, a ++ ".context_length", 8192);
    cfg.eps = @floatCast(gguf.number_meta.get(a ++ ".attention.layer_norm_rms_epsilon") orelse 1e-5);
    cfg.rope_theta = gguf.number_meta.get(a ++ ".rope.freq_base") orelse 10000.0;
    cfg.patch = metaU32(gguf, a ++ ".spatial_patch_size", 16);
    cfg.coord_token_id = @intCast(metaU32(gguf, a ++ ".coord_token_id", 240));
    cfg.size_token_id = @intCast(metaU32(gguf, a ++ ".size_token_id", 241));
    cfg.img_id = @intCast(metaU32(gguf, a ++ ".img_id", 227));
    cfg.image_cls_token_id = @intCast(metaU32(gguf, a ++ ".image_cls_token_id", 244));
    cfg.img_end_id = @intCast(metaU32(gguf, a ++ ".img_end_id", 230));
    cfg.eos_id = @intCast(metaU32(gguf, a ++ ".eos_id", 11));
    cfg.coord_out_dim = metaU32(gguf, a ++ ".coord_out_dim", 2048);
    cfg.size_out_dim = metaU32(gguf, a ++ ".size_out_dim", 2048);
    cfg.coord_enc_dim = metaU32(gguf, a ++ ".coord_enc_dim", 512);
    cfg.size_enc_dim = metaU32(gguf, a ++ ".size_enc_dim", 512);
    cfg.coord_dec_dim = metaU32(gguf, a ++ ".coord_dec_dim", 8192);
    cfg.size_dec_dim = metaU32(gguf, a ++ ".size_dec_dim", 8192);
    cfg.coord_bins = cfg.coord_out_dim / 2;
    cfg.size_bins = cfg.size_out_dim / 2;

    const f = try allocator.create(F);
    f.* = .{ .cfg = cfg, .w = .{}, .s = .{} };

    const cc = try allocator.create(c.Config);
    cc.* = .{};
    cc.dim = cfg.dim;
    cc.n_layers = cfg.n_layers;
    cc.n_heads = cfg.n_heads;
    cc.n_kv_heads = cfg.n_kv_heads;
    cc.head_dim = cfg.head_dim;
    cc.hidden_dim = cfg.ffn_dim;
    cc.vocab_size = cfg.vocab;
    cc.seq_len = cfg.max_seq;
    cc.rope_theta = cfg.rope_theta;
    cc.rms_norm_eps = cfg.eps;
    cc.n_rot = cfg.head_dim;
    cc.is_falcon_perception = true;
    cc.model_name = gguf.string_meta.get("general.name") orelse "Falcon-Perception-0.6B";
    ctx.config = cc;

    const tok = try allocator.create(c.Tokenizer);
    tok.* = .{};
    if (gguf.vocab_lengths) |vl| {
        tok.vocab_lengths = vl;
        tok.vocab_sparse_cum = gguf.vocab_sparse_cum.?;
        tok.vocab_sparse_step = gguf.vocab_sparse_step;
        tok.vocab_size = vl.len;
        cc.vocab_size = vl.len;
    }
    tok.bos_token = if (gguf.number_meta.get("tokenizer.ggml.bos_token_id")) |v| @intFromFloat(v) else 17;
    tok.eos_token = @intFromFloat(gguf.number_meta.get("tokenizer.ggml.eos_token_id") orelse 11.0);
    tok.eot_token = -1;
    tok.add_bos = false;
    tok.token_types = gguf.token_types orelse &.{};
    tok.merges = gguf.merges orelse &.{};
    // Falcon's tokenizer is a GPT-2/ByteLevel BPE: encode with merges, not greedy.
    tok.pre = "gpt2";
    ctx.tokenizer = tok;

    const w = &f.w;
    w.token_emb = loadQuant(ctx, gguf, "tok_embeddings.weight", cfg.vocab, cfg.dim).?;
    w.output = loadQuant(ctx, gguf, "output.weight", cfg.vocab, cfg.dim).?;
    w.final_norm = try loadF32(ctx, gguf, allocator, "norm.weight");
    w.img_projector = loadQuant(ctx, gguf, "img_projector.weight", cfg.dim, cfg.patch * cfg.patch * 3).?;
    w.coord_enc_embed = try loadF32(ctx, gguf, allocator, "coord_encoder.embed.weight");
    w.coord_enc_transform = loadQuant(ctx, gguf, "coord_encoder.transform.weight", cfg.dim, cfg.coord_enc_dim).?;
    w.coord_dec_w1 = loadQuant(ctx, gguf, "coord_decoder.w1.weight", cfg.coord_dec_dim, cfg.dim).?;
    w.coord_dec_w2 = loadQuant(ctx, gguf, "coord_decoder.w2.weight", cfg.coord_out_dim, cfg.coord_dec_dim).?;
    w.size_enc_embed = try loadF32(ctx, gguf, allocator, "size_encoder.embed.weight");
    w.size_enc_transform = loadQuant(ctx, gguf, "size_encoder.transform.weight", cfg.dim, cfg.size_enc_dim).?;
    w.size_dec_w1 = loadQuant(ctx, gguf, "size_decoder.w1.weight", cfg.size_dec_dim, cfg.dim).?;
    w.size_dec_w2 = loadQuant(ctx, gguf, "size_decoder.w2.weight", cfg.size_out_dim, cfg.size_dec_dim).?;
    w.golden = try loadF32(ctx, gguf, allocator, "freqs_cis_golden");

    const qdim = cfg.n_heads * cfg.head_dim;
    const kv_dim = cfg.n_kv_heads * cfg.head_dim;
    const kvdim = cfg.n_heads * cfg.head_dim;
    w.layers = try allocator.alloc(Layer, cfg.n_layers);
    for (0..cfg.n_layers) |l| {
        var p1: [96]u8 = undefined;
        var p2: [96]u8 = undefined;
        var p3: [96]u8 = undefined;
        var p4: [96]u8 = undefined;
        var p5: [96]u8 = undefined;
        w.layers[l] = .{};
        w.layers[l].wqkv = loadQuant(ctx, gguf, try std.fmt.bufPrint(&p1, "layers.{d}.attention.wqkv.weight", .{l}), qdim + 2 * kv_dim, cfg.dim).?;
        w.layers[l].wo = loadQuant(ctx, gguf, try std.fmt.bufPrint(&p2, "layers.{d}.attention.wo.weight", .{l}), cfg.dim, qdim).?;
        w.layers[l].w13 = loadQuant(ctx, gguf, try std.fmt.bufPrint(&p3, "layers.{d}.feed_forward.w13.weight", .{l}), 2 * cfg.ffn_dim, cfg.dim).?;
        w.layers[l].w2 = loadQuant(ctx, gguf, try std.fmt.bufPrint(&p4, "layers.{d}.feed_forward.w2.weight", .{l}), cfg.dim, cfg.ffn_dim).?;
        w.layers[l].sinks = try loadF32(ctx, gguf, allocator, try std.fmt.bufPrint(&p5, "layers.{d}.attention.sinks", .{l}));
    }

    const s = &f.s;
    const cap: usize = @min(cfg.max_seq, MAX_SEQ_CAP);
    s.cap = cap;
    s.h = try allocator.alloc(f32, cap * cfg.dim);
    s.xr = try allocator.alloc(f32, cap * cfg.dim);
    s.qkv = try allocator.alloc(f32, cap * (qdim + 2 * kv_dim));
    s.q = try allocator.alloc(f32, cap * qdim);
    s.att_out = try allocator.alloc(f32, cap * qdim);
    s.proj = try allocator.alloc(f32, cap * (2 * cfg.ffn_dim));
    s.logits = try allocator.alloc(f32, @max(cfg.vocab, @max(cfg.coord_out_dim, cfg.coord_dec_dim)));
    s.coord_logits = try allocator.alloc(f32, @max(cfg.coord_dec_dim, cfg.size_dec_dim));
    s.scores = try allocator.alloc(f32, cap * cap);
    s.kcache = try allocator.alloc(f32, cfg.n_layers * cap * kvdim);
    s.vcache = try allocator.alloc(f32, cfg.n_layers * cap * kvdim);
    s.rope_cos = try allocator.alloc(f32, cap * (cfg.head_dim / 4));
    s.rope_sin = try allocator.alloc(f32, cap * (cfg.head_dim / 4));

    const nf = cfg.head_dim / 4;
    f.rope_freq = try allocator.alloc(f32, nf);
    for (0..nf) |i| {
        const idx: f64 = @floatFromInt(2 * i);
        const rope_dim: f64 = @floatFromInt(cfg.head_dim / 2);
        f.rope_freq[i] = @floatCast(1.0 / std.math.pow(f64, cfg.rope_theta, idx / rope_dim));
    }
    f.cur_sinks = try allocator.alloc(f32, cfg.n_heads);

    const max_cols = @max(cfg.dim, @max(qdim, 2 * cfg.ffn_dim));
    ctx.allocator = allocator;
    ctx.x_q8_buf = try allocator.alloc(u8, (max_cols >> 5) * 34);
    ctx.x_q8_int8_buf = @ptrCast(ctx.x_q8_buf.?);
    ctx.matmul_deq_buf = try allocator.alloc(f32, 4 * max_cols);

    g_falcon = f;
}

pub fn detect(ctx: *c.Context, rgb: []const u8, w: usize, h: usize, query_ids: []const i32, out: []Box, max_out: usize, max_new: usize) !usize {
    const f = g_falcon orelse return error.NotLoaded;
    const cfg = f.cfg;
    const allocator = ctx.allocator orelse return error.NoAllocator;

    const _tpp = c.nowNs();
    const pre = try preprocess(allocator, rgb, w, h, cfg.patch);
    g_prep_ns += c.nowNs() - _tpp;
    defer allocator.free(pre.pix);
    const pw = pre.tw / cfg.patch;
    const phh = pre.th / cfg.patch;
    const np = pw * phh;
    const NI0 = 1 + cfg.image_reg_ids.len;

    var tokbuf: std.ArrayList(i32) = .empty;
    defer tokbuf.deinit(allocator);
    try tokbuf.append(allocator, cfg.image_cls_token_id);
    for (cfg.image_reg_ids) |r| try tokbuf.append(allocator, r);
    for (0..np) |_| try tokbuf.append(allocator, cfg.img_id);
    try tokbuf.append(allocator, cfg.img_end_id);
    try tokbuf.appendSlice(allocator, query_ids);
    const tokens = tokbuf.items;
    const L = tokens.len;
    if (L + max_new > f.s.cap) return error.TooLong;

    const pos_t = try allocator.alloc(i64, L);
    defer allocator.free(pos_t);
    const pos_hw = try allocator.alloc(f32, L * 2);
    defer allocator.free(pos_hw);
    for (0..L) |t| {
        pos_hw[t * 2] = std.math.nan(f32);
        pos_hw[t * 2 + 1] = std.math.nan(f32);
    }

    //NOTE tpos: cls + image-block tokens share tpos 0; text increments afterwards.
    {
        var cum: i64 = 0;
        for (0..L) |t| {
            const tk = tokens[t];
            const no_inc = (t != 0) and ((tk == cfg.img_id) or (tk == cfg.image_reg_ids[0]) or (tk == cfg.image_reg_ids[1]) or (tk == cfg.image_reg_ids[2]) or (tk == cfg.image_reg_ids[3]) or (tk == cfg.img_end_id));
            if (!no_inc) cum += 1;
            pos_t[t] = cum - 1;
        }
    }
    //NOTE spatial positions for img tokens (h-major, w-minor, linspace -lim..lim)
    {
        const xlim = @sqrt(@as(f32, @floatFromInt(pw)) / @as(f32, @floatFromInt(phh)));
        const ylim = @sqrt(@as(f32, @floatFromInt(phh)) / @as(f32, @floatFromInt(pw)));
        for (0..np) |i| {
            const yy = i / pw;
            const xx = i % pw;
            const hy = if (phh > 1) -ylim + 2 * ylim * @as(f32, @floatFromInt(yy)) / @as(f32, @floatFromInt(phh - 1)) else 0.0;
            const wx = if (pw > 1) -xlim + 2 * xlim * @as(f32, @floatFromInt(xx)) / @as(f32, @floatFromInt(pw - 1)) else 0.0;
            pos_hw[(NI0 + i) * 2] = hy;
            pos_hw[(NI0 + i) * 2 + 1] = wx;
        }
    }

    f.s.pos = 0;
    const _tp = c.nowNs();
    forward(f, ctx, tokens, true, null, null, pre, pos_t, pos_hw, true);
    g_prof[11] += c.nowNs() - _tp;
    f.cur_pos_t = pos_t[L - 1];
    f.last_tok = @intCast(argmax(f.s.logits[0..cfg.vocab]));

    var boxes: usize = 0;
    var pending: ?[2]f32 = null;
    var pending_confidence: f32 = 0;
    var hist: [100][2]f32 = undefined;
    var n_hist: usize = 0;
    var streak: usize = 0;
    var stopped = false;
    var ended_stop = false;
    var steps: usize = 0;

    const _td = c.nowNs();
    while (!stopped and steps < max_new) : (steps += 1) {
        const tok = f.last_tok;
        const hneg = f.s.h[f.last_h..][0..cfg.dim];
        var cxy: [2]f32 = .{ 0, 0 };
        var shw: [2]f32 = .{ 0, 0 };
        if (tok == cfg.coord_token_id) {
            const coordinate_confidence = tokenProbability(f.s.logits[0..cfg.vocab], @intCast(tok));
            headDecode(ctx, f, hneg, f.w.coord_dec_w1, f.w.coord_dec_w2, cfg.coord_dec_dim, cfg.coord_out_dim);
            cxy = pickCoord(f, cfg.coord_bins, hist[0..n_hist]);
            if (n_hist < hist.len) {
                hist[n_hist] = cxy;
                n_hist += 1;
            }
            if (n_hist >= 2) {
                const d = @max(@abs(hist[n_hist - 1][0] - hist[n_hist - 2][0]), @abs(hist[n_hist - 1][1] - hist[n_hist - 2][1]));
                if (d < 0.01) streak += 1 else streak = 0;
            }
            if (streak >= 12 or n_hist >= 100) stopped = true;
            pending = cxy;
            pending_confidence = coordinate_confidence;
        } else if (tok == cfg.size_token_id) {
            const size_confidence = tokenProbability(f.s.logits[0..cfg.vocab], @intCast(tok));
            headDecode(ctx, f, hneg, f.w.size_dec_w1, f.w.size_dec_w2, cfg.size_dec_dim, cfg.size_out_dim);
            shw = pickSize(f, cfg.size_bins);
            if (pending) |xy| {
                if (boxes < max_out) {
                    out[boxes] = .{
                        .x = xy[0],
                        .y = xy[1],
                        .h = shw[0],
                        .w = shw[1],
                        .score = @sqrt(pending_confidence * size_confidence),
                    };
                    boxes += 1;
                }
                pending = null;
            }
        } else if (tok == cfg.eos_id or tok == cfg.end_of_query_id) {
            stopped = true;
            ended_stop = true;
        }
        if (stopped) break;

        var single: [1]i32 = .{tok};
        var cbuf: [2]f32 = .{ cxy[0], cxy[1] };
        var sbuf: [2]f32 = .{ shw[0], shw[1] };
        const cptr: ?[]const f32 = if (tok == cfg.coord_token_id) &cbuf else null;
        const sptr: ?[]const f32 = if (tok == cfg.size_token_id) &sbuf else null;
        f.cur_pos_t += 1;
        var pdec: [1]i64 = .{f.cur_pos_t};
        forward(f, ctx, &single, false, cptr, sptr, null, &pdec, null, true);
        f.last_tok = @intCast(argmax(f.s.logits[0..cfg.vocab]));
        if (f.s.pos >= f.s.cap - 1) break;
    }
    g_dec_ns += c.nowNs() - _td;
    g_dec_steps += steps;
    if (std.c.getenv("FALCON_PROFILE") != null) {
        std.debug.print("prof ms: prep={d} emb={d} img={d} rope={d} norm={d} qkv={d} qkrope={d} attn={d} wo={d} ffnnorm={d} ffn={d} out={d} pre={d} | dec={d}/{d}steps\n", .{
            g_prep_ns / 1_000_000,
            g_prof[0] / 1_000_000,
            g_prof[1] / 1_000_000,
            g_prof[2] / 1_000_000,
            g_prof[3] / 1_000_000,
            g_prof[4] / 1_000_000,
            g_prof[5] / 1_000_000,
            g_prof[6] / 1_000_000,
            g_prof[7] / 1_000_000,
            g_prof[8] / 1_000_000,
            g_prof[9] / 1_000_000,
            g_prof[10] / 1_000_000,
            g_prof[11] / 1_000_000,
            g_dec_ns / 1_000_000,
            g_dec_steps,
        });
        g_prof = [12]u64{ 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 };
        g_dec_ns = 0;
        g_dec_steps = 0;
        g_prep_ns = 0;
    }

    if (!ended_stop) return 0; //FIXME A genuine detection ends with the model's stop token (eos or end-of-query) instead of runaway dets on ambiguous query
    return boxes;
}
