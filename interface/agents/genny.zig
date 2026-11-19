const std = @import("std");
const builtin = @import("builtin");
const c = @import("constants.zig");
const tfm = @import("tfm.zig");
const decoders = @import("tfm.zig").decoders;
const op = @import("ops.zig");
const nowNs = c.nowNs;
const log = c.log;
const rng = @import("accelerator.zig");

const debug = c.debug;

pub fn resetSession(ctx: *c.Context) void {
    const state = ctx.state orelse return;
    state.batch_buffers_ready = false;
    for (&state.batch_x) |*value| value.* = null;
    for (&state.batch_xb) |*value| value.* = null;
    for (&state.batch_xb2) |*value| value.* = null;
    for (&state.batch_q_arr) |*value| value.* = null;
    for (&state.batch_k_arr) |*value| value.* = null;
    for (&state.batch_v_arr) |*value| value.* = null;
    for (&state.batch_hb) |*value| value.* = null;
    for (&state.batch_hb2) |*value| value.* = null;
    for (&state.batch_q8) |*value| value.* = null;
    for (&state.batch_q8i8) |*value| value.* = null;
    state.batch_ptrs = null;
    state.batch_capacity = 0;
    ctx.trie_node_id = null;
    ctx.trie_child_start = null;
    ctx.trie_edge_char = null;
    ctx.trie_edge_target = null;
    ctx.generated_tokens = 0;
    ctx.hit_length_limit = false;
    ctx.first_token_ns = 0;
    ctx.prompt_prefilled = 0;
    ctx.tool_calls_json = null;
}

//NOTE: - Full reset: drop the cache and every piece of persistent model state
pub fn resetContext(ctx: *c.Context) void {
    resetSession(ctx);
    const state = ctx.state orelse return;
    invalidateCache(ctx);
    state.kv_capacity = 0;
    state.head_seq_bytes = 0;
    state.kv_cache_layer_size = 0;
    for (state.conv_state) |value| if (value) |buffer| @memset(buffer, 0.0);
    for (state.ssm_state) |value| if (value) |buffer| @memset(buffer, 0.0);
    for (state.gdn_state) |value| if (value) |buffer| @memset(buffer, 0.0);
    for (state.gdn_conv_state) |value| if (value) |buffer| @memset(buffer, 0.0);
}

// MARK: - Prefix cache (KV + recurrent state reuse across turns)
pub fn invalidateCache(ctx: *c.Context) void {
    const s = ctx.state orelse return;
    s.cache_valid = false;
    s.cache_len = 0;
}

fn zeroStates(states: []?[]f32) void {
    for (states) |value| if (value) |buffer| @memset(buffer, 0.0);
}

fn ensureCkpt(allocator: std.mem.Allocator, ckpt: *[]?[]f32, state: []const ?[]f32) void {
    if (ckpt.len == state.len) return;
    ckpt.* = allocator.alloc(?[]f32, state.len) catch return;
    for (ckpt.*) |*value| value.* = null;
}

fn saveStates(ckpt: []?[]f32, state: []const ?[]f32, allocator: std.mem.Allocator) void {
    for (state, 0..) |maybe, l| {
        if (l >= ckpt.len) break;
        const src = maybe orelse continue;
        if (ckpt[l] == null or ckpt[l].?.len != src.len) {
            ckpt[l] = allocator.alloc(f32, src.len) catch continue;
        }
        @memcpy(ckpt[l].?, src);
    }
}

fn restoreStates(state: []?[]f32, ckpt: []const ?[]f32) void {
    for (ckpt, 0..) |maybe, l| {
        if (l >= state.len) break;
        const src = maybe orelse continue;
        const dst = state[l] orelse continue;
        if (dst.len != src.len) continue;
        @memcpy(dst, src);
    }
}

pub fn saveCacheState(ctx: *c.Context, tokens: []const i32, allocator: std.mem.Allocator) void {
    const s = ctx.state orelse return;
    ensureCkpt(allocator, &s.conv_ckpt, s.conv_state);
    ensureCkpt(allocator, &s.ssm_ckpt, s.ssm_state);
    ensureCkpt(allocator, &s.gdn_ckpt, s.gdn_state);
    ensureCkpt(allocator, &s.gdn_conv_ckpt, s.gdn_conv_state);
    saveStates(s.conv_ckpt, s.conv_state, allocator);
    saveStates(s.ssm_ckpt, s.ssm_state, allocator);
    saveStates(s.gdn_ckpt, s.gdn_state, allocator);
    saveStates(s.gdn_conv_ckpt, s.gdn_conv_state, allocator);
    const buf = allocator.alloc(i32, tokens.len) catch return;
    @memcpy(buf, tokens);
    s.cache_tokens = buf;
    s.cache_len = tokens.len;
    s.cache_valid = true;
}

pub fn prepareCache(ctx: *c.Context, tokens: []const i32) usize {
    const s = ctx.state orelse return 0;
    var reuse: usize = 0;
    if (s.cache_valid) {
        if (s.cache_tokens) |cached| {
            if (cached.len > 0 and tokens.len > cached.len) {
                var ok = true;
                for (0..cached.len) |i| {
                    if (tokens[i] != cached[i]) {
                        ok = false;
                        break;
                    }
                }
                if (ok) reuse = cached.len;
            }
        }
    }
    s.cache_valid = false; //FIXME: re-armed only by saveCacheState at the new boundary
    if (reuse > 0) {
        restoreStates(s.conv_state, s.conv_ckpt);
        restoreStates(s.ssm_state, s.ssm_ckpt);
        restoreStates(s.gdn_state, s.gdn_ckpt);
        restoreStates(s.gdn_conv_state, s.gdn_conv_ckpt);
    } else {
        zeroStates(s.conv_state);
        zeroStates(s.ssm_state);
        zeroStates(s.gdn_state);
        zeroStates(s.gdn_conv_state);
    }
    return reuse;
}

pub fn batchCapacity(ctx: *c.Context) usize {
    if (ctx.config) |cfg| {
        if (cfg.decision_noncausal) return c.DECISION_BATCH_SIZE;
    }
    return c.PREFILL_BATCH_SIZE;
}

pub fn ensureBatchBuffers(ctx: *c.Context, allocator: std.mem.Allocator) void {
    const s = ctx.state orelse return;
    if (s.batch_buffers_ready) return;
    const n = batchCapacity(ctx);
    const dim = s.batch_dim;
    const max_dim = s.batch_max_dim;
    const q_dim = s.batch_q_dim;
    const kv_dim = s.batch_kv_dim;
    const hidden_dim = s.batch_hidden_dim;
    const x_q8_size = s.batch_x_q8_size;

    for (0..n) |i| {
        s.batch_x[i] = allocator.alloc(f32, dim) catch null;
        s.batch_xb[i] = allocator.alloc(f32, max_dim) catch null;
        s.batch_xb2[i] = allocator.alloc(f32, dim) catch null;
        s.batch_q_arr[i] = allocator.alloc(f32, q_dim) catch null;
        s.batch_k_arr[i] = allocator.alloc(f32, kv_dim) catch null;
        s.batch_v_arr[i] = allocator.alloc(f32, kv_dim) catch null;
        s.batch_hb[i] = allocator.alloc(f32, hidden_dim) catch null;
        s.batch_hb2[i] = allocator.alloc(f32, hidden_dim) catch null;
        const q8_buf = allocator.alloc(u8, x_q8_size) catch null;
        if (q8_buf) |buf| {
            s.batch_q8[i] = buf;
            s.batch_q8i8[i] = @ptrCast(buf);
        }
    }
    s.batch_ptrs = allocator.alloc([]f32, c.BATCH_SLOTS * n) catch null;
    s.batch_capacity = n;
    s.batch_buffers_ready = true;
}

fn freeBatchBuffers(ctx: *c.Context) void {
    const s = ctx.state orelse return;
    if (!s.batch_buffers_ready) return;
    const n = s.batch_capacity;
    for (0..n) |i| {
        if (s.batch_x[i]) |_| {}
        s.batch_x[i] = null;
        s.batch_xb[i] = null;
        s.batch_xb2[i] = null;
        s.batch_q_arr[i] = null;
        s.batch_k_arr[i] = null;
        s.batch_v_arr[i] = null;
        s.batch_hb[i] = null;
        s.batch_hb2[i] = null;
        s.batch_q8[i] = null;
        s.batch_q8i8[i] = null;
    }
    s.batch_ptrs = null;
    s.batch_capacity = 0;
    s.batch_buffers_ready = false;
}

pub fn ensureKvCapacity(ctx: *c.Context, needed: usize, allocator: std.mem.Allocator) void {
    const s = ctx.state orelse return;
    const cap = s.kv_capacity;
    if (needed <= cap) return;
    const max_cap = s.seq_len;
    var new_cap = if (cap > 0) cap else 1;
    while (new_cap < needed) new_cap *= 2;
    if (new_cap > max_cap) new_cap = max_cap;

    const n_layers = s.n_layers;
    const n_kv_heads = s.n_kv_heads;
    const head_bytes = s.head_bytes;
    const old_head_seq = cap * head_bytes;
    const new_head_seq = new_cap * head_bytes;
    const new_layer_bytes = n_kv_heads * new_head_seq;
    const new_total = n_layers * new_layer_bytes;

    const old_key = s.key_cache orelse return;
    const old_val = s.value_cache orelse return;
    const old_layer_bytes = n_kv_heads * old_head_seq;

    const new_key = allocator.alloc(u8, new_total) catch return;
    const new_val = allocator.alloc(u8, new_total) catch return;

    for (0..n_layers) |l| {
        const old_layer_base = l * old_layer_bytes;
        const new_layer_base = l * new_layer_bytes;
        for (0..n_kv_heads) |h| {
            const old_head_base = old_layer_base + h * old_head_seq;
            const new_head_base = new_layer_base + h * new_head_seq;
            @memcpy(new_key[new_head_base..][0..old_head_seq], old_key[old_head_base..][0..old_head_seq]);
            @memcpy(new_val[new_head_base..][0..old_head_seq], old_val[old_head_base..][0..old_head_seq]);
        }
    }

    allocator.free(old_key);
    allocator.free(old_val);

    s.key_cache = new_key;
    s.value_cache = new_val;
    s.head_seq_bytes = new_head_seq;
    s.kv_cache_layer_size = new_layer_bytes;
    s.kv_capacity = new_cap;

    const hk = s.head_kv_byte_offsets orelse return;
    for (0..s.n_heads) |h| hk[h] = @intCast((h / s.kv_mul) * new_head_seq);
}

var random_state: ?std.Random.DefaultPrng = null;

fn randomF32() f64 {
    if (random_state == null) {
        random_state = std.Random.DefaultPrng.init(nowNs());
    }
    return random_state.?.random().float(f64);
}

fn sampleArgmax(logits: []const f32, n: usize) i32 {
    var max_i: i32 = 0;
    var max_p: f64 = @floatCast(logits[0]);
    for (1..n) |i| {
        if (logits[i] > max_p) {
            max_i = @intCast(i);
            max_p = @floatCast(logits[i]);
        }
    }
    return max_i;
}

//DEBUG: dump the two highest logits (pre-softmax) with their token ids, to inspect
//       greedy near-ties. Off unless -Ddebug. One machine-parseable line per step.
fn dumpTop2(ctx: *c.Context, logits: []const f32, pos: usize) void {
    _ = ctx;
    var best_i: usize = 0;
    var best_v: f32 = logits[0];
    var second_i: usize = 0;
    var second_v: f32 = -std.math.inf(f32);
    for (1..logits.len) |i| {
        const v = logits[i];
        if (v > best_v) {
            second_v = best_v;
            second_i = best_i;
            best_v = v;
            best_i = i;
        } else if (v > second_v) {
            second_v = v;
            second_i = i;
        }
    }
    log(.{ "[TOPTIE] pos", pos, "top", best_i, "v0", best_v, "run", second_i, "v1", second_v, "gap", best_v - second_v });
}

fn acceptToken(ctx: *c.Context, id: i32) void {
    if (ctx.pen_ring.len == 0) return;
    ctx.pen_ring[ctx.pen_pos] = id;
    ctx.pen_pos = (ctx.pen_pos + 1) % ctx.pen_ring.len;
    if (ctx.pen_len < ctx.pen_ring.len) ctx.pen_len += 1;
}

fn ringAt(ctx: *c.Context, back: usize) i32 {
    return ctx.pen_ring[(ctx.pen_pos + ctx.pen_ring.len - 1 - back) % ctx.pen_ring.len];
}

const IdxSortCtx = struct {
    v: []const f32,
    fn less(self: IdxSortCtx, a: i32, b: i32) bool {
        return self.v[@intCast(a)] > self.v[@intCast(b)];
    }
};

//FIXME llama.cpp default sampler chain: penalties -> top_k -> top_p -> min_p -> temp -> select.
fn sample(ctx: *c.Context, logits: []f32, temp_in: f64) i32 {
    const config = ctx.config orelse return 0;
    const vocab_size = config.vocab_size;

    const temp: f64 = if (temp_in < 0) config.samp_temp else temp_in;
    const top_p: f64 = if (ctx.top_p < 0) config.samp_top_p else ctx.top_p;
    const min_p: f64 = if (ctx.min_p < 0) config.samp_min_p else ctx.min_p;
    const repeat: f64 = if (ctx.repeat_penalty < 0) config.samp_penalty_repeat else ctx.repeat_penalty;
    const last_n_i: i32 = if (ctx.penalty_last_n < 0) config.samp_penalty_last_n else ctx.penalty_last_n;

    if (last_n_i != 0 and ctx.pen_len > 0 and
        (repeat != 1.0 or config.samp_penalty_freq != 0.0 or config.samp_penalty_present != 0.0))
    {
        const nwin: usize = @min(@as(usize, @intCast(@max(last_n_i, 0))), ctx.pen_len);
        var kp: usize = 0;
        while (kp < nwin) : (kp += 1) {
            const id = ringAt(ctx, kp);
            if (id < 0 or @as(usize, @intCast(id)) >= vocab_size) continue;
            var dup = false;
            var j: usize = 0;
            while (j < kp) : (j += 1) {
                if (ringAt(ctx, j) == id) {
                    dup = true;
                    break;
                }
            }
            if (dup) continue;
            var cnt: usize = 0;
            j = 0;
            while (j < nwin) : (j += 1) {
                if (ringAt(ctx, j) == id) cnt += 1;
            }
            const ti: usize = @intCast(id);
            const l = logits[ti];
            var nl: f32 = if (l <= 0) l * @as(f32, @floatCast(repeat)) else l / @as(f32, @floatCast(repeat));
            nl -= @floatCast(@as(f64, @floatFromInt(cnt)) * config.samp_penalty_freq + config.samp_penalty_present);
            logits[ti] = nl;
        }
    }

    const s = ctx.state orelse return 0;
    const idx = s.top_k_indices orelse return 0;
    const val = s.top_k_values orelse return 0;
    var k: usize = vocab_size;
    const kpar: i32 = if (ctx.top_k < 0) config.samp_top_k else ctx.top_k;
    if (kpar > 0 and @as(usize, @intCast(kpar)) < vocab_size) k = @intCast(kpar);
    if (k > idx.len) k = idx.len;
    if (k > val.len) k = val.len;
    if (k == 0) return 0;

    for (0..k) |i| {
        idx[i] = @intCast(i);
        val[i] = logits[i];
    }
    if (k < vocab_size) {
        var min_pos: usize = 0;
        var min_val: f32 = val[0];
        for (1..k) |i| {
            if (val[i] < min_val) {
                min_val = val[i];
                min_pos = i;
            }
        }
        for (k..vocab_size) |i| {
            if (logits[i] > min_val) {
                val[min_pos] = logits[i];
                idx[min_pos] = @intCast(i);
                min_val = val[0];
                min_pos = 0;
                for (1..k) |j| {
                    if (val[j] < min_val) {
                        min_val = val[j];
                        min_pos = j;
                    }
                }
            }
        }
    }

    var si: usize = 1;
    while (si < k) : (si += 1) {
        const vv = val[si];
        const ii = idx[si];
        var jj: usize = si;
        while (jj > 0 and val[jj - 1] < vv) : (jj -= 1) {
            val[jj] = val[jj - 1];
            idx[jj] = idx[jj - 1];
        }
        val[jj] = vv;
        idx[jj] = ii;
    }

    var n: usize = k;
    if (top_p < 1.0) {
        const maxv0 = @as(f64, val[0]);
        var sum0: f64 = 0.0;
        for (0..k) |i| sum0 += @exp(@as(f64, val[i]) - maxv0);
        var cum: f64 = 0.0;
        var i: usize = 0;
        while (i < k) : (i += 1) {
            cum += @exp(@as(f64, val[i]) - maxv0) / sum0;
            if (cum >= top_p) {
                n = i + 1;
                break;
            }
        }
    }

    if (min_p > 0.0 and n > 0) {
        const min_logit = @as(f64, val[0]) + @log(min_p);
        var i: usize = 1;
        while (i < n) : (i += 1) {
            if (@as(f64, val[i]) < min_logit) break;
        }
        n = i;
    }
    if (n == 0) n = 1;

    // 5) temp + select
    if (temp <= 0.0) return idx[0];
    const maxv = @as(f64, val[0]) / temp;
    var sum: f64 = 0.0;
    for (0..n) |i| sum += @exp(@as(f64, val[i]) / temp - maxv);
    const target = sum * ctx.rng_state.canonical();
    var run: f64 = 0.0;
    for (0..n) |i| {
        run += @exp(@as(f64, val[i]) / temp - maxv);
        if (run >= target) return idx[i];
    }
    return idx[n - 1];
}

const SPEC_K: usize = 6; //HACK spec: draft tokens proposed per verify pass



/// Opt-in tracing for bring-up: set ELTHUR_TRACE=1 to log generation phases to stderr.
/// Uses a raw `write(2)`: `std.debug.print` needs `std.Io`, which is not yet ported for
/// QNX's `other` tag (futex/PATH_MAX).
var trace_on: ?bool = null;
pub fn trace(comptime fmt: []const u8, args: anytype) void {
    if (trace_on == null) trace_on = std.c.getenv("ELTHUR_TRACE") != null;
    if (!trace_on.?) return;
    var buf: [256]u8 = undefined;
    const msg = std.fmt.bufPrint(&buf, fmt, args) catch return;
    _ = std.c.write(2, msg.ptr, msg.len);
}

pub fn generate(ctx: *c.Context, chat_history: []const c.ChatMessage, on_token: ?c.FnRender, cancel: ?*const std.atomic.Value(bool), allocator: std.mem.Allocator) ![]u8 {
    //TODO: - AI generated to add other model architectures, we will support LFM, Falcon, Gemma, Granite, Apertus and Qwen for SLMs
    const config = ctx.config orelse return error.NoConfig;
    const t = ctx.tokenizer orelse return error.NoTokenizer;

    var prompt_tokens = try encodePrompt(ctx, chat_history, allocator);
    defer allocator.free(prompt_tokens);
    trace("[gen] encoded prompt: {d} tokens\n", .{prompt_tokens.len});

    resetTrie(ctx);

    if (prompt_tokens.len == 0) {
        prompt_tokens = try allocator.dupe(i32, &.{t.bos_token});
    }
    ctx.prompt_tokens = prompt_tokens.len;

    const reuse = prepareCache(ctx, prompt_tokens); //HACK: reuse = 0 => full reset
    ctx.prompt_prefilled = prompt_tokens.len - reuse;
    trace("[gen] prepareCache reuse={d}\n", .{reuse});

    var token: i32 = prompt_tokens[0];
    var pos: usize = reuse;
    var output = std.array_list.AlignedManaged(u8, null).init(allocator);
    errdefer output.deinit();

    {
        const seed0 = if (ctx.seed != 0xFFFFFFFF) ctx.seed else config.samp_seed;
        const eff: u32 = if (seed0 == 0xFFFFFFFF) @truncate(nowNs()) else seed0;
        ctx.rng_state = rng.Mt19937.init(eff);
        if (ctx.pen_ring.len == 0) {
            const n: usize = @intCast(@max(@max(config.samp_penalty_last_n, ctx.penalty_last_n), 64));
            ctx.pen_ring = try allocator.alloc(i32, n);
        }
        ctx.pen_pos = 0;
        ctx.pen_len = 0;
        for (prompt_tokens) |tid| acceptToken(ctx, tid);
    }

    if (config.think and config.is_qwen35) {
        try output.appendSlice(qwen35_think_open);
        if (on_token) |cb| cb(qwen35_think_open);
    } else if (config.is_lfm3) {
        if (ctx.tokenizer) |tok| {
            if (config.think and lfmPreOpensThinking(tok.chat_template)) {
                try output.appendSlice(lfm2_think_open);
                if (on_token) |cb| cb(lfm2_think_open);
            }
        }
    }
    const num_prompt_tokens = prompt_tokens.len;
    var pending_newline = false;

    ctx.generated_tokens = 0;
    ctx.hit_length_limit = false;
    ctx.first_token_ns = 0;

    const gen_budget: usize = if (ctx.max_tokens > 0) @intCast(ctx.max_tokens) else config.seq_len; //FIXME Generation budget in output tokens (not an absolute sequence position).

    if (num_prompt_tokens > 1) {
        const prefill_end = num_prompt_tokens - 1;
        trace("[gen] prefill start pos={d} end={d}\n", .{ pos, prefill_end });
        while (pos < prefill_end) {
            if (cancel) |flag| if (flag.load(.acquire)) return error.Cancelled;
            const remaining = prefill_end - pos;
            const bs = if (c.PREFILL_BATCH_SIZE < remaining) c.PREFILL_BATCH_SIZE else remaining;
            trace("[gen] prefill batch pos={d} bs={d}\n", .{ pos, bs });
            tfm.transformerPrefill(ctx, prompt_tokens, pos, bs, allocator);
            pos += bs;
        }
        trace("[gen] prefill done\n", .{});
        token = prompt_tokens[pos];

        saveCacheState(ctx, prompt_tokens[0..prefill_end], allocator);
    }

    freeBatchBuffers(ctx);

    trace("[gen] decode loop start gen_budget={d} pos={d}\n", .{ gen_budget, pos });
    var hit_limit = true;
    while (ctx.generated_tokens < gen_budget and pos < config.seq_len) {
        if (cancel) |flag| if (flag.load(.acquire)) return error.Cancelled;
        trace("[gen] decode tok={d} pos={d}\n", .{ ctx.generated_tokens, pos });
        const should_compute_logits = pos >= num_prompt_tokens - 1;
        trace("[gen] -> tfm.transformer\n", .{});
        tfm.transformer(ctx, token, pos, should_compute_logits);
        trace("[gen] <- tfm.transformer\n", .{});

        var next: i32 = undefined;
        if (pos < num_prompt_tokens - 1) {
            next = prompt_tokens[pos + 1];
        } else {
            const logits = ctx.state orelse return error.NoState;
            const l = logits.logits orelse return error.NoLogits;
            trace("[gen] logits len={d} vocab={d}\n", .{ l.len, config.vocab_size });
            if (debug) dumpTop2(ctx, l, pos);
            next = sample(ctx, l, ctx.temperature);
            trace("[gen] sampled next={d}\n", .{next});
        }

        if (pos >= num_prompt_tokens - 1) {
            if (next == t.eos_token) {
                hit_limit = false;
                break;
            }
            if (next == t.eot_token) {
                hit_limit = false;
                break;
            }

            ctx.generated_tokens += 1;
            acceptToken(ctx, next);
            trace("[gen] accepted\n", .{});

            const bytes = tokenToBytes(ctx, next);
            trace("[gen] tokenToBytes len={d}\n", .{bytes.len});
            const prefix: []const u8 = "";
            if (bytes.len == 1 and bytes[0] == '\n') {
                pending_newline = true;
            } else {
                if (pending_newline) {
                    try output.appendSlice("\n");
                    if (on_token) |cb| cb("\n");
                    pending_newline = false;
                }
                if (prefix.len > 0) {
                    if (ctx.first_token_ns == 0) ctx.first_token_ns = nowNs();
                    try output.appendSlice(prefix);
                    if (on_token) |cb| cb(prefix);
                }
                if (bytes.len > 0) {
                    if (ctx.first_token_ns == 0) ctx.first_token_ns = nowNs();
                    try output.appendSlice(bytes);
                    if (on_token) |cb| cb(bytes);
                }
            }
        }

        token = next;
        pos += 1;
    }

    ctx.hit_length_limit = hit_limit;
    trace("[gen] loop done, parseToolCalls\n", .{});
    ctx.tool_calls_json = parseToolCalls(ctx, output.items, allocator) catch null;
    trace("[gen] returning {d} bytes\n", .{output.items.len});
    return output.toOwnedSlice();
}

fn nowMs() u64 {
    var tv: std.c.timeval = undefined;
    if (std.c.gettimeofday(&tv, null) != 0) return 0;
    return @as(u64, @intCast(tv.sec)) * 1000 + @as(u64, @intCast(tv.usec)) / 1000;
}

fn getRSS() u64 {
    var usage: std.c.rusage = undefined;
    if (std.c.getrusage(std.c.rusage.SELF, &usage) != 0) return 0;
    return @as(u64, @intCast(usage.maxrss));
}

pub fn conversation(ctx: *c.Context, data: c.LlamaInput, model_data: []const u8, on_progress: ?c.FnProgress, cancel: ?*const std.atomic.Value(bool), allocator: std.mem.Allocator) ![]u8 {
    if (std.mem.eql(u8, data.type, "load")) {
        ctx.perf_baseline_rss = getRSS();
        const t0_load = nowMs();

        if (data.max_tokens > 0) ctx.max_tokens = data.max_tokens;
        if (data.context_size > 0) ctx.context_size = data.context_size;
        if (data.system_prompt.len > 0) {
            ctx.system_prompt = try allocator.dupe(u8, data.system_prompt);
        }
        ctx.temperature = data.temperature;
        if (data.top_p != 0.0) ctx.top_p = data.top_p;
        if (data.top_k > 0) ctx.top_k = data.top_k;
        ctx.backend = data.backend;
        if (data.cb_render) |cb| ctx.cb_render = cb;
        ctx.allocator = allocator;

        try op.loadModel(ctx, model_data, findSpecialToken, on_progress, allocator);

        ctx.perf_load_rss = getRSS();
        ctx.perf_load_time_ns = (nowMs() - t0_load) * std.time.ns_per_ms;
        return "";
    } else if (std.mem.eql(u8, data.type, "generate")) {
        if (ctx.gguf_uint8 != null) {
            const t0_gen = nowMs();
            const cb = data.cb_render;
            ctx.tools_json = data.tools_json;
            const result = try generate(ctx, data.chat_history orelse &.{}, cb, cancel, allocator);

            ctx.perf_gen_rss = getRSS();
            ctx.perf_gen_time_ns = (nowMs() - t0_gen) * std.time.ns_per_ms;
            return result;
        }
        return "";
    }
    return "";
}

// ---------------------------------------------------------------- migrated from encode.zig

pub const lfm2_think_open = "<think>";
pub const lfm2_think_close = "</think>";


pub fn lfmPreOpensThinking(tmpl: []const u8) bool {
    return std.mem.indexOf(u8, tmpl, "assistant\n" ++ lfm2_think_open) != null; //FIXME different between 230M class vs 1.2B class
}


fn encodeLfm(ctx: *c.Context, chat_history: []const c.ChatMessage, sys_prompt: []const u8, allocator: std.mem.Allocator) ![]i32 {
    var buf = std.array_list.AlignedManaged(u8, null).init(allocator);
    defer buf.deinit();

    const sys = std.mem.trim(u8, sys_prompt, " \t\r\n");
    if (ctx.tools_json.len > 0) {
        try buf.appendSlice("<|im_start|>system\n");
        if (sys.len > 0) {
            try buf.appendSlice(sys);
            try buf.append('\n');
        }
        try buf.appendSlice("List of tools: [");
        _ = try appendToolsJson(&buf, ctx.tools_json, ", ", allocator);
        try buf.appendSlice("]");
        try buf.appendSlice("<|im_end|>\n");
    } else if (sys_prompt.len > 0) {
        try buf.appendSlice("<|im_start|>system\n");
        try buf.appendSlice(sys);
        try buf.appendSlice("<|im_end|>\n");
    }
    for (chat_history) |msg| {
        try buf.appendSlice("<|im_start|>");
        try buf.appendSlice(msg.role);
        try buf.appendSlice("\n");
        try buf.appendSlice(std.mem.trim(u8, msg.content, " \t\r\n"));
        try buf.appendSlice("<|im_end|>\n");
    } // HACK LFM2 prompt: BOS, then ChatML turns. The template pre-opens the thinking block, so the generation prompt ends with the opener (model emits the closer).
    try buf.appendSlice("<|im_start|>assistant\n");
    if (ctx.config) |cfg| {
        if (cfg.is_lfm3) {
            //NOTE LFM3 template: thinking on => open token, off => open+close tokens.
            try buf.appendSlice(if (cfg.think) lfm2_think_open else lfm2_think_open ++ lfm2_think_close);
        } else if (ctx.tokenizer) |t| {
            if (cfg.think and lfmPreOpensThinking(t.chat_template)) try buf.appendSlice(lfm2_think_open);
        }
    }

    var tokens = try bpeEncode(ctx, buf.items, allocator);
    const t = ctx.tokenizer orelse return tokens;
    if (t.bos_token >= 0 and (tokens.len == 0 or tokens[0] != t.bos_token)) {
        const out = try allocator.alloc(i32, tokens.len + 1);
        out[0] = t.bos_token;
        @memcpy(out[1..], tokens);
        allocator.free(tokens);
        tokens = out;
    }
    return tokens;
}

fn vocabOffsetOf(ctx: *c.Context, i: usize) usize {
    const t = ctx.tokenizer orelse return 0;
    const bucket = i >> 8;
    var base: usize = @intCast(t.vocab_sparse_cum[bucket]);
    const lengths = t.vocab_lengths;
    const bucket_start = bucket << 8;
    var k = bucket_start;
    while (k < i) : (k += 1) {
        base += @as(usize, lengths[k]) + 8;
    }
    return base;
}

fn vocabString(ctx: *c.Context, i: usize) []const u8 {
    const t = ctx.tokenizer orelse return "";
    if (i >= t.vocab_size) return "";
    const len: usize = t.vocab_lengths[i];
    if (len == 0) return "";
    const off = vocabOffsetOf(ctx, i);
    const u8_data = ctx.gguf_uint8 orelse return "";
    return u8_data[off..][0..len];
}

fn parseHexByte(hex: []const u8) u8 {
    var val: u8 = 0;
    for (0..2) |i| {
        const ch = hex[i];
        val <<= 4;
        if (ch >= '0' and ch <= '9') {
            val |= (ch - '0');
        } else if (ch >= 'A' and ch <= 'F') {
            val |= (ch - ('A' - 10));
        } else if (ch >= 'a' and ch <= 'f') {
            val |= (ch - ('a' - 10));
        }
    }
    return val;
}

fn compareTokens(a: i32, b: i32, sk: []const u32, lens: []const u16, offs: []const u32, u8_data: []const u8) i32 {
    const la: i32 = @intCast(lens[@intCast(a)]);
    const lb: i32 = @intCast(lens[@intCast(b)]);
    const oa: i32 = @intCast(offs[@intCast(a)]);
    const ob: i32 = @intCast(offs[@intCast(b)]);
    const ml: i32 = if (la < lb) la else lb;
    const first: i32 = if (ml < 4) ml else 4;

    for (0..@as(usize, @intCast(first))) |k| {
        const d: i32 = @as(i32, u8_data[@as(usize, @intCast(oa + @as(i32, @intCast(k))))]) - @as(i32, u8_data[@as(usize, @intCast(ob + @as(i32, @intCast(k))))]);
        if (d != 0) return d;
    }

    if (ml >= 4) {
        const ka = sk[@intCast(a)];
        const kb = sk[@intCast(b)];
        if (ka < kb) return -1;
        if (ka > kb) return 1;
    }

    var k: i32 = 4;
    while (k < ml) : (k += 1) {
        const d: i32 = @as(i32, u8_data[@as(usize, @intCast(oa + k))]) - @as(i32, u8_data[@as(usize, @intCast(ob + k))]);
        if (d != 0) return d;
    }

    return la - lb;
}

fn buildSortedVocab(ctx: *c.Context, allocator: std.mem.Allocator) void {
    if (ctx.trie_node_id != null) return;
    const t = ctx.tokenizer orelse return;
    if (ctx.special_toks == null) {
        const types = t.token_types;
        var list = std.array_list.AlignedManaged(c.SpecialTok, null).init(allocator);
        for (types, 0..) |tt, i| {
            if (tt == 3 or tt == 4) {
                const piece = vocabString(ctx, i);
                if (piece.len > 0) list.append(.{ .id = @intCast(i), .piece = piece }) catch {};
            }
        }
        ctx.special_toks = list.toOwnedSlice() catch &.{};
    }
    const vocab_len = t.vocab_size;
    const lengths = t.vocab_lengths;
    const u8_data = ctx.gguf_uint8 orelse return;
    const sparse_cum = t.vocab_sparse_cum;

    const offsets = allocator.alloc(u32, vocab_len) catch return;
    defer allocator.free(offsets);

    for (0..sparse_cum.len) |bk| {
        var acc: u32 = sparse_cum[bk];
        var end = (bk + 1) << 8;
        if (end > vocab_len) end = vocab_len;
        var i = bk << 8;
        while (i < end) : (i += 1) {
            offsets[i] = acc;
            acc += @as(u32, lengths[i]) + 8;
        }
    }

    var count: usize = 0;
    var max_len: usize = 0;
    for (0..vocab_len) |i| {
        const li = lengths[i];
        if (li > 0) {
            count += 1;
            if (li > max_len) max_len = li;
        }
    }

    const indices = allocator.alloc(i32, count) catch return;
    defer allocator.free(indices);
    var w: usize = 0;
    for (0..vocab_len) |i| {
        if (lengths[i] > 0) {
            indices[w] = @intCast(i);
            w += 1;
        }
    }

    var idx_arr = allocator.alloc(i32, count) catch return;
    defer allocator.free(idx_arr);
    for (0..count) |i| idx_arr[i] = indices[i];

    const sort_key = allocator.alloc(u32, vocab_len) catch return;
    defer allocator.free(sort_key);
    for (0..count) |i| {
        const idx: usize = @intCast(indices[i]);
        const slen = lengths[idx];
        const off = offsets[idx];
        const b0: u32 = u8_data[off];
        const b1: u32 = if (slen > 1) u8_data[off + 1] else 0;
        const b2: u32 = if (slen > 2) u8_data[off + 2] else 0;
        const b3: u32 = if (slen > 3) u8_data[off + 3] else 0;
        sort_key[idx] = (b0 << 24) | (b1 << 16) | (b2 << 8) | b3;
    }

    {
        const StackFrame = struct { l: usize, r: usize };
        var stack: [64]StackFrame = undefined;
        var sp: usize = 0;
        stack[sp] = .{ .l = 0, .r = count - 1 };
        sp += 1;
        while (sp > 0) {
            sp -= 1;
            const l = stack[sp].l;
            const r = stack[sp].r;
            if (l >= r) continue;
            var i: i64 = @as(i64, @intCast(l)) - 1;
            var j: i64 = @intCast(r);
            const pivot = idx_arr[r];
            while (true) {
                while (true) {
                    i += 1;
                    if (i >= @as(i64, @intCast(r))) break;
                    if (compareTokens(idx_arr[@intCast(i)], pivot, sort_key, lengths, offsets, u8_data) > 0) break;
                }
                while (true) {
                    j -= 1;
                    if (j <= @as(i64, @intCast(l))) break;
                    if (compareTokens(idx_arr[@intCast(j)], pivot, sort_key, lengths, offsets, u8_data) < 0) break;
                }
                if (i >= j) break;
                const swap = idx_arr[@intCast(i)];
                idx_arr[@intCast(i)] = idx_arr[@intCast(j)];
                idx_arr[@intCast(j)] = swap;
            }
            const pivot_swap = idx_arr[@intCast(i)];
            idx_arr[@intCast(i)] = idx_arr[r];
            idx_arr[r] = pivot_swap;
            if (i > 0 and l < @as(usize, @intCast(i - 1))) {
                stack[sp] = .{ .l = l, .r = @intCast(i - 1) };
                sp += 1;
            }
            if (@as(usize, @intCast(i + 1)) < r) {
                stack[sp] = .{ .l = @intCast(i + 1), .r = r };
                sp += 1;
            }
        }
    }

    var total_nodes: usize = 1;
    var prev_off: i64 = 0;
    var prev_len: usize = 0;
    for (0..count) |m| {
        const idx: usize = @intCast(idx_arr[m]);
        const off: i64 = offsets[idx];
        const s_len = lengths[idx];
        const min_len = if (prev_len < s_len) prev_len else s_len;
        var lcp: usize = 0;
        while (lcp < min_len and u8_data[@as(usize, @intCast(prev_off + @as(i64, @intCast(lcp))))] == u8_data[@as(usize, @intCast(off + @as(i64, @intCast(lcp))))]) lcp += 1;
        total_nodes += s_len - lcp;
        prev_off = off;
        prev_len = s_len;
    }

    const total_edges = total_nodes - 1;

    const node_id = allocator.alloc(i32, total_nodes) catch return;
    for (0..total_nodes) |i| node_id[i] = -1;
    const child_start = allocator.alloc(i32, total_nodes + 1) catch return;
    for (0..total_nodes + 1) |i| child_start[i] = 0;
    const edge_char = allocator.alloc(u8, total_edges) catch return;
    const edge_target = allocator.alloc(i32, total_edges) catch return;

    var path = allocator.alloc(usize, max_len + 1) catch return;
    defer allocator.free(path);
    path[0] = 0;
    var node_idx: usize = 1;
    prev_off = 0;
    prev_len = 0;
    for (0..count) |m| {
        const idx: usize = @intCast(idx_arr[m]);
        const off: i64 = offsets[idx];
        const s_len = lengths[idx];
        const min_len = if (prev_len < s_len) prev_len else s_len;
        var lcp: usize = 0;
        while (lcp < min_len and u8_data[@as(usize, @intCast(prev_off + @as(i64, @intCast(lcp))))] == u8_data[@as(usize, @intCast(off + @as(i64, @intCast(lcp))))]) lcp += 1;
        var j = lcp;
        while (j < s_len) : (j += 1) {
            const parent = path[j];
            child_start[parent + 1] += 1;
            const new_node = node_idx;
            node_idx += 1;
            path[j + 1] = new_node;
        }
        prev_off = off;
        prev_len = s_len;
    }

    for (1..total_nodes + 1) |n| child_start[n] += child_start[n - 1];

    var write_cursor = allocator.alloc(i32, total_nodes) catch return;
    defer allocator.free(write_cursor);
    for (0..total_nodes) |i| write_cursor[i] = child_start[i];

    path[0] = 0;
    node_idx = 1;
    prev_off = 0;
    prev_len = 0;
    for (0..count) |m| {
        const idx: usize = @intCast(idx_arr[m]);
        const off: i64 = offsets[idx];
        const s_len = lengths[idx];
        const min_len = if (prev_len < s_len) prev_len else s_len;
        var lcp: usize = 0;
        while (lcp < min_len and u8_data[@as(usize, @intCast(prev_off + @as(i64, @intCast(lcp))))] == u8_data[@as(usize, @intCast(off + @as(i64, @intCast(lcp))))]) lcp += 1;
        var j = lcp;
        while (j < s_len) : (j += 1) {
            const parent = path[j];
            const new_node = node_idx;
            node_idx += 1;
            const ww = write_cursor[parent];
            write_cursor[parent] = ww + 1;
            edge_char[@intCast(ww)] = u8_data[@as(usize, @intCast(off + @as(i64, @intCast(j))))];
            edge_target[@intCast(ww)] = @intCast(new_node);
            path[j + 1] = new_node;
        }
        node_id[path[s_len]] = @intCast(idx);
        prev_off = off;
        prev_len = s_len;
    }

    ctx.trie_node_id = node_id;
    ctx.trie_child_start = child_start;
    ctx.trie_edge_char = edge_char;
    ctx.trie_edge_target = edge_target;
}

fn buildTiktokenByteToUnicodeMap(ctx: *c.Context, allocator: std.mem.Allocator) void {
    if (ctx.tiktoken_byte_to_unicode != null) return;

    var map = std.AutoHashMap(i32, i32).init(allocator);
    var n: i32 = 0;
    for (0..256) |b_raw| {
        const b: i32 = @intCast(b_raw);
        if ((b >= 33 and b <= 126) or (b >= 161 and b <= 172) or (b >= 174 and b <= 255)) {
            map.put(b, b) catch {};
        } else {
            map.put(b, 256 + n) catch {};
            n += 1;
        }
    }
    ctx.tiktoken_byte_to_unicode = map;
}

fn buildTiktokenMap(ctx: *c.Context, allocator: std.mem.Allocator) void {
    if (ctx.tiktoken_unicode_to_byte != null) return;
    var map = std.AutoHashMap(i32, i32).init(allocator);
    var n: i32 = 0;
    for (0..256) |b_raw| {
        const b: i32 = @intCast(b_raw);
        if ((b >= 33 and b <= 126) or (b >= 161 and b <= 172) or (b >= 174 and b <= 255)) {
            map.put(b, b) catch {};
        } else {
            map.put(256 + n, b) catch {};
            n += 1;
        }
    }
    ctx.tiktoken_unicode_to_byte = map;
}

pub fn tokenToBytes(ctx: *c.Context, token: i32) []const u8 {
    if (token < 0 or token >= @as(i32, @intCast((ctx.tokenizer orelse return "").vocab_size))) return "";
    const piece = vocabString(ctx, @intCast(token));
    if (piece.len == 0) return "";
    if (piece.len >= 6 and piece[0] == '<' and piece[1] == '0' and piece[2] == 'x') {
        const hex = piece[3..5];
        const byte = parseHexByte(hex);
        const buf = &ctx.token_to_bytes_buf;
        buf[0] = byte;
        return buf[0..1];
    }
    buildTiktokenMap(ctx, ctx.allocator orelse return "");
    const map = ctx.tiktoken_unicode_to_byte orelse return piece;
    const buf = &ctx.token_to_bytes_buf;
    var len: usize = 0;
    var i: usize = 0;
    while (i < piece.len) {
        var cp: i32 = piece[i];
        if (cp & 0x80 != 0) {
            var extra: usize = 0;
            if (cp & 0xE0 == 0xC0) {
                cp &= 0x1F;
                extra = 1;
            } else if (cp & 0xF0 == 0xE0) {
                cp &= 0x0F;
                extra = 2;
            } else if (cp & 0xF8 == 0xF0) {
                cp &= 0x07;
                extra = 3;
            } else {
                i += 1;
                continue;
            }
            var j: usize = 1;
            while (j <= extra and i + j < piece.len) : (j += 1) {
                cp = (cp << 6) | (piece[i + j] & 0x3F);
            }
            i += 1 + extra;
        } else {
            i += 1;
        }
        const mapped = map.get(cp) orelse cp;
        buf[len] = @as(u8, @intCast(mapped & 0xFF));
        len += 1;
    }
    return buf[0..len];
}

fn textToTiktoken(text: []const u8, allocator: std.mem.Allocator) ![]u8 {
    var parts = std.array_list.AlignedManaged(u8, null).init(allocator);
    errdefer parts.deinit();

    var n: u32 = 0;
    var byte_to_unicode: [256]u32 = undefined;
    for (0..256) |b| {
        const ub = @as(u8, @intCast(b));
        if ((ub >= 33 and ub <= 126) or (ub >= 161 and ub <= 172) or (ub >= 174 and ub <= 255)) {
            byte_to_unicode[b] = ub;
        } else {
            byte_to_unicode[b] = 256 + n;
            n += 1;
        }
    }

    for (text) |b| {
        const cp = byte_to_unicode[b];
        if (cp < 0x80) {
            try parts.append(@as(u8, @intCast(cp)));
        } else if (cp < 0x800) {
            try parts.append(@as(u8, @intCast(0xC0 | (cp >> 6))));
            try parts.append(@as(u8, @intCast(0x80 | (cp & 0x3F))));
        } else if (cp < 0x10000) {
            try parts.append(@as(u8, @intCast(0xE0 | (cp >> 12))));
            try parts.append(@as(u8, @intCast(0x80 | ((cp >> 6) & 0x3F))));
            try parts.append(@as(u8, @intCast(0x80 | (cp & 0x3F))));
        } else {
            try parts.append(@as(u8, @intCast(0xF0 | (cp >> 18))));
            try parts.append(@as(u8, @intCast(0x80 | ((cp >> 12) & 0x3F))));
            try parts.append(@as(u8, @intCast(0x80 | ((cp >> 6) & 0x3F))));
            try parts.append(@as(u8, @intCast(0x80 | (cp & 0x3F))));
        }
    }
    return parts.toOwnedSlice();
}

fn greedyEncode(ctx: *c.Context, seg: []const u8, tokens: *std.array_list.AlignedManaged(i32, null)) !void {
    const t_node_id = ctx.trie_node_id orelse return;
    const t_child_start = ctx.trie_child_start orelse return;
    const t_edge_char = ctx.trie_edge_char orelse return;
    const t_edge_target = ctx.trie_edge_target orelse return;

    const byte_len = seg.len;
    var pos: usize = 0;
    while (pos < byte_len) {
        var node: usize = 0;
        var best_id: i32 = -1;
        var best_len: usize = 0;
        var j = pos;
        while (j < byte_len) : (j += 1) {
            const ch = seg[j];
            const ss = t_child_start[node];
            const e = t_child_start[node + 1];
            var next: i64 = -1;
            var k = ss;
            while (k < e) : (k += 1) {
                if (t_edge_char[@intCast(k)] == ch) {
                    next = t_edge_target[@intCast(k)];
                    break;
                }
            }
            if (next == -1) break;
            node = @intCast(next);
            const nid = t_node_id[node];
            if (nid >= 0) {
                best_id = nid;
                best_len = j - pos + 1;
            }
        }

        if (best_id != -1) {
            try tokens.append(best_id);
            pos += best_len;
        } else {
            pos += 1;
        }
    }
}

fn bpeEncode(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) ![]i32 {
    if (ctx.tokenizer) |tok| {
        if (isLlama3Pre(tok.pre)) return llama3Encode(ctx, text, allocator);
        if (std.mem.eql(u8, tok.pre, "qwen35")) return qwen35Encode(ctx, text, allocator);
        if (isGpt2Pre(tok.pre)) return gpt2Encode(ctx, text, allocator);
    }
    buildSortedVocab(ctx, allocator);
    if (ctx.trie_node_id == null) return error.TrieNotBuilt;

    const tiktok = try textToTiktoken(text, allocator);
    defer allocator.free(tiktok);

    var tokens = std.array_list.AlignedManaged(i32, null).init(allocator);
    errdefer tokens.deinit();

    const specials = ctx.special_toks orelse &.{};
    const byte_len = tiktok.len;
    var pos: usize = 0;
    var seg_start: usize = 0;
    while (pos < byte_len) {
        var best_id: i32 = -1;
        var best_len: usize = 0;
        for (specials) |sp| {
            const pl = sp.piece.len;
            if (pl == 0 or pl <= best_len) continue;
            if (pos + pl <= byte_len and std.mem.eql(u8, tiktok[pos..][0..pl], sp.piece)) {
                best_id = sp.id;
                best_len = pl;
            }
        }
        if (best_id != -1) {
            try greedyEncode(ctx, tiktok[seg_start..pos], &tokens);
            try tokens.append(best_id);
            pos += best_len;
            seg_start = pos;
        } else {
            pos += 1;
        }
    }
    try greedyEncode(ctx, tiktok[seg_start..byte_len], &tokens);

    return tokens.toOwnedSlice();
}

fn appendToolsJson(buf: *std.array_list.AlignedManaged(u8, null), tools_json: []const u8, sep: []const u8, allocator: std.mem.Allocator) !bool {
    if (tools_json.len == 0) return false;
    const parsed = std.json.parseFromSlice(std.json.Value, allocator, tools_json, .{}) catch return error.InvalidTools;
    defer parsed.deinit();
    const arr = switch (parsed.value) {
        .array => |a| a,
        else => return error.InvalidTools,
    };
    for (arr.items, 0..) |item, i| {
        if (i > 0) try buf.appendSlice(sep);
        const text = try std.json.Stringify.valueAlloc(allocator, item, .{});
        defer allocator.free(text);
        try appendSpacedJson(buf, text);
    }
    return arr.items.len > 0;
}

fn appendSpacedJson(out: *std.array_list.AlignedManaged(u8, null), compact: []const u8) !void {
    var in_str = false;
    var i: usize = 0;
    while (i < compact.len) : (i += 1) {
        const ch = compact[i];
        try out.append(ch);
        if (in_str) {
            if (ch == 0x5c) {
                i += 1;
                if (i < compact.len) try out.append(compact[i]);
            } else if (ch == '"') {
                in_str = false;
            }
        } else if (ch == '"') {
            in_str = true;
        } else if (ch == ':' or ch == ',') {
            try out.append(' ');
        }
    }
}

pub const qwen35_think_off = "<think>\n\n</think>\n\n";
pub const qwen35_think_open = "<think>\n"; //FIXME : - pathetic workaround to precent having to code the jinja

const qwen35_tools_header = "# Tools\n\nYou have access to the following functions:\n\n<tools>";

const qwen35_tools_format = "\n\nIf you choose to call a function ONLY reply in the following format with NO suffix:\n\n" ++
    "<tool_call>\n<function=example_function_name>\n<parameter=example_parameter_1>\nvalue_1\n</parameter>\n" ++
    "<parameter=example_parameter_2>\nThis is the value for the second parameter\nthat can span\nmultiple lines\n</parameter>\n" ++
    "</function>\n</tool_call>\n\n" ++
    "<IMPORTANT>\nReminder:\n" ++
    "- Function calls MUST follow the specified format: an inner <function=...></function> block must be nested within <tool_call></tool_call> XML tags\n" ++
    "- Required parameters MUST be specified\n" ++
    "- You may provide optional reasoning for your function call in natural language BEFORE the function call, but NOT after\n" ++
    "- If there is no function call available, answer the question like normal with your current knowledge and do not tell the user about function calls\n" ++
    "</IMPORTANT>";

fn encodeQwen35(ctx: *c.Context, chat_history: []const c.ChatMessage, sys_prompt: []const u8, allocator: std.mem.Allocator) ![]i32 {
    var buf = std.array_list.AlignedManaged(u8, null).init(allocator);
    defer buf.deinit();

    const sys = std.mem.trim(u8, sys_prompt, " \t\r\n");
    var tools_present = false;
    if (ctx.tools_json.len > 0) {
        try buf.appendSlice("<|im_start|>system\n");
        try buf.appendSlice(qwen35_tools_header);
        try buf.appendSlice("\n");
        tools_present = try appendToolsJson(&buf, ctx.tools_json, "\n", allocator);
        try buf.appendSlice("\n</tools>");
        try buf.appendSlice(qwen35_tools_format);
        if (sys.len > 0) {
            try buf.appendSlice("\n\n");
            try buf.appendSlice(sys);
        }
        try buf.appendSlice("<|im_end|>\n");
    } else if (sys_prompt.len > 0) {
        try buf.appendSlice("<|im_start|>system\n");
        try buf.appendSlice(sys);
        try buf.appendSlice("<|im_end|>\n");
    }
    for (chat_history) |msg| {
        if (tools_present and std.mem.eql(u8, msg.role, "system")) continue;
        try buf.appendSlice("<|im_start|>");
        try buf.appendSlice(msg.role);
        try buf.appendSlice("\n");
        try buf.appendSlice(std.mem.trim(u8, msg.content, " \t\r\n"));
        try buf.appendSlice("<|im_end|>\n");
    }
    try buf.appendSlice("<|im_start|>assistant\n");
    try buf.appendSlice(if (if (ctx.config) |cfg| cfg.think else true) qwen35_think_open else qwen35_think_off);

    return bpeEncode(ctx, buf.items, allocator);
}

const granite_default_system = "You are a helpful assistant. Please ensure responses are professional, accurate, and safe.";





fn trieLookup(ctx: *c.Context, s: []const u8) i32 {
    const node_id = ctx.trie_node_id orelse return -1;
    const child_start = ctx.trie_child_start orelse return -1;
    const edge_char = ctx.trie_edge_char orelse return -1;
    const edge_target = ctx.trie_edge_target orelse return -1;
    var node: usize = 0;
    for (s) |ch| {
        const ss = child_start[node];
        const e = child_start[node + 1];
        var next: i64 = -1;
        var k = ss;
        while (k < e) : (k += 1) {
            if (edge_char[@intCast(k)] == ch) {
                next = edge_target[@intCast(k)];
                break;
            }
        }
        if (next == -1) return -1;
        node = @intCast(next);
    }
    return node_id[node];
}

fn ensureBpeRanks(ctx: *c.Context, allocator: std.mem.Allocator) void {
    if (ctx.g4_bpe_ranks != null) return;
    const t = ctx.tokenizer orelse return;
    var map = std.StringHashMap(u32).init(allocator);
    for (t.merges, 0..) |m, idx| {
        var sp: usize = 1;
        while (sp < m.len and m[sp] != ' ') sp += 1;
        if (sp >= m.len) continue;
        const key = std.fmt.allocPrint(allocator, "{s}\x00{s}", .{ m[0..sp], m[sp + 1 ..] }) catch continue;
        map.put(key, @intCast(idx)) catch {};
    }
    ctx.g4_bpe_ranks = map;
}

fn bpeMergeSegment(ctx: *c.Context, seg: []const u8, tokens: *std.array_list.AlignedManaged(i32, null), arena: std.mem.Allocator) !void {
    if (seg.len == 0) return;
    const ranks = ctx.g4_bpe_ranks orelse return;

    var syms = std.array_list.AlignedManaged([]const u8, null).init(arena);
    var i: usize = 0;
    while (i < seg.len) {
        const cl = std.unicode.utf8ByteSequenceLength(seg[i]) catch 1;
        const n = @min(@as(usize, cl), seg.len - i);
        try syms.append(seg[i..][0..n]);
        i += n;
    }

    var keybuf: [2048]u8 = undefined;
    while (syms.items.len >= 2) {
        var best_rank: u32 = std.math.maxInt(u32);
        var best_i: usize = std.math.maxInt(usize);
        var j: usize = 0;
        while (j + 1 < syms.items.len) : (j += 1) {
            const a = syms.items[j];
            const b = syms.items[j + 1];
            if (a.len + b.len + 1 > keybuf.len) continue;
            @memcpy(keybuf[0..a.len], a);
            keybuf[a.len] = 0;
            @memcpy(keybuf[a.len + 1 ..][0..b.len], b);
            const key = keybuf[0 .. a.len + 1 + b.len];
            if (ranks.get(key)) |r| {
                if (r < best_rank) {
                    best_rank = r;
                    best_i = j;
                }
            }
        }
        if (best_i == std.math.maxInt(usize)) break;
        const merged = try std.mem.concat(arena, u8, &.{ syms.items[best_i], syms.items[best_i + 1] });
        syms.items[best_i] = merged;
        _ = syms.orderedRemove(best_i + 1);
    }

    for (syms.items) |sym| {
        const id = trieLookup(ctx, sym);
        if (id >= 0) {
            try tokens.append(id);
        } else {
            try greedyEncode(ctx, sym, tokens);
        }
    }
}

fn bpeChunk(ctx: *c.Context, chunk: []const u8, tokens: *std.array_list.AlignedManaged(i32, null), arena: std.mem.Allocator) !void {
    var i: usize = 0;
    while (i < chunk.len) {
        const is_nl = chunk[i] == '\n';
        var j = i;
        while (j < chunk.len and (chunk[j] == '\n') == is_nl) j += 1;
        try bpeMergeSegment(ctx, chunk[i..j], tokens, arena);
        i = j;
    }
}

// GPT-2 / ModernBERT pre-tokenizer. llama.cpp maps tokenizer.ggml.pre == "modern-bert" to
// LLAMA_VOCAB_PRE_TYPE_GPT2, whose regex is
//   's|'t|'re|'ve|'m|'ll|'d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)
// Port of unicode_regex_split_custom_gpt2 (llama.cpp src/unicode.cpp). The codepoint
// classifier is range-based, not the full Unicode category table.
const CptFlags = struct {
    letter: bool = false,
    number: bool = false,
    mark: bool = false,
    ws: bool = false,
    in_range: bool = false,
};

fn cptFlags(cp: u32) CptFlags {
    if (cp == ' ' or (cp >= 0x09 and cp <= 0x0D) or cp == 0x85 or cp == 0xA0 or cp == 0x1680 or
        (cp >= 0x2000 and cp <= 0x200A) or cp == 0x2028 or cp == 0x2029 or cp == 0x202F or
        cp == 0x205F or cp == 0x3000)
    {
        return .{ .ws = true, .in_range = true };
    }
    if ((cp >= 0x0300 and cp <= 0x036F) or (cp >= 0x0483 and cp <= 0x0489) or (cp >= 0x0591 and cp <= 0x05BD) or
        (cp >= 0x0610 and cp <= 0x061A) or (cp >= 0x064B and cp <= 0x065F) or cp == 0x0670 or
        (cp >= 0x06D6 and cp <= 0x06DC) or (cp >= 0x06DF and cp <= 0x06E4) or (cp >= 0x06E7 and cp <= 0x06E8) or
        (cp >= 0x06EA and cp <= 0x06ED) or cp == 0x0711 or (cp >= 0x0730 and cp <= 0x074A) or
        (cp >= 0x07A6 and cp <= 0x07B0) or (cp >= 0x07EB and cp <= 0x07F3) or
        (cp >= 0x1AB0 and cp <= 0x1AFF) or (cp >= 0x1DC0 and cp <= 0x1DFF) or
        (cp >= 0x20D0 and cp <= 0x20FF) or (cp >= 0xFE20 and cp <= 0xFE2F))
    {
        return .{ .mark = true, .in_range = true };
    }
    if ((cp >= '0' and cp <= '9') or (cp >= 0x660 and cp <= 0x669) or (cp >= 0x6F0 and cp <= 0x6F9) or
        (cp >= 0x966 and cp <= 0x96F) or (cp >= 0xFF10 and cp <= 0xFF19) or cp == 0xB2 or cp == 0xB3 or
        cp == 0xB9 or (cp >= 0xBC and cp <= 0xBE))
    {
        return .{ .number = true, .in_range = true };
    }
    if ((cp >= 'A' and cp <= 'Z') or (cp >= 'a' and cp <= 'z') or cp == 0xAA or cp == 0xB5 or cp == 0xBA or
        (cp >= 0xC0 and cp <= 0xD6) or (cp >= 0xD8 and cp <= 0xF6) or (cp >= 0xF8 and cp <= 0x2C1) or
        (cp >= 0x370 and cp <= 0x3FF) or (cp >= 0x400 and cp <= 0x52F) or (cp >= 0x531 and cp <= 0x58F) or
        (cp >= 0x5D0 and cp <= 0x5EA) or (cp >= 0x620 and cp <= 0x64A) or (cp >= 0x900 and cp <= 0x97F) or
        (cp >= 0xE00 and cp <= 0xE7F) or (cp >= 0x1E00 and cp <= 0x1FFF) or (cp >= 0x2C60 and cp <= 0x2C7F) or
        (cp >= 0x3040 and cp <= 0x30FF) or (cp >= 0x3400 and cp <= 0x4DBF) or (cp >= 0x4E00 and cp <= 0x9FFF) or
        (cp >= 0xA720 and cp <= 0xA7FF) or (cp >= 0xAC00 and cp <= 0xD7AF) or (cp >= 0xF900 and cp <= 0xFAFF) or
        (cp >= 0x20000 and cp <= 0x3134F))
    {
        return .{ .letter = true, .in_range = true };
    }
    return .{ .in_range = true };
}

fn emitGpt2Word(ctx: *c.Context, word: []const u8, tokens: *std.array_list.AlignedManaged(i32, null), arena: std.mem.Allocator) !void {
    if (word.len == 0) return;
    const enc_bytes = try textToTiktoken(word, arena);
    try bpeMergeSegment(ctx, enc_bytes, tokens, arena);
}

fn gpt2EncodeSegment(
    ctx: *c.Context,
    text: []const u8,
    tokens: *std.array_list.AlignedManaged(i32, null),
    scratch: std.mem.Allocator,
    arena: std.mem.Allocator,
) !void {
    if (text.len == 0) return;

    var cps = std.array_list.AlignedManaged(u32, null).init(scratch);
    defer cps.deinit();
    var offs = std.array_list.AlignedManaged(usize, null).init(scratch);
    defer offs.deinit();

    var i: usize = 0;
    while (i < text.len) {
        const cl = std.unicode.utf8ByteSequenceLength(text[i]) catch 1;
        const m = @min(@as(usize, cl), text.len - i);
        const cp = std.unicode.utf8Decode(text[i..][0..m]) catch 0xFFFD;
        try cps.append(cp);
        try offs.append(i);
        i += m;
    }
    try offs.append(text.len);

    const n = cps.items.len;
    var pos: usize = 0;
    while (pos < n) {
        const start = pos;
        const ch = cps.items[pos];
        var matched = false;

        if (ch == '\'' and pos + 1 < n) {
            const nx = cps.items[pos + 1];
            if (nx == 's' or nx == 't' or nx == 'm' or nx == 'd') {
                pos += 2;
                matched = true;
            } else if (pos + 2 < n) {
                const n2 = cps.items[pos + 2];
                if ((nx == 'r' and n2 == 'e') or (nx == 'v' and n2 == 'e') or (nx == 'l' and n2 == 'l')) {
                    pos += 3;
                    matched = true;
                }
            }
        }
        if (matched) {
            try emitGpt2Word(ctx, text[offs.items[start]..offs.items[pos]], tokens, arena);
            continue;
        }

        const f = cptFlags(ch);
        const lead = ch == ' ';
        const f2 = if (lead and pos + 1 < n) cptFlags(cps.items[pos + 1]) else f;

        if (f2.letter or f2.number or (f2.in_range and !f2.ws and !f2.letter and !f2.number)) {
            var p = pos + @as(usize, if (lead) 1 else 0);
            while (true) {
                const g = if (p < n) cptFlags(cps.items[p]) else CptFlags{};
                if (f2.letter) {
                    if (!g.letter) break;
                } else if (f2.number) {
                    if (!g.number) break;
                } else if (!g.in_range or g.ws or g.letter or g.number) break;
                p += 1;
            }
            pos = p;
            try emitGpt2Word(ctx, text[offs.items[start]..offs.items[pos]], tokens, arena);
            continue;
        }

        var nw: usize = 0;
        while (pos + nw < n and cptFlags(cps.items[pos + nw]).ws) nw += 1;

        if (nw > 1 and pos + nw < n) {
            pos += nw - 1;
            try emitGpt2Word(ctx, text[offs.items[start]..offs.items[pos]], tokens, arena);
            continue;
        }
        if (nw > 0) {
            pos += nw;
            try emitGpt2Word(ctx, text[offs.items[start]..offs.items[pos]], tokens, arena);
            continue;
        }

        pos += 1;
        try emitGpt2Word(ctx, text[offs.items[start]..offs.items[pos]], tokens, arena);
    }
}

fn gpt2Encode(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) ![]i32 {
    buildSortedVocab(ctx, allocator);
    if (ctx.trie_node_id == null) return error.TrieNotBuilt;
    ensureBpeRanks(ctx, allocator);

    var scratch = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer scratch.deinit();
    var arena = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena.deinit();

    var tokens = std.array_list.AlignedManaged(i32, null).init(allocator);
    errdefer tokens.deinit();

    const specials = ctx.special_toks orelse &.{};
    var pos: usize = 0;
    var seg_start: usize = 0;
    while (pos < text.len) {
        var best_id: i32 = -1;
        var best_len: usize = 0;
        for (specials) |sp| {
            const pl = sp.piece.len;
            if (pl == 0 or pl <= best_len) continue;
            if (pos + pl <= text.len and std.mem.eql(u8, text[pos..][0..pl], sp.piece)) {
                best_id = sp.id;
                best_len = pl;
            }
        }
        if (best_id != -1) {
            try gpt2EncodeSegment(ctx, text[seg_start..pos], &tokens, scratch.allocator(), arena.allocator());
            try tokens.append(best_id);
            pos += best_len;
            seg_start = pos;
        } else {
            pos += 1;
        }
    }
    try gpt2EncodeSegment(ctx, text[seg_start..], &tokens, scratch.allocator(), arena.allocator());

    return tokens.toOwnedSlice();
}

//TODO GPT2-family pre-tokenizer (llamacpp: unicode_regex_split_custom_gpt2). Used by "gpt2"/"granite-docling"/etc.
fn isGpt2Pre(pre: []const u8) bool {
    const names = [_][]const u8{"modern-bert"};
    for (names) |n| if (std.mem.eql(u8, pre, n)) return true;
    return false;
}

//TODO LLAMA3 pre-tokenizer (llamacpp: unicode_regex_split_custom_llama3). Used by pre "lfm2"/"falcon-h1".
fn isLlama3Pre(pre: []const u8) bool {
    const names = [_][]const u8{"lfm2"};
    for (names) |n| if (std.mem.eql(u8, pre, n)) return true;
    return false;
}

fn toLowerAscii(cp0: u32) u32 {
    return if (cp0 >= 'A' and cp0 <= 'Z') cp0 + 32 else cp0;
}

fn l3Flags(cps: []const u32, p: usize) CptFlags {
    return if (p < cps.len) cptFlags(cps[p]) else CptFlags{};
}

fn emitLlama3(ctx: *c.Context, text: []const u8, offs: []const usize, prev_end: *usize, end: usize, tokens: *std.array_list.AlignedManaged(i32, null), arena: std.mem.Allocator) !void {
    if (end > prev_end.*) {
        try emitGpt2Word(ctx, text[offs[prev_end.*]..offs[end]], tokens, arena);
    }
    prev_end.* = end;
}

fn llama3EncodeSegment(ctx: *c.Context, text: []const u8, tokens: *std.array_list.AlignedManaged(i32, null), scratch: std.mem.Allocator, arena: std.mem.Allocator) !void {
    if (text.len == 0) return;
    var cps = std.array_list.AlignedManaged(u32, null).init(scratch);
    defer cps.deinit();
    var offs = std.array_list.AlignedManaged(usize, null).init(scratch);
    defer offs.deinit();
    var i: usize = 0;
    while (i < text.len) {
        const cl = std.unicode.utf8ByteSequenceLength(text[i]) catch 1;
        const m = @min(@as(usize, cl), text.len - i);
        const cp = std.unicode.utf8Decode(text[i..][0..m]) catch 0xFFFD;
        try cps.append(cp);
        try offs.append(i);
        i += m;
    }
    try offs.append(text.len);
    const n = cps.items.len;
    var pos: usize = 0;
    var prev_end: usize = 0;
    while (pos < n) {
        const cpt = cps.items[pos];
        const f = cptFlags(cpt);
        if (cpt == '\'' and pos + 1 < n) {
            const nx = toLowerAscii(cps.items[pos + 1]);
            if (nx == 's' or nx == 't' or nx == 'm' or nx == 'd') {
                pos += 2;
                try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                continue;
            }
            if (pos + 2 < n) {
                const n2 = toLowerAscii(cps.items[pos + 2]);
                if ((nx == 'r' and n2 == 'e') or (nx == 'v' and n2 == 'e') or (nx == 'l' and n2 == 'l')) {
                    pos += 3;
                    try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                    continue;
                }
            }
        }
        if (!(cpt == '\r' or cpt == '\n' or f.number)) {
            if (f.letter or l3Flags(cps.items, pos + 1).letter) {
                pos += 1;
                while (pos < n and l3Flags(cps.items, pos).letter) pos += 1;
                try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                continue;
            }
        }
        if (f.number) {
            const ini = pos;
            var ini2 = pos;
            while (pos < n and l3Flags(cps.items, pos).number) {
                pos += 1;
                if (pos - ini2 >= 3) {
                    try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                    ini2 = pos;
                }
            }
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            _ = ini;
            continue;
        }
        const f2 = if (cpt == ' ') l3Flags(cps.items, pos + 1) else f;
        if (!(f2.ws or f2.letter or f2.number)) {
            if (cpt == ' ') pos += 1;
            while (pos < n) {
                const g = cptFlags(cps.items[pos]);
                if (g.ws or g.letter or g.number) break;
                pos += 1;
            }
            while (pos < n and (cps.items[pos] == '\r' or cps.items[pos] == '\n')) pos += 1;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        var nw: usize = 0;
        var last_rn: usize = 0;
        while (pos + nw < n and cptFlags(cps.items[pos + nw]).ws) {
            const c2 = cps.items[pos + nw];
            if (c2 == '\r' or c2 == '\n') last_rn = pos + nw + 1;
            nw += 1;
        }
        if (last_rn > 0) {
            pos = last_rn;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        if (nw > 1 and pos + nw < n) {
            pos += nw - 1;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        if (nw > 0) {
            pos += nw;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        pos += 1;
        try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
    }
}

fn llama3Encode(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) ![]i32 {
    buildSortedVocab(ctx, allocator);
    if (ctx.trie_node_id == null) return error.TrieNotBuilt;
    ensureBpeRanks(ctx, allocator);

    var scratch = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer scratch.deinit();
    var arena = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena.deinit();

    var tokens = std.array_list.AlignedManaged(i32, null).init(allocator);
    errdefer tokens.deinit();

    const specials = ctx.special_toks orelse &.{};
    var pos: usize = 0;
    var seg_start: usize = 0;
    while (pos < text.len) {
        var best_id: i32 = -1;
        var best_len: usize = 0;
        for (specials) |sp| {
            const pl = sp.piece.len;
            if (pl == 0 or pl <= best_len) continue;
            if (pos + pl <= text.len and std.mem.eql(u8, text[pos..][0..pl], sp.piece)) {
                best_id = sp.id;
                best_len = pl;
            }
        }
        if (best_id != -1) {
            try llama3EncodeSegment(ctx, text[seg_start..pos], &tokens, scratch.allocator(), arena.allocator());
            try tokens.append(best_id);
            pos += best_len;
            seg_start = pos;
        } else {
            pos += 1;
        }
    }
    try llama3EncodeSegment(ctx, text[seg_start..], &tokens, scratch.allocator(), arena.allocator());

    return tokens.toOwnedSlice();
}

fn qwen35EncodeSegment(ctx: *c.Context, text: []const u8, tokens: *std.array_list.AlignedManaged(i32, null), scratch: std.mem.Allocator, arena: std.mem.Allocator) !void {
    if (text.len == 0) return;
    var cps = std.array_list.AlignedManaged(u32, null).init(scratch);
    defer cps.deinit();
    var offs = std.array_list.AlignedManaged(usize, null).init(scratch);
    defer offs.deinit();
    var i: usize = 0;
    while (i < text.len) {
        const cl = std.unicode.utf8ByteSequenceLength(text[i]) catch 1;
        const m = @min(@as(usize, cl), text.len - i);
        const cp = std.unicode.utf8Decode(text[i..][0..m]) catch 0xFFFD;
        try cps.append(cp);
        try offs.append(i);
        i += m;
    }
    try offs.append(text.len);
    const n = cps.items.len;
    var pos: usize = 0;
    var prev_end: usize = 0;
    while (pos < n) {
        const cpt = cps.items[pos];
        const f = cptFlags(cpt);
        if (cpt == '\'' and pos + 1 < n) {
            const nx = toLowerAscii(cps.items[pos + 1]);
            if (nx == 's' or nx == 't' or nx == 'm' or nx == 'd') {
                pos += 2;
                try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                continue;
            }
            if (pos + 2 < n) {
                const n2 = toLowerAscii(cps.items[pos + 2]);
                if ((nx == 'r' and n2 == 'e') or (nx == 'v' and n2 == 'e') or (nx == 'l' and n2 == 'l')) {
                    pos += 3;
                    try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                    continue;
                }
            }
        }
        if (!(cpt == '\r' or cpt == '\n' or f.number)) {
            const f1 = l3Flags(cps.items, pos + 1);
            if (f.letter or f.mark or f1.mark or f1.letter) {
                pos += 1;
                while (pos < n and (l3Flags(cps.items, pos).letter or l3Flags(cps.items, pos).mark)) pos += 1;
                try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
                continue;
            }
        }
        if (f.number) {
            pos += 1;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        const f2 = if (cpt == ' ') l3Flags(cps.items, pos + 1) else f;
        if (!(f2.ws or f2.letter or f2.mark or f2.number)) {
            if (cpt == ' ') pos += 1;
            while (pos < n) {
                const g = cptFlags(cps.items[pos]);
                if (g.ws or g.letter or g.mark or g.number) break;
                pos += 1;
            }
            while (pos < n and (cps.items[pos] == '\r' or cps.items[pos] == '\n')) pos += 1;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        var nw: usize = 0;
        var last_rn: usize = 0;
        while (pos + nw < n and cptFlags(cps.items[pos + nw]).ws) {
            const c2 = cps.items[pos + nw];
            if (c2 == '\r' or c2 == '\n') last_rn = pos + nw + 1;
            nw += 1;
        }
        if (last_rn > 0) {
            pos = last_rn;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        if (nw > 1 and pos + nw < n) {
            pos += nw - 1;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        if (nw > 0) {
            pos += nw;
            try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
            continue;
        }
        pos += 1;
        try emitLlama3(ctx, text, offs.items, &prev_end, pos, tokens, arena);
    }
}

fn qwen35Encode(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) ![]i32 {
    buildSortedVocab(ctx, allocator);
    if (ctx.trie_node_id == null) return error.TrieNotBuilt;
    ensureBpeRanks(ctx, allocator);
    var scratch = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer scratch.deinit();
    var arena = std.heap.ArenaAllocator.init(std.heap.c_allocator);
    defer arena.deinit();
    var tokens = std.array_list.AlignedManaged(i32, null).init(allocator);
    errdefer tokens.deinit();
    const specials = ctx.special_toks orelse &.{};
    var pos: usize = 0;
    var seg_start: usize = 0;
    while (pos < text.len) {
        var best_id: i32 = -1;
        var best_len: usize = 0;
        for (specials) |sp| {
            const pl = sp.piece.len;
            if (pl == 0 or pl <= best_len) continue;
            if (pos + pl <= text.len and std.mem.eql(u8, text[pos..][0..pl], sp.piece)) {
                best_id = sp.id;
                best_len = pl;
            }
        }
        if (best_id != -1) {
            try qwen35EncodeSegment(ctx, text[seg_start..pos], &tokens, scratch.allocator(), arena.allocator());
            try tokens.append(best_id);
            pos += best_len;
            seg_start = pos;
        } else {
            pos += 1;
        }
    }
    try qwen35EncodeSegment(ctx, text[seg_start..], &tokens, scratch.allocator(), arena.allocator());
    return tokens.toOwnedSlice();
}




const ToolArg = struct { key: []const u8, value: []const u8 };

fn jsonEscapeAppend(out: *std.array_list.AlignedManaged(u8, null), s: []const u8) !void {
    for (s) |ch| {
        switch (ch) {
            '"' => try out.appendSlice("\\\""),
            '\\' => try out.appendSlice("\\\\"),
            '\n' => try out.appendSlice("\\n"),
            '\r' => try out.appendSlice("\\r"),
            '\t' => try out.appendSlice("\\t"),
            0...8, 11, 12, 14...31 => {
                var hex: [8]u8 = undefined;
                try out.appendSlice(std.fmt.bufPrint(&hex, "\\u{x:0>4}", .{ch}) catch continue);
            },
            else => try out.append(ch),
        }
    }
}

fn appendJsonString(out: *std.array_list.AlignedManaged(u8, null), s: []const u8) !void {
    try out.append('"');
    try jsonEscapeAppend(out, s);
    try out.append('"');
}

fn appendToolCall(out: *std.array_list.AlignedManaged(u8, null), found: *bool, tools_json: []const u8, name: []const u8, args: []const ToolArg) !void {
    if (name.len == 0) return;
    if (tools_json.len > 0 and std.mem.indexOf(u8, tools_json, name) == null) return;
    if (found.*) try out.append(',');
    found.* = true;
    try out.append('{');
    try appendJsonString(out, "name");
    try out.append(':');
    try appendJsonString(out, name);
    try out.append(',');
    try appendJsonString(out, "arguments");
    try out.append(':');
    try out.append('{');
    for (args, 0..) |arg, i| {
        if (i > 0) try out.append(',');
        try appendJsonString(out, arg.key);
        try out.append(':');
        try appendJsonString(out, arg.value);
    }
    try out.appendSlice("}}");
}

fn parseQwenCallBody(body: []const u8, args: *std.array_list.AlignedManaged(ToolArg, null)) !?[]const u8 {
    const fn_tag = "<function=";
    const fi = std.mem.indexOf(u8, body, fn_tag) orelse return null;
    const name_start = fi + fn_tag.len;
    const name_end_rel = std.mem.indexOfScalar(u8, body[name_start..], '>') orelse return null;
    const name = body[name_start .. name_start + name_end_rel];

    var rest = body[name_start + name_end_rel + 1 ..];
    const param_tag = "<param";
    const close_tag = "</parameter>";
    while (std.mem.indexOf(u8, rest, param_tag)) |pi| {
        const eq_rel = std.mem.indexOfScalar(u8, rest[pi..], '=') orelse break;
        const key_start = pi + eq_rel + 1;
        const key_end_rel = std.mem.indexOfScalar(u8, rest[key_start..], '>') orelse break;
        var key = rest[key_start .. key_start + key_end_rel];
        key = std.mem.trim(u8, key, " \t\r\n");
        if (key.len >= 2 and key[0] == '"' and key[key.len - 1] == '"') key = key[1 .. key.len - 1];
        const value_start = key_start + key_end_rel + 1;
        const close_rel = std.mem.indexOf(u8, rest[value_start..], close_tag) orelse break;
        var value = rest[value_start .. value_start + close_rel];
        value = std.mem.trim(u8, value, " \t\r\n");
        try args.append(.{ .key = key, .value = value });
        rest = rest[value_start + close_rel + close_tag.len ..];
    }
    return name;
}

fn parseQwenToolCalls(text: []const u8, out: *std.array_list.AlignedManaged(u8, null), found: *bool, tools_json: []const u8, allocator: std.mem.Allocator) !void {
    const open = "<tool_call>";
    const close = "</tool_call>";
    var rest = text;
    while (std.mem.indexOf(u8, rest, open)) |start| {
        const body_start = start + open.len;
        const end_rel = std.mem.indexOf(u8, rest[body_start..], close) orelse break;
        const body = rest[body_start .. body_start + end_rel];
        var args = std.array_list.AlignedManaged(ToolArg, null).init(allocator);
        defer args.deinit();
        if (try parseQwenCallBody(body, &args)) |name| {
            try appendToolCall(out, found, tools_json, name, args.items);
        }
        rest = rest[body_start + end_rel + close.len ..];
    }
}

fn skipWs(s: []const u8, i: *usize) void {
    while (i.* < s.len and (s[i.*] == ' ' or s[i.*] == '\t' or s[i.*] == '\n' or s[i.*] == '\r')) i.* += 1;
}

fn scanValueEnd(s: []const u8, start: usize) usize {
    var i = start;
    var depth: usize = 0;
    var quote: u8 = 0;
    while (i < s.len) : (i += 1) {
        const ch = s[i];
        if (quote != 0) {
            if (ch == '\\') {
                i += 1;
                continue;
            }
            if (ch == quote) quote = 0;
            continue;
        }
        switch (ch) {
            '"', 0x27 => quote = ch,
            '[', '{', '(' => depth += 1,
            ']', '}', ')' => {
                if (depth == 0) return i;
                depth -= 1;
            },
            ',' => if (depth == 0) return i,
            else => {},
        }
    }
    return i;
}

fn parseLfmCallList(inner: []const u8, out: *std.array_list.AlignedManaged(u8, null), found: *bool, tools_json: []const u8, allocator: std.mem.Allocator) !void {
    var i: usize = 0;
    skipWs(inner, &i);
    if (i >= inner.len or inner[i] != '[') return;
    i += 1;
    while (i < inner.len) {
        skipWs(inner, &i);
        if (i >= inner.len or inner[i] == ']') break;
        const name_start = i;
        while (i < inner.len and (std.ascii.isAlphanumeric(inner[i]) or inner[i] == '_' or inner[i] == '.' or inner[i] == '-')) i += 1;
        const name = inner[name_start..i];
        skipWs(inner, &i);
        if (i >= inner.len or inner[i] != '(') break;
        i += 1;
        var args = std.array_list.AlignedManaged(ToolArg, null).init(allocator);
        defer args.deinit();
        while (i < inner.len) {
            skipWs(inner, &i);
            if (i >= inner.len or inner[i] == ')') {
                i += 1;
                break;
            }
            const key_start = i;
            while (i < inner.len and (std.ascii.isAlphanumeric(inner[i]) or inner[i] == '_' or inner[i] == '-')) i += 1;
            const key = inner[key_start..i];
            skipWs(inner, &i);
            var value: []const u8 = "";
            if (i < inner.len and inner[i] == '=') {
                i += 1;
                skipWs(inner, &i);
                if (i < inner.len and (inner[i] == '"' or inner[i] == 0x27)) {
                    const q = inner[i];
                    i += 1;
                    const vs = i;
                    while (i < inner.len and inner[i] != q) {
                        if (inner[i] == '\\' and i + 1 < inner.len) i += 1;
                        i += 1;
                    }
                    value = inner[vs..i];
                    if (i < inner.len) i += 1;
                } else {
                    const vs = i;
                    const ve = scanValueEnd(inner, i);
                    value = std.mem.trim(u8, inner[vs..ve], " \t\r\n");
                    i = ve;
                }
            }
            if (key.len > 0) try args.append(.{ .key = key, .value = value });
            skipWs(inner, &i);
            if (i < inner.len and inner[i] == ',') {
                i += 1;
                continue;
            }
            if (i < inner.len and inner[i] == ')') {
                i += 1;
                break;
            }
        }
        try appendToolCall(out, found, tools_json, name, args.items);
        skipWs(inner, &i);
        if (i < inner.len and inner[i] == ',') {
            i += 1;
            continue;
        }
        if (i < inner.len and inner[i] == ']') break;
        i += 1;
    }
}

fn matchBracket(s: []const u8, open_idx: usize) usize {
    var depth: usize = 0;
    var quote: u8 = 0;
    var i = open_idx;
    while (i < s.len) : (i += 1) {
        const ch = s[i];
        if (quote != 0) {
            if (ch == '\\') {
                i += 1;
                continue;
            }
            if (ch == quote) quote = 0;
            continue;
        }
        if (ch == '"' or ch == 0x27) {
            quote = ch;
        } else if (ch == '[') {
            depth += 1;
        } else if (ch == ']') {
            depth -= 1;
            if (depth == 0) return i;
        }
    }
    return s.len;
}

fn parseLfmToolCalls(text: []const u8, out: *std.array_list.AlignedManaged(u8, null), found: *bool, tools_json: []const u8, allocator: std.mem.Allocator) !void {
    const open = "<|tool_call_start|>";
    const close = "<|tool_call_end|>";
    var wrapped = false;
    var rest = text;
    while (std.mem.indexOf(u8, rest, open)) |start| {
        const body_start = start + open.len;
        const end_rel = std.mem.indexOf(u8, rest[body_start..], close) orelse break;
        const inner = rest[body_start .. body_start + end_rel];
        try parseLfmCallList(inner, out, found, tools_json, allocator);
        wrapped = true;
        rest = rest[body_start + end_rel + close.len ..];
    }
    if (wrapped) return;
    // No grammar: the model may emit the bare [fn(args)] form without the wrapper.
    var i: usize = 0;
    while (i < text.len) : (i += 1) {
        if (text[i] != '[') continue;
        const end = matchBracket(text, i);
        if (end < text.len) {
            try parseLfmCallList(text[i .. end + 1], out, found, tools_json, allocator);
        }
        i = end;
    }
}

pub fn parseToolCalls(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) !?[]const u8 {
    const config = ctx.config orelse return null;
    var out = std.array_list.AlignedManaged(u8, null).init(allocator);
    errdefer out.deinit();
    var found = false;
    if (config.is_qwen35) {
        try parseQwenToolCalls(text, &out, &found, ctx.tools_json, allocator);
    } else if (config.is_lfm3) {
        try parseLfmToolCalls(text, &out, &found, ctx.tools_json, allocator);
    } else {
        out.deinit();
        return null;
    }
    if (!found) {
        out.deinit();
        return null;
    }
    const inner = try out.toOwnedSlice();
    defer allocator.free(inner);
    return try std.fmt.allocPrint(allocator, "[{s}]", .{inner});
}

pub fn findSpecialToken(ctx: *c.Context, token_str: []const u8) i32 {
    const t = ctx.tokenizer orelse return -1;
    const u8_data = ctx.gguf_uint8 orelse return -1;
    const lengths = t.vocab_lengths;
    const sparse_cum = t.vocab_sparse_cum;
    const vocab_size = t.vocab_size;
    const t_len = token_str.len;

    var off: usize = 0;
    for (0..vocab_size) |i| {
        if (i & 255 == 0) off = sparse_cum[i >> 8];
        const li = lengths[i];
        if (li == t_len) {
            var match = true;
            for (0..t_len) |k| {
                if (u8_data[off + k] != token_str[k]) {
                    match = false;
                    break;
                }
            }
            if (match) return @intCast(i);
        }
        off += @as(usize, li) + 8;
    }
    return -1;
}






pub fn resetTrie(ctx: *c.Context) void {
    ctx.trie_node_id = null;
    ctx.trie_child_start = null;
    ctx.trie_edge_char = null;
    ctx.trie_edge_target = null;
}

pub fn encodePrompt(ctx: *c.Context, chat_history: []const c.ChatMessage, allocator: std.mem.Allocator) ![]i32 {
    const config = ctx.config orelse return error.NoConfig;
    if (config.is_qwen35) return encodeQwen35(ctx, chat_history, ctx.system_prompt, allocator);
    if (config.is_lfm3) return encodeLfm(ctx, chat_history, ctx.system_prompt, allocator);
    return error.UnsupportedArchitecture;
}

// NOTE Raw-text tokenisation for embedding/retrieval without templating
pub fn encodeText(ctx: *c.Context, text: []const u8, allocator: std.mem.Allocator) ![]i32 {
    const config = ctx.config orelse return error.NoConfig;
    if (ctx.allocator) |persistent| {
        buildSortedVocab(ctx, persistent);
        if (config.is_modernbert) ensureBpeRanks(ctx, persistent);
    }
    if (config.is_modernbert) return gpt2Encode(ctx, text, allocator);
    return bpeEncode(ctx, text, allocator);
}
