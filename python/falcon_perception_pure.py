"""Falcon-Perception-600M model built from pure PyTorch nn.Modules.

No transformers, no einops, no flex_attention, no triton.
"""

import math

import torch
from torch import nn
import torch.nn.functional as F
import numpy as np
from PIL import Image, ImageDraw
from safetensors.torch import load_file


# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------

class Config:
    def __init__(self, **kwargs):
        for k, v in kwargs.items():
            setattr(self, k, v)

    @classmethod
    def from_dict(cls, d):
        return cls(**d)


# Falcon-Perception 600M (detection backbone; segmentation heads not loaded)
DEFAULT_CONFIG = {
    "dim": 1024,
    "n_layers": 28,
    "n_heads": 16,
    "head_dim": 128,
    "n_kv_heads": 8,
    "vocab_size": 65536,
    "ffn_dim": 3072,
    "norm_eps": 1e-5,
    "max_seq_len": 8192,
    "rope_theta": 10000.0,
    "channel_size": 3,
    "spatial_patch_size": 16,
    "temporal_patch_size": 1,
    "coord_enc_dim": 512,
    "coord_dec_dim": 8192,
    "coord_out_dim": 2048,
    "coord_token_id": 240,
    "size_enc_dim": 512,
    "size_dec_dim": 8192,
    "size_out_dim": 2048,
    "size_token_id": 241,
    "seg_token_id": 262,
    "do_segmentation": True,
    "eos_id": 11,
    "end_of_query_id": 263,
    "img_id": 227,
    "image_cls_token_id": 244,
    "image_reg_1_token_id": 245,
    "image_reg_2_token_id": 246,
    "image_reg_3_token_id": 247,
    "image_reg_4_token_id": 248,
    "img_end_id": 230,
}


# ---------------------------------------------------------------------------
# Sub-modules
# ---------------------------------------------------------------------------

class FourierEncoder(nn.Module):
    def __init__(self, in_dim, feat_dim, out_dim):
        super().__init__()
        self.embed = nn.Linear(in_dim, feat_dim // 2, bias=False)
        self.transform = nn.Linear(feat_dim, out_dim, bias=False)

    def forward(self, x):
        f = 2 * math.pi * self.embed(x)
        f = torch.cat([f.cos(), f.sin()], dim=-1)
        return self.transform(f)


class BboxDecoder(nn.Module):
    def __init__(self, in_dim, hidden_dim, out_dim):
        super().__init__()
        self.w1 = nn.Linear(in_dim, hidden_dim, bias=False)
        self.w2 = nn.Linear(hidden_dim, out_dim, bias=False)

    def forward(self, x):
        return self.w2(F.relu(self.w1(x)).square())


def repeat_kv(x, n_rep):
    B, S, H, D = x.shape
    if n_rep == 1:
        return x
    return x.unsqueeze(3).expand(B, S, H, n_rep, D).reshape(B, S, H * n_rep, D)


# ---------------------------------------------------------------------------
# RoPE
# ---------------------------------------------------------------------------

def precompute_freqs_cis(dim, end, theta=10000.0):
    freqs = 1.0 / (theta ** (torch.arange(0, dim, 2, dtype=torch.float32)[:(dim // 2)] / dim))
    t = torch.arange(end)
    freqs = torch.outer(t, freqs)
    return torch.polar(torch.ones_like(freqs), freqs)


def apply_rotary_emb(xq, xk, freqs_cis):
    xq_ = torch.view_as_complex(xq.float().reshape(*xq.shape[:-1], -1, 2))
    xk_ = torch.view_as_complex(xk.float().reshape(*xk.shape[:-1], -1, 2))
    freqs_cis = freqs_cis.unsqueeze(2)  # (B, S, 1, D//2)
    return (
        torch.view_as_real(xq_ * freqs_cis).flatten(3).type_as(xq),
        torch.view_as_real(xk_ * freqs_cis).flatten(3).type_as(xk),
    )


def apply_golden_freqs_cis_to_visual_pos(freqs_hFP, pos_hw):
    B, S, P = pos_hw.shape
    img_mask = ~torch.isnan(pos_hw).any(dim=-1)
    idx_b, idx_s = torch.nonzero(img_mask, as_tuple=True)
    if idx_b.numel() == 0:
        return torch.empty(0, freqs_hFP.shape[0], freqs_hFP.shape[-1], device=pos_hw.device)
    pos = pos_hw[idx_b, idx_s].float()
    theta = torch.einsum("tp,hfp->thf", pos, freqs_hFP.float())
    return torch.polar(torch.ones_like(theta), theta)


def apply_golden_rotary_emb(x, freqs_cis, pos_hw):
    B, S, H, D = x.shape
    img_mask = ~torch.isnan(pos_hw).any(dim=-1)
    idx_b, idx_s = torch.nonzero(img_mask, as_tuple=True)
    if idx_b.numel() == 0:
        return x
    inp = x[idx_b, idx_s].float()
    cos = freqs_cis.real
    sin = freqs_cis.imag
    even = inp[..., 0::2]
    odd = inp[..., 1::2]
    rot_even = even * cos - odd * sin
    rot_odd = even * sin + odd * cos
    out = torch.empty_like(inp)
    out[..., 0::2] = rot_even
    out[..., 1::2] = rot_odd
    result = x.clone()
    result[idx_b, idx_s] = out.type_as(x)
    return result


def apply_3d_rotary_emb(xq, xk, freqs_cis, freqs_cis_2d=None, pos_hw=None):
    B, S, H, D = xq.shape
    xq_t, xq_hw = xq.chunk(2, dim=-1)
    xk_t, xk_hw = xk.chunk(2, dim=-1)
    xq_t, xk_t = apply_rotary_emb(xq_t, xk_t, freqs_cis)
    if freqs_cis_2d is not None and pos_hw is not None and freqs_cis_2d.numel() > 0:
        xq_hw = apply_golden_rotary_emb(xq_hw, freqs_cis_2d, pos_hw)
        xk_hw = apply_golden_rotary_emb(xk_hw, freqs_cis_2d, pos_hw)
    return (
        torch.cat([xq_t, xq_hw], dim=-1).type_as(xq),
        torch.cat([xk_t, xk_hw], dim=-1).type_as(xk),
    )


# ---------------------------------------------------------------------------
# Attention
# ---------------------------------------------------------------------------

class Attention(nn.Module):
    def __init__(self, config, layer_id):
        super().__init__()
        self.layer_id = layer_id
        self.n_heads = config.n_heads
        self.n_kv_heads = config.n_kv_heads or config.n_heads
        self.n_rep = config.n_heads // self.n_kv_heads
        self.head_dim = config.head_dim or config.dim // config.n_heads
        self.q_dim = self.n_heads * self.head_dim
        self.kv_dim = self.n_kv_heads * self.head_dim

        self.wqkv = nn.Linear(config.dim, self.q_dim + 2 * self.kv_dim, bias=False)
        self.wo = nn.Linear(self.n_heads * self.head_dim, config.dim, bias=False)
        self.sinks = nn.Parameter(torch.empty(self.n_heads))

    def forward(self, x, attn_mask, freqs_cis, freqs_cis_2d=None, pos_hw=None, kv_cache=None):
        # Pre-attention: RMSNorm → QKV projection → split → reshape → RMSNorm
        x = F.rms_norm(x, (x.size(-1),))
        qkv = self.wqkv(x)
        xq, xk, xv = qkv.split([self.q_dim, self.kv_dim, self.kv_dim], dim=-1)
        B, S, _ = xq.shape
        xq = xq.view(B, S, self.n_heads, self.head_dim)
        xk = xk.view(B, S, self.n_kv_heads, self.head_dim)
        xv = xv.view(B, S, self.n_kv_heads, self.head_dim)
        xq = F.rms_norm(xq, (xq.size(-1),))
        xk = F.rms_norm(xk, (xk.size(-1),))
        xk = repeat_kv(xk, self.n_rep)
        xv = repeat_kv(xv, self.n_rep)

        # RoPE
        xq, xk = apply_3d_rotary_emb(xq, xk, freqs_cis, freqs_cis_2d, pos_hw)

        # Transpose to (B, H, S, D)
        xq = xq.transpose(1, 2)
        xk = xk.transpose(1, 2)
        xv = xv.transpose(1, 2)

        # KV Cache
        xk, xv = kv_cache.insert_kv(self.layer_id, xk, xv)

        # Manual attention with LSE for sink scaling
        scale = self.head_dim ** -0.5
        scores = torch.matmul(xq, xk.transpose(-2, -1)) * scale
        if attn_mask is not None:
            scores = scores.masked_fill(~attn_mask, float("-inf"))
        lse = torch.logsumexp(scores, dim=-1, keepdim=True)
        probs = torch.softmax(scores, dim=-1)
        output = torch.matmul(probs, xv)

        # Sink scaling
        sinks = self.sinks.view(1, -1, 1, 1)
        sink_scale = torch.sigmoid(lse - sinks)
        output = output * sink_scale

        # Output projection
        output = output.transpose(1, 2).contiguous().flatten(2)
        return self.wo(output)


# ---------------------------------------------------------------------------
# FeedForward
# ---------------------------------------------------------------------------

class FeedForward(nn.Module):
    def __init__(self, dim, hidden_dim):
        super().__init__()
        self.w13 = nn.Linear(dim, 2 * hidden_dim, bias=False)
        self.w2 = nn.Linear(hidden_dim, dim, bias=False)
        self.hidden_dim = hidden_dim

    def forward(self, x):
        x = F.rms_norm(x, (x.size(-1),))
        gate = self.w13(x)
        g, u = gate[..., 0::2], gate[..., 1::2]
        return self.w2(F.relu(g).square() * u)


# ---------------------------------------------------------------------------
# TransformerBlock
# ---------------------------------------------------------------------------

class TransformerBlock(nn.Module):
    def __init__(self, layer_id, config):
        super().__init__()
        self.attention = Attention(config, layer_id)
        self.feed_forward = FeedForward(config.dim, config.ffn_dim)

    def forward(self, x, attn_mask, freqs_cis, freqs_cis_2d=None, pos_hw=None, kv_cache=None):
        x = x + self.attention(
            x, attn_mask=attn_mask, freqs_cis=freqs_cis,
            freqs_cis_2d=freqs_cis_2d, pos_hw=pos_hw, kv_cache=kv_cache,
        )
        return (x + self.feed_forward(x)).reshape(x.shape)


# ---------------------------------------------------------------------------
# KV Cache
# ---------------------------------------------------------------------------

class KVCache:
    def __init__(self, max_batch_size, max_seq_length, n_heads, head_dim, num_layers):
        self.kv_shape = (num_layers, 2, max_batch_size, n_heads, max_seq_length, head_dim)
        self.kv_cache = None
        self.pos = 0

    def reset(self):
        self.pos = 0

    def get_pos(self):
        return self.pos

    def set_pos_t(self, pos_t):
        self.pos_t = pos_t

    def insert_kv(self, layer_id, k, v):
        if self.kv_cache is None:
            self.kv_cache = torch.empty(self.kv_shape, dtype=k.dtype, device=k.device)
        B, H, T_add, D = k.shape
        t0 = self.pos
        t1 = t0 + T_add
        self.kv_cache[layer_id, 0, :B, :, t0:t1] = k
        self.kv_cache[layer_id, 1, :B, :, t0:t1] = v
        if layer_id == self.kv_shape[0] - 1:
            self.pos = t1
        return (
            self.kv_cache[layer_id, 0, :B, :, :t1],
            self.kv_cache[layer_id, 1, :B, :, :t1],
        )


# ---------------------------------------------------------------------------
# Attention mask builder
# ---------------------------------------------------------------------------

def build_attention_mask(tokens, pad_token_id, eos_token_id, soi_token_id, eoi_token_id, max_len):
    """Build combined (causal AND document AND non_left_pad) OR image_prefix mask.

    Returns: (B, 1, max_len, max_len) bool mask, True = allowed to attend.
    Fully vectorized.
    """
    B, L = tokens.shape
    device = tokens.device
    assert L <= max_len

    # -- Prefill positions (0 .. L-1) --
    causal = torch.triu(torch.ones(L, L, dtype=torch.bool, device=device), diagonal=1).logical_not()

    eos = tokens == eos_token_id
    eos[:, -1] = True
    cum = torch.cumsum(eos.int(), dim=1)
    seq_idx = torch.zeros_like(cum)
    seq_idx[:, 1:] = cum[:, :-1]

    doc_prefill = seq_idx.unsqueeze(-1) == seq_idx.unsqueeze(1)  # (B, L, L)

    non_pad_cum = torch.cumsum((tokens != pad_token_id).int(), dim=1)
    non_pad_valid = non_pad_cum.unsqueeze(1) > 0  # (B, 1, L)

    soi = tokens == soi_token_id
    eoi = tokens == eoi_token_id
    acc_soi = torch.cumsum(soi.int(), dim=1)
    acc_eoi = torch.cumsum(eoi.int(), dim=1)
    img_flag = (acc_soi - acc_eoi) > 0
    img_idx = acc_soi * img_flag.int()
    img_prefix = img_flag.unsqueeze(-1) & img_flag.unsqueeze(1) & (img_idx.unsqueeze(-1) == img_idx.unsqueeze(1))

    combined = (causal.unsqueeze(0) & doc_prefill & non_pad_valid) | img_prefix  # (B, L, L)

    full_mask = torch.zeros(B, 1, max_len, max_len, dtype=torch.bool, device=device)
    full_mask[:, 0, :L, :L] = combined

    # -- Decode positions (L .. max_len-1) --
    if max_len > L:
        last_doc = seq_idx[:, -1:]  # (B, 1)
        # Decode → prefill: same doc & not left-padded
        decode_to_prefill = (last_doc == seq_idx).unsqueeze(1) & non_pad_valid  # (B, 1, L)
        full_mask[:, 0, L:, :L] = decode_to_prefill

        # Decode → decode (including self): causal only (same doc, not padded)
        n_decode = max_len - L
        if n_decode > 0:
            causal_decode = torch.triu(
                torch.ones(n_decode, n_decode, dtype=torch.bool, device=device), diagonal=1
            ).logical_not()
            full_mask[:, 0, L:, L:] = causal_decode.unsqueeze(0)

    return full_mask


# ---------------------------------------------------------------------------
# Sampling
# ---------------------------------------------------------------------------

@torch.inference_mode()
def sample_next_token(logits, temperature=0.0, top_k=None):
    if temperature == 0.0:
        return torch.argmax(logits, dim=-1, keepdim=True)
    if top_k is not None:
        k = min(top_k, logits.size(-1))
        vals, idx = torch.topk(logits, k, dim=-1)
        vals = vals / temperature
        probs = F.softmax(vals, dim=-1)
        choice = torch.multinomial(probs, num_samples=1)
        return idx.gather(1, choice)
    logits = logits / temperature
    probs = F.softmax(logits, dim=-1)
    return torch.multinomial(probs, num_samples=1)


# ---------------------------------------------------------------------------
# Main Model
# ---------------------------------------------------------------------------

class FalconPerceptionModel(nn.Module):
    def __init__(self, config):
        super().__init__()
        self.config = config
        c = config

        patch_dim = c.temporal_patch_size * c.spatial_patch_size ** 2 * c.channel_size
        self.img_projector = nn.Linear(patch_dim, c.dim, bias=False)
        self.tok_embeddings = nn.Embedding(c.vocab_size, c.dim)

        self.layers = nn.ModuleDict()
        for i in range(c.n_layers):
            self.layers[str(i)] = TransformerBlock(i, c)

        self.norm = nn.RMSNorm(c.dim, eps=c.norm_eps)
        self.output = nn.Linear(c.dim, c.vocab_size, bias=False)

        self.coord_encoder = FourierEncoder(2, c.coord_enc_dim, c.dim)
        self.coord_decoder = BboxDecoder(c.dim, c.coord_dec_dim, c.coord_out_dim)
        self.size_encoder = FourierEncoder(2, c.size_enc_dim, c.dim)
        self.size_decoder = BboxDecoder(c.dim, c.size_dec_dim, c.size_out_dim)

        rope_dim = c.head_dim // 2
        freqs = precompute_freqs_cis(rope_dim, c.max_seq_len, c.rope_theta)
        gold = torch.empty(c.n_heads, rope_dim // 2, 2)
        self.register_buffer("freqs_cis", freqs, persistent=False)
        self.register_buffer("freqs_cis_golden", gold, persistent=True)

    @classmethod
    def from_safetensors(cls, safetensors_path, device="cpu", config_dict=None):
        config = Config(**(config_dict or DEFAULT_CONFIG))
        model = cls(config).to(device).eval()
        sd = load_file(safetensors_path, device=device)
        for k, v in sd.items():
            if k == "freqs_cis_golden":
                model.freqs_cis_golden.copy_(v.to(device))
        model.load_state_dict(sd, strict=False)
        return model

    def _ensure_freqs_cis(self, device):
        c = self.config
        rope_dim = c.head_dim // 2
        freqs = precompute_freqs_cis(rope_dim, c.max_seq_len, c.rope_theta).to(device)
        self.register_buffer("freqs_cis", freqs, persistent=False)

    # -- Scatter helpers ----------------------------------------------------

    def _scatter_img_tokens(self, h_BSD, pixel_patches_NLC, pixel_mask_NTHW, tokens_BS):
        B, S, D = h_BSD.shape
        c = self.config
        pt, ph, pw = c.temporal_patch_size, c.spatial_patch_size, c.spatial_patch_size
        # Reduce pixel_mask_NTHW to patch-level mask
        patch_mask = pixel_mask_NTHW[:, 0::pt, 0::ph, 0::pw].bool()
        patch_mask_flat = patch_mask.reshape(-1)
        patches_flat = pixel_patches_NLC.reshape(-1, pixel_patches_NLC.shape[-1])
        valid_patches = patches_flat[patch_mask_flat]
        valid_feats = self.img_projector(valid_patches)
        img_mask = (tokens_BS == c.img_id).unsqueeze(-1).expand(B, S, D)
        assert valid_feats.numel() == img_mask.sum(), \
            f"Mismatch: {valid_feats.numel()} projected patches vs {img_mask.sum()} img token slots"
        return h_BSD.masked_scatter(img_mask, valid_feats)

    def _encode_coords(self, h_BSD, tokens_BS, all_xy):
        c = self.config
        mask = tokens_BS == c.coord_token_id
        if all_xy.numel() == 0 or not mask.any():
            return h_BSD
        coord_tokens = self.coord_encoder(all_xy.reshape(-1, 2))
        return h_BSD.masked_scatter(mask.unsqueeze(-1), coord_tokens)

    def _encode_sizes(self, h_BSD, tokens_BS, all_hw):
        c = self.config
        mask = tokens_BS == c.size_token_id
        if all_hw.numel() == 0 or not mask.any():
            return h_BSD
        size_tokens = self.size_encoder(all_hw.reshape(-1, 2))
        return h_BSD.masked_scatter(mask.unsqueeze(-1), size_tokens)

    # -- Forward ------------------------------------------------------------

    def forward(self, tokens, attn_mask, kv_cache, freqs_cis=None, freqs_cis_2d=None,
                pos_hw=None, pixel_values=None, pixel_mask=None,
                coord_xy=None, size_hw=None):
        B, S = tokens.shape
        c = self.config
        T_pos = kv_cache.get_pos()
        is_prefill = S != 1

        if is_prefill:
            pos_t = freqs_cis
            freqs_cis_2d = freqs_cis_2d
            rope_pos_hw = pos_hw
        else:
            pos_t = freqs_cis
            freqs_cis_2d = None
            rope_pos_hw = None
        attn_mask_4d = attn_mask[:, :, T_pos:T_pos + S, :T_pos + S]

        h = self.tok_embeddings(tokens)

        coord_xy = coord_xy if coord_xy is not None else h.new_empty(0)
        size_hw = size_hw if size_hw is not None else h.new_empty(0)
        h = self._encode_coords(h, tokens, coord_xy)
        h = self._encode_sizes(h, tokens, size_hw)

        if pixel_values is not None:
            # Rearrange (B, T, H, W, C) -> (B, T//pt * H//ph * W//pw, pt*ph*pw*C)
            # Same as einops "n (t pt) (h ph) (w pw) c -> n (t h w) (pt ph pw c)"
            pt, ph, pw = c.temporal_patch_size, c.spatial_patch_size, c.spatial_patch_size
            _, T, H, W, C = pixel_values.shape
            pixel_patches = pixel_values.reshape(B, T // pt, pt, H // ph, ph, W // pw, pw, C)
            pixel_patches = pixel_patches.permute(0, 1, 3, 5, 2, 4, 6, 7)
            pixel_patches = pixel_patches.reshape(B, -1, pt * ph * pw * C)
            h = self._scatter_img_tokens(h, pixel_patches, pixel_mask, tokens)

        for layer in self.layers.values():
            h = layer(
                h, attn_mask=attn_mask_4d, freqs_cis=pos_t,
                freqs_cis_2d=freqs_cis_2d, pos_hw=rope_pos_hw, kv_cache=kv_cache,
            )

        h = self.norm(h)
        logits = self.output(h)
        return logits, h

    # -- Decode helpers -----------------------------------------------------

    def decode_coords(self, h_BSD, labels):
        c = self.config
        mask = labels == c.coord_token_id
        coord_tokens = h_BSD[mask]
        if coord_tokens.numel() == 0:
            return None
        logits = self.coord_decoder(coord_tokens)
        return logits.view(-1, 2, logits.size(-1) // 2)

    def decode_sizes(self, h_BSD, labels):
        c = self.config
        mask = labels == c.size_token_id
        size_tokens = h_BSD[mask]
        if size_tokens.numel() == 0:
            return None
        logits = self.size_decoder(size_tokens)
        return logits.view(-1, 2, logits.size(-1) // 2)

    def process_sizes(self, logits):
        num_bins = logits.shape[-1]
        pred = torch.argmax(logits, dim=-1).float() / (num_bins - 1)
        min_size = math.log2(1.0 / num_bins)
        max_size = 0.0
        pred = pred * (max_size - min_size) + min_size
        return 2.0 ** pred

    def _dedup_coord(self, xy, history, coord_logits, num_bins, threshold, max_attempts=10):
        """Mask coordinate bins that would repeat a previously emitted box.

        Returns the deduped normalized (x, y). Falls back to the original xy
        if no non-duplicate bin is found within max_attempts.
        """
        if len(history) == 0:
            return xy
        if not (np.abs(history - xy).max(axis=-1) < threshold).any():
            return xy
        logits = coord_logits  # (2, num_bins)
        for _ in range(max_attempts):
            bins = torch.argmax(logits, dim=-1)
            cand = (bins.float() / (num_bins - 1)).cpu().numpy()
            if not (np.abs(history - cand).max(axis=-1) < threshold).any():
                return cand
            b0, b1 = int(bins[0].item()), int(bins[1].item())
            logits = logits.clone()
            logits[0, b0] = float("-inf")
            logits[1, b1] = float("-inf")
        return xy

    # -- Full generation (mirrors original HuggingFace generate) ------------

    @torch.inference_mode()
    def generate(self, tokens, pixel_values, pixel_mask, pos_t, pos_hw,
                 pad_token_id=0, max_new_tokens=2048, temperature=0.0, top_k=None,
                 coord_dedup_threshold=0.01, max_degenerate_repeat=12,
                 max_detections=100):
        c = self.config
        device = tokens.device
        B, L = tokens.shape

        S = (L + max_new_tokens + 127) // 128 * 128
        S = min(S, c.max_seq_len)

        # Precompute RoPE frequencies
        self._ensure_freqs_cis(device)
        freqs_cis_all = self.freqs_cis  # (max_seq_len, head_dim//2)

        # Build attention mask for the full sequence
        attn_mask = build_attention_mask(
            tokens, pad_token_id, c.eos_id,
            c.image_cls_token_id, c.img_end_id, S,
        )

        kv_cache = KVCache(B, S, c.n_heads, c.head_dim, c.n_layers)
        stop_ids = torch.tensor([c.eos_id, getattr(c, "end_of_query_id", 263)], device=device)

        # -- Prefill --------------------------------------------------------
        pos_t_l = pos_t.long()
        freqs_cis = freqs_cis_all[pos_t_l]
        freqs_cis_2d = apply_golden_freqs_cis_to_visual_pos(self.freqs_cis_golden, pos_hw)

        logits, h = self.forward(
            tokens, attn_mask=attn_mask, kv_cache=kv_cache,
            freqs_cis=freqs_cis, freqs_cis_2d=freqs_cis_2d, pos_hw=pos_hw,
            pixel_values=pixel_values, pixel_mask=pixel_mask,
        )

        # -- Decode loop ----------------------------------------------------
        # Track RoPE position like the original: start from last prefill pos_t
        last_pos_t = pos_t_l[:, -1:]  # (B, 1) — last prefill position value
        aux = [[] for _ in range(B)]
        stop_py = [False] * B
        coord_history = [[] for _ in range(B)]
        coord_streak = [0] * B

        while not all(stop_py) and (pos := kv_cache.get_pos()) < min(S, L + max_new_tokens):
            stop_B = torch.tensor(stop_py, dtype=torch.bool, device=device)
            tok = sample_next_token(logits[:, -1], temperature, top_k)

            if stop_B.any():
                tok = tok.clone()
                tok[stop_B] = pad_token_id

            # Decode coords (with duplicate-coordinate masking + degenerate
            # loop guards)
            coord_logits = self.decode_coords(h[:, -1:], tok)
            num_bins = coord_logits.shape[-1] if coord_logits is not None else None
            dedup_xy = None
            if coord_logits is not None:
                coord_idx = torch.where(tok[:, 0] == c.coord_token_id)[0].tolist()
                dedup_xy = np.zeros((len(coord_idx), 2), dtype=np.float32)
                for i, b in enumerate(coord_idx):
                    pb = coord_logits[i].argmax(dim=-1)
                    xy = (pb.float() / (num_bins - 1)).cpu().numpy()
                    hist = np.array(coord_history[b]) if coord_history[b] else None
                    if hist is not None and (
                        np.abs(hist - xy).max(axis=-1) < coord_dedup_threshold
                    ).any():
                        xy = self._dedup_coord(
                            xy, hist, coord_logits[i], num_bins,
                            coord_dedup_threshold,
                        )
                    dedup_xy[i] = xy
                    coord_history[b].append(xy)
                    if (len(coord_history[b]) >= 2 and np.max(
                        np.abs(coord_history[b][-1] - coord_history[b][-2])
                    ) < coord_dedup_threshold):
                        coord_streak[b] += 1
                    else:
                        coord_streak[b] = 0
                    if (coord_streak[b] >= max_degenerate_repeat
                            or len(coord_history[b]) >= max_detections):
                        stop_py[b] = True
                    aux[b].append({"x": xy[0], "y": xy[1]})

            # Decode sizes
            size_logits = self.decode_sizes(h[:, -1:], tok)
            hw_b2 = torch.zeros(B, 2, device=device)
            if size_logits is not None:
                hw_pred = self.process_sizes(size_logits)
                for i, b in enumerate(torch.where(tok[:, 0] == c.size_token_id)[0].tolist()):
                    aux[b].append({"h": hw_pred[i, 0].item(), "w": hw_pred[i, 1].item()})
                    hw_b2[b] = hw_pred[i]

            # Build coord_xy for next step
            xy_b2 = torch.zeros(B, 2, device=device, dtype=h.dtype)
            if coord_logits is not None:
                for i, b in enumerate(torch.where(tok[:, 0] == c.coord_token_id)[0].tolist()):
                    xy_b2[b, 0] = torch.tensor(dedup_xy[i][0], device=device, dtype=h.dtype)
                    xy_b2[b, 1] = torch.tensor(dedup_xy[i][1], device=device, dtype=h.dtype)

            # Next step forward: use pos_t (not KV cache length) for RoPE
            last_pos_t = last_pos_t + 1
            freqs_cis_single = freqs_cis_all[last_pos_t]  # (B, 1, D//2)

            logits, h = self.forward(
                tok, attn_mask=attn_mask, kv_cache=kv_cache,
                freqs_cis=freqs_cis_single,
                coord_xy=xy_b2, size_hw=hw_b2.to(h.dtype),
            )

            stop_py = [stop_py[b] or bool((tok[b] == stop_ids).any().item()) for b in range(B)]

        # -- Post-process ---------------------------------------------------
        detections = []
        for b in range(B):
            dets = []
            xy = None
            for item in aux[b]:
                if "x" in item or "y" in item:
                    xy = item
                elif ("h" in item or "w" in item) and xy is not None:
                    dets.append({"xy": xy, "hw": item})
                    xy = None
            detections.append(dets)
        return detections
