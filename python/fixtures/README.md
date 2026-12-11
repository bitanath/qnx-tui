# fixtures

## Cyclops NanoTrack-V3 tracker — per-second detected/tracked frames

Captured with `CYCLOPS_DETECT_MS=9000` (detections every ~9 s) so there are ~8 frames per
detection cycle. One image per second, flat in this directory, no montages.

Naming: `d<K>_t<T>s_<detected|tracked>.png`
- `d<K>` = detection cycle index (0..3), `t<T>s` = seconds since that detection.
- `t0s` = **detected** frame (the tracker was just initialised from the detector, so the
  box ≈ the detector box). `t1s..t7s` = **tracked** frames.
- Box labels show **detection global time + tracker confidence** (e.g. `15.1s 1.00`).

32 files total (4 detections × 8 frames). Watch the box stay on each car across `t0s..t7s`.

## Performance (NanoTrack V3, ~14 trackers, QNX guest, 8 vCPUs)

| build | tracker ms/frame | fps |
|-------|------------------|-----|
| naive conv + pointwise GEMM | ~640 | ~1.5 |
| + SIMD depthwise + im2col 3×3 | ~330 | ~2.8 |
| + int8 pointwise (SDOT) | ~226 | ~4.3 |
| + precomputed bilinear crop | ~220 | ~4.4 |
| **+ 6-way box threading** | **~70** | **~12–13** |

The search backbone and head dominate (~8.6 ms and ~6 ms per box at int8); the crop is
~0.4 ms/box. Batching all search crops through one backbone pass (Option 3) is
implemented and numerically exact but *neutral* on this workload — the search branch is
compute/activation-bound (the weights already fit in cache), so it only saves the
per-frame mean. The real win is splitting the boxes across cores within one frame.
int8 is on by default (`CYCLOPS_INT8=0` disables it); batching is off by default
(`CYCLOPS_BATCH=1` enables it).

## Zig NanoTrack-V3 runtime parity (vs onnxruntime)

| graph | max abs diff |
|-------|--------------|
| backbone 127 (template) | 1.7e-5 |
| backbone 255 (search) | 2.2e-5 |
| head (cls/loc) | 1.2e-6 / 3.1e-5 |

`interface/agents/vis.zig` implements the ONNX op graph (Conv/depthwise, HardSwish/
HardSigmoid, SE/Gemm, MatMul correlation, Slice/Clip/Concat/Transpose/Reshape) and matches
the reference numerically.
