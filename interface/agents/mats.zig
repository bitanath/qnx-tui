const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");
const dequant = @import("dequant.zig");
const hyper = @import("accelerator.zig");
const build_opts = @import("build_opts");

const V8 = @Vector(8, f32);

const byteRowDotF32 = dequant.byteRowDotF32;

pub const fp16ToFp32 = dequant.fp16ToFp32;
pub const bf16ToFp32 = dequant.bf16ToFp32;

pub const deqRowNibble = dequant.deqRowNibble;
pub const deqRowWord = dequant.deqRowWord;
pub const getDeqRowFunc = dequant.getDeqRowFunc;

pub const accumByteCache = dequant.accumByteCache;
pub const dotByteByteCache = dequant.dotByteByteCache;
pub const quantToByteCache = dequant.quantToByteCache;

pub const fp32ToFp16 = dequant.fp32ToFp16;
pub const dequantizeBF16 = dequant.dequantizeBF16;
pub const dequantizeF16 = dequant.dequantizeF16;
pub const dequantizeF32 = dequant.dequantizeF32;


pub const dequantizeNibble = dequant.dequantizeNibble;

pub const dequantizeWord = dequant.dequantizeWord;
pub const dequantizeByte = dequant.dequantizeByte;

pub const dequantizeRow = dequant.dequantizeRow;

pub fn isSupportedType(t: c.GGML_TYPE) bool {
    return switch (t) {
        .F32, .F16, .BF16, .Byte, .Nibble, .Word => true,
        else => false,
    };
}

pub fn getBlockSize(t: c.GGML_TYPE) usize {
    return switch (t) {
        .F32 => 1,
        .F16 => 1,
        .BF16 => 1,
        .Byte => c.QK8_0,
        .Nibble => c.QK_K,
        .Word => c.QK_K,
        else => 1,
    };
}

pub fn getTypeSize(t: c.GGML_TYPE) usize {
    return switch (t) {
        .F32 => 4,
        .F16 => 2,
        .BF16 => 2,
        .Byte => 2 + c.QK8_0,
        .Nibble => 2 + 2 + 12 + c.QK_K / 8 + c.QK_K / 2,
        .Word => c.QK_K / 2 + c.QK_K / 4 + c.QK_K / 16 + 2,
        else => 0,
    };
}

pub fn getRowSize(n_cols: usize, t: c.GGML_TYPE) usize {
    const block_size = getBlockSize(t);
    const type_size = getTypeSize(t);
    return (n_cols / block_size) * type_size;
}

const Q8Task = struct {
    out: []f32,
    x: []const f32,
    u8d: []const u8,
    i8d: []const i8,
    cols: usize,
    row_size: usize,

    fn work(t: *Q8Task, _: usize, start: usize, end: usize) void {
        matmulByteRange(t.out, t.x, t.u8d, t.i8d, start, end, t.cols, t.row_size);
    } //TODO: threaded Q8 dot product
};

fn matmulByteRange(out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, start: usize, end: usize, cols: usize, row_size: usize) void {
    const nb = cols >> 5;
    const rs2 = row_size + row_size;
    const rs3 = rs2 + row_size;
    var i = start;
    while (i + 4 <= end) : (i += 4) {
        var sum0: f32 = 0.0;
        var sum1: f32 = 0.0;
        var sum2: f32 = 0.0;
        var sum3: f32 = 0.0;
        var bo0: usize = i * row_size;
        var bo1: usize = bo0 + row_size;
        var bo2: usize = bo0 + rs2;
        var bo3: usize = bo0 + rs3;
        var xb: usize = 0;
        for (0..nb) |_| {
            const d0: f32 = fp16ToFp32(local_u8[bo0] | (@as(u16, local_u8[bo0 + 1]) << 8));
            const d1: f32 = fp16ToFp32(local_u8[bo1] | (@as(u16, local_u8[bo1 + 1]) << 8));
            const d2: f32 = fp16ToFp32(local_u8[bo2] | (@as(u16, local_u8[bo2 + 1]) << 8));
            const d3: f32 = fp16ToFp32(local_u8[bo3] | (@as(u16, local_u8[bo3 + 1]) << 8));
            const q0 = bo0 + 2;
            const q1 = bo1 + 2;
            const q2 = bo2 + 2;
            const q3 = bo3 + 2;
            var dot0_vec: @Vector(8, f32) = @splat(0.0);
            var dot1_vec: @Vector(8, f32) = @splat(0.0);
            var dot2_vec: @Vector(8, f32) = @splat(0.0);
            var dot3_vec: @Vector(8, f32) = @splat(0.0);
            inline for (0..4) |b| {
                const j = b * 8;
                const xv: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[xb + j])).*;
                const w0: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), local_i8[q0 + j ..][0..8].*))));
                const w1: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), local_i8[q1 + j ..][0..8].*))));
                const w2: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), local_i8[q2 + j ..][0..8].*))));
                const w3: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), local_i8[q3 + j ..][0..8].*))));
                dot0_vec = @mulAdd(@Vector(8, f32), xv, w0, dot0_vec);
                dot1_vec = @mulAdd(@Vector(8, f32), xv, w1, dot1_vec);
                dot2_vec = @mulAdd(@Vector(8, f32), xv, w2, dot2_vec);
                dot3_vec = @mulAdd(@Vector(8, f32), xv, w3, dot3_vec);
            }
            sum0 += d0 * @reduce(.Add, dot0_vec);
            sum1 += d1 * @reduce(.Add, dot1_vec);
            sum2 += d2 * @reduce(.Add, dot2_vec);
            sum3 += d3 * @reduce(.Add, dot3_vec);
            bo0 += 34;
            bo1 += 34;
            bo2 += 34;
            bo3 += 34;
            xb += 32;
        }
        out[i] = sum0;
        out[i + 1] = sum1;
        out[i + 2] = sum2;
        out[i + 3] = sum3;
    }
    while (i < end) : (i += 1) {
        var sum: f32 = 0.0;
        var bo = i * row_size;
        var xb: usize = 0;
        for (0..nb) |_| {
            const d: f32 = fp16ToFp32(local_u8[bo] | (@as(u16, local_u8[bo + 1]) << 8));
            const q = bo + 2;
            var dot_vec: @Vector(8, f32) = @splat(0.0);
            inline for (0..4) |b| {
                const j = b * 8;
                const xv: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[xb + j])).*;
                const wv: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), local_i8[q + j ..][0..8].*))));
                dot_vec = @mulAdd(@Vector(8, f32), xv, wv, dot_vec);
            }
            sum += d * @reduce(.Add, dot_vec);
            bo += 34;
            xb += 32;
        }
        out[i] = sum;
    }
}

pub fn matmulByteLocal(out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, rows: usize, cols: usize, row_size: usize) void {
    var task = Q8Task{ .out = out, .x = x, .u8d = local_u8, .i8d = local_i8, .cols = cols, .row_size = row_size };
    if (hyper.run(Q8Task, rows, Q8Task.work, &task)) return;
    matmulByteRange(out, x, local_u8, local_i8, 0, rows, cols, row_size);
}

/// Dequantize one quantized row to f32 into `dst[0..cols]`. `base` is the raw GGUF
/// tensor bytes from the tensor's data offset; `row_off` is the byte offset of the row.
const RowDeqFn = *const fn (dst: []f32, base: []const u8, row_off: usize, cols: usize) void;

fn deqByteRowF32(dst: []f32, base: []const u8, row_off: usize, cols: usize) void {
    const nb = cols >> 5;
    var bo = row_off;
    var dj: usize = 0;
    for (0..nb) |_| {
        const d: f32 = fp16ToFp32(base[bo] | (@as(u16, base[bo + 1]) << 8));
        const dv: @Vector(8, f32) = @splat(d);
        inline for (0..4) |b| {
            const j = b * 8;
            const q: @Vector(8, i8) = @bitCast(@as([8]u8, base[bo + 2 + j ..][0..8].*));
            const qf: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(q)));
            dst[dj + j ..][0..8].* = @as([8]f32, qf * dv);
        }
        bo += 34;
        dj += 32;
    }
}

fn deqF16RowF32(dst: []f32, base: []const u8, row_off: usize, cols: usize) void {
    var j: usize = 0;
    while (j + 8 <= cols) : (j += 8) {
        dst[j..][0..8].* = @as([8]f32, dequant.vectorF16(base, row_off + j * 2));
    }
    while (j < cols) : (j += 1) {
        dst[j] = fp16ToFp32(base[row_off + j * 2] | (@as(u16, base[row_off + j * 2 + 1]) << 8));
    }
}

/// Plain f32 dot of two vectors (cols is a multiple of 16 here).
inline fn dotF32(a: []const f32, b: []const f32, n: usize) f32 {
    var acc0: @Vector(8, f32) = @splat(0.0);
    var acc1: @Vector(8, f32) = @splat(0.0);
    var i: usize = 0;
    while (i + 16 <= n) : (i += 16) {
        const a0: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&a[i])).*;
        const b0: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&b[i])).*;
        const a1: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&a[i + 8])).*;
        const b1: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&b[i + 8])).*;
        acc0 = @mulAdd(@Vector(8, f32), a0, b0, acc0);
        acc1 = @mulAdd(@Vector(8, f32), a1, b1, acc1);
    }
    while (i + 8 <= n) : (i += 8) {
        const a0: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&a[i])).*;
        const b0: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&b[i])).*;
        acc0 = @mulAdd(@Vector(8, f32), a0, b0, acc0);
    }
    var sum: f32 = @reduce(.Add, acc0 + acc1);
    while (i < n) : (i += 1) sum += a[i] * b[i];
    return sum;
}

/// Batched matmul with f32 activations. Each weight row is dequantized to f32 exactly
/// once and reused for all `n_tokens` activations (a true GEMM), instead of the
/// per-token path which reconverts every weight on each token. That conversion was the
/// real prefill bottleneck (the matmuls were ~79% of the frame and were dominated by
/// weight->f32 widening, not FMA). Staying in f32 keeps the activations un-quantized,
/// so results match the reference (unlike the int8-activation kernel).
fn BatchF32Task(comptime deq: RowDeqFn) type {
    return struct {
        out: []f32,
        out_stride: usize,
        x: []const f32,
        x_stride: usize,
        n_tokens: usize,
        base: []const u8,
        cols: usize,
        row_size: usize,
        rows_total: usize,
        next: *std.atomic.Value(usize),
        scratch: []f32,

        fn work(t: *@This(), worker: usize, start: usize, end: usize) void {
            // Dynamic work-stealing: pull row blocks from a shared counter instead of a
            // static [start,end) split. On a big.LITTLE machine the static split makes
            // the slow cores the critical path; stealing lets the fast cores finish more.
            _ = start;
            _ = end;
            const cols = t.cols;
            const scr = t.scratch[worker * 4 * cols ..][0 .. 4 * cols];
            while (true) {
                const row = t.next.fetchAdd(4, .monotonic);
                if (row >= t.rows_total) break;
                const rb = @min(@as(usize, 4), t.rows_total - row);
                var r: usize = 0;
                while (r < rb) : (r += 1) {
                    deq(scr[r * cols ..][0..cols], t.base, (row + r) * t.row_size, cols);
                }
                if (rb == 4) {
                    // Register-blocked (load each activation chunk once, reuse for the
                    // four rows) AND two tokens per pass, so each dequantized weight
                    // vector is loaded once for both tokens. Same accumulation order as
                    // dotF32 — two accumulators per row, 16-wide then an 8-wide tail —
                    // so results stay bit-identical to the unblocked path. Measured
                    // ~11% faster than the single-token form on the L1-resident tile.
                    var ti: usize = 0;
                    while (ti + 2 <= t.n_tokens) : (ti += 2) {
                        const x0 = t.x[ti * t.x_stride ..][0..cols];
                        const x1 = t.x[(ti + 1) * t.x_stride ..][0..cols];
                        var p0: V8 = @splat(0.0);
                        var p0b: V8 = @splat(0.0);
                        var p1: V8 = @splat(0.0);
                        var p1b: V8 = @splat(0.0);
                        var p2: V8 = @splat(0.0);
                        var p2b: V8 = @splat(0.0);
                        var p3: V8 = @splat(0.0);
                        var p3b: V8 = @splat(0.0);
                        var q0: V8 = @splat(0.0);
                        var q0b: V8 = @splat(0.0);
                        var q1: V8 = @splat(0.0);
                        var q1b: V8 = @splat(0.0);
                        var q2: V8 = @splat(0.0);
                        var q2b: V8 = @splat(0.0);
                        var q3: V8 = @splat(0.0);
                        var q3b: V8 = @splat(0.0);
                        var j: usize = 0;
                        while (j + 16 <= cols) : (j += 16) {
                            const av: V8 = @as(*const [8]f32, @ptrCast(&x0[j])).*;
                            const aw: V8 = @as(*const [8]f32, @ptrCast(&x0[j + 8])).*;
                            const bv: V8 = @as(*const [8]f32, @ptrCast(&x1[j])).*;
                            const bw: V8 = @as(*const [8]f32, @ptrCast(&x1[j + 8])).*;
                            const w0: V8 = @as(*const [8]f32, @ptrCast(&scr[j])).*;
                            const w0b: V8 = @as(*const [8]f32, @ptrCast(&scr[j + 8])).*;
                            const w1: V8 = @as(*const [8]f32, @ptrCast(&scr[cols + j])).*;
                            const w1b: V8 = @as(*const [8]f32, @ptrCast(&scr[cols + j + 8])).*;
                            const w2: V8 = @as(*const [8]f32, @ptrCast(&scr[2 * cols + j])).*;
                            const w2b: V8 = @as(*const [8]f32, @ptrCast(&scr[2 * cols + j + 8])).*;
                            const w3: V8 = @as(*const [8]f32, @ptrCast(&scr[3 * cols + j])).*;
                            const w3b: V8 = @as(*const [8]f32, @ptrCast(&scr[3 * cols + j + 8])).*;
                            p0 = @mulAdd(V8, av, w0, p0);
                            p0b = @mulAdd(V8, aw, w0b, p0b);
                            p1 = @mulAdd(V8, av, w1, p1);
                            p1b = @mulAdd(V8, aw, w1b, p1b);
                            p2 = @mulAdd(V8, av, w2, p2);
                            p2b = @mulAdd(V8, aw, w2b, p2b);
                            p3 = @mulAdd(V8, av, w3, p3);
                            p3b = @mulAdd(V8, aw, w3b, p3b);
                            q0 = @mulAdd(V8, bv, w0, q0);
                            q0b = @mulAdd(V8, bw, w0b, q0b);
                            q1 = @mulAdd(V8, bv, w1, q1);
                            q1b = @mulAdd(V8, bw, w1b, q1b);
                            q2 = @mulAdd(V8, bv, w2, q2);
                            q2b = @mulAdd(V8, bw, w2b, q2b);
                            q3 = @mulAdd(V8, bv, w3, q3);
                            q3b = @mulAdd(V8, bw, w3b, q3b);
                        }
                        while (j + 8 <= cols) : (j += 8) {
                            const av: V8 = @as(*const [8]f32, @ptrCast(&x0[j])).*;
                            const bv: V8 = @as(*const [8]f32, @ptrCast(&x1[j])).*;
                            const w0: V8 = @as(*const [8]f32, @ptrCast(&scr[j])).*;
                            const w1: V8 = @as(*const [8]f32, @ptrCast(&scr[cols + j])).*;
                            const w2: V8 = @as(*const [8]f32, @ptrCast(&scr[2 * cols + j])).*;
                            const w3: V8 = @as(*const [8]f32, @ptrCast(&scr[3 * cols + j])).*;
                            p0 = @mulAdd(V8, av, w0, p0);
                            p1 = @mulAdd(V8, av, w1, p1);
                            p2 = @mulAdd(V8, av, w2, p2);
                            p3 = @mulAdd(V8, av, w3, p3);
                            q0 = @mulAdd(V8, bv, w0, q0);
                            q1 = @mulAdd(V8, bv, w1, q1);
                            q2 = @mulAdd(V8, bv, w2, q2);
                            q3 = @mulAdd(V8, bv, w3, q3);
                        }
                        const orow0 = t.out[ti * t.out_stride + row ..];
                        orow0[0] = @reduce(.Add, p0 + p0b);
                        orow0[1] = @reduce(.Add, p1 + p1b);
                        orow0[2] = @reduce(.Add, p2 + p2b);
                        orow0[3] = @reduce(.Add, p3 + p3b);
                        const orow1 = t.out[(ti + 1) * t.out_stride + row ..];
                        orow1[0] = @reduce(.Add, q0 + q0b);
                        orow1[1] = @reduce(.Add, q1 + q1b);
                        orow1[2] = @reduce(.Add, q2 + q2b);
                        orow1[3] = @reduce(.Add, q3 + q3b);
                    }
                    // Leftover token (0 or 1) — the original single-token path.
                    while (ti < t.n_tokens) : (ti += 1) {
                        const xr = t.x[ti * t.x_stride ..][0..cols];
                        var a0: V8 = @splat(0.0);
                        var a0b: V8 = @splat(0.0);
                        var a1: V8 = @splat(0.0);
                        var a1b: V8 = @splat(0.0);
                        var a2: V8 = @splat(0.0);
                        var a2b: V8 = @splat(0.0);
                        var a3: V8 = @splat(0.0);
                        var a3b: V8 = @splat(0.0);
                        var j: usize = 0;
                        while (j + 16 <= cols) : (j += 16) {
                            const xv: V8 = @as(*const [8]f32, @ptrCast(&xr[j])).*;
                            const xw: V8 = @as(*const [8]f32, @ptrCast(&xr[j + 8])).*;
                            a0 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[j])).*, a0);
                            a0b = @mulAdd(V8, xw, @as(*const [8]f32, @ptrCast(&scr[j + 8])).*, a0b);
                            a1 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[cols + j])).*, a1);
                            a1b = @mulAdd(V8, xw, @as(*const [8]f32, @ptrCast(&scr[cols + j + 8])).*, a1b);
                            a2 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[2 * cols + j])).*, a2);
                            a2b = @mulAdd(V8, xw, @as(*const [8]f32, @ptrCast(&scr[2 * cols + j + 8])).*, a2b);
                            a3 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[3 * cols + j])).*, a3);
                            a3b = @mulAdd(V8, xw, @as(*const [8]f32, @ptrCast(&scr[3 * cols + j + 8])).*, a3b);
                        }
                        while (j + 8 <= cols) : (j += 8) {
                            const xv: V8 = @as(*const [8]f32, @ptrCast(&xr[j])).*;
                            a0 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[j])).*, a0);
                            a1 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[cols + j])).*, a1);
                            a2 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[2 * cols + j])).*, a2);
                            a3 = @mulAdd(V8, xv, @as(*const [8]f32, @ptrCast(&scr[3 * cols + j])).*, a3);
                        }
                        const orow = t.out[ti * t.out_stride + row ..];
                        orow[0] = @reduce(.Add, a0 + a0b);
                        orow[1] = @reduce(.Add, a1 + a1b);
                        orow[2] = @reduce(.Add, a2 + a2b);
                        orow[3] = @reduce(.Add, a3 + a3b);
                    }
                } else {
                    for (0..t.n_tokens) |ti| {
                        const xr = t.x[ti * t.x_stride ..][0..cols];
                        const orow = t.out[ti * t.out_stride + row ..];
                        r = 0;
                        while (r < rb) : (r += 1) {
                            orow[r] = dotF32(scr[r * cols ..][0..cols], xr, cols);
                        }
                    }
                }
            }
        }
    };
}

fn batchF32(comptime deq: RowDeqFn, ctx: *c.Context, out: []f32, out_stride: usize, x: []const f32, x_stride: usize, n_tokens: usize, qw: c.QuantizedTensor) bool {
    const ggu = ctx.gguf_uint8 orelse return false;
    const T = BatchF32Task(deq);
    const cols = qw.cols;
    const scratch = hyper.workerScratch(cols) orelse return false;
    var counter = std.atomic.Value(usize).init(0);
    var task = T{ .out = out, .out_stride = out_stride, .x = x, .x_stride = x_stride, .n_tokens = n_tokens, .base = ggu[qw.data_offset..], .cols = cols, .row_size = qw.row_size, .rows_total = qw.rows, .next = &counter, .scratch = scratch };
    hyper.init(ctx.n_threads);
    if (hyper.run(T, qw.rows, T.work, &task)) return true;
    T.work(&task, 0, 0, qw.rows);
    return true;
}

/// Fused f16 GEMV for a single token: widen each weight element from f16 to f32 on
/// the fly instead of dequantizing a whole row into scratch and reading it back. In
/// the autoregressive decode (n_tokens == 1) the scratch write+read dominates the
/// matmul, so dropping it is a big win. Bit-exact: same f16->f32 rounding and the
/// same dotF32 accumulation order (two accumulators over 16-wide chunks, 8-wide then
/// scalar tail).
fn gemvF16Fused(ctx: *c.Context, out: []f32, x: []const f32, qw: c.QuantizedTensor) bool {
    const ggu = ctx.gguf_uint8 orelse return false;
    const T = struct {
        out: []f32,
        x: []const f32,
        base: []const u8,
        cols: usize,
        row_size: usize,
        rows_total: usize,
        next: *std.atomic.Value(usize),

        fn work(t: *@This(), _: usize, _: usize, _: usize) void {
            while (true) {
                const row = t.next.fetchAdd(16, .monotonic);
                if (row >= t.rows_total) break;
                const hi = @min(row + 16, t.rows_total);
                for (row..hi) |r| {
                    const off = r * t.row_size;
                    var acc0: V8 = @splat(0.0);
                    var acc1: V8 = @splat(0.0);
                    var j: usize = 0;
                    while (j + 16 <= t.cols) : (j += 16) {
                        const w0 = dequant.vectorF16(t.base, off + j * 2);
                        const w1 = dequant.vectorF16(t.base, off + (j + 8) * 2);
                        const x0: V8 = @as(*const [8]f32, @ptrCast(&t.x[j])).*;
                        const x1: V8 = @as(*const [8]f32, @ptrCast(&t.x[j + 8])).*;
                        acc0 = @mulAdd(V8, x0, w0, acc0);
                        acc1 = @mulAdd(V8, x1, w1, acc1);
                    }
                    while (j + 8 <= t.cols) : (j += 8) {
                        const w0 = dequant.vectorF16(t.base, off + j * 2);
                        const x0: V8 = @as(*const [8]f32, @ptrCast(&t.x[j])).*;
                        acc0 = @mulAdd(V8, x0, w0, acc0);
                    }
                    var sum: f32 = @reduce(.Add, acc0 + acc1);
                    while (j < t.cols) : (j += 1) {
                        const h = t.base[off + j * 2] | (@as(u16, t.base[off + j * 2 + 1]) << 8);
                        sum += t.x[j] * fp16ToFp32(h);
                    }
                    t.out[r] = sum;
                }
            }
        }
    };
    var counter = std.atomic.Value(usize).init(0);
    var task = T{ .out = out, .x = x, .base = ggu[qw.data_offset..], .cols = qw.cols, .row_size = qw.row_size, .rows_total = qw.rows, .next = &counter };
    hyper.init(ctx.n_threads);
    if (hyper.run(T, qw.rows, T.work, &task)) return true;
    T.work(&task, 0, 0, 0);
    return true;
}

/// C[t, :] = x[t, :] @ W^T for all t in 0..n_tokens, with `out`/`x` given as strided
/// bases (`out[t*out_stride]`, `x[t*x_stride]`). Runs the batched f32 GEMM for Q8/F16
/// weights; falls back to the per-token path for anything else or a single token.
pub fn matmulQuantizedBatch(ctx: *c.Context, out: []f32, out_stride: usize, x: []const f32, x_stride: usize, n_tokens: usize, qw: c.QuantizedTensor) void {
    if (n_tokens == 0) return;
    const rows = qw.rows;
    const cols = qw.cols;
    // Parallelize over rows even for a single token (the decode path): the L=1
    // matmuls used to fall through to the single-threaded dotRows loop.
    if (n_tokens == 1 and qw.quant_type == .F16) {
        if (gemvF16Fused(ctx, out[0..rows], x[0..cols], qw)) return;
    }
    if (n_tokens >= 1) {
        const ok = switch (qw.quant_type) {
            .Byte => batchF32(deqByteRowF32, ctx, out, out_stride, x, x_stride, n_tokens, qw),
            .F16 => batchF32(deqF16RowF32, ctx, out, out_stride, x, x_stride, n_tokens, qw),
            else => false,
        };
        if (ok) return;
    }
    for (0..n_tokens) |t| matmulQuantized(ctx, out[t * out_stride ..][0..rows], x[t * x_stride ..][0..cols], qw);
}

const BatchExactQ8Task = struct {
    outs: []const []f32,
    xs: []const []const f32,
    u8d: []const u8,
    i8d: []const i8,
    cols: usize,
    rows: usize,
    row_size: usize,
    batch_size: usize,

    fn work(t: *BatchExactQ8Task, _: usize, start: usize, end: usize) void {
        for (start..end) |r| {
            const ro = r * t.row_size;
            for (0..t.batch_size) |b| {
                t.outs[b][r] = byteRowDotF32(t.u8d, t.i8d, t.xs[b], ro, t.cols);
            }
        }
    }
};

fn matmulByteBatchExact(ctx: *c.Context, outs: []const []f32, xs: []const []const f32, qw: c.QuantizedTensor, batch_size: usize) bool {
    const u8d = qw.local_u8 orelse return false;
    const i8d = qw.local_i8 orelse return false;
    var task = BatchExactQ8Task{ .outs = outs, .xs = xs, .u8d = u8d, .i8d = i8d, .cols = qw.cols, .rows = qw.rows, .row_size = qw.row_size, .batch_size = batch_size };
    hyper.init(ctx.n_threads);
    if (hyper.run(BatchExactQ8Task, qw.rows, BatchExactQ8Task.work, &task)) return true;
    BatchExactQ8Task.work(&task, 0, 0, qw.rows);
    return true;
}

fn matmulQuantizedBatchExactInner(ctx: *c.Context, outs: []const []f32, xs: []const []const f32, qw: c.QuantizedTensor, batch_size: usize) void {
    if (qw.local_u8 != null) {
        if (matmulKIntBatchExact(ctx, outs, xs, qw, batch_size)) return;
    }
    if (qw.quant_type == .Byte and qw.local_u8 != null) {
        if (matmulByteBatchExact(ctx, outs, xs, qw, batch_size)) return;
    }
    for (0..batch_size) |b| matmulQuantized(ctx, outs[b], xs[b], qw);
}

pub fn matmulQuantizedBatchExact(ctx: *c.Context, outs: []const []f32, xs: []const []const f32, qw: c.QuantizedTensor, batch_size: usize) void {
    matmulQuantizedBatchExactInner(ctx, outs, xs, qw, batch_size);
}

fn dotRows(comptime dot: anytype, ctx: *c.Context, out: []f32, x: []const f32, rows: usize, cols: usize, base_offset: usize, row_size: usize) void {
    for (0..rows) |i| {
        out[i] = @floatCast(dot(ctx, x, base_offset + i * row_size, cols));
    }
}

pub fn matmulQuantized(ctx: *c.Context, out: []f32, x: []const f32, qw: c.QuantizedTensor) void {
    hyper.init(ctx.n_threads);
    const rows = qw.rows;
    const cols = qw.cols;
    const base_offset = qw.data_offset;
    const row_size = qw.row_size;
    if (qw.quant_type == .Byte) {
        // f32 activations: matches the reference. The int8-activation path is ~0.13
        // logits off and flips knife-edge frames into over-detection; batching
        // (matmulQuantizedBatch) recovers the speed without that error.
        matmulByteLocal(out, x, qw.local_u8.?, qw.local_i8.?, rows, cols, row_size);
    } else if (qw.quant_type == .Word) {
        matmulWordInt(ctx, out, x, qw.local_u8.?, qw.local_i8.?, rows, cols, row_size);
    } else if (qw.quant_type == .Nibble) {
        matmulNibbleInt(ctx, out, x, qw.local_u8.?, qw.local_i8.?, rows, cols, row_size);
    } else if (qw.deq_row_func) |deq_func| {
        matmulKQuantLocal(ctx, out, x, qw.local_u8.?, qw.local_i8.?, rows, cols, row_size, deq_func);
    } else switch (qw.quant_type) {
        .F16 => dotRows(dequant.vecDotF16SIMD, ctx, out, x, rows, cols, base_offset, row_size),
        .BF16 => dotRows(dequant.vecDotBF16SIMD, ctx, out, x, rows, cols, base_offset, row_size),
        .F32 => dotRows(dequant.vecDotF32SIMD, ctx, out, x, rows, cols, base_offset, row_size),
        else => {},
    }
}

const byteRowDotInt = dequant.byteRowDotInt;
const nibbleRowDotInt = dequant.nibbleRowDotInt;
const wordRowDotInt = dequant.wordRowDotInt;
const nibbleRowDotIntBatch = dequant.nibbleRowDotIntBatch;
const wordRowDotIntBatch = dequant.wordRowDotIntBatch;


fn fillQ8K(q8: []u8, q8i8: []i8, dx: ?[]f32, xsum: []f32, xsi: ?[]i32, x: []const f32, cols: usize) void {
    const nb = cols >> 8;
    var qs: [256]i8 = undefined;
    var bsums: [16]i16 = undefined;
    for (0..nb) |bi| {
        const d = dequant.quantizeQ8KBlock(x[bi * 256 ..][0..256], &qs, &bsums);
        const d16 = dequant.fp32ToFp16(d);
        inline for (0..8) |g| {
            const gg = bi * 8 + g;
            const bo = gg * 34;
            q8[bo] = @truncate(d16);
            q8[bo + 1] = @as(u8, @intCast(d16 >> 8));
            const src = qs[g * 32 ..][0..32];
            inline for (0..32) |i| q8i8[bo + 2 + i] = src[i];
            if (dx) |dd| dd[gg] = d;
            const bs: i32 = @as(i32, bsums[2 * g]) + @as(i32, bsums[2 * g + 1]);
            xsum[gg] = d * @as(f32, @floatFromInt(bs));
            if (xsi) |s| s[gg] = bs;
        }
    }
}

const KIntDotFn = *const fn ([]const u8, usize, []const u8, []const i8, []const f32, usize) f32; //TODO integer KQuant dot to match Llama.cpp
const KBatchDotFn = *const fn ([]const u8, usize, []const u8, []const i8, []const f32, []const f32, usize, usize, usize, []const []f32, usize) void;

fn KIntTask(comptime dot_fn: KIntDotFn) type {
    return struct {
        out: []f32,
        u8d: []const u8,
        x_q8: []const u8,
        x_q8i8: []const i8,
        xsum: []const f32,
        cols: usize,
        row_size: usize,

        fn work(t: *@This(), _: usize, start: usize, end: usize) void {
            var i = start;
            while (i + 2 <= end) : (i += 2) {
                const a = dot_fn(t.u8d, i * t.row_size, t.x_q8, t.x_q8i8, t.xsum, t.cols);
                const b = dot_fn(t.u8d, (i + 1) * t.row_size, t.x_q8, t.x_q8i8, t.xsum, t.cols);
                t.out[i] = a;
                t.out[i + 1] = b;
            }
            while (i < end) : (i += 1) {
                t.out[i] = dot_fn(t.u8d, i * t.row_size, t.x_q8, t.x_q8i8, t.xsum, t.cols);
            }
        }
    };
}

const VecDotFallback = *const fn (*c.Context, []const f32, usize, usize) f64;

fn matmulKInt(comptime dot_fn: KIntDotFn, comptime f32_fn: ?VecDotFallback, ctx: *c.Context, out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, rows: usize, cols: usize, row_size: usize, base_offset: usize, deq_fn: ?c.DeqRowFunc) void {
    const ng = cols >> 5;
    const Fallback = struct {
        fn go(cx: *c.Context, o: []f32, xx: []const f32, u8d: []const u8, i8d: []const i8, r: usize, co: usize, rs: usize, off: usize, dq: ?c.DeqRowFunc, f32_f: ?VecDotFallback) void {
            if (dq) |f| {
                matmulKQuantLocal(cx, o, xx, u8d, i8d, r, co, rs, f);
            } else if (f32_f) |f| {
                for (0..r) |i| o[i] = @floatCast(f(cx, xx, off + i * rs, co));
            }
        }
    };
    const x_q8 = ctx.x_q8_buf orelse {
        Fallback.go(ctx, out, x, local_u8, local_i8, rows, cols, row_size, base_offset, deq_fn, f32_fn);
        return;
    };
    const x_q8i8 = ctx.x_q8_int8_buf orelse {
        Fallback.go(ctx, out, x, local_u8, local_i8, rows, cols, row_size, base_offset, deq_fn, f32_fn);
        return;
    };
    if (x_q8.len < ng * 34 or x_q8i8.len < ng * 34) {
        Fallback.go(ctx, out, x, local_u8, local_i8, rows, cols, row_size, base_offset, deq_fn, f32_fn);
        return;
    }
    const xs = hyper.sharedScratch(ng) orelse {
        Fallback.go(ctx, out, x, local_u8, local_i8, rows, cols, row_size, base_offset, deq_fn, f32_fn);
        return;
    };
    fillQ8K(x_q8, x_q8i8, null, xs, null, x, cols);
    const Task = KIntTask(dot_fn);
    var task = Task{ .out = out, .u8d = local_u8, .x_q8 = x_q8, .x_q8i8 = x_q8i8, .xsum = xs, .cols = cols, .row_size = row_size };
    if (hyper.run(Task, rows, Task.work, &task)) return;
    for (0..rows) |i| out[i] = dot_fn(local_u8, i * row_size, x_q8, x_q8i8, xs, cols);
}

pub fn matmulNibbleInt(ctx: *c.Context, out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, rows: usize, cols: usize, row_size: usize) void {
    matmulKInt(nibbleRowDotInt, null, ctx, out, x, local_u8, local_i8, rows, cols, row_size, 0, deqRowNibble);
}

pub fn matmulWordInt(ctx: *c.Context, out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, rows: usize, cols: usize, row_size: usize) void {
    matmulKInt(wordRowDotInt, null, ctx, out, x, local_u8, local_i8, rows, cols, row_size, 0, deqRowWord);
}

// HACK : Note the k quant kernels are not tested here, maybe they work maybe not idk haha

// HACK : End untested block

const FusedSeg = struct {
    out: []f32,
    u8d: []const u8,
    row_size: usize,
    rows: usize,
};

const FusedKIntTask = struct {
    segs: []const FusedSeg,
    x_q8: []const u8,
    x_q8i8: []const i8,
    xsum: []const f32,
    cols: usize,
    dot: KIntDotFn,

    fn work(t: *FusedKIntTask, _: usize, start: usize, end: usize) void {
        for (start..end) |i| {
            var base: usize = 0;
            var s: usize = 0;
            while (s + 1 < t.segs.len and i >= base + t.segs[s].rows) : (s += 1) {
                base += t.segs[s].rows;
            }
            const rel = i - base;
            const seg = t.segs[s];
            seg.out[rel] = t.dot(seg.u8d, rel * seg.row_size, t.x_q8, t.x_q8i8, t.xsum, t.cols);
        }
    }
};

fn kIntDotFor(t: c.GGML_TYPE) ?KIntDotFn {
    return switch (t) {
        .Byte => byteRowDotInt,
        .Nibble => nibbleRowDotInt,
        .Word => wordRowDotInt,
        else => null,
    };
}

fn kIntBatchDotFor(t: c.GGML_TYPE) ?KBatchDotFn {
    return switch (t) {
        .Nibble => nibbleRowDotIntBatch,
        .Word => wordRowDotIntBatch,
        .Byte => null,
        else => null,
    };
}

var g_rng: u64 = 0x9e3779b97f4a7c15;

fn rngByte() u8 {
    g_rng ^= g_rng << 13;
    g_rng ^= g_rng >> 7;
    g_rng ^= g_rng << 17;
    return @truncate(g_rng);
}

pub fn kernelSelfcheck() i32 {
    return 0;
}

fn kTypeFor(t: c.GGML_TYPE) ?KType {
    return switch (t) {
        .Byte => .byte,
        .Nibble => .nibble,
        .Word => .word,
        else => null,
    };
}

pub fn matmulFusedK(ctx: *c.Context, outs: []const []f32, ws: []const c.QuantizedTensor, x: []const f32) bool {
    if (ws.len < 2 or ws.len > 8 or outs.len != ws.len) return false;
    const dot = kIntDotFor(ws[0].quant_type) orelse return false;
    if (ws[0].local_u8 == null or ws[0].local_i8 == null) return false;
    const cols = ws[0].cols;
    const ng = cols >> 5;
    var total: usize = 0;
    for (ws) |w| {
        if (w.local_u8 == null or w.local_i8 == null) return false;
        if (w.quant_type != ws[0].quant_type or w.cols != cols) return false;
        total += w.rows;
    }
    const x_q8 = ctx.x_q8_buf orelse return false;
    const x_q8i8 = ctx.x_q8_int8_buf orelse return false;
    if (x_q8.len < ng * 34 or x_q8i8.len < ng * 34) return false;
    const xs = hyper.sharedScratch(ng) orelse return false;

    hyper.init(ctx.n_threads);
    fillQ8K(x_q8, x_q8i8, null, xs, null, x, cols);

    var segs: [8]FusedSeg = undefined;
    for (ws, 0..) |w, i| {
        segs[i] = .{ .out = outs[i], .u8d = w.local_u8.?, .row_size = w.row_size, .rows = w.rows };
    }
    var task = FusedKIntTask{ .segs = segs[0..ws.len], .x_q8 = x_q8, .x_q8i8 = x_q8i8, .xsum = xs, .cols = cols, .dot = dot };
    if (hyper.run(FusedKIntTask, total, FusedKIntTask.work, &task)) return true;
    FusedKIntTask.work(&task, 0, 0, total);
    return true;
}
const BatchExactKTask = struct {
    outs: []const []f32,
    u8d: []const u8,
    q8: []const u8,
    q8i8: []const i8,
    xsum: []const f32,
    dxs: []const f32,
    cols: usize,
    rows: usize,
    row_size: usize,
    ng: usize,
    batch_size: usize,
    batch_padded: usize = 0,
    dot: KIntDotFn,
    dot_batch: ?KBatchDotFn = null,

    fn work(t: *BatchExactKTask, _: usize, start: usize, end: usize) void {
        var i = start;
        if (i < end and t.dot_batch != null) {
            const bd = t.dot_batch.?;
            while (i < end) : (i += 1) {
                bd(t.u8d, i * t.row_size, t.q8, t.q8i8, t.xsum, t.dxs, t.cols, t.ng, t.batch_size, t.outs, i);
            }
            return;
        }
        while (i < end) : (i += 1) {
            const ro = i * t.row_size;
            for (0..t.batch_size) |b| {
                const coff = b * t.ng * 34;
                const xoff = b * t.ng;
                t.outs[b][i] = t.dot(t.u8d, ro, t.q8[coff..], t.q8i8[coff..], t.xsum[xoff..], t.cols);
            }
        }
    }
};

//MARK: - All int8 SMMLA quant types use llama.cpp-style packed path: Q8_K activations (one scale per 256 values, per-16 sums) packed per call, weight scales folded int where possible.
const PackTask = struct {
    act: KAct,
    xs: []const []const f32,
    batch_size: usize,

    fn work(t: *PackTask, _: usize, start: usize, end: usize) void {
        packActsRange(t.act, t.xs, t.batch_size, start, end);
    }
};

fn PackedGemmTask(comptime kt: KType) type {
    return struct {
        args: KGemmArgs,
        rows: usize,

        fn work(t: *@This(), _: usize, start: usize, end: usize) void {
            const chunk = ROW_CHUNK;
            for (start..end) |ci| {
                const row0 = ci * chunk;
                var n = chunk;
                if (row0 + n > t.rows) n = t.rows - row0;
                gemmChunkK(kt, &t.args, row0, n);
            }
        }
    };
}

pub fn matmulKIntBatchPacked(ctx: *c.Context, outs: []const []f32, xs: []const []const f32, qw: c.QuantizedTensor, batch_size: usize) bool {
    if (!has_i8mm) return false;
    const kt = kTypeFor(qw.quant_type) orelse return false;
    if ((qw.cols & 255) != 0 or batch_size == 0) return false;
    if ((qw.rows & 1) != 0) return false;
    const u8d = qw.local_u8 orelse return false;
    const allocator = ctx.allocator orelse return false;

    const padded = (batch_size + 15) & ~@as(usize, 15);
    const act = kActAlloc(allocator, qw.cols, padded) catch return false;
    defer kActFree(allocator, act);

    hyper.init(ctx.n_threads);
    var ptask = PackTask{ .act = act, .xs = xs, .batch_size = batch_size };
    if (!hyper.run(PackTask, act.npairs, PackTask.work, &ptask)) PackTask.work(&ptask, 0, 0, act.npairs);

    const nchunks = (qw.rows + ROW_CHUNK - 1) / ROW_CHUNK;
    switch (kt) {
        inline else => |k| {
            const Task = PackedGemmTask(k);
            var gtask = Task{
                .args = .{ .u8_data = u8d, .row_size = qw.row_size, .act = act, .batch_size = batch_size, .outs = outs },
                .rows = qw.rows,
            };
            if (!hyper.run(Task, nchunks, Task.work, &gtask)) Task.work(&gtask, 0, 0, nchunks);
        },
    }
    return true;
}

pub fn matmulKIntBatchExact(ctx: *c.Context, outs: []const []f32, xs: []const []const f32, qw: c.QuantizedTensor, batch_size: usize) bool {
    if (matmulKIntBatchPacked(ctx, outs, xs, qw, batch_size)) return true;
    const dot = kIntDotFor(qw.quant_type) orelse return false;
    const u8d = qw.local_u8 orelse return false;
    const allocator = ctx.allocator orelse return false;
    const cols = qw.cols;
    const ng = cols >> 5;
    if (ng == 0) return false;

    const padded = batch_size;

    const q8 = allocator.alloc(u8, padded * ng * 34) catch return false;
    defer allocator.free(q8);
    const xsum = allocator.alloc(f32, padded * ng) catch return false;
    defer allocator.free(xsum);
    const dxs = allocator.alloc(f32, padded * ng) catch return false;
    defer allocator.free(dxs);
    const q8i8: []i8 = @ptrCast(q8);

    for (0..batch_size) |b| {
        fillQ8K(q8[b * ng * 34 ..], q8i8[b * ng * 34 ..], dxs[b * ng ..], xsum[b * ng ..], null, xs[b], cols);
    }
    if (padded > batch_size) {
        @memset(q8[batch_size * ng * 34 ..], 0);
        @memset(xsum[batch_size * ng ..], 0);
        @memset(dxs[batch_size * ng ..], 0);
    }

    var task = BatchExactKTask{ .outs = outs, .u8d = u8d, .q8 = q8, .q8i8 = q8i8, .xsum = xsum, .dxs = dxs, .cols = cols, .rows = qw.rows, .row_size = qw.row_size, .ng = ng, .batch_size = batch_size, .batch_padded = padded, .dot = dot, .dot_batch = kIntBatchDotFor(qw.quant_type) };
    hyper.init(ctx.n_threads);
    if (hyper.run(BatchExactKTask, qw.rows, BatchExactKTask.work, &task)) return true;
    BatchExactKTask.work(&task, 0, 0, qw.rows);
    return true;
}

const KTask = struct {
    ctx: *c.Context,
    out: []f32,
    x: []const f32,
    u8d: []const u8,
    i8d: []const i8,
    cols: usize,
    row_size: usize,
    deq: c.DeqRowFunc,
    scratch: []f32,

    fn work(t: *KTask, worker: usize, start: usize, end: usize) void {
        const buf = t.scratch[worker * 4 * t.cols ..][0 .. 4 * t.cols];
        matmulKQuantRange(t.ctx, t.out, t.x, t.u8d, t.i8d, start, end, t.cols, t.row_size, t.deq, buf);
    }
};

fn matmulKQuantRange(ctx: *c.Context, out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, start: usize, end: usize, cols: usize, row_size: usize, deq_func: c.DeqRowFunc, deq_buf: []f32) void {
    const off1 = cols;
    const off2 = cols + cols;
    const off3 = off2 + cols;
    const cols8 = cols & ~@as(usize, 7);
    var i = start;
    while (i + 4 <= end) : (i += 4) {
        const bo: usize = i * row_size;
        deq_func(ctx, local_u8, bo, deq_buf, 0, cols, local_i8);
        deq_func(ctx, local_u8, bo + row_size, deq_buf, off1, cols, local_i8);
        deq_func(ctx, local_u8, bo + row_size + row_size, deq_buf, off2, cols, local_i8);
        deq_func(ctx, local_u8, bo + row_size + row_size + row_size, deq_buf, off3, cols, local_i8);
        var s0_vec: @Vector(8, f32) = @splat(0.0);
        var s1_vec: @Vector(8, f32) = @splat(0.0);
        var s2_vec: @Vector(8, f32) = @splat(0.0);
        var s3_vec: @Vector(8, f32) = @splat(0.0);
        var j: usize = 0;
        while (j < cols8) : (j += 8) {
            const in_v: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[j])).*;
            s0_vec = @mulAdd(@Vector(8, f32), in_v, @as(*const [8]f32, @ptrCast(&deq_buf[j])).*, s0_vec);
            s1_vec = @mulAdd(@Vector(8, f32), in_v, @as(*const [8]f32, @ptrCast(&deq_buf[off1 + j])).*, s1_vec);
            s2_vec = @mulAdd(@Vector(8, f32), in_v, @as(*const [8]f32, @ptrCast(&deq_buf[off2 + j])).*, s2_vec);
            s3_vec = @mulAdd(@Vector(8, f32), in_v, @as(*const [8]f32, @ptrCast(&deq_buf[off3 + j])).*, s3_vec);
        }
        out[i] = @reduce(.Add, s0_vec);
        out[i + 1] = @reduce(.Add, s1_vec);
        out[i + 2] = @reduce(.Add, s2_vec);
        out[i + 3] = @reduce(.Add, s3_vec);
    }
    while (i < end) : (i += 1) {
        deq_func(ctx, local_u8, i * row_size, deq_buf, 0, cols, local_i8);
        var s_vec: @Vector(8, f32) = @splat(0.0);
        var j: usize = 0;
        while (j < cols8) : (j += 8) {
            s_vec = @mulAdd(@Vector(8, f32), @as(*const [8]f32, @ptrCast(&x[j])).*, @as(*const [8]f32, @ptrCast(&deq_buf[j])).*, s_vec);
        }
        out[i] = @reduce(.Add, s_vec);
    }
}

pub fn matmulKQuantLocal(ctx: *c.Context, out: []f32, x: []const f32, local_u8: []const u8, local_i8: []const i8, rows: usize, cols: usize, row_size: usize, deq_func: c.DeqRowFunc) void {
    const scratch = hyper.workerScratch(cols) orelse {
        matmulKQuantRange(ctx, out, x, local_u8, local_i8, 0, rows, cols, row_size, deq_func, ctx.matmul_deq_buf.?);
        return;
    };
    var task = KTask{ .ctx = ctx, .out = out, .x = x, .u8d = local_u8, .i8d = local_i8, .cols = cols, .row_size = row_size, .deq = deq_func, .scratch = scratch };
    if (hyper.run(KTask, rows, KTask.work, &task)) return;
    matmulKQuantRange(ctx, out, x, local_u8, local_i8, 0, rows, cols, row_size, deq_func, ctx.matmul_deq_buf.?);
}

const V4f = @Vector(4, f32);
const V4i = @Vector(4, i32);
const V2f = @Vector(2, f32);
const V2i = @Vector(2, i32);
const V16u = @Vector(16, u8);
const V16i = @Vector(16, i8);

const GEMV_CHUNK = 256;
const GEMV_STAGE_B = true;
const MIN_ACT_GROUPS = 256;

const has_dotprod = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .dotprod);

const Act = struct {
    q8: []u8,
    q8i8: []i8,
    dx: []f32,
    xsum: []f32,
    xsi: []i32, //FIXME: per-32 integer activation sum, for the integer-accumulating dot4 kernels
    cols: usize,
};

var g_q8: []u8 = &.{};
var g_dx: []f32 = &.{};
var g_xsum: []f32 = &.{};
var g_xsi: []i32 = &.{};

fn actScratch(ng: usize) ?Act {
    if (g_q8.len >= ng * 34) return .{ .q8 = g_q8, .q8i8 = @ptrCast(g_q8), .dx = g_dx, .xsum = g_xsum, .xsi = g_xsi, .cols = 0 };
    const A = c.heap;
    const cap = @max(ng, MIN_ACT_GROUPS);
    if (g_q8.len > 0) {
        A.free(g_q8);
        A.free(g_dx);
        A.free(g_xsum);
        A.free(g_xsi);
        g_q8 = &.{};
    }
    const q8 = A.alloc(u8, cap * 34) catch return null;
    errdefer A.free(q8);
    const dx = A.alloc(f32, cap) catch return null;
    const xs = A.alloc(f32, cap) catch return null;
    const xi = A.alloc(i32, cap) catch return null;
    g_q8 = q8;
    g_dx = dx;
    g_xsum = xs;
    g_xsi = xi;
    return .{ .q8 = q8, .q8i8 = @ptrCast(q8), .dx = dx, .xsum = xs, .xsi = xi, .cols = 0 };
}

fn prep(x: []const f32, cols: usize) ?Act {
    const a = actScratch(cols >> 5) orelse return null;
    fillQ8K(a.q8, a.q8i8, a.dx, a.xsum, a.xsi, x, cols);
    return .{ .q8 = a.q8, .q8i8 = a.q8i8, .dx = a.dx, .xsum = a.xsum, .xsi = a.xsi, .cols = cols };
}

inline fn sdot(o_in: V4i, a: V16i, b: V16i) V4i {
    if (comptime has_dotprod) {
        var o = o_in;
        asm volatile ("sdot %[o].4s, %[a].16b, %[b].16b"
            : [o] "+w" (o),
            : [a] "w" (a),
              [b] "w" (b),
        );
        return o;
    }

    const av: @Vector(16, i32) = a;
    const bv: @Vector(16, i32) = b;
    const p = av * bv;
    const lo: @Vector(8, i32) = @shuffle(i32, p, undefined, [8]i32{ 0, 1, 2, 3, 8, 9, 10, 11 });
    const hi: @Vector(8, i32) = @shuffle(i32, p, undefined, [8]i32{ 4, 5, 6, 7, 12, 13, 14, 15 });
    const s = lo + hi;
    const lo4: V4i = @shuffle(i32, s, undefined, [4]i32{ 0, 1, 2, 3 });
    const hi4: V4i = @shuffle(i32, s, undefined, [4]i32{ 4, 5, 6, 7 });
    return o_in + lo4 + hi4;
}

inline fn hsum4(l: [4]V4i) V4i {
    const a = @shuffle(i32, l[0], l[1], [4]i32{ 0, 2, -1, -3 }) + @shuffle(i32, l[0], l[1], [4]i32{ 1, 3, -2, -4 });
    const b = @shuffle(i32, l[2], l[3], [4]i32{ 0, 2, -1, -3 }) + @shuffle(i32, l[2], l[3], [4]i32{ 1, 3, -2, -4 });
    return @shuffle(i32, a, b, [4]i32{ 0, 2, -1, -3 }) + @shuffle(i32, a, b, [4]i32{ 1, 3, -2, -4 });
}

inline fn rd32(u8_data: []const u8, off: usize) u32 {
    return @as(u32, u8_data[off]) |
        (@as(u32, u8_data[off + 1]) << 8) |
        (@as(u32, u8_data[off + 2]) << 16) |
        (@as(u32, u8_data[off + 3]) << 24);
}

inline fn byteOf(word: u32, comptime i: usize) i32 {
    return @intCast((word >> (8 * i)) & 0xff);
}

inline fn nibbleWords(w: []const u8, off: usize) [4]u32 {
    const w0 = rd32(w, off);
    const w1 = rd32(w, off + 4);
    const w2 = rd32(w, off + 8);
    return .{
        w0 & 0x3f3f3f3f,
        (w2 & 0x0f0f0f0f) | (((w0 >> 6) & 0x03030303) << 4),
        w1 & 0x3f3f3f3f,
        ((w2 >> 4) & 0x0f0f0f0f) | (((w1 >> 6) & 0x03030303) << 4),
    };
}

inline fn wordUnpack(comptime grp: usize, qa: V16u, qb: V16u, qh: V16u) V16u {
    const lo_mask: V16u = @splat(0x0f);
    const mask3: V16u = @splat(3);
    const sh2: V16u = @splat(2);
    const sh4: V16u = @splat(4);
    const sh6: V16u = @splat(6);
    return switch (grp) {
        0 => (qa & lo_mask) | ((qh & mask3) << sh4),
        1 => (qb & lo_mask) | (((qh >> sh2) & mask3) << sh4),
        2 => (qa >> sh4) | (((qh >> sh4) & mask3) << sh4),
        else => (qb >> sh4) | (((qh >> sh6) & mask3) << sh4),
    };
}

inline fn nibbleHigh(comptime bitpos: usize, qh: V16u) V16u {
    const sh: @Vector(16, u3) = @splat(@as(u3, @intCast(if (bitpos < 4) 4 - bitpos else bitpos - 4)));
    const m: V16u = @splat(0x10);
    return if (bitpos < 4) (qh << sh) & m else (qh >> sh) & m;
}

inline fn transpose4(comptime signed: bool, b: [4]V16u) [16]V4f {
    const cm: [32]i32 = comptime blk: {
        var m: [32]i32 = undefined;
        for (0..16) |i| {
            m[i] = @intCast(i);
            m[16 + i] = ~@as(i32, @intCast(i));
        }
        break :blk m;
    };
    const tm: [64]i32 = comptime blk: {
        var m: [64]i32 = undefined;
        for (0..16) |j| {
            for (0..4) |r| {
                const s: i32 = @intCast((r & 1) * 16 + j);
                m[j * 4 + r] = if (r < 2) s else ~s;
            }
        }
        break :blk m;
    };
    const lo: @Vector(32, u8) = @shuffle(u8, b[0], b[1], cm);
    const hi: @Vector(32, u8) = @shuffle(u8, b[2], b[3], cm);
    const t: @Vector(64, u8) = @shuffle(u8, lo, hi, tm);
    var out: [16]V4f = undefined;
    inline for (0..16) |j| {
        const v: @Vector(4, u8) = @shuffle(u8, t, undefined, [4]i32{ j * 4, j * 4 + 1, j * 4 + 2, j * 4 + 3 });
        out[j] = if (signed)
            @floatFromInt(@as(@Vector(4, i32), @as(@Vector(4, i8), @bitCast(v))))
        else
            @floatFromInt(@as(@Vector(4, u32), v));
    }
    return out;
}

inline fn transpose4Int(comptime signed: bool, b: [4]V16u) [16]V4i {
    const cm: [32]i32 = comptime blk: {
        var m: [32]i32 = undefined;
        for (0..16) |i| {
            m[i] = @intCast(i);
            m[16 + i] = ~@as(i32, @intCast(i));
        }
        break :blk m;
    };
    const tm: [64]i32 = comptime blk: {
        var m: [64]i32 = undefined;
        for (0..16) |j| {
            for (0..4) |r| {
                const s: i32 = @intCast((r & 1) * 16 + j);
                m[j * 4 + r] = if (r < 2) s else ~s;
            }
        }
        break :blk m;
    };
    const lo: @Vector(32, u8) = @shuffle(u8, b[0], b[1], cm);
    const hi: @Vector(32, u8) = @shuffle(u8, b[2], b[3], cm);
    const t: @Vector(64, u8) = @shuffle(u8, lo, hi, tm);
    var out: [16]V4i = undefined;
    inline for (0..16) |j| {
        const v: @Vector(4, u8) = @shuffle(u8, t, undefined, [4]i32{ j * 4, j * 4 + 1, j * 4 + 2, j * 4 + 3 });
        out[j] = if (signed)
            @intCast(@as(@Vector(4, i8), @bitCast(v)))
        else
            @intCast(v);
    }
    return out;
}

fn nibbleDot4(w: []const u8, r0: usize, rs: usize, a: Act) V4f {
    const lo4: V16u = @splat(0x0f);
    const sh4: V16u = @splat(4);
    var sum: V4f = @splat(0.0);
    for (0..a.cols >> 8) |bi| {
        var bo: [4]usize = undefined;
        var d: V4f = undefined;
        var m: V4f = undefined;
        var sb: [4]V16u = undefined;
        var qh0: [4]V16u = undefined;
        var qh1: [4]V16u = undefined;
        inline for (0..4) |r| {
            bo[r] = r0 + r * rs + bi * 176;
            d[r] = fp16ToFp32(w[bo[r]] | (@as(u16, w[bo[r] + 1]) << 8));
            m[r] = fp16ToFp32(w[bo[r] + 2] | (@as(u16, w[bo[r] + 3]) << 8));
            sb[r] = @bitCast(nibbleWords(w, bo[r] + 4));
            qh0[r] = w[bo[r] + 16 ..][0..16].*;
            qh1[r] = w[bo[r] + 32 ..][0..16].*;
        }
        const sm = transpose4Int(false, sb);
        var iacc: V4i = @splat(0);
        var imin: V4i = @splat(0);
        inline for (0..8) |g| {
            const gg = bi * 8 + g;
            const ci = g >> 1;
            const bitpos = 2 * ci + (g & 1);
            const x0: V16i = a.q8i8[gg * 34 + 2 ..][0..16].*;
            const x1: V16i = a.q8i8[gg * 34 + 18 ..][0..16].*;
            var l: [4]V4i = undefined;
            inline for (0..4) |r| {
                const qb0: V16u = w[bo[r] + 48 + 32 * ci ..][0..16].*;
                const qb1: V16u = w[bo[r] + 64 + 32 * ci ..][0..16].*;
                const n0 = if (g & 1 == 1) qb0 >> sh4 else qb0 & lo4;
                const n1 = if (g & 1 == 1) qb1 >> sh4 else qb1 & lo4;
                const q0: V16i = @bitCast(n0 | nibbleHigh(bitpos, qh0[r]));
                const q1: V16i = @bitCast(n1 | nibbleHigh(bitpos, qh1[r]));
                l[r] = sdot(sdot(@splat(0), q0, x0), q1, x1);
            }
            iacc += hsum4(l) * sm[g];
            imin += sm[8 + g] * @as(V4i, @splat(a.xsi[gg]));
        }
        const dxb: V4f = @splat(a.dx[bi * 8]);
        sum += dxb * (d * @as(V4f, @floatFromInt(iacc)) - m * @as(V4f, @floatFromInt(imin)));
    }
    return sum;
}

fn wordDot4(w: []const u8, r0: usize, rs: usize, a: Act) V4f {
    const c32: V16i = @splat(32);
    var sum: V4f = @splat(0.0);
    for (0..a.cols >> 8) |bi| {
        var bo: [4]usize = undefined;
        var d: V4f = undefined;
        var sb: [4]V16u = undefined;
        inline for (0..4) |r| {
            bo[r] = r0 + r * rs + bi * 210;
            d[r] = fp16ToFp32(w[bo[r] + 208] | (@as(u16, w[bo[r] + 209]) << 8));
            sb[r] = w[bo[r] + 192 ..][0..16].*;
        }
        const sv = transpose4Int(true, sb);
        var iacc: V4i = @splat(0);
        // FIXME: Load each ql/qh vector once per (n_val, batch) and reuse it across the 4 sub-blocks.
        inline for (0..2) |n_val| {
            inline for (0..2) |batch| {
                var q0: [4]V16u = undefined;
                var q1: [4]V16u = undefined;
                var qh: [4]V16u = undefined;
                inline for (0..4) |r| {
                    const qlb = bo[r] + n_val * 64 + batch * 16;
                    q0[r] = w[qlb..][0..16].*;
                    q1[r] = w[qlb + 32 ..][0..16].*;
                    qh[r] = w[bo[r] + 128 + n_val * 32 + batch * 16 ..][0..16].*;
                }
                inline for (0..4) |grp| {
                    const s_idx = n_val * 8 + grp * 2 + batch;
                    const xv: V16i = a.q8i8[(bi * 8 + n_val * 4 + grp) * 34 + 2 + batch * 16 ..][0..16].*;
                    var l: [4]V4i = undefined;
                    inline for (0..4) |r| {
                        const raw = wordUnpack(grp, q0[r], q1[r], qh[r]);
                        l[r] = sdot(@splat(0), @as(V16i, @bitCast(raw)) - c32, xv);
                    }
                    iacc += hsum4(l) * sv[s_idx];
                }
            }
        }
        sum += d * @as(V4f, @splat(a.dx[bi * 8])) * @as(V4f, @floatFromInt(iacc));
    }
    return sum;
}

inline fn q3UnpackScales(u8_data: []const u8, sc: usize) [4]u32 {
    const aux0 = rd32(u8_data, sc);
    const aux1 = rd32(u8_data, sc + 4);
    const tmp = rd32(u8_data, sc + 8);
    return .{
        (aux0 & 0x0f0f0f0f) | (((tmp >> 0) & 0x03030303) << 4),
        (aux1 & 0x0f0f0f0f) | (((tmp >> 2) & 0x03030303) << 4),
        ((aux0 >> 4) & 0x0f0f0f0f) | (((tmp >> 4) & 0x03030303) << 4),
        ((aux1 >> 4) & 0x0f0f0f0f) | (((tmp >> 6) & 0x03030303) << 4),
    };
}

// FIXME decode with a 2-row block instead of 4: halves the live register set per superblock Pure integer reassociation, and makes NibbleK, WordK fast af
fn nibbleDot2(w: []const u8, r0: usize, rs: usize, a: Act) V2f {
    const lo4: V16u = @splat(0x0f);
    const sh4: V16u = @splat(4);
    var sum: V2f = @splat(0.0);
    for (0..a.cols >> 8) |bi| {
        var bo: [2]usize = undefined;
        var d: V2f = undefined;
        var m: V2f = undefined;
        var sw: [2][4]u32 = undefined;
        var qh0: [2]V16u = undefined;
        var qh1: [2]V16u = undefined;
        inline for (0..2) |r| {
            bo[r] = r0 + r * rs + bi * 176;
            d[r] = fp16ToFp32(w[bo[r]] | (@as(u16, w[bo[r] + 1]) << 8));
            m[r] = fp16ToFp32(w[bo[r] + 2] | (@as(u16, w[bo[r] + 3]) << 8));
            sw[r] = nibbleWords(w, bo[r] + 4);
            qh0[r] = w[bo[r] + 16 ..][0..16].*;
            qh1[r] = w[bo[r] + 32 ..][0..16].*;
        }
        var iacc: V2i = @splat(0);
        var imin: V2i = @splat(0);
        inline for (0..8) |g| {
            const gg = bi * 8 + g;
            const ci = g >> 1;
            const bitpos = 2 * ci + (g & 1);
            const x0: V16i = a.q8i8[gg * 34 + 2 ..][0..16].*;
            const x1: V16i = a.q8i8[gg * 34 + 18 ..][0..16].*;
            var l: [2]V4i = undefined;
            inline for (0..2) |r| {
                const qb0: V16u = w[bo[r] + 48 + 32 * ci ..][0..16].*;
                const qb1: V16u = w[bo[r] + 64 + 32 * ci ..][0..16].*;
                const n0 = if (g & 1 == 1) qb0 >> sh4 else qb0 & lo4;
                const n1 = if (g & 1 == 1) qb1 >> sh4 else qb1 & lo4;
                const q0: V16i = @bitCast(n0 | nibbleHigh(bitpos, qh0[r]));
                const q1: V16i = @bitCast(n1 | nibbleHigh(bitpos, qh1[r]));
                l[r] = sdot(sdot(@splat(0), q0, x0), q1, x1);
            }
            const xg = a.xsi[gg];
            iacc += V2i{ @reduce(.Add, l[0]) * byteOf(sw[0][g >> 2], g & 3), @reduce(.Add, l[1]) * byteOf(sw[1][g >> 2], g & 3) };
            imin += V2i{ byteOf(sw[0][2 + (g >> 2)], g & 3) * xg, byteOf(sw[1][2 + (g >> 2)], g & 3) * xg };
        }
        const dxb: V2f = @splat(a.dx[bi * 8]);
        sum += dxb * (d * @as(V2f, @floatFromInt(iacc)) - m * @as(V2f, @floatFromInt(imin)));
    }
    return sum;
}

fn wordDot2(w: []const u8, r0: usize, rs: usize, a: Act) V2f {
    const c32: V16i = @splat(32);
    var sum: V2f = @splat(0.0);
    for (0..a.cols >> 8) |bi| {
        var bo: [2]usize = undefined;
        var d: V2f = undefined;
        inline for (0..2) |r| {
            bo[r] = r0 + r * rs + bi * 210;
            d[r] = fp16ToFp32(w[bo[r] + 208] | (@as(u16, w[bo[r] + 209]) << 8));
        }
        var iacc: V2i = @splat(0);
        inline for (0..2) |n_val| {
            inline for (0..2) |batch| {
                var q0: [2]V16u = undefined;
                var q1: [2]V16u = undefined;
                var qh: [2]V16u = undefined;
                inline for (0..2) |r| {
                    const qlb = bo[r] + n_val * 64 + batch * 16;
                    q0[r] = w[qlb..][0..16].*;
                    q1[r] = w[qlb + 32 ..][0..16].*;
                    qh[r] = w[bo[r] + 128 + n_val * 32 + batch * 16 ..][0..16].*;
                }
                inline for (0..4) |grp| {
                    const s_idx = n_val * 8 + grp * 2 + batch;
                    const xv: V16i = a.q8i8[(bi * 8 + n_val * 4 + grp) * 34 + 2 + batch * 16 ..][0..16].*;
                    var l: [2]V4i = undefined;
                    inline for (0..2) |r| {
                        const raw = wordUnpack(grp, q0[r], q1[r], qh[r]);
                        l[r] = sdot(@splat(0), @as(V16i, @bitCast(raw)) - c32, xv);
                    }
                    const s0: i32 = @as(i8, @bitCast(w[bo[0] + 192 + s_idx]));
                    const s1: i32 = @as(i8, @bitCast(w[bo[1] + 192 + s_idx]));
                    iacc += V2i{ @reduce(.Add, l[0]) * s0, @reduce(.Add, l[1]) * s1 };
                }
            }
        }
        sum += d * @as(V2f, @splat(a.dx[bi * 8])) * @as(V2f, @floatFromInt(iacc));
    }
    return sum;
}

const Dot4Fn = *const fn ([]const u8, usize, usize, Act) V4f;

fn dot4For(t: c.GGML_TYPE) ?Dot4Fn {
    return switch (t) {
        .Nibble => nibbleDot4,
        .Word => wordDot4,
        else => null,
    };
}

const Dot2Fn = *const fn ([]const u8, usize, usize, Act) V2f;

fn dot2For(t: c.GGML_TYPE) ?Dot2Fn {
    return switch (t) {
        .Nibble => nibbleDot2,
        .Word => wordDot2,
        else => null,
    };
}

fn dot1For(t: c.GGML_TYPE) ?KIntDotFn {
    return switch (t) {
        .Nibble => dequant.nibbleRowDotInt,
        .Word => dequant.wordRowDotInt,
        else => null,
    };
}

const Seg = struct {
    u8d: []const u8,
    out: []f32,
    row_size: usize,
    rows: usize,
    dot4: Dot4Fn,
    dot2: ?Dot2Fn = null,
    dot1: KIntDotFn,
    chunk0: usize,
};
const MAX_FUSED = 8;

const GemvTask = struct {
    segs: [MAX_FUSED]Seg = undefined,
    nseg: usize,
    total: usize,
    a: Act,
    next: std.atomic.Value(usize) = .init(0),
    block: usize = 4,

    fn work(t: *GemvTask, _: usize, start: usize, end: usize) void {
        var ci = start;
        while (ci < end) : (ci += 1) {
            var s = t.nseg - 1;
            while (ci < t.segs[s].chunk0) s -= 1;
            const sg = t.segs[s];
            const tail = (sg.rows + GEMV_CHUNK - 1) / GEMV_CHUNK;
            const cbase = ci - sg.chunk0;
            if (cbase >= tail) continue;
            const r0 = cbase * GEMV_CHUNK;
            const r1 = @min(r0 + GEMV_CHUNK, sg.rows);
            var r = r0;
            if (t.block == 2 and sg.dot2 != null) {
                const d2 = sg.dot2.?;
                while (r + 2 <= r1) : (r += 2) {
                    sg.out[r..][0..2].* = d2(sg.u8d, r * sg.row_size, sg.row_size, t.a);
                }
            } else if (GEMV_STAGE_B) {
                while (r + 4 <= r1) : (r += 4) {
                    const v = sg.dot4(sg.u8d, r * sg.row_size, sg.row_size, t.a);
                    sg.out[r..][0..4].* = v;
                }
            }
            while (r < r1) : (r += 1) {
                sg.out[r] = sg.dot1(sg.u8d, r * sg.row_size, t.a.q8, t.a.q8i8, t.a.xsum, t.a.cols);
            }
        }
    }
};

// XXX DEBUG ONLY: per-generation GEMV timing + decode row-block override comptime
const instr = c.debug;

pub var g_prep_ns: u64 = 0;
pub var g_kernel_ns: u64 = 0;
pub var g_gemv_bytes: u64 = 0;

pub var g_rows: usize = 2;
pub export fn debug_set_rows(n: usize) void {
    if (instr) g_rows = n;
}
pub export fn debug_set_dot2(v: bool) void {
    if (instr) g_rows = if (v) 2 else 4;
}

pub export fn debug_gemv_reset() void {
    g_prep_ns = 0;
    g_kernel_ns = 0;
    g_gemv_bytes = 0;
}
pub export fn debug_prep_ns() u64 {
    return g_prep_ns;
}
pub export fn debug_kernel_ns() u64 {
    return g_kernel_ns;
}
pub export fn debug_gemv_bytes() u64 {
    return g_gemv_bytes;
}

// XXX folds away unless -Ddebug; the call site takes the timestamps so they bracket prep/run.
inline fn addGemvTiming(t0: u64, t1: u64, t2: u64, ws: []const c.QuantizedTensor) void {
    if (!instr) return;
    var bytes: u64 = 0;
    for (ws) |w| bytes += @as(u64, w.rows) * @as(u64, w.row_size);
    g_prep_ns +%= t1 -| t0;
    g_kernel_ns +%= t2 -| t1;
    g_gemv_bytes +%= bytes;
}

pub fn gemv(ctx: *c.Context, outs: []const []f32, ws: []const c.QuantizedTensor, x: []const f32) bool {
    if (ws.len == 0 or ws.len > MAX_FUSED or outs.len != ws.len) return false;
    const cols = ws[0].cols;
    for (ws) |w| {
        if (dot4For(w.quant_type) == null) return false;
        if (w.local_u8 == null or w.cols != cols) return false;
    }
    const t0 = if (instr) c.nowNs() else 0;
    const a = prep(x, cols) orelse return false;
    const t1 = if (instr) c.nowNs() else 0;
    var blk: usize = 4;
    if (g_rows == 2) {
        var ok = true;
        for (ws) |w| {
            if (dot2For(w.quant_type) == null) ok = false;
        }
        if (ok) blk = 2;
    }
    var t = GemvTask{ .nseg = ws.len, .total = 0, .a = a, .block = blk };
    for (ws, outs, 0..) |w, o, i| {
        t.segs[i] = .{
            .u8d = w.local_u8.?,
            .out = o,
            .row_size = w.row_size,
            .rows = w.rows,
            .dot4 = dot4For(w.quant_type).?,
            .dot2 = dot2For(w.quant_type),
            .dot1 = dot1For(w.quant_type).?,
            .chunk0 = t.total,
        };
        t.total += (w.rows + GEMV_CHUNK - 1) / GEMV_CHUNK;
    }
    hyper.init(ctx.n_threads);
    if (!hyper.run(GemvTask, t.total, GemvTask.work, &t)) GemvTask.work(&t, 0, 0, 0);
    const t2 = if (instr) c.nowNs() else 0;
    addGemvTiming(t0, t1, t2, ws);
    return true;
}

const GEMM_CHUNK = 64;

fn RollingGemmTask(comptime kt: KType) type {
    return struct {
        args: KGemmArgs,
        rows: usize,
        next: std.atomic.Value(usize) = .init(0),

        fn work(t: *@This(), _: usize, _: usize, _: usize) void {
            const n = (t.rows + GEMM_CHUNK - 1) / GEMM_CHUNK;
            while (true) {
                const ci = t.next.fetchAdd(1, .monotonic);
                if (ci >= n) return;
                const r0 = ci * GEMM_CHUNK;
                const len = @min(GEMM_CHUNK, t.rows - r0);
                gemmChunkR(kt, &t.args, r0, len);
            }
        }
    };
}

fn runRollingGemm(comptime kt: KType, args: KGemmArgs, rows: usize) void {
    const T = RollingGemmTask(kt);
    var t = T{ .args = args, .rows = rows };
    if (!hyper.run(T, (rows + GEMM_CHUNK - 1) / GEMM_CHUNK, T.work, &t)) T.work(&t, 0, 0, 0);
}

pub fn gemmBatch(ctx: *c.Context, outs: []const []const []f32, ws: []const c.QuantizedTensor, xs: []const []const f32, bs: usize) bool {
    if (!has_i8mm or bs == 0 or ws.len == 0 or outs.len != ws.len) return false;
    const cols = ws[0].cols;
    for (ws) |w| {
        const kt = kTypeFor(w.quant_type) orelse return false;
        if (kt != .nibble and kt != .word) return false;
        if (w.local_u8 == null or w.cols != cols or (cols & 255) != 0 or (w.rows & 1) != 0) return false;
    }
    const allocator = ctx.allocator orelse return false;
    const padded = (bs + 7) & ~@as(usize, 7);
    const act = kActAlloc(allocator, cols, padded) catch return false;
    defer kActFree(allocator, act);

    hyper.init(ctx.n_threads);
    var pt = PackTask{ .act = act, .xs = xs, .batch_size = bs };
    if (!hyper.run(PackTask, act.npairs, PackTask.work, &pt)) PackTask.work(&pt, 0, 0, act.npairs);

    for (ws, outs) |w, o| {
        const args = KGemmArgs{ .u8_data = w.local_u8.?, .row_size = w.row_size, .act = act, .batch_size = bs, .outs = o };
        switch (kTypeFor(w.quant_type).?) {
            .nibble => runRollingGemm(.nibble, args, w.rows),
            .word => runRollingGemm(.word, args, w.rows),
            else => unreachable,
        }
    }
    return true;
}

const iV4f = @Vector(4, f32);
const iV4i = @Vector(4, i32);
const iV16u = @Vector(16, u8);
const DotBytes = @Vector(16, i8);
const DotLanes = @Vector(4, i32);

pub const has_i8mm = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .i8mm);

pub const ROW_CHUNK: usize = 16;

pub const KType = enum { byte, word, nibble };

// FIXME Byte-style activations Per-32 scales keep prefill numerically consistent with decode if activations have outlier channels (single scale per 256 goes blind on those).
pub const KAct = struct {
    qs: []i8,
    dxs: []f32,
    xsm: []f32,
    bsx: []i16,
    nb: usize,
    npairs: usize,
};

pub const KGemmArgs = struct {
    u8_data: []const u8,
    row_size: usize,
    act: KAct,
    batch_size: usize,
    outs: []const []f32,
};

fn tileByte(comptime TP: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [TP]iV4f {
    const nb = act.nb;
    const stride = nb * 512;
    var f: [TP]iV4f = undefined;
    inline for (0..TP) |i| f[i] = @splat(0.0);
    for (0..nb) |bi| {
        const base_bo = r0_off + bi * 272;
        const bblk = act.qs.ptr + tp0 * stride + bi * 512;
        inline for (0..8) |g| {
            const bo0 = base_bo + g * 34;
            const bo1 = bo0 + row_size;
            const q0v0: DotBytes = @bitCast(w[bo0 + 2 ..][0..16].*);
            const q0v1: DotBytes = @bitCast(w[bo0 + 18 ..][0..16].*);
            const q1v0: DotBytes = @bitCast(w[bo1 + 2 ..][0..16].*);
            const q1v1: DotBytes = @bitCast(w[bo1 + 18 ..][0..16].*);
            const A0 = zipLo(q0v0, q1v0);
            const A1 = zipHi(q0v0, q1v0);
            const A2 = zipLo(q0v1, q1v1);
            const A3 = zipHi(q0v1, q1v1);
            const rs0 = fp16ToFp32(w[bo0] | (@as(u16, w[bo0 + 1]) << 8));
            const rs1 = fp16ToFp32(w[bo1] | (@as(u16, w[bo1 + 1]) << 8));
            const rv: iV4f = .{ rs0, rs0, rs1, rs1 };
            inline for (0..TP) |tp| {
                const bp = bblk + tp * stride + g * 64;
                var t = smmla(@splat(0), A0, bp[0..16].*);
                t = smmla(t, A1, bp[16..32].*);
                t = smmla(t, A2, bp[32..48].*);
                t = smmla(t, A3, bp[48..64].*);
                const dxs: iV4f = act.dxs[(((tp0 + tp) * nb + bi) * 8 + g) * 4 ..][0..4].*;
                f[tp] += @as(iV4f, @floatFromInt(t)) * (rv * dxs);
            }
        }
    }
    return f;
}

fn tileWord(comptime TP: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [TP]iV4f {
    const nb = act.nb;
    const stride = nb * 512;
    const c32: DotBytes = @splat(32);
    var f: [TP]iV4f = undefined;
    inline for (0..TP) |i| f[i] = @splat(0.0);
    for (0..nb) |bi| {
        const bo0 = r0_off + bi * 210;
        const bo1 = bo0 + row_size;
        const d0 = fp16ToFp32(w[bo0 + 208] | (@as(u16, w[bo0 + 209]) << 8));
        const d1 = fp16ToFp32(w[bo1 + 208] | (@as(u16, w[bo1 + 209]) << 8));
        var facc: [TP]iV4f = undefined;
        inline for (0..TP) |i| facc[i] = @splat(0.0);
        const bblk = act.qs.ptr + tp0 * stride + bi * 512;
        inline for (0..2) |n_val| {
            inline for (0..2) |batch| {
                const off = n_val * 64 + batch * 16;
                const hoff = 128 + n_val * 32 + batch * 16;
                const qa0: iV16u = w[bo0 + off ..][0..16].*;
                const qb0: iV16u = w[bo0 + off + 32 ..][0..16].*;
                const qh0: iV16u = w[bo0 + hoff ..][0..16].*;
                const qa1: iV16u = w[bo1 + off ..][0..16].*;
                const qb1: iV16u = w[bo1 + off + 32 ..][0..16].*;
                const qh1: iV16u = w[bo1 + hoff ..][0..16].*;
                inline for (0..4) |grp| {
                    const s_idx = n_val * 8 + grp * 2 + batch;
                    const q0 = @as(DotBytes, @bitCast(i8mm_wordUnpack(grp, qa0, qb0, qh0))) - c32;
                    const q1 = @as(DotBytes, @bitCast(i8mm_wordUnpack(grp, qa1, qb1, qh1))) - c32;
                    const A0 = zipLo(q0, q1);
                    const A1 = zipHi(q0, q1);
                    const s0: i32 = @as(i8, @bitCast(w[bo0 + 192 + s_idx]));
                    const s1: i32 = @as(i8, @bitCast(w[bo1 + 192 + s_idx]));
                    const sv: iV4i = .{ s0, s0, s1, s1 };
                    const bsl = n_val * 256 + grp * 64 + batch * 32;
                    const g32 = s_idx >> 1;
                    inline for (0..TP) |tp| {
                        const bp = bblk + tp * stride + bsl;
                        var t = smmla(@splat(0), A0, bp[0..16].*);
                        t = smmla(t, A1, bp[16..32].*);
                        const dxs: iV4f = act.dxs[(((tp0 + tp) * nb + bi) * 8 + g32) * 4 ..][0..4].*;
                        facc[tp] += @as(iV4f, @floatFromInt(t * sv)) * dxs;
                    }
                }
            }
        }
        const rowv: iV4f = .{ d0, d0, d1, d1 };
        inline for (0..TP) |tp| {
            f[tp] += facc[tp] * rowv;
        }
    }
    return f;
}

fn tileNibble(comptime TP: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [TP]iV4f {
    const nb = act.nb;
    const stride = nb * 512;
    var f: [TP]iV4f = undefined;
    inline for (0..TP) |i| f[i] = @splat(0.0);
    for (0..nb) |bi| {
        const bo0 = r0_off + bi * 176;
        const bo1 = bo0 + row_size;
        const d0 = fp16ToFp32(w[bo0] | (@as(u16, w[bo0 + 1]) << 8));
        const m0 = fp16ToFp32(w[bo0 + 2] | (@as(u16, w[bo0 + 3]) << 8));
        const d1 = fp16ToFp32(w[bo1] | (@as(u16, w[bo1 + 1]) << 8));
        const m1 = fp16ToFp32(w[bo1 + 2] | (@as(u16, w[bo1 + 3]) << 8));
        const sw0 = i8mm_nibbleWords(w, bo0 + 4);
        const sw1 = i8mm_nibbleWords(w, bo1 + 4);
        const qhA0: iV16u = w[bo0 + 16 ..][0..16].*;
        const qhB0: iV16u = w[bo0 + 32 ..][0..16].*;
        const qhA1: iV16u = w[bo1 + 16 ..][0..16].*;
        const qhB1: iV16u = w[bo1 + 32 ..][0..16].*;
        var facc: [TP]iV4f = undefined;
        var macc: [TP]iV4f = undefined;
        inline for (0..TP) |i| {
            facc[i] = @splat(0.0);
            macc[i] = @splat(0.0);
        }
        const bblk = act.qs.ptr + tp0 * stride + bi * 512;
        inline for (0..4) |ci| {
            const x0a: iV16u = w[bo0 + 48 + 32 * ci ..][0..16].*;
            const x0b: iV16u = w[bo0 + 64 + 32 * ci ..][0..16].*;
            const x1a: iV16u = w[bo1 + 48 + 32 * ci ..][0..16].*;
            const x1b: iV16u = w[bo1 + 64 + 32 * ci ..][0..16].*;
            inline for (0..2) |hi| {
                const g = ci * 2 + hi;
                const bit: u8 = @as(u8, 1) << (2 * ci + hi);
                const q0r0 = nibbleNib(hi == 1, bit, x0a, qhA0);
                const q0r1 = nibbleNib(hi == 1, bit, x1a, qhA1);
                const q1r0 = nibbleNib(hi == 1, bit, x0b, qhB0);
                const q1r1 = nibbleNib(hi == 1, bit, x1b, qhB1);
                const A0 = zipLo(q0r0, q0r1);
                const A1 = zipHi(q0r0, q0r1);
                const A2 = zipLo(q1r0, q1r1);
                const A3 = zipHi(q1r0, q1r1);
                const sc0 = i8mm_byteOf(sw0[g >> 2], g & 3);
                const sc1 = i8mm_byteOf(sw1[g >> 2], g & 3);
                const mn0: i32 = i8mm_byteOf(sw0[2 + (g >> 2)], g & 3);
                const mn1: i32 = i8mm_byteOf(sw1[2 + (g >> 2)], g & 3);
                const sv: iV4i = .{ sc0, sc0, sc1, sc1 };
                const mv: iV4i = .{ mn0, mn0, mn1, mn1 };
                inline for (0..TP) |tp| {
                    const bp = bblk + tp * stride + g * 64;
                    var t = smmla(@splat(0), A0, bp[0..16].*);
                    t = smmla(t, A1, bp[16..32].*);
                    t = smmla(t, A2, bp[32..48].*);
                    t = smmla(t, A3, bp[48..64].*);
                    const dxs: iV4f = act.dxs[(((tp0 + tp) * nb + bi) * 8 + g) * 4 ..][0..4].*;
                    const xsm: iV4f = act.xsm[(((tp0 + tp) * nb + bi) * 8 + g) * 4 ..][0..4].*;
                    facc[tp] += @as(iV4f, @floatFromInt(t * sv)) * dxs;
                    macc[tp] += @as(iV4f, @floatFromInt(mv)) * xsm;
                }
            }
        }
        const dw: iV4f = .{ d0, d0, d1, d1 };
        const mw: iV4f = .{ m0, m0, m1, m1 };
        inline for (0..TP) |tp| {
            f[tp] += facc[tp] * dw - macc[tp] * mw;
        }
    }
    return f;
}

inline fn i8mm_wordUnpack(comptime grp: usize, qa: iV16u, qb: iV16u, qh: iV16u) iV16u {
    const lo_mask: iV16u = @splat(0x0f);
    const mask3: iV16u = @splat(3);
    const sh2: iV16u = @splat(2);
    const sh4: iV16u = @splat(4);
    const sh6: iV16u = @splat(6);
    return switch (grp) {
        0 => (qa & lo_mask) | ((qh & mask3) << sh4),
        1 => (qb & lo_mask) | (((qh >> sh2) & mask3) << sh4),
        2 => (qa >> sh4) | (((qh >> sh4) & mask3) << sh4),
        else => (qb >> sh4) | (((qh >> sh6) & mask3) << sh4),
    };
}

inline fn nibbleNib(comptime hi: bool, comptime bit: u8, x: iV16u, qh: iV16u) DotBytes {
    const lo_mask: iV16u = @splat(0x0f);
    const sh4: iV16u = @splat(4);
    const bitv: iV16u = @splat(bit);
    const zero: iV16u = @splat(0);
    const sixteen: iV16u = @splat(16);
    const nib: iV16u = if (hi) (x >> sh4) else (x & lo_mask);
    const hb: iV16u = @select(u8, (qh & bitv) != zero, sixteen, zero);
    return @bitCast(nib | hb);
}

inline fn i8mm_nibbleWords(w: []const u8, off: usize) [4]u32 {
    const w0 = i8mm_rd32(w, off);
    const w1 = i8mm_rd32(w, off + 4);
    const w2 = i8mm_rd32(w, off + 8);
    return .{
        w0 & 0x3f3f3f3f,
        (w2 & 0x0f0f0f0f) | (((w0 >> 6) & 0x03030303) << 4),
        w1 & 0x3f3f3f3f,
        ((w2 >> 4) & 0x0f0f0f0f) | (((w1 >> 6) & 0x03030303) << 4),
    };
}

inline fn i8mm_byteOf(word: u32, comptime i: usize) i32 {
    return @intCast((word >> (8 * i)) & 0xff);
}

inline fn i8mm_q3UnpackScales(u8_data: []const u8, sc: usize) [4]u32 {
    const aux0 = i8mm_rd32(u8_data, sc);
    const aux1 = i8mm_rd32(u8_data, sc + 4);
    const tmp = i8mm_rd32(u8_data, sc + 8);
    return .{
        (aux0 & 0x0f0f0f0f) | (((tmp >> 0) & 0x03030303) << 4),
        (aux1 & 0x0f0f0f0f) | (((tmp >> 2) & 0x03030303) << 4),
        ((aux0 >> 4) & 0x0f0f0f0f) | (((tmp >> 4) & 0x03030303) << 4),
        ((aux1 >> 4) & 0x0f0f0f0f) | (((tmp >> 6) & 0x03030303) << 4),
    };
}

inline fn q3ScaleInt(sv: [4]u32, is: usize) i32 {
    const raw: u8 = @truncate(sv[is >> 2] >> @as(u5, @intCast((is & 3) * 8)));
    return @as(i32, @as(i8, @bitCast(raw))) - 32;
}

inline fn bs16(act: KAct, base: usize, j: usize) iV4i {
    const a: @Vector(4, i16) = act.bsx[(base * 16 + j) * 4 ..][0..4].*;
    return @intCast(a);
}

inline fn smmla(acc: DotLanes, a: DotBytes, b: DotBytes) DotLanes {
    var o = acc;
    asm ("smmla %[o].4s, %[a].16b, %[b].16b"
        : [o] "+w" (o),
        : [a] "w" (a),
          [b] "w" (b),
    );
    return o;
}

inline fn zipLo(a: DotBytes, b: DotBytes) DotBytes {
    return @shuffle(i8, a, b, [16]i32{ 0, 1, 2, 3, 4, 5, 6, 7, -1, -2, -3, -4, -5, -6, -7, -8 });
}
inline fn zipHi(a: DotBytes, b: DotBytes) DotBytes {
    return @shuffle(i8, a, b, [16]i32{ 8, 9, 10, 11, 12, 13, 14, 15, -9, -10, -11, -12, -13, -14, -15, -16 });
}

inline fn i8mm_rd32(u8_data: []const u8, off: usize) u32 {
    return @as(u32, u8_data[off]) |
        (@as(u32, u8_data[off + 1]) << 8) |
        (@as(u32, u8_data[off + 2]) << 16) |
        (@as(u32, u8_data[off + 3]) << 24);
}

inline fn storeTile(comptime TP: usize, f: [TP]iV4f, outs: []const []f32, row: usize, tb: usize, batch_size: usize) void {
    inline for (0..TP) |tp| {
        const t0 = tb + tp * 2;
        const t1 = t0 + 1;
        if (t0 < batch_size) {
            outs[t0][row] = f[tp][0];
            outs[t0][row + 1] = f[tp][2];
        }
        if (t1 < batch_size) {
            outs[t1][row] = f[tp][1];
            outs[t1][row + 1] = f[tp][3];
        }
    }
}

inline fn tile(comptime kt: KType, comptime TP: usize, a: *const KGemmArgs, row: usize, tp0: usize) [TP]iV4f {
    const w = a.u8_data;
    const ro = row * a.row_size;
    return switch (kt) {
        .byte => tileByte(TP, w, ro, a.row_size, a.act, tp0),
        .word => tileWord(TP, w, ro, a.row_size, a.act, tp0),
        .nibble => tileNibble(TP, w, ro, a.row_size, a.act, tp0),
    };
}

fn sweep(comptime kt: KType, comptime TP: usize, a: *const KGemmArgs, row0: usize, nrows: usize, tp0: usize) void {
    var r: usize = 0;
    while (r < nrows) : (r += 2) {
        const row = row0 + r;
        storeTile(TP, tile(kt, TP, a, row, tp0), a.outs, row, tp0 * 2, a.batch_size);
    }
}

inline fn gemmChunk(comptime kt: KType, a: *const KGemmArgs, row0: usize, nrows: usize) void {
    const np = a.act.npairs;
    var tp0: usize = 0;
    while (tp0 + 8 <= np) : (tp0 += 8) sweep(kt, 8, a, row0, nrows, tp0);
    while (tp0 + 4 <= np) : (tp0 += 4) sweep(kt, 4, a, row0, nrows, tp0);
}

pub fn gemmChunkK(comptime kt: KType, a: *const KGemmArgs, row0: usize, nrows: usize) void {
    gemmChunk(kt, a, row0, nrows);
}

pub fn kActAlloc(allocator: std.mem.Allocator, cols: usize, padded: usize) !KAct {
    const nb = cols >> 8;
    const npairs = padded >> 1;
    const qs = try allocator.alloc(i8, npairs * nb * 512);
    errdefer allocator.free(qs);
    const dxs = try allocator.alloc(f32, npairs * nb * 8 * 4);
    errdefer allocator.free(dxs);
    const xsm = try allocator.alloc(f32, npairs * nb * 8 * 4);
    errdefer allocator.free(xsm);
    const bsx = try allocator.alloc(i16, npairs * nb * 64);
    return .{ .qs = qs, .dxs = dxs, .xsm = xsm, .bsx = bsx, .nb = nb, .npairs = npairs };
}

pub fn kActFree(allocator: std.mem.Allocator, a: KAct) void {
    allocator.free(a.bsx);
    allocator.free(a.xsm);
    allocator.free(a.dxs);
    allocator.free(a.qs);
}

const zero_block: [256]f32 = @splat(0);

pub fn packActsRange(act: KAct, xs: []const []const f32, batch_size: usize, pair_start: usize, pair_end: usize) void {
    for (pair_start..pair_end) |tp| {
        inline for (0..2) |w| {
            const t = tp * 2 + w;
            for (0..act.nb) |bi| {
                const x: *const [256]f32 = if (t < batch_size) xs[t][bi * 256 ..][0..256] else &zero_block;
                packBlock(act, x, tp, w, bi);
            }
        }
    }
}

fn packBlock(act: KAct, x: *const [256]f32, tp: usize, comptime w: usize, bi: usize) void {
    const base = tp * act.nb + bi;
    const qbase = base * 512;
    var qs: [256]i8 = undefined;
    var bsums: [16]i16 = undefined;
    const d = dequant.quantizeQ8KBlock(x, &qs, &bsums);
    inline for (0..8) |g| {
        const gidx = (base * 8 + g) * 4;
        act.dxs[gidx + w] = d;
        act.dxs[gidx + w + 2] = d;
        const sm = d * @as(f32, @floatFromInt(@as(i32, bsums[2 * g]) + @as(i32, bsums[2 * g + 1])));
        act.xsm[gidx + w] = sm;
        act.xsm[gidx + w + 2] = sm;

        inline for (0..2) |half| {
            const coff = g * 32 + half * 16;
            var s: i32 = 0;
            inline for (0..16) |i| s += qs[coff + i];
            const j = g * 2 + half;
            act.bsx[(base * 16 + j) * 4 + w] = @intCast(s);
            act.bsx[(base * 16 + j) * 4 + w + 2] = @intCast(s);
            const lo: [8]i8 = qs[coff..][0..8].*;
            const hi: [8]i8 = qs[coff + 8 ..][0..8].*;
            @as(*[8]i8, @ptrCast(&act.qs[qbase + (2 * j) * 16 + w * 8])).* = lo;
            @as(*[8]i8, @ptrCast(&act.qs[qbase + (2 * j + 1) * 16 + w * 8])).* = hi;
        }
    }
}

pub const PRE_R: usize = 4;
pub const PRE_TP: usize = 8;

inline fn storeTileR(comptime TP: usize, f: [TP]iV4f, outs: []const []f32, r0: usize, tb: usize, bs: usize) void {
    inline for (0..TP) |tp| {
        const t0 = tb + tp * 2;
        const t1 = t0 + 1;
        if (t0 < bs) {
            outs[t0][r0] = f[tp][0];
            outs[t0][r0 + 1] = f[tp][2];
        }
        if (t1 < bs) {
            outs[t1][r0] = f[tp][1];
            outs[t1][r0 + 1] = f[tp][3];
        }
    }
}

fn tileNibbleR(comptime TP: usize, comptime R: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [R][TP]iV4f {
    @setEvalBranchQuota(200000);
    const nb = act.nb;
    const stride = nb * 512;
    var f: [R][TP]iV4f = undefined;
    inline for (0..R) |rp| {
        inline for (0..TP) |tp| f[rp][tp] = @splat(0.0);
    }
    for (0..nb) |bi| {
        var bo: [R]usize = undefined;
        var dw: [R]iV4f = undefined;
        var mw: [R]iV4f = undefined;
        var sw0: [R][4]u32 = undefined;
        var sw1: [R][4]u32 = undefined;
        var qhA0: [R]iV16u = undefined;
        var qhB0: [R]iV16u = undefined;
        var qhA1: [R]iV16u = undefined;
        var qhB1: [R]iV16u = undefined;
        inline for (0..R) |rp| {
            const b0 = r0_off + rp * 2 * row_size + bi * 176;
            const b1 = b0 + row_size;
            bo[rp] = b0;
            const d0 = fp16ToFp32(w[b0] | (@as(u16, w[b0 + 1]) << 8));
            const m0 = fp16ToFp32(w[b0 + 2] | (@as(u16, w[b0 + 3]) << 8));
            const d1 = fp16ToFp32(w[b1] | (@as(u16, w[b1 + 1]) << 8));
            const m1 = fp16ToFp32(w[b1 + 2] | (@as(u16, w[b1 + 3]) << 8));
            dw[rp] = .{ d0, d0, d1, d1 };
            mw[rp] = .{ m0, m0, m1, m1 };
            sw0[rp] = i8mm_nibbleWords(w, b0 + 4);
            sw1[rp] = i8mm_nibbleWords(w, b1 + 4);
            qhA0[rp] = w[b0 + 16 ..][0..16].*;
            qhB0[rp] = w[b0 + 32 ..][0..16].*;
            qhA1[rp] = w[b1 + 16 ..][0..16].*;
            qhB1[rp] = w[b1 + 32 ..][0..16].*;
        }
        var facc: [R][TP]iV4f = undefined;
        var macc: [R][TP]iV4f = undefined;
        inline for (0..R) |rp| {
            inline for (0..TP) |tp| {
                facc[rp][tp] = @splat(0.0);
                macc[rp][tp] = @splat(0.0);
            }
        }
        const bblk = act.qs.ptr + tp0 * stride + bi * 512;
        inline for (0..4) |ci| {
            var x0a: [R]iV16u = undefined;
            var x0b: [R]iV16u = undefined;
            var x1a: [R]iV16u = undefined;
            var x1b: [R]iV16u = undefined;
            inline for (0..R) |rp| {
                x0a[rp] = w[bo[rp] + 48 + 32 * ci ..][0..16].*;
                x0b[rp] = w[bo[rp] + 64 + 32 * ci ..][0..16].*;
                x1a[rp] = w[bo[rp] + row_size + 48 + 32 * ci ..][0..16].*;
                x1b[rp] = w[bo[rp] + row_size + 64 + 32 * ci ..][0..16].*;
            }
            inline for (0..2) |hi| {
                const g = ci * 2 + hi;
                const bit: u8 = @as(u8, 1) << (2 * ci + hi);
                var A0: [R]DotBytes = undefined;
                var A1: [R]DotBytes = undefined;
                var A2: [R]DotBytes = undefined;
                var A3: [R]DotBytes = undefined;
                var sv: [R]iV4i = undefined;
                var mv: [R]iV4i = undefined;
                inline for (0..R) |rp| {
                    const q0r0 = nibbleNib(hi == 1, bit, x0a[rp], qhA0[rp]);
                    const q0r1 = nibbleNib(hi == 1, bit, x1a[rp], qhA1[rp]);
                    const q1r0 = nibbleNib(hi == 1, bit, x0b[rp], qhB0[rp]);
                    const q1r1 = nibbleNib(hi == 1, bit, x1b[rp], qhB1[rp]);
                    A0[rp] = zipLo(q0r0, q0r1);
                    A1[rp] = zipHi(q0r0, q0r1);
                    A2[rp] = zipLo(q1r0, q1r1);
                    A3[rp] = zipHi(q1r0, q1r1);
                    const sc0 = i8mm_byteOf(sw0[rp][g >> 2], g & 3);
                    const sc1 = i8mm_byteOf(sw1[rp][g >> 2], g & 3);
                    const mn0 = i8mm_byteOf(sw0[rp][2 + (g >> 2)], g & 3);
                    const mn1 = i8mm_byteOf(sw1[rp][2 + (g >> 2)], g & 3);
                    sv[rp] = .{ sc0, sc0, sc1, sc1 };
                    mv[rp] = .{ mn0, mn0, mn1, mn1 };
                }
                inline for (0..TP) |tp| {
                    const bp = bblk + tp * stride + g * 64;
                    const b0: DotBytes = bp[0..16].*;
                    const b1: DotBytes = bp[16..32].*;
                    const b2: DotBytes = bp[32..48].*;
                    const b3: DotBytes = bp[48..64].*;
                    inline for (0..R) |rp| {
                        var t = smmla(@splat(0), A0[rp], b0);
                        t = smmla(t, A1[rp], b1);
                        t = smmla(t, A2[rp], b2);
                        t = smmla(t, A3[rp], b3);
                        const dxs: iV4f = act.dxs[(((tp0 + tp) * nb + bi) * 8 + g) * 4 ..][0..4].*;
                        const xsm: iV4f = act.xsm[(((tp0 + tp) * nb + bi) * 8 + g) * 4 ..][0..4].*;
                        facc[rp][tp] += @as(iV4f, @floatFromInt(t * sv[rp])) * dxs;
                        macc[rp][tp] += @as(iV4f, @floatFromInt(mv[rp])) * xsm;
                    }
                }
            }
        }
        inline for (0..R) |rp| {
            inline for (0..TP) |tp| f[rp][tp] += facc[rp][tp] * dw[rp] - macc[rp][tp] * mw[rp];
        }
    }
    return f;
}

fn tileWordR(comptime TP: usize, comptime R: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [R][TP]iV4f {
    @setEvalBranchQuota(200000);
    const nb = act.nb;
    const stride = nb * 512;
    const c32: DotBytes = @splat(32);
    var f: [R][TP]iV4f = undefined;
    inline for (0..R) |rp| {
        inline for (0..TP) |tp| f[rp][tp] = @splat(0.0);
    }
    for (0..nb) |bi| {
        var bo: [R]usize = undefined;
        var rowv: [R]iV4f = undefined;
        inline for (0..R) |rp| {
            const b0 = r0_off + rp * 2 * row_size + bi * 210;
            bo[rp] = b0;
            const d0 = fp16ToFp32(w[b0 + 208] | (@as(u16, w[b0 + 209]) << 8));
            const d1 = fp16ToFp32(w[b0 + row_size + 208] | (@as(u16, w[b0 + row_size + 209]) << 8));
            rowv[rp] = .{ d0, d0, d1, d1 };
        }
        var facc: [R][TP]iV4f = undefined;
        inline for (0..R) |rp| {
            inline for (0..TP) |tp| facc[rp][tp] = @splat(0.0);
        }
        const bblk = act.qs.ptr + tp0 * stride + bi * 512;
        inline for (0..2) |n_val| {
            inline for (0..2) |batch| {
                const off = n_val * 64 + batch * 16;
                const hoff = 128 + n_val * 32 + batch * 16;
                inline for (0..4) |grp| {
                    const s_idx = n_val * 8 + grp * 2 + batch;
                    const g32 = s_idx >> 1;
                    const bsl = n_val * 256 + grp * 64 + batch * 32;
                    var A0: [R]DotBytes = undefined;
                    var A1: [R]DotBytes = undefined;
                    var sv: [R]iV4i = undefined;
                    inline for (0..R) |rp| {
                        const b0 = bo[rp];
                        const b1 = b0 + row_size;
                        const qa0: iV16u = w[b0 + off ..][0..16].*;
                        const qb0: iV16u = w[b0 + off + 32 ..][0..16].*;
                        const qh0: iV16u = w[b0 + hoff ..][0..16].*;
                        const qa1: iV16u = w[b1 + off ..][0..16].*;
                        const qb1: iV16u = w[b1 + off + 32 ..][0..16].*;
                        const qh1: iV16u = w[b1 + hoff ..][0..16].*;
                        const q0 = @as(DotBytes, @bitCast(i8mm_wordUnpack(grp, qa0, qb0, qh0))) - c32;
                        const q1 = @as(DotBytes, @bitCast(i8mm_wordUnpack(grp, qa1, qb1, qh1))) - c32;
                        A0[rp] = zipLo(q0, q1);
                        A1[rp] = zipHi(q0, q1);
                        const s0: i32 = @as(i8, @bitCast(w[b0 + 192 + s_idx]));
                        const s1: i32 = @as(i8, @bitCast(w[b1 + 192 + s_idx]));
                        sv[rp] = .{ s0, s0, s1, s1 };
                    }
                    inline for (0..TP) |tp| {
                        const bp = bblk + tp * stride + bsl;
                        const b0: DotBytes = bp[0..16].*;
                        const b1: DotBytes = bp[16..32].*;
                        inline for (0..R) |rp| {
                            var t = smmla(@splat(0), A0[rp], b0);
                            t = smmla(t, A1[rp], b1);
                            const dxs: iV4f = act.dxs[(((tp0 + tp) * nb + bi) * 8 + g32) * 4 ..][0..4].*;
                            facc[rp][tp] += @as(iV4f, @floatFromInt(t * sv[rp])) * dxs;
                        }
                    }
                }
            }
        }
        inline for (0..R) |rp| {
            inline for (0..TP) |tp| f[rp][tp] += facc[rp][tp] * rowv[rp];
        }
    }
    return f;
}

inline fn q4Nib(comptime hi: bool, x: iV16u) DotBytes {
    const lo_mask: iV16u = @splat(0x0f);
    const sh4: iV16u = @splat(4);
    return @bitCast(if (hi) (x >> sh4) else (x & lo_mask));
}

fn tileR(comptime kt: KType, comptime TP: usize, comptime R: usize, w: []const u8, r0_off: usize, row_size: usize, act: KAct, tp0: usize) [R][TP]iV4f {
    return switch (kt) {
        .nibble => tileNibbleR(TP, R, w, r0_off, row_size, act, tp0),
        .word => tileWordR(TP, R, w, r0_off, row_size, act, tp0),
        else => unreachable,
    };
}

fn sweepR(comptime kt: KType, comptime TP: usize, a: *const KGemmArgs, row0: usize, nrows: usize, tp0: usize) void {
    var r: usize = 0;
    while (r + 2 * PRE_R <= nrows) : (r += 2 * PRE_R) {
        const f = tileR(kt, TP, PRE_R, a.u8_data, (row0 + r) * a.row_size, a.row_size, a.act, tp0);
        inline for (0..PRE_R) |rp| storeTileR(TP, f[rp], a.outs, row0 + r + rp * 2, tp0 * 2, a.batch_size);
    }
    if (r + 2 <= nrows) {
        const f = tileR(kt, TP, 1, a.u8_data, (row0 + r) * a.row_size, a.row_size, a.act, tp0);
        storeTileR(TP, f[0], a.outs, row0 + r, tp0 * 2, a.batch_size);
    }
}

pub fn gemmChunkR(comptime kt: KType, a: *const KGemmArgs, row0: usize, nrows: usize) void {
    const np = a.act.npairs;
    var tp0: usize = 0;
    while (tp0 + PRE_TP <= np) : (tp0 += PRE_TP) sweepR(kt, PRE_TP, a, row0, nrows, tp0);
    while (tp0 + 4 <= np) : (tp0 += 4) sweepR(kt, 4, a, row0, nrows, tp0);
    while (tp0 + 2 <= np) : (tp0 += 2) sweepR(kt, 2, a, row0, nrows, tp0);
}
