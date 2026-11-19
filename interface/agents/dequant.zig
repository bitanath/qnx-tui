const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");

pub const cache_elem: usize = 2;

const minAt = c.minAt;
const scaleAt = c.scaleAt;




const twoConst: @Vector(16, u8) = @splat(3);
const zeroConst: @Vector(16, i32) = @splat(0);
const fourConst: @Vector(16, i32) = @splat(4);

pub fn deqRowQ4_K(_: *c.Context, u8_data: []const u8, off: usize, dst: []f32, dst_off: usize, cols: usize, _: []const i8) void {
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    for (0..nb) |i| {
        const bo = off + i * 144;
        const d: f32 = @floatCast(fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8)));
        const dmin: f32 = @floatCast(fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8)));
        const sc_off = bo + 4;
        const qs_off = bo + 16;
        const y = dst_off + i * 256;
        var is: usize = 0;
        var j: usize = 0;
        while (j < 256) : (j += 64) {
            const d1: f32 = d * scaleAt(u8_data[sc_off..], is);
            const m1: f32 = dmin * minAt(u8_data[sc_off..], is);
            const d2: f32 = d * scaleAt(u8_data[sc_off..], is + 1);
            const m2: f32 = dmin * minAt(u8_data[sc_off..], is + 1);
            is += 2;
            const s1v: @Vector(16, f32) = @splat(d1);
            const m1v: @Vector(16, f32) = @splat(m1);
            const s2v: @Vector(16, f32) = @splat(d2);
            const m2v: @Vector(16, f32) = @splat(m2);
            const qbase = qs_off + (j >> 1);
            inline for (0..2) |half| {
                const v: @Vector(16, u8) = u8_data[qbase + half * 16 ..][0..16].*;
                const lo: @Vector(16, f32) = @floatFromInt(@as(@Vector(16, i32), @intCast(v & lo_mask)));
                const hi: @Vector(16, f32) = @floatFromInt(@as(@Vector(16, i32), @intCast(v >> shift4)));
                @as(*[16]f32, @ptrCast(&dst[y + j + half * 16])).* = lo * s1v - m1v;
                @as(*[16]f32, @ptrCast(&dst[y + j + 32 + half * 16])).* = hi * s2v - m2v;
            }
        }
    }
}

pub fn deqRowQ5_K(_: *c.Context, u8_data: []const u8, off: usize, dst: []f32, dst_off: usize, cols: usize, _: []const i8) void {
    const nb = cols >> 8;
    for (0..nb) |i| {
        const bo = off + i * 176;
        const d: f32 = @floatCast(fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8)));
        const dmin: f32 = @floatCast(fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8)));
        const sc_off = bo + 4;
        const qh_off = bo + 16;
        const ql_off = bo + 48;
        const y_base = dst_off + i * 256;
        var is: usize = 0;
        var bit1: u32 = 1;
        var bit2: u32 = 2;
        var ql_idx: usize = 0;

        const lo_mask: @Vector(16, u8) = @splat(0x0f);
        const shift4: @Vector(16, u8) = @splat(4);
        const vec16: @Vector(16, u8) = @splat(16);

        var j: usize = 0;
        while (j < 256) : (j += 64) {
            var sc: usize = undefined;
            var m_val: usize = undefined;
            if (is < 4) {
                sc = u8_data[sc_off + is] & 63;
                m_val = u8_data[sc_off + is + 4] & 63;
            } else {
                sc = (u8_data[sc_off + is + 4] & 0x0f) | ((u8_data[sc_off + is - 4] >> 6) << 4);
                m_val = (u8_data[sc_off + is + 4] >> 4) | ((u8_data[sc_off + is] >> 6) << 4);
            }
            const d1: f32 = d * @as(f32, @floatFromInt(sc));
            const m1: f32 = dmin * @as(f32, @floatFromInt(m_val));
            is += 1;

            if (is < 4) {
                sc = u8_data[sc_off + is] & 63;
                m_val = u8_data[sc_off + is + 4] & 63;
            } else {
                sc = (u8_data[sc_off + is + 4] & 0x0f) | ((u8_data[sc_off + is - 4] >> 6) << 4);
                m_val = (u8_data[sc_off + is + 4] >> 4) | ((u8_data[sc_off + is] >> 6) << 4);
            }
            const d2: f32 = d * @as(f32, @floatFromInt(sc));
            const m2: f32 = dmin * @as(f32, @floatFromInt(m_val));
            is += 1;

            const d1v: @Vector(4, f32) = @splat(d1);
            const m1v: @Vector(4, f32) = @splat(m1);
            const d2v: @Vector(4, f32) = @splat(d2);
            const m2v: @Vector(4, f32) = @splat(m2);

            const bit1_u8: u8 = @intCast(bit1);
            const bit2_u8: u8 = @intCast(bit2);
            const bit1v: @Vector(16, u8) = @splat(bit1_u8);
            const bit2v: @Vector(16, u8) = @splat(bit2_u8);
            const zero8: @Vector(16, u8) = @splat(0);

            const qh0: @Vector(16, u8) = u8_data[qh_off..][0..16].*;
            const qh1: @Vector(16, u8) = u8_data[qh_off + 16 ..][0..16].*;

            inline for (0..2) |half| {
                const byte_off = half * 16;
                const qh = if (half == 0) qh0 else qh1;
                const ql: @Vector(16, u8) = u8_data[ql_off + ql_idx + byte_off ..][0..16].*;
                const ql_lo: @Vector(16, u8) = ql & lo_mask;
                const ql_hi: @Vector(16, u8) = ql >> shift4;

                const add1: @Vector(16, u8) = @select(u8, qh & bit1v != zero8, vec16, zero8);
                const add2: @Vector(16, u8) = @select(u8, qh & bit2v != zero8, vec16, zero8);

                const qv1: @Vector(16, u8) = ql_lo | add1;
                const qv2: @Vector(16, u8) = ql_hi | add2;

                inline for (0..4) |g| {
                    const gbase = g * 4;
                    const idx: @Vector(4, i32) = .{
                        @as(i32, @intCast(gbase)),     @as(i32, @intCast(gbase + 1)),
                        @as(i32, @intCast(gbase + 2)), @as(i32, @intCast(gbase + 3)),
                    };

                    const c1: @Vector(4, u8) = @shuffle(u8, qv1, undefined, idx);
                    const f1: @Vector(4, f32) = .{
                        @floatFromInt(c1[0]), @floatFromInt(c1[1]),
                        @floatFromInt(c1[2]), @floatFromInt(c1[3]),
                    };
                    const r1: @Vector(4, f32) = f1 * d1v - m1v;
                    const o1 = y_base + j + byte_off + gbase;
                    @as(*[4]f32, @ptrCast(&dst[o1])).* = r1;

                    const c2: @Vector(4, u8) = @shuffle(u8, qv2, undefined, idx);
                    const f2: @Vector(4, f32) = .{
                        @floatFromInt(c2[0]), @floatFromInt(c2[1]),
                        @floatFromInt(c2[2]), @floatFromInt(c2[3]),
                    };
                    const r2: @Vector(4, f32) = f2 * d2v - m2v;
                    const o2 = y_base + j + 32 + byte_off + gbase;
                    @as(*[4]f32, @ptrCast(&dst[o2])).* = r2;
                }
            }

            ql_idx += 32;
            bit1 <<= 2;
            bit2 <<= 2;
        }
    }
}

pub fn deqRowQ6_K(_: *c.Context, u8_data: []const u8, off: usize, dst: []f32, dst_off: usize, cols: usize, i8_data: []const i8) void {
    const nb = cols >> 8;
    for (0..nb) |i| {
        const bo = off + i * 210;
        const ql_off = bo;
        const qh_off = bo + 128;
        const sc_off = bo + 192;
        const d_off = bo + 208;
        const d: f32 = @floatCast(fp16ToFp32(u8_data[d_off] | (@as(u16, u8_data[d_off + 1]) << 8)));
        const y_base = dst_off + i * 256;

        const lo_mask: @Vector(16, u8) = @splat(0x0f);
        const shift4: @Vector(16, u8) = @splat(4);
        const qh_mask: @Vector(16, u8) = @splat(0x03);

        for (0..2) |n_val| {
            const n: usize = n_val * 128;
            const ql_base = ql_off + (n >> 1);
            const qh_base = qh_off + (n >> 2);
            const sc_base = sc_off + (n >> 7) * 8;

            inline for (0..2) |batch| {
                const l_off = batch * 16;

                const ql_v: @Vector(16, u8) = u8_data[ql_base + l_off ..][0..16].*;
                const ql2_v: @Vector(16, u8) = u8_data[ql_base + 32 + l_off ..][0..16].*;
                const qh_v: @Vector(16, u8) = u8_data[qh_base + l_off ..][0..16].*;

                const lo: @Vector(16, u8) = ql_v & lo_mask;
                const hi: @Vector(16, u8) = ql_v >> shift4;
                const lo2: @Vector(16, u8) = ql2_v & lo_mask;
                const hi2: @Vector(16, u8) = ql2_v >> shift4;

                const qh0: @Vector(16, u8) = qh_v & qh_mask;
                const qh1: @Vector(16, u8) = (qh_v >> @splat(@as(u8, 2))) & qh_mask;
                const qh2: @Vector(16, u8) = (qh_v >> @splat(@as(u8, 4))) & qh_mask;
                const qh3: @Vector(16, u8) = (qh_v >> @splat(@as(u8, 6))) & qh_mask;

                const q1_raw: @Vector(16, u8) = lo | (qh0 << shift4);
                const q2_raw: @Vector(16, u8) = lo2 | (qh1 << shift4);
                const q3_raw: @Vector(16, u8) = hi | (qh2 << shift4);
                const q4_raw: @Vector(16, u8) = hi2 | (qh3 << shift4);

                const s1: f32 = @floatCast(@as(f32, i8_data[sc_base + batch + 0]));
                const s2: f32 = @floatCast(@as(f32, i8_data[sc_base + batch + 2]));
                const s3: f32 = @floatCast(@as(f32, i8_data[sc_base + batch + 4]));
                const s4: f32 = @floatCast(@as(f32, i8_data[sc_base + batch + 6]));
                const d_s1: f32 = d * s1;
                const d_s2: f32 = d * s2;
                const d_s3: f32 = d * s3;
                const d_s4: f32 = d * s4;

                const s1v: @Vector(4, f32) = @splat(d_s1);
                const s2v: @Vector(4, f32) = @splat(d_s2);
                const s3v: @Vector(4, f32) = @splat(d_s3);
                const s4v: @Vector(4, f32) = @splat(d_s4);

                inline for (0..4) |g| {
                    const gbase = g * 4;
                    const idx: @Vector(4, i32) = .{
                        @as(i32, @intCast(gbase)),     @as(i32, @intCast(gbase + 1)),
                        @as(i32, @intCast(gbase + 2)), @as(i32, @intCast(gbase + 3)),
                    };

                    const c1: @Vector(4, u8) = @shuffle(u8, q1_raw, undefined, idx);
                    const f1: @Vector(4, f32) = .{
                        @floatFromInt(@as(i32, @intCast(c1[0])) - 32),
                        @floatFromInt(@as(i32, @intCast(c1[1])) - 32),
                        @floatFromInt(@as(i32, @intCast(c1[2])) - 32),
                        @floatFromInt(@as(i32, @intCast(c1[3])) - 32),
                    };
                    const r1: @Vector(4, f32) = f1 * s1v;
                    const o1 = y_base + n + l_off + gbase;
                    @as(*[4]f32, @ptrCast(&dst[o1])).* = r1;

                    const c2: @Vector(4, u8) = @shuffle(u8, q2_raw, undefined, idx);
                    const f2: @Vector(4, f32) = .{
                        @floatFromInt(@as(i32, @intCast(c2[0])) - 32),
                        @floatFromInt(@as(i32, @intCast(c2[1])) - 32),
                        @floatFromInt(@as(i32, @intCast(c2[2])) - 32),
                        @floatFromInt(@as(i32, @intCast(c2[3])) - 32),
                    };
                    const r2: @Vector(4, f32) = f2 * s2v;
                    const o2 = y_base + n + l_off + gbase + 32;
                    @as(*[4]f32, @ptrCast(&dst[o2])).* = r2;

                    const c3: @Vector(4, u8) = @shuffle(u8, q3_raw, undefined, idx);
                    const f3: @Vector(4, f32) = .{
                        @floatFromInt(@as(i32, @intCast(c3[0])) - 32),
                        @floatFromInt(@as(i32, @intCast(c3[1])) - 32),
                        @floatFromInt(@as(i32, @intCast(c3[2])) - 32),
                        @floatFromInt(@as(i32, @intCast(c3[3])) - 32),
                    };
                    const r3: @Vector(4, f32) = f3 * s3v;
                    const o3 = y_base + n + l_off + gbase + 64;
                    @as(*[4]f32, @ptrCast(&dst[o3])).* = r3;

                    const c4: @Vector(4, u8) = @shuffle(u8, q4_raw, undefined, idx);
                    const f4: @Vector(4, f32) = .{
                        @floatFromInt(@as(i32, @intCast(c4[0])) - 32),
                        @floatFromInt(@as(i32, @intCast(c4[1])) - 32),
                        @floatFromInt(@as(i32, @intCast(c4[2])) - 32),
                        @floatFromInt(@as(i32, @intCast(c4[3])) - 32),
                    };
                    const r4: @Vector(4, f32) = f4 * s4v;
                    const o4 = y_base + n + l_off + gbase + 96;
                    @as(*[4]f32, @ptrCast(&dst[o4])).* = r4;
                }
            }
        }
    }
}

pub fn getDeqRowFunc(t: c.GGML_TYPE) ?c.DeqRowFunc {
    return switch (t) {
        .Q4_K => deqRowQ4_K,
        .Q5_K => deqRowQ5_K,
        .Q6_K => deqRowQ6_K,
        else => null,
    };
}

//MARK: - End dequantize Row-wise functions

pub fn fp32ToFp16(f: f32) u16 {
    const bits: u32 = @bitCast(f);
    const sign: u16 = @truncate((bits >> 16) & 0x8000);
    const exp: i32 = @as(i32, @intCast((bits >> 23) & 0xff)) - 127 + 15;
    var mant: u16 = @truncate((bits >> 13) & 0x3ff);
    if (exp <= 0) {
        if (exp < -10) {
            return sign;
        }
        mant = (mant | 0x400) >> @as(u4, @intCast(1 - exp));
        return sign | mant;
    } else if (exp >= 31) {
        return sign | 0x7c00;
    }
    return sign | (@as(u16, @intCast(exp)) << 10) | mant;
}

pub fn f32ToF16Cache(x: []const f32, x_off: usize, dst: []u8, dst_off: usize, n: usize) void {
    var i: usize = 0;
    
        const n8 = n & ~@as(usize, 7);
        while (i < n8) : (i += 8) {
            const v: @Vector(8, f32) = x[x_off + i ..][0..8].*;
            const h: @Vector(8, f16) = @floatCast(v);
            const bytes: [16]u8 = @bitCast(h);
            @memcpy(dst[dst_off + i * 2 ..][0..16], &bytes);
        }
    
    while (i < n) : (i += 1) {
        const h: f16 = @floatCast(x[x_off + i]);
        std.mem.writeInt(u16, dst[dst_off + i * 2 ..][0..2], @bitCast(h), .little);
    }
}

pub fn dotF16Cache(a: []const u8, a_off: usize, b: []const u8, b_off: usize, count: usize) f32 {
    var sum: f32 = 0.0;
    var i: usize = 0;
    
        var acc: @Vector(8, f32) = @splat(0.0);
        const n8 = count & ~@as(usize, 7);
        while (i < n8) : (i += 8) {
            const av: @Vector(8, f16) = @bitCast(a[a_off + i * 2 ..][0..16].*);
            const bv: @Vector(8, f16) = @bitCast(b[b_off + i * 2 ..][0..16].*);
            acc += @as(@Vector(8, f32), @floatCast(av)) * @as(@Vector(8, f32), @floatCast(bv));
        }
        sum = @reduce(.Add, acc);
    
    while (i < count) : (i += 1) {
        const av: f16 = @bitCast(std.mem.readInt(u16, a[a_off + i * 2 ..][0..2], .little));
        const bv: f16 = @bitCast(std.mem.readInt(u16, b[b_off + i * 2 ..][0..2], .little));
        sum += @as(f32, @floatCast(av)) * @as(f32, @floatCast(bv));
    }
    return sum;
}

pub fn accumF16Cache(out: []f32, out_off: usize, cache: []const u8, cache_off: usize, weight: f32, count: usize) void {
    var i: usize = 0;
    
        const wv: @Vector(8, f32) = @splat(weight);
        const n8 = count & ~@as(usize, 7);
        while (i < n8) : (i += 8) {
            const hv: @Vector(8, f16) = @bitCast(cache[cache_off + i * 2 ..][0..16].*);
            const fv: @Vector(8, f32) = @floatCast(hv);
            const ov: @Vector(8, f32) = out[out_off + i ..][0..8].*;
            out[out_off + i ..][0..8].* = ov + fv * wv;
        }
    
    while (i < count) : (i += 1) {
        const v: f16 = @bitCast(std.mem.readInt(u16, cache[cache_off + i * 2 ..][0..2], .little));
        out[out_off + i] += weight * @as(f32, @floatCast(v));
    }
}

pub fn accumQ8_0Cache(out: []f32, out_off: usize, cache: []const u8, cache_i8: []const i8, cache_off: usize, weight: f32, count: usize) void {
    if (weight > -1e-8 and weight < 1e-8) return;
    const nb = count >> 5;
    var bo = cache_off;
    var ob = out_off;
    const w_f32: f32 = weight;
    for (0..nb) |_| {
        const d: f32 = @floatCast(fp16ToFp32(cache[bo] | (@as(u16, cache[bo + 1]) << 8)));
        const scale: f32 = d * w_f32;
        const q_off = bo + 2;
        const sv: @Vector(8, f32) = @splat(scale);
        inline for (0..4) |batch| {
            const base = batch * 8;
            const i8_chunk: @Vector(8, i8) = cache_i8[q_off + base ..][0..8].*;
            const f_chunk: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(i8_chunk)));
            const o_v: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&out[ob + base])).*;
            const r: @Vector(8, f32) = o_v + f_chunk * sv;
            @as(*[8]f32, @ptrCast(&out[ob + base])).* = r;
        }
        bo += c.Q8_0_BLOCK_SIZE;
        ob += 32;
    }
}

pub fn dotQ8_0_Q8_0Cache(a_q8: []const u8, a_i8: []const i8, a_off: usize, b_q8: []const u8, b_i8: []const i8, b_off: usize, count: usize) f32 {
    const nb = count >> 5;
    var sum: f32 = 0.0;
    var ao = a_off;
    var bo = b_off;
    for (0..nb) |_| {
        const da: f32 = fp16ToFp32(a_q8[ao] | (@as(u16, a_q8[ao + 1]) << 8));
        const db: f32 = fp16ToFp32(b_q8[bo] | (@as(u16, b_q8[bo + 1]) << 8));
        const qa = ao + 2;
        const qb = bo + 2;
        var isum: i32 = 0;
        inline for (0..8) |batch| {
            const base = batch * 4;
            const av: @Vector(4, i8) = a_i8[qa + base ..][0..4].*;
            const bv: @Vector(4, i8) = b_i8[qb + base ..][0..4].*;
            isum += @as(i32, av[0]) * @as(i32, bv[0]);
            isum += @as(i32, av[1]) * @as(i32, bv[1]);
            isum += @as(i32, av[2]) * @as(i32, bv[2]);
            isum += @as(i32, av[3]) * @as(i32, bv[3]);
        }
        sum += (da * db) * @as(f32, @floatFromInt(isum));
        ao += c.Q8_0_BLOCK_SIZE;
        bo += c.Q8_0_BLOCK_SIZE;
    }
    return sum;
}

// NOTE Nearest-integer rounding identical to ggml's nearest_int (round-half-to-even via the float
//      magic-number trick), so Q8_K activation quants match llama.cpp bit for bit.
pub inline fn nearestIntQ8(f: f32) i32 {
    const val: f32 = f + 12582912.0;
    const bits: u32 = @bitCast(val);
    return @as(i32, @intCast(bits & 0x007fffff)) - 0x00400000;
}

// NOTE Q8_K activation quantization (llama.cpp/ggml): one f32 scale per 256 values, per-16 int16
//      sums. Returns the block scale d; the caller stores qs/bsums in its own layout.
pub fn quantizeQ8KBlock(x: *const [256]f32, qs: *[256]i8, bsums: *[16]i16) f32 {
    var max_v: f32 = 0.0;
    var amax: f32 = 0.0;
    for (0..256) |j| {
        const ax = @abs(x[j]);
        if (ax > amax) {
            amax = ax;
            max_v = x[j];
        }
    }
    if (amax == 0.0) {
        @memset(qs[0..], 0);
        @memset(bsums[0..], 0);
        return 0.0;
    }
    const iscale: f32 = -127.0 / max_v;
    for (0..256) |j| {
        const v = nearestIntQ8(iscale * x[j]);
        qs[j] = @intCast(if (v > 127) @as(i32, 127) else v);
    }
    for (0..16) |j| {
        var s: i32 = 0;
        inline for (0..16) |ii| s += qs[j * 16 + ii];
        bsums[j] = @intCast(s);
    }
    return 1.0 / iscale;
}

pub fn quantizeToQ8_0Cache(x: []const f32, x_off: usize, q8_u8: []u8, q8_i8: []i8, q8_off: usize, n: usize) void {
    const nb = n >> 5;
    for (0..nb) |b| {
        const base = x_off + b * 32;
        var max_v: @Vector(8, f32) = @splat(0.0);
        inline for (0..4) |batch| {
            const vals: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[base + batch * 8])).*;
            max_v = @select(f32, @abs(vals) > max_v, @abs(vals), max_v);
        }
        const max_val: f32 = @reduce(.Max, max_v);
        const d: f32 = if (max_val == 0.0) 0.0 else max_val / 127.0;
        const inv_d: f32 = if (d == 0.0) 0.0 else 1.0 / d;
        const block_off = q8_off + b * 34;
        const d_fp16 = fp32ToFp16(d);
        q8_u8[block_off] = @truncate(d_fp16);
        q8_u8[block_off + 1] = @as(u8, @intCast(d_fp16 >> 8));
        inline for (0..4) |batch| {
            const q_base = batch * 8;
            const vals: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[base + q_base])).*;
            const scaled: @Vector(8, f32) = vals * @as(@Vector(8, f32), @splat(inv_d));
            const r0: f32 = scaled[0];
            const r1: f32 = scaled[1];
            const r2: f32 = scaled[2];
            const r3: f32 = scaled[3];
            const r4: f32 = scaled[4];
            const r5: f32 = scaled[5];
            const r6: f32 = scaled[6];
            const r7: f32 = scaled[7];
            const v0: i8 = @intFromFloat(if (r0 > 0) r0 + 0.5 else r0 - 0.5);
            const v1: i8 = @intFromFloat(if (r1 > 0) r1 + 0.5 else r1 - 0.5);
            const v2: i8 = @intFromFloat(if (r2 > 0) r2 + 0.5 else r2 - 0.5);
            const v3: i8 = @intFromFloat(if (r3 > 0) r3 + 0.5 else r3 - 0.5);
            const v4: i8 = @intFromFloat(if (r4 > 0) r4 + 0.5 else r4 - 0.5);
            const v5: i8 = @intFromFloat(if (r5 > 0) r5 + 0.5 else r5 - 0.5);
            const v6: i8 = @intFromFloat(if (r6 > 0) r6 + 0.5 else r6 - 0.5);
            const v7: i8 = @intFromFloat(if (r7 > 0) r7 + 0.5 else r7 - 0.5);
            const c0: i8 = @intCast(@max(-128, @min(127, @as(i32, v0))));
            const c1: i8 = @intCast(@max(-128, @min(127, @as(i32, v1))));
            const c2: i8 = @intCast(@max(-128, @min(127, @as(i32, v2))));
            const c3: i8 = @intCast(@max(-128, @min(127, @as(i32, v3))));
            const c4: i8 = @intCast(@max(-128, @min(127, @as(i32, v4))));
            const c5: i8 = @intCast(@max(-128, @min(127, @as(i32, v5))));
            const c6: i8 = @intCast(@max(-128, @min(127, @as(i32, v6))));
            const c7: i8 = @intCast(@max(-128, @min(127, @as(i32, v7))));
            q8_u8[block_off + 2 + q_base + 0] = @bitCast(c0);
            q8_i8[block_off + 2 + q_base + 0] = c0;
            q8_u8[block_off + 2 + q_base + 1] = @bitCast(c1);
            q8_i8[block_off + 2 + q_base + 1] = c1;
            q8_u8[block_off + 2 + q_base + 2] = @bitCast(c2);
            q8_i8[block_off + 2 + q_base + 2] = c2;
            q8_u8[block_off + 2 + q_base + 3] = @bitCast(c3);
            q8_i8[block_off + 2 + q_base + 3] = c3;
            q8_u8[block_off + 2 + q_base + 4] = @bitCast(c4);
            q8_i8[block_off + 2 + q_base + 4] = c4;
            q8_u8[block_off + 2 + q_base + 5] = @bitCast(c5);
            q8_i8[block_off + 2 + q_base + 5] = c5;
            q8_u8[block_off + 2 + q_base + 6] = @bitCast(c6);
            q8_i8[block_off + 2 + q_base + 6] = c6;
            q8_u8[block_off + 2 + q_base + 7] = @bitCast(c7);
            q8_i8[block_off + 2 + q_base + 7] = c7;
        }
    }
}

//MARK: - Scalar dequantize functions used as fallback, might be fused into deqRow later or maybe not. These are scalar not SIMD, so maybe also optimize?

pub fn dequantizeF16(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..count) |i| {
        dst[dst_offset + i] = fp16ToFp32(src[i * 2] | (@as(u16, src[i * 2 + 1]) << 8));
    }
}

pub fn dequantizeBF16(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..count) |i| {
        dst[dst_offset + i] = bf16ToFp32(src[i * 2] | (@as(u16, src[i * 2 + 1]) << 8));
    }
}

pub fn dequantizeF32(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    for (0..count) |i| {
        dst[dst_offset + i] = @as(f32, @bitCast(std.mem.readInt(u32, ctx.gguf_uint8.?[src_offset + i * 4 ..][0..4], .little)));
    }
}

pub fn dequantizeQ4_0(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 5;
    const block_size = 2 + c.QK4_0 / 2;
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..nb) |i| {
        const bo = i * block_size;
        const d = fp16ToFp32(src[bo] | (@as(u16, src[bo + 1]) << 8));
        for (0..c.QK4_0 / 2) |j| {
            const qs_byte = src[bo + 2 + j];
            const x0 = @as(f32, @floatFromInt(@as(i8, @intCast(qs_byte & 0x0f)) - 8));
            const x1 = @as(f32, @floatFromInt(@as(i8, @intCast(qs_byte >> 4)) - 8));
            dst[dst_offset + i * c.QK4_0 + j] = x0 * d;
            dst[dst_offset + i * c.QK4_0 + j + c.QK4_0 / 2] = x1 * d;
        }
    }
}

pub fn dequantizeQ4_1(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 5;
    const block_size = 2 + 2 + c.QK4_1 / 2;
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..nb) |i| {
        const bo = i * block_size;
        const d = fp16ToFp32(src[bo] | (@as(u16, src[bo + 1]) << 8));
        const m = fp16ToFp32(src[bo + 2] | (@as(u16, src[bo + 3]) << 8));
        for (0..c.QK4_1 / 2) |j| {
            const qs_byte = src[bo + 4 + j];
            const x0 = @as(f32, @floatFromInt(qs_byte & 0x0f));
            const x1 = @as(f32, @floatFromInt(qs_byte >> 4));
            dst[dst_offset + i * c.QK4_1 + j] = x0 * d + m;
            dst[dst_offset + i * c.QK4_1 + j + c.QK4_1 / 2] = x1 * d + m;
        }
    }
}



pub fn dequantizeQ8_0(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 5;
    const block_size = 2 + c.QK8_0;
    const src = ctx.gguf_uint8.?[src_offset..];
    const src_i8: []const i8 = @ptrCast(src);
    for (0..nb) |i| {
        const bo = i * block_size;
        const d = fp16ToFp32(src[bo] | (@as(u16, src[bo + 1]) << 8));
        for (0..c.QK8_0) |j| {
            dst[dst_offset + i * c.QK8_0 + j] = @as(f32, @floatFromInt(src_i8[bo + 2 + j])) * d;
        }
    }
}




pub fn dequantizeQ4_K(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 8;
    const block_size = 2 + 2 + 12 + c.QK_K / 2;
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..nb) |i| {
        const bo = i * block_size;
        const d: f32 = fp16ToFp32(src[bo] | (@as(u16, src[bo + 1]) << 8));
        const dmin: f32 = fp16ToFp32(src[bo + 2] | (@as(u16, src[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qs_off = bo + 16;
        const y = dst_offset + i * c.QK_K;
        var is_idx: usize = 0;
        var j: usize = 0;
        while (j < c.QK_K) : (j += 64) {
            const sc0 = if (is_idx < 4) src[sc_off + is_idx] & 63 else (src[sc_off + is_idx + 4] & 0x0f) | ((src[sc_off + is_idx - 4] >> 6) << 4);
            const m0 = if (is_idx < 4) src[sc_off + is_idx + 4] & 63 else (src[sc_off + is_idx + 4] >> 4) | ((src[sc_off + is_idx] >> 6) << 4);
            const d1 = d * @as(f32, @floatFromInt(sc0));
            const m1 = dmin * @as(f32, @floatFromInt(m0));
            is_idx += 1;
            const sc1 = if (is_idx < 4) src[sc_off + is_idx] & 63 else (src[sc_off + is_idx + 4] & 0x0f) | ((src[sc_off + is_idx - 4] >> 6) << 4);
            const m1b = if (is_idx < 4) src[sc_off + is_idx + 4] & 63 else (src[sc_off + is_idx + 4] >> 4) | ((src[sc_off + is_idx] >> 6) << 4);
            const d2 = d * @as(f32, @floatFromInt(sc1));
            const m2 = dmin * @as(f32, @floatFromInt(m1b));
            is_idx += 1;
            const q_idx = j / 2;
            for (0..32) |l| {
                const q_byte = src[qs_off + q_idx + l];
                dst[y + j + l] = d1 * @as(f32, @floatFromInt(q_byte & 0x0f)) - m1;
                dst[y + j + l + 32] = d2 * @as(f32, @floatFromInt(q_byte >> 4)) - m2;
            }
        }
    }
}

pub fn dequantizeQ5_K(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 8;
    const block_size = 2 + 2 + 12 + c.QK_K / 8 + c.QK_K / 2;
    const src = ctx.gguf_uint8.?[src_offset..];
    for (0..nb) |i| {
        const bo = i * block_size;
        const d: f32 = fp16ToFp32(src[bo] | (@as(u16, src[bo + 1]) << 8));
        const dmin: f32 = fp16ToFp32(src[bo + 2] | (@as(u16, src[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qh_off = bo + 16;
        const ql_off = bo + 48;
        const y_base = dst_offset + i * c.QK_K;
        var is_idx: usize = 0;
        var bit1: u32 = 1;
        var bit2: u32 = 2;
        var ql_idx: usize = 0;
        var j: usize = 0;
        while (j < c.QK_K) : (j += 64) {
            var sc: usize = undefined;
            var m_val: usize = undefined;
            if (is_idx < 4) {
                sc = src[sc_off + is_idx] & 63;
                m_val = src[sc_off + is_idx + 4] & 63;
            } else {
                sc = (src[sc_off + is_idx + 4] & 0x0f) | ((src[sc_off + is_idx - 4] >> 6) << 4);
                m_val = (src[sc_off + is_idx + 4] >> 4) | ((src[sc_off + is_idx] >> 6) << 4);
            }
            const d1 = d * @as(f32, @floatFromInt(sc));
            const m1 = dmin * @as(f32, @floatFromInt(m_val));
            is_idx += 1;
            if (is_idx < 4) {
                sc = src[sc_off + is_idx] & 63;
                m_val = src[sc_off + is_idx + 4] & 63;
            } else {
                sc = (src[sc_off + is_idx + 4] & 0x0f) | ((src[sc_off + is_idx - 4] >> 6) << 4);
                m_val = (src[sc_off + is_idx + 4] >> 4) | ((src[sc_off + is_idx] >> 6) << 4);
            }
            const d2 = d * @as(f32, @floatFromInt(sc));
            const m2 = dmin * @as(f32, @floatFromInt(m_val));
            is_idx += 1;
            for (0..32) |l| {
                const q_val: f32 = @as(f32, @floatFromInt(src[ql_off + ql_idx + l] & 0x0f)) + if ((src[qh_off + l] & @as(u8, @intCast(bit1))) != 0) @as(f32, 16.0) else @as(f32, 0.0);
                dst[y_base + j + l] = d1 * q_val - m1;
            }
            for (0..32) |l| {
                const q_val: f32 = @as(f32, @floatFromInt(src[ql_off + ql_idx + l] >> 4)) + if ((src[qh_off + l] & @as(u8, @intCast(bit2))) != 0) @as(f32, 16.0) else @as(f32, 0.0);
                dst[y_base + j + l + 32] = d2 * q_val - m2;
            }
            ql_idx += 32;
            bit1 <<= 2;
            bit2 <<= 2;
        }
    }
}

pub fn dequantizeQ6_K(ctx: *c.Context, src_offset: usize, dst: []f32, dst_offset: usize, count: usize) void {
    const nb = count >> 8;
    const block_size = c.QK_K / 2 + c.QK_K / 4 + c.QK_K / 16 + 2;
    const src = ctx.gguf_uint8.?[src_offset..];
    const src_i8: []const i8 = @ptrCast(src);
    for (0..nb) |i| {
        const bo = i * block_size;
        const ql_off = bo;
        const qh_off = bo + 128;
        const sc_off = bo + 192;
        const d_off = bo + 208;
        const d = fp16ToFp32(src[d_off] | (@as(u16, src[d_off + 1]) << 8));
        const y = dst_offset + i * c.QK_K;
        for (0..2) |n_val| {
            const n: usize = n_val * 128;
            const ql_base = ql_off + (n >> 1);
            const qh_base = qh_off + (n >> 2);
            const sc_base = sc_off + ((n >> 7) * 8);
            for (0..32) |l| {
                const is_idx = l >> 4;
                const qh_val = src[qh_base + l];
                const q1 = @as(i32, @intCast((src[ql_base + l] & 0x0f) | (((qh_val >> 0) & 0x03) << 4))) - 32;
                const q2 = @as(i32, @intCast((src[ql_base + l + 32] & 0x0f) | (((qh_val >> 2) & 0x03) << 4))) - 32;
                const q3 = @as(i32, @intCast((src[ql_base + l] >> 4) | (((qh_val >> 4) & 0x03) << 4))) - 32;
                const q4 = @as(i32, @intCast((src[ql_base + l + 32] >> 4) | (((qh_val >> 6) & 0x03) << 4))) - 32;
                const s1: f32 = @floatFromInt(src_i8[sc_base + is_idx + 0]);
                const s2: f32 = @floatFromInt(src_i8[sc_base + is_idx + 2]);
                const s3: f32 = @floatFromInt(src_i8[sc_base + is_idx + 4]);
                const s4: f32 = @floatFromInt(src_i8[sc_base + is_idx + 6]);
                dst[y + n + l] = d * s1 * @as(f32, @floatFromInt(q1));
                dst[y + n + l + 32] = d * s2 * @as(f32, @floatFromInt(q2));
                dst[y + n + l + 64] = d * s3 * @as(f32, @floatFromInt(q3));
                dst[y + n + l + 96] = d * s4 * @as(f32, @floatFromInt(q4));
            }
        }
    }
}

pub fn dequantizeRow(ctx: *c.Context, dst: []f32, src_offset: usize, count: usize, ggml_type: c.GGML_TYPE) void {
    switch (ggml_type) {
        .F32 => dequantizeF32(ctx, src_offset, dst, 0, count),
        .F16 => dequantizeF16(ctx, src_offset, dst, 0, count),
        .BF16 => dequantizeBF16(ctx, src_offset, dst, 0, count),
        .Q4_0 => dequantizeQ4_0(ctx, src_offset, dst, 0, count),
        .Q4_1 => dequantizeQ4_1(ctx, src_offset, dst, 0, count),
        .Q8_0 => dequantizeQ8_0(ctx, src_offset, dst, 0, count),
        .Q4_K => dequantizeQ4_K(ctx, src_offset, dst, 0, count),
        .Q5_K => dequantizeQ5_K(ctx, src_offset, dst, 0, count),
        .Q6_K => dequantizeQ6_K(ctx, src_offset, dst, 0, count),
        else => {},
    }
}

// ---------------------------------------------------------------- migrated from row.zig


pub fn q8_0RowDotF32(w_u8: []const u8, w_i8: []const i8, x: []const f32, row_off: usize, cols: usize) f32 {
    var sum: f32 = 0.0;
    var bo = row_off;
    var xb: usize = 0;
    const nb = cols >> 5;
    for (0..nb) |_| {
        const d: f32 = fp16ToFp32(w_u8[bo] | (@as(u16, w_u8[bo + 1]) << 8));
        const q = bo + 2;
        var dot_vec: @Vector(8, f32) = @splat(0.0);
        inline for (0..4) |b| {
            const j = b * 8;
            const xv: @Vector(8, f32) = @as(*const [8]f32, @ptrCast(&x[xb + j])).*;
            const wv: @Vector(8, f32) = @floatFromInt(@as(@Vector(8, i32), @intCast(@as(@Vector(8, i8), w_i8[q + j ..][0..8].*))));
            dot_vec = @mulAdd(@Vector(8, f32), xv, wv, dot_vec);
        }
        sum += d * @reduce(.Add, dot_vec);
        bo += 34;
        xb += 32;
    }
    return sum;
}

pub fn q8_0RowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    _ = xsum;
    const nb = cols >> 5;
    var sum: f32 = 0.0;
    for (0..nb) |b| {
        const bo = row_off + b * 34;
        const xb = b * 34;
        const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
        const dx = fp16ToFp32(x_q8[xb] | (@as(u16, x_q8[xb + 1]) << 8));
        const w0: DotBytes = @bitCast(@as(@Vector(16, u8), u8_data[bo + 2 ..][0..16].*));
        const w1: DotBytes = @bitCast(@as(@Vector(16, u8), u8_data[bo + 18 ..][0..16].*));
        const x0: DotBytes = x_q8i8[xb + 2 ..][0..16].*;
        const x1: DotBytes = x_q8i8[xb + 18 ..][0..16].*;
        var idot: DotLanes = @splat(0);
        idot = dotBytes(idot, w0, x0);
        idot = dotBytes(idot, w1, x1);
        const isum = @reduce(.Add, idot);
        sum += d * dx * @as(f32, @floatFromInt(isum));
    }
    return sum;
}

pub fn q6kRowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    _ = xsum;
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    const shift2: @Vector(16, u8) = @splat(2);
    const shift6: @Vector(16, u8) = @splat(6);
    const mask3: @Vector(16, u8) = @splat(3);
    const c16: @Vector(16, i16) = @splat(32);
    var sum: f32 = 0.0;
    for (0..nb) |bi| {
        const bo = row_off + bi * 210;
        const ql_off = bo;
        const qh_off = bo + 128;
        const sc_off = bo + 192;
        const d = fp16ToFp32(u8_data[bo + 208] | (@as(u16, u8_data[bo + 209]) << 8));
        inline for (0..16) |s_idx| {
            const gg = bi * 8 + (s_idx >> 1);
            const dx = fp16ToFp32(x_q8[gg * 34] | (@as(u16, x_q8[gg * 34 + 1]) << 8));
            const s = @as(f32, @floatFromInt(@as(i8, @bitCast(u8_data[sc_off + s_idx]))));
            const n_val = s_idx >> 3;
            const within = s_idx & 7;
            const batch = within & 1;
            const grp = within >> 1;
            const qlb = ql_off + n_val * 64 + batch * 16;
            const qh_v: @Vector(16, u8) = u8_data[qh_off + n_val * 32 + batch * 16 ..][0..16].*;
            const ql_a: @Vector(16, u8) = u8_data[qlb..][0..16].*;
            const ql_b: @Vector(16, u8) = u8_data[qlb + 32 ..][0..16].*;
            const q_raw: @Vector(16, u8) = switch (grp) {
                0 => (ql_a & lo_mask) | ((qh_v & mask3) << shift4),
                1 => (ql_b & lo_mask) | (((qh_v >> shift2) & mask3) << shift4),
                2 => (ql_a >> shift4) | (((qh_v >> shift4) & mask3) << shift4),
                else => (ql_b >> shift4) | (((qh_v >> shift6) & mask3) << shift4),
            };
            const xb = gg * 34 + 2 + batch * 16;
            const xv: @Vector(16, i8) = x_q8i8[xb..][0..16].*;
            var isum: i32 = undefined;
            if (comptime has_dotprod) {
                const qs: DotBytes = @as(DotBytes, @bitCast(q_raw)) - @as(DotBytes, @splat(32));
                var idot: DotLanes = @splat(0);
                idot = dotBytes(idot, qs, xv);
                isum = @reduce(.Add, idot);
            } else {
                const qs16: @Vector(16, i16) = @as(@Vector(16, i16), @intCast(q_raw)) - c16;
                var vacc: @Vector(16, i32) = @splat(0);
                vacc = accMul16(vacc, qs16, xv);
                isum = @reduce(.Add, vacc);
            }
            sum += d * s * dx * @as(f32, @floatFromInt(isum));
        }
    }
    return sum;
}

pub fn q6kRowDotIntBatch(u8_data: []const u8, row_off: usize, q8: []const u8, q8i8: []const i8, xsum: []const f32, dxs: []const f32, cols: usize, ng: usize, batch_size: usize, outs: []const []f32, r: usize) void {
    _ = xsum;
    _ = q8;
    const T = 8;
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    const shift2: @Vector(16, u8) = @splat(2);
    const shift6: @Vector(16, u8) = @splat(6);
    const mask3: @Vector(16, u8) = @splat(3);
    const c32: DotBytes = @splat(32);
    var tb: usize = 0;
    while (tb < batch_size) : (tb += T) {
        const tlen = @min(T, batch_size - tb);
        var sums: [T]f32 = @splat(0.0);
        for (0..nb) |bi| {
            const bo = row_off + bi * 210;
            const ql_off = bo;
            const qh_off = bo + 128;
            const sc_off = bo + 192;
            const d = fp16ToFp32(u8_data[bo + 208] | (@as(u16, u8_data[bo + 209]) << 8));
            inline for (0..16) |s_idx| {
                const gg = bi * 8 + (s_idx >> 1);
                const s = @as(f32, @floatFromInt(@as(i8, @bitCast(u8_data[sc_off + s_idx]))));
                const n_val = s_idx >> 3;
                const within = s_idx & 7;
                const batch = within & 1;
                const grp = within >> 1;
                const qlb = ql_off + n_val * 64 + batch * 16;
                const qh_v: @Vector(16, u8) = u8_data[qh_off + n_val * 32 + batch * 16 ..][0..16].*;
                const ql_a: @Vector(16, u8) = u8_data[qlb..][0..16].*;
                const ql_b: @Vector(16, u8) = u8_data[qlb + 32 ..][0..16].*;
                const q_raw: @Vector(16, u8) = switch (grp) {
                    0 => (ql_a & lo_mask) | ((qh_v & mask3) << shift4),
                    1 => (ql_b & lo_mask) | (((qh_v >> shift2) & mask3) << shift4),
                    2 => (ql_a >> shift4) | (((qh_v >> shift4) & mask3) << shift4),
                    else => (ql_b >> shift4) | (((qh_v >> shift6) & mask3) << shift4),
                };
                const qs: DotBytes = @as(DotBytes, @bitCast(q_raw)) - c32;
                inline for (0..T) |t| {
                    if (t < tlen) {
                        const b = tb + t;
                        const coff = b * ng * 34;
                        const dx = dxs[b * ng + gg];
                        const xb = coff + gg * 34 + 2 + batch * 16;
                        const xv: DotBytes = q8i8[xb..][0..16].*;
                        const idot = dotBytes(@splat(0), qs, xv);
                        const isum = @reduce(.Add, idot); //NOTE Exact i32 sum keeps the float math identical to the smull path.
                        sums[t] += d * s * dx * @as(f32, @floatFromInt(isum));
                    }
                }
            }
        }
        for (0..tlen) |t| outs[tb + t][r] = sums[t];
    }
}

pub fn q5kRowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    const sixteen: @Vector(16, u8) = @splat(16);
    const zero8: @Vector(16, u8) = @splat(0);
    var sum: f32 = 0.0;
    for (0..nb) |bi| {
        const bo = row_off + bi * 176;
        const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
        const dmin = fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qh_off = bo + 16;
        const ql_off = bo + 48;
        inline for (0..8) |g| {
            const gg = bi * 8 + g;
            const ci = g >> 1;
            const is_hi = (g & 1) == 1;
            const dx = fp16ToFp32(x_q8[gg * 34] | (@as(u16, x_q8[gg * 34 + 1]) << 8));
            const sc = c.scaleAt(u8_data[sc_off..], g);
            const mn = c.minAt(u8_data[sc_off..], g);
            const qlb = ql_off + 32 * ci;
            const bit: u8 = @as(u8, 1) << @intCast(2 * ci + @as(usize, if (is_hi) 1 else 0));
            const bitv: @Vector(16, u8) = @splat(bit);
            const qb0: @Vector(16, u8) = u8_data[qlb..][0..16].*;
            const qb1: @Vector(16, u8) = u8_data[qlb + 16 ..][0..16].*;
            const qh0: @Vector(16, u8) = u8_data[qh_off..][0..16].*;
            const qh1: @Vector(16, u8) = u8_data[qh_off + 16 ..][0..16].*;
            const nib0: @Vector(16, u8) = if (is_hi) (qb0 >> shift4) else (qb0 & lo_mask);
            const nib1: @Vector(16, u8) = if (is_hi) (qb1 >> shift4) else (qb1 & lo_mask);
            const hb0: @Vector(16, u8) = @select(u8, (qh0 & bitv) != zero8, sixteen, zero8);
            const hb1: @Vector(16, u8) = @select(u8, (qh1 & bitv) != zero8, sixteen, zero8);
            const xb = gg * 34 + 2;
            const x0: @Vector(16, i8) = x_q8i8[xb..][0..16].*;
            const x1: @Vector(16, i8) = x_q8i8[xb + 16 ..][0..16].*;
            var isum: i32 = undefined;
            if (comptime has_dotprod) {
                const q0: DotBytes = @bitCast(nib0 | hb0);
                const q1: DotBytes = @bitCast(nib1 | hb1);
                var idot: DotLanes = @splat(0);
                idot = dotBytes(idot, q0, x0);
                idot = dotBytes(idot, q1, x1);
                isum = @reduce(.Add, idot);
            } else {
                const q0: @Vector(16, i16) = @intCast(nib0 | hb0);
                const q1: @Vector(16, i16) = @intCast(nib1 | hb1);
                var vacc: @Vector(16, i32) = @splat(0);
                vacc = accMul16(vacc, q0, x0);
                vacc = accMul16(vacc, q1, x1);
                isum = @reduce(.Add, vacc);
            }
            sum += d * sc * dx * @as(f32, @floatFromInt(isum)) - dmin * mn * xsum[gg];
        }
    }
    return sum;
}

pub fn q5kRowDotIntBatch(u8_data: []const u8, row_off: usize, q8: []const u8, q8i8: []const i8, xsum: []const f32, dxs: []const f32, cols: usize, ng: usize, batch_size: usize, outs: []const []f32, r: usize) void {
    _ = q8;
    const T = 8;
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    const sixteen: @Vector(16, u8) = @splat(16);
    const zero8: @Vector(16, u8) = @splat(0);
    var tb: usize = 0;
    while (tb < batch_size) : (tb += T) {
        const tlen = @min(T, batch_size - tb);
        var sums: [T]f32 = @splat(0.0);
        for (0..nb) |bi| {
            const bo = row_off + bi * 176;
            const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
            const dmin = fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8));
            const sc_off = bo + 4;
            const qh_off = bo + 16;
            const ql_off = bo + 48;
            inline for (0..8) |g| {
                const gg = bi * 8 + g;
                const ci = g >> 1;
                const is_hi = (g & 1) == 1;
                const sc = c.scaleAt(u8_data[sc_off..], g);
                const mn = c.minAt(u8_data[sc_off..], g);
                const qlb = ql_off + 32 * ci;
                const bit: u8 = @as(u8, 1) << @intCast(2 * ci + @as(usize, if (is_hi) 1 else 0));
                const bitv: @Vector(16, u8) = @splat(bit);
                const qb0: @Vector(16, u8) = u8_data[qlb..][0..16].*;
                const qb1: @Vector(16, u8) = u8_data[qlb + 16 ..][0..16].*;
                const qh0: @Vector(16, u8) = u8_data[qh_off..][0..16].*;
                const qh1: @Vector(16, u8) = u8_data[qh_off + 16 ..][0..16].*;
                const nib0: @Vector(16, u8) = if (is_hi) (qb0 >> shift4) else (qb0 & lo_mask);
                const nib1: @Vector(16, u8) = if (is_hi) (qb1 >> shift4) else (qb1 & lo_mask);
                const hb0: @Vector(16, u8) = @select(u8, (qh0 & bitv) != zero8, sixteen, zero8);
                const hb1: @Vector(16, u8) = @select(u8, (qh1 & bitv) != zero8, sixteen, zero8);
                const q0: DotBytes = @bitCast(nib0 | hb0);
                const q1: DotBytes = @bitCast(nib1 | hb1);
                inline for (0..T) |t| {
                    if (t < tlen) {
                        const b = tb + t;
                        const coff = b * ng * 34;
                        const xoff = b * ng;
                        const dx = dxs[b * ng + gg];
                        const xb = coff + gg * 34 + 2;
                        const x0: DotBytes = q8i8[xb..][0..16].*;
                        const x1: DotBytes = q8i8[xb + 16 ..][0..16].*;
                        var idot: DotLanes = @splat(0);
                        idot = dotBytes(idot, q0, x0);
                        idot = dotBytes(idot, q1, x1);
                        const isum = @reduce(.Add, idot); //NOTE Exact i32 sum keeps the float math identical to the smull path.
                        sums[t] += d * sc * dx * @as(f32, @floatFromInt(isum)) - dmin * mn * xsum[xoff + gg];
                    }
                }
            }
        }
        for (0..tlen) |t| outs[tb + t][r] = sums[t];
    }
}

const qh_shift_lo: @Vector(16, u5) = .{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };
const qh_shift_hi: @Vector(16, u5) = .{ 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31 };



pub fn q4kRowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    const nb = cols >> 8;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    var sum: f32 = 0.0;
    for (0..nb) |bi| {
        const bo = row_off + bi * 144;
        const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
        const dmin = fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qs_off = bo + 16;
        inline for (0..8) |g| {
            const gg = bi * 8 + g;
            const dx = fp16ToFp32(x_q8[gg * 34] | (@as(u16, x_q8[gg * 34 + 1]) << 8));
            const sc = c.scaleAt(u8_data[sc_off..], g);
            const mn = c.minAt(u8_data[sc_off..], g);
            const base = qs_off + (g >> 1) * 32;
            const xb = gg * 34 + 2;
            const qb0: @Vector(16, u8) = u8_data[base..][0..16].*;
            const qb1: @Vector(16, u8) = u8_data[base + 16 ..][0..16].*;
            var q0u: @Vector(16, u8) = undefined;
            var q1u: @Vector(16, u8) = undefined;
            if (g & 1 == 0) {
                q0u = qb0 & lo_mask;
                q1u = qb1 & lo_mask;
            } else {
                q0u = qb0 >> shift4;
                q1u = qb1 >> shift4;
            }
            const x0: @Vector(16, i8) = x_q8i8[xb..][0..16].*;
            const x1: @Vector(16, i8) = x_q8i8[xb + 16 ..][0..16].*;
            var isum: i32 = undefined;
            if (comptime has_dotprod) {
                const q0: DotBytes = @bitCast(q0u);
                const q1: DotBytes = @bitCast(q1u);
                var idot: DotLanes = @splat(0);
                idot = dotBytes(idot, q0, x0);
                idot = dotBytes(idot, q1, x1);
                isum = @reduce(.Add, idot);
            } else {
                const q0: @Vector(16, i16) = @intCast(q0u);
                const q1: @Vector(16, i16) = @intCast(q1u);
                var vacc: @Vector(16, i32) = @splat(0);
                vacc = accMul16(vacc, q0, x0);
                vacc = accMul16(vacc, q1, x1);
                isum = @reduce(.Add, vacc);
            }
            sum += d * sc * dx * @as(f32, @floatFromInt(isum)) - dmin * mn * xsum[gg];
        }
    }
    return sum;
}

pub fn q4_1RowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    _ = xsum;
    const nb = cols >> 5;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    var sum: f32 = 0.0;
    for (0..nb) |bi| {
        const bo = row_off + bi * 20;
        const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
        const m = fp16ToFp32(u8_data[bo + 2] | (@as(u16, u8_data[bo + 3]) << 8));
        const dx = fp16ToFp32(x_q8[bi * 34] | (@as(u16, x_q8[bi * 34 + 1]) << 8));
        const qb: @Vector(16, u8) = u8_data[bo + 4 ..][0..16].*;
        const q0: @Vector(16, i16) = @intCast(qb & lo_mask);
        const q1: @Vector(16, i16) = @intCast(qb >> shift4);
        const xb = bi * 34 + 2;
        const x0: @Vector(16, i8) = x_q8i8[xb..][0..16].*;
        const x1: @Vector(16, i8) = x_q8i8[xb + 16 ..][0..16].*;
        var vacc: @Vector(16, i32) = @splat(0);
        vacc = accMul16(vacc, q0, x0);
        vacc = accMul16(vacc, q1, x1);
        const xs: i32 = @reduce(.Add, @as(@Vector(16, i32), @intCast(x0))) + @reduce(.Add, @as(@Vector(16, i32), @intCast(x1)));
        sum += d * dx * @as(f32, @floatFromInt(@reduce(.Add, vacc))) + m * dx * @as(f32, @floatFromInt(xs));
    }
    return sum;
}

pub fn q4_0RowDotInt(u8_data: []const u8, row_off: usize, x_q8: []const u8, x_q8i8: []const i8, xsum: []const f32, cols: usize) f32 {
    _ = xsum;
    const nb = cols >> 5;
    const lo_mask: @Vector(16, u8) = @splat(0x0f);
    const shift4: @Vector(16, u8) = @splat(4);
    const eight: @Vector(16, i16) = @splat(8);
    var sum: f32 = 0.0;
    for (0..nb) |bi| {
        const bo = row_off + bi * 18;
        const d = fp16ToFp32(u8_data[bo] | (@as(u16, u8_data[bo + 1]) << 8));
        const dx = fp16ToFp32(x_q8[bi * 34] | (@as(u16, x_q8[bi * 34 + 1]) << 8));
        const qb: @Vector(16, u8) = u8_data[bo + 2 ..][0..16].*;
        const q0: @Vector(16, i16) = @as(@Vector(16, i16), @intCast(qb & lo_mask)) - eight;
        const q1: @Vector(16, i16) = @as(@Vector(16, i16), @intCast(qb >> shift4)) - eight;
        const xb = bi * 34 + 2;
        const x0: @Vector(16, i8) = x_q8i8[xb..][0..16].*;
        const x1: @Vector(16, i8) = x_q8i8[xb + 16 ..][0..16].*;
        var vacc: @Vector(16, i32) = @splat(0);
        vacc = accMul16(vacc, q0, x0);
        vacc = accMul16(vacc, q1, x1);
        sum += d * dx * @as(f32, @floatFromInt(@reduce(.Add, vacc)));
    }
    return sum;
}




const DotLanes = @Vector(4, i32);
const DotBytes = @Vector(16, i8);
const has_dotprod = builtin.cpu.arch == .aarch64 and std.Target.aarch64.featureSetHas(builtin.cpu.features, .dotprod);

inline fn accMul16(vacc: @Vector(16, i32), q: @Vector(16, i16), x: @Vector(16, i8)) @Vector(16, i32) {
    const x16: @Vector(16, i16) = @intCast(x);
    const qw: @Vector(16, i32) = q;
    const xw: @Vector(16, i32) = x16;
    return vacc + qw * xw; //NOTE Keeping the operands as i16 lets LLVM lower this to NEON smull/smlal instead of a full-width mul.4s.
}

inline fn dotBytes(base: DotLanes, a: DotBytes, b: DotBytes) DotLanes {
    if (has_dotprod) {
        var o = base;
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
    const lo4: DotLanes = @shuffle(i32, s, undefined, [4]i32{ 0, 1, 2, 3 });
    const hi4: DotLanes = @shuffle(i32, s, undefined, [4]i32{ 4, 5, 6, 7 });
    return base + lo4 + hi4;
}

// ---------------------------------------------------------------- migrated from zig

pub fn fp16ToFp32(h: u16) f32 {
    return fp16Table[h];
}

pub fn bf16ToFp32(h: u16) f32 {
    const bf16_bits: u32 = @as(u32, @intCast(h)) << 16;
    return @bitCast(bf16_bits);
}

const fp16Table: [65536]f32 = blk: {
    @setEvalBranchQuota(1_000_000);
    var table: [65536]f32 = undefined;
    const fp16_exp_bias = 15;
    const fp32_exp_bias = 127;

    for (0..65536) |i| {
        const h: u16 = @intCast(i);
        const sign: u32 = @as(u32, @intCast((h >> 15) & 1)) << 31;
        const exp: u32 = @as(u32, @intCast((h >> 10) & 0x1f));
        const mant: u32 = @as(u32, @intCast(h & 0x3ff));

        var fp32_bits: u32 = undefined;

        if (exp == 0) {
            if (mant == 0) {
                fp32_bits = sign;
            } else {
                var m = mant;
                var e: i32 = 1 - @as(i32, fp16_exp_bias);
                while ((m & 0x400) == 0) : ({
                    m <<= 1;
                    e -= 1;
                }) {}
                m &= ~@as(u32, 0x400);
                const new_exp: u32 = @intCast(e + @as(i32, fp32_exp_bias));
                const new_mant = m << 13;
                fp32_bits = sign | (new_exp << 23) | new_mant;
            }
        } else if (exp == 31) {
            if (mant == 0) {
                fp32_bits = sign | (0xff << 23);
            } else {
                fp32_bits = 0x7fc00000;
            }
        } else {
            const new_exp: u32 = @intCast(@as(i32, exp) - fp16_exp_bias + fp32_exp_bias);
            const new_mant = mant << 13;
            fp32_bits = sign | (new_exp << 23) | new_mant;
        }

        table[i] = @bitCast(fp32_bits);
    }

    break :blk table;
};

const bf16Table: [65536]f32 = blk: {
    @setEvalBranchQuota(65536);
    var table: [65536]f32 = undefined;
    for (0..65536) |i| {
        const bf16_bits: u32 = @as(u32, @intCast(i)) << 16;
        table[i] = @bitCast(bf16_bits);
    }
    break :blk table;
};

//MARK : - non-SIMD scalar only operations as a reference, I keep this around to see how shitty my code could have been perf wise..
const kvalues_iq4nl: [16]i32 = c.kvalues_iq4nl;



pub fn vecDotQ4_K(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 8;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        const dmin = fp16ToFp32(gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qs_off = bo + 16;
        var block_sum: f64 = 0.0;

        var sc0 = gguf[sc_off] & 63;
        var m0 = gguf[sc_off + 4] & 63;
        var sc1 = gguf[sc_off + 1] & 63;
        var m1 = gguf[sc_off + 5] & 63;
        var d1 = d * @as(f64, @floatFromInt(sc0));
        var dm1 = dmin * @as(f64, @floatFromInt(m0));
        var d2 = d * @as(f64, @floatFromInt(sc1));
        var dm2 = dmin * @as(f64, @floatFromInt(m1));
        for (0..32) |l| {
            const q_byte = gguf[qs_off + l];
            block_sum += x[xb + l] * (d1 * @as(f64, @floatFromInt(q_byte & 0x0f)) - dm1);
            block_sum += x[xb + l + 32] * (d2 * @as(f64, @floatFromInt(q_byte >> 4)) - dm2);
        }

        sc0 = gguf[sc_off + 2] & 63;
        m0 = gguf[sc_off + 6] & 63;
        sc1 = gguf[sc_off + 3] & 63;
        m1 = gguf[sc_off + 7] & 63;
        d1 = d * @as(f64, @floatFromInt(sc0));
        dm1 = dmin * @as(f64, @floatFromInt(m0));
        d2 = d * @as(f64, @floatFromInt(sc1));
        dm2 = dmin * @as(f64, @floatFromInt(m1));
        for (0..32) |l| {
            const q_byte = gguf[qs_off + 32 + l];
            block_sum += x[xb + 64 + l] * (d1 * @as(f64, @floatFromInt(q_byte & 0x0f)) - dm1);
            block_sum += x[xb + 64 + l + 32] * (d2 * @as(f64, @floatFromInt(q_byte >> 4)) - dm2);
        }

        sc0 = (gguf[sc_off + 8] & 0x0f) | ((gguf[sc_off] >> 6) << 4);
        m0 = (gguf[sc_off + 8] >> 4) | ((gguf[sc_off + 4] >> 6) << 4);
        sc1 = (gguf[sc_off + 9] & 0x0f) | ((gguf[sc_off + 1] >> 6) << 4);
        m1 = (gguf[sc_off + 9] >> 4) | ((gguf[sc_off + 5] >> 6) << 4);
        d1 = d * @as(f64, @floatFromInt(sc0));
        dm1 = dmin * @as(f64, @floatFromInt(m0));
        d2 = d * @as(f64, @floatFromInt(sc1));
        dm2 = dmin * @as(f64, @floatFromInt(m1));
        for (0..32) |l| {
            const q_byte = gguf[qs_off + 64 + l];
            block_sum += x[xb + 128 + l] * (d1 * @as(f64, @floatFromInt(q_byte & 0x0f)) - dm1);
            block_sum += x[xb + 128 + l + 32] * (d2 * @as(f64, @floatFromInt(q_byte >> 4)) - dm2);
        }

        sc0 = (gguf[sc_off + 10] & 0x0f) | ((gguf[sc_off + 2] >> 6) << 4);
        m0 = (gguf[sc_off + 10] >> 4) | ((gguf[sc_off + 6] >> 6) << 4);
        sc1 = (gguf[sc_off + 11] & 0x0f) | ((gguf[sc_off + 3] >> 6) << 4);
        m1 = (gguf[sc_off + 11] >> 4) | ((gguf[sc_off + 7] >> 6) << 4);
        d1 = d * @as(f64, @floatFromInt(sc0));
        dm1 = dmin * @as(f64, @floatFromInt(m0));
        d2 = d * @as(f64, @floatFromInt(sc1));
        dm2 = dmin * @as(f64, @floatFromInt(m1));
        for (0..32) |l| {
            const q_byte = gguf[qs_off + 96 + l];
            block_sum += x[xb + 192 + l] * (d1 * @as(f64, @floatFromInt(q_byte & 0x0f)) - dm1);
            block_sum += x[xb + 192 + l + 32] * (d2 * @as(f64, @floatFromInt(q_byte >> 4)) - dm2);
        }

        sum += block_sum;
        bo += 144;
        xb += 256;
    }

    return sum;
}

pub fn vecDotQ5_K(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 8;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        const dmin = fp16ToFp32(gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8));
        const sc_off = bo + 4;
        const qh_off = bo + 16;
        const ql_off = bo + 48;
        var is: usize = 0;
        var bit1: u32 = 1;
        var bit2: u32 = 2;
        var ql_idx: usize = 0;
        var block_sum: f64 = 0.0;

        var j: usize = 0;
        while (j < 256) : (j += 64) {
            var sc: usize = undefined;
            var m_val: usize = undefined;
            if (is < 4) {
                sc = gguf[sc_off + is] & 63;
                m_val = gguf[sc_off + is + 4] & 63;
            } else {
                sc = (gguf[sc_off + is + 4] & 0x0f) | ((gguf[sc_off + is - 4] >> 6) << 4);
                m_val = (gguf[sc_off + is + 4] >> 4) | ((gguf[sc_off + is] >> 6) << 4);
            }
            const d1 = d * @as(f64, @floatFromInt(sc));
            const m1 = dmin * @as(f64, @floatFromInt(m_val));
            is += 1;

            if (is < 4) {
                sc = gguf[sc_off + is] & 63;
                m_val = gguf[sc_off + is + 4] & 63;
            } else {
                sc = (gguf[sc_off + is + 4] & 0x0f) | ((gguf[sc_off + is - 4] >> 6) << 4);
                m_val = (gguf[sc_off + is + 4] >> 4) | ((gguf[sc_off + is] >> 6) << 4);
            }
            const d2 = d * @as(f64, @floatFromInt(sc));
            const m2 = dmin * @as(f64, @floatFromInt(m_val));
            is += 1;

            for (0..32) |l| {
                const q_lo = @as(f64, @floatFromInt(gguf[ql_off + ql_idx + l] & 0x0f));
                const q_hi = if ((gguf[qh_off + l] & @as(u8, @intCast(bit1))) != 0) @as(f64, 16.0) else @as(f64, 0.0);
                block_sum += x[xb + j + l] * (d1 * (q_lo + q_hi) - m1);
            }
            for (0..32) |l| {
                const q_lo = @as(f64, @floatFromInt((gguf[ql_off + ql_idx + l] >> 4) & 0x0f));
                const q_hi = if ((gguf[qh_off + l] & @as(u8, @intCast(bit2))) != 0) @as(f64, 16.0) else @as(f64, 0.0);
                block_sum += x[xb + j + l + 32] * (d2 * (q_lo + q_hi) - m2);
            }

            ql_idx += 32;
            bit1 <<= 2;
            bit2 <<= 2;
        }

        sum += block_sum;
        bo += 176;
        xb += 256;
    }

    return sum;
}

pub fn vecDotQ6_K(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 8;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const ql_off = bo;
        const qh_off = bo + 128;
        const sc_off = bo + 192;
        const d_off = bo + 208;
        const d = fp16ToFp32(gguf[d_off] | (@as(u16, gguf[d_off + 1]) << 8));
        var block_sum: f64 = 0.0;

        for (0..2) |n_outer_val| {
            const n_outer: usize = n_outer_val * 128;
            const sc_base = sc_off + (n_outer >> 7) * 8;
            const ql_base = ql_off + (n_outer >> 1);
            const qh_base = qh_off + (n_outer >> 2);
            const ds0 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base])))));
            const ds2 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 2])))));
            const ds4 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 4])))));
            const ds6 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 6])))));
            const ds1 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 1])))));
            const ds3 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 3])))));
            const ds5 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 5])))));
            const ds7 = d * @as(f64, @floatCast(@as(f32, @as(i8, @bitCast(gguf[sc_base + 7])))));

            for (0..16) |l| {
                const q1 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l] & 0x0f) | (((gguf[qh_base + l] >> 0) & 3) << 4))) - 32));
                const q2 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l + 32] & 0x0f) | (((gguf[qh_base + l] >> 2) & 3) << 4))) - 32));
                const q3 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l] >> 4) | (((gguf[qh_base + l] >> 4) & 3) << 4))) - 32));
                const q4 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l + 32] >> 4) | (((gguf[qh_base + l] >> 6) & 3) << 4))) - 32));
                block_sum += x[xb + n_outer + l] * ds0 * q1;
                block_sum += x[xb + n_outer + l + 32] * ds2 * q2;
                block_sum += x[xb + n_outer + l + 64] * ds4 * q3;
                block_sum += x[xb + n_outer + l + 96] * ds6 * q4;
            }
            for (16..32) |l| {
                const q1 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l] & 0x0f) | (((gguf[qh_base + l] >> 0) & 3) << 4))) - 32));
                const q2 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l + 32] & 0x0f) | (((gguf[qh_base + l] >> 2) & 3) << 4))) - 32));
                const q3 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l] >> 4) | (((gguf[qh_base + l] >> 4) & 3) << 4))) - 32));
                const q4 = @as(f64, @floatFromInt(@as(i32, @intCast((gguf[ql_base + l + 32] >> 4) | (((gguf[qh_base + l] >> 6) & 3) << 4))) - 32));
                block_sum += x[xb + n_outer + l] * ds1 * q1;
                block_sum += x[xb + n_outer + l + 32] * ds3 * q2;
                block_sum += x[xb + n_outer + l + 64] * ds5 * q3;
                block_sum += x[xb + n_outer + l + 96] * ds7 * q4;
            }
        }

        sum += block_sum;
        bo += 210;
        xb += 256;
    }

    return sum;
}

pub fn vecDotQ4_0(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 5;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        var block_sum: f64 = 0.0;

        for (0..16) |j| {
            const qs_byte = gguf[bo + 2 + j];
            const x0 = @as(f64, @floatFromInt(@as(i8, @intCast(qs_byte & 0x0f)) - 8));
            const x1 = @as(f64, @floatFromInt(@as(i8, @intCast(qs_byte >> 4)) - 8));
            block_sum += x[xb + j] * x0 + x[xb + j + 16] * x1;
        }

        sum += block_sum * @as(f64, d);
        bo += 18;
        xb += 32;
    }

    return sum;
}

pub fn vecDotQ4_1(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 5;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        const m = fp16ToFp32(gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8));
        var block_sum: f64 = 0.0;
        var x_sum: f64 = 0.0;

        for (0..16) |j| {
            const qs_byte = gguf[bo + 4 + j];
            const x0 = @as(f64, @floatCast(@as(f32, @floatFromInt(qs_byte & 0x0f))));
            const x1 = @as(f64, @floatCast(@as(f32, @floatFromInt(qs_byte >> 4))));
            block_sum += x[xb + j] * x0 + x[xb + j + 16] * x1;
            x_sum += x[xb + j] + x[xb + j + 16];
        }

        sum += block_sum * @as(f64, d) + x_sum * @as(f64, m);
        bo += 20;
        xb += 32;
    }

    return sum;
}




pub fn vecDotQ8_0(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const nb = n >> 5;
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;

    for (0..nb) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        const q_off = bo + 2;
        var block_sum: f64 = 0.0;

        for (0..32) |j| {
            const val: i8 = @bitCast(gguf[q_off + j]);
            block_sum += x[xb + j] * @as(f64, @floatCast(@as(f32, val)));
        }

        sum += block_sum * @as(f64, d);
        bo += 34;
        xb += 32;
    }

    return sum;
}

pub fn vecDotF16(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var i: usize = 0;
    const n8 = n & ~@as(usize, 7);

    while (i < n8) : (i += 8) {
        sum += x[i] * fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8)) +
            x[i + 1] * fp16ToFp32(gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8)) +
            x[i + 2] * fp16ToFp32(gguf[bo + 4] | (@as(u16, gguf[bo + 5]) << 8)) +
            x[i + 3] * fp16ToFp32(gguf[bo + 6] | (@as(u16, gguf[bo + 7]) << 8)) +
            x[i + 4] * fp16ToFp32(gguf[bo + 8] | (@as(u16, gguf[bo + 9]) << 8)) +
            x[i + 5] * fp16ToFp32(gguf[bo + 10] | (@as(u16, gguf[bo + 11]) << 8)) +
            x[i + 6] * fp16ToFp32(gguf[bo + 12] | (@as(u16, gguf[bo + 13]) << 8)) +
            x[i + 7] * fp16ToFp32(gguf[bo + 14] | (@as(u16, gguf[bo + 15]) << 8));
        bo += 16;
    }

    while (i < n) : (i += 1) {
        sum += x[i] * fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        bo += 2;
    }

    return sum;
}

pub fn vecDotBF16(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;
    var i: usize = 0;
    const n8 = n & ~@as(usize, 7);

    while (i < n8) : (i += 8) {
        sum += x[i] * bf16Table[gguf[bo] | (@as(u16, gguf[bo + 1]) << 8)] +
            x[i + 1] * bf16Table[gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8)] +
            x[i + 2] * bf16Table[gguf[bo + 4] | (@as(u16, gguf[bo + 5]) << 8)] +
            x[i + 3] * bf16Table[gguf[bo + 6] | (@as(u16, gguf[bo + 7]) << 8)] +
            x[i + 4] * bf16Table[gguf[bo + 8] | (@as(u16, gguf[bo + 9]) << 8)] +
            x[i + 5] * bf16Table[gguf[bo + 10] | (@as(u16, gguf[bo + 11]) << 8)] +
            x[i + 6] * bf16Table[gguf[bo + 12] | (@as(u16, gguf[bo + 13]) << 8)] +
            x[i + 7] * bf16Table[gguf[bo + 14] | (@as(u16, gguf[bo + 15]) << 8)];
        bo += 16;
    }

    while (i < n) : (i += 1) {
        sum += x[i] * bf16Table[gguf[bo] | (@as(u16, gguf[bo + 1]) << 8)];
        bo += 2;
    }

    return sum;
}

pub fn vecDotF32(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: f64 = 0.0;
    var bo = src_offset;

    for (0..n) |i| {
        const val: f32 = @bitCast(@as(u32, gguf[bo]) | (@as(u32, gguf[bo + 1]) << 8) | (@as(u32, gguf[bo + 2]) << 16) | (@as(u32, gguf[bo + 3]) << 24));
        sum += x[i] * @as(f64, val);
        bo += 4;
    }

    return sum;
}

//MARK: - Reference implementations ended, now to do vector SIMD instead

fn vectorF16(gguf: []const u8, off: usize) @Vector(8, f32) {
    return .{
        fp16Table[gguf[off] | (@as(u16, gguf[off + 1]) << 8)],
        fp16Table[gguf[off + 2] | (@as(u16, gguf[off + 3]) << 8)],
        fp16Table[gguf[off + 4] | (@as(u16, gguf[off + 5]) << 8)],
        fp16Table[gguf[off + 6] | (@as(u16, gguf[off + 7]) << 8)],
        fp16Table[gguf[off + 8] | (@as(u16, gguf[off + 9]) << 8)],
        fp16Table[gguf[off + 10] | (@as(u16, gguf[off + 11]) << 8)],
        fp16Table[gguf[off + 12] | (@as(u16, gguf[off + 13]) << 8)],
        fp16Table[gguf[off + 14] | (@as(u16, gguf[off + 15]) << 8)],
    };
}

fn vectorBF16(gguf: []const u8, off: usize) @Vector(8, f32) {
    return .{
        bf16Table[gguf[off] | (@as(u16, gguf[off + 1]) << 8)],
        bf16Table[gguf[off + 2] | (@as(u16, gguf[off + 3]) << 8)],
        bf16Table[gguf[off + 4] | (@as(u16, gguf[off + 5]) << 8)],
        bf16Table[gguf[off + 6] | (@as(u16, gguf[off + 7]) << 8)],
        bf16Table[gguf[off + 8] | (@as(u16, gguf[off + 9]) << 8)],
        bf16Table[gguf[off + 10] | (@as(u16, gguf[off + 11]) << 8)],
        bf16Table[gguf[off + 12] | (@as(u16, gguf[off + 13]) << 8)],
        bf16Table[gguf[off + 14] | (@as(u16, gguf[off + 15]) << 8)],
    };
}

fn vectorF32(gguf: []const u8, off: usize) @Vector(8, f32) {
    return .{
        @bitCast(std.mem.readInt(u32, gguf[off..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 4 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 8 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 12 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 16 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 20 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 24 ..][0..4], .little)),
        @bitCast(std.mem.readInt(u32, gguf[off + 28 ..][0..4], .little)),
    };
}

fn q4Vector(q: @Vector(8, u8), high: bool) @Vector(8, f32) {
    const nibble = if (high) q >> @as(@Vector(8, u8), @splat(4)) else q & @as(@Vector(8, u8), @splat(0x0f));
    return @floatFromInt(@as(@Vector(8, i32), @intCast(nibble)));
}

fn q5Value(q: u8, qh: u32, shift: u5, centered: bool) f32 {
    const value: i32 = @as(i32, q) | @as(i32, @intCast((qh >> shift) & 1)) << 4;
    return @floatFromInt(if (centered) value - 16 else value);
}

//MARK : - SIMD ops from the scalar ones above, these are also reference for the quantized versions, and superseded by the Quant Int Operations in Mats.zig
pub fn vecDotF16SIMD(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: @Vector(8, f32) = @splat(0.0);
    var i: usize = 0;
    while (i + 8 <= n) : (i += 8) {
        sum = @mulAdd(@Vector(8, f32), x[i..][0..8].*, vectorF16(gguf, src_offset + i * 2), sum);
    }
    var result = @reduce(.Add, sum);
    while (i < n) : (i += 1) {
        result += x[i] * fp16ToFp32(gguf[src_offset + i * 2] | (@as(u16, gguf[src_offset + i * 2 + 1]) << 8));
    }
    return result;
}

pub fn vecDotBF16SIMD(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: @Vector(8, f32) = @splat(0.0);
    var i: usize = 0;
    while (i + 8 <= n) : (i += 8) {
        sum = @mulAdd(@Vector(8, f32), x[i..][0..8].*, vectorBF16(gguf, src_offset + i * 2), sum);
    }
    var result = @reduce(.Add, sum);
    while (i < n) : (i += 1) {
        result += x[i] * bf16ToFp32(gguf[src_offset + i * 2] | (@as(u16, gguf[src_offset + i * 2 + 1]) << 8));
    }
    return result;
}

pub fn vecDotF32SIMD(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var sum: @Vector(8, f32) = @splat(0.0);
    var i: usize = 0;
    while (i + 8 <= n) : (i += 8) {
        sum = @mulAdd(@Vector(8, f32), x[i..][0..8].*, vectorF32(gguf, src_offset + i * 4), sum);
    }
    var result = @reduce(.Add, sum);
    while (i < n) : (i += 1) {
        result += x[i] * @as(f32, @bitCast(std.mem.readInt(u32, gguf[src_offset + i * 4 ..][0..4], .little)));
    }
    return result;
}

pub fn vecDotQ4_0SIMD(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var total: f32 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;
    for (0..n >> 5) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        var low: @Vector(8, f32) = @splat(0.0);
        var high: @Vector(8, f32) = @splat(0.0);
        for (0..2) |j| {
            const q = gguf[bo + 2 + j * 8 ..][0..8].*;
            low = @mulAdd(@Vector(8, f32), x[xb + j * 8 ..][0..8].*, q4Vector(q, false) - @as(@Vector(8, f32), @splat(8)), low);
            high = @mulAdd(@Vector(8, f32), x[xb + 16 + j * 8 ..][0..8].*, q4Vector(q, true) - @as(@Vector(8, f32), @splat(8)), high);
        }
        total += d * (@reduce(.Add, low) + @reduce(.Add, high));
        bo += 18;
        xb += 32;
    }
    return total;
}

pub fn vecDotQ4_1SIMD(ctx: *c.Context, x: []const f32, src_offset: usize, n: usize) f64 {
    const gguf = ctx.gguf_uint8.?;
    var total: f32 = 0.0;
    var bo = src_offset;
    var xb: usize = 0;
    for (0..n >> 5) |_| {
        const d = fp16ToFp32(gguf[bo] | (@as(u16, gguf[bo + 1]) << 8));
        const m = fp16ToFp32(gguf[bo + 2] | (@as(u16, gguf[bo + 3]) << 8));
        var dot: @Vector(8, f32) = @splat(0.0);
        var xsum: @Vector(8, f32) = @splat(0.0);
        for (0..2) |j| {
            const q = gguf[bo + 4 + j * 8 ..][0..8].*;
            const q0 = q4Vector(q, false);
            const q1 = q4Vector(q, true);
            dot = @mulAdd(@Vector(8, f32), x[xb + j * 8 ..][0..8].*, q0, dot);
            dot = @mulAdd(@Vector(8, f32), x[xb + 16 + j * 8 ..][0..8].*, q1, dot);
            const xv0: @Vector(8, f32) = x[xb + j * 8 ..][0..8].*;
            const xv1: @Vector(8, f32) = x[xb + 16 + j * 8 ..][0..8].*;
            xsum += xv0 + xv1;
        }
        total += d * @reduce(.Add, dot) + m * @reduce(.Add, xsum);
        bo += 20;
        xb += 32;
    }
    return total;
}
