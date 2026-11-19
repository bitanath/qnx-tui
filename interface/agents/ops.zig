const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");
const dm = @import("dequant.zig");
const mt = @import("mats.zig");
const hyper = @import("accelerator.zig");

// FIXME fp16 vector FMA exists only on aarch64 (fullfp16) and x86 (AVX512-FP16).
pub const has_f16_simd = switch (builtin.cpu.arch) {
    .aarch64 => std.Target.aarch64.featureSetHas(builtin.cpu.features, .fullfp16),
    .x86_64 => std.Target.x86.featureSetHas(builtin.cpu.features, .avx512fp16),
    else => false,
};

const ReadState = struct {
    data: []const u8,
    pos: usize = 0,
};

fn readU8(rs: *ReadState) u8 {
    const val = rs.data[rs.pos];
    rs.pos += 1;
    return val;
}

fn readU16(rs: *ReadState) u16 {
    const val = std.mem.readInt(u16, rs.data[rs.pos..][0..2], .little);
    rs.pos += 2;
    return val;
}

fn readU32(rs: *ReadState) u32 {
    const val = std.mem.readInt(u32, rs.data[rs.pos..][0..4], .little);
    rs.pos += 4;
    return val;
}

fn readU64(rs: *ReadState) u64 {
    const val = std.mem.readInt(u64, rs.data[rs.pos..][0..8], .little);
    rs.pos += 8;
    return val;
}

fn readI8(rs: *ReadState) i8 {
    const val: i8 = @bitCast(rs.data[rs.pos]);
    rs.pos += 1;
    return val;
}

fn readI16(rs: *ReadState) i16 {
    const val = std.mem.readInt(i16, rs.data[rs.pos..][0..2], .little);
    rs.pos += 2;
    return val;
}

fn readI32(rs: *ReadState) i32 {
    const val = std.mem.readInt(i32, rs.data[rs.pos..][0..4], .little);
    rs.pos += 4;
    return val;
}

fn readI64(rs: *ReadState) i64 {
    const val = std.mem.readInt(i64, rs.data[rs.pos..][0..8], .little);
    rs.pos += 8;
    return val;
}

fn readF32(rs: *ReadState) f32 {
    const bits = std.mem.readInt(u32, rs.data[rs.pos..][0..4], .little);
    rs.pos += 4;
    return @bitCast(bits);
}

fn readF64(rs: *ReadState) f64 {
    const bits = std.mem.readInt(u64, rs.data[rs.pos..][0..8], .little);
    rs.pos += 8;
    return @bitCast(bits);
}

fn readString(rs: *ReadState, allocator: std.mem.Allocator) ![]const u8 {
    const len: usize = @intCast(readU64(rs));
    if (len == 0 or len > 1_000_000) return error.InvalidStringLength;
    const str = try allocator.alloc(u8, len);
    @memcpy(str, rs.data[rs.pos..][0..len]);
    rs.pos += len;
    return str;
}

pub fn fastTanh(x: f32) f32 {
    return std.math.tanh(x);
}

pub fn fastExpf(x: f32) f32 {
    return @exp(x);
}

pub fn rmsnorm(out: []f32, x: []const f32, w: []const f32, size: usize, inv_size: f32, eps: f32) void {
    const inv = if (inv_size == 0) 1.0 / @as(f32, @floatFromInt(size)) else inv_size;
    var ss: f32 = 0.0;
    const size8 = size & ~@as(usize, 7);
    var i: usize = 0;
    while (i < size8) : (i += 8) {
        const xv: @Vector(8, f32) = x[i..][0..8].*;
        const fv: @Vector(8, f32) = xv * xv;
        ss += @reduce(.Add, fv);
    }
    while (i < size) : (i += 1) {
        const v: f32 = x[i];
        ss += v * v;
    }
    ss = 1.0 / @sqrt(ss * inv + eps);
    const ssv: @Vector(8, f32) = @splat(ss);
    i = 0;
    while (i < size8) : (i += 8) {
        out[i..][0..8].* = w[i..][0..8].* * ssv * x[i..][0..8].*;
    }
    while (i < size) : (i += 1) {
        out[i] = w[i] * ss * x[i];
    }
}

pub fn accum(a: []f32, b: []const f32, size: usize) void {
    const size8 = size & ~@as(usize, 7);
    var i: usize = 0;
    while (i < size8) : (i += 8) {
        var a_vec: @Vector(8, f32) = a[i..][0..8].*;
        const b_vec: @Vector(8, f32) = b[i..][0..8].*;
        a_vec += b_vec;
        a[i..][0..8].* = a_vec;
    }
    while (i < size) : (i += 1) {
        a[i] += b[i];
    }
}

fn skipGGUFValue(rs: *ReadState, gg_type: c.GGUF_TYPE) void {
    switch (gg_type) {
        .UINT8, .INT8, .BOOL => rs.pos += 1,
        .UINT16, .INT16 => rs.pos += 2,
        .UINT32, .INT32, .FLOAT32 => rs.pos += 4,
        .UINT64, .INT64, .FLOAT64 => rs.pos += 8,
        .STRING => {
            const slen: usize = @intCast(readU64(rs));
            rs.pos += slen;
        },
        .ARRAY => {
            const arr_type: c.GGUF_TYPE = @enumFromInt(readU32(rs));
            const arr_len: usize = @intCast(readU64(rs));
            switch (arr_type) {
                .UINT8, .INT8, .BOOL => rs.pos += arr_len,
                .UINT16, .INT16 => rs.pos += arr_len * 2,
                .UINT32, .INT32, .FLOAT32 => rs.pos += arr_len * 4,
                .UINT64, .INT64, .FLOAT64 => rs.pos += arr_len * 8,
                .STRING => {
                    for (0..arr_len) |_| {
                        const slen: usize = @intCast(readU64(rs));
                        rs.pos += slen;
                    }
                },
                else => {},
            }
        },
        else => {},
    }
}

fn readNumericGGUFValue(rs: *ReadState, gg_type: c.GGUF_TYPE) f64 {
    return switch (gg_type) {
        .UINT8 => @floatFromInt(readU8(rs)),
        .INT8 => @floatFromInt(readI8(rs)),
        .UINT16 => @floatFromInt(readU16(rs)),
        .INT16 => @floatFromInt(readI16(rs)),
        .UINT32 => @floatFromInt(readU32(rs)),
        .INT32 => @floatFromInt(readI32(rs)),
        .FLOAT32 => readF32(rs),
        .BOOL => if (readU8(rs) != 0) 1.0 else 0.0,
        .UINT64 => @floatFromInt(readU64(rs)),
        .INT64 => @floatFromInt(readI64(rs)),
        .FLOAT64 => readF64(rs),
        else => 0.0,
    };
}

pub fn parseGGUF(allocator: std.mem.Allocator, data: []const u8) !c.GGUFMetadata {
    var rs = ReadState{ .data = data };
    var gguf = c.GGUFMetadata.init(allocator);

    const magic = readU32(&rs);
    if (magic != c.GGUF_MAGIC) return error.InvalidGGUFMagic;

    _ = readU32(&rs);
    const n_tensors: usize = @intCast(readU64(&rs));
    const n_kv: usize = @intCast(readU64(&rs));

    var p: usize = 0;
    var si: usize = 0;
    while (si < n_kv) : (si += 1) {
        const key = try readString(&rs, allocator);
        const value_type: c.GGUF_TYPE = @enumFromInt(readU32(&rs));

        if (c.shouldSkipKey(key)) {
            skipGGUFValue(&rs, value_type);
            continue;
        }

        if (value_type == .STRING) {
            const val = try readString(&rs, allocator);
            try gguf.string_meta.put(key, val);
        } else if (value_type == .ARRAY) {
            const arr_type: c.GGUF_TYPE = @enumFromInt(readU32(&rs));
            const arr_len: usize = @intCast(readU64(&rs));
            if (std.mem.endsWith(u8, key, ".attention.sliding_window_pattern")) {
                const pat = try allocator.alloc(u32, arr_len);
                const esz: usize = switch (arr_type) {
                    .BOOL, .UINT8, .INT8 => 1,
                    .UINT16, .INT16 => 2,
                    else => 4,
                };
                for (0..arr_len) |ti| {
                    pat[ti] = switch (esz) {
                        1 => data[rs.pos + ti],
                        2 => std.mem.readInt(u16, data[rs.pos + ti * 2 ..][0..2], .little),
                        else => std.mem.readInt(u32, data[rs.pos + ti * 4 ..][0..4], .little),
                    };
                }
                gguf.swa_pattern = pat;
                rs.pos += arr_len * esz;
            } else if (std.mem.eql(u8, key, "tokenizer.ggml.merges")) {
                const arr = try allocator.alloc([]const u8, arr_len);
                var mp = rs.pos;
                for (0..arr_len) |i| {
                    const slen: usize = @intCast(std.mem.readInt(u64, data[mp..][0..8], .little));
                    mp += 8;
                    arr[i] = data[mp..][0..slen];
                    mp += slen;
                }
                rs.pos = mp;
                gguf.merges = arr;
            } else if (arr_type == .STRING) {
                if (std.mem.eql(u8, key, "tokenizer.ggml.tokens")) {
                    const sparse_step: usize = 256;
                    const lengths = try allocator.alloc(u16, arr_len);
                    const sparse_cum = try allocator.alloc(u32, ((arr_len - 1) >> 8) + 1);
                    p = rs.pos;
                    for (0..arr_len) |i| {
                        const slen: u32 = std.mem.readInt(u32, data[p..][0..4], .little);
                        p += 8;
                        if (i % sparse_step == 0) sparse_cum[i >> 8] = @intCast(p);
                        lengths[i] = @intCast(slen);
                        p += slen;
                    }
                    rs.pos = p;
                    gguf.vocab_lengths = lengths;
                    gguf.vocab_sparse_cum = sparse_cum;
                    gguf.vocab_sparse_step = @intCast(sparse_step);
                } else if (std.mem.eql(u8, key, "general.tags")) {
                    // System One decision models advertise themselves with the "decision-model" tag.
                    var q = rs.pos;
                    for (0..arr_len) |_| {
                        const slen: usize = @intCast(std.mem.readInt(u64, data[q..][0..8], .little));
                        q += 8;
                        if (std.mem.eql(u8, data[q..][0..slen], "decision-model")) gguf.is_decision = true;
                        q += slen;
                    }
                    rs.pos = q;
                } else {
                    var q = rs.pos;
                    for (0..arr_len) |_| {
                        const slen: usize = @intCast(std.mem.readInt(u64, data[q..][0..8], .little));
                        q += 8 + slen;
                    }
                    rs.pos = q;
                }
            } else if (arr_type == .FLOAT32 or arr_type == .UINT32 or arr_type == .INT32) {
                if (std.mem.eql(u8, key, "tokenizer.ggml.token_type")) {
                    const types = try allocator.alloc(u32, arr_len);
                    for (0..arr_len) |ti| {
                        types[ti] = @intCast(std.mem.readInt(i32, data[rs.pos + ti * 4 ..][0..4], .little));
                    }
                    gguf.token_types = types;
                } else if (std.mem.endsWith(u8, key, ".attention.head_count_kv")) {
                    const kv = try allocator.alloc(u32, arr_len);
                    for (0..arr_len) |ti| {
                        kv[ti] = std.mem.readInt(u32, data[rs.pos + ti * 4 ..][0..4], .little);
                    }
                    gguf.head_count_kv = kv;
                } else if (std.mem.endsWith(u8, key, ".feed_forward_length")) {
                    const ff = try allocator.alloc(u32, arr_len);
                    for (0..arr_len) |ti| {
                        ff[ti] = std.mem.readInt(u32, data[rs.pos + ti * 4 ..][0..4], .little);
                    }
                    gguf.ffn_lengths = ff;
                } else if (std.mem.startsWith(u8, key, "xielu.")) {
                    const arr = try allocator.alloc(f32, arr_len);
                    for (0..arr_len) |ti| {
                        arr[ti] = @bitCast(std.mem.readInt(u32, data[rs.pos + ti * 4 ..][0..4], .little));
                    }
                    if (std.mem.eql(u8, key, "xielu.alpha_n")) {
                        gguf.xielu_alpha_n = arr;
                    } else if (std.mem.eql(u8, key, "xielu.alpha_p")) {
                        gguf.xielu_alpha_p = arr;
                    } else if (std.mem.eql(u8, key, "xielu.beta")) {
                        gguf.xielu_beta = arr;
                    } else if (std.mem.eql(u8, key, "xielu.eps")) {
                        gguf.xielu_eps = arr;
                    }
                }
                rs.pos += arr_len * 4;
            } else if (arr_type == .UINT64 or arr_type == .INT64 or arr_type == .FLOAT64) {
                rs.pos += arr_len * 8;
            } else if (arr_type == .UINT16 or arr_type == .INT16) {
                rs.pos += arr_len * 2;
            } else {
                rs.pos += arr_len;
            }
        } else {
            const val = readNumericGGUFValue(&rs, value_type);
            try gguf.number_meta.put(key, val);
        }
    }

    for (0..n_tensors) |_| {
        const name = try readString(&rs, allocator);
        const n_dims = readU32(&rs);
        const dims = try allocator.alloc(u32, n_dims);
        for (0..n_dims) |d| {
            dims[d] = @intCast(readU64(&rs));
        }
        const quant_type: c.GGML_TYPE = @enumFromInt(readU32(&rs));
        if (!mt.isSupportedType(quant_type)) return error.UnsupportedQuantization;
        const offset: usize = @intCast(readU64(&rs));

        var n_elements: usize = 1;
        for (dims) |d| n_elements *= d;

        try gguf.tensors.put(name, .{
            .dims = dims,
            .quant_type = quant_type,
            .offset = offset,
            .n_elements = n_elements,
        });
    }

    const alignment_val: f64 = gguf.number_meta.get("general.alignment") orelse 32.0;
    const alignment: usize = @intFromFloat(alignment_val);
    gguf.tensor_data_offset = ((rs.pos + alignment - 1) / alignment) * alignment;

    return gguf;
}

fn dequantizeTensor(ctx: *c.Context, offset: usize, n_elements: usize, ggml_type: c.GGML_TYPE, allocator: std.mem.Allocator) ![]f32 {
    const dst = try allocator.alloc(f32, n_elements);
    dm.dequantizeRow(ctx, dst, offset, n_elements, ggml_type);
    return dst;
}

fn loadFloatHelper(ctx: *c.Context, prefix: []const u8, suffix: []const u8, tensors: *std.StringHashMap(c.GGUFTensor), base_offset: usize, allocator: std.mem.Allocator) ?[]const f32 {
    const name = std.mem.concat(allocator, u8, &.{ prefix, suffix }) catch return null;
    defer allocator.free(name);
    const t = tensors.get(name) orelse return null;
    const off = base_offset + t.offset;
    if (t.quant_type == .F32) {
        const data = ctx.gguf_uint8.?;
        const result = allocator.alloc(f32, t.n_elements) catch return null;
        for (0..t.n_elements) |i| {
            result[i] = @as(f32, @bitCast(std.mem.readInt(u32, data[off + i * 4 ..][0..4], .little)));
        }
        return result;
    }
    return dequantizeTensor(ctx, off, t.n_elements, t.quant_type, allocator) catch null;
}

fn needsLocalBuffers(quant_type: c.GGML_TYPE) bool {
    return switch (quant_type) {
        .Q8_0, .Q4_0, .Q4_1, .Q5_0, .Q5_1, .IQ4_NL, .Q2_K, .Q3_K, .Q4_K, .Q5_K, .Q6_K => true,
        else => false,
    };
}

fn loadQuantHelper(ctx: *c.Context, prefix: []const u8, suffix: []const u8, rows: usize, cols: usize, tensors: *std.StringHashMap(c.GGUFTensor), base_offset: usize) ?c.QuantizedTensor {
    var buf: [128]u8 = undefined;
    const name = std.fmt.bufPrint(&buf, "{s}{s}", .{ prefix, suffix }) catch return null;
    const t = tensors.get(name) orelse return null;
    const row_sz = mt.getRowSize(cols, t.quant_type);
    const off = base_offset + t.offset;

    var qt = c.QuantizedTensor{
        .data_offset = off,
        .quant_type = t.quant_type,
        .rows = rows,
        .cols = cols,
        .row_size = row_sz,
        .deq_row_func = dm.getDeqRowFunc(t.quant_type),
    };

    if (needsLocalBuffers(t.quant_type)) {
        const total_bytes = rows * row_sz;
        qt.local_u8 = ctx.gguf_uint8.?[off..][0..total_bytes];
        qt.local_i8 = @ptrCast(ctx.gguf_uint8.?[off..][0..total_bytes]);
        qt.data_ptr = @intCast(off);
    }

    return qt;
}

// TODO: 6 families supported currently -> The default Llama 3.2, Falcon H1 & H1R, Qwen 3.5, LFM 2.6, Granite 4.2, MiniCPM5 and Apertus 1.5
fn loadWeights(ctx: *c.Context, gguf: *c.GGUFMetadata, allocator: std.mem.Allocator) !c.Weights {
    const tensors = &gguf.tensors;
    const base_offset = gguf.tensor_data_offset;
    const config = ctx.config.?;

    const head_size = config.head_dim;
    const kv_dim = config.n_kv_heads * head_size;
    const q_dim = config.n_heads * head_size;

    var token_embedding: c.QuantizedTensor = .{};
    if (tensors.get("token_embd.weight")) |emb_tensor| {
        const row_sz = mt.getRowSize(config.dim, emb_tensor.quant_type);
        const off = base_offset + emb_tensor.offset;
        token_embedding = .{
            .data_offset = off,
            .quant_type = emb_tensor.quant_type,
            .rows = config.vocab_size,
            .cols = config.dim,
            .row_size = row_sz,
            .deq_row_func = dm.getDeqRowFunc(emb_tensor.quant_type),
        };
        if (needsLocalBuffers(emb_tensor.quant_type)) {
            const total_bytes = config.vocab_size * row_sz;
            token_embedding.local_u8 = ctx.gguf_uint8.?[off..][0..total_bytes];
            token_embedding.local_i8 = @ptrCast(ctx.gguf_uint8.?[off..][0..total_bytes]);
            token_embedding.data_ptr = @intCast(off);
        }
    }

    const layers = try allocator.alloc(c.LayerWeights, config.n_layers);
    for (0..config.n_layers) |l| {
        var layer = c.LayerWeights{};
        const prefix = try std.fmt.allocPrint(allocator, "blk.{d}.", .{l});
        defer allocator.free(prefix);

        layer.rms_att_weight = loadFloatHelper(ctx, prefix, "attn_norm.weight", tensors, base_offset, allocator);
        layer.rms_ffn_weight = loadFloatHelper(ctx, prefix, "ffn_norm.weight", tensors, base_offset, allocator);
        if (layer.rms_ffn_weight == null) {
            layer.rms_ffn_weight = loadFloatHelper(ctx, prefix, "ffn_norm", tensors, base_offset, allocator);
        }

        layer.wq = loadQuantHelper(ctx, prefix, "attn_q.weight", q_dim, config.dim, tensors, base_offset);
        layer.wk = loadQuantHelper(ctx, prefix, "attn_k.weight", kv_dim, config.dim, tensors, base_offset);
        layer.wv = loadQuantHelper(ctx, prefix, "attn_v.weight", kv_dim, config.dim, tensors, base_offset);
        layer.wo = loadQuantHelper(ctx, prefix, "attn_output.weight", config.dim, q_dim, tensors, base_offset);
    
        const ffn = config.hidden_dim;
        layer.w1 = loadQuantHelper(ctx, prefix, "ffn_gate.weight", ffn, config.dim, tensors, base_offset);
        layer.w2 = loadQuantHelper(ctx, prefix, "ffn_down.weight", config.dim, ffn, tensors, base_offset);
        layer.w3 = loadQuantHelper(ctx, prefix, "ffn_up.weight", ffn, config.dim, tensors, base_offset);

        if (config.is_modernbert) {
            // fused QKV; ffn_up carries the GeGLU gate and value pair, so twice the hidden width
            layer.wq = loadQuantHelper(ctx, prefix, "attn_qkv.weight", 3 * config.dim, config.dim, tensors, base_offset);
            layer.wo = loadQuantHelper(ctx, prefix, "attn_output.weight", config.dim, config.dim, tensors, base_offset);
            layer.w1 = loadQuantHelper(ctx, prefix, "ffn_up.weight", 2 * config.hidden_dim, config.dim, tensors, base_offset);
            layer.w2 = loadQuantHelper(ctx, prefix, "ffn_down.weight", config.dim, config.hidden_dim, tensors, base_offset);
        }


        if (config.is_qwen35) {
            layer.rms_ffn_weight = loadFloatHelper(ctx, prefix, "post_attention_norm.weight", tensors, base_offset, allocator);
            const is_recr = (l + 1) % config.full_attn_interval != 0;
            if (!is_recr) {
                layer.wq = loadQuantHelper(ctx, prefix, "attn_q.weight", 2 * q_dim, config.dim, tensors, base_offset);
                layer.wq_norm = loadFloatHelper(ctx, prefix, "attn_q_norm.weight", tensors, base_offset, allocator);
                layer.wk_norm = loadFloatHelper(ctx, prefix, "attn_k_norm.weight", tensors, base_offset, allocator);
            } else {
                const head_k_dim = config.ssm_d_state;
                const n_k_heads = config.ssm_n_group;
                const value_dim = config.ssm_d_inner;
                const conv_dim = 2 * head_k_dim * n_k_heads + value_dim;
                layer.ssm_qkv = loadQuantHelper(ctx, prefix, "attn_qkv.weight", conv_dim, config.dim, tensors, base_offset);
                layer.ssm_gate = loadQuantHelper(ctx, prefix, "attn_gate.weight", value_dim, config.dim, tensors, base_offset);
                layer.ssm_beta = loadQuantHelper(ctx, prefix, "ssm_beta.weight", config.ssm_dt_rank, config.dim, tensors, base_offset);
                layer.ssm_alpha = loadQuantHelper(ctx, prefix, "ssm_alpha.weight", config.ssm_dt_rank, config.dim, tensors, base_offset);
                layer.ssm_conv1d_w = loadFloatHelper(ctx, prefix, "ssm_conv1d.weight", tensors, base_offset, allocator);
                layer.ssm_dt_b = loadFloatHelper(ctx, prefix, "ssm_dt.bias", tensors, base_offset, allocator);
                layer.ssm_a = loadFloatHelper(ctx, prefix, "ssm_a", tensors, base_offset, allocator);
                layer.ssm_norm = loadFloatHelper(ctx, prefix, "ssm_norm.weight", tensors, base_offset, allocator);
                layer.ssm_out = loadQuantHelper(ctx, prefix, "ssm_out.weight", config.dim, value_dim, tensors, base_offset);
            }
        }

        if (config.is_lfm3) {
            const is_recr = if (l < config.is_recr.len) config.is_recr[l] else false;
            if (config.is_lfm3) {
                layer.attn_post_norm = loadFloatHelper(ctx, prefix, "post_attention_norm.weight", tensors, base_offset, allocator);
                layer.ffn_post_norm = loadFloatHelper(ctx, prefix, "post_ffw_norm.weight", tensors, base_offset, allocator);
            }
            if (!is_recr) {
                layer.wq_norm = loadFloatHelper(ctx, prefix, "attn_q_norm.weight", tensors, base_offset, allocator);
                layer.wk_norm = loadFloatHelper(ctx, prefix, "attn_k_norm.weight", tensors, base_offset, allocator);
                if (config.is_lfm3) {
                    layer.attn_gate = loadQuantHelper(ctx, prefix, "attn_gate.weight", config.n_heads, config.dim, tensors, base_offset);
                }
            } else {
                // Double-gated short convolution block.
                layer.ssm_conv1d_w = loadFloatHelper(ctx, prefix, "shortconv.conv.weight", tensors, base_offset, allocator);
                layer.ssm_in = loadQuantHelper(ctx, prefix, "shortconv.in_proj.weight", 3 * config.dim, config.dim, tensors, base_offset);
                layer.ssm_out = loadQuantHelper(ctx, prefix, "shortconv.out_proj.weight", config.dim, config.dim, tensors, base_offset);
            }
        }



        layers[l] = layer;
    }

    const g4_per_layer_tok_embd: ?c.QuantizedTensor = null;
    const g4_per_layer_model_proj: ?c.QuantizedTensor = null;
    const g4_per_layer_proj_norm: ?[]const f32 = null;

    const ap_rope_freqs: ?[]const f32 = null;

    var lfm3_rope_freqs: ?[]const f32 = null;
    if (config.is_lfm3) {
        //TODO LFM3 stores the rotary frequency factors in the GGUF rope_freqs.weight tensor.
        lfm3_rope_freqs = loadFloatHelper(ctx, "", "rope_freqs.weight", tensors, base_offset, allocator);
    }

    var decision_readout: ?[]const f32 = null;
    var decision_readout_rows: usize = 0;
    if (tensors.get("cls.output.weight")) |t| {
        decision_readout = dequantizeTensor(ctx, base_offset + t.offset, t.n_elements, t.quant_type, allocator) catch null;
        if (decision_readout != null and t.dims.len >= 2) decision_readout_rows = t.dims[1];
    }

    var mb_tok_norm: ?[]const f32 = null;
    if (config.is_modernbert) {
        mb_tok_norm = loadFloatHelper(ctx, "", "token_embd_norm.weight", tensors, base_offset, allocator);
    }

    var rms_final_weight: ?[]const f32 = null;
    const out_norm_tensor = tensors.get("output_norm.weight") orelse tensors.get("token_embd_norm.weight");
    if (out_norm_tensor) |t| {
        const off = base_offset + t.offset;
        if (t.quant_type == .F32) {
            const data = ctx.gguf_uint8.?;
            const result = allocator.alloc(f32, t.n_elements) catch null;
            if (result) |r| {
                for (0..t.n_elements) |i| {
                    r[i] = @as(f32, @bitCast(std.mem.readInt(u32, data[off + i * 4 ..][0..4], .little)));
                }
                rms_final_weight = r;
            }
        } else {
            rms_final_weight = try dequantizeTensor(ctx, off, t.n_elements, t.quant_type, allocator);
        }
    }

    var wcls: c.QuantizedTensor = .{};
    if (tensors.get("output.weight")) |t| {
        const row_sz = mt.getRowSize(config.dim, t.quant_type);
        const off = base_offset + t.offset;
        wcls = .{
            .data_offset = off,
            .quant_type = t.quant_type,
            .rows = config.vocab_size,
            .cols = config.dim,
            .row_size = row_sz,
            .deq_row_func = dm.getDeqRowFunc(t.quant_type),
        };
        if (needsLocalBuffers(t.quant_type)) {
            const total_bytes = config.vocab_size * row_sz;
            wcls.local_u8 = ctx.gguf_uint8.?[off..][0..total_bytes];
            wcls.local_i8 = @ptrCast(ctx.gguf_uint8.?[off..][0..total_bytes]);
            wcls.data_ptr = @intCast(off);
        }
    } else {
        wcls = token_embedding;
    }

    return .{
        .token_embedding = token_embedding,
        .layers = layers,
        .rms_final_weight = rms_final_weight,
        .wcls = wcls,
        .g4_per_layer_tok_embd = g4_per_layer_tok_embd,
        .g4_per_layer_model_proj = g4_per_layer_model_proj,
        .g4_per_layer_proj_norm = g4_per_layer_proj_norm,
        .ap_rope_freqs = ap_rope_freqs,
        .lfm3_rope_freqs = lfm3_rope_freqs,
        .decision_readout = decision_readout,
        .decision_readout_rows = decision_readout_rows,
        .mb_tok_norm = mb_tok_norm,
    };
}
pub const FindSpecialTokenFn = *const fn (ctx: *c.Context, token_str: []const u8) i32;

fn createRunState(config: *c.Config, ctx_top_k: i32, allocator: std.mem.Allocator) !c.RunState {
    const head_size: usize = config.head_dim;
    const kv_dim: usize = config.n_kv_heads * head_size;
    const q_dim: usize = config.n_heads * head_size;
    const max_dim = if (config.dim > q_dim) config.dim else q_dim;

    const n_rot: usize = if (config.n_rot > 0) config.n_rot else head_size;
    const rope_size: usize = n_rot / 2;
    const rope_freqs = try allocator.alloc(f32, rope_size);
    for (0..rope_size) |i| {
        const exp: f64 = (@as(f64, @floatFromInt(i)) * 2.0) / @as(f64, @floatFromInt(n_rot));
        rope_freqs[i] = @floatCast(1.0 / std.math.pow(f64, config.rope_theta, exp));
    }

    // NOTE a noncausal decision batch can hold the whole prompt, so the RoPE panel covers BATCH_MAX, not the generation chunk.
    const rope_scratch_size = c.BATCH_MAX * rope_size;
    const rope_cos_all = try allocator.alloc(f32, rope_scratch_size);
    const rope_sin_all = try allocator.alloc(f32, rope_scratch_size);

    //FIXME: - LFM3 sliding-window layers use a different RoPE base than the full-attention layers.
    var rope_freqs_swa: ?[]f32 = null;
    var rope_cos_swa: ?[]f32 = null;
    var rope_sin_swa: ?[]f32 = null;
    if (config.is_lfm3) {
        const fswa = try allocator.alloc(f32, rope_size);
        for (0..rope_size) |i| {
            const exp: f64 = (@as(f64, @floatFromInt(i)) * 2.0) / @as(f64, @floatFromInt(n_rot));
            fswa[i] = @floatCast(1.0 / std.math.pow(f64, config.lfm3_rope_base_swa, exp));
        }
        rope_freqs_swa = fswa;
        rope_cos_swa = try allocator.alloc(f32, rope_scratch_size);
        rope_sin_swa = try allocator.alloc(f32, rope_scratch_size);
    }

    const head_bytes = head_size * dm.cache_elem;
    const max_cols = if (max_dim > config.hidden_dim) max_dim else config.hidden_dim;
    const x_q8_size = (max_cols >> 5) * 34;

    const kv_mul = config.n_heads / config.n_kv_heads;
    const head_q_offsets = try allocator.alloc(i32, config.n_heads);
    const head_kv_idx = try allocator.alloc(i32, config.n_heads);
    const head_att_offsets = try allocator.alloc(i32, config.n_heads);
    const head_kv_byte_offsets = try allocator.alloc(i32, config.n_heads);
    for (0..config.n_heads) |h| {
        head_q_offsets[h] = @intCast(h * head_size);
        head_kv_idx[h] = @intCast(h / kv_mul);
        head_att_offsets[h] = @intCast(h * config.seq_len);
        head_kv_byte_offsets[h] = 0;
    }

    const rope_cos_layer = try allocator.alloc(?[]f32, config.n_layers);
    const rope_sin_layer = try allocator.alloc(?[]f32, config.n_layers);
    for (0..config.n_layers) |l| {
        const swa = config.is_lfm3 and l < config.lfm3_is_swa.len and config.lfm3_is_swa[l];
        rope_cos_layer[l] = if (swa) rope_cos_swa.? else rope_cos_all;
        rope_sin_layer[l] = if (swa) rope_sin_swa.? else rope_sin_all;
    }

    const kv_cache_layer_size: usize = 0;
    const kv_capacity: usize = 0;

    const key_cache = try allocator.alloc(u8, kv_cache_layer_size * config.n_layers);
    const value_cache = try allocator.alloc(u8, kv_cache_layer_size * config.n_layers);

    const q_cache = try allocator.alloc(u8, config.n_heads * head_bytes);

    var ssm_conv_state: []?[]f32 = &.{};
    const ssm_state_arr: []?[]f32 = &.{};
    var ssm_proj_buf: ?[]f32 = null;
    const ssm_xbc_conv: ?[]f32 = null;
    var ssm_y_buf: ?[]f32 = null;
    const ssm_proj_batch: ?[]f32 = null;
    const ssm_conv_batch: ?[]f32 = null;
    const ssm_y_batch: ?[]f32 = null;

    var q_full: ?[]f32 = null;
    var q_gate: ?[]f32 = null;
    var gdn_state: []?[]f32 = &.{};
    var gdn_conv_state: []?[]f32 = &.{};
    var gdn_qkv: ?[]f32 = null;
    var gdn_conv_out: ?[]f32 = null;
    var gdn_q: ?[]f32 = null;
    var gdn_k: ?[]f32 = null;
    var gdn_v: ?[]f32 = null;
    var gdn_z: ?[]f32 = null;
    var gdn_beta: ?[]f32 = null;
    var gdn_alpha: ?[]f32 = null;
    var gdn_g: ?[]f32 = null;
    var gdn_delta: ?[]f32 = null;
    var gdn_out: ?[]f32 = null;

    if (config.is_qwen35) {
        const head_k_dim = config.ssm_d_state;
        const n_k_heads = config.ssm_n_group;
        const n_v_heads = config.ssm_dt_rank;
        const value_dim = config.ssm_d_inner;
        const head_v_dim = if (n_v_heads > 0) value_dim / n_v_heads else value_dim;
        const key_dim = head_k_dim * n_k_heads;
        const conv_dim = 2 * key_dim + value_dim;
        const d_conv = config.ssm_d_conv;

        gdn_state = try allocator.alloc(?[]f32, config.n_layers);
        gdn_conv_state = try allocator.alloc(?[]f32, config.n_layers);
        // Full-attention layers carry no GDN state; the slots must be null, not undefined.
        @memset(gdn_state, null);
        @memset(gdn_conv_state, null);
        for (0..config.n_layers) |l| {
            const is_recr = (l + 1) % config.full_attn_interval != 0;
            if (is_recr) {
                gdn_state[l] = try allocator.alloc(f32, head_v_dim * head_k_dim * n_v_heads);
                gdn_conv_state[l] = try allocator.alloc(f32, conv_dim * (d_conv - 1));
            }
        }
        gdn_qkv = try allocator.alloc(f32, conv_dim);
        gdn_conv_out = try allocator.alloc(f32, conv_dim);
        gdn_q = try allocator.alloc(f32, key_dim);
        gdn_k = try allocator.alloc(f32, key_dim);
        gdn_v = try allocator.alloc(f32, value_dim);
        gdn_z = try allocator.alloc(f32, value_dim);
        gdn_beta = try allocator.alloc(f32, n_v_heads);
        gdn_alpha = try allocator.alloc(f32, n_v_heads);
        gdn_g = try allocator.alloc(f32, n_v_heads);
        gdn_delta = try allocator.alloc(f32, head_v_dim);
        gdn_out = try allocator.alloc(f32, @max(value_dim, config.dim));
        q_full = try allocator.alloc(f32, 2 * q_dim);
        q_gate = try allocator.alloc(f32, q_dim);
    }

    if (config.is_lfm3) {
        const d_conv = config.shortconv_l_cache;
        ssm_conv_state = try allocator.alloc(?[]f32, config.n_layers);
        @memset(ssm_conv_state, null);
        for (0..config.n_layers) |l| {
            if (config.is_recr.len > l and config.is_recr[l]) {
                ssm_conv_state[l] = try allocator.alloc(f32, (d_conv - 1) * config.dim);
            }
        }
        ssm_proj_buf = try allocator.alloc(f32, 3 * config.dim);
        ssm_y_buf = try allocator.alloc(f32, config.dim);
    }


    const g4_key_cache: ?[]u8 = null;
    const g4_value_cache: ?[]u8 = null;
    const g4_kv_offset: []usize = &.{};
    const g4_kv_bytes: []usize = &.{};
    const g4_rope_inv_swa: ?[]f32 = null;
    const g4_rope_inv_full: ?[]f32 = null;
    const g4_ple_cur: ?[]f32 = null;
    const g4_ple_proj: ?[]f32 = null;
    const g4_ple_gate: ?[]f32 = null;


    // FIXME Size the top-k scratch to the full vocab so any runtime top_k is safe.
    _ = ctx_top_k;
    const top_k_scratch: usize = config.vocab_size;
    const top_k_indices = try allocator.alloc(i32, top_k_scratch);
    const top_k_values = try allocator.alloc(f32, top_k_scratch);

    const lfm3_gate = if (config.is_lfm3) try allocator.alloc(f32, config.n_heads) else null;

    return .{
        .x = try allocator.alloc(f32, config.dim),
        .xb = try allocator.alloc(f32, max_dim),
        .xb2 = try allocator.alloc(f32, config.dim),
        .hb = try allocator.alloc(f32, config.hidden_dim),
        .hb2 = try allocator.alloc(f32, config.hidden_dim),
        .q = try allocator.alloc(f32, q_dim),
        .k = try allocator.alloc(f32, kv_dim),
        .v = try allocator.alloc(f32, kv_dim),
        .att = try allocator.alloc(f32, config.n_heads * config.seq_len),
        .logits = null,
        .batch_dim = config.dim,
        .batch_max_dim = max_dim,
        .batch_q_dim = q_dim,
        .batch_kv_dim = kv_dim,
        .batch_hidden_dim = config.hidden_dim,
        .batch_x_q8_size = x_q8_size,
        .batch_matmul_deq_cols = max_cols,
        .batch_buffers_ready = false,
        .key_cache = key_cache,
        .value_cache = value_cache,
        .q_cache = q_cache,
        .head_seq_bytes = 0,
        .rope_cos_all = rope_cos_all,
        .rope_sin_all = rope_sin_all,
        .rope_freqs = rope_freqs,
        .rope_freqs_swa = rope_freqs_swa,
        .rope_cos_swa = rope_cos_swa,
        .rope_sin_swa = rope_sin_swa,
        .lfm3_gate = lfm3_gate,
        .rope_size = rope_size,
        .rope_cos_layer = rope_cos_layer,
        .rope_sin_layer = rope_sin_layer,
        .kv_mul = kv_mul,
        .kv_cache_layer_size = kv_cache_layer_size,
        .kv_capacity = kv_capacity,
        .attn_scale = @floatCast(1.0 / @sqrt(@as(f64, @floatFromInt(head_size)))),
        .dim = config.dim,
        .n_heads = config.n_heads,
        .n_kv_heads = config.n_kv_heads,
        .n_layers = config.n_layers,
        .seq_len = config.seq_len,
        .hidden_dim = config.hidden_dim,
        .vocab_size = config.vocab_size,
        .rms_norm_eps = config.rms_norm_eps,
        .inv_dim = @floatCast(1.0 / @as(f64, @floatFromInt(config.dim))),
        .inv_head_size = @floatCast(1.0 / @as(f64, @floatFromInt(head_size))),
        .top_k_indices = top_k_indices,
        .top_k_values = top_k_values,
        .head_q_offsets = head_q_offsets,
        .head_kv_idx = head_kv_idx,
        .head_att_offsets = head_att_offsets,
        .head_kv_byte_offsets = head_kv_byte_offsets,
        .head_bytes = head_bytes,
        .batch_x = @splat(null),
        .batch_xb = @splat(null),
        .batch_xb2 = @splat(null),
        .batch_q_arr = @splat(null),
        .batch_k_arr = @splat(null),
        .batch_v_arr = @splat(null),
        .batch_hb = @splat(null),
        .batch_hb2 = @splat(null),
        .batch_q8 = @splat(null),
        .batch_q8i8 = @splat(null),
        .conv_state = ssm_conv_state,
        .ssm_state = ssm_state_arr,
        .ssm_proj_buf = ssm_proj_buf,
        .ssm_xbc_conv = ssm_xbc_conv,
        .ssm_y_buf = ssm_y_buf,
        .ssm_proj_batch = ssm_proj_batch,
        .ssm_conv_batch = ssm_conv_batch,
        .ssm_y_batch = ssm_y_batch,
        .q_full = q_full,
        .q_gate = q_gate,
        .gdn_state = gdn_state,
        .gdn_conv_state = gdn_conv_state,
        .gdn_qkv = gdn_qkv,
        .gdn_conv_out = gdn_conv_out,
        .gdn_q = gdn_q,
        .gdn_k = gdn_k,
        .gdn_v = gdn_v,
        .gdn_z = gdn_z,
        .gdn_beta = gdn_beta,
        .gdn_alpha = gdn_alpha,
        .gdn_g = gdn_g,
        .gdn_delta = gdn_delta,
        .gdn_out = gdn_out,
        .g4_key_cache = g4_key_cache,
        .g4_value_cache = g4_value_cache,
        .g4_kv_offset = g4_kv_offset,
        .g4_kv_bytes = g4_kv_bytes,
        .g4_rope_inv_swa = g4_rope_inv_swa,
        .g4_rope_inv_full = g4_rope_inv_full,
        .g4_ple_cur = g4_ple_cur,
        .g4_ple_proj = g4_ple_proj,
        .g4_ple_gate = g4_ple_gate,
    };
}

// HACK: arbitrary limit for getting a P+E core boost assuming importance of memory speed < cpu throughput

pub fn loadModel(ctx: *c.Context, model_data: []const u8, find_special_token: FindSpecialTokenFn, on_progress: ?c.FnProgress, allocator: std.mem.Allocator) !void {
    ctx.gguf_uint8 = @constCast(model_data);
    ctx.gguf_int8 = @ptrCast(@constCast(model_data));
    ctx.gguf_base_offset = -1;

    var gguf = try parseGGUF(allocator, model_data);
    defer gguf.deinit();

    const arch = gguf.string_meta.get("general.architecture") orelse "llama";
    const is_qwen35 = std.mem.eql(u8, arch, "qwen35");
    const is_lfm3 = std.mem.eql(u8, arch, "lfm3");
    const is_modernbert = std.mem.eql(u8, arch, "modern-bert");
    const meta_prefix = arch;

    // qnx-tui supports LFM (lfm3), Qwen (qwen35) and the System One decider (modern-bert) only.
    if (!(is_qwen35 or is_lfm3 or is_modernbert)) return error.UnsupportedArchitecture;


    if (on_progress) |cb| cb("Loaded model now progressing...");

    const config = try allocator.create(c.Config);
    config.* = .{};

    config.seq_len = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.context_length", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 2048.0);
    };

    config.dim = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.embedding_length", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 4096.0);
    };

    config.hidden_dim = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.feed_forward_length", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 11008.0);
    };

    config.n_layers = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.block_count", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 32.0);
    };

    config.n_heads = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.attention.head_count", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 32.0);
    };

    config.n_kv_heads = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.attention.head_count_kv", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse @as(f64, @floatFromInt(config.n_heads)));
    };

    config.vocab_size = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.vocab_size", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 32000.0);
    };

    if (ctx.context_size > 0) {
        // const cs = ctx.context_size;
        // config.seq_len = if (config.seq_len < cs) config.seq_len else cs;
        config.seq_len = ctx.context_size; //FIXME we defer to the full value on context len, not on anything in the GGUF
    }

    config.rope_theta = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.rope.freq_base", .{meta_prefix});
        defer allocator.free(key);
        break :blk gguf.number_meta.get(key) orelse 500000.0;
    };

    config.head_dim = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.attention.key_length", .{meta_prefix});
        defer allocator.free(key);
        break :blk @intFromFloat(gguf.number_meta.get(key) orelse 0.0);
    };

    config.rms_norm_eps = blk: {
        const key = try std.fmt.allocPrint(allocator, "{s}.attention.layer_norm_rms_epsilon", .{meta_prefix});
        defer allocator.free(key);
        break :blk @floatCast(gguf.number_meta.get(key) orelse 1e-6);
    };

    if (is_modernbert) config.is_modernbert = true;
    // NOTE fast kernel (fp16 + poly-exp) is not bit-identical; keep the exact f32 path for our models.
    config.fast_kernel = false;


    if (is_qwen35) {
        config.is_qwen35 = true;
        // FIXME: Qwen3.5 models may carry extra multi-token-prediction (MTP) layers at the end. Claude says to drop them from the trunk so I do it.
        config.n_layers = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.nextn_predict_layers", .{meta_prefix});
            defer allocator.free(key);
            const nextn: usize = @intFromFloat(gguf.number_meta.get(key) orelse 0.0);
            if (nextn > 0 and nextn < config.n_layers) break :blk config.n_layers - nextn;
            break :blk config.n_layers;
        };
        config.full_attn_interval = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.full_attention_interval", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 4.0);
        };
        config.n_rot = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.rope.dimension_count", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 0.0);
        };
    }

    if (is_lfm3) {
        config.is_lfm3 = true;
        config.shortconv_l_cache = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.shortconv.l_cache", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 3.0);
        };
        config.n_rot = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.rope.dimension_count", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 0.0);
        };
        config.lfm3_swa_window = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.attention.sliding_window", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 0.0);
        };
        config.lfm3_rope_base_swa = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.rope.freq_base_swa", .{meta_prefix});
            defer allocator.free(key);
            break :blk gguf.number_meta.get(key) orelse config.rope_theta;
        };
        if (gguf.head_count_kv) |arr| {
            const recr = try allocator.alloc(bool, config.n_layers);
            var max_kv: usize = 0;
            for (0..config.n_layers) |i| {
                const v: usize = if (i < arr.len) arr[i] else 0;
                recr[i] = (v == 0);
                if (v > max_kv) max_kv = v;
            }
            config.is_recr = recr;
            if (max_kv > 0) config.n_kv_heads = max_kv;
        }
        const pat = gguf.swa_pattern orelse &.{};
        const is_swa = try allocator.alloc(bool, config.n_layers);
        for (0..config.n_layers) |l| {
            const v: u32 = if (l < pat.len) pat[l] else 0;
            is_swa[l] = (v != 0);
        }
        config.lfm3_is_swa = is_swa;
    }


    //FIXME: - Default decoding params: llama honors these GGUF keys as server defaults; mirror them.
    if (gguf.number_meta.get("general.sampling.temp")) |x| config.samp_temp = x;
    if (gguf.number_meta.get("general.sampling.top_k")) |x| config.samp_top_k = @intFromFloat(x);
    if (gguf.number_meta.get("general.sampling.top_p")) |x| config.samp_top_p = x;
    if (gguf.number_meta.get("general.sampling.min_p")) |x| config.samp_min_p = x;
    if (gguf.number_meta.get("general.sampling.penalty_last_n")) |x| config.samp_penalty_last_n = @intFromFloat(x);
    if (gguf.number_meta.get("general.sampling.penalty_repeat")) |x| config.samp_penalty_repeat = x;



    if (is_qwen35) {
        config.ssm_d_conv = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.ssm.conv_kernel", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 4.0);
        };
        config.ssm_d_inner = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.ssm.inner_size", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 768.0);
        };
        config.ssm_d_state = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.ssm.state_size", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 64.0);
        };
        config.ssm_dt_rank = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.ssm.time_step_rank", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 24.0);
        };
        config.ssm_n_group = blk: {
            const key = try std.fmt.allocPrint(allocator, "{s}.ssm.group_count", .{meta_prefix});
            defer allocator.free(key);
            break :blk @intFromFloat(gguf.number_meta.get(key) orelse 1.0);
        };
    }

    if (config.head_dim == 0) config.head_dim = config.dim / config.n_heads;
    if (config.n_rot == 0) config.n_rot = config.head_dim;

    // System One decision models carry a dense 255-way readout head instead of a tied LM head;
    // their full-attention layers read the whole prompt (GLiDE/Qwen3.5 decision checkpoints).
    config.decision_noncausal = gguf.tensors.get("cls.output.weight") != null;
    // A decision model is one tagged "decision-model" (GLiDE, KnowLine, nano); also accept the
    // structural markers so an untagged checkpoint still routes to the decision path.
    config.is_decision = gguf.is_decision or config.is_modernbert or config.decision_noncausal;
    config.model_name = gguf.string_meta.get("general.name") orelse "";

    const tokenizer = try allocator.create(c.Tokenizer);
    tokenizer.* = .{};
    const vocab_size: usize = if (gguf.vocab_lengths) |vl| vl.len else 0;
    if (vocab_size > 0) {
        config.vocab_size = vocab_size;
        tokenizer.vocab_lengths = gguf.vocab_lengths.?;
        tokenizer.vocab_sparse_cum = gguf.vocab_sparse_cum.?;
        tokenizer.vocab_sparse_step = gguf.vocab_sparse_step;
        tokenizer.vocab_size = vocab_size;
    }
    tokenizer.bos_token = if (gguf.number_meta.get("tokenizer.ggml.bos_token_id")) |v| @intFromFloat(v) else -1;
    tokenizer.eos_token = @intFromFloat(gguf.number_meta.get("tokenizer.ggml.eos_token_id") orelse 2.0);
    tokenizer.eot_token = @bitCast(@as(i32, -1));
    if (gguf.string_meta.get("tokenizer.chat_template")) |tmpl| tokenizer.chat_template = tmpl;
    if (gguf.string_meta.get("tokenizer.ggml.pre")) |pre| tokenizer.pre = pre;
    tokenizer.add_bos = (gguf.number_meta.get("tokenizer.ggml.add_bos_token") orelse 1.0) != 0.0;
    tokenizer.token_types = gguf.token_types orelse &.{};
    tokenizer.merges = gguf.merges orelse &.{};

    ctx.config = config;
    ctx.tokenizer = tokenizer;

    {
        const im_start = find_special_token(ctx, "<|im_start|>");
        if (im_start >= 0) {
            var im_end = find_special_token(ctx, "<|im_end|>");
            if (im_end < 0) im_end = tokenizer.eos_token;
            tokenizer.eot_token = im_end;
        } else {
            var eot = find_special_token(ctx, "<|eot_id|>");
            if (eot < 0) eot = 128009;
            tokenizer.eot_token = eot;
        }
    }

    if (on_progress) |cb| cb("Loading weights...");
    const weights = try allocator.create(c.Weights);
    weights.* = try loadWeights(ctx, &gguf, allocator);
    ctx.weights = weights;

    if (on_progress) |cb| cb("Allocating scratch buffers...");

    const head_size = config.head_dim;
    const q_dim = config.n_heads * head_size;
    const max_dim = if (config.dim > q_dim) config.dim else q_dim;
    const max_cols = if (max_dim > config.hidden_dim) max_dim else config.hidden_dim;
    const x_q8_size = (max_cols >> 5) * 34;

    ctx.x_q8_buf = try allocator.alloc(u8, x_q8_size);
    ctx.x_q8_int8_buf = @ptrCast(ctx.x_q8_buf.?);
    ctx.matmul_deq_buf = try allocator.alloc(f32, 4 * max_cols);

    if (on_progress) |cb| cb("Creating run state...");
    const state = try allocator.create(c.RunState);
    state.* = try createRunState(config, ctx.top_k, allocator);
    if (is_lfm3) {
        if (weights.lfm3_rope_freqs) |ff| {
            if (state.rope_freqs) |rf| {
                for (0..rf.len) |i| {
                    if (i < ff.len and ff[i] != 0.0) rf[i] /= ff[i];
                }
            }
        }
    }
    ctx.state = state;

    if (on_progress) |cb| cb("Model loaded!");
}
