const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");
const genny = @import("genny.zig");
const dm = @import("dequant.zig");
const mt = @import("mats.zig");
const op = @import("ops.zig");
const xacc = @import("accelerator.zig");
const prof = c.prof;

pub fn transformerPrefill(ctx: *c.Context, all_tokens: []const i32, start_pos: usize, batch_size: usize, allocator: std.mem.Allocator) void {
    xacc.setPhase(true); // FIXME: prefill uses every core for maximum power (compute bound)
    const config = ctx.config orelse return;
    if (config.is_qwen35) {
        transformerPrefillQwen35(ctx, all_tokens, start_pos, batch_size, allocator);
    } else if (config.is_lfm3) {
        transformerPrefillLfm2(ctx, all_tokens, start_pos, batch_size, allocator);
    }
}


// NOTE: Batched prefill for Qwen3.5. Layer-major over the prompt chunk: the GDN and attention projections plus the FFN run through matmulQuantizedBatchExact
pub fn transformerPrefillQwen35(ctx: *c.Context, all_tokens: []const i32, start_pos: usize, batch_size: usize, allocator: std.mem.Allocator) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;

    genny.ensureKvCapacity(ctx, start_pos + batch_size, allocator);
    genny.ensureBatchBuffers(ctx, allocator);

    const dim = s.dim;
    const head_size = config.head_dim;
    const q_dim = s.n_heads * head_size;
    const hidden_dim = s.hidden_dim;
    const n_layers = s.n_layers;
    const n_kv_heads = s.n_kv_heads;
    const inv_dim = s.inv_dim;
    const kv_mul = s.kv_mul;
    const head_bytes = s.head_bytes;
    const head_seq_bytes = s.head_seq_bytes;
    const attn_scale = s.attn_scale;
    const n_rot = if (config.n_rot > 0) config.n_rot else head_size;
    const half = n_rot >> 1;

    const head_k_dim = config.ssm_d_state;
    const n_k_heads = config.ssm_n_group;
    const value_dim = config.ssm_d_inner;
    const key_dim = head_k_dim * n_k_heads;
    const conv_dim = 2 * key_dim + value_dim;
    const dt_rank = config.ssm_dt_rank;
    const q2_dim = 2 * q_dim;

    const key_cache = s.key_cache orelse return;
    const value_cache = s.value_cache orelse return;

    const gdn_qkv_b = allocator.alloc(f32, batch_size * conv_dim) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_qkv_b);
    const gdn_gate_b = allocator.alloc(f32, batch_size * value_dim) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_gate_b);
    const gdn_beta_b = allocator.alloc(f32, batch_size * dt_rank) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_beta_b);
    const gdn_alpha_b = allocator.alloc(f32, batch_size * dt_rank) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_alpha_b);
    const gdn_out_b = allocator.alloc(f32, batch_size * value_dim) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_out_b);
    const gdn_conv_b = allocator.alloc(f32, batch_size * conv_dim) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gdn_conv_b);
    const qfull_b = allocator.alloc(f32, batch_size * q2_dim) catch {
        for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(qfull_b);

    var x_ins: [][]f32 = undefined;
    var xb_ins: [][]f32 = undefined;
    var xb_outs: [][]f32 = undefined;
    var xb2_outs: [][]f32 = undefined;
    var k_outs: [][]f32 = undefined;
    var v_outs: [][]f32 = undefined;
    var hb_outs: [][]f32 = undefined;
    var hb2_outs: [][]f32 = undefined;
    var hb_ins: [][]f32 = undefined;
    var qkv_outs: [][]f32 = undefined;
    var gate_outs: [][]f32 = undefined;
    var beta_outs: [][]f32 = undefined;
    var alpha_outs: [][]f32 = undefined;
    var gout_ins: [][]f32 = undefined;
    var qfull_outs: [][]f32 = undefined;
    var qs: [][]f32 = undefined;
    var attn_outs: [][]f32 = undefined;
    {
        // Heap pointer panel: a noncausal decision batch can be far larger than the stack allows.
        const ptrs = s.batch_ptrs orelse {
            for (0..batch_size) |b| transformerQwen35(ctx, all_tokens[start_pos + b], start_pos + b, false);
            return;
        };
        const cap = s.batch_capacity;
        if (ptrs.len < 17 * cap) return;
        x_ins = ptrs[0 * cap ..][0..batch_size];
        xb_ins = ptrs[1 * cap ..][0..batch_size];
        xb_outs = ptrs[2 * cap ..][0..batch_size];
        xb2_outs = ptrs[3 * cap ..][0..batch_size];
        k_outs = ptrs[4 * cap ..][0..batch_size];
        v_outs = ptrs[5 * cap ..][0..batch_size];
        hb_outs = ptrs[6 * cap ..][0..batch_size];
        hb2_outs = ptrs[7 * cap ..][0..batch_size];
        hb_ins = ptrs[8 * cap ..][0..batch_size];
        qkv_outs = ptrs[9 * cap ..][0..batch_size];
        gate_outs = ptrs[10 * cap ..][0..batch_size];
        beta_outs = ptrs[11 * cap ..][0..batch_size];
        alpha_outs = ptrs[12 * cap ..][0..batch_size];
        gout_ins = ptrs[13 * cap ..][0..batch_size];
        qfull_outs = ptrs[14 * cap ..][0..batch_size];
        qs = ptrs[15 * cap ..][0..batch_size];
        attn_outs = ptrs[16 * cap ..][0..batch_size];
    }
    for (0..batch_size) |b| {
        x_ins[b] = s.batch_x[b] orelse return;
        xb_ins[b] = s.batch_xb[b] orelse return;
        xb_outs[b] = s.batch_xb[b] orelse return;
        xb2_outs[b] = s.batch_xb2[b] orelse return;
        k_outs[b] = s.batch_k_arr[b] orelse return;
        v_outs[b] = s.batch_v_arr[b] orelse return;
        hb_outs[b] = s.batch_hb[b] orelse return;
        hb2_outs[b] = s.batch_hb2[b] orelse return;
        hb_ins[b] = s.batch_hb[b] orelse return;
        qkv_outs[b] = gdn_qkv_b[b * conv_dim ..][0..conv_dim];
        gate_outs[b] = gdn_gate_b[b * value_dim ..][0..value_dim];
        beta_outs[b] = gdn_beta_b[b * dt_rank ..][0..dt_rank];
        alpha_outs[b] = gdn_alpha_b[b * dt_rank ..][0..dt_rank];
        gout_ins[b] = gdn_out_b[b * value_dim ..][0..value_dim];
        qfull_outs[b] = qfull_b[b * q2_dim ..][0..q2_dim];
    }

    const emb = w.token_embedding orelse return;
    for (0..batch_size) |b| {
        dm.dequantizeRow(ctx, x_ins[b], emb.data_offset + @as(usize, @intCast(all_tokens[start_pos + b])) * emb.row_size, dim, emb.quant_type);
    }
    for (0..batch_size) |b| c.emitCapture(.embed, -1, start_pos + b, x_ins[b]);

    fillRopeBuffers(ctx, start_pos, batch_size);

    for (0..n_layers) |l| {
        const lw = w.layers[l];
        const is_recr = (l + 1) % config.full_attn_interval != 0;

        for (0..batch_size) |b| {
            op.rmsnorm(s.batch_xb[b].?, s.batch_x[b].?, lw.rms_att_weight orelse return, dim, inv_dim, config.rms_norm_eps);
        }
        for (0..batch_size) |b| c.emitCapture(.attn_norm, @intCast(l), start_pos + b, s.batch_xb[b].?);

        if (is_recr) {
            const wqkv = lw.ssm_qkv orelse return;
            const wgate = lw.ssm_gate orelse return;
            const wbeta = lw.ssm_beta orelse return;
            const walpha = lw.ssm_alpha orelse return;
            const ssm_out = lw.ssm_out orelse return;

            if (!mt.gemmBatch(ctx, &[_][]const []f32{ qkv_outs[0..batch_size], gate_outs[0..batch_size], beta_outs[0..batch_size], alpha_outs[0..batch_size] }, &[_]c.QuantizedTensor{ wqkv, wgate, wbeta, walpha }, xb_ins[0..batch_size], batch_size)) {
                mt.matmulQuantizedBatchExact(ctx, qkv_outs[0..batch_size], xb_ins[0..batch_size], wqkv, batch_size);
                mt.matmulQuantizedBatchExact(ctx, gate_outs[0..batch_size], xb_ins[0..batch_size], wgate, batch_size);
                mt.matmulQuantizedBatchExact(ctx, beta_outs[0..batch_size], xb_ins[0..batch_size], wbeta, batch_size);
                mt.matmulQuantizedBatchExact(ctx, alpha_outs[0..batch_size], xb_ins[0..batch_size], walpha, batch_size);
            }
            qwen35GdnBatch(ctx, l, qkv_outs[0..batch_size], gate_outs[0..batch_size], beta_outs[0..batch_size], alpha_outs[0..batch_size], gout_ins[0..batch_size], gdn_conv_b, batch_size);
            if (!mt.gemmBatch(ctx, &[_][]const []f32{xb2_outs[0..batch_size]}, &[_]c.QuantizedTensor{ssm_out}, gout_ins[0..batch_size], batch_size)) mt.matmulQuantizedBatchExact(ctx, xb2_outs[0..batch_size], gout_ins[0..batch_size], ssm_out, batch_size);
        } else {
            const wq = lw.wq orelse return;
            const wk = lw.wk orelse return;
            const wv = lw.wv orelse return;
            const wo = lw.wo orelse return;

            if (!mt.gemmBatch(ctx, &[_][]const []f32{ qfull_outs[0..batch_size], k_outs[0..batch_size], v_outs[0..batch_size] }, &[_]c.QuantizedTensor{ wq, wk, wv }, xb_ins[0..batch_size], batch_size)) {
                mt.matmulQuantizedBatchExact(ctx, qfull_outs[0..batch_size], xb_ins[0..batch_size], wq, batch_size);
                mt.matmulQuantizedBatchExact(ctx, k_outs[0..batch_size], xb_ins[0..batch_size], wk, batch_size);
                mt.matmulQuantizedBatchExact(ctx, v_outs[0..batch_size], xb_ins[0..batch_size], wv, batch_size);
            }

            const q_norm = lw.wq_norm orelse return;
            const k_norm = lw.wk_norm orelse return;
            const rope_cos = s.rope_cos_layer[l] orelse return;
            const rope_sin = s.rope_sin_layer[l] orelse return;
            const l_off = l * s.kv_cache_layer_size;

            for (0..batch_size) |b| {
                qs[b] = s.batch_q_arr[b] orelse return;
                attn_outs[b] = xb_outs[b];
            }
            for (0..batch_size) |b| {
                const pos = start_pos + b;
                const q_arr = s.batch_q_arr[b] orelse return;
                const k_arr = k_outs[b];
                const v_arr = v_outs[b];
                const q_full = qfull_outs[b];

                for (0..s.n_heads) |h| {
                    const src = h * 2 * head_size;
                    const dst = h * head_size;
                    @memcpy(q_arr[dst..][0..head_size], q_full[src..][0..head_size]);
                }

                for (0..s.n_heads) |h| {
                    const seg = q_arr[h * head_size ..][0..head_size];
                    op.rmsnorm(seg, seg, q_norm, head_size, s.inv_head_size, config.rms_norm_eps);
                }
                for (0..n_kv_heads) |h| {
                    const seg = k_arr[h * head_size ..][0..head_size];
                    op.rmsnorm(seg, seg, k_norm, head_size, s.inv_head_size, config.rms_norm_eps);
                }

                const rope_base = b * s.rope_size;
                for (0..s.n_heads) |h| {
                    const base = h * head_size;
                    for (0..half) |i| {
                        const fcr: f32 = rope_cos[rope_base + i];
                        const fci: f32 = rope_sin[rope_base + i];
                        const v0: f32 = q_arr[base + i];
                        const v1: f32 = q_arr[base + i + half];
                        q_arr[base + i] = v0 * fcr - v1 * fci;
                        q_arr[base + i + half] = v0 * fci + v1 * fcr;
                    }
                }
                for (0..n_kv_heads) |h| {
                    const base = h * head_size;
                    for (0..half) |i| {
                        const fcr: f32 = rope_cos[rope_base + i];
                        const fci: f32 = rope_sin[rope_base + i];
                        const v0: f32 = k_arr[base + i];
                        const v1: f32 = k_arr[base + i + half];
                        k_arr[base + i] = v0 * fcr - v1 * fci;
                        k_arr[base + i + half] = v0 * fci + v1 * fcr;
                    }
                }
                for (0..q_dim) |i| q_arr[i] *= attn_scale;

                for (0..n_kv_heads) |h| {
                    const head_off = l_off + h * head_seq_bytes + pos * head_bytes;
                    dm.f32ToF16Cache(k_arr, h * head_size, key_cache, head_off, head_size);
                    dm.f32ToF16Cache(v_arr, h * head_size, value_cache, head_off, head_size);
                }
            }
            for (0..batch_size) |b| {
                c.emitCapture(.q, @intCast(l), start_pos + b, s.batch_q_arr[b].?);
                c.emitCapture(.k, @intCast(l), start_pos + b, k_outs[b]);
                c.emitCapture(.v, @intCast(l), start_pos + b, v_outs[b]);
            }
            if (config.decision_noncausal) {
                prefillAttentionFull(ctx, qs[0..batch_size], attn_outs[0..batch_size], key_cache, value_cache, l_off, head_seq_bytes, head_bytes, s.n_heads, kv_mul, head_size, 0, start_pos, batch_size);
            } else {
                prefillAttention(ctx, qs[0..batch_size], attn_outs[0..batch_size], key_cache, value_cache, l_off, head_seq_bytes, head_bytes, s.n_heads, kv_mul, head_size, 0, start_pos, batch_size);
            }
            for (0..batch_size) |b| {
                const attn_out = xb_outs[b];
                const q_full = qfull_outs[b];
                for (0..q_dim) |i| {
                    const src = (i / head_size) * 2 * head_size + head_size + (i % head_size);
                    const gv: f32 = q_full[src];
                    attn_out[i] *= 1.0 / (1.0 + op.fastExpf(-gv));
                }
            }
            if (!mt.gemmBatch(ctx, &[_][]const []f32{xb2_outs[0..batch_size]}, &[_]c.QuantizedTensor{wo}, xb_ins[0..batch_size], batch_size)) mt.matmulQuantizedBatchExact(ctx, xb2_outs[0..batch_size], xb_ins[0..batch_size], wo, batch_size);
            for (0..batch_size) |b| c.emitCapture(.attn_out, @intCast(l), start_pos + b, xb2_outs[b]);
        }

        for (0..batch_size) |b| op.accum(s.batch_x[b].?, xb2_outs[b], dim);
        for (0..batch_size) |b| c.emitCapture(.res_attn, @intCast(l), start_pos + b, s.batch_x[b].?);

        for (0..batch_size) |b| {
            op.rmsnorm(s.batch_xb[b].?, s.batch_x[b].?, lw.rms_ffn_weight orelse return, dim, inv_dim, config.rms_norm_eps);
        }
        for (0..batch_size) |b| c.emitCapture(.ffn_norm, @intCast(l), start_pos + b, s.batch_xb[b].?);
        const w1 = lw.w1 orelse return;
        const w3 = lw.w3 orelse return;
        if (!mt.gemmBatch(ctx, &[_][]const []f32{ hb_outs[0..batch_size], hb2_outs[0..batch_size] }, &[_]c.QuantizedTensor{ w1, w3 }, xb_ins[0..batch_size], batch_size)) {
            mt.matmulQuantizedBatchExact(ctx, hb_outs[0..batch_size], xb_ins[0..batch_size], w1, batch_size);
            mt.matmulQuantizedBatchExact(ctx, hb2_outs[0..batch_size], xb_ins[0..batch_size], w3, batch_size);
        }

        var silu = SiluPairTask{ .hb = hb_outs[0..batch_size], .hb2 = hb2_outs[0..batch_size], .hidden = hidden_dim };
        xacc.init(ctx.n_threads);
        if (!xacc.run(SiluPairTask, batch_size, SiluPairTask.work, &silu)) SiluPairTask.work(&silu, 0, 0, batch_size);
        for (0..batch_size) |b| c.emitCapture(.ffn_h, @intCast(l), start_pos + b, hb_outs[b]);
        const w2 = lw.w2 orelse return;
        if (!mt.gemmBatch(ctx, &[_][]const []f32{xb_outs[0..batch_size]}, &[_]c.QuantizedTensor{w2}, hb_ins[0..batch_size], batch_size)) mt.matmulQuantizedBatchExact(ctx, xb_outs[0..batch_size], hb_ins[0..batch_size], w2, batch_size);
        for (0..batch_size) |b| c.emitCapture(.ffn_out, @intCast(l), start_pos + b, xb_outs[b]);
        if (config.is_lfm3) {
            if (lw.ffn_post_norm) |pn| for (0..batch_size) |b| op.rmsnorm(xb_outs[b], xb_outs[b], pn, dim, inv_dim, config.rms_norm_eps);
        }
        for (0..batch_size) |b| op.accum(s.batch_x[b].?, xb_outs[b], dim);
        for (0..batch_size) |b| c.emitCapture(.res_ffn, @intCast(l), start_pos + b, s.batch_x[b].?);
        if (c.captureStopsAt(l)) break;
    }
}



// HACK SiLU(gate)*up over a token batch, parallelised across tokens. Same per-element math as scalar loop but about 20% faster woot!
const SiluPairTask = struct {
    hb: []const []f32,
    hb2: []const []const f32,
    hidden: usize,

    fn work(t: *SiluPairTask, _: usize, start: usize, end: usize) void {
        const hd4 = t.hidden & ~@as(usize, 3);
        for (start..end) |b| {
            const hb_arr = t.hb[b];
            const hb2_arr = t.hb2[b];
            var hi: usize = 0;
            while (hi < hd4) : (hi += 4) {
                const v0: f32 = hb_arr[hi];
                const v1: f32 = hb_arr[hi + 1];
                const v2: f32 = hb_arr[hi + 2];
                const v3: f32 = hb_arr[hi + 3];
                hb_arr[hi] = 0.5 * v0 * (1.0 + op.fastTanh(0.5 * v0)) * hb2_arr[hi];
                hb_arr[hi + 1] = 0.5 * v1 * (1.0 + op.fastTanh(0.5 * v1)) * hb2_arr[hi + 1];
                hb_arr[hi + 2] = 0.5 * v2 * (1.0 + op.fastTanh(0.5 * v2)) * hb2_arr[hi + 2];
                hb_arr[hi + 3] = 0.5 * v3 * (1.0 + op.fastTanh(0.5 * v3)) * hb2_arr[hi + 3];
            }
            while (hi < t.hidden) : (hi += 1) {
                const val: f32 = hb_arr[hi];
                hb_arr[hi] = 0.5 * val * (1.0 + op.fastTanh(0.5 * val)) * hb2_arr[hi];
            }
        }
    }
};

pub fn transformerPrefillLfm2(ctx: *c.Context, all_tokens: []const i32, start_pos: usize, batch_size: usize, allocator: std.mem.Allocator) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;

    genny.ensureKvCapacity(ctx, start_pos + batch_size, allocator);
    genny.ensureBatchBuffers(ctx, allocator);
    prof.count(batch_size);

    const dim = s.dim;
    const head_size = config.head_dim;
    const q_dim = s.n_heads * head_size;
    const hidden_dim = s.hidden_dim;
    const n_layers = s.n_layers;
    const n_kv_heads = s.n_kv_heads;
    const inv_dim = s.inv_dim;
    const kv_mul = s.kv_mul;
    const head_bytes = s.head_bytes;
    const head_seq_bytes = s.head_seq_bytes;
    const attn_scale = s.attn_scale;
    const n_rot = if (config.n_rot > 0) config.n_rot else head_size;
    const half = n_rot >> 1;
    const d_conv = config.shortconv_l_cache;
    const hist = if (d_conv > 1) d_conv - 1 else 0;

    const key_cache = s.key_cache orelse return;
    const value_cache = s.value_cache orelse return;

    const conv_proj = allocator.alloc(f32, batch_size * 3 * dim) catch {
        for (0..batch_size) |b| transformerLfm2(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(conv_proj);
    const conv_y = allocator.alloc(f32, batch_size * dim) catch {
        for (0..batch_size) |b| transformerLfm2(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(conv_y);
    const gate_y = allocator.alloc(f32, batch_size * s.n_heads) catch {
        for (0..batch_size) |b| transformerLfm2(ctx, all_tokens[start_pos + b], start_pos + b, false);
        return;
    };
    defer allocator.free(gate_y);

    var x_ins: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var xb_ins: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var xb_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var xb2_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var q_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var k_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var v_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var hb_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var hb2_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var hb_ins: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var proj_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var y_ins: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    var gate_ins: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
    for (0..batch_size) |b| {
        x_ins[b] = s.batch_x[b] orelse return;
        xb_ins[b] = s.batch_xb[b] orelse return;
        xb_outs[b] = s.batch_xb[b] orelse return;
        xb2_outs[b] = s.batch_xb2[b] orelse return;
        q_outs[b] = s.batch_q_arr[b] orelse return;
        k_outs[b] = s.batch_k_arr[b] orelse return;
        v_outs[b] = s.batch_v_arr[b] orelse return;
        hb_outs[b] = s.batch_hb[b] orelse return;
        hb2_outs[b] = s.batch_hb2[b] orelse return;
        hb_ins[b] = s.batch_hb[b] orelse return;
        proj_outs[b] = conv_proj[b * 3 * dim ..][0 .. 3 * dim];
        y_ins[b] = conv_y[b * dim ..][0..dim];
        gate_ins[b] = gate_y[b * s.n_heads ..][0..s.n_heads];
    } //TODO batched prefill is usually faster/more accurate

    const emb = w.token_embedding orelse return;
    const t_embed = prof.now();
    for (0..batch_size) |b| {
        dm.dequantizeRow(ctx, x_ins[b], emb.data_offset + @as(usize, @intCast(all_tokens[start_pos + b])) * emb.row_size, dim, emb.quant_type);
    }
    for (0..batch_size) |b| c.emitCapture(.embed, -1, start_pos + b, x_ins[b]);

    fillRopeBuffers(ctx, start_pos, batch_size);
    prof.mark(&prof.ns[prof.OTHER], t_embed);

    for (0..n_layers) |l| {
        const lw = w.layers[l];
        const is_recr = if (l < config.is_recr.len) config.is_recr[l] else false;

        const t_norm_a = prof.now();
        for (0..batch_size) |b| {
            op.rmsnorm(s.batch_xb[b].?, s.batch_x[b].?, lw.rms_att_weight orelse return, dim, inv_dim, config.rms_norm_eps);
        }
        prof.mark(&prof.ns[prof.NORM], t_norm_a);
        for (0..batch_size) |b| c.emitCapture(.attn_norm, @intCast(l), start_pos + b, s.batch_xb[b].?);

        if (is_recr) {
            const in_proj = lw.ssm_in orelse return;
            const out_proj = lw.ssm_out orelse return;
            const conv_w = lw.ssm_conv1d_w orelse return;
            const state = s.conv_state[l] orelse return;

            const t_gemm_in = prof.now();
            mt.matmulQuantizedBatchExact(ctx, proj_outs[0..batch_size], xb_ins[0..batch_size], in_proj, batch_size);
            prof.mark(&prof.ns[prof.GEMM], t_gemm_in);
            const t_conv = prof.now();
            for (0..batch_size) |b| {
                const proj = proj_outs[b];
                const y = y_ins[b];
                for (0..dim) |ch| {
                    const bx: f32 = proj[ch] * proj[2 * dim + ch];
                    var sum: f32 = 0.0;
                    for (0..hist) |kk| sum += conv_w[ch * d_conv + kk] * state[ch * hist + kk];
                    sum += conv_w[ch * d_conv + hist] * bx;
                    y[ch] = proj[dim + ch] * sum;
                }
                if (hist > 0) {
                    for (0..dim) |ch| {
                        for (0..hist - 1) |i| state[ch * hist + i] = state[ch * hist + i + 1];
                        state[ch * hist + hist - 1] = proj[ch] * proj[2 * dim + ch];
                    }
                }
            }
            prof.mark(&prof.ns[prof.CONV], t_conv);
            const t_gemm_out = prof.now();
            mt.matmulQuantizedBatchExact(ctx, xb2_outs[0..batch_size], y_ins[0..batch_size], out_proj, batch_size);
            prof.mark(&prof.ns[prof.GEMM], t_gemm_out);
        } else {
            const wq = lw.wq orelse return;
            const wk = lw.wk orelse return;
            const wv = lw.wv orelse return;
            const wo = lw.wo orelse return;

            const t_gemm_qkv = prof.now();
            mt.matmulQuantizedBatchExact(ctx, q_outs[0..batch_size], xb_ins[0..batch_size], wq, batch_size);
            mt.matmulQuantizedBatchExact(ctx, k_outs[0..batch_size], xb_ins[0..batch_size], wk, batch_size);
            mt.matmulQuantizedBatchExact(ctx, v_outs[0..batch_size], xb_ins[0..batch_size], wv, batch_size);
            prof.mark(&prof.ns[prof.GEMM], t_gemm_qkv);

            const t_attn = prof.now();
            const q_norm = lw.wq_norm orelse return;
            const k_norm = lw.wk_norm orelse return;
            const rope_cos = s.rope_cos_layer[l] orelse return;
            const rope_sin = s.rope_sin_layer[l] orelse return;
            const l_off = l * s.kv_cache_layer_size;

            var qs: [c.PREFILL_BATCH_SIZE][]const f32 = undefined;
            var attn_outs: [c.PREFILL_BATCH_SIZE][]f32 = undefined;
            for (0..batch_size) |b| {
                qs[b] = q_outs[b];
                attn_outs[b] = xb_outs[b];
            }
            for (0..batch_size) |b| {
                const pos = start_pos + b;
                const q_arr = q_outs[b];
                const k_arr = k_outs[b];
                const v_arr = v_outs[b];

                for (0..s.n_heads) |h| {
                    const seg = q_arr[h * head_size ..][0..head_size];
                    op.rmsnorm(seg, seg, q_norm, head_size, s.inv_head_size, config.rms_norm_eps);
                }
                for (0..n_kv_heads) |h| {
                    const seg = k_arr[h * head_size ..][0..head_size];
                    op.rmsnorm(seg, seg, k_norm, head_size, s.inv_head_size, config.rms_norm_eps);
                }

                const rope_base = b * s.rope_size;
                for (0..s.n_heads) |h| {
                    const base = h * head_size;
                    for (0..half) |i| {
                        const fcr: f32 = rope_cos[rope_base + i];
                        const fci: f32 = rope_sin[rope_base + i];
                        const v0: f32 = q_arr[base + i];
                        const v1: f32 = q_arr[base + i + half];
                        q_arr[base + i] = v0 * fcr - v1 * fci;
                        q_arr[base + i + half] = v0 * fci + v1 * fcr;
                    }
                }
                for (0..n_kv_heads) |h| {
                    const base = h * head_size;
                    for (0..half) |i| {
                        const fcr: f32 = rope_cos[rope_base + i];
                        const fci: f32 = rope_sin[rope_base + i];
                        const v0: f32 = k_arr[base + i];
                        const v1: f32 = k_arr[base + i + half];
                        k_arr[base + i] = v0 * fcr - v1 * fci;
                        k_arr[base + i + half] = v0 * fci + v1 * fcr;
                    }
                }
                for (0..q_dim) |i| q_arr[i] *= attn_scale;

                for (0..n_kv_heads) |h| {
                    const head_off = l_off + h * head_seq_bytes + pos * head_bytes;
                    dm.f32ToF16Cache(k_arr, h * head_size, key_cache, head_off, head_size);
                    dm.f32ToF16Cache(v_arr, h * head_size, value_cache, head_off, head_size);
                }
            }
            if (config.is_lfm3) {
                if (lw.attn_gate) |wg| {
                    mt.matmulQuantizedBatchExact(ctx, gate_ins[0..batch_size], xb_ins[0..batch_size], wg, batch_size);
                    for (0..batch_size) |b| {
                        for (0..s.n_heads) |h| gate_ins[b][h] = 1.0 / (1.0 + @exp(-gate_ins[b][h]));
                    }
                }
            }
            for (0..batch_size) |b| {
                c.emitCapture(.q, @intCast(l), start_pos + b, s.batch_q_arr[b].?);
                c.emitCapture(.k, @intCast(l), start_pos + b, k_outs[b]);
                c.emitCapture(.v, @intCast(l), start_pos + b, v_outs[b]);
            }
            prefillAttention(ctx, qs[0..batch_size], attn_outs[0..batch_size], key_cache, value_cache, l_off, head_seq_bytes, head_bytes, s.n_heads, kv_mul, head_size, if (config.is_lfm3 and l < config.lfm3_is_swa.len and config.lfm3_is_swa[l]) config.lfm3_swa_window else 0, start_pos, batch_size);
            if (config.is_lfm3) {
                if (lw.attn_gate) |_| {
                    for (0..batch_size) |b| {
                        for (0..s.n_heads) |h| {
                            for (0..head_size) |i| attn_outs[b][h * head_size + i] *= gate_ins[b][h];
                        }
                    }
                }
            }
            prof.mark(&prof.ns[prof.ATTN], t_attn);
            const t_gemm_wo = prof.now();
            if (!mt.gemmBatch(ctx, &[_][]const []f32{xb2_outs[0..batch_size]}, &[_]c.QuantizedTensor{wo}, xb_ins[0..batch_size], batch_size)) mt.matmulQuantizedBatchExact(ctx, xb2_outs[0..batch_size], xb_ins[0..batch_size], wo, batch_size);
            prof.mark(&prof.ns[prof.GEMM], t_gemm_wo);
            for (0..batch_size) |b| c.emitCapture(.attn_out, @intCast(l), start_pos + b, xb2_outs[b]);
        }

        const t_norm_b = prof.now();
        if (config.is_lfm3) {
            if (lw.attn_post_norm) |pn| for (0..batch_size) |b| op.rmsnorm(xb2_outs[b], xb2_outs[b], pn, dim, inv_dim, config.rms_norm_eps);
        }
        prof.mark(&prof.ns[prof.NORM], t_norm_b);
        const t_other_a = prof.now();
        for (0..batch_size) |b| op.accum(s.batch_x[b].?, xb2_outs[b], dim);
        for (0..batch_size) |b| c.emitCapture(.res_attn, @intCast(l), start_pos + b, s.batch_x[b].?);
        prof.mark(&prof.ns[prof.OTHER], t_other_a);

        const t_norm_c = prof.now();
        for (0..batch_size) |b| {
            op.rmsnorm(s.batch_xb[b].?, s.batch_x[b].?, lw.rms_ffn_weight orelse return, dim, inv_dim, config.rms_norm_eps);
        }
        prof.mark(&prof.ns[prof.NORM], t_norm_c);
        for (0..batch_size) |b| c.emitCapture(.ffn_norm, @intCast(l), start_pos + b, s.batch_xb[b].?);
        const w1 = lw.w1 orelse return;
        const w3 = lw.w3 orelse return;
        const t_gemm_ffn1 = prof.now();
        if (!mt.gemmBatch(ctx, &[_][]const []f32{ hb_outs[0..batch_size], hb2_outs[0..batch_size] }, &[_]c.QuantizedTensor{ w1, w3 }, xb_ins[0..batch_size], batch_size)) {
            mt.matmulQuantizedBatchExact(ctx, hb_outs[0..batch_size], xb_ins[0..batch_size], w1, batch_size);
            mt.matmulQuantizedBatchExact(ctx, hb2_outs[0..batch_size], xb_ins[0..batch_size], w3, batch_size);
        }
        prof.mark(&prof.ns[prof.GEMM], t_gemm_ffn1);

        var silu = SiluPairTask{ .hb = hb_outs[0..batch_size], .hb2 = hb2_outs[0..batch_size], .hidden = hidden_dim };
        xacc.init(ctx.n_threads);
        const t_silu = prof.now();
        if (!xacc.run(SiluPairTask, batch_size, SiluPairTask.work, &silu)) SiluPairTask.work(&silu, 0, 0, batch_size);
        prof.mark(&prof.ns[prof.SILU], t_silu);
        for (0..batch_size) |b| c.emitCapture(.ffn_h, @intCast(l), start_pos + b, hb_outs[b]);
        const w2 = lw.w2 orelse return;
        const t_gemm_ffn2 = prof.now();
        if (!mt.gemmBatch(ctx, &[_][]const []f32{xb_outs[0..batch_size]}, &[_]c.QuantizedTensor{w2}, hb_ins[0..batch_size], batch_size)) mt.matmulQuantizedBatchExact(ctx, xb_outs[0..batch_size], hb_ins[0..batch_size], w2, batch_size);
        prof.mark(&prof.ns[prof.GEMM], t_gemm_ffn2);
        for (0..batch_size) |b| c.emitCapture(.ffn_out, @intCast(l), start_pos + b, xb_outs[b]);
        const t_norm_d = prof.now();
        if (config.is_lfm3) {
            if (lw.ffn_post_norm) |pn| for (0..batch_size) |b| op.rmsnorm(xb_outs[b], xb_outs[b], pn, dim, inv_dim, config.rms_norm_eps);
        }
        prof.mark(&prof.ns[prof.NORM], t_norm_d);
        const t_other_b = prof.now();
        for (0..batch_size) |b| op.accum(s.batch_x[b].?, xb_outs[b], dim);
        for (0..batch_size) |b| c.emitCapture(.res_ffn, @intCast(l), start_pos + b, s.batch_x[b].?);
        prof.mark(&prof.ns[prof.OTHER], t_other_b);
        if (c.captureStopsAt(l)) break;
    }
}


// ---------------------------------------------------------------- migrated from zig

const log = c.log;

// NOTE SiLU(gate)*up over the FFN hidden dim, parallelised across 4-wide groups. The scalar loop
// ran on one thread and cost ~8% of decode once fastTanh was exact.
const DecodeSilu = struct {
    hb: []f32,
    hb2: []const f32,

    fn work(t: *DecodeSilu, _: usize, start: usize, end: usize) void {
        for (start..end) |q| {
            const hi = q * 4;
            const v0: f32 = t.hb[hi];
            const v1: f32 = t.hb[hi + 1];
            const v2: f32 = t.hb[hi + 2];
            const v3: f32 = t.hb[hi + 3];
            t.hb[hi] = 0.5 * v0 * (1.0 + op.fastTanh(0.5 * v0)) * t.hb2[hi];
            t.hb[hi + 1] = 0.5 * v1 * (1.0 + op.fastTanh(0.5 * v1)) * t.hb2[hi + 1];
            t.hb[hi + 2] = 0.5 * v2 * (1.0 + op.fastTanh(0.5 * v2)) * t.hb2[hi + 2];
            t.hb[hi + 3] = 0.5 * v3 * (1.0 + op.fastTanh(0.5 * v3)) * t.hb2[hi + 3];
        }
    }
};

pub fn transformer(ctx: *c.Context, token: i32, pos: usize, compute_logits: bool) void {
    xacc.setPhase(false); //FIXME: decode= P-cores only (not compute bound)
    const config = ctx.config orelse return;
    if (config.is_qwen35) {
        transformerQwen35(ctx, token, pos, compute_logits); //XXX an .cw end of thinking generation bug we live with (same in llama.cpp)
    } else if (config.is_lfm3) {
        transformerLfm2(ctx, token, pos, compute_logits);
    }
} //MARK: The actual decode steps, prefill comes from tfm.zig

pub fn fillRopeBuffers(ctx: *c.Context, start_pos: usize, batch_size: usize) void {
    const s = ctx.state orelse return;
    const rope_size = s.rope_size;
    const freqs = s.rope_freqs orelse return;
    const cos = s.rope_cos_all orelse return;
    const sin = s.rope_sin_all orelse return;

    for (0..batch_size) |b| {
        const pos: f32 = @floatFromInt(start_pos + b);
        const base = b * rope_size;
        for (0..rope_size) |i| {
            const v = pos * freqs[i];
            cos[base + i] = @cos(v);
            sin[base + i] = @sin(v);
        }
    }

    if (s.rope_freqs_swa) |freqs_swa| {
        const cos_swa = s.rope_cos_swa orelse return;
        const sin_swa = s.rope_sin_swa orelse return;
        for (0..batch_size) |b| {
            const pos: f32 = @floatFromInt(start_pos + b);
            const base = b * rope_size;
            for (0..rope_size) |i| {
                const v = pos * freqs_swa[i];
                cos_swa[base + i] = @cos(v);
                sin_swa[base + i] = @sin(v);
            }
        }
    }
}

// NOTE: - Qwen3.5 decoder: alternating gated delta net (linear) and full attention layers. Full attention uses a fused Q+gate projection, Q/K RMSNorm, RoPE over n_rot dims
pub fn transformerQwen35(ctx: *c.Context, token: i32, pos: usize, compute_logits: bool) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;

    genny.ensureKvCapacity(ctx, pos + 1, ctx.allocator orelse return);

    const dim = s.dim;
    const head_size = config.head_dim;
    const q_dim = s.n_heads * head_size;
    const hidden_dim = s.hidden_dim;
    const n_layers = s.n_layers;
    const n_kv_heads = s.n_kv_heads;
    const inv_dim = s.inv_dim;
    const kv_mul = s.kv_mul;
    const head_bytes = s.head_bytes;
    const head_seq_bytes = s.head_seq_bytes;
    const attn_scale = s.attn_scale;
    const seq_len = s.seq_len;
    const n_rot = if (config.n_rot > 0) config.n_rot else head_size;
    const half = n_rot >> 1;

    const x_arr = s.x orelse return;
    const xb_arr = s.xb orelse return;
    const xb2_arr = s.xb2 orelse return;
    const q_arr = s.q orelse return;
    const k_arr = s.k orelse return;
    const v_arr = s.v orelse return;
    const s_att = s.att orelse return;
    const key_cache = s.key_cache orelse return;
    const value_cache = s.value_cache orelse return;
    const q_cache = s.q_cache orelse return;
    const q_full = s.q_full orelse return;
    const q_gate = s.q_gate orelse return;

    const emb = w.token_embedding orelse return;
    dm.dequantizeRow(ctx, x_arr, emb.data_offset + @as(usize, @intCast(token)) * emb.row_size, dim, emb.quant_type);

    fillRopeBuffers(ctx, pos, 1);

    for (0..n_layers) |l| {
        const lw = w.layers[l];
        const is_recr = (l + 1) % config.full_attn_interval != 0;

        op.rmsnorm(xb_arr, x_arr, lw.rms_att_weight orelse return, dim, inv_dim, config.rms_norm_eps);

        if (is_recr) {
            qwen35GdnLayer(ctx, l, xb_arr, xb2_arr);
        } else {
            const wq = lw.wq orelse return;
            const wk = lw.wk orelse return;
            const wv = lw.wv orelse return;
            const wo = lw.wo orelse return;

            if (!mt.gemv(ctx, &[_][]f32{ q_full, k_arr, v_arr }, &[_]c.QuantizedTensor{ wq, wk, wv }, xb_arr)) {
                if (!mt.matmulFusedK(ctx, &[_][]f32{ q_full, k_arr, v_arr }, &[_]c.QuantizedTensor{ wq, wk, wv }, xb_arr)) {
                    mt.matmulQuantized(ctx, q_full, xb_arr, wq);
                    mt.matmulQuantized(ctx, k_arr, xb_arr, wk);
                    mt.matmulQuantized(ctx, v_arr, xb_arr, wv);
                }
            }

            for (0..s.n_heads) |h| {
                const src = h * 2 * head_size;
                const dst = h * head_size;
                @memcpy(q_arr[dst..][0..head_size], q_full[src..][0..head_size]);
                @memcpy(q_gate[dst..][0..head_size], q_full[src + head_size ..][0..head_size]);
            }

            const q_norm = lw.wq_norm orelse return;
            const k_norm = lw.wk_norm orelse return;
            for (0..s.n_heads) |h| {
                const seg = q_arr[h * head_size ..][0..head_size];
                op.rmsnorm(seg, seg, q_norm, head_size, s.inv_head_size, config.rms_norm_eps);
            }
            for (0..n_kv_heads) |h| {
                const seg = k_arr[h * head_size ..][0..head_size];
                op.rmsnorm(seg, seg, k_norm, head_size, s.inv_head_size, config.rms_norm_eps);
            }

            const rope_cos = s.rope_cos_layer[l] orelse return;
            const rope_sin = s.rope_sin_layer[l] orelse return;
            for (0..s.n_heads) |h| {
                const base = h * head_size;
                for (0..half) |i| {
                    const fcr: f32 = rope_cos[i];
                    const fci: f32 = rope_sin[i];
                    const v0: f32 = q_arr[base + i];
                    const v1: f32 = q_arr[base + i + half];
                    q_arr[base + i] = v0 * fcr - v1 * fci;
                    q_arr[base + i + half] = v0 * fci + v1 * fcr;
                }
            }
            for (0..n_kv_heads) |h| {
                const base = h * head_size;
                for (0..half) |i| {
                    const fcr: f32 = rope_cos[i];
                    const fci: f32 = rope_sin[i];
                    const v0: f32 = k_arr[base + i];
                    const v1: f32 = k_arr[base + i + half];
                    k_arr[base + i] = v0 * fcr - v1 * fci;
                    k_arr[base + i + half] = v0 * fci + v1 * fcr;
                }
            }

            //XXX Attention scale applies to the whole query, not only the rotated dims.
            for (0..q_dim) |i| q_arr[i] *= attn_scale;

            const l_off = l * s.kv_cache_layer_size;
            for (0..n_kv_heads) |h| {
                const head_off = l_off + h * head_seq_bytes + pos * head_bytes;
                dm.f32ToF16Cache(k_arr, h * head_size, key_cache, head_off, head_size);
                dm.f32ToF16Cache(v_arr, h * head_size, value_cache, head_off, head_size);
            }
            dm.f32ToF16Cache(q_arr, 0, q_cache, 0, q_dim);

            attention(ctx, .{
                .q_cache = q_cache,
                .k = key_cache,
                .v = value_cache,
                .att = s_att,
                .out = xb_arr,
                .l_off = l_off,
                .head_seq_bytes = head_seq_bytes,
                .head_bytes = head_bytes,
                .head_size = head_size,
                .kv_mul = kv_mul,
                .seq_len = seq_len,
                .n_heads = s.n_heads,
                .pos = pos,
            });

            for (0..q_dim) |i| {
                const gv: f32 = q_gate[i];
                xb_arr[i] *= 1.0 / (1.0 + op.fastExpf(-gv));
            }
            if (!mt.gemv(ctx, &[_][]f32{xb2_arr}, &[_]c.QuantizedTensor{wo}, xb_arr)) mt.matmulQuantized(ctx, xb2_arr, xb_arr, wo);
        }

        op.accum(x_arr, xb2_arr, dim);

        op.rmsnorm(xb_arr, x_arr, lw.rms_ffn_weight orelse return, dim, inv_dim, config.rms_norm_eps);

        const hb_arr = s.hb orelse return;
        const hb2_arr = s.hb2 orelse return;
        const w1 = lw.w1 orelse return;
        const w3 = lw.w3 orelse return;

        if (!mt.gemv(ctx, &[_][]f32{ hb_arr, hb2_arr }, &[_]c.QuantizedTensor{ w1, w3 }, xb_arr)) {
            if (!mt.matmulFusedK(ctx, &[_][]f32{ hb_arr, hb2_arr }, &[_]c.QuantizedTensor{ w1, w3 }, xb_arr)) {
                mt.matmulQuantized(ctx, hb_arr, xb_arr, w1);
                mt.matmulQuantized(ctx, hb2_arr, xb_arr, w3);
            }
        }

        {
            const nq = hidden_dim >> 2;
            var sk = DecodeSilu{ .hb = hb_arr, .hb2 = hb2_arr };
            xacc.init(ctx.n_threads);
            if (!xacc.run(DecodeSilu, nq, DecodeSilu.work, &sk)) DecodeSilu.work(&sk, 0, 0, nq);
            var hi: usize = nq << 2;
            while (hi < hidden_dim) : (hi += 1) {
                const val: f32 = hb_arr[hi];
                hb_arr[hi] = 0.5 * val * (1.0 + op.fastTanh(0.5 * val)) * hb2_arr[hi];
            }
        }
        const w2 = lw.w2 orelse return;
        if (!mt.gemv(ctx, &[_][]f32{xb_arr}, &[_]c.QuantizedTensor{w2}, hb_arr)) mt.matmulQuantized(ctx, xb_arr, hb_arr, w2);
        if (config.is_lfm3) {
            if (lw.ffn_post_norm) |pn| op.rmsnorm(xb_arr, xb_arr, pn, dim, inv_dim, config.rms_norm_eps);
        }
        op.accum(x_arr, xb_arr, dim);
    }

    const rms_final = w.rms_final_weight orelse return;
    op.rmsnorm(x_arr, x_arr, rms_final, dim, inv_dim, config.rms_norm_eps);

    if (compute_logits) {
        const logits = s.logits orelse blk: {
            const allocator = ctx.allocator orelse return;
            const buf = allocator.alloc(f32, s.vocab_size) catch return;
            s.logits = buf;
            break :blk buf;
        };
        const wcls = w.wcls orelse return;
        if (!mt.gemv(ctx, &[_][]f32{logits}, &[_]c.QuantizedTensor{wcls}, x_arr)) mt.matmulQuantized(ctx, logits, x_arr, wcls);
    }
}

pub fn transformerLfm2(ctx: *c.Context, token: i32, pos: usize, compute_logits: bool) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;

    genny.ensureKvCapacity(ctx, pos + 1, ctx.allocator orelse return);

    const dim = s.dim;
    const head_size = config.head_dim;
    const q_dim = s.n_heads * head_size;
    const hidden_dim = s.hidden_dim;
    const n_layers = s.n_layers;
    const n_kv_heads = s.n_kv_heads;
    const inv_dim = s.inv_dim;
    const kv_mul = s.kv_mul;
    const head_bytes = s.head_bytes;
    const head_seq_bytes = s.head_seq_bytes;
    const attn_scale = s.attn_scale;
    const seq_len = s.seq_len;
    const n_rot = if (config.n_rot > 0) config.n_rot else head_size;
    const half = n_rot >> 1;

    const x_arr = s.x orelse return;
    const xb_arr = s.xb orelse return;
    const xb2_arr = s.xb2 orelse return;
    const q_arr = s.q orelse return;
    const k_arr = s.k orelse return;
    const v_arr = s.v orelse return;
    const s_att = s.att orelse return;
    const key_cache = s.key_cache orelse return;
    const value_cache = s.value_cache orelse return;
    const q_cache = s.q_cache orelse return;

    const emb = w.token_embedding orelse return;
    dm.dequantizeRow(ctx, x_arr, emb.data_offset + @as(usize, @intCast(token)) * emb.row_size, dim, emb.quant_type);

    fillRopeBuffers(ctx, pos, 1);

    for (0..n_layers) |l| {
        const lw = w.layers[l];
        const is_recr = if (l < config.is_recr.len) config.is_recr[l] else false;
        genny.trace("[lfm2] layer {d} recr={}\n", .{ l, is_recr });

        op.rmsnorm(xb_arr, x_arr, lw.rms_att_weight orelse return, dim, inv_dim, config.rms_norm_eps);

        if (is_recr) {
            lfm2ShortconvLayer(ctx, l, xb_arr, xb2_arr);
        } else {
            const wq = lw.wq orelse return;
            const wk = lw.wk orelse return;
            const wv = lw.wv orelse return;
            const wo = lw.wo orelse return;

            if (!mt.gemv(ctx, &[_][]f32{ q_arr, k_arr, v_arr }, &[_]c.QuantizedTensor{ wq, wk, wv }, xb_arr)) {
                if (!mt.matmulFusedK(ctx, &[_][]f32{ q_arr, k_arr, v_arr }, &[_]c.QuantizedTensor{ wq, wk, wv }, xb_arr)) {
                    mt.matmulQuantized(ctx, q_arr, xb_arr, wq);
                    mt.matmulQuantized(ctx, k_arr, xb_arr, wk);
                    mt.matmulQuantized(ctx, v_arr, xb_arr, wv);
                }
            }

            const q_norm = lw.wq_norm orelse return;
            const k_norm = lw.wk_norm orelse return;
            for (0..s.n_heads) |h| {
                const seg = q_arr[h * head_size ..][0..head_size];
                op.rmsnorm(seg, seg, q_norm, head_size, s.inv_head_size, config.rms_norm_eps);
            }
            for (0..n_kv_heads) |h| {
                const seg = k_arr[h * head_size ..][0..head_size];
                op.rmsnorm(seg, seg, k_norm, head_size, s.inv_head_size, config.rms_norm_eps);
            }

            const rope_cos = s.rope_cos_layer[l] orelse return;
            const rope_sin = s.rope_sin_layer[l] orelse return;
            for (0..s.n_heads) |h| {
                const base = h * head_size;
                for (0..half) |i| {
                    const fcr: f32 = rope_cos[i];
                    const fci: f32 = rope_sin[i];
                    const v0: f32 = q_arr[base + i];
                    const v1: f32 = q_arr[base + i + half];
                    q_arr[base + i] = v0 * fcr - v1 * fci;
                    q_arr[base + i + half] = v0 * fci + v1 * fcr;
                }
            }
            for (0..n_kv_heads) |h| {
                const base = h * head_size;
                for (0..half) |i| {
                    const fcr: f32 = rope_cos[i];
                    const fci: f32 = rope_sin[i];
                    const v0: f32 = k_arr[base + i];
                    const v1: f32 = k_arr[base + i + half];
                    k_arr[base + i] = v0 * fcr - v1 * fci;
                    k_arr[base + i + half] = v0 * fci + v1 * fcr;
                }
            }

            for (0..q_dim) |i| q_arr[i] *= attn_scale;
            const l_off = l * s.kv_cache_layer_size;
            for (0..n_kv_heads) |h| {
                const head_off = l_off + h * head_seq_bytes + pos * head_bytes;
                dm.f32ToF16Cache(k_arr, h * head_size, key_cache, head_off, head_size);
                dm.f32ToF16Cache(v_arr, h * head_size, value_cache, head_off, head_size);
            }
            dm.f32ToF16Cache(q_arr, 0, q_cache, 0, q_dim);

            if (config.is_lfm3) {
                if (lw.attn_gate) |wg| {
                    const gate = s.lfm3_gate orelse return;
                    if (!mt.gemv(ctx, &[_][]f32{gate}, &[_]c.QuantizedTensor{wg}, xb_arr)) mt.matmulQuantized(ctx, gate, xb_arr, wg);
                    for (0..s.n_heads) |h| gate[h] = 1.0 / (1.0 + @exp(-gate[h]));
                }
            }

            attention(ctx, .{
                .q_cache = q_cache,
                .k = key_cache,
                .v = value_cache,
                .att = s_att,
                .out = xb_arr,
                .l_off = l_off,
                .window = if (config.is_lfm3 and l < config.lfm3_is_swa.len and config.lfm3_is_swa[l]) config.lfm3_swa_window else 0,
                .head_seq_bytes = head_seq_bytes,
                .head_bytes = head_bytes,
                .head_size = head_size,
                .kv_mul = kv_mul,
                .seq_len = seq_len,
                .n_heads = s.n_heads,
                .pos = pos,
            });

            if (config.is_lfm3) {
                if (lw.attn_gate) |_| {
                    const gate = s.lfm3_gate orelse return;
                    for (0..s.n_heads) |h| {
                        for (0..head_size) |i| xb_arr[h * head_size + i] *= gate[h];
                    }
                }
            }

            if (!mt.gemv(ctx, &[_][]f32{xb2_arr}, &[_]c.QuantizedTensor{wo}, xb_arr)) mt.matmulQuantized(ctx, xb2_arr, xb_arr, wo);
        }

        if (config.is_lfm3) {
            if (lw.attn_post_norm) |pn| op.rmsnorm(xb2_arr, xb2_arr, pn, dim, inv_dim, config.rms_norm_eps);
        }
        op.accum(x_arr, xb2_arr, dim);

        op.rmsnorm(xb_arr, x_arr, lw.rms_ffn_weight orelse return, dim, inv_dim, config.rms_norm_eps);

        const hb_arr = s.hb orelse return;
        const hb2_arr = s.hb2 orelse return;
        const w1 = lw.w1 orelse return;
        const w3 = lw.w3 orelse return;

        if (!mt.gemv(ctx, &[_][]f32{ hb_arr, hb2_arr }, &[_]c.QuantizedTensor{ w1, w3 }, xb_arr)) {
            if (!mt.matmulFusedK(ctx, &[_][]f32{ hb_arr, hb2_arr }, &[_]c.QuantizedTensor{ w1, w3 }, xb_arr)) {
                mt.matmulQuantized(ctx, hb_arr, xb_arr, w1);
                mt.matmulQuantized(ctx, hb2_arr, xb_arr, w3);
            }
        }

        {
            const nq = hidden_dim >> 2;
            var sk = DecodeSilu{ .hb = hb_arr, .hb2 = hb2_arr };
            xacc.init(ctx.n_threads);
            if (!xacc.run(DecodeSilu, nq, DecodeSilu.work, &sk)) DecodeSilu.work(&sk, 0, 0, nq);
            var hi: usize = nq << 2;
            while (hi < hidden_dim) : (hi += 1) {
                const val: f32 = hb_arr[hi];
                hb_arr[hi] = 0.5 * val * (1.0 + op.fastTanh(0.5 * val)) * hb2_arr[hi];
            }
        }
        const w2 = lw.w2 orelse return;
        if (!mt.gemv(ctx, &[_][]f32{xb_arr}, &[_]c.QuantizedTensor{w2}, hb_arr)) mt.matmulQuantized(ctx, xb_arr, hb_arr, w2);
        if (config.is_lfm3) {
            if (lw.ffn_post_norm) |pn| op.rmsnorm(xb_arr, xb_arr, pn, dim, inv_dim, config.rms_norm_eps);
        }
        op.accum(x_arr, xb_arr, dim);
    }

    const rms_final = w.rms_final_weight orelse return;
    op.rmsnorm(x_arr, x_arr, rms_final, dim, inv_dim, config.rms_norm_eps);

    if (compute_logits) {
        const logits = s.logits orelse blk: {
            const allocator = ctx.allocator orelse return;
            const buf = allocator.alloc(f32, s.vocab_size) catch return;
            s.logits = buf;
            break :blk buf;
        };
        const wcls = w.wcls orelse return;
        if (!mt.gemv(ctx, &[_][]f32{logits}, &[_]c.QuantizedTensor{wcls}, x_arr)) mt.matmulQuantized(ctx, logits, x_arr, wcls);
    }
}

pub fn scaleInPlace(v: []f32, factor: f32) void {
    if (factor == 0 or factor == 1) return;
    for (v) |*x| x.* *= factor;
}


pub fn rmsnormBare(x: []f32, size: usize, eps: f32) void {
    var ss: f32 = 0.0;
    for (0..size) |i| ss += x[i] * x[i];
    const inv = 1.0 / @sqrt(ss / @as(f32, @floatFromInt(size)) + eps);
    for (0..size) |i| x[i] *= inv;
}

// ---------------------------------------------------------------- migrated from zig




fn l2normSeg(seg: []f32, eps_n: f32, scale: f32) void {
    const inv_n: f32 = 1.0 / @as(f32, @floatFromInt(seg.len));
    var ss: f32 = 0.0;
    for (seg) |v| ss += v * v;
    const r: f32 = scale / @sqrt(ss * inv_n + eps_n);
    for (seg) |*v| v.* *= r;
}

// NOTE Prefill attention. Every (batch token x head) query row is independent, so the whole thing is parallelised
const AttnJob = struct {
    q: []const []const f32,
    out: []const []f32,
    k_cache: []const u8,
    v_cache: []const u8,
    layer_off: usize,
    head_seq_bytes: usize,
    head_bytes: usize,
    n_heads: usize,
    kv_mul: usize,
    n_batch: usize,
    head_dim: usize,
    window: usize,
    start_pos: usize,
    full: bool,
    end_pos: usize,
    next: std.atomic.Value(usize),
    total: usize,

    fn work(t: *AttnJob, _: usize, _: usize, _: usize) void {
        while (true) {
            const idx = t.next.fetchAdd(1, .monotonic);
            if (idx >= t.total) break;
            // FIXME head-outer / token-inner keeps a KV head's slice flattening context curve tok/s
            t.row(idx % t.n_batch, idx / t.n_batch);
        }
    }

    fn row(t: *AttnJob, b: usize, h: usize) void {
        const hd = t.head_dim;
        const pos = t.start_pos + b;
        const end = if (t.full) t.end_pos else pos;
        const k_base = t.layer_off + (h / t.kv_mul) * t.head_seq_bytes;
        const qseg = t.q[b][h * hd ..][0..hd];
        var q16: [1024]f16 = undefined;
        for (q16[0..hd], qseg) |*d, s| d.* = @floatCast(s);
        const qbytes: []const u8 = std.mem.sliceAsBytes(q16[0..hd]);

        const start = if (t.window > 0 and pos + 1 > t.window) pos + 1 - t.window else 0;
        const out = t.out[b][h * hd ..][0..hd];
        @memset(out, 0.0);
        var m: f32 = -std.math.inf(f32);
        var sum: f32 = 0.0;
        var tt = start;
        while (tt <= end) : (tt += 1) {
            const k_off = k_base + tt * t.head_bytes;
            const sc = dm.dotF16Cache(qbytes, 0, t.k_cache, k_off, hd);
            // NOTE one libm exp per key instead of two. A key that beats the running max
            // contributes p = 1 and rescales the accumulator; otherwise only exp(sc - m) is
            // needed. Bit-identical to the max/alpha form since exp(0) == 1 exactly.
            var p: f32 = undefined;
            if (sc > m) {
                const alpha = expSoft(m - sc);
                sum *= alpha;
                for (out) |*o| o.* *= alpha;
                m = sc;
                p = 1.0;
            } else {
                p = expSoft(sc - m);
            }
            sum += p;
            dm.accumF16Cache(out, 0, t.v_cache, k_off, p, hd);
        }
        const inv = 1.0 / sum;
        for (out) |*o| o.* *= inv;
    }
};

pub fn prefillAttention(ctx: *c.Context, q: []const []const f32, out: []const []f32, k_cache: []const u8, v_cache: []const u8, layer_off: usize, head_seq_bytes: usize, head_bytes: usize, n_heads: usize, kv_mul: usize, head_dim: usize, window: usize, start_pos: usize, batch_size: usize) void {
    prefillAttentionMode(ctx, q, out, k_cache, v_cache, layer_off, head_seq_bytes, head_bytes, n_heads, kv_mul, head_dim, window, start_pos, batch_size, false);
}

// NOTE noncausal full attention: every query reads the whole prompt (System One decision models).
pub fn prefillAttentionFull(ctx: *c.Context, q: []const []const f32, out: []const []f32, k_cache: []const u8, v_cache: []const u8, layer_off: usize, head_seq_bytes: usize, head_bytes: usize, n_heads: usize, kv_mul: usize, head_dim: usize, window: usize, start_pos: usize, batch_size: usize) void {
    prefillAttentionMode(ctx, q, out, k_cache, v_cache, layer_off, head_seq_bytes, head_bytes, n_heads, kv_mul, head_dim, window, start_pos, batch_size, true);
}

pub fn prefillAttentionMode(ctx: *c.Context, q: []const []const f32, out: []const []f32, k_cache: []const u8, v_cache: []const u8, layer_off: usize, head_seq_bytes: usize, head_bytes: usize, n_heads: usize, kv_mul: usize, head_dim: usize, window: usize, start_pos: usize, batch_size: usize, full: bool) void {
    if (batch_size == 0) return;
    // NOTE fp16 vector-FMA + fast-exp kernel; the exact f32/libm path below stays for
    // outputs that must remain bit-identical. Only compiled where fp16 vector ops exist.
    if (comptime op.has_f16_simd) {
        if ((if (ctx.config) |cfg| cfg.fast_kernel else true) and kv_mul != 0) {
            prefillAttentionFast(ctx, q, out, k_cache, v_cache, layer_off, head_seq_bytes, head_bytes, n_heads, kv_mul, head_dim, window, start_pos, batch_size, full);
            return;
        }
    }
    var job = AttnJob{
        .q = q,
        .out = out,
        .k_cache = k_cache,
        .v_cache = v_cache,
        .layer_off = layer_off,
        .head_seq_bytes = head_seq_bytes,
        .head_bytes = head_bytes,
        .n_heads = n_heads,
        .kv_mul = kv_mul,
        .n_batch = batch_size,
        .head_dim = head_dim,
        .window = window,
        .start_pos = start_pos,
        .full = full,
        .end_pos = start_pos + batch_size - 1,
        .next = std.atomic.Value(usize).init(0),
        .total = batch_size * n_heads,
    };
    xacc.init(ctx.n_threads);
    if (!xacc.run(AttnJob, batch_size * n_heads, AttnJob.work, &job)) AttnJob.work(&job, 0, 0, 0);
}

inline fn expSoft(x: f32) f32 {
    return @exp(x);
}

inline fn expFast(x: f32) f32 {
    // Clamp so -inf (the initial softmax max) and large negatives map to ~0 instead of
    // triggering UB in @intFromFloat (which returned +inf and NaN-poisoned the attention).
    const xc = @max(x, -100.0);
    const y = xc * 1.4426950408889634;
    const yi: i32 = @intFromFloat(y);
    const f = y - @as(f32, @floatFromInt(yi));
    const t = f * 0.6931472;
    const p = 1.0 + t * (1.0 + t * (0.5 + t * (0.16666667 + t * (0.04166667 + t * 0.00833333))));
    var e = yi + 127;
    if (e < 1) e = 1;
    if (e > 254) e = 254;
    return p * @as(f32, @bitCast(@as(u32, @intCast(e)) << 23));
}

inline fn dotF16v(q: []const f16, kc: []const u8, off: usize, n: usize) f32 {
    // fp16 vector FMA (vfmaq_f16) with 4 independent accumulators to hide FMA latency
    // (matches llama.cpp's GGML_F16_DOT_ARR = 4 on ARM).
    var acc: [4]@Vector(8, f16) = .{ @splat(0.0), @splat(0.0), @splat(0.0), @splat(0.0) };
    var i: usize = 0;
    const n32 = n & ~@as(usize, 31);
    while (i < n32) : (i += 32) {
        inline for (0..4) |j| {
            const kq: @Vector(8, f16) = @bitCast(kc[off + (i + j * 8) * 2 ..][0..16].*);
            const qq: @Vector(8, f16) = q[i + j * 8 ..][0..8].*;
            acc[j] = acc[j] + qq * kq;
        }
    }
    const n8 = n & ~@as(usize, 7);
    while (i < n8) : (i += 8) {
        const kq: @Vector(8, f16) = @bitCast(kc[off + i * 2 ..][0..16].*);
        const qq: @Vector(8, f16) = q[i..][0..8].*;
        acc[0] = acc[0] + qq * kq;
    }
    const sumv = (acc[0] + acc[1]) + (acc[2] + acc[3]);
    var s: f32 = @reduce(.Add, @as(@Vector(8, f32), @floatCast(sumv)));
    while (i < n) : (i += 1) {
        const kk: f16 = @bitCast(std.mem.readInt(u16, kc[off + i * 2 ..][0..2], .little));
        s += @as(f32, @floatCast(q[i])) * @as(f32, @floatCast(kk));
    }
    return s;
}

inline fn accum16(out: []f16, vc: []const u8, voff: usize, w: f16, n: usize) void {
    // fp16 vector accumulation (vfmaq_f16), like llama.cpp's ggml_vec_mad_f16 on ARM.
    const wv: @Vector(8, f16) = @splat(w);
    var i: usize = 0;
    const n8 = n & ~@as(usize, 7);
    while (i < n8) : (i += 8) {
        const vv: @Vector(8, f16) = @bitCast(vc[voff + i * 2 ..][0..16].*);
        const ov: @Vector(8, f16) = out[i..][0..8].*;
        out[i..][0..8].* = ov + vv * wv;
    }
    while (i < n) : (i += 1) {
        const vv: f16 = @bitCast(std.mem.readInt(u16, vc[voff + i * 2 ..][0..2], .little));
        out[i] = out[i] + w * vv;
    }
}

const FastAttnJob = struct {
    q: []const []const f32,
    out: []const []f32,
    k_cache: []const u8,
    v_cache: []const u8,
    layer_off: usize,
    head_seq_bytes: usize,
    head_bytes: usize,
    n_heads: usize,
    n_kv_heads: usize,
    n_batch: usize,
    head_dim: usize,
    window: usize,
    start_pos: usize,
    full: bool,
    end_pos: usize,
    next: std.atomic.Value(usize),
    total: usize,

    fn work(t: *FastAttnJob, _: usize, _: usize, _: usize) void {
        while (true) {
            const idx = t.next.fetchAdd(1, .monotonic);
            if (idx >= t.total) break;
            // FIXME head-outer / token-inner
            t.row(idx % t.n_batch, idx / t.n_batch);
        }
    }

    fn row(t: *FastAttnJob, b: usize, h: usize) void {
        if (t.head_dim == 64) return t.row64(b, h);
        return t.rowGeneric(b, h);
    }

    // Fast path for head_dim == 64: Q and the value accumulator are held in 8 @Vector(8,f16)
    // registers, so the value accumulate is pure register FMA instead of an L1 load+store per key.
    fn row64(t: *FastAttnJob, b: usize, h: usize) void {
        const pos = t.start_pos + b;
        const end = if (t.full) t.end_pos else pos;
        const k_base = t.layer_off + (h / (t.n_heads / t.n_kv_heads)) * t.head_seq_bytes;
        const qseg = t.q[b][h * 64 ..][0..64];

        var qa: [64]f16 = undefined;
        for (0..64) |i| qa[i] = @floatCast(qseg[i]);
        var qv: [8]@Vector(8, f16) = undefined;
        inline for (0..8) |j| qv[j] = qa[j * 8 ..][0..8].*;

        var acc: [8]@Vector(8, f16) = undefined;
        inline for (0..8) |j| acc[j] = @splat(0.0);

        const start = if (t.window > 0 and pos + 1 > t.window) pos + 1 - t.window else 0;
        const out = t.out[b][h * 64 ..][0..64];

        var m: f32 = -std.math.inf(f32);
        var sum: f32 = 0.0;
        var tt = start;
        
        while (tt + 1 <= end) : (tt += 2) {
            const o0 = k_base + tt * t.head_bytes;
            const o1 = o0 + t.head_bytes;
            const sc0 = dotKey(qv, t.k_cache, o0);
            const sc1 = dotKey(qv, t.k_cache, o1);
            const mn = @max(m, @max(sc0, sc1));
            if (mn > m) {
                const al = expFast(m - mn);
                const av: @Vector(8, f16) = @splat(@as(f16, @floatCast(al)));
                inline for (0..8) |j| acc[j] = acc[j] * av;
                sum *= al;
                m = mn;
            }
            const p0 = expFast(sc0 - m);
            const p1 = expFast(sc1 - m);
            sum += p0 + p1;
            const v0: @Vector(8, f16) = @splat(@as(f16, @floatCast(p0)));
            const v1: @Vector(8, f16) = @splat(@as(f16, @floatCast(p1)));
            inline for (0..8) |j| {
                const b0: @Vector(8, f16) = @bitCast(t.v_cache[o0 + j * 16 ..][0..16].*);
                const b1: @Vector(8, f16) = @bitCast(t.v_cache[o1 + j * 16 ..][0..16].*);
                acc[j] = acc[j] + b0 * v0 + b1 * v1;
            }
        }
        if (tt <= end) {
            const o0 = k_base + tt * t.head_bytes;
            const sc = dotKey(qv, t.k_cache, o0);
            if (sc > m) {
                const al = expFast(m - sc);
                const av: @Vector(8, f16) = @splat(@as(f16, @floatCast(al)));
                inline for (0..8) |j| acc[j] = acc[j] * av;
                sum *= al;
                m = sc;
            }
            const p = expFast(sc - m);
            sum += p;
            const pv: @Vector(8, f16) = @splat(@as(f16, @floatCast(p)));
            inline for (0..8) |j| {
                const vv: @Vector(8, f16) = @bitCast(t.v_cache[o0 + j * 16 ..][0..16].*);
                acc[j] = acc[j] + vv * pv;
            }
        }

        const invv: @Vector(8, f32) = @splat(1.0 / sum);
        inline for (0..8) |j| {
            const f: @Vector(8, f32) = @floatCast(acc[j]);
            out[j * 8 ..][0..8].* = f * invv;
        }
    }

    fn dotKey(qv: [8]@Vector(8, f16), kc: []const u8, off: usize) f32 {
        var a0: @Vector(8, f16) = @splat(0.0);
        var a1: @Vector(8, f16) = @splat(0.0);
        inline for (0..4) |i| {
            const k0: @Vector(8, f16) = @bitCast(kc[off + (2 * i) * 16 ..][0..16].*);
            const k1: @Vector(8, f16) = @bitCast(kc[off + (2 * i + 1) * 16 ..][0..16].*);
            a0 = a0 + qv[2 * i] * k0;
            a1 = a1 + qv[2 * i + 1] * k1;
        }
        return @reduce(.Add, @as(@Vector(8, f32), @floatCast(a0 + a1)));
    }

    fn rowGeneric(t: *FastAttnJob, b: usize, h: usize) void {
        const hd = t.head_dim;
        const pos = t.start_pos + b;
        const end = if (t.full) t.end_pos else pos;
        const k_base = t.layer_off + (h / (t.n_heads / t.n_kv_heads)) * t.head_seq_bytes;
        const qseg = t.q[b][h * hd ..][0..hd];
        var qbuf: [1024]f16 = undefined;
        const qb = qbuf[0..hd];
        for (qb, qseg) |*d, s| d.* = @floatCast(s);

        var vbuf: [1024]f16 = undefined;
        const va = vbuf[0..hd];
        @memset(va, 0.0);

        const start = if (t.window > 0 and pos + 1 > t.window) pos + 1 - t.window else 0;
        const out = t.out[b][h * hd ..][0..hd];
        @memset(out, 0.0);
        var m: f32 = -std.math.inf(f32);
        var sum: f32 = 0.0;
        var tt = start;
        while (tt <= end) : (tt += 1) {
            const k_off = k_base + tt * t.head_bytes;
            const sc = dotF16v(qb, t.k_cache, k_off, hd);
            if (sc > m) {
                const alpha: f16 = @floatCast(expFast(m - sc));
                sum *= @as(f32, @floatCast(alpha));
                const av: @Vector(8, f16) = @splat(alpha);
                var j: usize = 0;
                const n8 = hd & ~@as(usize, 7);
                while (j < n8) : (j += 8) {
                    const ov: @Vector(8, f16) = va[j..][0..8].*;
                    va[j..][0..8].* = ov * av;
                }
                while (j < hd) : (j += 1) va[j] = va[j] * alpha;
                m = sc;
            }
            const p = expFast(sc - m);
            sum += p;
            accum16(va, t.v_cache, k_off, @floatCast(p), hd);
        }
        const inv = 1.0 / sum;
        for (out, va) |*o, v| o.* = @as(f32, @floatCast(v)) * inv;
    }
};

fn prefillAttentionFast(ctx: *c.Context, q: []const []const f32, out: []const []f32, k_cache: []const u8, v_cache: []const u8, layer_off: usize, head_seq_bytes: usize, head_bytes: usize, n_heads: usize, kv_mul: usize, head_dim: usize, window: usize, start_pos: usize, batch_size: usize, full: bool) void {
    if (batch_size == 0 or kv_mul == 0) return;
    const n_kv_heads = n_heads / kv_mul;
    var job = FastAttnJob{
        .q = q,
        .out = out,
        .k_cache = k_cache,
        .v_cache = v_cache,
        .layer_off = layer_off,
        .head_seq_bytes = head_seq_bytes,
        .head_bytes = head_bytes,
        .n_heads = n_heads,
        .n_kv_heads = n_kv_heads,
        .n_batch = batch_size,
        .head_dim = head_dim,
        .window = window,
        .start_pos = start_pos,
        .full = full,
        .end_pos = start_pos + batch_size - 1,
        .next = std.atomic.Value(usize).init(0),
        .total = batch_size * n_heads,
    };
    xacc.init(ctx.n_threads);
    if (!xacc.run(FastAttnJob, batch_size * n_heads, FastAttnJob.work, &job)) FastAttnJob.work(&job, 0, 0, 0);
}

// MARK: - Decode attention: KV cache read as fp16. Softmax is fused into the value accumulation only per-head row is materialized.
pub const DecodeAttnArgs = struct {
    q_cache: []const u8,
    k: []const u8,
    v: []const u8,
    att: []f32,
    out: []f32,
    l_off: usize,
    kv_base: ?usize = null, // per-layer KV base override (Gemma4 caches)
    window: usize = 0, // sliding window in tokens; 0 = full causal
    head_seq_bytes: usize,
    head_bytes: usize,
    head_size: usize,
    kv_mul: usize,
    seq_len: usize,
    n_heads: usize,
    pos: usize,
};

const DecodeAttnTask = struct {
    p: DecodeAttnArgs,
    next: std.atomic.Value(usize) = .init(0),

    fn work(t: *DecodeAttnTask, _: usize, _: usize, _: usize) void {
        const p = t.p;
        while (true) {
            const h = t.next.fetchAdd(1, .monotonic);
            if (h >= p.n_heads) return;
            const k_base = (p.kv_base orelse p.l_off) + (h / p.kv_mul) * p.head_seq_bytes;
            const ao = h * p.seq_len;
            const qo = h * p.head_bytes;
            const start = if (p.window != 0 and p.pos + 1 > p.window) p.pos + 1 - p.window else 0;
            // NOTE fuse the max pass into the score pass, and fold the 1/sum normalization into
            // the value accumulate. Same rounding as before (only fewer passes over att).
            var max_val: f32 = -std.math.inf(f32);
            for (start..p.pos + 1) |tt| {
                const sc = dm.dotF16Cache(p.q_cache, qo, p.k, k_base + tt * p.head_bytes, p.head_size);
                p.att[ao + tt] = sc;
                if (sc > max_val) max_val = sc;
            }
            var exp_sum: f32 = 0.0;
            for (ao + start..ao + p.pos + 1) |i| {
                const e: f32 = expSoft(p.att[i] - max_val);
                p.att[i] = e;
                exp_sum += e;
            }
            const inv_sum: f32 = 1.0 / exp_sum;
            const xo = h * p.head_size;
            @memset(p.out[xo..][0..p.head_size], 0.0);
            for (start..p.pos + 1) |tt| dm.accumF16Cache(p.out, xo, p.v, k_base + tt * p.head_bytes, p.att[ao + tt] * inv_sum, p.head_size);
        }
    }
};

pub fn attention(ctx: *c.Context, p: DecodeAttnArgs) void {
    var t = DecodeAttnTask{ .p = p };
    xacc.init(ctx.n_threads);
    if (!xacc.run(DecodeAttnTask, p.n_heads, DecodeAttnTask.work, &t)) DecodeAttnTask.work(&t, 0, 0, 0);
}

pub fn qwen35GdnLayer(ctx: *c.Context, l: usize, x_in: []const f32, out: []f32) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;
    const lw = w.layers[l];
    const value_dim = config.ssm_d_inner;

    const qkv = s.gdn_qkv orelse return;
    const z_buf = s.gdn_z orelse return;
    const beta = s.gdn_beta orelse return;
    const alpha = s.gdn_alpha orelse return;
    const gdn_out = s.gdn_out orelse return;

    const wqkv = lw.ssm_qkv orelse return;
    const wgate = lw.ssm_gate orelse return;
    const wbeta = lw.ssm_beta orelse return;
    const walpha = lw.ssm_alpha orelse return;
    const ssm_out = lw.ssm_out orelse return;

    if (!mt.gemv(ctx, &[_][]f32{ qkv, z_buf, beta, alpha }, &[_]c.QuantizedTensor{ wqkv, wgate, wbeta, walpha }, x_in)) {
        mt.matmulQuantized(ctx, qkv, x_in, wqkv);
        mt.matmulQuantized(ctx, z_buf, x_in, wgate);
        mt.matmulQuantized(ctx, beta, x_in, wbeta);
        mt.matmulQuantized(ctx, alpha, x_in, walpha);
    }

    qwen35GdnCore(ctx, l, qkv, z_buf, beta, alpha, gdn_out); // TODO Qwen3.5 gated delta net (linear attention) layer from llama.cpp

    if (!mt.gemv(ctx, &[_][]f32{out}, &[_]c.QuantizedTensor{ssm_out}, gdn_out[0..value_dim])) mt.matmulQuantized(ctx, out, gdn_out[0..value_dim], ssm_out);
}

// NOTE GDN tasks for Qwen 3.5 .. head is parallelizable
const GdnHeadTask = struct {
    state: []f32,
    q_buf: []const f32,
    k_buf: []const f32,
    v_buf: []const f32,
    gdn_out: []f32,
    z_buf: []const f32,
    beta: []const f32,
    g_buf: []const f32,
    ssm_norm: []const f32,
    head_k_dim: usize,
    head_v_dim: usize,
    n_k_heads: usize,
    eps: f32,
    next: std.atomic.Value(usize),
    total: usize,

    fn work(t: *GdnHeadTask, _: usize, _: usize, _: usize) void {
        while (true) {
            const h = t.next.fetchAdd(1, .monotonic);
            if (h >= t.total) break;
            t.head(h);
        }
    }

    fn head(t: *GdnHeadTask, h: usize) void {
        const head_k_dim = t.head_k_dim;
        const head_v_dim = t.head_v_dim;
        var delta: [1024]f32 = undefined;
        const q_scale: f32 = 1.0 / @sqrt(@as(f32, @floatFromInt(head_v_dim)));
        const vd8 = head_v_dim & ~@as(usize, 7);
        const kh = h % t.n_k_heads;
        const k_seg = t.k_buf[kh * head_k_dim ..][0..head_k_dim];
        const q_seg = t.q_buf[kh * head_k_dim ..][0..head_k_dim];

        const st = t.state[h * head_k_dim * head_v_dim ..][0 .. head_k_dim * head_v_dim];
        const vbase = h * head_v_dim;
        const b = t.beta[h];

        const g: f32 = @exp(t.g_buf[h]);
        {
            const gv: @Vector(8, f32) = @splat(g);
            var i: usize = 0;
            const n = st.len;
            const n8 = n & ~@as(usize, 7);
            while (i < n8) : (i += 8) st[i..][0..8].* = st[i..][0..8].* * gv;
            while (i < n) : (i += 1) st[i] *= g;
        }

        for (0..head_v_dim) |j| delta[j] = 0.0;
        for (0..head_k_dim) |i| {
            const col = st[i * head_v_dim ..][0..head_v_dim];
            const kv: @Vector(8, f32) = @splat(k_seg[i]);
            var j: usize = 0;
            while (j < vd8) : (j += 8) delta[j..][0..8].* = delta[j..][0..8].* + col[j..][0..8].* * kv;
            while (j < head_v_dim) : (j += 1) delta[j] += col[j] * k_seg[i];
        }
        for (0..head_v_dim) |j| delta[j] = (t.v_buf[vbase + j] - delta[j]) * b;

        for (0..head_k_dim) |i| {
            const col = st[i * head_v_dim ..][0..head_v_dim];
            const kv: @Vector(8, f32) = @splat(k_seg[i]);
            var j: usize = 0;
            while (j < vd8) : (j += 8) col[j..][0..8].* = col[j..][0..8].* + delta[j..][0..8].* * kv;
            while (j < head_v_dim) : (j += 1) col[j] += delta[j] * k_seg[i];
        }

        for (0..head_v_dim) |j| t.gdn_out[vbase + j] = 0.0;
        for (0..head_k_dim) |i| {
            const col = st[i * head_v_dim ..][0..head_v_dim];
            const qv: @Vector(8, f32) = @splat(q_seg[i]);
            var j: usize = 0;
            while (j < vd8) : (j += 8) {
                t.gdn_out[vbase + j ..][0..8].* = t.gdn_out[vbase + j ..][0..8].* + col[j..][0..8].* * qv;
            }
            while (j < head_v_dim) : (j += 1) t.gdn_out[vbase + j] += col[j] * q_seg[i];
        }
        for (0..head_v_dim) |j| t.gdn_out[vbase + j] *= q_scale;

        const inv_hv: f32 = 1.0 / @as(f32, @floatFromInt(head_v_dim));
        const seg = t.gdn_out[vbase..][0..head_v_dim];
        op.rmsnorm(seg, seg, t.ssm_norm, head_v_dim, inv_hv, t.eps);
        for (0..head_v_dim) |j| {
            const z = t.z_buf[vbase + j];
            seg[j] *= z / (1.0 + op.fastExpf(-z));
        }
    }
};

fn qwen35GdnCore(ctx: *c.Context, l: usize, qkv: []const f32, z_buf: []const f32, beta: []f32, alpha: []const f32, gdn_out: []f32) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;
    const lw = w.layers[l];

    const d_conv = config.ssm_d_conv;
    const head_k_dim = config.ssm_d_state;
    const n_k_heads = config.ssm_n_group;
    const n_v_heads = config.ssm_dt_rank;
    const value_dim = config.ssm_d_inner;
    const head_v_dim = if (n_v_heads > 0) value_dim / n_v_heads else value_dim;
    const key_dim = head_k_dim * n_k_heads;
    const conv_dim = 2 * key_dim + value_dim;

    const conv_out = s.gdn_conv_out orelse return;
    const q_buf = s.gdn_q orelse return;
    const k_buf = s.gdn_k orelse return;
    const v_buf = s.gdn_v orelse return;
    const g_buf = s.gdn_g orelse return;
    _ = s.gdn_delta orelse return;
    const conv_state = s.gdn_conv_state[l] orelse return;
    const state = s.gdn_state[l] orelse return;
    const conv_w = lw.ssm_conv1d_w orelse return;
    const dt_b = lw.ssm_dt_b orelse return;
    const a_param = lw.ssm_a orelse return;
    const ssm_norm = lw.ssm_norm orelse return;

    for (0..n_v_heads) |h| {
        beta[h] = 1.0 / (1.0 + op.fastExpf(-beta[h]));
        const av: f32 = alpha[h] + dt_b[h];
        const sp: f32 = if (av > 20.0) av else @log(1.0 + @exp(av));
        g_buf[h] = sp * a_param[h];
    } // NOTE GDN recurrence over the projected qkv/gate/beta/alpha for one token. This is key for accuracy/speed.

    const hist = d_conv - 1;
    for (0..conv_dim) |ch| {
        var sum: f32 = 0.0;
        for (0..hist) |kk| {
            sum += conv_w[ch * d_conv + kk] * conv_state[ch * hist + kk];
        }
        sum += conv_w[ch * d_conv + hist] * qkv[ch];
        conv_out[ch] = sum;
    }
    for (0..conv_dim) |ch| {
        const val: f32 = conv_out[ch];
        conv_out[ch] = val / (1.0 + op.fastExpf(-val));
    }
    if (hist > 0) {
        for (0..conv_dim) |ch| {
            for (0..hist - 1) |i| {
                conv_state[ch * hist + i] = conv_state[ch * hist + i + 1];
            }
            conv_state[ch * hist + hist - 1] = qkv[ch];
        }
    }

    for (0..key_dim) |i| q_buf[i] = conv_out[i];
    for (0..key_dim) |i| k_buf[i] = conv_out[key_dim + i];
    for (0..value_dim) |i| v_buf[i] = conv_out[2 * key_dim + i];

    const inv_kd: f32 = 1.0 / @as(f32, @floatFromInt(head_k_dim));
    const scale_kd: f32 = 1.0 / @sqrt(@as(f32, @floatFromInt(head_k_dim)));
    const eps_n: f32 = config.rms_norm_eps * inv_kd;
    for (0..n_k_heads) |h| {
        l2normSeg(q_buf[h * head_k_dim ..][0..head_k_dim], eps_n, scale_kd);
    }
    for (0..n_k_heads) |h| {
        l2normSeg(k_buf[h * head_k_dim ..][0..head_k_dim], eps_n, scale_kd);
    }

    var task = GdnHeadTask{
        .state = state,
        .q_buf = q_buf,
        .k_buf = k_buf,
        .v_buf = v_buf,
        .gdn_out = gdn_out,
        .z_buf = z_buf,
        .beta = beta,
        .g_buf = g_buf,
        .ssm_norm = ssm_norm,
        .head_k_dim = head_k_dim,
        .head_v_dim = head_v_dim,
        .n_k_heads = n_k_heads,
        .eps = config.rms_norm_eps,
        .next = std.atomic.Value(usize).init(0),
        .total = n_v_heads,
    };
    xacc.init(ctx.n_threads);
    if (!xacc.run(GdnHeadTask, n_v_heads, GdnHeadTask.work, &task)) GdnHeadTask.work(&task, 0, 0, n_v_heads);
}

// NOTE Batched GDN uses two parallel regions per layer instead of one dispatch per token: (1) depthwise conv1d + sigmoid + q/k l2-norm over head-sized channel blocks for every token, then (2) the delta-rule recurrence per value-head for every token. The conv state stays race-free because each channel block is owned by exactly one unit.
const GdnConvTask = struct {
    qkv_b: []const []const f32,
    conv_out: []f32,
    conv_w: []const f32,
    conv_state: []f32,
    d_conv: usize,
    head_k_dim: usize,
    head_v_dim: usize,
    n_k_heads: usize,
    key_dim: usize,
    conv_dim: usize,
    batch_size: usize,
    eps_n: f32,
    scale_kd: f32,

    fn work(t: *GdnConvTask, _: usize, start: usize, end: usize) void {
        for (start..end) |u| t.unit(u);
    }

    fn unit(t: *GdnConvTask, u: usize) void {
        var ch_start: usize = undefined;
        var ch_len: usize = undefined;
        var is_qk = false;
        if (u < t.n_k_heads) {
            ch_start = u * t.head_k_dim;
            ch_len = t.head_k_dim;
            is_qk = true;
        } else if (u < 2 * t.n_k_heads) {
            ch_start = t.key_dim + (u - t.n_k_heads) * t.head_k_dim;
            ch_len = t.head_k_dim;
            is_qk = true;
        } else {
            ch_start = 2 * t.key_dim + (u - 2 * t.n_k_heads) * t.head_v_dim;
            ch_len = t.head_v_dim;
        }
        const hist = t.d_conv - 1;
        for (0..t.batch_size) |b| {
            const qkv = t.qkv_b[b];
            const outb = t.conv_out[b * t.conv_dim ..];
            for (ch_start..ch_start + ch_len) |ch| {
                const cw = t.conv_w[ch * t.d_conv ..];
                const cs = t.conv_state[ch * hist ..];
                var sum: f32 = cw[hist] * qkv[ch];
                for (0..hist) |kk| sum += cw[kk] * cs[kk];
                outb[ch] = sum / (1.0 + op.fastExpf(-sum));
                if (hist > 0) {
                    for (0..hist - 1) |i| cs[i] = cs[i + 1];
                    cs[hist - 1] = qkv[ch];
                }
            }
            if (is_qk) l2normSeg(outb[ch_start..][0..ch_len], t.eps_n, t.scale_kd);
        }
    }
};

const GdnRecurTask = struct {
    conv_out: []const f32,
    z_b: []const []const f32,
    gout: []const []f32,
    beta_b: []const []const f32,
    alpha_b: []const []const f32,
    state: []f32,
    dt_b: []const f32,
    a_param: []const f32,
    ssm_norm: []const f32,
    head_k_dim: usize,
    head_v_dim: usize,
    n_k_heads: usize,
    key_dim: usize,
    conv_dim: usize,
    batch_size: usize,
    eps: f32,
    next: std.atomic.Value(usize),
    total: usize,

    fn work(t: *GdnRecurTask, _: usize, _: usize, _: usize) void {
        while (true) {
            const h = t.next.fetchAdd(1, .monotonic);
            if (h >= t.total) break;
            t.head(h);
        }
    }

    fn head(t: *GdnRecurTask, h: usize) void {
        const head_k_dim = t.head_k_dim;
        const head_v_dim = t.head_v_dim;
        var delta: [1024]f32 = undefined;
        const q_scale: f32 = 1.0 / @sqrt(@as(f32, @floatFromInt(head_v_dim)));
        const vd8 = head_v_dim & ~@as(usize, 7);
        const kh = h % t.n_k_heads;
        const vbase = h * head_v_dim;
        const st = t.state[h * head_k_dim * head_v_dim ..][0 .. head_k_dim * head_v_dim];
        for (0..t.batch_size) |b| {
            const conv = t.conv_out[b * t.conv_dim ..];
            const k_seg = conv[t.key_dim + kh * head_k_dim ..][0..head_k_dim];
            const q_seg = conv[kh * head_k_dim ..][0..head_k_dim];
            const v_seg = conv[2 * t.key_dim + vbase ..][0..head_v_dim];
            const beta: f32 = 1.0 / (1.0 + op.fastExpf(-t.beta_b[b][h]));
            const av: f32 = t.alpha_b[b][h] + t.dt_b[h];
            const sp: f32 = if (av > 20.0) av else @log(1.0 + @exp(av));
            const g: f32 = @exp(sp * t.a_param[h]);

            const gv: @Vector(8, f32) = @splat(g);
            var i: usize = 0;
            const n = st.len;
            const n8 = n & ~@as(usize, 7);
            while (i < n8) : (i += 8) st[i..][0..8].* = st[i..][0..8].* * gv;
            while (i < n) : (i += 1) st[i] *= g;

            for (0..head_v_dim) |j| delta[j] = 0.0;
            for (0..head_k_dim) |ki| {
                const col = st[ki * head_v_dim ..][0..head_v_dim];
                const kv: @Vector(8, f32) = @splat(k_seg[ki]);
                var j: usize = 0;
                while (j < vd8) : (j += 8) delta[j..][0..8].* = delta[j..][0..8].* + col[j..][0..8].* * kv;
                while (j < head_v_dim) : (j += 1) delta[j] += col[j] * k_seg[ki];
            }
            for (0..head_v_dim) |j| delta[j] = (v_seg[j] - delta[j]) * beta;

            for (0..head_k_dim) |ki| {
                const col = st[ki * head_v_dim ..][0..head_v_dim];
                const kv: @Vector(8, f32) = @splat(k_seg[ki]);
                var j: usize = 0;
                while (j < vd8) : (j += 8) col[j..][0..8].* = col[j..][0..8].* + delta[j..][0..8].* * kv;
                while (j < head_v_dim) : (j += 1) col[j] += delta[j] * k_seg[ki];
            }

            const out = t.gout[b];
            const oseg = out[vbase..][0..head_v_dim];
            for (0..head_v_dim) |j| oseg[j] = 0.0;
            for (0..head_k_dim) |ki| {
                const col = st[ki * head_v_dim ..][0..head_v_dim];
                const qv: @Vector(8, f32) = @splat(q_seg[ki]);
                var j: usize = 0;
                while (j < vd8) : (j += 8) oseg[j..][0..8].* = oseg[j..][0..8].* + col[j..][0..8].* * qv;
                while (j < head_v_dim) : (j += 1) oseg[j] += col[j] * q_seg[ki];
            }
            for (0..head_v_dim) |j| oseg[j] *= q_scale;

            const inv_hv: f32 = 1.0 / @as(f32, @floatFromInt(head_v_dim));
            op.rmsnorm(oseg, oseg, t.ssm_norm, head_v_dim, inv_hv, t.eps);
            for (0..head_v_dim) |j| {
                const z = t.z_b[b][vbase + j];
                oseg[j] *= z / (1.0 + op.fastExpf(-z));
            }
        }
    }
};

pub fn qwen35GdnBatch(ctx: *c.Context, l: usize, qkv_b: []const []const f32, z_b: []const []const f32, beta_b: []const []const f32, alpha_b: []const []const f32, out_b: []const []f32, conv_out: []f32, batch_size: usize) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;
    const lw = w.layers[l];

    const head_k_dim = config.ssm_d_state;
    const n_k_heads = config.ssm_n_group;
    const n_v_heads = config.ssm_dt_rank;
    const value_dim = config.ssm_d_inner;
    const head_v_dim = if (n_v_heads > 0) value_dim / n_v_heads else value_dim;
    const key_dim = head_k_dim * n_k_heads;
    const conv_dim = 2 * key_dim + value_dim;

    const conv_state = s.gdn_conv_state[l] orelse return;
    const state = s.gdn_state[l] orelse return;
    const conv_w = lw.ssm_conv1d_w orelse return;
    const dt_b = lw.ssm_dt_b orelse return;
    const a_param = lw.ssm_a orelse return;
    const ssm_norm = lw.ssm_norm orelse return;
    const inv_kd: f32 = 1.0 / @as(f32, @floatFromInt(head_k_dim));

    xacc.init(ctx.n_threads);
    var conv_task = GdnConvTask{
        .qkv_b = qkv_b,
        .conv_out = conv_out,
        .conv_w = conv_w,
        .conv_state = conv_state,
        .d_conv = config.ssm_d_conv,
        .head_k_dim = head_k_dim,
        .head_v_dim = head_v_dim,
        .n_k_heads = n_k_heads,
        .key_dim = key_dim,
        .conv_dim = conv_dim,
        .batch_size = batch_size,
        .eps_n = config.rms_norm_eps * inv_kd,
        .scale_kd = 1.0 / @sqrt(@as(f32, @floatFromInt(head_k_dim))),
    };
    const n_conv_units = 2 * n_k_heads + n_v_heads;
    if (!xacc.run(GdnConvTask, n_conv_units, GdnConvTask.work, &conv_task)) GdnConvTask.work(&conv_task, 0, 0, n_conv_units);

    var recur_task = GdnRecurTask{
        .conv_out = conv_out,
        .z_b = z_b,
        .gout = out_b,
        .beta_b = beta_b,
        .alpha_b = alpha_b,
        .state = state,
        .dt_b = dt_b,
        .a_param = a_param,
        .ssm_norm = ssm_norm,
        .head_k_dim = head_k_dim,
        .head_v_dim = head_v_dim,
        .n_k_heads = n_k_heads,
        .key_dim = key_dim,
        .conv_dim = conv_dim,
        .batch_size = batch_size,
        .eps = config.rms_norm_eps,
        .next = std.atomic.Value(usize).init(0),
        .total = n_v_heads,
    };
    if (!xacc.run(GdnRecurTask, n_v_heads, GdnRecurTask.work, &recur_task)) GdnRecurTask.work(&recur_task, 0, 0, n_v_heads);
}

pub fn lfm2ShortconvLayer(ctx: *c.Context, l: usize, x_in: []const f32, out: []f32) void {
    const config = ctx.config orelse return;
    const w = ctx.weights orelse return;
    const s = ctx.state orelse return;
    const lw = w.layers[l];

    const dim = config.dim;
    const d_conv = config.shortconv_l_cache;
    const hist = if (d_conv > 1) d_conv - 1 else 0;

    const in_proj = lw.ssm_in orelse return;
    const out_proj = lw.ssm_out orelse return;
    const conv_w = lw.ssm_conv1d_w orelse return;
    const state = s.conv_state[l] orelse return;

    const bcx = s.ssm_proj_buf orelse return;
    const y = s.ssm_y_buf orelse return;

    if (!mt.gemv(ctx, &[_][]f32{bcx[0 .. 3 * dim]}, &[_]c.QuantizedTensor{in_proj}, x_in)) mt.matmulQuantized(ctx, bcx[0 .. 3 * dim], x_in, in_proj);

    for (0..dim) |ch| {
        const bx: f32 = bcx[ch] * bcx[2 * dim + ch];
        var sum: f32 = 0.0;
        for (0..hist) |kk| sum += conv_w[ch * d_conv + kk] * state[ch * hist + kk];
        sum += conv_w[ch * d_conv + hist] * bx;
        y[ch] = bcx[dim + ch] * sum;
    }
    if (hist > 0) {
        for (0..dim) |ch| {
            for (0..hist - 1) |i| state[ch * hist + i] = state[ch * hist + i + 1];
            state[ch * hist + hist - 1] = bcx[ch] * bcx[2 * dim + ch];
        }
    } // NOTE LFM2 short convolution block: in_proj -> (b, c, x); bx = b*x; causal conv over (history ++ bx); y = c * silu(conv); out_proj.

    if (!mt.gemv(ctx, &[_][]f32{out[0..dim]}, &[_]c.QuantizedTensor{out_proj}, y)) mt.matmulQuantized(ctx, out[0..dim], y, out_proj);
}
