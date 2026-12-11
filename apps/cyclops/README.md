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
- **Box tracking:** a detection is ~1.8s old by the time it lands, so the boxes it returns
  are stale. A lightweight per-frame **NCC (normalised cross-correlation) patch tracker**
  keeps each box glued to its object between detections: predict the centre with its
  velocity, match a **small** patch (≤16 px) in a grayscale frame over a narrow search
  window, refine the peak to sub-pixel, EMA-smooth. NCC (not SAD) is invariant to the
  feed's brightness/contrast, which is what made the old SAD tracker drift off-object. A
  **small patch at full resolution** keeps the local edges/corners that discriminate the
  object (a big patch at low resolution averages them away), and it stays cheap because
  NCC cost grows with the patch×window area.
  - A detection batch is **associated** with the live tracks (nearest track predicted back
    across the ~1.8s detection latency using its velocity), not wiped: matched tracks keep
    running, unmatched detections become new tracks (seeded with the mean velocity of the
    locked tracks so a car that moved during the latency still locks on the first frame).
    This removes the old per-detection jump.
  - Every painted box is tagged with the **highlight name + tracker confidence** (e.g.
    `cars 83%`); a track below `CONF_MIN` (NCC peak) is **not painted at all**, and is
    dropped after `MISS_MAX` unpainted frames. Up to `TRK_MAX = 64` concurrent tracks.
  - `CYCLOPS_PROFILE=1` logs FPS + tracker ms + mean confidence every ~2s; `CYCLOPS_TRK_SCALE`
    (1/2/4) trades accuracy for a cheaper grayscale pass; `CYCLOPS_RAW=1` draws the raw
    (stale) detector boxes for comparison.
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
./apps/cyclops/vcam.sh python/cars_and_bike_video.mp4 python/vcam.mov   # generic
```

`install.sh` deploys `python/vcam_bike.mov` by default, so the `"spot a bike"` example
works out of the box; override the feed with `VCAM_MOV=… ./apps/cyclops/install/install.sh`.

## Build & run

```bash
./scripts/build.sh --app cyclops          # bakes LFM + Falcon F16
./tests/desktop.sh                        # boot the GL desktop (VNC): Cyclops icon + live vcam feed
ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1
cyclops --unit 2                          # then type an instruction
```

`tests/desktop.sh` calls `apps/cyclops/install/install.sh` on every boot, which deploys the
Cyclops icon and starts the virtual-camera `sensor` stack, so the icon in the QNX Sample
Applications row is clickable right away. `install.sh` is idempotent — it re-uses the guest's
cyclops binary / MOV when they're unchanged (only the one-time pieces — the binary, the
sensor-framework libs, the MOV — are pushed when missing), so a boot re-run is cheap.

`install.sh` starts the sensor service as
`sensor -U 521:521 -r /data/share/sensor -c /data/qnxgui/sensor_cyclops.conf`
(after Screen; `resarb` first for file cameras). `--instruction "…"` seeds the input
line for headless testing.

## Parity

`python/falcon_perception_pure.py` is the reference (`--image frame.png --query car`);
it prints normalized detections as JSON so the Zig/GGUF engine can be parity-tested.
