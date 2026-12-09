"""Falcon-Perception reference driver + detection fixtures.

Two entry points share this file:

* ``python falcon_run.py --image frame.png --query car``
    Runs the self-contained ``falcon_perception_pure.py`` model with the official
    tokenizer/preprocessing math (ported from the tiiuae/Falcon-Perception repo in
    ``falcon_ref/``) and emits normalized detections as JSON so the Zig/GGUF engine
    in ``interface/agents/falcon.zig`` can be parity-tested against it. No
    segmentation head is used; boxes only.

* ``python falcon_run.py fixtures --video ... --time 1 --query bike``
    Draws the Zig engine's detections (dashed red) against this file's reference
    detections (solid green) on one video frame and writes a tiled comparison into
    ``python/fixtures/``.

The BPE tokenizer is inlined from the former ``falcon_tokenizer.py``; the fixtures
harness is inlined from the former ``falcon_fixtures.py``.
"""

import argparse
import json
import math
import os
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import regex
import torch
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from falcon_perception_pure import FalconPerceptionModel  # noqa: E402


# ===========================================================================
# Tokenizer (inlined from the former falcon_tokenizer.py)
# ===========================================================================

# ---------------------------------------------------------------------------
# GPT-2 byte-to-unicode mapping
# ---------------------------------------------------------------------------

def _bytes_to_unicode():
    bs = (
        list(range(ord("!"), ord("~") + 1)) +
        list(range(ord("¡"), ord("¬") + 1)) +
        list(range(ord("®"), ord("ÿ") + 1))
    )
    cs = [chr(c) for c in bs[:]]
    n = 0
    for b in range(256):
        if b not in bs:
            bs.append(b)
            cs.append(chr(256 + n))
            n += 1
    return dict(zip(bs, cs))

BYTE_TO_UNICODE = _bytes_to_unicode()
UNICODE_TO_BYTE = {v: k for k, v in BYTE_TO_UNICODE.items()}  # str -> int

GPT2_PRE_TOKENIZER_RE = (
    r"[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]*"
    r"[\p{Ll}\p{Lm}\p{Lo}\p{M}]+|"
    r"[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]+"
    r"[\p{Ll}\p{Lm}\p{Lo}\p{M}]*|\p{N}|"
    r" ?[^\s\p{L}\p{N}]+[\r\n/]*|\s*[\r\n]+|\s+(?!\S)|\s+"
)

PUNCTUATION_RE = regex.compile(r"\p{P}")
GPT2_RE = regex.compile(GPT2_PRE_TOKENIZER_RE)
DIGIT_RE = regex.compile(r"[0-9]")


def _byte_encode(text: str) -> str:
    return "".join(BYTE_TO_UNICODE[b] for b in text.encode("utf-8"))


def _byte_decode(text: str) -> str:
    return bytes(UNICODE_TO_BYTE[c] for c in text).decode("utf-8", errors="replace")


def _split_on_punctuation(text: str):
    """Split text on punctuation boundaries (contiguous punctuation kept together)."""
    parts = []
    buf = []
    punct_buf = []
    for ch in text:
        if PUNCTUATION_RE.match(ch):
            if buf:
                parts.append("".join(buf))
                buf = []
            punct_buf.append(ch)
        else:
            if punct_buf:
                parts.append("".join(punct_buf))
                punct_buf = []
            buf.append(ch)
    if punct_buf:
        parts.append("".join(punct_buf))
    if buf:
        parts.append("".join(buf))
    return parts


def _get_pairs(word):
    """Get set of symbol pairs in a word (tuple of symbols)."""
    return {(word[i], word[i + 1]) for i in range(len(word) - 1)}


class FalconTokenizer:
    def __init__(self, tokenizer_path: str):
        with open(tokenizer_path) as f:
            data = json.load(f)

        self.vocab: dict[str, int] = data["model"]["vocab"]
        self.id_to_token: dict[int, str] = {v: k for k, v in self.vocab.items()}

        self.added_tokens: dict[str, int] = {
            t["content"]: t["id"] for t in data["added_tokens"]
        }
        self.id_to_added: dict[int, str] = {
            t["id"]: t["content"] for t in data["added_tokens"]
        }

        self.pad_token_id = self.added_tokens.get("<|pad|>", 0)
        self.bos_id = self.added_tokens.get("<|begin_of_text|>", None)
        self.eos_id = self.added_tokens.get("<|end_of_text|>", None)
        self.image_token_id = self.added_tokens.get("<|image|>", None)
        self.image_token = "<|image|>" if self.image_token_id is not None else None

        merge_ranks: dict[tuple[str, str], int] = {}
        for i, m in enumerate(data["model"]["merges"]):
            if isinstance(m, str):
                a, b = m.split()
            else:
                a, b = m[0], m[1]
            merge_ranks[(a, b)] = i
        self.merge_ranks = merge_ranks
        self.cache: dict[str, list[str]] = {}

    # -- BPE core -----------------------------------------------------------

    def _bpe(self, token: str) -> list[str]:
        if token in self.cache:
            return self.cache[token]

        word = list(token)
        pairs = _get_pairs(word)

        while pairs:
            pair = min(pairs, key=lambda p: self.merge_ranks.get(p, float("inf")))
            if pair not in self.merge_ranks:
                break
            a, b = pair
            new_word = []
            i = 0
            while i < len(word):
                j = word.index(a, i) if a in word[i:] else -1
                if j == -1:
                    new_word.extend(word[i:])
                    break
                new_word.extend(word[i:j])
                i = j
                if (
                    i < len(word) - 1
                    and word[i] == a
                    and word[i + 1] == b
                ):
                    new_word.append(a + b)
                    i += 2
                else:
                    new_word.append(word[i])
                    i += 1
            word = new_word
            pairs = _get_pairs(word)

        self.cache[token] = word
        return word

    def _encode_word(self, word: str) -> list[int]:
        bpe_tokens = self._bpe(word)
        ids = []
        for t in bpe_tokens:
            if t in self.vocab:
                ids.append(self.vocab[t])
            else:
                for ch in t:
                    if ch in self.vocab:
                        ids.append(self.vocab[ch])
                    else:
                        ids.append(self.vocab.get(ch, self.pad_token_id))
        return ids

    # -- Pre-tokenizer ------------------------------------------------------

    @staticmethod
    def _split_digits(word: str) -> list[str]:
        """Isolate digit characters as separate tokens (Split [0-9] with Isolated behavior)."""
        parts = []
        for m in DIGIT_RE.split(word):
            parts.append(m)
        # Interleave digits back in
        result = []
        digits = DIGIT_RE.findall(word)
        # rebuild: for each split part, add it then the next digit
        for i, part in enumerate(parts):
            if part:
                result.append(part)
            if i < len(digits):
                result.append(digits[i])
        return result

    def _pre_tokenize(self, text: str):
        """Full pipeline: Punctuation → GPT-2 regex → ByteLevel → Digit split."""
        words = []
        for piece in _split_on_punctuation(text):
            for m in GPT2_RE.finditer(piece):
                word = m.group()
                byte_word = _byte_encode(word)
                for dp in self._split_digits(byte_word):
                    words.append(dp)
        return words

    # -- Public API ---------------------------------------------------------

    def encode(self, text: str) -> list[int]:
        ids: list[int] = []
        added_list = sorted(self.added_tokens.keys(), key=lambda x: -len(x))
        remaining = text
        while remaining:
            matched = False
            # 1. check for added token at current position
            for token_str in added_list:
                if remaining.startswith(token_str):
                    ids.append(self.added_tokens[token_str])
                    remaining = remaining[len(token_str):]
                    matched = True
                    break
            if matched:
                continue
            # 2. find the nearest added token ahead
            next_pos = len(remaining)
            for token_str in added_list:
                pos = remaining.find(token_str)
                if pos != -1 and pos < next_pos:
                    next_pos = pos
            piece = remaining[:next_pos]
            remaining = remaining[next_pos:]
            # 3. BPE-encode the text piece (pre_tokenize already byte-level encodes)
            for word in self._pre_tokenize(piece):
                ids.extend(self._encode_word(word))
        return ids

    def convert_ids_to_tokens(self, token_id: int) -> str:
        if token_id in self.id_to_added:
            return self.id_to_added[token_id]
        if token_id in self.id_to_token:
            return self.id_to_token[token_id]
        return "<|unk|>"

    def convert_tokens_to_ids(self, token: str) -> int | None:
        if token in self.added_tokens:
            return self.added_tokens[token]
        if token in self.vocab:
            return self.vocab[token]
        return None

    def decode(self, ids: list[int]) -> str:
        pieces = []
        for tid in ids:
            if tid in self.id_to_added:
                pieces.append(self.id_to_added[tid])
            elif tid in self.id_to_token:
                pieces.append(self.id_to_token[tid])
            else:
                pieces.append("<|unk|>")
        raw = "".join(pieces)
        return _byte_decode(raw)


# ===========================================================================
# Reference model driver
# ===========================================================================

CONFIG = {
    "dim": 1024, "n_layers": 28, "n_heads": 16, "head_dim": 128, "n_kv_heads": 8,
    "vocab_size": 65536, "ffn_dim": 3072, "norm_eps": 1e-5, "max_seq_len": 8192,
    "rope_theta": 10000.0, "channel_size": 3, "spatial_patch_size": 16,
    "temporal_patch_size": 1, "coord_enc_dim": 512, "coord_dec_dim": 8192,
    "coord_out_dim": 2048, "coord_token_id": 240, "size_enc_dim": 512,
    "size_dec_dim": 8192, "size_out_dim": 2048, "size_token_id": 241,
    "seg_token_id": 262, "do_segmentation": False, "eos_id": 11, "img_id": 227,
    "image_cls_token_id": 244, "image_reg_1_token_id": 245,
    "image_reg_2_token_id": 246, "image_reg_3_token_id": 247,
    "image_reg_4_token_id": 248, "img_end_id": 230,
}

PATCH = 16
MERGE = 1
MIN_PIXELS = 56 * 56
MAX_PIXELS = 28 * 28 * 1280
IMG_MEAN = 0.5
IMG_STD = 0.5


# --------------------------------------------------------------------------
# Preprocessing (port of processing_falcon_perception.py)
# --------------------------------------------------------------------------

def resize_image_if_necessary(image: Image.Image, shortest=256, longest=1024) -> Image.Image:
    w, h = image.size
    ar = w / h
    if shortest <= w <= longest and shortest <= h <= longest:
        return image
    if w < shortest or h < shortest:
        if w < h:
            nw = shortest
            nh = int(nw / ar)
        else:
            nh = shortest
            nw = int(nh * ar)
    else:
        if w < h:
            nw = longest
            nh = int(nw / ar)
        else:
            nh = longest
            nw = int(nh * ar)
    if nw > longest:
        nw = longest
        nh = int(nw / ar)
    if nh > longest:
        nh = longest
        nw = int(nh * ar)
    return image.resize((max(1, nw), max(1, nh)))


def smart_resize(image: Image.Image, factor=PATCH * MERGE,
                 min_pixels=MIN_PIXELS, max_pixels=MAX_PIXELS) -> Image.Image:
    w, h = image.size
    if h < factor or w < factor:
        raise ValueError(f"{h=} or {w=} must be larger than {factor=}")
    h_bar = round(h / factor) * factor
    w_bar = round(w / factor) * factor
    if h_bar * w_bar > max_pixels:
        beta = math.sqrt((h * w) / max_pixels)
        h_bar = math.floor(h / beta / factor) * factor
        w_bar = math.floor(w / beta / factor) * factor
    elif h_bar * w_bar < min_pixels:
        beta = math.sqrt(min_pixels / (h * w))
        h_bar = math.ceil(h * beta / factor) * factor
        w_bar = math.ceil(w * beta / factor) * factor
    return image.resize((w_bar, h_bar), resample=Image.Resampling.BICUBIC)


def preprocess(image: Image.Image, min_dim, max_dim):
    img = resize_image_if_necessary(image.convert("RGB"), min_dim, max_dim)
    img = smart_resize(img)
    arr = np.asarray(img, dtype=np.float32) / 255.0        # H,W,C
    arr = (arr - IMG_MEAN) / IMG_STD                        # normalize
    pixel_values = torch.from_numpy(arr)[None, None]        # 1,1,H,W,C
    pixel_mask = torch.ones((1, 1, arr.shape[0], arr.shape[1]), dtype=torch.long)
    return pixel_values, pixel_mask, (arr.shape[0], arr.shape[1])


def compute_image_spatial_positions(pixel_mask_THW, spatial_patch_size=16, temporal_patch_size=1):
    # (T,H,W) -> patch grid (t,h,w)
    t, h, w = pixel_mask_THW.shape
    th, tw = h // spatial_patch_size, w // spatial_patch_size
    mask = pixel_mask_THW[:1, : th * spatial_patch_size, : tw * spatial_patch_size]
    mask = mask.reshape(1, th, spatial_patch_size, tw, spatial_patch_size).any(axis=(2, 4))
    width = int(mask.sum(dim=-1).max().item())
    height = int(mask.sum(dim=-2).max().item())
    xlim = math.sqrt(width / height)
    ylim = math.sqrt(height / width)
    xpos = torch.linspace(-xlim, xlim, width)
    ypos = torch.linspace(-ylim, ylim, height)
    wpos, hpos = torch.meshgrid(xpos, ypos, indexing="xy")
    return hpos.flatten(), wpos.flatten()


def get_pos_thw(tokens, pixel_mask_NTHW, pad_token_id=0):
    spatial = tokens == CONFIG["img_id"]
    no_increase = (spatial
                   | (tokens == CONFIG["image_reg_1_token_id"])
                   | (tokens == CONFIG["image_reg_2_token_id"])
                   | (tokens == CONFIG["image_reg_3_token_id"])
                   | (tokens == CONFIG["image_reg_4_token_id"])
                   | (tokens == CONFIG["img_end_id"]))
    hn, wn = [], []
    for i in range(pixel_mask_NTHW.shape[0]):
        h, w = compute_image_spatial_positions(pixel_mask_NTHW[i])
        hn.append(h)
        wn.append(w)
    hpos = torch.cat(hn)
    wpos = torch.cat(wn)
    assert int(spatial.sum()) == hpos.numel(), f"{spatial.sum()} vs {hpos.numel()}"
    hpos_BS = torch.full_like(tokens, float("nan"), dtype=torch.float)
    wpos_BS = torch.full_like(tokens, float("nan"), dtype=torch.float)
    hpos_BS.masked_scatter_(spatial, hpos)
    wpos_BS.masked_scatter_(spatial, wpos)
    tpos = torch.ones_like(tokens, dtype=torch.float)
    tpos[no_increase] = 0
    tpos = torch.cumsum(tpos, dim=1) - 1
    tpos[tokens == pad_token_id] = 0
    return tpos.long(), torch.stack([hpos_BS, wpos_BS], dim=-1)


def build_tokens(tok: FalconTokenizer, query: str, image_token_count: int):
    # The prompt's leading <|image|> is *replaced* by the image block
    # (official processing splits on the image token and inserts the block).
    img_reg = [CONFIG["image_reg_1_token_id"], CONFIG["image_reg_2_token_id"],
               CONFIG["image_reg_3_token_id"], CONFIG["image_reg_4_token_id"]]
    image_block = [CONFIG["image_cls_token_id"], *img_reg,
                   *([CONFIG["img_id"]] * image_token_count), CONFIG["img_end_id"]]
    text = ("Segment these expressions in the image:<|start_of_query|>"
            + query + "<|REF_SEG|>")
    ids = image_block + tok.encode(text)
    return torch.tensor([ids], dtype=torch.long)


def to_xyxy(xy, hw):
    x, y = xy
    h, w = hw
    return [x - w / 2.0, y - h / 2.0, x + w / 2.0, y + h / 2.0]


def run_main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--image", required=True)
    ap.add_argument("--query", default="car")
    ap.add_argument("--weights", default=str(HERE / "Falcon-Perception-0.6B.safetensors"))
    ap.add_argument("--config", default=None, help="HF config.json (for the 300M variant)")
    ap.add_argument("--tokenizer", default=str(HERE / "falcon_ref" / "tokenizer.json"))
    ap.add_argument("--min-dim", type=int, default=256)
    ap.add_argument("--max-dim", type=int, default=1024)
    ap.add_argument("--max-new", type=int, default=512)
    ap.add_argument("--threads", type=int, default=0)
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    if args.threads > 0:
        torch.set_num_threads(args.threads)

    tok = FalconTokenizer(args.tokenizer)
    cfg = dict(CONFIG)
    if args.config:
        import json as _json
        hf = _json.load(open(args.config))
        for k in ("dim", "n_layers", "n_heads", "head_dim", "n_kv_heads", "vocab_size",
                  "ffn_dim", "norm_eps", "max_seq_len", "rope_theta", "channel_size",
                  "spatial_patch_size", "temporal_patch_size", "coord_enc_dim",
                  "coord_dec_dim", "coord_out_dim", "coord_token_id", "size_enc_dim",
                  "size_dec_dim", "size_out_dim", "size_token_id", "seg_token_id",
                  "eos_id", "img_id", "image_cls_token_id", "image_reg_1_token_id",
                  "image_reg_2_token_id", "image_reg_3_token_id", "image_reg_4_token_id",
                  "img_end_id"):
            if k in hf:
                cfg[k] = hf[k]
        cfg["do_segmentation"] = False
    model = FalconPerceptionModel.from_safetensors(args.weights, device="cpu", config_dict=cfg)
    model.eval()

    image = Image.open(args.image)
    pixel_values, pixel_mask, (ph, pw) = preprocess(image, args.min_dim, args.max_dim)
    n_patches = (ph // PATCH) * (pw // PATCH)
    tokens = build_tokens(tok, args.query, n_patches)
    pos_t, pos_hw = get_pos_thw(tokens, pixel_mask, pad_token_id=tok.pad_token_id)

    with torch.inference_mode():
        dets = model.generate(
            tokens, pixel_values, pixel_mask, pos_t, pos_hw,
            pad_token_id=tok.pad_token_id, max_new_tokens=args.max_new,
            temperature=0.0, max_detections=100,
        )[0]

    out = {
        "image": str(args.image),
        "query": args.query,
        "patch_hw": [ph, pw],
        "num_patches": n_patches,
        "detections": [
            {
                "xy": [float(d["xy"]["x"]), float(d["xy"]["y"])],
                "hw": [float(d["hw"]["h"]), float(d["hw"]["w"])],
                "xyxy": to_xyxy((float(d["xy"]["x"]), float(d["xy"]["y"])),
                                (float(d["hw"]["h"]), float(d["hw"]["w"]))),
            }
            for d in dets
        ],
    }
    txt = json.dumps(out, indent=2)
    if args.out:
        Path(args.out).write_text(txt)
    print(txt)


# ===========================================================================
# Fixtures (inlined from the former falcon_fixtures.py)
# ===========================================================================
#
# Draws the Zig engine's detections (dashed red) against this file's reference
# detections (solid green) on one video frame and writes a tiled comparison into
# ``python/fixtures/``. Run as:
#
#     ./python/venv/bin/python python/falcon_run.py fixtures --video python/cars_and_bike_video.mp4 --time 1 --query bike

ROOT = HERE.parent
VENV_PY = HERE / "venv" / "bin" / "python"
ENGINE_SRC = HERE / "falcon_engine_host.zig"
AGENTS = ROOT / "interface" / "agents" / "index.zig"
BUILD_OPTS = ROOT / "libraries" / "qnx" / "build_opts.zig"

# Panel geometry — matches the existing fixtures exactly.
FRAME_W, FRAME_H = 640, 360
HEADER_H, BOTTOM = 20, 4
MARGIN_L, GAP, MARGIN_R = 5, 10, 15

REF_COLOR = (0, 255, 0)     # solid green
ENGINE_COLOR = (255, 0, 0)  # dashed red

MODELS = {
    "0.6B": {
        "weights": "Falcon-Perception-0.6B.safetensors",
        "config": None,
        "gguf": {
            "Q5_K_M": "Falcon-Perception-0.6B-Q5_K_M.gguf",
            "Q8_0": "Falcon-Perception-0.6B-Q8_0.gguf",
            "F16": "Falcon-Perception-0.6B-F16.gguf",
        },
    },
    "300M": {
        "weights": "Falcon-Perception-300M.safetensors",
        "config": "falcon_ref/config_300M.json",
        "gguf": {
            "Q5_K_M": "Falcon-Perception-300M-Q5_K_M.gguf",
            "Q8_0": "Falcon-Perception-300M-Q8_0.gguf",
            "F16": "Falcon-Perception-300M-F16.gguf",
        },
    },
}


# ---------------------------------------------------------------------------
# Inputs
# ---------------------------------------------------------------------------

def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], check=True, **kw)


def extract_frame(video: Path, t: float, out_png: Path) -> None:
    """Grab one 640x360 frame — the same recipe the existing fixtures used."""
    run([
        "ffmpeg", "-hide_banner", "-loglevel", "error",
        "-ss", str(t), "-i", video,
        "-frames:v", "1", "-vf", f"scale={FRAME_W}:{FRAME_H}", "-y", out_png,
    ])


def png_to_ppm(png: Path, out_ppm: Path) -> None:
    Image.open(png).convert("RGB").save(out_ppm)  # PIL writes binary P6 for .ppm


def build_engine(work: Path, rebuild: bool = False) -> Path:
    """Compile the host engine harness (cached in the work dir)."""
    binary = work / "falcon_engine_host"
    if binary.exists() and not rebuild and binary.stat().st_mtime >= ENGINE_SRC.stat().st_mtime:
        return binary
    if not shutil.which("zig"):
        sys.exit("error: `zig` not found on PATH (needed to build the host engine)")
    print(f"[build] {binary.name}", flush=True)
    run([
        "zig", "build-exe", "-OReleaseFast", "-lc",
        "--dep", "agents", f"-Mroot={ENGINE_SRC}",
        "--dep", "build_opts", f"-Magents={AGENTS}",
        f"-Mbuild_opts={BUILD_OPTS}",
        "--cache-dir", work / "zig-cache",
        "--global-cache-dir", work / "zig-global-cache",
        f"-femit-bin={binary}",
    ])
    return binary


# ---------------------------------------------------------------------------
# Detections
# ---------------------------------------------------------------------------

def run_engine(binary: Path, gguf: Path, ppm: Path, query: str, max_new: int):
    p = subprocess.run(
        [str(binary), str(gguf), str(ppm), str(FRAME_W), str(FRAME_H), query, str(max_new)],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=True,
    )
    return json.loads(p.stdout)["detections"]


def run_ref(png: Path, query: str, model: str, max_new: int):
    m = MODELS[model]
    cmd = [
        VENV_PY, Path(__file__).resolve(),
        "--image", png, "--query", query,
        "--weights", HERE / m["weights"],
        "--max-new", str(max_new),
        "--threads", str(os.cpu_count() or 4),
    ]
    if m["config"]:
        cmd += ["--config", HERE / m["config"]]
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=True)
    return json.loads(p.stdout)["detections"]


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------

def _xyxy_px(det):
    """Normalized (x,y,h,w) detection -> pixel (x0,y0,x1,y1), clamped to the frame."""
    x, y = det["xy"]
    h, w = det["hw"]
    x0, y0 = (x - w / 2) * FRAME_W, (y - h / 2) * FRAME_H
    x1, y1 = (x + w / 2) * FRAME_W, (y + h / 2) * FRAME_H
    x0, x1 = sorted((max(0.0, min(x0, FRAME_W)), max(0.0, min(x1, FRAME_W))))
    y0, y1 = sorted((max(0.0, min(y0, FRAME_H)), max(0.0, min(y1, FRAME_H))))
    return [round(x0), round(y0), round(x1), round(y1)]


def _dashed_rect(draw, box, color, width=2, dash=6, gap=4):
    x0, y0, x1, y1 = box
    for ax, ay, bx, by in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        length = max(abs(bx - ax), abs(by - ay))
        if length == 0:
            continue
        t = 0.0
        while t < length:
            t2 = min(t + dash, length)
            draw.line(
                [ax + (bx - ax) * t / length, ay + (by - ay) * t / length,
                 ax + (bx - ax) * t2 / length, ay + (by - ay) * t2 / length],
                fill=color, width=width,
            )
            t = t2 + gap


def make_panel(frame: Image.Image, engine_boxes, ref_boxes) -> Image.Image:
    panel = frame.copy()
    d = ImageDraw.Draw(panel)
    # Thick solid reference, then a thin dashed engine box on top: the green
    # frame stays visible around the red dashes even when the boxes coincide.
    for det in ref_boxes:
        d.rectangle(_xyxy_px(det), outline=REF_COLOR, width=3)
    for det in engine_boxes:
        _dashed_rect(d, _xyxy_px(det), ENGINE_COLOR, width=1)
    return panel


def render(model: str, panels, out_path: Path) -> None:
    """panels: list of (quant, frame, engine_boxes, ref_boxes)."""
    n = len(panels)
    width = MARGIN_L + n * FRAME_W + (n - 1) * GAP + MARGIN_R
    height = HEADER_H + FRAME_H + BOTTOM
    img = Image.new("RGB", (width, height), (0, 0, 0))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.load_default(size=13)
    except TypeError:  # very old Pillow
        font = ImageFont.load_default()

    for i, (quant, frame, engine_boxes, ref_boxes) in enumerate(panels):
        x = MARGIN_L + i * (FRAME_W + GAP)
        img.paste(make_panel(frame, engine_boxes, ref_boxes), (x, HEADER_H))
        header = (f"{model}{quant} ref={len(ref_boxes)} q={len(engine_boxes)} "
                  f"(solid=ref, dashed=engine)")
        d.text((x + 4, 4), header, fill=(255, 255, 255), font=font)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    img.save(out_path, quality=92)
    print(f"[out] {out_path.relative_to(ROOT)}", flush=True)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def time_tag(t: float) -> str:
    return f"t{int(t) if float(t).is_integer() else t}"


def fixtures_main():
    ap = argparse.ArgumentParser(description="Engine-vs-reference detection fixtures", formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--video", default=str(HERE / "cars_and_bike_video.mp4"))
    ap.add_argument("--time", type=float, default=1.0, help="frame timestamp in seconds (default: 1)")
    ap.add_argument("--query", default="bike")
    ap.add_argument("--models", default="0.6B,300M", help="comma-separated: 0.6B,300M")
    ap.add_argument("--quants", default="Q5_K_M,F16", help="comma-separated: Q5_K_M,Q8_0,F16")
    ap.add_argument("--max-new", type=int, default=256)
    ap.add_argument("--out-dir", default=str(HERE / "fixtures"))
    ap.add_argument("--work", default=str(HERE / ".fixtures"), help="scratch dir (build cache, frame, ppm)")
    ap.add_argument("--rebuild", action="store_true", help="force rebuild of the host engine")
    ap.add_argument("--keep-frame", action="store_true", help="also copy the raw frame into fixtures/")
    args = ap.parse_args(sys.argv[2:])

    video = Path(args.video)
    if not video.exists():
        sys.exit(f"error: video not found: {video}")
    models = [m.strip() for m in args.models.split(",") if m.strip()]
    quants = [q.strip() for q in args.quants.split(",") if q.strip()]
    for m in models:
        if m not in MODELS:
            sys.exit(f"error: unknown model {m!r} (have: {', '.join(MODELS)})")
        for q in quants:
            if q not in MODELS[m]["gguf"]:
                sys.exit(f"error: unknown quant {q!r} for {m} (have: {', '.join(MODELS[m]['gguf'])})")

    work = Path(args.work)
    work.mkdir(parents=True, exist_ok=True)
    out_dir = Path(args.out_dir)
    stem = video.stem
    tag = time_tag(args.time)

    # 1) frame (PNG + PPM)
    frame_png = work / f"{stem}_{tag}.png"
    frame_ppm = work / f"{stem}_{tag}.ppm"
    extract_frame(video, args.time, frame_png)
    png_to_ppm(frame_png, frame_ppm)
    frame = Image.open(frame_png).convert("RGB")
    if args.keep_frame:
        shutil.copyfile(frame_png, out_dir / f"{stem}_{tag}.png")

    # 2) engine
    binary = build_engine(work, rebuild=args.rebuild)

    for model in models:
        panels = []
        # ref is shared across quants (it does not depend on the GGUF quant)
        print(f"[ref] {model} query={args.query}", flush=True)
        ref_boxes = run_ref(frame_png, args.query, model, args.max_new)
        for quant in quants:
            gguf = ROOT / MODELS[model]["gguf"][quant]
            if not gguf.exists():
                sys.exit(f"error: missing GGUF {gguf}")
            print(f"[engine] {model} {quant} query={args.query}", flush=True)
            engine_boxes = run_engine(binary, gguf, frame_ppm, args.query, args.max_new)
            panels.append((quant, frame, engine_boxes, ref_boxes))

        suffix = "double" if len(panels) == 2 else ("triple" if len(panels) == 3 else f"{len(panels)}x")
        out_path = out_dir / f"{model}_{stem}_{tag}_{args.query}_{suffix}.jpg"
        render(model, panels, out_path)



def main():
    if len(sys.argv) > 1 and sys.argv[1] == "fixtures":
        fixtures_main()
        return
    run_main()


if __name__ == "__main__":
    main()
