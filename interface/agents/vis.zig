//! NanoTrack-V3 CNN runtime + Siamese tracker (agents module).
//!
//! `init()` parses a self-contained program blob (see python/nanotrack/export.py)
//! holding the ONNX backbone + head of NanoTrack-V3 as a small op graph, and
//! `backbone()` / `head()` execute it. Everything is plain f32 (accuracy-first).
//!
//! Ops: Conv (grouped/depthwise, stride/dilate/pad), Relu, HardSwish, HardSigmoid,
//! Sigmoid, Exp, Mul, Add, GlobalAveragePool, Reshape, Gemm, MatMul, Transpose,
//! Slice, Clip, Concat.

const std = @import("std");
const builtin = @import("builtin");

const has_dotprod = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .dotprod);

pub const MAX_RANK = 5;
const MAX_IN = 6;
const MAX_OUT = 3;
const MAX_ATTR = 4;
const MAX_ATTRV = 4;

/// Max images a batched graph pass can process at once (one per tracked box).
pub const BATCH_MAX = 4;

pub const Attr = struct { id: u8 = 0, n: u8 = 0, v: [MAX_ATTRV]f32 = .{ 0, 0, 0, 0 } };

pub const Node = struct {
    op: u8 = 0,
    n_in: u8 = 0,
    in: [MAX_IN]i32 = .{ -1, -1, -1, -1, -1, -1 },
    n_out: u8 = 0,
    out: [MAX_OUT]i32 = .{ -1, -1, -1 },
    n_attr: u8 = 0,
    attr: [MAX_ATTR]Attr = .{ .{}, .{}, .{}, .{} },

    fn av(self: *const Node, id: u8, default: [MAX_ATTRV]f32) [MAX_ATTRV]f32 {
        for (self.attr[0..self.n_attr]) |a| {
            if (a.id == id) return a.v;
        }
        return default;
    }
};

pub const Tensor = struct {
    name_off: u32 = 0,
    name_len: u32 = 0,
    rank: u8 = 0,
    dims: [MAX_RANK]u32 = .{ 0, 0, 0, 0, 0 },
    data_off: u32 = 0,
    n_elem: u32 = 0,
    data: []f32 = &.{},
    abuf: []f32 = &.{}, // backing store for activations (size * bmax)
    bch: bool = false, // activation whose leading dim is a real batch dim
    bmax: u32 = 1, // batch capacity allocated for this activation
    q8: []i8 = &.{}, // per-output-channel int8 weights (conv only)
    ws: []f32 = &.{}, // per-output-channel weight scales
    wp: []i8 = &.{}, // SDOT-packed weights (16-byte groups)

    pub fn size(self: *const Tensor) usize {
        if (self.rank == 0) return 1;
        var n: usize = 1;
        for (self.dims[0..self.rank]) |d| n *= d;
        return n;
    }
};

pub const Graph = struct {
    tensors: []Tensor,
    nodes: []Node,
    inputs: []u32,
    outputs: []u32,
    col: []f32, // im2col scratch (shared across this Tracker's graphs)
    qx: []i8, // int8 activation scratch
    qp: []i8, // SDOT-packed activation scratch
};

pub const Tracker = struct {
    alloc: std.mem.Allocator,
    arena: std.heap.ArenaAllocator,
    graphs: []Graph,
    weights: []const f32,
    blob: []const u8,
    names_start: usize,
    zbuf: []f32,
    xbuf: []f32,
    col: []f32, // im2col scratch
    qx: []i8, // int8 activation scratch
    qp: []i8, // SDOT-packed activation scratch
};

var g_use_int8 = true; // fast SDOT int8 path by default; CYCLOPS_INT8=0 disables it
pub fn setInt8(on: bool) void {
    g_use_int8 = on;
}

pub fn tensorName(t: *const Tracker, ten: *const Tensor) []const u8 {
    const s = t.names_start + ten.name_off;
    return t.blob[s .. s + ten.name_len];
}

const Reader = struct {
    d: []const u8,
    o: usize = 0,
    fn u8v(self: *Reader) u8 {
        const v = self.d[self.o];
        self.o += 1;
        return v;
    }
    fn u32v(self: *Reader) u32 {
        const v = std.mem.readInt(u32, self.d[self.o..][0..4], .little);
        self.o += 4;
        return v;
    }
    fn i32v(self: *Reader) i32 {
        const v = std.mem.readInt(i32, self.d[self.o..][0..4], .little);
        self.o += 4;
        return v;
    }
    fn f32v(self: *Reader) f32 {
        const v = std.mem.readInt(u32, self.d[self.o..][0..4], .little);
        self.o += 4;
        return @bitCast(v);
    }
};

pub fn init(alloc: std.mem.Allocator, blob: []const u8) !*Tracker {
    if (blob.len < 12 or !std.mem.eql(u8, blob[0..4], "NTRK")) return error.BadMagic;
    var r = Reader{ .d = blob };
    r.o = 4;
    _ = r.u32v();
    const n_graphs = r.u32v();
    const hdrs = try alloc.alloc([4]u32, n_graphs);
    defer alloc.free(hdrs);
    for (0..n_graphs) |i| hdrs[i] = .{ r.u32v(), r.u32v(), r.u32v(), r.u32v() };
    const names_len = r.u32v();
    const names_start = r.o;
    r.o += names_len;

    const t = try alloc.create(Tracker);
    t.* = .{ .alloc = alloc, .arena = std.heap.ArenaAllocator.init(alloc), .graphs = &.{}, .weights = &.{}, .blob = blob, .names_start = names_start, .zbuf = &.{}, .xbuf = &.{}, .col = &.{}, .qx = &.{}, .qp = &.{} };
    t.graphs = try alloc.alloc(Graph, n_graphs);
    const ga = t.arena.allocator();

    for (0..n_graphs) |gi| {
        const nt = hdrs[gi][0];
        const nn = hdrs[gi][1];
        const ni = hdrs[gi][2];
        const no = hdrs[gi][3];
        const tensors = try alloc.alloc(Tensor, nt);
        const nodes = try alloc.alloc(Node, nn);
        const ins = try alloc.alloc(u32, ni);
        const outs = try alloc.alloc(u32, no);

        for (0..nt) |k| {
            var ten = Tensor{};
            ten.name_off = r.u32v();
            ten.name_len = r.u32v();
            ten.rank = r.u8v();
            for (0..ten.rank) |j| ten.dims[j] = r.u32v();
            ten.data_off = r.u32v();
            ten.n_elem = r.u32v();
            tensors[k] = ten;
        }
        for (0..nn) |k| {
            var nd = Node{};
            nd.op = r.u8v();
            nd.n_in = @intCast(r.u32v());
            for (0..nd.n_in) |j| nd.in[j] = r.i32v();
            nd.n_out = @intCast(r.u32v());
            for (0..nd.n_out) |j| nd.out[j] = r.i32v();
            nd.n_attr = r.u8v();
            for (0..nd.n_attr) |j| {
                var a = Attr{};
                a.id = r.u8v();
                a.n = @intCast(r.u32v());
                for (0..a.n) |v| a.v[v] = r.f32v();
                nd.attr[j] = a;
            }
            nodes[k] = nd;
        }
        for (0..ni) |k| ins[k] = r.u32v();
        for (0..no) |k| outs[k] = r.u32v();

        // Batch capacity: only the search backbone (graph 1) is ever batched, so
        // the others allocate single-image scratch to keep per-instance memory low.
        const cap: usize = if (gi == 1) BATCH_MAX else 1;
        for (tensors) |*ten| {
            if (ten.n_elem == 0) {
                ten.abuf = try ga.alloc(f32, ten.size() * cap);
                ten.data = ten.abuf[0..ten.size()];
                ten.bmax = @intCast(cap);
                // Only tensors whose first dim is 1 (per the exported batch-1
                // shapes) are true batch dims; e.g. the head's correlation
                // reshapes produce [96,1,4,4] on the image axis and must be left
                // alone.
                ten.bch = (ten.rank >= 2 and ten.dims[0] == 1);
            }
        }
        t.graphs[gi] = .{ .tensors = tensors, .nodes = nodes, .inputs = ins, .outputs = outs, .col = &.{}, .qx = &.{}, .qp = &.{} };
    }

    const w_off = std.mem.alignForward(usize, r.o, 16);
    const w_bytes = blob[w_off..];
    const wf: []const f32 = @alignCast(std.mem.bytesAsSlice(f32, w_bytes[0 .. w_bytes.len / 4 * 4]));
    t.weights = wf;
    for (t.graphs) |*g| {
        for (g.tensors) |*ten| {
            if (ten.n_elem != 0) ten.data = @constCast(wf[ten.data_off .. ten.data_off + ten.n_elem]);
        }
    }
    t.zbuf = try ga.alloc(f32, 127 * 127 * 3);
    t.xbuf = try ga.alloc(f32, 255 * 255 * 3 * BATCH_MAX);
    t.col = try ga.alloc(f32, 2 * 1024 * 1024); // im2col scratch (max ~450k needed)
    t.qx = try ga.alloc(i8, 2 * 1024 * 1024);
    t.qp = try ga.alloc(i8, 2 * 1024 * 1024);
    for (t.graphs) |*g| {
        g.col = t.col;
        g.qx = t.qx;
        g.qp = t.qp;
        for (g.nodes) |nd| {
            if (nd.op != 0 or nd.n_in < 2) continue;
            const w = &g.tensors[@intCast(nd.in[1])];
            if (w.q8.len != 0 or w.rank != 4 or w.n_elem == 0) continue;
            const K = w.dims[0];
            const C = w.dims[1];
            const kh = w.dims[2];
            const kw = w.dims[3];
            const per = w.size() / K;
            w.q8 = try ga.alloc(i8, w.size());
            w.ws = try ga.alloc(f32, K);
            for (0..K) |k| {
                var mx: f32 = 0;
                for (0..per) |i| mx = @max(mx, @abs(w.data[k * per + i]));
                const s = if (mx > 0) mx / 127.0 else 1.0;
                w.ws[k] = s;
                const inv = 1.0 / s;
                for (0..per) |i| {
                    const q = std.math.clamp(@round(w.data[k * per + i] * inv), -127.0, 127.0);
                    w.q8[k * per + i] = @intFromFloat(q);
                }
            }
            // SDOT-packed weights for pointwise convs (C multiple of 4)
            if (kh == 1 and kw == 1 and C % 4 == 0) {
                w.wp = try ga.alloc(i8, K * C * 4);
                for (0..K) |k| {
                    var c: usize = 0;
                    while (c < C) : (c += 4) {
                        for (0..4) |rep| {
                            @memcpy(w.wp[k * C * 4 + (c / 4) * 16 + rep * 4 ..][0..4], w.q8[k * C + c ..][0..4]);
                        }
                    }
                }
            }
        }
    }
    return t;
}

pub fn deinit(t: *Tracker) void {
    const a = t.alloc;
    for (t.graphs) |g| {
        a.free(g.tensors);
        a.free(g.nodes);
        a.free(g.inputs);
        a.free(g.outputs);
    }
    a.free(t.graphs);
    t.arena.deinit();
    a.destroy(t);
}

fn T(g: *Graph, i: i32) *Tensor {
    return &g.tensors[@intCast(i)];
}

/// Set the batch size for one graph's batch-first activations. `setBatch` applies
/// to every graph; the search backbone (graph 1) is the one that gets batched in
/// practice, since the head's correlation reshapes are not batch-generic.
pub fn setBatchG(t: *Tracker, gi: usize, b: usize) void {
    if (gi >= t.graphs.len) return;
    const g = &t.graphs[gi];
    for (g.tensors) |*ten| {
        if (!ten.bch) continue;
        const B: u32 = @intCast(@min(b, ten.bmax));
        ten.dims[0] = B;
        ten.data = ten.abuf[0..ten.size()];
    }
}

/// Set the batch size for every graph; `setBatch(t, 1)` restores single-image mode.
pub fn setBatch(t: *Tracker, b: usize) void {
    for (0..t.graphs.len) |gi| setBatchG(t, gi, b);
}

pub fn execGraph(g: *Graph) void {
    for (g.nodes) |*nd| runNode(g, nd);
}

fn runNode(g: *Graph, nd: *Node) void {
    switch (nd.op) {
        0 => conv(g, nd),
        1 => unary(g, nd, .relu),
        2 => unary(g, nd, .hardswish),
        3 => unary(g, nd, .hardsigmoid),
        4 => binary(g, nd, .mul),
        5 => binary(g, nd, .add),
        6 => gap(g, nd),
        7 => reshape(g, nd),
        8 => gemm(g, nd),
        9 => unary(g, nd, .sigmoid),
        10 => matmul(g, nd),
        11 => transpose(g, nd),
        12 => slice(g, nd),
        13 => clip(g, nd),
        14 => concat(g, nd),
        15 => unary(g, nd, .exp),
        else => {},
    }
}

const Unary = enum { relu, sigmoid, exp, hardswish, hardsigmoid };
fn unary(g: *Graph, nd: *Node, kind: Unary) void {
    const a = T(g, nd.in[0]).data;
    const o = T(g, nd.out[0]).data;
    switch (kind) {
        .relu => for (a, 0..) |x, i| {
            o[i] = if (x > 0) x else 0;
        },
        .sigmoid => for (a, 0..) |x, i| {
            o[i] = 1.0 / (1.0 + @exp(-x));
        },
        .exp => for (a, 0..) |x, i| {
            o[i] = @exp(x);
        },
        .hardswish => for (a, 0..) |x, i| {
            o[i] = x * std.math.clamp(x + 3.0, 0.0, 6.0) / 6.0;
        },
        .hardsigmoid => for (a, 0..) |x, i| {
            o[i] = std.math.clamp(x / 6.0 + 0.5, 0.0, 1.0);
        },
    }
}

const Bin = enum { mul, add };
fn binary(g: *Graph, nd: *Node, kind: Bin) void {
    const at = T(g, nd.in[0]);
    const bt = T(g, nd.in[1]);
    const ot = T(g, nd.out[0]);
    const a = at.data;
    const b = bt.data;
    const o = ot.data;
    if (bt.size() == 1) {
        const s = b[0];
        for (a, 0..) |x, i| o[i] = if (kind == .mul) x * s else x + s;
        return;
    }
    if (at.size() == bt.size()) {
        for (a, 0..) |x, i| o[i] = if (kind == .mul) x * b[i] else x + b[i];
        return;
    }
    const B = if (ot.rank >= 3) ot.dims[0] else 1;
    const oc = if (ot.rank >= 2) ot.dims[1] else 1;
    const spatial = ot.size() / (if (B * oc == 0) 1 else B * oc);
    const per_bc = bt.size() == B * oc;
    for (0..B) |bb| {
        for (0..oc) |c| {
            const bv = if (per_bc) b[bb * oc + c] else (if (bt.size() == oc) b[c] else b[0]);
            const off = (bb * oc + c) * spatial;
            for (0..spatial) |s| {
                o[off + s] = if (kind == .mul) a[off + s] * bv else a[off + s] + bv;
            }
        }
    }
}

fn gap(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const ot = T(g, nd.out[0]);
    const B = it.dims[0];
    const c = it.dims[1];
    const hw = it.dims[2] * it.dims[3];
    const hwf: f32 = @floatFromInt(hw);
    for (0..B) |b| {
        for (0..c) |ch| {
            const base = (b * c + ch) * hw;
            var s: f32 = 0;
            for (0..hw) |i| s += it.data[base + i];
            ot.data[b * c + ch] = s / hwf;
        }
    }
}

fn reshape(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const ot = T(g, nd.out[0]);
    const n = @min(it.size(), ot.size());
    @memcpy(ot.data[0..n], it.data[0..n]);
}

fn transpose(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const ot = T(g, nd.out[0]);
    if (it.rank == 3) {
        const A = it.dims[0];
        const B = it.dims[1];
        const C = it.dims[2];
        for (0..A) |a| {
            for (0..B) |b| {
                for (0..C) |c| ot.data[(a * C + c) * B + b] = it.data[(a * B + b) * C + c];
            }
        }
    }
}

fn clip(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const ot = T(g, nd.out[0]);
    var lo: f32 = -std.math.inf(f32);
    var hi: f32 = std.math.inf(f32);
    if (nd.n_in >= 2 and nd.in[1] >= 0) lo = T(g, nd.in[1]).data[0];
    if (nd.n_in >= 3 and nd.in[2] >= 0) hi = T(g, nd.in[2]).data[0];
    for (it.data, 0..) |x, i| ot.data[i] = std.math.clamp(x, lo, hi);
}

fn concat(g: *Graph, nd: *Node) void {
    const ot = T(g, nd.out[0]);
    const od = ot.dims;
    const axis: usize = @intFromFloat(nd.av(6, .{ 1, 0, 0, 0 })[0]);
    var outer: usize = 1;
    for (od[0..axis]) |d| outer *= d;
    var inner: usize = 1;
    var i: usize = axis + 1;
    while (i < ot.rank) : (i += 1) inner *= od[i];
    const och = od[axis];
    for (0..outer) |o| {
        var coff: usize = 0;
        var ii: usize = 0;
        while (ii < nd.n_in) : (ii += 1) {
            const it = T(g, nd.in[ii]);
            const ich = it.dims[axis];
            for (0..ich) |c| {
                const src = (o * ich + c) * inner;
                const dst = (o * och + coff + c) * inner;
                @memcpy(ot.data[dst .. dst + inner], it.data[src .. src + inner]);
            }
            coff += ich;
        }
    }
}

fn slice(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const ot = T(g, nd.out[0]);
    var starts: [MAX_RANK]f32 = @splat(0);
    var ends: [MAX_RANK]f32 = @splat(0);
    var axes: [MAX_RANK]i64 = @splat(0);
    var steps: [MAX_RANK]f32 = @splat(1);
    const s_t = T(g, nd.in[1]);
    for (0..s_t.size()) |k| starts[k] = s_t.data[k];
    const e_t = T(g, nd.in[2]);
    for (0..e_t.size()) |k| ends[k] = e_t.data[k];
    var nax: usize = 0;
    if (nd.n_in >= 4 and nd.in[3] >= 0) {
        const a_t = T(g, nd.in[3]);
        nax = a_t.size();
        for (0..nax) |k| axes[k] = @intFromFloat(a_t.data[k]);
    } else {
        nax = s_t.size();
        for (0..nax) |k| axes[k] = @intCast(k);
    }
    if (nd.n_in >= 5 and nd.in[4] >= 0) {
        const st_t = T(g, nd.in[4]);
        for (0..st_t.size()) |k| steps[k] = st_t.data[k];
    }
    var cnt: [MAX_RANK]usize = @splat(0);
    var strt: [MAX_RANK]usize = @splat(0);
    var stp: [MAX_RANK]usize = @splat(1);
    for (0..it.rank) |ax| cnt[ax] = it.dims[ax];
    for (0..nax) |k| {
        const ax: usize = @intCast(if (axes[k] < 0) @as(i64, @intCast(it.rank)) + axes[k] else axes[k]);
        const dim: f32 = @floatFromInt(it.dims[ax]);
        var s: f32 = if (std.math.isFinite(starts[k])) starts[k] else 0;
        var e: f32 = if (std.math.isFinite(ends[k])) ends[k] else dim;
        if (s < 0) s += dim;
        if (e < 0) e += dim;
        s = std.math.clamp(s, 0, dim);
        e = std.math.clamp(e, 0, dim);
        const step: f32 = if (steps[k] == 0) 1 else steps[k];
        strt[ax] = @intFromFloat(s);
        stp[ax] = @intFromFloat(step);
        cnt[ax] = @intFromFloat(@max(0.0, std.math.ceil((e - s) / step)));
    }
    var idx: [MAX_RANK]usize = @splat(0);
    const total = ot.size();
    var n: usize = 0;
    while (n < total) : (n += 1) {
        var src: usize = 0;
        var mult: usize = 1;
        var a: usize = it.rank;
        while (a > 0) {
            a -= 1;
            src += (strt[a] + idx[a] * stp[a]) * mult;
            mult *= it.dims[a];
        }
        ot.data[n] = it.data[src];
        var d: usize = ot.rank;
        while (d > 0) {
            d -= 1;
            idx[d] += 1;
            if (idx[d] < cnt[d]) break;
            idx[d] = 0;
        }
    }
}

fn gemm(g: *Graph, nd: *Node) void {
    const A = T(g, nd.in[0]);
    const B = T(g, nd.in[1]);
    const C = if (nd.n_in >= 3 and nd.in[2] >= 0) T(g, nd.in[2]) else null;
    const O = T(g, nd.out[0]);
    const transb: usize = @intFromFloat(nd.av(7, .{ 0, 0, 0, 0 })[0]);
    const alpha = nd.av(8, .{ 1, 0, 0, 0 })[0];
    const beta = nd.av(9, .{ 1, 0, 0, 0 })[0];
    // A is [batch, K] (the SE seed, one row per image); the weight tensor B is
    // shared across the batch. `batch` is 1 for the single-image graphs.
    const batch = A.dims[0];
    const K = A.dims[1];
    const N = if (transb != 0) B.dims[0] else B.dims[1];
    for (0..batch) |b| {
        for (0..N) |nn| {
            var s: f32 = 0;
            for (0..K) |k| {
                const bv = if (transb != 0) B.data[nn * K + k] else B.data[k * N + nn];
                s += A.data[b * K + k] * bv;
            }
            s *= alpha;
            if (C) |cc| s += beta * cc.data[nn % cc.size()];
            O.data[b * N + nn] = s;
        }
    }
}

fn matmul(g: *Graph, nd: *Node) void {
    const A = T(g, nd.in[0]);
    const B = T(g, nd.in[1]);
    const O = T(g, nd.out[0]);
    const M = A.dims[A.rank - 2];
    const K = A.dims[A.rank - 1];
    const N = B.dims[B.rank - 1];
    const batch = if (A.rank >= 3) A.dims[0] else 1;
    for (0..batch) |b| {
        for (0..M) |m| {
            for (0..N) |nn| {
                var s: f32 = 0;
                for (0..K) |k| s += A.data[(b * M + m) * K + k] * B.data[(b * K + k) * N + nn];
                O.data[(b * M + m) * N + nn] = s;
            }
        }
    }
}

fn conv(g: *Graph, nd: *Node) void {
    const it = T(g, nd.in[0]);
    const wt = T(g, nd.in[1]);
    const bt = if (nd.n_in >= 3 and nd.in[2] >= 0) T(g, nd.in[2]) else null;
    const ot = T(g, nd.out[0]);
    const B = it.dims[0];
    if (B <= 1) {
        convOne(g, nd, it, wt, bt, ot);
        return;
    }
    const in_img = it.dims[1] * it.dims[2] * it.dims[3];
    const out_img = ot.dims[1] * ot.dims[2] * ot.dims[3];
    var b: usize = 0;
    while (b < B) : (b += 1) {
        var its = it.*;
        its.data = it.data[b * in_img ..];
        var ots = ot.*;
        ots.data = ot.data[b * out_img ..];
        convOne(g, nd, &its, wt, bt, &ots);
    }
}

fn convOne(g: *Graph, nd: *Node, it: *const Tensor, wt: *const Tensor, bt: ?*Tensor, ot: *Tensor) void {
    const pads = nd.av(1, .{ 0, 0, 0, 0 });
    const strides = nd.av(2, .{ 1, 1, 0, 0 });
    const dil = nd.av(3, .{ 1, 1, 0, 0 });
    const group: usize = @intFromFloat(nd.av(4, .{ 1, 0, 0, 0 })[0]);
    const kh = wt.dims[2];
    const kw = wt.dims[3];
    const ph: isize = @intFromFloat(pads[0]);
    const pw: isize = @intFromFloat(pads[1]);
    const sh: usize = @intFromFloat(strides[0]);
    const sw: usize = @intFromFloat(strides[1]);
    const dh: usize = @intFromFloat(dil[0]);
    const dw: usize = @intFromFloat(dil[1]);
    const C = it.dims[1];
    const K = ot.dims[1];
    const OH = ot.dims[2];
    const OW = ot.dims[3];

    if (group == C and kh * kw > 1) {
        depthwise(it, wt, bt, ot, ph, pw, sh, sw, dh, dw);
        return;
    }
    if (group == 1) {
        const N = OH * OW;
        if (kh == 1 and kw == 1 and sh == 1 and sw == 1) {
            if (g_use_int8 and wt.q8.len != 0 and C * N <= g.qx.len) {
                var sx: f32 = 1.0;
                quantizeI8(it.data[0 .. C * N], g.qx[0 .. C * N], &sx);
                if (comptime has_dotprod) {
                    if (wt.wp.len != 0 and N % 4 == 0 and C * N <= g.qp.len) {
                        packQx(g.qx[0 .. C * N], g.qp[0 .. C * N], C, N);
                        sdotGemm(ot.data, wt.wp, g.qp[0 .. C * N], wt.ws, sx, if (bt) |bb| bb.data else null, K, C, N);
                        return;
                    }
                }
                gemmI8(ot.data, wt.q8, g.qx[0 .. C * N], wt.ws, sx, if (bt) |bb| bb.data else null, K, C, N);
                return;
            }
            gemmF32(ot.data, wt.data, it.data, K, C, N);
        } else {
            const P = C * kh * kw;
            if (P * N <= g.col.len) {
                im2col(g.col[0 .. P * N], it, kh, kw, OH, OW, sh, sw, dh, dw, ph, pw);
                gemmF32(ot.data, wt.data, g.col[0 .. P * N], K, P, N);
            } else {
                naiveConv(it, wt, bt, ot, ph, pw, sh, sw, dh, dw, 1, K, C, kh, kw);
                return;
            }
        }
        if (bt) |bb| {
            for (0..K) |k| {
                const b = bb.data[k];
                for (0..N) |p| ot.data[k * N + p] += b;
            }
        }
        return;
    }
    naiveConv(it, wt, bt, ot, ph, pw, sh, sw, dh, dw, group, K, C, kh, kw);
}

/// Depthwise (group == C) conv: 8-wide SIMD over the output columns.
fn depthwise(it: *const Tensor, wt: *const Tensor, bt: ?*Tensor, ot: *Tensor, ph: isize, pw: isize, sh: usize, sw: usize, dh: usize, dw: usize) void {
    const C = it.dims[1];
    const H = it.dims[2];
    const W = it.dims[3];
    const OH = ot.dims[2];
    const OW = ot.dims[3];
    const kh = wt.dims[2];
    const kw = wt.dims[3];
    for (0..C) |c| {
        const b = if (bt) |bb| bb.data[c] else 0;
        const ib = c * H * W;
        const ob = c * OH * OW;
        const wb = c * kh * kw;
        for (0..OH * OW) |p| ot.data[ob + p] = b;
        for (0..kh) |ky| {
            for (0..kw) |kx| {
                const w = wt.data[wb + ky * kw + kx];
                if (w == 0) continue;
                for (0..OH) |oy| {
                    const iy = @as(isize, @intCast(oy * sh + ky * dh)) - ph;
                    if (iy < 0 or iy >= H) continue;
                    const irow = ib + @as(usize, @intCast(iy)) * W;
                    const orow = ob + oy * OW;
                    if (sw == 1) {
                        const off = @as(isize, @intCast(kx * dw)) - pw;
                        const wv: @Vector(8, f32) = @splat(w);
                        var ox: usize = 0;
                        while (ox + 8 <= OW) : (ox += 8) {
                            const ix0 = @as(isize, @intCast(ox)) + off;
                            if (ix0 >= 0 and ix0 + 8 <= W) {
                                const iv: @Vector(8, f32) = it.data[irow + @as(usize, @intCast(ix0)) ..][0..8].*;
                                const ov: @Vector(8, f32) = ot.data[orow + ox ..][0..8].*;
                                ot.data[orow + ox ..][0..8].* = ov + wv * iv;
                            } else {
                                for (0..8) |j| {
                                    const ix = ix0 + @as(isize, @intCast(j));
                                    if (ix >= 0 and ix < W) ot.data[orow + ox + j] += w * it.data[irow + @as(usize, @intCast(ix))];
                                }
                            }
                        }
                        while (ox < OW) : (ox += 1) {
                            const ix = @as(isize, @intCast(ox)) + off;
                            if (ix >= 0 and ix < W) ot.data[orow + ox] += w * it.data[irow + @as(usize, @intCast(ix))];
                        }
                    } else {
                        for (0..OW) |ox| {
                            const ix = @as(isize, @intCast(ox * sw + kx * dw)) - pw;
                            if (ix >= 0 and ix < W) ot.data[orow + ox] += w * it.data[irow + @as(usize, @intCast(ix))];
                        }
                    }
                }
            }
        }
    }
}

/// im2col: build (C*kh*kw) x (OH*OW) so the conv becomes a GEMM.
fn im2col(col: []f32, it: *const Tensor, kh: usize, kw: usize, OH: usize, OW: usize, sh: usize, sw: usize, dh: usize, dw: usize, ph: isize, pw: isize) void {
    const C = it.dims[1];
    const H = it.dims[2];
    const W = it.dims[3];
    const N = OH * OW;
    for (0..C) |c| {
        for (0..kh) |ky| {
            for (0..kw) |kx| {
                const p = (c * kh + ky) * kw + kx;
                const iy0 = @as(isize, @intCast(ky * dh)) - ph;
                const ix0 = @as(isize, @intCast(kx * dw)) - pw;
                const dst = col[p * N ..][0..N];
                for (0..OH) |oy| {
                    const iy = @as(isize, @intCast(oy * sh)) + iy0;
                    if (iy < 0 or iy >= H) {
                        @memset(dst[oy * OW ..][0..OW], 0);
                        continue;
                    }
                    const irow = c * H * W + @as(usize, @intCast(iy)) * W;
                    for (0..OW) |ox| {
                        const ix = @as(isize, @intCast(ox * sw)) + ix0;
                        dst[oy * OW + ox] = if (ix >= 0 and ix < W) it.data[irow + @as(usize, @intCast(ix))] else 0;
                    }
                }
            }
        }
    }
}

/// Generic grouped conv (fallback for non-depthwise groups).
fn naiveConv(it: *const Tensor, wt: *const Tensor, bt: ?*Tensor, ot: *Tensor, ph: isize, pw: isize, sh: usize, sw: usize, dh: usize, dw: usize, group: usize, K: usize, C: usize, kh: usize, kw: usize) void {
    const H = it.dims[2];
    const W = it.dims[3];
    const OH = ot.dims[2];
    const OW = ot.dims[3];
    const cpg = C / group;
    const kpg = K / group;
    for (0..K) |k| {
        const bo = if (bt) |bb| bb.data[k] else 0;
        const gidx = k / kpg;
        const wbase = k * cpg * kh * kw;
        for (0..OH) |oy| {
            for (0..OW) |ox| {
                var s: f32 = bo;
                for (0..cpg) |c| {
                    const ibase = (gidx * cpg + c) * H * W;
                    for (0..kh) |ky| {
                        const iy = @as(isize, @intCast(oy * sh + ky * dh)) - ph;
                        if (iy < 0 or iy >= H) continue;
                        for (0..kw) |kx| {
                            const ix = @as(isize, @intCast(ox * sw + kx * dw)) - pw;
                            if (ix < 0 or ix >= W) continue;
                            s += it.data[ibase + @as(usize, @intCast(iy)) * W + @as(usize, @intCast(ix))] *
                                wt.data[wbase + (c * kh + ky) * kw + kx];
                        }
                    }
                }
                ot.data[(k * OH + oy) * OW + ox] = s;
            }
        }
    }
}

/// out[M,N] = a[M,K] * b[K,N], register-blocked 4 rows x 8 cols.
fn gemmF32(out: []f32, a: []const f32, b: []const f32, M: usize, K: usize, N: usize) void {
    var m: usize = 0;
    while (m + 4 <= M) : (m += 4) {
        const o0 = out[(m + 0) * N ..][0..N];
        const o1 = out[(m + 1) * N ..][0..N];
        const o2 = out[(m + 2) * N ..][0..N];
        const o3 = out[(m + 3) * N ..][0..N];
        @memset(o0, 0);
        @memset(o1, 0);
        @memset(o2, 0);
        @memset(o3, 0);
        var k: usize = 0;
        while (k < K) : (k += 1) {
            const bv_row = b[k * N ..][0..N];
            const a0: @Vector(8, f32) = @splat(a[(m + 0) * K + k]);
            const a1: @Vector(8, f32) = @splat(a[(m + 1) * K + k]);
            const a2: @Vector(8, f32) = @splat(a[(m + 2) * K + k]);
            const a3: @Vector(8, f32) = @splat(a[(m + 3) * K + k]);
            var n: usize = 0;
            while (n + 8 <= N) : (n += 8) {
                const bv: @Vector(8, f32) = bv_row[n..][0..8].*;
                o0[n..][0..8].* = @as(@Vector(8, f32), o0[n..][0..8].*) + a0 * bv;
                o1[n..][0..8].* = @as(@Vector(8, f32), o1[n..][0..8].*) + a1 * bv;
                o2[n..][0..8].* = @as(@Vector(8, f32), o2[n..][0..8].*) + a2 * bv;
                o3[n..][0..8].* = @as(@Vector(8, f32), o3[n..][0..8].*) + a3 * bv;
            }
            while (n < N) : (n += 1) {
                const bvv = bv_row[n];
                o0[n] += a[(m + 0) * K + k] * bvv;
                o1[n] += a[(m + 1) * K + k] * bvv;
                o2[n] += a[(m + 2) * K + k] * bvv;
                o3[n] += a[(m + 3) * K + k] * bvv;
            }
        }
    }
    while (m < M) : (m += 1) {
        const orow = out[m * N ..][0..N];
        @memset(orow, 0);
        const arow = a[m * K ..][0..K];
        var k: usize = 0;
        while (k < K) : (k += 1) {
            const av: @Vector(8, f32) = @splat(arow[k]);
            const brow = b[k * N ..][0..N];
            var n: usize = 0;
            while (n + 8 <= N) : (n += 8) {
                const ov: @Vector(8, f32) = orow[n..][0..8].*;
                const bv: @Vector(8, f32) = brow[n..][0..8].*;
                orow[n..][0..8].* = ov + av * bv;
            }
            while (n < N) : (n += 1) orow[n] += arow[k] * brow[n];
        }
    }
}

/// Per-tensor symmetric int8 quantisation of an activation vector.
fn quantizeI8(x: []const f32, q: []i8, scale: *f32) void {
    var mx: f32 = 0;
    for (x) |v| mx = @max(mx, @abs(v));
    const s = if (mx > 0) mx / 127.0 else 1.0;
    scale.* = s;
    const inv = 1.0 / s;
    for (x, 0..) |v, i| {
        const r = std.math.clamp(@round(v * inv), -127.0, 127.0);
        q[i] = @intFromFloat(r);
    }
}

/// int8 GEMM: out[M,N] = ws[m]*sx * sum_k qw[m,k]*qx[k,n] + bias[m].
/// Register-blocked 4 rows x 8 cols, widening i8->i32.
fn gemmI8(out: []f32, qw: []const i8, qx: []const i8, ws: []const f32, sx: f32, bias: ?[]const f32, M: usize, K: usize, N: usize) void {
    var m: usize = 0;
    while (m + 4 <= M) : (m += 4) {
        const s0 = ws[m + 0] * sx;
        const s1 = ws[m + 1] * sx;
        const s2 = ws[m + 2] * sx;
        const s3 = ws[m + 3] * sx;
        const b0: f32 = if (bias) |bb| bb[m + 0] else 0;
        const b1: f32 = if (bias) |bb| bb[m + 1] else 0;
        const b2: f32 = if (bias) |bb| bb[m + 2] else 0;
        const b3: f32 = if (bias) |bb| bb[m + 3] else 0;
        var n: usize = 0;
        while (n + 8 <= N) : (n += 8) {
            var a0: @Vector(8, i32) = @splat(0);
            var a1: @Vector(8, i32) = @splat(0);
            var a2: @Vector(8, i32) = @splat(0);
            var a3: @Vector(8, i32) = @splat(0);
            var k: usize = 0;
            while (k < K) : (k += 1) {
                const xv: @Vector(8, i8) = qx[k * N + n ..][0..8].*;
                const x32: @Vector(8, i32) = @intCast(xv);
                a0 += @as(@Vector(8, i32), @splat(@as(i32, qw[(m + 0) * K + k]))) * x32;
                a1 += @as(@Vector(8, i32), @splat(@as(i32, qw[(m + 1) * K + k]))) * x32;
                a2 += @as(@Vector(8, i32), @splat(@as(i32, qw[(m + 2) * K + k]))) * x32;
                a3 += @as(@Vector(8, i32), @splat(@as(i32, qw[(m + 3) * K + k]))) * x32;
            }
            out[(m + 0) * N + n ..][0..8].* = @as(@Vector(8, f32), @floatFromInt(a0)) * @as(@Vector(8, f32), @splat(s0)) + @as(@Vector(8, f32), @splat(b0));
            out[(m + 1) * N + n ..][0..8].* = @as(@Vector(8, f32), @floatFromInt(a1)) * @as(@Vector(8, f32), @splat(s1)) + @as(@Vector(8, f32), @splat(b1));
            out[(m + 2) * N + n ..][0..8].* = @as(@Vector(8, f32), @floatFromInt(a2)) * @as(@Vector(8, f32), @splat(s2)) + @as(@Vector(8, f32), @splat(b2));
            out[(m + 3) * N + n ..][0..8].* = @as(@Vector(8, f32), @floatFromInt(a3)) * @as(@Vector(8, f32), @splat(s3)) + @as(@Vector(8, f32), @splat(b3));
        }
        while (n < N) : (n += 1) {
            var c0: i32 = 0;
            var c1: i32 = 0;
            var c2: i32 = 0;
            var c3: i32 = 0;
            var k: usize = 0;
            while (k < K) : (k += 1) {
                const xv: i32 = qx[k * N + n];
                c0 += @as(i32, qw[(m + 0) * K + k]) * xv;
                c1 += @as(i32, qw[(m + 1) * K + k]) * xv;
                c2 += @as(i32, qw[(m + 2) * K + k]) * xv;
                c3 += @as(i32, qw[(m + 3) * K + k]) * xv;
            }
            out[(m + 0) * N + n] = @as(f32, @floatFromInt(c0)) * s0 + b0;
            out[(m + 1) * N + n] = @as(f32, @floatFromInt(c1)) * s1 + b1;
            out[(m + 2) * N + n] = @as(f32, @floatFromInt(c2)) * s2 + b2;
            out[(m + 3) * N + n] = @as(f32, @floatFromInt(c3)) * s3 + b3;
        }
    }
    while (m < M) : (m += 1) {
        const s = ws[m] * sx;
        const b: f32 = if (bias) |bb| bb[m] else 0;
        var n: usize = 0;
        while (n < N) : (n += 1) {
            var c: i32 = 0;
            var k: usize = 0;
            while (k < K) : (k += 1) c += @as(i32, qw[m * K + k]) * @as(i32, qx[k * N + n]);
            out[m * N + n] = @as(f32, @floatFromInt(c)) * s + b;
        }
    }
}

/// aarch64 SDOT: acc.4s += 4-way dot products of the four 4-byte groups.
fn sdot(acc: @Vector(4, i32), a: @Vector(16, i8), b: @Vector(16, i8)) @Vector(4, i32) {
    var d = acc;
    asm volatile ("sdot %[d].4s, %[a].16b, %[b].16b"
        : [d] "+w" (d),
        : [a] "w" (a),
          [b] "w" (b),
    );
    return d;
}

/// Pack qx[C,N] into qp tiles: qp[(nbi*(C/4)+cb)*16 + j*4 + i] = qx[(cb*4+i)*N + nbi*4 + j],
/// so a 16-byte SDOT load covers a 4c x 4n tile in the lane order SDOT expects.
fn packQx(qx: []const i8, qp: []i8, C: usize, N: usize) void {
    const nb = N / 4;
    const ncb = C / 4;
    for (0..nb) |nbi| {
        for (0..ncb) |cb| {
            const tile = (nbi * ncb + cb) * 16;
            for (0..4) |j| {
                for (0..4) |i| {
                    qp[tile + j * 4 + i] = qx[(cb * 4 + i) * N + nbi * 4 + j];
                }
            }
        }
    }
}

/// SDOT int8 GEMM: out[K,N] = ws[k]*sx * sum_c wp[k,c]*qp[c,n] + bias.
/// Blocks 4 output channels per activation tile (reuses each tile across 4 k).
fn sdotGemm(out: []f32, wp: []const i8, qp: []const i8, ws: []const f32, sx: f32, bias: ?[]const f32, K: usize, C: usize, N: usize) void {
    const nb = N / 4;
    const ncb = C / 4;
    var kb: usize = 0;
    while (kb + 4 <= K) : (kb += 4) {
        const s0 = ws[kb + 0] * sx;
        const s1 = ws[kb + 1] * sx;
        const s2 = ws[kb + 2] * sx;
        const s3 = ws[kb + 3] * sx;
        const b0: f32 = if (bias) |bb| bb[kb + 0] else 0;
        const b1: f32 = if (bias) |bb| bb[kb + 1] else 0;
        const b2: f32 = if (bias) |bb| bb[kb + 2] else 0;
        const b3: f32 = if (bias) |bb| bb[kb + 3] else 0;
        const r0 = wp[(kb + 0) * C * 4 ..];
        const r1 = wp[(kb + 1) * C * 4 ..];
        const r2 = wp[(kb + 2) * C * 4 ..];
        const r3 = wp[(kb + 3) * C * 4 ..];
        for (0..nb) |nbi| {
            var a0: @Vector(4, i32) = @splat(0);
            var a1: @Vector(4, i32) = @splat(0);
            var a2: @Vector(4, i32) = @splat(0);
            var a3: @Vector(4, i32) = @splat(0);
            for (0..ncb) |cb| {
                const qv: @Vector(16, i8) = qp[(nbi * ncb + cb) * 16 ..][0..16].*;
                a0 = sdot(a0, @as(@Vector(16, i8), r0[cb * 16 ..][0..16].*), qv);
                a1 = sdot(a1, @as(@Vector(16, i8), r1[cb * 16 ..][0..16].*), qv);
                a2 = sdot(a2, @as(@Vector(16, i8), r2[cb * 16 ..][0..16].*), qv);
                a3 = sdot(a3, @as(@Vector(16, i8), r3[cb * 16 ..][0..16].*), qv);
            }
            out[(kb + 0) * N + nbi * 4 ..][0..4].* = @as(@Vector(4, f32), @floatFromInt(a0)) * @as(@Vector(4, f32), @splat(s0)) + @as(@Vector(4, f32), @splat(b0));
            out[(kb + 1) * N + nbi * 4 ..][0..4].* = @as(@Vector(4, f32), @floatFromInt(a1)) * @as(@Vector(4, f32), @splat(s1)) + @as(@Vector(4, f32), @splat(b1));
            out[(kb + 2) * N + nbi * 4 ..][0..4].* = @as(@Vector(4, f32), @floatFromInt(a2)) * @as(@Vector(4, f32), @splat(s2)) + @as(@Vector(4, f32), @splat(b2));
            out[(kb + 3) * N + nbi * 4 ..][0..4].* = @as(@Vector(4, f32), @floatFromInt(a3)) * @as(@Vector(4, f32), @splat(s3)) + @as(@Vector(4, f32), @splat(b3));
        }
    }
    // leftover output channels (K not a multiple of 4)
    while (kb < K) : (kb += 1) {
        const s = ws[kb] * sx;
        const b: f32 = if (bias) |bb| bb[kb] else 0;
        const r = wp[kb * C * 4 ..];
        for (0..nb) |nbi| {
            var a: @Vector(4, i32) = @splat(0);
            for (0..ncb) |cb| {
                const qv: @Vector(16, i8) = qp[(nbi * ncb + cb) * 16 ..][0..16].*;
                a = sdot(a, @as(@Vector(16, i8), r[cb * 16 ..][0..16].*), qv);
            }
            out[kb * N + nbi * 4 ..][0..4].* = @as(@Vector(4, f32), @floatFromInt(a)) * @as(@Vector(4, f32), @splat(s)) + @as(@Vector(4, f32), @splat(b));
        }
    }
}

// ---------------------------------------------------------------- public API
pub fn graphInput(t: *Tracker, gi: usize) []f32 {
    return t.graphs[gi].tensors[t.graphs[gi].inputs[0]].data;
}
pub fn graphOutput(t: *Tracker, gi: usize) []f32 {
    return t.graphs[gi].tensors[t.graphs[gi].outputs[0]].data;
}

/// Run graph `gi` with a single input, return its single output.
pub fn run1(t: *Tracker, gi: usize, in: []const f32) []f32 {
    const g = &t.graphs[gi];
    const it = &g.tensors[g.inputs[0]];
    @memcpy(it.data[0..in.len], in);
    execGraph(g);
    return g.tensors[g.outputs[0]].data;
}

/// Run the head with two inputs; outputs are [outputs[0], outputs[1]].
pub fn run2(t: *Tracker, gi: usize, in0: []const f32, in1: []const f32) [2][]f32 {
    const g = &t.graphs[gi];
    @memcpy(g.tensors[g.inputs[0]].data[0..in0.len], in0);
    @memcpy(g.tensors[g.inputs[1]].data[0..in1.len], in1);
    execGraph(g);
    return .{ g.tensors[g.outputs[0]].data, g.tensors[g.outputs[1]].data };
}

// ---------------------------------------------------------------- Siamese tracker

pub const EXEMPLAR: usize = 127;
pub const INSTANCE: usize = 255;
const XONE: usize = INSTANCE * INSTANCE * 3; // one search crop (CHW f32)
const ZONE: usize = EXEMPLAR * EXEMPLAR * 3; // one template crop
const SCORE: usize = 15; // head output spatial size
const STRIDE: f32 = 8.0;
const CONTEXT: f32 = 0.5;
const PENALTY_K: f32 = 0.16;
const WINDOW_INFLUENCE: f32 = 0.46;
const TRACK_LR: f32 = 0.34;

pub const State = struct {
    cx: f32 = 0,
    cy: f32 = 0,
    w: f32 = 0,
    h: f32 = 0,
    zf: []f32 = &.{},
};

fn sample(img: []const u8, W: usize, H: usize, ch: usize, x: f32, y: f32, avg: f32) f32 {
    const xf0 = @floor(x - 0.5);
    const yf0 = @floor(y - 0.5);
    const fx = (x - 0.5) - xf0;
    const fy = (y - 0.5) - yf0;
    const x0: isize = @intFromFloat(xf0);
    const y0: isize = @intFromFloat(yf0);
    var acc: f32 = 0;
    var i: isize = 0;
    while (i < 2) : (i += 1) {
        var j: isize = 0;
        while (j < 2) : (j += 1) {
            const sx = x0 + j;
            const sy = y0 + i;
            const wx = if (j == 0) 1.0 - fx else fx;
            const wy = if (i == 0) 1.0 - fy else fy;
            var v: f32 = avg;
            if (sx >= 0 and sy >= 0 and sx < W and sy < H)
                v = @floatFromInt(img[(@as(usize, @intCast(sy)) * W + @as(usize, @intCast(sx))) * 3 + ch]);
            acc += wx * wy * v;
        }
    }
    return acc;
}

/// Crop a square of side `side` centred at (cx,cy) and resize to osz, writing CHW
/// f32 in BGR order (the model was trained on OpenCV BGR) into `out`.
///
/// The source pixel indices and bilinear weights depend only on the output grid,
/// so they are precomputed once per row/column; the interior fast path then reads
/// the 2x2 taps directly and accumulates in the same order as `sample`, giving
/// bit-identical results while avoiding per-pixel floor/weight work.
const MAX_OSZ = 512;
fn cropSquare(img: []const u8, W: usize, H: usize, cx: f32, cy: f32, side: f32, osz: usize, avg: [3]f32, out: []f32) void {
    if (osz > MAX_OSZ) return;
    const c = (side + 1.0) * 0.5;
    const ox0 = @floor(cx - c + 0.5);
    const oy0 = @floor(cy - c + 0.5);
    const scale = side / @as(f32, @floatFromInt(osz));
    const osq = osz * osz;
    var x0i: [MAX_OSZ]isize = undefined;
    var xfr: [MAX_OSZ]f32 = undefined;
    var y0i: [MAX_OSZ]isize = undefined;
    var yfr: [MAX_OSZ]f32 = undefined;
    for (0..osz) |ox| {
        const sx = ox0 + (@as(f32, @floatFromInt(ox)) + 0.5) * scale;
        const f = @floor(sx - 0.5);
        x0i[ox] = @intFromFloat(f);
        xfr[ox] = (sx - 0.5) - f;
    }
    for (0..osz) |oy| {
        const sy = oy0 + (@as(f32, @floatFromInt(oy)) + 0.5) * scale;
        const f = @floor(sy - 0.5);
        y0i[oy] = @intFromFloat(f);
        yfr[oy] = (sy - 0.5) - f;
    }
    const wf: isize = @intCast(W);
    const hf: isize = @intCast(H);
    const chans = [3]u8{ 2, 1, 0 }; // output plane -> source channel (BGR out)
    for (0..osz) |oy| {
        const y0 = y0i[oy];
        const fy = yfr[oy];
        const wy0 = 1.0 - fy;
        const wy1 = fy;
        const yin = y0 >= 0 and y0 + 1 < hf;
        const row0 = @as(usize, @intCast(y0)) * W;
        const row1 = row0 + W;
        const orow = oy * osz;
        for (0..osz) |ox| {
            const x0 = x0i[ox];
            const fx = xfr[ox];
            const o = orow + ox;
            if (yin and x0 >= 0 and x0 + 1 < wf) {
                const wx0 = 1.0 - fx;
                const wx1 = fx;
                const x = @as(usize, @intCast(x0));
                const p00 = (row0 + x) * 3;
                const p10 = p00 + 3;
                const p01 = (row1 + x) * 3;
                const p11 = p01 + 3;
                for (chans, 0..) |ch, plane| {
                    const v00: f32 = @floatFromInt(img[p00 + ch]);
                    const v10: f32 = @floatFromInt(img[p10 + ch]);
                    const v01: f32 = @floatFromInt(img[p01 + ch]);
                    const v11: f32 = @floatFromInt(img[p11 + ch]);
                    var acc: f32 = wx0 * wy0 * v00;
                    acc += wx1 * wy0 * v10;
                    acc += wx0 * wy1 * v01;
                    acc += wx1 * wy1 * v11;
                    out[plane * osq + o] = acc;
                }
            } else {
                const sx = @as(f32, @floatFromInt(x0)) + fx + 0.5;
                const sy = @as(f32, @floatFromInt(y0)) + fy + 0.5;
                out[0 * osq + o] = sample(img, W, H, 2, sx, sy, avg[2]); // B
                out[1 * osq + o] = sample(img, W, H, 1, sx, sy, avg[1]); // G
                out[2 * osq + o] = sample(img, W, H, 0, sx, sy, avg[0]); // R
            }
        }
    }
}

fn meanRGB(img: []const u8, W: usize, H: usize) [3]f32 {
    var a: [3]f64 = .{ 0, 0, 0 };
    const px = W * H;
    var i: usize = 0;
    while (i < px) : (i += 1) {
        a[0] += img[i * 3];
        a[1] += img[i * 3 + 1];
        a[2] += img[i * 3 + 2];
    }
    const n: f64 = @floatFromInt(px);
    return .{ @floatCast(a[0] / n), @floatCast(a[1] / n), @floatCast(a[2] / n) };
}

fn szOf(w: f32, h: f32) f32 {
    const pad = (w + h) * 0.5;
    return @sqrt((w + pad) * (h + pad));
}
fn change(r: f32) f32 {
    return @max(r, 1.0 / r);
}
fn hann(i: usize, n: usize) f32 {
    return 0.5 - 0.5 * @cos(2.0 * std.math.pi * @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n - 1)));
}

/// Initialise a tracker state for a box (x,y,w,h in pixels) on an RGB u8 frame.
pub fn initTemplate(t: *Tracker, img: []const u8, W: usize, H: usize, x: f32, y: f32, w: f32, h: f32, alloc: std.mem.Allocator) !State {
    setBatch(t, 1);
    var st = State{};
    const cx = x + (w - 1.0) * 0.5;
    const cy = y + (h - 1.0) * 0.5;
    const s_z = @sqrt((w + CONTEXT * (w + h)) * (h + CONTEXT * (w + h)));
    const avg = meanRGB(img, W, H);
    cropSquare(img, W, H, cx, cy, @round(s_z), EXEMPLAR, avg, t.zbuf[0..ZONE]);
    const zf = run1(t, 0, t.zbuf[0..ZONE]);
    st.zf = try alloc.alloc(f32, zf.len);
    @memcpy(st.zf, zf);
    st.cx = cx;
    st.cy = cy;
    st.w = w;
    st.h = h;
    return st;
}

pub const TrackResult = struct { x: f32, y: f32, w: f32, h: f32, score: f32 };

/// One tracking step on an RGB u8 frame; updates `st` in place.
pub fn track(t: *Tracker, st: *State, img: []const u8, W: usize, H: usize) TrackResult {
    setBatch(t, 1);
    const w = st.w;
    const h = st.h;
    const s_z = @sqrt((w + CONTEXT * (w + h)) * (h + CONTEXT * (w + h)));
    const scale_z = @as(f32, EXEMPLAR) / s_z;
    const s_x = s_z * (@as(f32, INSTANCE) / @as(f32, EXEMPLAR));
    const avg = meanRGB(img, W, H);
    cropSquare(img, W, H, st.cx, st.cy, @round(s_x), INSTANCE, avg, t.xbuf[0..XONE]);
    const xf = run1(t, 1, t.xbuf[0..XONE]);
    const hg = &t.graphs[2];
    const h0 = &hg.tensors[hg.inputs[0]];
    const h1 = &hg.tensors[hg.inputs[1]];
    if (h0.size() == st.zf.len) {
        @memcpy(h0.data[0..st.zf.len], st.zf);
        @memcpy(h1.data[0..xf.len], xf);
    } else {
        @memcpy(h1.data[0..st.zf.len], st.zf);
        @memcpy(h0.data[0..xf.len], xf);
    }
    execGraph(hg);
    const cls = hg.tensors[hg.outputs[0]].data;
    const loc = hg.tensors[hg.outputs[1]].data;

    return postProcess(st, W, H, scale_z, cls, loc);
}

/// Box regression + size/ratio penalty + Hann window scoring for one 15x15 head
/// output; updates `st` in place. `cls` is 2*15*15, `loc` is 4*15*15.
fn postProcess(st: *State, W: usize, H: usize, scale_z: f32, cls: []const f32, loc: []const f32) TrackResult {
    const w = st.w;
    const h = st.h;
    const N = SCORE;
    const ori = -@as(f32, @floatFromInt(N / 2)) * STRIDE;
    var best: f32 = -1e30;
    var best_score: f32 = 0;
    var best_pen: f32 = 1;
    var bx: f32 = 0;
    var by: f32 = 0;
    var bw: f32 = 0;
    var bh: f32 = 0;
    for (0..N) |i| {
        const py = ori + STRIDE * @as(f32, @floatFromInt(i));
        for (0..N) |j| {
            const px = ori + STRIDE * @as(f32, @floatFromInt(j));
            const idx = i * N + j;
            const l0 = cls[idx];
            const l1 = cls[N * N + idx];
            const mx = @max(l0, l1);
            const e0 = @exp(l0 - mx);
            const e1 = @exp(l1 - mx);
            const sc = e1 / (e0 + e1);
            const x1 = px - loc[idx];
            const y1 = py - loc[N * N + idx];
            const x2 = px + loc[2 * N * N + idx];
            const y2 = py + loc[3 * N * N + idx];
            const pcx = (x1 + x2) * 0.5;
            const pcy = (y1 + y2) * 0.5;
            const pw = x2 - x1;
            const ph = y2 - y1;
            const s_c = change(szOf(pw, ph) / szOf(w * scale_z, h * scale_z));
            const r_c = change((w / h) / (pw / ph));
            const pen = @exp(-(r_c * s_c - 1.0) * PENALTY_K);
            var ps = pen * sc;
            ps = ps * (1.0 - WINDOW_INFLUENCE) + hann(i, N) * hann(j, N) * WINDOW_INFLUENCE;
            if (ps > best) {
                best = ps;
                best_score = sc;
                best_pen = pen;
                bx = pcx;
                by = pcy;
                bw = pw;
                bh = ph;
            }
        }
    }
    const lr = best_pen * best_score * TRACK_LR;
    var ncx = bx / scale_z + st.cx;
    var ncy = by / scale_z + st.cy;
    var nw = w * (1.0 - lr) + (bw / scale_z) * lr;
    var nh = h * (1.0 - lr) + (bh / scale_z) * lr;
    ncx = std.math.clamp(ncx, 0, @as(f32, @floatFromInt(W)));
    ncy = std.math.clamp(ncy, 0, @as(f32, @floatFromInt(H)));
    nw = std.math.clamp(nw, 10, @as(f32, @floatFromInt(W)));
    nh = std.math.clamp(nh, 10, @as(f32, @floatFromInt(H)));
    st.cx = ncx;
    st.cy = ncy;
    st.w = nw;
    st.h = nh;
    return .{ .x = ncx - nw / 2, .y = ncy - nh / 2, .w = nw, .h = nh, .score = best_score };
}

/// Batched tracking step: crop all search patches and run the search backbone
/// once for the whole batch (weight reuse), then run the head per box (its
/// correlation reshapes are not batch-generic). `states`/`results` share length B.
pub fn trackBatch(t: *Tracker, img: []const u8, W: usize, H: usize, states: []State, results: []TrackResult) void {
    const B = @min(@min(states.len, results.len), BATCH_MAX);
    if (B == 0) return;
    setBatchG(t, 1, B);
    const avg = meanRGB(img, W, H); // once per frame, not once per box
    var scale_z: [BATCH_MAX]f32 = undefined;
    var i: usize = 0;
    while (i < B) : (i += 1) {
        const st = &states[i];
        const s_z = @sqrt((st.w + CONTEXT * (st.w + st.h)) * (st.h + CONTEXT * (st.w + st.h)));
        scale_z[i] = @as(f32, EXEMPLAR) / s_z;
        const s_x = s_z * (@as(f32, INSTANCE) / @as(f32, EXEMPLAR));
        cropSquare(img, W, H, st.cx, st.cy, @round(s_x), INSTANCE, avg, t.xbuf[i * XONE .. i * XONE + XONE]);
    }
    const xf = run1(t, 1, t.xbuf[0 .. B * XONE]);
    const hg = &t.graphs[2];
    const h0 = &hg.tensors[hg.inputs[0]];
    const h1 = &hg.tensors[hg.inputs[1]];
    const zsz = states[0].zf.len; // 96*8*8 per image
    const xsz = xf.len / B; // 96*16*16 per image
    const h0_is_z = (zsz != 0 and h0.size() == zsz);
    i = 0;
    while (i < B) : (i += 1) {
        if (h0_is_z) {
            @memcpy(h0.data[0..zsz], states[i].zf);
            @memcpy(h1.data[0..xsz], xf[i * xsz .. i * xsz + xsz]);
        } else {
            @memcpy(h1.data[0..zsz], states[i].zf);
            @memcpy(h0.data[0..xsz], xf[i * xsz .. i * xsz + xsz]);
        }
        execGraph(hg);
        const cls = hg.tensors[hg.outputs[0]].data;
        const loc = hg.tensors[hg.outputs[1]].data;
        results[i] = postProcess(&states[i], W, H, scale_z[i], cls, loc);
    }
}
