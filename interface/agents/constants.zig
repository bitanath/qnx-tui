const std = @import("std");
const builtin = @import("builtin");
const rng = @import("accelerator.zig");
const build_opts = @import("build_opts");

pub const heap: std.mem.Allocator = std.heap.c_allocator;

pub const GGML_TYPE = enum(u32) {
    F32 = 0,
    F16 = 1,
    Q4_0 = 2,
    Q4_1 = 3,
    Q5_0 = 6,
    Q5_1 = 7,
    Q8_0 = 8,
    Q8_1 = 9,
    Q2_K = 10,
    Q3_K = 11,
    Q4_K = 12,
    Q5_K = 13,
    Q6_K = 14,
    Q8_K = 15,
    IQ4_NL = 20,
    BF16 = 30,
    _,
};

pub const GGUF_TYPE = enum(u32) {
    UINT8 = 0,
    INT8 = 1,
    UINT16 = 2,
    INT16 = 3,
    UINT32 = 4,
    INT32 = 5,
    FLOAT32 = 6,
    BOOL = 7,
    STRING = 8,
    ARRAY = 9,
    UINT64 = 10,
    INT64 = 11,
    FLOAT64 = 12,
    _,
};

pub const Backend = enum(u8) {
    cpu,
};

pub const GGUF_MAGIC: u32 = 0x46554747;

pub const QK4_0: usize = 32;
pub const QK4_1: usize = 32;
pub const QK5_0: usize = 32;
pub const QK5_1: usize = 32;
pub const QK8_0: usize = 32;
pub const QK_K: usize = 256;
pub const QK4_NL: usize = 32;

pub const Q8_0_BLOCK_SIZE: usize = 34;
pub const PREFILL_BATCH_SIZE: usize = @import("build_opts").prefillBatch;
pub const DECISION_BATCH_SIZE: usize = @import("build_opts").decisionBatch;
pub const BATCH_MAX: usize = @max(PREFILL_BATCH_SIZE, DECISION_BATCH_SIZE);
pub const BATCH_SLOTS: usize = 20;

pub const kvalues_iq4nl: [16]i32 = .{
    -127, -104, -83, -65, -49, -35, -22, -10,
    1,    13,   25,  38,  53,  69,  89,  113,
};

pub const SKIP_METADATA_KEYS: [21][]const u8 = .{
    "general.author",
    "general.basename",
    "general.base_model.count",
    "general.datasets",
    "general.description",
    "general.file_type",
    "general.finetune",
    "general.languages",
    "general.organization",
    "general.quantization_version",
    "general.size_label",
    "general.source.huggingface.repository",
    "general.source.url",
    "general.type",
    "general.url",
    "general.version",
    "tokenizer.ggml.add_eos_token",
    "tokenizer.ggml.add_space_prefix",
    "tokenizer.ggml.padding_token_id",
    "tokenizer.ggml.scores",
    "tokenizer.ggml.unknown_token_id",
};

pub fn shouldSkipKey(key: []const u8) bool {
    for (SKIP_METADATA_KEYS) |k| {
        if (std.mem.eql(u8, k, key)) return true;
    }
    return false;
}

pub const GGUFTensor = struct {
    dims: []const u32 = &.{},
    quant_type: GGML_TYPE = .F32,
    offset: usize = 0,
    n_elements: usize = 0,
};

pub const GGUFMetadata = struct {
    version: u32 = 0,
    string_meta: std.StringHashMap([]const u8),
    number_meta: std.StringHashMap(f64),
    tensors: std.StringHashMap(GGUFTensor),
    tensor_data_offset: usize = 0,
    vocab_lengths: ?[]const u16 = null,
    vocab_sparse_cum: ?[]const u32 = null,
    vocab_sparse_step: u32 = 256,
    token_types: ?[]const u32 = null,
    head_count_kv: ?[]const u32 = null,
    ffn_lengths: ?[]const u32 = null,
    swa_pattern: ?[]const u32 = null,
    merges: ?[]const []const u8 = null,
    is_decision: bool = false, // general.tags contains "decision-model"
    xielu_alpha_n: ?[]const f32 = null,
    xielu_alpha_p: ?[]const f32 = null,
    xielu_beta: ?[]const f32 = null,
    xielu_eps: ?[]const f32 = null,

    pub fn init(allocator: std.mem.Allocator) GGUFMetadata {
        return .{
            .string_meta = std.StringHashMap([]const u8).init(allocator),
            .number_meta = std.StringHashMap(f64).init(allocator),
            .tensors = std.StringHashMap(GGUFTensor).init(allocator),
        };
    }

    pub fn deinit(self: *GGUFMetadata) void {
        self.string_meta.deinit();
        self.number_meta.deinit();
        self.tensors.deinit();
    }
};

pub const QuantizedTensor = struct {
    data_offset: usize = 0,
    quant_type: GGML_TYPE = .F32,
    rows: usize = 0,
    cols: usize = 0,
    row_size: usize = 0,
    deq_row_func: ?DeqRowFunc = null,
    local_u8: ?[]const u8 = null,
    local_i8: ?[]const i8 = null,
    data_ptr: i64 = -1,
};

pub const Config = struct {
    dim: usize = 0,
    hidden_dim: usize = 0,
    n_layers: usize = 0,
    n_heads: usize = 0,
    n_kv_heads: usize = 0,
    vocab_size: usize = 0,
    seq_len: usize = 0,
    rope_theta: f64 = 0,
    head_dim: usize = 0,
    rms_norm_eps: f32 = 0,
    // NOTE fp16 vector-FMA + fast-exp attention kernel. Kept as a switch so archs whose
    // output must stay bit-identical can fall back to the exact f32/libm path (see test/reg).
    fast_kernel: bool = true,
    is_qwen35: bool = false,
    is_lfm3: bool = false,
    lfm3_is_swa: []const bool = &.{},
    lfm3_swa_window: usize = 0,
    lfm3_rope_base_swa: f64 = 0,
    think: bool = true,
    // NOTE default decoding params, seeded from the GGUF "general.sampling.*" keys (llama defaults otherwise).
    samp_temp: f64 = 0.8,
    samp_top_k: i32 = 40,
    samp_top_p: f64 = 0.95,
    samp_min_p: f64 = 0.05,
    samp_penalty_last_n: i32 = 64,
    samp_penalty_repeat: f64 = 1.0,
    samp_penalty_freq: f64 = 0.0,
    samp_penalty_present: f64 = 0.0,
    samp_seed: u32 = 0xFFFFFFFF,
    n_rot: usize = 0,
    full_attn_interval: usize = 4,
    shortconv_l_cache: usize = 0,
    is_recr: []const bool = &.{},
    ssm_d_conv: usize = 0,
    ssm_d_inner: usize = 0,
    ssm_d_state: usize = 0,
    ssm_dt_rank: usize = 0,
    ssm_n_group: usize = 0,
    mb_global_every: usize = 3,
    is_modernbert: bool = false,
    decision_noncausal: bool = false,
    is_decision: bool = false, // System One decision model (GGUF tagged "decision-model")
    model_name: []const u8 = "", // GGUF general.name, for labelling embedded/host runs
};

pub const Tokenizer = struct {
    vocab_lengths: []const u16 = &.{},
    vocab_sparse_cum: []const u32 = &.{},
    vocab_sparse_step: u32 = 256,
    vocab_size: usize = 0,
    bos_token: i32 = 1,
    eos_token: i32 = 2,
    eot_token: i32 = -1,
    chat_template: []const u8 = "",
    pre: []const u8 = "",
    add_bos: bool = true,
    token_types: []const u32 = &.{},
    merges: []const []const u8 = &.{},
};

pub const LayerWeights = struct {
    rms_att_weight: ?[]const f32 = null,
    rms_ffn_weight: ?[]const f32 = null,
    wq: ?QuantizedTensor = null,
    wk: ?QuantizedTensor = null,
    wv: ?QuantizedTensor = null,
    wo: ?QuantizedTensor = null,
    w1: ?QuantizedTensor = null,
    w2: ?QuantizedTensor = null,
    w3: ?QuantizedTensor = null,
    ssm_in: ?QuantizedTensor = null,
    ssm_conv1d_w: ?[]const f32 = null,
    ssm_conv1d_b: ?[]const f32 = null,
    ssm_dt_b: ?[]const f32 = null,
    ssm_a: ?[]const f32 = null,
    ssm_d: ?[]const f32 = null,
    ssm_out: ?QuantizedTensor = null,
    ssm_norm: ?[]const f32 = null,
    wq_norm: ?[]const f32 = null,
    wk_norm: ?[]const f32 = null,
    attn_gate: ?QuantizedTensor = null,
    attn_post_norm: ?[]const f32 = null,
    ffn_post_norm: ?[]const f32 = null,
    ssm_qkv: ?QuantizedTensor = null,
    ssm_gate: ?QuantizedTensor = null,
    ssm_beta: ?QuantizedTensor = null,
    ssm_alpha: ?QuantizedTensor = null,
    attn_output_bias: ?[]const f32 = null,
    ffn_gate_bias: ?[]const f32 = null,
    ffn_up_bias: ?[]const f32 = null,
    ffn_down_bias: ?[]const f32 = null,
    g4_post_attn_norm: ?[]const f32 = null,
    g4_ffn_post_norm: ?[]const f32 = null,
    g4_per_layer_post_norm: ?[]const f32 = null,
    g4_per_layer_inp_gate: ?QuantizedTensor = null,
    g4_per_layer_proj: ?QuantizedTensor = null,
    g4_out_scale: ?[]const f32 = null,
    g4_rope_freqs: ?[]const f32 = null,
};

pub const Weights = struct {
    token_embedding: ?QuantizedTensor = null,
    layers: []LayerWeights = &.{},
    rms_final_weight: ?[]const f32 = null,
    wcls: ?QuantizedTensor = null,
    g4_per_layer_tok_embd: ?QuantizedTensor = null,
    g4_per_layer_model_proj: ?QuantizedTensor = null,
    g4_per_layer_proj_norm: ?[]const f32 = null,
    ap_rope_freqs: ?[]const f32 = null,
    lfm3_rope_freqs: ?[]const f32 = null,
    decision_readout: ?[]const f32 = null,
    decision_readout_rows: usize = 0,
    mb_tok_norm: ?[]const f32 = null,
};

pub const RunState = struct {
    x: ?[]f32 = null,
    xb: ?[]f32 = null,
    xb2: ?[]f32 = null,
    hb: ?[]f32 = null,
    hb2: ?[]f32 = null,
    q: ?[]f32 = null,
    k: ?[]f32 = null,
    v: ?[]f32 = null,
    att: ?[]f32 = null,
    logits: ?[]f32 = null,
    verify_logits: ?[]f32 = null, //HACK spec: per-position logits for batched verify (PREFILL_BATCH_SIZE * vocab)

    batch_dim: usize = 0,
    batch_max_dim: usize = 0,
    batch_q_dim: usize = 0,
    batch_kv_dim: usize = 0,
    batch_hidden_dim: usize = 0,
    batch_x_q8_size: usize = 0,
    batch_matmul_deq_cols: usize = 0,
    batch_buffers_ready: bool = false,

    key_cache: ?[]u8 = null,
    value_cache: ?[]u8 = null,
    q_cache: ?[]u8 = null,
    head_seq_bytes: usize = 0,

    rope_cos_all: ?[]f32 = null,
    rope_sin_all: ?[]f32 = null,
    rope_freqs: ?[]f32 = null,
    rope_freqs_swa: ?[]f32 = null,
    rope_cos_swa: ?[]f32 = null,
    rope_sin_swa: ?[]f32 = null,
    lfm3_gate: ?[]f32 = null,
    rope_size: usize = 0,
    rope_cos_layer: []?[]f32 = &.{},
    rope_sin_layer: []?[]f32 = &.{},

    kv_mul: usize = 0,
    kv_cache_layer_size: usize = 0,
    kv_capacity: usize = 0,
    attn_scale: f32 = 0,
    dim: usize = 0,
    n_heads: usize = 0,
    n_kv_heads: usize = 0,
    n_layers: usize = 0,
    seq_len: usize = 0,
    hidden_dim: usize = 0,
    vocab_size: usize = 0,
    rms_norm_eps: f32 = 0,
    inv_dim: f32 = 0,
    inv_head_size: f32 = 0,

    top_k_indices: ?[]i32 = null,
    top_k_values: ?[]f32 = null,
    head_q_offsets: ?[]i32 = null,
    head_kv_idx: ?[]i32 = null,
    head_att_offsets: ?[]i32 = null,
    head_kv_byte_offsets: ?[]i32 = null,
    head_bytes: usize = 0,

    batch_x: [BATCH_MAX]?[]f32 = @splat(null),
    batch_xb: [BATCH_MAX]?[]f32 = @splat(null),
    batch_xb2: [BATCH_MAX]?[]f32 = @splat(null),
    batch_q_arr: [BATCH_MAX]?[]f32 = @splat(null),
    batch_k_arr: [BATCH_MAX]?[]f32 = @splat(null),
    batch_v_arr: [BATCH_MAX]?[]f32 = @splat(null),
    batch_hb: [BATCH_MAX]?[]f32 = @splat(null),
    batch_hb2: [BATCH_MAX]?[]f32 = @splat(null),
    batch_q8: [BATCH_MAX]?[]u8 = @splat(null),
    batch_q8i8: [BATCH_MAX]?[]i8 = @splat(null),
    // Heap view of the batch pointers (BATCH_SLOTS x batch_capacity) so a large noncausal
    // decision batch does not sit on the stack. See genny.ensureBatchBuffers.
    batch_ptrs: ?[][]f32 = null,
    batch_capacity: usize = 0,

    conv_state: []?[]f32 = &.{},
    ssm_state: []?[]f32 = &.{},
    ssm_proj_buf: ?[]f32 = null,
    ssm_xbc_conv: ?[]f32 = null,
    ssm_y_buf: ?[]f32 = null,
    ssm_proj_batch: ?[]f32 = null, // PREFILL_BATCH_SIZE * (d_inner + conv_dim + dt_rank)
    ssm_conv_batch: ?[]f32 = null, // PREFILL_BATCH_SIZE * conv_dim
    ssm_y_batch: ?[]f32 = null, // PREFILL_BATCH_SIZE * d_inner

    q_full: ?[]f32 = null,
    q_gate: ?[]f32 = null,
    gdn_state: []?[]f32 = &.{},
    gdn_conv_state: []?[]f32 = &.{},
    gdn_qkv: ?[]f32 = null,
    gdn_conv_out: ?[]f32 = null,
    gdn_q: ?[]f32 = null,
    gdn_k: ?[]f32 = null,
    gdn_v: ?[]f32 = null,
    gdn_z: ?[]f32 = null,
    gdn_beta: ?[]f32 = null,
    gdn_alpha: ?[]f32 = null,
    gdn_g: ?[]f32 = null,
    gdn_delta: ?[]f32 = null,
    gdn_out: ?[]f32 = null,
    g4_key_cache: ?[]u8 = null,
    g4_value_cache: ?[]u8 = null,
    g4_kv_offset: []usize = &.{},
    g4_kv_bytes: []usize = &.{},
    g4_rope_inv_swa: ?[]f32 = null,
    g4_rope_inv_full: ?[]f32 = null,
    g4_rope_factors: ?[]f32 = null,
    g4_ple_cur: ?[]f32 = null,
    g4_ple_proj: ?[]f32 = null,
    g4_ple_gate: ?[]f32 = null,
    g4_attn_out: ?[]f32 = null,

    //FIXME cache: prefix KV + recurrent-state reuse across generation calls.
    cache_valid: bool = false,
    cache_tokens: ?[]i32 = null,
    cache_len: usize = 0,
    conv_ckpt: []?[]f32 = &.{},
    ssm_ckpt: []?[]f32 = &.{},
    gdn_ckpt: []?[]f32 = &.{},
    gdn_conv_ckpt: []?[]f32 = &.{},
};

pub const ChatMessage = struct {
    role: []const u8 = "",
    content: []const u8 = "",
};

pub const SpecialTok = struct {
    id: i32,
    piece: []const u8,
};

pub const ChatMessageC = extern struct {
    role: [*:0]const u8,
    content: [*:0]const u8,
};

pub const FnRender = *const fn (token: []const u8) void;
pub const FnProgress = *const fn (msg: []const u8) void;

pub const LlamaInput = struct {
    type: []const u8 = "",
    model: ?[]const u8 = null,
    chat_history: ?[]const ChatMessage = null,
    cb_render: ?FnRender = null,
    on_progress: ?FnProgress = null,
    max_tokens: i32 = 0,
    context_size: usize = 0,
    system_prompt: []const u8 = "",
    tools_json: []const u8 = "",
    temperature: f64 = 0,
    top_p: f64 = 0,
    top_k: i32 = 0,
    backend: Backend = .cpu,
};

pub const Context = struct {
    config: ?*Config = null,
    weights: ?*Weights = null,
    state: ?*RunState = null,
    tokenizer: ?*Tokenizer = null,
    draft: ?*Context = null, //HACK spec: optional draft model context for speculative decoding
    is_draft: bool = false, //HACK spec: true for a draft context (skips readahead bookkeeping)

    gguf_data: ?[]const u8 = null,
    gguf_uint8: ?[]u8 = null,
    gguf_int8: ?[]i8 = null,
    data_view_offset: usize = 0,
    gguf_base_offset: i64 = -1,

    x_q8_buf: ?[]u8 = null,
    x_q8_int8_buf: ?[]i8 = null,
    matmul_deq_buf: ?[]f32 = null,

    temperature: f64 = 0.9,
    top_p: f64 = 0.9,
    top_k: i32 = 40,
    min_p: f64 = -1, // < 0 => use model default
    repeat_penalty: f64 = -1, // < 0 => use model default
    penalty_last_n: i32 = -1, // < 0 => use model default
    seed: u32 = 0xFFFFFFFF,
    rng_state: rng.Mt19937 = .{},
    pen_ring: []i32 = &.{},
    pen_pos: usize = 0,
    pen_len: usize = 0,
    system_prompt: []const u8 = "",
    tools_json: []const u8 = "",
    tool_calls_json: ?[]const u8 = null,
    max_tokens: i32 = -1,
    context_size: usize = 0,

    allocator: ?std.mem.Allocator = null,

    cb_render: ?FnRender = null,
    backend: Backend = .cpu,
    n_threads: usize = 0,
    generated_tokens: usize = 0,
    hit_length_limit: bool = false,
    prompt_tokens: usize = 0,
    prompt_prefilled: usize = 0,
    first_token_ns: u64 = 0,

    trie_node_id: ?[]i32 = null,
    trie_child_start: ?[]i32 = null,
    trie_edge_char: ?[]u8 = null,
    trie_edge_target: ?[]i32 = null,
    special_toks: ?[]const SpecialTok = null,

    tiktoken_byte_to_unicode: ?std.AutoHashMap(i32, i32) = null,
    tiktoken_unicode_to_byte: ?std.AutoHashMap(i32, i32) = null,
    token_to_bytes_buf: [256]u8 = @splat(0),
    g4_bpe_ranks: ?std.StringHashMap(u32) = null,

    perf_baseline_rss: u64 = 0,
    perf_load_time_ns: u64 = 0,
    perf_load_rss: u64 = 0,
    perf_gen_time_ns: u64 = 0,
    perf_gen_rss: u64 = 0,
};

pub const DeqRowFunc = *const fn (
    ctx: *Context,
    u8_data: []const u8,
    off: usize,
    dst: []f32,
    dst_off: usize,
    cols: usize,
    i8_data: []const i8,
) void;

pub const CaptureSite = enum(u8) {
    embed = 0,
    attn_norm = 1,
    q = 2,
    k = 3,
    v = 4,
    attn_out = 5,
    res_attn = 6,
    ffn_norm = 7,
    ffn_h = 8,
    ffn_out = 9,
    res_ffn = 10,
};

pub const CaptureFn = *const fn (
    site: u32,
    layer: i32,
    token_index: usize,
    dim: usize,
    data: [*]const f32,
) callconv(.c) void;

pub var capture_fn: ?CaptureFn = null;
pub var capture_mask: u64 = 0;
pub var capture_stop_layer: i32 = -1;

pub fn setCapture(fn_: ?CaptureFn, mask: u64) void {
    capture_fn = fn_;
    capture_mask = mask;
}

pub fn setCaptureStop(layer: i32) void {
    capture_stop_layer = layer;
}

pub inline fn emitCapture(site: CaptureSite, layer: i32, token_index: usize, data: []const f32) void {
    const cb = capture_fn orelse return;
    const bit = @as(u64, 1) << @intCast(@intFromEnum(site));
    if ((capture_mask & bit) == 0) return;
    cb(@intFromEnum(site), layer, token_index, data.len, data.ptr);
}

pub inline fn captureStopsAt(layer: usize) bool {
    return capture_fn != null and capture_stop_layer >= 0 and
        layer == @as(usize, @intCast(capture_stop_layer));
}

// ---------------------------------------------------------------- migrated from c.zig

pub const debug = build_opts.debug;

pub fn nowNs() u64 {
    var tv: std.c.timeval = undefined;
    if (std.c.gettimeofday(&tv, null) != 0) return 0;
    return @as(u64, @intCast(tv.sec)) * std.time.ns_per_s + @as(u64, @intCast(tv.usec)) * std.time.ns_per_us;
}

pub fn scaleAt(scales: []const u8, is: usize) f32 {
    if (is < 4) return @floatFromInt(scales[is] & 63);
    return @floatFromInt((scales[is + 4] & 0x0f) | ((scales[is - 4] >> 6) << 4));
}

pub fn minAt(scales: []const u8, is: usize) f32 {
    if (is < 4) return @floatFromInt(scales[is + 4] & 63);
    return @floatFromInt((scales[is + 4] >> 4) | ((scales[is] >> 6) << 4));
}

pub fn log(args: anytype) void {
    if (!debug) return;

    var buffer: [4096]u8 = undefined;
    var w = std.Io.Writer.fixed(&buffer);

    const info = @typeInfo(@TypeOf(args));
    if (info != .@"struct" or !info.@"struct".is_tuple) {
        @compileError("log expects a tuple, e.g., log(.{ \"hello\", 42 })");
    }

    inline for (info.@"struct".fields, 0..) |field, i| {
        if (i > 0) {
            w.print(" ", .{}) catch return;
        }
        formatValue(&w, @field(args, field.name)) catch return;
    }
    w.print("\n", .{}) catch return;

    std.debug.print("{s}", .{w.buffered()});
}

fn formatValue(w: *std.Io.Writer, value: anytype) !void {
    const T = @TypeOf(value);
    const info = @typeInfo(T);

    switch (info) {
        .bool => {
            try w.writeAll(if (value) "true" else "false");
        },
        .int, .comptime_int => {
            try w.print("{d}", .{value});
        },
        .float, .comptime_float => {
            try w.print("{d}", .{value});
        },
        .pointer => {
            const ptr = info.pointer;
            if (ptr.size == .slice and ptr.child == u8) {
                try w.writeAll(value);
            } else if (ptr.size == .one) {
                const child_info = @typeInfo(ptr.child);
                if (child_info == .array and child_info.array.child == u8) {
                    try w.writeAll(value);
                } else {
                    try formatValue(w, value.*);
                }
            } else {
                try w.print("{any}", .{value});
            }
        },
        .array => {
            if (info.array.child == u8) {
                try w.writeAll(&value);
            } else {
                try w.print("{any}", .{value});
            }
        },
        .@"struct" => {
            if (info.@"struct".is_tuple) {
                inline for (info.@"struct".fields, 0..) |field, fi| {
                    if (fi > 0) try w.writeAll(" ");
                    try formatValue(w, @field(value, field.name));
                }
            } else {
                try w.print("{any}", .{value});
            }
        },
        .@"enum", .@"union" => {
            try w.print("{any}", .{value});
        },
        .optional => {
            if (value) |v| {
                try formatValue(w, v);
            } else {
                try w.writeAll("null");
            }
        },
        .void => try w.writeAll("void"),
        .null => try w.writeAll("null"),
        else => try w.print("{any}", .{value}),
    }
}

// NOTE prefill phase profiler. Compiled out entirely unless -Ddebug (same gate as the other debug
// hooks: no timestamps, no writes when off). A standalone harness reads the exported totals.
pub const prof = struct {
    pub const N = 6;
    pub const GEMM = 0;
    pub const ATTN = 1;
    pub const NORM = 2;
    pub const CONV = 3;
    pub const SILU = 4;
    pub const OTHER = 5;

    pub var ns: [N]u64 = @splat(0);
    pub var tokens: u64 = 0;

    pub inline fn now() u64 {
        return if (debug) nowNs() else 0;
    }
    pub inline fn mark(counter: *u64, t0: u64) void {
        if (debug) counter.* +%= nowNs() -| t0;
    }
    pub inline fn count(n: usize) void {
        if (debug) tokens +%= n;
    }
};

pub export fn debug_prefill_reset() void {
    prof.ns = @splat(0);
    prof.tokens = 0;
}
pub export fn debug_prefill_ns(i: usize) u64 {
    return if (i < prof.N) prof.ns[i] else 0;
}
pub export fn debug_prefill_tokens() u64 {
    return prof.tokens;
}
