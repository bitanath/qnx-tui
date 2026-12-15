"""The One Ring GGUF converter for all qnx-tui models to rule them all so to speak woot

    python convert_all_models.py falcon <Falcon-Perception-0.6B.safetensors> <out.gguf> [--q5k|--q8|--all-f32] [--validate <gguf>]
    python convert_all_models.py glide  <llama.cpp-converted.gguf> <out.gguf> [--readout readout.safetensors]
    python convert_all_models.py gru    <lfm.gguf> [out.gguf] --tensors head.safetensors
    python convert_all_models.py lfm    <hf-dir|repo> <out.gguf> [--quant Q5_K_M] [--llama-cpp DIR]
"""

import json
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

GGUF_MAGIC = 0x46554747
F32, F16 = 0, 1
Q5_K = 13
Q8_0 = 8
QK_K = 256
Q5K_BLOCK = 176
QK8_0 = 32
Q8_0_BLOCK = 34

T_UINT32, T_INT32, T_FLOAT32, T_BOOL, T_STRING, T_ARRAY, T_UINT64 = 4, 5, 6, 7, 8, 9, 10

SKIP_PREFIXES = ("itok_upsampler.", "proj_segm.", "conv_segm.")
F16_PREFIXES = ("coord_encoder.", "coord_decoder.", "size_encoder.", "size_decoder.", "img_projector.")
MAX_OPTIONS = 255


def _fp16(x):
    return np.float16(x).tobytes()


def _quant_blocks(blk):
    n = blk.shape[0]
    mins = np.minimum(blk.min(axis=2), 0.0)
    maxs = np.maximum(blk.max(axis=2), 0.0)
    scales_f = (maxs - mins) / 31.0
    d = scales_f.max(axis=1) / 63.0
    dmin = (-mins).max(axis=1) / 63.0

    sc6 = np.zeros((n, 8), np.int32)
    m6 = np.zeros((n, 8), np.int32)
    nz = d > 0
    sc6[nz] = np.clip(np.rint(scales_f[nz] / d[nz, None]), 0, 63).astype(np.int32)
    nzm = dmin > 0
    m6[nzm] = np.clip(np.rint((-mins)[nzm] / dmin[nzm, None]), 0, 63).astype(np.int32)

    s_eff = d[:, None] * sc6
    den = np.where(s_eff > 0, s_eff, 1.0)[:, :, None]
    qf = (blk - mins[:, :, None]) / den
    qf = np.where(s_eff[:, :, None] > 0, qf, 0.0)
    q = np.clip(np.rint(qf), 0, 31).astype(np.uint8)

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


def _q5_k_row(row, rows_per=1024):
    blk = np.ascontiguousarray(row, dtype=np.float32).reshape(-1, 8, 32)
    return _quant_blocks(blk).tobytes()


def _q8_0_row(row):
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


def read_safetensors(path):
    tensors = {}
    with open(path, "rb") as f:
        n = struct.unpack("<Q", f.read(8))[0]
        header = json.loads(f.read(n))
        base = 8 + n
        for name, info in header.items():
            if name == "__metadata__":
                continue
            shape, dtype = info["shape"], info["dtype"]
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


class GGUF:
    def __init__(self):
        self.kv = []
        self.tensors = []

    def k_str(self, key, val):
        raw = struct.pack("<Q", len(val)) + val.encode("utf-8")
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

    def write(self, path, alignment=32):
        hdr = struct.pack("<I", GGUF_MAGIC) + struct.pack("<I", 3)
        hdr += struct.pack("<Q", len(self.tensors)) + struct.pack("<Q", len(self.kv))
        body = b""
        for key, t, raw in self.kv:
            kb = key.encode("utf-8")
            body += struct.pack("<Q", len(kb)) + kb + struct.pack("<I", t) + raw
        infos = b""
        data = b""
        offset = 0
        for name, dims, t, d in self.tensors:
            nb = name.encode("utf-8")
            infos += struct.pack("<Q", len(nb)) + nb
            infos += struct.pack("<I", len(dims))
            for dd in dims:
                infos += struct.pack("<Q", dd)
            infos += struct.pack("<I", t)
            infos += struct.pack("<Q", offset)
            pad = (-offset - len(d)) % alignment
            data += d + b"\0" * pad
            offset += len(d) + pad
        pre = hdr + body + infos
        align_pad = (-len(pre)) % alignment
        with open(path, "wb") as f:
            f.write(pre + b"\0" * align_pad + data)
        return len(pre) + align_pad


# --------------------------------------------------------------------------- GGUF reader
GGML = {0: "F32", 1: "F16", 30: "BF16", 8: "Q8_0", 13: "Q5_K", 14: "Q6_K"}


def read_str(buf, p):
    n = struct.unpack_from("<Q", buf, p)[0]
    p += 8
    return buf[p:p + n].decode("utf-8", "replace"), p + n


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


def parse_gguf(buf):
    """-> (version, n_kv, kv dict, tensor_infos, tensor_info_end)."""
    magic, ver = struct.unpack_from("<II", buf, 0)
    if magic != GGUF_MAGIC:
        raise SystemExit("not a GGUF file")
    n_tensors, n_kv = struct.unpack_from("<QQ", buf, 8)
    p = 24
    kv = {}
    for _ in range(n_kv):
        k, p = read_str(buf, p)
        t = struct.unpack_from("<I", buf, p)[0]
        p += 4
        if t == 8:
            kv[k], p = read_str(buf, p)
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
        else:
            p = skip_val(buf, p, t)
    infos = []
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
        infos.append((name, dims, qt, off))
    return ver, n_kv, kv, infos, p


def validate_gguf(path):
    buf = path.read_bytes()
    ver, n_kv, kv, tensors, end = parse_gguf(buf)
    align = int(kv.get("general.alignment", 32))
    names = [t[0] for t in tensors]
    counts = {}
    for _, _, qt, _ in tensors:
        counts[GGML.get(qt, qt)] = counts.get(GGML.get(qt, qt), 0) + 1
    print(f"arch={kv.get('general.architecture')} ver={ver} tensors={len(tensors)} kv={n_kv} data_off={(end + align - 1) // align * align}")
    print(f"types={counts} has_cls.output.weight={'cls.output.weight' in names}")


# --------------------------------------------------------------------------- falcon
def falcon(argv):
    if argv and argv[0] == "--validate":
        validate_gguf(Path(argv[1]) if len(argv) > 1 else HERE / "Falcon-Perception-0.6B-F16.gguf")
        return
    positional = [a for a in argv if not a.startswith("--")]
    st = Path(positional[0]) if positional else HERE / "Falcon-Perception-0.6B.safetensors"
    all_q8 = "--q8" in argv
    all_f32 = "--all-f32" in argv
    all_f16 = ("--q5k" not in argv) and (not all_q8) and (not all_f32)
    tag = "Q5_K_M" if "--q5k" in argv else ("Q8_0" if all_q8 else ("F32" if all_f32 else "F16"))
    out = Path(positional[1]) if len(positional) > 1 else ROOT / f"{st.stem}-{tag}.gguf"

    tok_path = HERE / "falcon_tokenizer.json"
    if not st.exists() or not tok_path.exists():
        raise SystemExit(f"missing input: {st} or {tok_path}")

    print("reading safetensors ...", flush=True)
    tensors = read_safetensors(st)

    tok = json.load(open(tok_path))
    vocab = tok["model"]["vocab"]
    added = {t["content"]: t["id"] for t in tok.get("added_tokens", [])}
    merges = [m if isinstance(m, str) else " ".join(m) for m in tok["model"]["merges"]]
    vocab_size = 65536
    tokens = [None] * vocab_size
    for s, i in vocab.items():
        if 0 <= i < vocab_size:
            tokens[i] = s
    types = [1] * vocab_size
    for s, i in added.items():
        if 0 <= i < vocab_size:
            tokens[i] = s
            types[i] = 3
    for i in range(vocab_size):
        if tokens[i] is None:
            tokens[i] = ""
            types[i] = 2

    g = GGUF()
    a = "falcon_perception"
    tok_shape = tensors["tok_embeddings.weight"].shape
    vocab_t, dim = int(tok_shape[0]), int(tok_shape[1])
    gold = tensors["freqs_cis_golden"].shape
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
    ftype = "F32" if all_f32 else ("Q8_0" if all_q8 else ("Q5_K" if "--q5k" in argv else "F16"))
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
    g.k_str("tokenizer.ggml.model", "gpt2")
    g.k_str("tokenizer.ggml.pre", "gpt2")
    g.k_arr_str("tokenizer.ggml.tokens", tokens)
    g.k_arr_i32("tokenizer.ggml.token_type", types)
    g.k_arr_str("tokenizer.ggml.merges", merges)
    g.k_u32("tokenizer.ggml.bos_token_id", 17)
    g.k_u32("tokenizer.ggml.eos_token_id", 11)
    g.k_u32("tokenizer.ggml.padding_token_id", 0)
    g.k_u32("tokenizer.ggml.add_bos_token", 0)

    n_kept = n_q5 = 0
    for name, arr in tensors.items():
        if name.startswith(SKIP_PREFIXES):
            continue
        n_kept += 1
        if all_f32:
            flat = np.ascontiguousarray(arr, dtype="<f4").reshape(-1)
            dims = list(reversed(arr.shape)) if arr.ndim > 0 else [1]
            g.t(name, dims, F32, flat.tobytes())
        elif all_q8 and arr.ndim == 2 and arr.shape[1] % 32 == 0:
            rows, cols = arr.shape
            blob = b"".join(_q8_0_row(arr[r]) for r in range(rows))
            g.t(name, [cols, rows], Q8_0, blob)
        elif all_f16 or name.startswith(F16_PREFIXES):
            fp16 = np.ascontiguousarray(arr, dtype=np.float16)
            g.t(name, list(reversed(arr.shape)), F16, fp16.tobytes())
        elif arr.ndim == 2 and arr.shape[1] % QK_K == 0 and arr.shape[1] > 0:
            n_q5 += 1
            rows, cols = arr.shape
            rows_per = max(1, 262144 // (cols // QK_K))
            blob = b"".join(_q5_k_row(np.ascontiguousarray(arr[r0:r0 + rows_per], dtype=np.float32)) for r0 in range(0, rows, rows_per))
            g.t(name, [cols, rows], Q5_K, blob)
        else:
            flat = np.ascontiguousarray(arr, dtype="<f4").reshape(-1)
            dims = list(reversed(arr.shape)) if arr.ndim > 0 else [1]
            g.t(name, dims, F32, flat.tobytes())

    print(f"  kept {n_kept} tensors ({n_q5} Q5_K), dropped {len(tensors) - n_kept} seg tensors")
    data_off = g.write(out)
    print(f"wrote {out} ({out.stat().st_size} bytes, data at {data_off})")


# --------------------------------------------------------------------------- glide graft
def glide(argv):
    positional = [a for a in argv if not a.startswith("--")]
    if not positional:
        raise SystemExit("usage: convert_all_models.py glide <in.gguf> <out.gguf> [--readout readout.safetensors]")
    src = Path(positional[0])
    out = Path(positional[1]) if len(positional) > 1 else src.with_name(src.stem + "-decision.gguf")
    readout = None
    if "--readout" in argv:
        readout = Path(argv[argv.index("--readout") + 1])
    head_bin = Path(argv[argv.index("--head-bin") + 1]) if "--head-bin" in argv else None
    if readout is None and head_bin is None:
        raise SystemExit("need --readout <readout.safetensors> or --head-bin <255x2048-f32.bin>")
    if not src.exists() or not (head_bin or readout).exists():
        raise SystemExit(f"missing {src} or {readout}")

    buf = src.read_bytes()
    ver, n_kv, kv, infos, tensor_info_end = parse_gguf(buf)
    if any(n == "cls.output.weight" for n, _, _, _ in infos):
        raise SystemExit("already has cls.output.weight; nothing to do")
    _, tensor_info_start, _, _ = _info_start(buf)
    align = int(kv.get("general.alignment", 32))
    data_start = (tensor_info_end + align - 1) // align * align
    original_data = buf[data_start:]

    if head_bin is not None:
        hidden = kv.get("qwen35.embedding_length", kv.get("lfm3.embedding_length"))
        if not hidden or head_bin.stat().st_size != MAX_OPTIONS * hidden * 4:
            raise SystemExit("head binary must contain exactly 255 x hidden F32 weights")
        w = np.fromfile(head_bin, dtype="<f4").reshape(MAX_OPTIONS, hidden)
        if not np.isfinite(w).all():
            raise SystemExit("head weights must be finite")
    else:
        w = read_safetensors(readout)["weight"]
    rows, hidden = w.shape
    if rows != MAX_OPTIONS:
        raise SystemExit(f"readout has {rows} rows, expected {MAX_OPTIONS}")
    readout_bytes = w.astype("<f4").tobytes()
    new_offset = (len(original_data) + align - 1) // align * align

    blob = bytearray()
    blob += struct.pack("<I", GGUF_MAGIC) + struct.pack("<I", ver)
    blob += struct.pack("<Q", len(infos) + 1) + struct.pack("<Q", n_kv)
    blob += buf[24:tensor_info_start]
    blob += buf[tensor_info_start:tensor_info_end]
    nm = b"cls.output.weight"
    blob += struct.pack("<Q", len(nm)) + nm
    blob += struct.pack("<I", 2) + struct.pack("<Q", hidden) + struct.pack("<Q", MAX_OPTIONS)
    blob += struct.pack("<I", F32) + struct.pack("<Q", new_offset)
    blob += b"\0" * ((-len(blob)) % align)
    new_data_start = len(blob)
    blob += original_data
    blob += b"\0" * ((-len(original_data)) % align)
    if len(blob) - new_data_start != new_offset:
        raise SystemExit("internal alignment error")
    blob += readout_bytes
    out.write_bytes(bytes(blob))
    print(f"wrote {out} (+ cls.output.weight [{hidden},{MAX_OPTIONS}] F32 from {(head_bin or readout).name})")


# --------------------------------------------------------------------------- gru graft
def gru(argv):
    """Graft the LFM GRU decision-head tensors (safetensors) into an LFM GGUF.

    The model stays a normal autoregressive LLM; the extra "gru.*" tensors let the
    runtime answer decision (choice) requests with a small GRU head over hidden states.
    """
    positional = [a for a in argv if not a.startswith("--")]
    if not positional:
        raise SystemExit("usage: convert_all_models.py gru <in.gguf> [out.gguf] --tensors head.safetensors")
    src = Path(positional[0])
    out = Path(positional[1]) if len(positional) > 1 else src.with_name(src.stem + "-gru.gguf")
    if "--tensors" not in argv:
        raise SystemExit("need --tensors <head.safetensors> (the trained GRU head: proj/rnn/readout tensors)")
    tensors = Path(argv[argv.index("--tensors") + 1])
    if not src.exists() or not tensors.exists():
        raise SystemExit(f"missing {src} or {tensors}")

    sd = read_safetensors(tensors)
    if not sd:
        raise SystemExit(f"no tensors in {tensors}")

    buf = src.read_bytes()
    ver, n_kv, kv, infos, tensor_info_end = parse_gguf(buf)
    if any(n.startswith("gru.") for n, _, _, _ in infos):
        raise SystemExit("already has gru.* tensors; nothing to do")
    _, tensor_info_start, _, _ = _info_start(buf)
    align = int(kv.get("general.alignment", 32))
    data_start = (tensor_info_end + align - 1) // align * align
    original_data = buf[data_start:]

    data_off = (len(original_data) + align - 1) // align * align
    entries = []
    running = data_off
    for name in sorted(sd.keys()):
        arr = np.ascontiguousarray(sd[name], dtype="<f4")
        raw = arr.tobytes()
        running += (-running) % align
        entries.append((name, arr, raw, running))
        running += len(raw)

    blob = bytearray()
    blob += struct.pack("<I", GGUF_MAGIC) + struct.pack("<I", ver)
    blob += struct.pack("<Q", len(infos) + len(entries)) + struct.pack("<Q", n_kv)
    blob += buf[24:tensor_info_start]
    blob += buf[tensor_info_start:tensor_info_end]
    for name, arr, _raw, off in entries:
        nb = name.encode("utf-8")
        blob += struct.pack("<Q", len(nb)) + nb
        blob += struct.pack("<I", arr.ndim)
        for d in reversed(arr.shape):  # ggml dims are reversed relative to numpy
            blob += struct.pack("<Q", int(d))
        blob += struct.pack("<I", F32) + struct.pack("<Q", off)
    blob += b"\0" * ((-len(blob)) % align)
    new_data_start = len(blob)
    blob += original_data
    blob += b"\0" * ((-len(original_data)) % align)
    if len(blob) - new_data_start != data_off:
        raise SystemExit("internal alignment error")
    for _name, _arr, raw, off in entries:
        blob += b"\0" * (off - (len(blob) - new_data_start))
        blob += raw
    out.write_bytes(bytes(blob))
    print(f"wrote {out} (+ {len(entries)} gru.* tensors from {tensors.name})")


def _info_start(buf):
    """Offset where the tensor-info block begins (after the kv block)."""
    n_tensors, n_kv = struct.unpack_from("<QQ", buf, 8)
    p = 24
    for _ in range(n_kv):
        _, p = read_str(buf, p)
        t = struct.unpack_from("<I", buf, p)[0]
        p += 4
        p = skip_val(buf, p, t)
    return n_tensors, p, None, None


def lfm(argv):
    positional = [a for a in argv if not a.startswith("--")]
    if not positional:
        raise SystemExit("usage: convert_all_models.py lfm <hf-dir|repo> <out.gguf> [--quant Q5_K_M] [--llama-cpp DIR]")
    src, out = positional[0], Path(positional[1]) if len(positional) > 1 else None
    if out is None:
        raise SystemExit("need an output .gguf path")
    quant = "Q5_K_M"
    if "--quant" in argv:
        quant = argv[argv.index("--quant") + 1]
    lc = Path(argv[argv.index("--llama-cpp") + 1]) if "--llama-cpp" in argv else ROOT / "llama.cpp"

    if not (lc / "convert_hf_to_gguf.py").exists():
        print(f"cloning llama.cpp -> {lc}")
        subprocess.run(["git", "clone", "--depth", "1", "https://github.com/ggml-org/llama.cpp", str(lc)], check=True)
    py = sys.executable
    f16 = out.with_suffix(".f16.gguf")
    subprocess.run([py, str(lc / "convert_hf_to_gguf.py"), str(src), "--outfile", str(f16), "--outtype", "f16"], check=True)
    if quant in ("F16", "f16"):
        f16.replace(out)
        print(f"wrote {out}")
        return
    build = lc / "build"
    if not (build / "bin" / "llama-quantize").exists():
        subprocess.run(["cmake", "-B", str(build), "-DLLAMA_CURL=OFF"], cwd=lc, check=True)
        subprocess.run(["cmake", "--build", str(build), "-j", "--target", "llama-quantize"], cwd=lc, check=True)
    subprocess.run([str(build / "bin" / "llama-quantize"), str(f16), str(out), quant], check=True)
    print(f"wrote {out} ({quant})")


USAGE = __doc__


def main():
    argv = sys.argv[1:]
    if not argv or argv[0] in ("-h", "--help"):
        print(USAGE)
        return
    cmd, rest = argv[0], argv[1:]
    if cmd == "falcon":
        falcon(rest)
    elif cmd == "glide":
        glide(rest)
    elif cmd == "gru":
        gru(rest)
    elif cmd == "lfm":
        lfm(rest)
    else:
        raise SystemExit(f"unknown command {cmd!r}\n{USAGE}")


if __name__ == "__main__":
    main()
