# cyclops — generic open-vocabulary camera app (QNX GUI)

`cyclops` is a **generic** camera app for the QNX desktop: you type a freeform
instruction in the window, it parses the intent, detects the object on the live
feed, and either highlights it or writes an alert to slog2.

```
"Alert me when you spot a bike"   -> action=alert,     query="bike"
"highlight all cars"              -> action=highlight, query="cars"
"highlight the red bike"          -> action=highlight, query="red bike"
```

## Pipeline

```
camera (external_camera / USB UVC) ─┐
                                     ├─▶ QNX Sensor Framework ─▶ libcam ─▶ cyclops
virtual camera (file_camera MOV) ────┘                                          │
                                                                                ▼
   typed instruction ─▶ LFM3-1.7B (parse JSON) ─▶ Falcon-Perception (detect) ─▶ Screen window
                                                        └─▶ slog2 alert
```

- Two models run in one process, both baked into the binary: **LFM3-1.7B-Q5_K_M**
  parses the instruction into `{action, query, message}`; **Falcon-Perception-0.6B-F16**
  detects `query` (open vocabulary). A second blob can be overridden at runtime with
  `$QNX_AGENT_MODEL_LFM` / `$QNX_AGENT_MODEL_FALCON`.
- Why 0.6B (not 300M): measured against the reference, 0.6B matches on every query while
  300M degenerates on multi-object queries. Why **F16** (not Q5_K_M/Q8_0): on knife-edge
  frames the Q5/Q8 weight quantization is just coarse enough to flip a near-tie into a
  runaway "scan" (tens of spurious boxes where the reference sees one); F16 matches the
  torch reference exactly. The engine's batched GEMM makes F16 fast despite its size.
- **Runaway-scan guard:** when the queried object is absent, Falcon-Perception can enter a
  degenerate "scan" — a dense sweep of near-identical boxes filling the whole step budget
  (the reference model does this too). Genuine detections end with a stop token
  (`<|end_of_text|>` or `<|end_of_query|>`, matching the official `generate`); a scan never
  does, so `detect` drops a decode that does not conclude with a stop token. This keeps
  real single- and multi-object results while removing the spurious tens-of-boxes output.
- **Input cap:** the detector is fed at most **448×256** (`cyclops_set_max_dim`), cutting
  image tokens from ~897 to ~465 (the O(L²) attention dominates a frame) for ~1.9×. The
  engine's own default stays 1024 (reference behavior); below ~448 the car detection
  degrades — the engine floors the shorter side at 256.
- **Cadence & speed:** detection runs on a **worker thread**, so the window keeps
  rendering at the camera rate while the ~1.8s detect runs off the main loop; a frame is
  dominated by the 0.6B model's dense GEMM + attention (~330 GMAC), which already runs at
  the CPU's f32 FMA ceiling (a single P-core sustains ~20 GMAC/s; the kernel matches it).
  The hot GEMM is 4-row × **2-token** register-blocked so each dequantized weight vector
  feeds two tokens (~10% over 1 token, bit-identical output); the image projector is a
  single batched GEMM, and Q/K RMSNorm+temporal/golden rope run as a parallel job. The
  single-token (decode) path also routes through the batched row-parallel GEMM. The
  engine's worker pool is a process-wide singleton, so the detector and the LFM parse are
  serialized by a lock.
- **Box tracking:** because a detection is ~1.8s old by the time it lands, a cheap
  per-frame **template-match tracker** keeps each box on its object: predict with
  velocity, best-SAD search in a 1/4-res grayscale frame (wide window on the first frame
  after a lock, tight once locked), EMA-smooth. Templates come from the anchor frame (the
  one the detector ran on). **Every** detected box gets its own independent track — with
  `det n=23` all 23 are matched and drawn each frame — up to **`TRK_MAX = 64`**
  concurrent (`g_patch` is `64 × 40×40`). A box smaller than 4 px at the tracker scale
  (≈16 px, `w < ~0.025` normalized) is too small to match reliably and is skipped. The
  set is **re-seeded on every detection** (fresh templates from the new anchor frame), so
  there is no cross-detection identity or drift. Cost scales with the count: ~0.6 ms/frame
  for ~23 tracks once locked, ~4 ms/frame during the mid window, and one wider re-acquire
  frame right after each lock.
- **Clearing:** typing `clear` / `remove boxes` / `clear tracking` (or any instruction the
  LFM maps to `action: "clear"`) stops detection and drops the boxes.

## UI

QNX Screen has no widget toolkit, so cyclops draws its own: an input line at the
bottom (`>` prompt) and a status bar showing the active action + query. Keys come
from the Screen keyboard event queue (`SCREEN_EVENT_KEYBOARD`); text is drawn with an
embedded 8×8 bitmap font. Enter submits, Backspace edits, Esc clears.

## Virtual camera (demo)

The demo plays a video as a `file_camera` sensor unit. Build the uncompressed MOV
(raw argb, no on-target codec) and deploy it to the camera roll:

```bash
./apps/cyclops/vcam.sh python/cars_and_bike_video.mp4 python/vcam.mov
```

## Build & run

```bash
./scripts/build.sh --app cyclops          # bakes LFM + Falcon F16
./scripts/desktop.sh                      # boot the GL desktop (VNC)
./apps/cyclops/install/install.sh         # deploy binary + MOV + sensor conf + icon
# click the Cyclops icon in VNC, or:
ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1
/data/qnxgui/cyclops --unit 2             # then type an instruction
```

`install.sh` starts the sensor service as
`sensor -U 521:521 -r /data/share/sensor -c /data/qnxgui/sensor_cyclops.conf`
(after Screen; `resarb` first for file cameras). `--instruction "…"` seeds the input
line for headless testing.

## Parity

`python/falcon_perception_pure.py` is the reference (`--image frame.png --query car`);
it prints normalized detections as JSON so the Zig/GGUF engine can be parity-tested.
