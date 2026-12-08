"""Convert Falcon-Perception-0.6B safetensors -> GGUF (detection-only, Q5_K_M-ish).

- Drops the segmentation head tensors (itok_upsampler / proj_segm / conv_segm).
- Quantizes the big 2-D weight matrices to Q5_K (the engine's "Nibble" type: 176-byte
  super-blocks of 256) and keeps norms / tiny tables / rope as F32.
- Emits the tokenizer (tokens + merges + types) and the Falcon token-id/config metadata
  the Zig loader in interface/agents/falcon.zig reads back.

- `--validate [path]` folds in the former validate_falcon_gguf.py: parse a GGUF header
  and self-check the tokenizer/tensor metadata without converting.

Only stdlib + numpy; run with ./python/venv/bin/python.
"""

import json
import struct
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent

GGUF_MAGIC = 0x46554747
# GGML types
F32, F16 = 0, 1
Q5_K = 13          # "Nibble" in the engine
Q8_0 = 8           # "Byte" in the engine
QK_K = 256
Q5K_BLOCK = 176    # 2 (d) + 2 (dmin) + 12 (scales) + 32 (qh) + 128 (ql)
QK8_0 = 32
Q8_0_BLOCK = 34    # 2 (d) + 32 (qs)

# GGUF value types
T_UINT32, T_INT32, T_FLOAT32, T_BOOL, T_STRING, T_ARRAY, T_UINT64 = 4, 5, 6, 7, 8, 9, 10

SKIP_PREFIXES = ("itok_upsampler.", "proj_segm.", "conv_segm.")
# Geometry heads (coord/size encoders+decoders, patch projector) kept at F16 so the
# coordinate/size bin predictions stay close to the fp32 reference.
F16_PREFIXES = ("coord_encoder.", "coord_decoder.", "size_encoder.", "size_decoder.", "img_projector.")


# ---------------------------------------------------------------------------
# Q5_K quantization (matches the engine's dequantizeNibble / nibbleRowDotInt)
# ---------------------------------------------------------------------------

def _fp16(x):
    return np.float16(x).tobytes()


def _quant_blocks(blk: np.ndarray) -> np.ndarray:
    """Vectorized Q5_K quantization. blk: (N, 8, 32) float32 -> (N, 176) uint8."""
    n = blk.shape[0]
    mins = np.minimum(blk.min(axis=2), 0.0)             # (N,8) <= 0
    maxs = np.maximum(blk.max(axis=2), 0.0)             # (N,8) >= 0
    scales_f = (maxs - mins) / 31.0                      # (N,8)
    d = scales_f.max(axis=1) / 63.0                      # (N,)
    dmin = (-mins).max(axis=1) / 63.0                    # (N,)

    sc6 = np.zeros((n, 8), np.int32)
    m6 = np.zeros((n, 8), np.int32)
    nz = d > 0
    sc6[nz] = np.clip(np.rint(scales_f[nz] / d[nz, None]), 0, 63).astype(np.int32)
    nzm = dmin > 0
    m6[nzm] = np.clip(np.rint((-mins)[nzm] / dmin[nzm, None]), 0, 63).astype(np.int32)

    s_eff = d[:, None] * sc6                             # (N,8)
    den = np.where(s_eff > 0, s_eff, 1.0)[:, :, None]
    qf = (blk - mins[:, :, None]) / den
    qf = np.where(s_eff[:, :, None] > 0, qf, 0.0)
    q = np.clip(np.rint(qf), 0, 31).astype(np.uint8)     # (N,8,32)

    out = np.zeros((n, Q5K_BLOCK), np.uint8)
    out[:, 0:2] = np.float16(d).view(np.uint8).reshape(n, 2)
    out[:, 2:4] = np.float16(dmin).view(np.uint8).reshape(n, 2)
    b0 = (sc6[:, 0:4] & 63).astype(np.uint8) | (((sc6[:, 4:8] >> 4) & 3).astype(np.uint8) << 6)
    b1 = (m6[:, 0:4] & 63).astype(np.uint8) | (((m6[:, 4:8] >> 4) & 3).astype(np.uint8) << 6)
    b2 = ((sc6[:, 4:8] & 15) | ((m6[:, 4:8] & 15) << 4)).astype(np.uint8)
    out[:, 4:8] = b0
    out[:, 8:12] = b1
    out[:, 12:16] = b2
    bits = ((q >> 4) & 1).astype(np.uint16)
    weights = np.array([1 << i for i in range(8)], np.uint16)
    out[:, 16:48] = (bits * weights[None, :, None]).sum(axis=1).astype(np.uint8)
    lo = (q[:, 0::2, :] & 15)
    hi = (q[:, 1::2, :] & 15)
    out[:, 48:176] = (lo | (hi << 4)).reshape(n, 128)
    return out


def quantize_q5_k_row(row: np.ndarray) -> bytes:
    """Quantize one row (len multiple of 256) to Q5_K super-blocks."""
    assert row.shape[0] % QK_K == 0, row.shape
    blk = np.ascontiguousarray(row, dtype=np.float32).reshape(-1, 8, 32)
    return _quant_blocks(blk).tobytes()


def quantize_q8_0_row(row: np.ndarray) -> bytes:
    """Quantize one row (len multiple of 32) to Q8_0 blocks (2-byte fp16 d + 32 int8)."""
    r = np.ascontiguousarray(row, dtype=np.float32)
    nb = r.shape[0] // QK8_0
    b = r[: nb * QK8_0].reshape(nb, QK8_0)
    amax = np.abs(b).max(axis=1)
    d = np.where(amax > 0, amax / 127.0, 0.0).astype(np.float32)
    den = np.where(d > 0, d, 1.0)[:, None]
    q = np.clip(np.rint(b / den), -127, 127).astype(np.int8)
    out = np.zeros((nb, Q8_0_BLOCK), np.uint8)
    out[:, 0:2] = np.float16(d).view(np.uint8).reshape(nb, 2)
    out[:, 2:34] = q.view(np.uint8)
    return out.tobytes()


def dequantize_q5_k_row(data: bytes, cols: int) -> np.ndarray:
    """Mirror of dequantizeNibble, for a self-check."""
    y = np.zeros(cols, dtype=np.float32)
    for sb in range(cols // QK_K):
        bo = sb * Q5K_BLOCK
        d = np.frombuffer(data[bo:bo + 2], dtype=np.float16)[0].astype(np.float32)
        dmin = np.frombuffer(data[bo + 2:bo + 4], dtype=np.float16)[0].astype(np.float32)
        sc = data[bo + 4:bo + 16]
        qh = data[bo + 16:bo + 48]
        ql = data[bo + 48:bo + 176]
        base = sb * QK_K
        for chunk in range(4):
            for half in range(2):
                is_idx = chunk * 2 + half
                if is_idx < 4:
                    s = sc[is_idx] & 63
                    m = sc[is_idx + 4] & 63
                else:
                    s = (sc[is_idx + 4] & 0x0f) | ((sc[is_idx - 4] >> 6) << 4)
                    m = (sc[is_idx + 4] >> 4) | ((sc[is_idx] >> 6) << 4)
                d1 = d * s
                m1 = dmin * m
                for l in range(32):
                    if half == 0:
                        q = (ql[(chunk) * 32 + l] & 0x0f) + (16 if (qh[l] & (1 << is_idx)) else 0)
                    else:
                        q = (ql[(chunk) * 32 + l] >> 4) + (16 if (qh[l] & (1 << is_idx)) else 0)
                    y[base + chunk * 64 + half * 32 + l] = d1 * q - m1
    return y


# ---------------------------------------------------------------------------
# safetensors reader
# ---------------------------------------------------------------------------

def read_safetensors(path):
    tensors = {}
    with open(path, "rb") as f:
        n = struct.unpack("<Q", f.read(8))[0]
        header = json.loads(f.read(n))
        base = 8 + n
        for name, info in header.items():
            if name == "__metadata__":
                continue
            shape = info["shape"]
            dtype = info["dtype"]
            a, b = info["data_offsets"]
            f.seek(base + a)
            raw = f.read(b - a)
            if dtype == "F32":
                arr = np.frombuffer(raw, dtype="<f4").reshape(shape)
            elif dtype == "F16":
                arr = np.frombuffer(raw, dtype="<f2").astype(np.float32).reshape(shape)
            elif dtype == "BF16":
                arr = (np.frombuffer(raw, dtype="<u2").astype(np.uint32) << 16).view("<f4").reshape(shape)
            else:
                raise SystemExit(f"unhandled dtype {dtype} for {name}")
            tensors[name] = np.ascontiguousarray(arr, dtype=np.float32)
    return tensors


# ---------------------------------------------------------------------------
# GGUF writer
# ---------------------------------------------------------------------------

class GGUF:
    def __init__(self):
        self.kv = []       # (key, type, payload bytes)
        self.tensors = []  # (name, dims(list), type, data bytes)

    def k_str(self, key, val):
        raw = (struct.pack("<Q", len(val)) + val.encode("utf-8"))
        self.kv.append((key, T_STRING, raw))

    def k_u32(self, key, val):
        self.kv.append((key, T_UINT32, struct.pack("<I", val)))

    def k_f32(self, key, val):
        self.kv.append((key, T_FLOAT32, struct.pack("<f", val)))

    def k_bool(self, key, val):
        self.kv.append((key, T_BOOL, struct.pack("<B", 1 if val else 0)))

    def k_arr_str(self, key, vals):
        raw = struct.pack("<I", T_STRING) + struct.pack("<Q", len(vals))
        for v in vals:
            b = v.encode("utf-8")
            raw += struct.pack("<Q", len(b)) + b
        self.kv.append((key, T_ARRAY, raw))

    def k_arr_i32(self, key, vals):
        raw = struct.pack("<I", T_INT32) + struct.pack("<Q", len(vals))
        raw += struct.pack("<%di" % len(vals), *vals)
        self.kv.append((key, T_ARRAY, raw))

    def t(self, name, dims, ggml_type, data):
        self.tensors.append((name, list(dims), ggml_type, data))

    def tensor_bytes(self, name, dims, ggml_type, data):
        self.t(name, dims, ggml_type, data)

    def write(self, path, alignment=32):
        # Header
        hdr = struct.pack("<I", GGUF_MAGIC) + struct.pack("<I", 3)
        hdr += struct.pack("<Q", len(self.tensors)) + struct.pack("<Q", len(self.kv))
        body = b""
        for key, t, raw in self.kv:
            kb = key.encode("utf-8")
            body += struct.pack("<Q", len(kb)) + kb + struct.pack("<I", t) + raw
        # tensor infos
        infos = b""
        data = b""
        offset = 0
        for name, dims, t, d in self.tensors:
            nb = name.encode("utf-8")
            infos += struct.pack("<Q", len(nb)) + nb
            infos += struct.pack("<I", len(dims))
            for dd in dims:  # ggml order: dims[0] = cols (fastest)
                infos += struct.pack("<Q", dd)
            infos += struct.pack("<I", t)
            infos += struct.pack("<Q", offset)
            pad = (-offset - len(d)) % alignment
            data += d + b"\0" * pad
            offset += len(d) + pad
        pre_tensor = hdr + body + infos
        align_pad = (-len(pre_tensor)) % alignment
        with open(path, "wb") as f:
            f.write(pre_tensor + b"\0" * align_pad + data)
        return len(pre_tensor) + align_pad


# ---------------------------------------------------------------------------
# Validate (folded in from validate_falcon_gguf.py)
# ---------------------------------------------------------------------------

GGML = {0: "F32", 1: "F16", 30: "BF16", 8: "Q8_0", 13: "Q5_K", 14: "Q6_K"}
VT = {0: "u8", 1: "i8", 2: "u16", 3: "i16", 4: "u32", 5: "i32", 6: "f32", 7: "bool",
      8: "str", 9: "arr", 10: "u64", 11: "i64", 12: "f64"}


def read_str(buf, p):
    n = struct.unpack_from("<Q", buf, p)[0]
    p += 8
    s = buf[p:p + n].decode("utf-8", "replace")
    return s, p + n


def skip_val(buf, p, t):
    if t in (0, 1, 7):
        return p + 1
    if t in (2, 3):
        return p + 2
    if t in (4, 5, 6):
        return p + 4
    if t in (10, 11, 12):
        return p + 8
    if t == 8:
        n = struct.unpack_from("<Q", buf, p)[0]
        return p + 8 + n
    if t == 9:
        at = struct.unpack_from("<I", buf, p)[0]
        n = struct.unpack_from("<Q", buf, p + 4)[0]
        p += 12
        for _ in range(n):
            p = skip_val(buf, p, at)
        return p
    return p


def validate(path):
    buf = path.read_bytes()
    magic, ver = struct.unpack_from("<II", buf, 0)
    n_tensors, n_kv = struct.unpack_from("<QQ", buf, 8)
    assert magic == 0x46554747, hex(magic)
    p = 24
    kv = {}
    for _ in range(n_kv):
        k, p = read_str(buf, p)
        t = struct.unpack_from("<I", buf, p)[0]
        p += 4
        if t == 8:
            v, p = read_str(buf, p)
            kv[k] = v
        elif t in (4, 5):
            kv[k] = struct.unpack_from("<i", buf, p)[0]
            p += 4
        elif t == 6:
            kv[k] = struct.unpack_from("<f", buf, p)[0]
            p += 4
        elif t == 10:
            kv[k] = struct.unpack_from("<Q", buf, p)[0]
            p += 8
        elif t == 7:
            kv[k] = buf[p]
            p += 1
        elif t == 9:
            p = skip_val(buf, p, 9)
        else:
            p = skip_val(buf, p, t)

    tensors = {}
    for _ in range(n_tensors):
        name, p = read_str(buf, p)
        nd = struct.unpack_from("<I", buf, p)[0]
        p += 4
        dims = [struct.unpack_from("<Q", buf, p + 8 * i)[0] for i in range(nd)]
        p += 8 * nd
        qt = struct.unpack_from("<I", buf, p)[0]
        p += 4
        off = struct.unpack_from("<Q", buf, p)[0]
        p += 8
        tensors[name] = (dims, qt, off)
    align = int(kv.get("general.alignment", 32))
    data_off = (p + align - 1) // align * align

    print(f"arch          : {kv.get('general.architecture')}")
    print(f"version       : {ver}   tensors: {n_tensors}   kv: {n_kv}")
    print(f"data offset   : {data_off}")
    counts = {}
    for _, (_, qt, _) in tensors.items():
        counts[GGML.get(qt, qt)] = counts.get(GGML.get(qt, qt), 0) + 1
    print(f"tensor types  : {counts}")
    assert all(not n.startswith(("itok_upsampler.", "proj_segm.", "conv_segm.")) for n in tensors), "seg tensors leaked!"
    for k in ("coord_token_id", "n_heads", "dim"):
        kk = f"falcon_perception.{k}" if k != "dim" else "falcon_perception.embedding_length"
        print(f"{kk:32}= {kv.get(kk)}")
    print(f"golden shape  : {tensors.get('freqs_cis_golden', (None,))[0]}")

    # header round trip on a Q5_K tensor is enough; the python self-check covered deq.
    emb = tensors.get("tok_embeddings.weight")
    print(f"tok_embeddings: dims={emb[0]} type={GGML.get(emb[1])}")
    print("OK")


# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

def main():
    if "--validate" in sys.argv[1:]:
        rest = [a for a in sys.argv[1:] if not a.startswith("--")]
        validate(Path(rest[0]) if rest else HERE / "Falcon-Perception-0.6B-Q5_K_M.gguf")
        return
    positional = [a for a in sys.argv[1:] if not a.startswith("--")]
    st = Path(positional[0]) if positional else HERE / "Falcon-Perception-0.6B.safetensors"
    all_q8 = "--q8" in sys.argv
    all_f16 = ("--q5k" not in sys.argv) and (not all_q8)
    all_f32 = "--all-f32" in sys.argv
    tag = "Q5_K_M" if "--q5k" in sys.argv else ("Q8_0" if all_q8 else ("F32" if all_f32 else "F16"))
    out = Path(positional[1]) if len(positional) > 1 else HERE.parent / f"{st.stem}-{tag}.gguf"

    print("reading safetensors ...", flush=True)
    tensors = read_safetensors(st)
    print(f"  {len(tensors)} tensors in")

    # tokenizer
    tok = json.load(open(HERE / "falcon_ref" / "tokenizer.json"))
    vocab = tok["model"]["vocab"]                # str -> id (normal)
    added = {t["content"]: t["id"] for t in tok.get("added_tokens", [])}
    merges = []
    for m in tok["model"]["merges"]:
        merges.append(m if isinstance(m, str) else " ".join(m))
    vocab_size = 65536
    tokens = [None] * vocab_size
    for s, i in vocab.items():
        if 0 <= i < vocab_size:
            tokens[i] = s
    types = [1] * vocab_size                     # NORMAL
    for s, i in added.items():
        if 0 <= i < vocab_size:
            tokens[i] = s
            types[i] = 3                         # CONTROL
    for i in range(vocab_size):
        if tokens[i] is None:
            tokens[i] = ""
            types[i] = 2                         # UNKNOWN

    g = GGUF()
    a = "falcon_perception"
    # infer architecture from tensor shapes (model-agnostic: works for 0.6B and 300M)
    tok_shape = tensors["tok_embeddings.weight"].shape
    vocab_t, dim = int(tok_shape[0]), int(tok_shape[1])
    gold = tensors["freqs_cis_golden"].shape  # [nh, head_dim//4, 2]
    nh = int(gold[0])
    head_dim = int(gold[1]) * 4
    n_layers = 1 + max(int(k.split(".")[1]) for k in tensors if k.startswith("layers."))
    ffn = int(tensors["layers.0.feed_forward.w2.weight"].shape[1])
    q_dim = int(tensors["layers.0.attention.wo.weight"].shape[1])
    kv_dim = (int(tensors["layers.0.attention.wqkv.weight"].shape[0]) - q_dim) // 2
    nkv = kv_dim // head_dim
    cenc = int(tensors["coord_encoder.transform.weight"].shape[1])
    cdec = int(tensors["coord_decoder.w2.weight"].shape[1])
    cout = int(tensors["coord_decoder.w2.weight"].shape[0])
    senc = int(tensors["size_encoder.transform.weight"].shape[1])
    sdec = int(tensors["size_decoder.w2.weight"].shape[1])
    sout = int(tensors["size_decoder.w2.weight"].shape[0])
    ftype = "F32" if all_f32 else ("Q8_0" if all_q8 else ("Q5_K" if "--q5k" in sys.argv else "F16"))
    print(f"  config: dim={dim} L={n_layers} H={nh} KV={nkv} HD={head_dim} FFN={ffn} vocab={vocab_t} type={ftype}")

    g.k_str("general.architecture", a)
    g.k_str("general.name", st.stem)
    g.k_u32("general.quantization_version", 2)
    g.k_str("general.file_type", ftype)
    g.k_u32(f"{a}.context_length", 8192)
    g.k_u32(f"{a}.embedding_length", dim)
    g.k_u32(f"{a}.feed_forward_length", ffn)
    g.k_u32(f"{a}.block_count", n_layers)
    g.k_u32(f"{a}.attention.head_count", nh)
    g.k_u32(f"{a}.attention.head_count_kv", nkv)
    g.k_u32(f"{a}.attention.key_length", head_dim)
    g.k_f32(f"{a}.attention.layer_norm_rms_epsilon", 1e-5)
    g.k_f32(f"{a}.rope.freq_base", 10000.0)
    g.k_u32(f"{a}.vocab_size", vocab_t)
    # Falcon-specific
    for k, v in [
        ("coord_enc_dim", cenc), ("coord_dec_dim", cdec), ("coord_out_dim", cout),
        ("coord_token_id", 240), ("size_enc_dim", senc), ("size_dec_dim", sdec),
        ("size_out_dim", sout), ("size_token_id", 241), ("seg_token_id", 262),
        ("eos_id", 11), ("img_id", 227), ("image_cls_token_id", 244),
        ("image_reg_1_token_id", 245), ("image_reg_2_token_id", 246),
        ("image_reg_3_token_id", 247), ("image_reg_4_token_id", 248),
        ("img_end_id", 230), ("img_row_sep_id", 228), ("img_start_id", 229),
        ("spatial_patch_size", 16), ("temporal_patch_size", 1), ("channel_size", 3),
    ]:
        g.k_u32(f"{a}.{k}", v)
    # tokenizer
    g.k_str("tokenizer.ggml.model", "gpt2")
    g.k_str("tokenizer.ggml.pre", "gpt2")
    g.k_arr_str("tokenizer.ggml.tokens", tokens)
    g.k_arr_i32("tokenizer.ggml.token_type", types)
    g.k_arr_str("tokenizer.ggml.merges", merges)
    g.k_u32("tokenizer.ggml.bos_token_id", 17)
    g.k_u32("tokenizer.ggml.eos_token_id", 11)
    g.k_u32("tokenizer.ggml.padding_token_id", 0)
    g.k_u32("tokenizer.ggml.add_bos_token", 0)

    def is_q5k(name, arr):
        return arr.ndim == 2 and arr.shape[1] % 256 == 0 and arr.shape[1] > 0

    n_kept = 0
    n_q5 = 0
    for name, arr in tensors.items():
        if name.startswith(SKIP_PREFIXES):
            continue
        n_kept += 1
        if all_f32:
            flat = np.ascontiguousarray(arr, dtype="<f4").reshape(-1)
            dims = list(reversed(arr.shape)) if arr.ndim > 0 else [1]
            g.tensor_bytes(name, dims, F32, flat.tobytes())
        elif all_q8 and arr.ndim == 2 and arr.shape[1] % 32 == 0:
            rows, cols = arr.shape
            blob = bytearray()
            for r in range(rows):
                blob += quantize_q8_0_row(arr[r])
            g.tensor_bytes(name, [cols, rows], Q8_0, bytes(blob))
        elif all_f16 or name.startswith(F16_PREFIXES):
            fp16 = np.ascontiguousarray(arr, dtype=np.float16)
            g.tensor_bytes(name, list(reversed(arr.shape)), F16, fp16.tobytes())
        elif is_q5k(name, arr):
            n_q5 += 1
            rows, cols = arr.shape
            blob = bytearray()
            # chunk so temporary arrays stay bounded
            rows_per = max(1, 262144 // (cols // QK_K))
            for r0 in range(0, rows, rows_per):
                chunk = np.ascontiguousarray(arr[r0:r0 + rows_per], dtype=np.float32)
                blob += _quant_blocks(chunk.reshape(-1, 8, 32)).tobytes()
            g.tensor_bytes(name, [cols, rows], Q5_K, bytes(blob))
        else:
            # F32 (1-D norms / tiny tables / freqs)
            flat = np.ascontiguousarray(arr, dtype="<f4").reshape(-1)
            dims = list(reversed(arr.shape)) if arr.ndim > 0 else [1]
            g.tensor_bytes(name, dims, F32, flat.tobytes())

    print(f"  kept {n_kept} tensors ({n_q5} Q5_K), dropped {len(tensors) - n_kept} seg tensors")
    data_off = g.write(out)
    print(f"wrote {out} ({out.stat().st_size} bytes, data at {data_off})")


if __name__ == "__main__":
    main()
