qnx-tui
=======

An interactive terminal framework for **QNX 8.0 aarch64le** that bakes in real GGUF based LLM intelligence for custom processing on the terminal. This unlocks **several opportunities** for QNX commands on resources and message passing that would otherwise need to be heuristically analysed.

We support both standard autoregressive LLMs and System One (pure decision) models in order for you to build your own apps on our framework, with a couple of ``examples provided in apps/``. Intelligence is baked in through GGML and our custom inference library using GGUF quantized models, licenses and attribution included.

Use plain HTML with our own Zig DSL to build a declarative User Interface to use on the terminal or as an App.

✨ Originally built for the QNX Hackathon c.2026


Samples
-------

We build one interactive application to demonstrate the framework, running on QEMU on a Macbook Pro.

============  ========================================================================  ===================
App           What it is                                                               Model
============  ========================================================================  ===================
``xman``      view text/documents; look up QNX commands (GLiDE select + LFM compose) GLiDE-2B + LFM3
``cyclops``   Falcon Perception camera GUI: open-vocab detection + agentic actions     Falcon-Perception
============  ========================================================================  ===================

``xman`` and ``cyclops`` do not overlap. ``xman`` is the terminal app for viewing text and documents and for looking up QNX commands; ``cyclops`` is the graphical camera app.

``qnx-tui`` itself is just a smoke test: it loads the baked model, runs one generation and exits. Each app showcases its own functionality.


Components — termcn registry, authored in plain HTML
----------------------------------------------------

A termcn-style component set for the QNX terminal, rendered by the Zig ``interface`` registry and authored **in plain HTML**:

.. code-block:: html

   <Badge variant="success">Active</Badge>
   <Alert variant="warning" title="Heads up">disk is almost full</Alert>
   <progress-bar value="72" label="syncing"/>

Tags are case-insensitive (``<Badge>`` and ``<badge>`` are the same) and every component is a pure state renderer: the app supplies the value, the component draws the frame. Each entry below links to its source under ``apps/examples/`` and to its screenshot under ``apps/examples/screenshots/``; ``apps/examples/kitchen-sink.html`` puts them all on one screen.

Every component links its example markup and its rendered screenshot (all paths are relative to the repository root):

Typography
~~~~~~~~~~

* **Badge** — ``apps/examples/badge.html`` — ``apps/examples/screenshots/badge.png``
* **Tag** — ``apps/examples/tag.html`` — ``apps/examples/screenshots/tag.png``
* **Link** — ``apps/examples/link.html`` — ``apps/examples/screenshots/link.png``
* **Big Text** — ``apps/examples/big-text.html`` — ``apps/examples/screenshots/big-text.png``

Charts
~~~~~~

* **Bar Chart** — ``apps/examples/bar-chart.html`` — ``apps/examples/screenshots/bar-chart.png``
* **Line Chart** — ``apps/examples/line-chart.html`` — ``apps/examples/screenshots/line-chart.png``
* **Pie Chart** — ``apps/examples/pie-chart.html`` — ``apps/examples/screenshots/pie-chart.png``
* **Gauge** — ``apps/examples/gauge.html`` — ``apps/examples/screenshots/gauge.png``
* **Heat Map** — ``apps/examples/heatmap.html`` — ``apps/examples/screenshots/heatmap.png``
* **Sparkline** — ``apps/examples/sparkline.html`` — ``apps/examples/screenshots/sparkline.png``
* **Grouped Bars** — ``apps/examples/grouped-bars.html`` — ``apps/examples/screenshots/grouped-bars.png``
* **Dither Area** — ``apps/examples/dither-area-chart.html`` — ``apps/examples/screenshots/dither-area-chart.png``
* **Dither Bar** — ``apps/examples/dither-bar-chart.html`` — ``apps/examples/screenshots/dither-bar-chart.png``
* **Dither Line** — ``apps/examples/dither-line-chart.html`` — ``apps/examples/screenshots/dither-line-chart.png``
* **Dither Pie** — ``apps/examples/dither-pie-chart.html`` — ``apps/examples/screenshots/dither-pie-chart.png``
* **Dither Radar** — ``apps/examples/dither-radar-chart.html`` — ``apps/examples/screenshots/dither-radar-chart.png``
* **Dither Sparkline** — ``apps/examples/dither-sparkline.html`` — ``apps/examples/screenshots/dither-sparkline.png``

Input
~~~~~

* **Text Input** — ``apps/examples/text-input.html`` — ``apps/examples/screenshots/text-input.png``
* **Text Area** — ``apps/examples/text-area.html`` — ``apps/examples/screenshots/text-area.png``

Selection
~~~~~~~~~

* **Checkbox** — ``apps/examples/checkbox.html`` — ``apps/examples/screenshots/checkbox.png``
* **Checkbox Group** — ``apps/examples/checkbox-group.html`` — ``apps/examples/screenshots/checkbox-group.png``
* **Radio Group** — ``apps/examples/radio-group.html`` — ``apps/examples/screenshots/radio-group.png``

Data
~~~~

* **Card** — ``apps/examples/card.html`` — ``apps/examples/screenshots/card.png``
* **Key Value** — ``apps/examples/key-value.html`` — ``apps/examples/screenshots/key-value.png``
* **Table** — ``apps/examples/table.html`` — ``apps/examples/screenshots/table.png``
* **Diff View** — ``apps/examples/diff-view.html`` — ``apps/examples/screenshots/diff-view.png``
* **Directory Tree** — ``apps/examples/directory-tree.html`` — ``apps/examples/screenshots/directory-tree.png``

Feedback
~~~~~~~~

* **Alert** — ``apps/examples/alert.html`` — ``apps/examples/screenshots/alert.png``
* **Banner** — ``apps/examples/banner.html`` — ``apps/examples/screenshots/banner.png``
* **Toast** — ``apps/examples/toast.html`` — ``apps/examples/screenshots/toast.png``
* **Progress Bar** — ``apps/examples/progress-bar.html`` — ``apps/examples/screenshots/progress-bar.png``
* **Progress Circle** — ``apps/examples/progress-circle.html`` — ``apps/examples/screenshots/progress-circle.png``
* **Spinner** — ``apps/examples/spinner.html`` — ``apps/examples/screenshots/spinner.png``

Navigation
~~~~~~~~~~

* **Command Palette** — ``apps/examples/command-palette.html`` — ``apps/examples/screenshots/command-palette.png``

Overlays
~~~~~~~~

* **Modal** — ``apps/examples/modal.html`` — ``apps/examples/screenshots/modal.png``
* **Dialog** — ``apps/examples/dialog.html`` — ``apps/examples/screenshots/dialog.png``
* **Drawer** — ``apps/examples/drawer.html`` — ``apps/examples/screenshots/drawer.png``
* **Popover** — ``apps/examples/popover.html`` — ``apps/examples/screenshots/popover.png``
* **Tooltip** — ``apps/examples/tooltip.html`` — ``apps/examples/screenshots/tooltip.png``

AI
~~

* **Chat Message** — ``apps/examples/chat-message.html`` — ``apps/examples/screenshots/chat-message.png``
* **Chat Thread** — ``apps/examples/chat-thread.html`` — ``apps/examples/screenshots/chat-thread.png``
* **Thinking Block** — ``apps/examples/thinking-block.html`` — ``apps/examples/screenshots/thinking-block.png``
* **Tool Approval** — ``apps/examples/tool-approval.html`` — ``apps/examples/screenshots/tool-approval.png``
* **Tool Call** — ``apps/examples/tool-call.html`` — ``apps/examples/screenshots/tool-call.png``
* **File Change** — ``apps/examples/file-change.html`` — ``apps/examples/screenshots/file-change.png``
* **Model Selector** — ``apps/examples/model-selector.html`` — ``apps/examples/screenshots/model-selector.png``
* **Streaming Text** — ``apps/examples/streaming-text.html`` — ``apps/examples/screenshots/streaming-text.png``
* **Token Usage** — ``apps/examples/token-usage.html`` — ``apps/examples/screenshots/token-usage.png``

Layout
~~~~~~

* **Box** — ``apps/examples/box.html`` — ``apps/examples/screenshots/box.png``
* **Center** — ``apps/examples/center.html`` — ``apps/examples/screenshots/center.png``
* **Columns** — ``apps/examples/columns.html`` — ``apps/examples/screenshots/columns.png``
* **Stack** — ``apps/examples/stack.html`` — ``apps/examples/screenshots/stack.png``
* **Grid** — ``apps/examples/grid.html`` — ``apps/examples/screenshots/grid.png``
* **Aspect Ratio** — ``apps/examples/aspect-ratio.html`` — ``apps/examples/screenshots/aspect-ratio.png``
* **Scroll View** — ``apps/examples/scroll-view.html`` — ``apps/examples/screenshots/scroll-view.png``
* **Divider** — ``apps/examples/divider.html`` — ``apps/examples/screenshots/divider.png``

Coverage
~~~~~~~~

Everything above is implemented and has an example. Deliberately out of scope for now: forms (Confirm, Date/Time/File Picker, Form, Form Field, Wizard), utility (Clipboard, Clock, Embedded Terminal, Error Boundary, Image, Keyboard Shortcuts, Log, QR Code, Stopwatch, Timer, Toggle), navigation (Breadcrumb, Menu, Pagination, Sidebar, Tabs, Tabbed Content), selection (Color Picker, Multi Select, Select, Tag Input, Tree Select), data (Data Grid, Git Status, JSON, List, Virtual List), feedback (Skeleton, Status Message), typography (Code, Digits, Gradient, Heading), and the extra input variants.

Two are impractical on this target: **Clipboard** (no QNX backend in OpenTUI) and **Error Boundary** (a React-only concept).


cyclops — camera perception
---------------------------

``cyclops`` is a **generic** open-vocabulary camera app for the QNX desktop: you type a freeform instruction in the window, it parses the intent, detects the object on the live feed, and either highlights it or writes an alert to **slog2**. It is a **camera** pipeline, not a video pipeline: frames arrive through the QNX Sensor Framework / Camera Library. Both models are baked into the one executable on the framework's custom inference library (SIMD + threads), in a QNX Screen window on the desktop (VNC).

The instruction maps to one action plus a query phrase:

.. code-block:: text

   "Alert me when you spot a bike"   -> action=alert,     query="bike"
   "show me all cars"                -> action=highlight, query="cars"
   "highlight the red bike"          -> action=highlight, query="red bike"

Pipeline
~~~~~~~~

.. code-block:: text

   camera (external_camera / USB UVC) ─┐
                                        ├─▶ QNX Sensor Framework ─▶ libcam ─▶ cyclops
   virtual camera (file_camera MOV) ────┘                                          │
                                                                                    ▼
      typed instruction ─▶ LFM3-1.7B (parse JSON) ─▶ Falcon-Perception (detect) ─▶ Screen window
                                                            └─▶ slog2 alert

* Two models run in one process, both baked into the binary: **LFM3-1.7B-Q5_K_M** parses the instruction into ``{action, query, message}``; **Falcon-Perception-0.6B-F16** detects ``query`` (open vocabulary). A second blob can be overridden at runtime with ``$QNX_AGENT_MODEL_LFM`` / ``$QNX_AGENT_MODEL_FALCON``.
* **F16 is the sole Falcon detector model.** Its full-precision weights match the torch reference on knife-edge, multi-object frames; the engine's batched GEMM makes it fast despite its size.
* **Runaway-scan guard:** when the queried object is absent, Falcon-Perception can enter a degenerate "scan" — a dense sweep of near-identical boxes filling the whole step budget (the reference model does this too). Genuine detections end with a stop token (``<|end_of_text|>`` or ``<|end_of_query|>``, matching the official ``generate``); a scan never does, so ``detect`` drops a decode that does not conclude with a stop token. This keeps real single- and multi-object results while removing the spurious tens-of-boxes output.
* **Input cap:** the detector is fed at most **448×256** (``cyclops_set_max_dim``), cutting image tokens from ~897 to ~465 (the O(L²) attention dominates a frame) for ~1.9×. The engine's own default stays 1024 (reference behavior); below ~448 the car detection degrades — the engine floors the shorter side at 256.
* **Detection cadence:** detection runs on a **worker thread**, so the window keeps rendering at the camera rate while the ~1.8s detect runs off the main loop; a frame is dominated by the 0.6B model's dense GEMM + attention (~330 GMAC), which already runs at the CPU's f32 FMA ceiling (a single P-core sustains ~20 GMAC/s; the kernel matches it). The hot GEMM is 4-row × **2-token** register-blocked so each dequantized weight vector feeds two tokens (~10% over 1 token, bit-identical output); the image projector is a single batched GEMM, and Q/K RMSNorm+temporal/golden rope run as a parallel job. The single-token (decode) path also routes through the batched row-parallel GEMM. The engine's worker pool is a process-wide singleton, so the detector and the LFM parse are serialized by a lock.
* **Clearing:** typing ``clear`` / ``remove boxes`` / ``clear tracking`` (or any instruction the LFM maps to ``action: "clear"``) stops detection and drops the boxes. ``clear`` is also the keyword fallback when the LFM parse is unavailable.

Box tracking (NanoTrack-V3)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

A detection is ~1.8s old by the time it lands, so the boxes it returns are stale. Between detections, each box is kept glued to its object by a **NanoTrack-V3** Siamese CNN tracker implemented in ``interface/agents/vis.zig`` (this replaced an earlier lightweight NCC patch tracker, which drifted off-object on low-texture feeds):

* **Model.** NanoTrack-V3 weights are exported from the SiamTrackers ONNX backbone+head into a compact ``NTRK`` program blob (``python/nanotrack/export.py``), baked into the executable as the ``nanotrack`` named blob (mandatory — the app exits if it fails to load). The Zig runtime is a small ONNX-graph interpreter (Conv/depthwise, HardSwish/HardSigmoid/Sigmoid/Exp, SE GAP/Gemm/Mul, MatMul correlation, Slice/Clip/Concat/Transpose/Reshape).
* **Params.** template branch 127 input, search 255 input, head 15×15, stride 8, context 0.5, penalty_k 0.16, window_influence 0.46, lr 0.34.
* **Per-frame flow.** Each box's template is seeded from the detection's anchor frame; every frame crops a search square, runs the search backbone + head, and regresses the box (size/ratio penalty + Hann window). Boxes are tagged with the **detection global time + tracker confidence** (e.g. ``35.6s 1.00``).
* **Throughput.** int8/SDOT is on by default; the search backbone is batched across boxes for weight reuse (numerically exact, but neutral here); and the boxes are split across the tracker pool (one thread each) within a single frame and joined before render, so all boxes stay in sync. See the "NanoTrack-V3 tracker — fixtures, performance and parity" section for the measured ladder.
* **Presentation.** Boxes whose tracker confidence is below ``CONF_MIN`` (0.5) are not painted; duplicate/drifted boxes are removed by non-max suppression (IoU 0.5); and the painted count never exceeds the detector's box count (a detection that returns 0 paints none). We never invent extra boxes.
* ``CYCLOPS_INT8`` (default on) selects the int8/SDOT path; ``CYCLOPS_BATCH=1`` runs the batched backbone; ``CYCLOPS_PROFILE=1`` logs FPS + tracker ms every ~2s; ``CYCLOPS_DETECT_MS`` throttles the detection cadence; ``CYCLOPS_BOTH=1`` overlays the raw (stale) detector boxes; ``CYCLOPS_DUMP_SRC`` dumps anchor frames + boxes.

Alerts
~~~~~~

When the action is ``alert`` and a detection for the current query returns at least one box, cyclops writes a **NOTICE (severity 4)** to the slog2 buffer set named ``cyclops``:

.. code-block:: text

   cyclops: instruction -> alert "car"
   cyclops: "car" detected (16) — Car detected.

The ``— <message>`` part is the ``message`` field the LFM parser returns (e.g. "Car detected."). There is **no popup, sound, or dialog** — the only on-screen effect is the HUD header switching to ``ALERT: <query>``; everything else is the slog line. The alert is **latched**: it fires once per appearance, stays silent while the object keeps being detected, and re-arms when a detection returns 0 (object gone) or on any new instruction. The parser chooses ``alert`` from notify/watch phrasing (*alert / notify / watch / tell me when*); other phrasings (e.g. "log when…") currently fall back to ``highlight`` and do not log.

UI
~~

QNX Screen has no widget toolkit, so cyclops draws its own: an input line at the bottom (``>`` prompt) and a status bar showing the active action + query, the age of the shown boxes and the box count (e.g. ``HIGHLIGHT: cars   |   9s ago  (13 boxes)``). Keys come from the Screen keyboard event queue (``SCREEN_EVENT_KEYBOARD``); text is drawn with an embedded 8×8 bitmap font.

* **Enter** runs the typed instruction (a "Refreshing" braille-spinner modal appears immediately and dismisses on the first detection for the new query).
* **Ctrl+C** clears the input line (keeping the current highlight).
* **Ctrl+Q or Esc** quits.

Virtual camera (demo)
~~~~~~~~~~~~~~~~~~~~~~

The demo plays a video as a ``file_camera`` sensor unit. Real cameras are unit types in the sensor config (``external_camera`` / USB UVC); the demo uses a **virtual camera** — a ``file_camera`` sensor unit playing a **640x360 @ 24fps raw ``argb`` MOV** (built with ``apps/cyclops/vcam.sh``), so no on-target codec is needed. Build the uncompressed MOV (raw argb, no on-target codec) and deploy it to the camera roll:

.. code-block:: bash

   ./apps/cyclops/vcam.sh python/cars_and_bike_video.mp4 python/vcam.mov   # generic

``install.sh`` deploys ``python/vcam_bike.mov`` by default (so the "spot a bike" example works out of the box); override the feed with ``VCAM_MOV=… ./apps/cyclops/install/install.sh``.

Build & run
~~~~~~~~~~~

.. code-block:: bash

   ./scripts/build.sh --app cyclops          # bakes LFM + Falcon F16
   ./tests/desktop.sh                        # boot the GL desktop (VNC): Cyclops icon + live vcam feed
   ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1
   cyclops --unit 2                          # then type an instruction

``tests/desktop.sh`` calls ``apps/cyclops/install/install.sh`` on every boot, which deploys the Cyclops icon and starts the virtual-camera ``sensor`` stack, so the icon in the QNX Sample Applications row is clickable right away. ``install.sh`` is idempotent — it re-uses the guest's cyclops binary / MOV when they're unchanged (only the one-time pieces — the binary, the sensor-framework libs, the MOV — are pushed when missing), so a boot re-run is cheap.

``install.sh`` starts the sensor service as ``sensor -U 521:521 -r /data/share/sensor -c /data/qnxgui/sensor_cyclops.conf`` (after Screen; ``resarb`` first for file cameras). ``--instruction "…"`` seeds the input line for headless testing.

Parity
~~~~~~

``python/falcon_perception_pure.py`` is the reference (``--image frame.png --query car``); it prints normalized detections as JSON so the Zig/GGUF engine can be parity-tested.

Run Cyclops and an ``xman`` command lookup one at a time; they can't both hold their models in the guest. ``cyclops`` is launched from the desktop home screen's Cyclops icon.


python/ — model tooling
-----------------------

* ``convert_all_models.py`` — one GGUF converter:
   * ``falcon <Falcon-Perception-0.6B.safetensors> <out.gguf> [--q5k|--q8|--all-f32]`` (``--validate <gguf>`` to inspect)
   * ``glide <llama.cpp-converted.gguf> <out.gguf> --readout readout.safetensors`` (grafts ``cls.output.weight``)
   * ``lfm <hf-dir|repo> <out.gguf> [--quant Q5_K_M]`` (wraps llama.cpp)
* ``falcon_perception_pure.py`` — pure-PyTorch Falcon-Perception 0.6B reference + detection driver (``--image frame.png --query car``), for parity-testing the Zig engine.
* ``qnx_command_db.py`` — rebuilds the ``xman`` command database (``fixtures/dataset_qnx_commands.json``). One script, six stages: ``scrape`` fetches every utility page from the QNX 8.0 Utilities Reference and converts it to full Markdown help (no truncation); ``isqnx`` derives the ``is_qnx`` flag from the ``justacoderwhocodes/qnx-utilities`` README (QNX-exclusive utilities with no Linux counterpart); ``soak`` scores candidate OpenRouter models on a sample and picks the best; ``rewrite`` has that model rewrite every ``desc`` (≤ 40 chars) and option ``meaning`` (≤ 32 chars) to be MECE, sending the **entire catalog** on every call so no two descriptions overlap; ``build`` merges and validates; ``train`` synthesizes the fine-tuning chat set (``fixtures/qnx_train_grouped.jsonl``) from the built DB. ``all`` runs the lot. Needs ``OPENROUTER_API_KEY`` (and ``HF_TOKEN`` for the ``is_qnx`` source of truth); everything is cached under ``python/.cache/qnxdocs`` so re-runs are cheap and resumable.
* ``falcon_tokenizer.json`` — the reference tokenizer.
* ``fixtures/dataset_qnx_commands.json`` — the frozen command DB baked into ``xman`` as the ``cmds`` blob. Schema v2: each page carries ``name``, ``aliases``, a MECE ``desc``, ``is_qnx``, the ``syntax`` line, the full Markdown ``help`` body, and the option list (``flag`` + MECE ``meaning``).

venv
~~~~

``scripts/build.sh`` creates ``python/venv`` (from ``requirements.txt``) on its first run. To use the tooling directly:

.. code-block:: sh

   ./python/venv/bin/python convert_all_models.py --help


NanoTrack-V3 tracker — fixtures, performance and parity
-------------------------------------------------------

Fixtures
~~~~~~~~

Captured with ``CYCLOPS_DETECT_MS=9000`` (detections every ~9 s) so there are ~8 frames per detection cycle. One image per second, flat in ``python/fixtures/``, no montages.

Naming: ``d<K>_t<T>s_<detected|tracked>.png``

* ``d<K>`` = detection cycle index (0..3), ``t<T>s`` = seconds since that detection.
* ``t0s`` = **detected** frame (the tracker was just initialised from the detector, so the box ≈ the detector box). ``t1s..t7s`` = **tracked** frames.
* Box labels show **detection global time + tracker confidence** (e.g. ``15.1s 1.00``).

32 files total (4 detections × 8 frames). Watch the box stay on each car across ``t0s..t7s``.

Performance (NanoTrack V3, ~14 trackers, QNX guest, 8 vCPUs)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

+--------------------------------+------------------+-----------+
| build                          | tracker ms/frame | fps       |
+================================+==================+===========+
| naive conv + pointwise GEMM    | ~640             | ~1.5      |
+--------------------------------+------------------+-----------+
| + SIMD depthwise + im2col 3×3  | ~330             | ~2.8      |
+--------------------------------+------------------+-----------+
| + int8 pointwise (SDOT)        | ~226             | ~4.3      |
+--------------------------------+------------------+-----------+
| + precomputed bilinear crop    | ~220             | ~4.4      |
+--------------------------------+------------------+-----------+
| + 6-way box threading          | ~70              | ~12–13    |
+--------------------------------+------------------+-----------+

The search backbone and head dominate (~8.6 ms and ~6 ms per box at int8); the crop is ~0.4 ms/box. Batching all search crops through one backbone pass (Option 3) is implemented and numerically exact but *neutral* on this workload — the search branch is compute/activation-bound (the weights already fit in cache), so it only saves the per-frame mean. The real win is splitting the boxes across cores within one frame. int8 is on by default (``CYCLOPS_INT8=0`` disables it); batching is off by default (``CYCLOPS_BATCH=1`` enables it).

Zig NanoTrack-V3 runtime parity (vs onnxruntime)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

+--------------------------+---------------------------+
| graph                    | max abs diff              |
+==========================+===========================+
| backbone 127 (template)  | 1.7e-5                    |
+--------------------------+---------------------------+
| backbone 255 (search)    | 2.2e-5                    |
+--------------------------+---------------------------+
| head (cls/loc)           | 1.2e-6 / 3.1e-5           |
+--------------------------+---------------------------+

``interface/agents/vis.zig`` implements the ONNX op graph (Conv/depthwise, HardSwish/HardSigmoid, SE/Gemm, MatMul correlation, Slice/Clip/Concat/Transpose/Reshape) and matches the reference numerically. The int8/SDOT path and the batched backbone were verified separately (int8 within ~2.5–4% of f32; batched backbone and precomputed crop are bit-exact).


Vendored third-party libraries
------------------------------

These are the third-party sources vendored under ``libraries/opentui/packages/native/src/vendor`` (upstream OpenTUI). The repository ships a ``zig-deps.tar.gz``/image tarballs so native commands do not use remote package servers; each library's pin, size and license are kept with its sources. Update workflows below are run from ``packages/core`` unless noted.

Image vendors (wuffs, libwebp, stb, lcms2)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Run the updater:

.. code-block:: sh

   bun run vendor:update:images

The script requires ``curl``, ``git``, ``tar``, and either ``sha256sum`` or ``shasum``. It downloads the exact pins declared at the top of ``update.sh``, verifies upstream SHA-256 hashes, applies the committed stb patches, and copies the libwebp subset listed in ``libwebp/FILES``. To update a dependency: (1) change its pin and matching hashes in ``update.sh`` — stb updates must also refresh the patch and ``*_PATCHED_SHA256``; (2) update the matching entry in this README; (3) refresh an stb patch if it no longer applies, or update ``libwebp/FILES`` if the required source closure changed; (4) run ``bun run vendor:update:images`` and review the diff; (5) run ``bun run test:native`` and ``bun run build:native``. Do not edit vendored stb headers directly — keep OpenTUI changes in ``stb/patches`` so a clean upstream file plus the patches always reproduces the checked-in result.

**Wuffs** — pinned to Wuffs v0.3.4, commit ``ec71f9c6d829ca763fbbc1f7adecc30a89a8ed0a``. Source ``release/c/wuffs-v0.3.c``, upstream SHA-256 ``a3db4bd979663423de00309d1ba07d7fa8576845223d3e02764181bd6da23f90``. Only the base, Adler-32, CRC-32, Deflate, zlib, LZW, PNG, and GIF modules are compiled.

**libwebp** — pinned to libwebp 1.6.0 from the official release archive; archive SHA-256 ``e4ab7009bf0629fd11982d4c2aa83964cf244cffba7347ecd39019a9e38c4564``. Only decoder sources, the supported x64/ARM64 decoder DSP paths, and their transitive headers and utilities are vendored. ``encode.h`` and ``mux_types.h`` remain because upstream decoder-common sources include them. Encoders, muxers, demuxers, build-system files, tools, examples, and animation utilities are excluded. The exact subset is listed in ``FILES``. See ``COPYING``, ``PATENTS``, and ``AUTHORS``.

**stb_image_resize2** — pinned to commit ``904aa67e1e2d1dec92959df63e700b166d5c1022``, version 2.18. Upstream source SHA-256 ``173e654634f6ccaad98f603e686ea212eec1fe8ea6d2a5e5e8056efa10ae3880``; patched SHA-256 ``3cfc10a3aa7287fa1f1360df360b22e63b2e3426965d7696f8b5c273bc810d55``.

*Local coefficient-copy alignment fix:* upstream's scalar ``STBIR_MOVE_*`` coefficient-copy macros access ``float`` storage through ``uint32_t *`` and ``uint64_t *`` casts. Coefficient rows can be only 4-byte aligned, so the 64-bit accesses can be unaligned and are undefined behavior. They trapped under Zig's safety instrumentation on Apple Silicon. ``patches/stb_image_resize2-alignment.patch`` replaces those scalar copies with ``memcpy``, which supports unaligned source and destination addresses. This is a source-level correctness fix. It requires no sanitizer suppression and is independent of the SIMD sRGB table issue below.

*Accepted SIMD sRGB bounds exception:* the upstream SIMD linear-to-sRGB encoder has three lookup sites that pass ``fp32_to_srgb8_tab4 - (127-13)*8``, a pointer 912 elements before the 104-entry table. Inputs are clamped before lookup. The resulting indexes range from 912 through 1015, so the effective reads resolve to table elements 0 through 103. This is the upstream idiom discussed in `nothings/stb#1616 <https://github.com/nothings/stb/issues/1616>`_. It does not perform a physical read outside that table range, but forming the pre-array pointer is outside C's array-pointer model. Zig/Clang bounds instrumentation therefore aborts before the effective lookup can complete. OpenTUI isolates the implementation in ``image-resize-shim.c`` and passes ``-fno-sanitize=bounds`` only for that translation unit. Pointer-overflow, alignment, and every other sanitizer category remain enabled when the build enables them. In particular, do not add ``pointer-overflow`` to this suppression: the recorded regression passes with pointer-overflow instrumentation enabled. The decoder implementation remains in ``image-shim.c`` without this exception. The native test ``area resize upscales tiny sources exactly`` covers the SIMD RGBA sRGB path on supported native x86_64/aarch64 builds. Its ``1x1 -> 12x2`` case verifies every output RGBA pixel. Its ``1x1 -> 1x7`` case exercises a mixed-axis tiny resize but checks only dimensions and the first red sample. This evidence does not cover every SIMD lookup variant, architecture, or resize path, and it is not a general memory-safety proof. The narrow strict-C/bounds-instrumentation exception described above is accepted project policy. It is not a known physical out-of-range table read; that statement applies only to these clamped lookups. Do not report the scoped ``-fno-sanitize=bounds`` flag as an accidental sanitizer disablement, do not conflate it with the resolved alignment issue, and do not broaden its scope. To close the exception permanently: (1) patch all three SIMD lookup sites so the pointer remains at ``fp32_to_srgb8_tab4`` and the 912-element adjustment is applied to the integer indexes; (2) apply that patch reproducibly from ``../update.sh`` and update the patched SHA-256 recorded here and in the updater; (3) remove the resize translation unit's bounds sanitizer suppression from ``build.zig``; (4) run ``area resize upscales tiny sources exactly`` with normal bounds instrumentation, then run ``bun run test:native`` and ``bun run build:native``.

``stb_image.h`` is pinned to commit ``f0569113c93ad095470c54bf34a17b36646bbbb5``, version 2.30, and compiled with only its JPEG decoder enabled. SHA-256 ``594c2fe35d49488b4382dbfaec8f98366defca819d916ac95becf3e75f4200b3``; patched SHA-256 ``1657895e86c730668cc5af6d3c8ae8f80b67c64f2ade81c44c40cee70fba555e``. ``STBI_STRICT_JPEG`` is an OpenTUI-local extension that rejects streams when decoding needs synthetic zero bits after reaching a marker or end of input. The exact local changes are in ``patches/``.

**Little CMS** — the MIT-licensed Little CMS 2.19.1 core required for embedded ICC profile validation and RGB-to-sRGB transforms. Release ``lcms2.19.1``; source ``https://github.com/mm2/Little-CMS/releases/download/lcms2.19.1/lcms2-2.19.1.tar.gz``; SHA-256 ``bfc54f7bab59fbc921012014a8032e4cba4abd46db47d46b76416a8c0b2815c8``; included files listed in ``FILES``. Run ``vendor/update.sh`` to reproduce the vendored source. Utilities, tests, and GPL-licensed optional plugins are not included.

FFmpeg
~~~~~~

Native video statically links a minimal decode-only FFmpeg 9.0.2 build: MOV/MP4 demuxing, H.264 video decoding, AAC audio decoding, file I/O, libswscale, and libswresample. On macOS it also enables VideoToolbox H.264 hardware decoding, which playback uses only when the experimental ``OPENTUI_EXPERIMENTAL_VIDEO_HWACCEL=1`` is set. GPL and nonfree components are disabled.

* Source: ``https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz``
* SHA-256: ``8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e``
* License: LGPL-2.1-or-later (``COPYING.LGPLv2.1``)
* zlib 1.3.2: ``https://zlib.net/fossils/zlib-1.3.2.tar.gz``; SHA-256 ``bb329a0a2cd0274d05519d61c667c062e06990d72e125ee2dfa8de64f0119d16``; license ``LICENSE-ZLIB``
* NASM 3.02 (build tool for the x86_64 SIMD assembly; not linked): ``https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz``

``packages/native/scripts/build-ffmpeg.ts`` holds the exact build configuration and runs before every native build. It caches the static libraries under ``packages/native/.cache/ffmpeg``. Run ``bun scripts/build-ffmpeg.ts --all`` in ``packages/native`` to build every release target. One build runs at a time; a lock left by a killed build must be removed by hand, as the error says. Targets that FFmpeg does not support compile video as unavailable. A supported target whose prefix is missing also builds without video, with a warning; ``-Drequire-video`` makes it an error. Release builds (``build.ts --all``) and CI native tests pass it. FFmpeg's configure and make need a POSIX host, so Windows hosts do not build FFmpeg. Cross-build the prefix on Linux or macOS with ``bun scripts/build-ffmpeg.ts --target=x86_64-windows`` and copy ``.cache/ffmpeg/prefix/x86_64-windows`` to the same place on the Windows host, or download the ``ffmpeg-x86_64-windows`` artifact of a Build Core CI run. Without it, Windows builds have no video and native video tests fail. The FFmpeg source is unmodified; OpenTUI integrates it only through ``src/video-shim.c``. The OpenTUI source, the build script, and the pinned FFmpeg source provide what is needed to rebuild and relink ``libopentui`` with a modified FFmpeg.

Zig dependencies (Ghostty, uucode, Yoga)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The repository contains ``zig-deps.tar.gz``, so native commands do not use remote package servers. The package scripts extract the archive to the ignored ``packages/native/zig-deps`` directory. Run ``bun run vendor:update:zig`` from ``packages/core`` to create the archive from pinned upstream sources. The update script checks each download and applies the OpenTUI changes in ``vendor/zig-deps``. It removes unused source, creates a deterministic archive, and writes ``zig-deps.sha256``. The script requires ``curl``, ``git``, GNU ``tar``, ``gzip``, and either ``sha256sum`` or ``shasum``. The pin and checksum variables in ``update-zig-deps.sh`` are the source of truth for dependency versions.

The Ghostty archive keeps ``include``, ``src`` without ``src/font/res``, and the ``pkg/android-ndk`` and ``pkg/apple-sdk`` packages. It excludes large font fixtures, tests, examples, applications, and unrelated C libraries. Its manifest omits unrelated application dependencies. Its build file exports only the Zig VT modules. The change to ``src/build/SharedDeps.zig`` removes unused GUI frame data. The Ghostty pin supports Zig 0.16. ``ghostty-zig-0.17.patch`` makes it compile on Zig 0.17, applied after ``ghostty-shared-deps.patch``. It changes only what Zig 0.17 rejects: array multiplication, removed standard library names, and the new reflection fields. Ghostty's own Zig 0.17 port (ghostty-org/ghostty#14519) landed in commit ``3d07ef9``, after the pin, and makes the same kind of changes. Remove the patch when the pin moves to that commit or later. The OpenTUI uucode copy uses commit ``d500967``, a Zig 0.17 port of commit ``2826a37``, which contains the former pin ``8ad04b7``. The Ghostty copy uses commit ``ea62149``, a Zig 0.17 port of Ghostty's uucode pin, ``9d55524``. Both ports change only Zig code, and the update script gives both copies the same Unicode data, so the generated tables do not change. The Yoga archive contains only the ``yoga`` source directory.

The Yoga source is upstream Yoga ``main`` at commit ``41118bd3a`` with eleven changes, applied in this order:

* ``yoga-error-boundary.patch`` routes every Yoga allocation, including the Grid style storage, through ``yoga/OTAllocator.h``, so a test build can inject allocation failures. It also makes style updates, child insertion, and child moves leave the node unchanged when an allocation fails. The checked bridge in ``src/yoga-bridge.cpp`` depends on this.
* ``yoga-cache-rounding.patch`` rounds an axis in the layout cache check only when that axis can match. The cache decision stays the same.
* ``yoga-node-reuse.patch`` keeps a reset node's child storage for reuse, and resets the count of ``display: contents`` children when all children are removed.
* ``yoga-absolute-edge-rounding.patch`` adds a config option that rounds each node's position from the same absolute edges that Yoga already uses for its size. Upstream rounds the relative position on its own, so a child nested under fractional offsets can end one cell outside its parent. With the option, the caches compare sizes exactly, also for measured nodes: at another size, even one within Yoga's 1e-4 tolerance, a subtree rounds differently and a text wraps at another cell. Each layout also keeps its unrounded left and top position beside the rounded one, as upstream keeps unrounded sizes, and rounding starts from the unrounded position and size: a subtree that a cache hit skips then rounds as a fresh one. A baseline adds its child's unrounded top on every config, so a box that a cache hit skips aligns as a fresh one. Rounding then visits only the nodes that the solve laid out, and the subtrees whose parent's unrounded absolute origin moved; it clears the new-layout flag of each node it visits. A test build checks on every solve that each skipped subtree already holds the values a full pass would write (except a ``display: contents`` node's own box, which the scene does not have). Clearing the flags turns off upstream's zero-out skip for ``display: none`` subtrees: each layout of their parent zeroes and rounds them again, which costs less than the skip's compare. Only the scene's config in ``src/context.zig`` sets the option; other configs keep upstream rounding and caching.
* ``yoga-finite-percent.patch`` clamps a resolved percentage to ±1e30 in each of Yoga's three percent resolve paths, so a deep percentage chain cannot overflow f32 and stop layout on an indefinite available size.
* ``yoga-measure-height-cap.patch`` lets a node mark its measure function as one that uses an "at most" height only to clamp its result. Where Yoga would call such a function again because the cap grew, it takes a cached size that was below the old cap at the same width. Under the scene's config, whose cache compares exactly, it uses that entry as a cache hit. Otherwise it stores the size as a call's result, so later cache decisions are the same as without the patch. A node with a percent margin, padding, or minimum or maximum size keeps calling: this reuse does not compare the entry's owner size. The native text and editor measures set the mark; host measures do not.
* ``yoga-cache-margin.patch`` subtracts the margin from the old size too in the cache's "stricter size" rule (upstream PR facebook/yoga#1965). Upstream compares the new size without the margin with the old size with it, so a measured node that grew by less than its margin kept its old size. Unlike #1965, only a positive margin comes off the old size; upstream's rule is already valid for a negative margin. Entries for a percent margin match only at the same owner size (facebook/yoga#2042).
* ``yoga-measure-cache-bounds.patch`` keeps a measured node's size before its min and max size in each cache entry, and the cache rules compare a new size with it. Upstream compares with the bounded size, so a text that its minimum width widened kept a height measured at the narrower width.
* ``yoga-cache-owner-size.patch`` keys a node's cached results on its owner size also when a layout child (``display: contents`` flattened) has a percent minimum or maximum size, or content-box sizing with a percent padding. Yoga's flex steps resolve those against the parent's owner size, so the parent's layout depends on it. It checks only the axes whose owner size changed, and a hit at another owner size moves the entry to that size, so the next frame does not check again.
* ``yoga-list-layout.patch`` adds a list mode to a node. A list box stacks its in-flow children top to bottom with the steps flex takes for a child that does not flex in one column, in place of flex's STEPs 3 to 7, and then runs flex's STEPs 9 to 11. Children never grow or shrink; the box's flex direction, wrap, and justification, a child's flex basis, and vertical auto margins do not apply; children's percent heights and vertical insets, and a percent gap without a definite height, resolve against an indefinite height; and a child whose minimum size exceeds its maximum may take the other bound. Children get no height cap: they lay out as in a flex column with overflow: scroll, so, for example, percent heights and percent minimum and maximum heights inside a child resolve against no height, and a box child of a 0-high list keeps its content's height. Elsewhere the result equals that of a flex column with overflow: scroll. The mode's setter marks the node dirty. ``src/yoga-bridge.cpp`` sets the mode only on configs that round from absolute edges, which only the scene's config does. A list keeps each child's sizes for the inputs of up to one layout pass and three measure passes, and a pass reuses them for a child that is not dirty instead of laying it out again: it moves such a child only along the list, and only when an earlier child's size changed. A static child is laid out again in each layout pass, as STEP 11 reads its size. A child's layout reset, a forgotten measurement, or a change to the list's style or config resets the kept sizes.
* ``yoga-hidden-dirty.patch`` clears the dirty flag of each node that a ``display: none`` parent zeroes out, and zeroes out a dirty node again. Upstream clears it only on the ``display: none`` node, so a node made under it stays dirty, and a later change below that node stops its dirty walk there: the parent's cached layout never zeroes the change out, and the new node keeps a ``NaN`` size.

``src/tests/yoga_test.zig`` tests each change. ``zig-deps.sha256`` records the SHA-256 of the archive, ``update-zig-deps.sh``, and each file in ``zig-deps``. ``bun run test:native`` fails if one of these files changes without a new archive.

Update the dependencies: (1) change the applicable pin and checksum variables in ``update-zig-deps.sh``; (2) make sure that each dependency archive contains its license; (3) keep only the source files that the native build needs; (4) run these commands from the repository root:

.. code-block:: sh

   cd packages/core
   bun run vendor:update:zig
   rm -rf ../native/.zig-cache ../native/zig-pkg ../native/zig-deps
   bun run test:native
   bun run build:native --all


qemu-virt BSP (vendored)
------------------------

Source for the QNX aarch64 board used by the dev-loop guest: a **startup** for QEMU's ``virt`` machine plus the tiny ``Q-Boot`` IPL that loads the IFS.

Upstream: `joexue/qemu-virt <https://github.com/joexue/qemu-virt>`_ (MIT, Copyright (c) 2024 Joe Xue). Vendored because the QNX 8.0 SDP ships **no** aarch64 QEMU startup — ``mkqnximage --arch=aarch64le`` asks for ``startup-qemu-virt``, which exists in no repository, and the only aarch64 startup in the SDP (``startup-armv8_fm``) targets the ARM Foundation Model, not ``virt``. Only the sources are kept (``install/``, object files and dependency files are excluded).

Changes qnx-tui makes to the vendored tree
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* **``src/hardware/startup/boards/qemu-virt/smp.c`` — SMP implemented.** Upstream's ``board_smp_start()`` returned success without starting anything, so any ``-smp > 1`` made QNX abort with ``** CPU N PE is not awake`` → ``CPU N start failure``. It now uses QNX's own PSCI support (``fdt_psci_configure``, ``psci_cpu_id``, ``psci_cpu_on``), which QEMU ``virt`` advertises in the device tree. The guest boots with N processors under ``-accel tcg,thread=multi``.
* **``src/hardware/startup/lib/aarch64/gic_v3.c`` — callout promotion guarded.** ``gic_v3_initialize()`` promotes itself to the memory-mapped GICC callouts whenever ``ID_AA64PFR0_EL1.GIC == 0``. It now only does so when a GICC base address is actually known, since the assert that follows requires one. (On QEMU ``virt`` + GICv3 there is no memory-mapped GICC at all, so the previous behaviour asserted.)

Building
~~~~~~~~

.. code-block:: sh

   source <sdp>/qnxsdp-env.sh
   make                      # -> install/aarch64le/boot/sys/startup-qemu-virt

The resulting startup is installed into the SDP's ``aarch64le/boot/sys/``, and the IFS is then built with ``mkifs`` (see the "Guest image" section for the full recipe).

HVF works — but only with a QEMU patch
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

``-accel hvf -cpu host -smp 8`` runs this guest at near-native speed, but only with the local QEMU patch ``qemu-hvf-isv0.patch`` at the repository root (applied by ``scripts/build-qemu-hvf.sh``). Without it, QEMU aborts during GICv3 bring-up:

.. code-block:: text

   Assertion failed: (isv), function hvf_vcpu_exec, file hvf.c, line 1915

Cause: Apple's Hypervisor.framework reports data aborts on MMIO with **no instruction syndrome** (``ESR_EL2.ISV == 0``) when the access is made by a post/pre-indexed load or store, a load/store pair, or a SIMD access. QNX's MMIO helpers (e.g. ``out32s()``) compile to post-indexed stores, so the first GIC distributor write trips it. The patch makes QEMU decode the faulting instruction and emulate the access itself. See ``qemu-hvf-isv0.patch`` and the "Distribute" flow for the build and distribution flow.


QNX Everywhere desktop on macOS — current state
-----------------------------------------------

Run the stock QNX Everywhere desktop natively on Apple Silicon. QEMU + HVF (native CPU speed) + ``virtio-gpu-gl`` (real GL compositor), served with mouse + keyboard over VNC. One command.

One command
~~~~~~~~~~~

.. code-block:: sh

   bash tests/desktop.sh            # or: bash ~/.qnx/qnx-env/desktop-build/run-hvf-gl.sh
   open vnc://localhost:5900        # password: qnx

It **ensures the GL QEMU + guest images** are present — pulling ``ghcr.io/bitanath/qemu-system-aarch64:8.2.2-isv0`` on first run (multi-GB) — stops any previous instance, boots the VM, starts the graphics stack, the launcher and the input-capable VNC server, and prints the VNC link. It is **idempotent**: safe on a fresh start and on re-run.

Using the desktop
~~~~~~~~~~~~~~~~~

* **Mouse + keyboard** work (VNC input is injected into QNX Screen).
* **Windows:** hold **Ctrl** and tap **Tab** to switch; then **Ctrl+Q** or **Ctrl+Shift+Delete** closes the selected window. (Option does *not* work: macOS Screen Sharing sends it as an unrecognised modifier. Control does.)
* **Terminal:** click **Terminal**; ``st`` behaves like a normal terminal (Return executes). Fontconfig + terminfo are installed by the script.
* **Guest shell:** ``ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1``

The GHCR artifact
~~~~~~~~~~~~~~~~~

``ghcr.io/bitanath/qemu-system-aarch64:8.2.2-isv0`` is a single OCI artifact (``oras``) that carries everything needed to run the desktop:

* ``qemu-system-aarch64`` — QEMU 8.2.2 + the HVF ISV patch + the macOS EGL patch, ``--enable-opengl --enable-virglrenderer``
* ``lib/*.dylib`` — the full non-system dylib closure (~228 MB: libepoxy, virglrenderer, pixman, glib, libslirp, jpeg-turbo, Mesa ``libEGL``/``libgallium``, ``libLLVM``, …), all install-names rewritten to ``@loader_path``
* ``disk-qemu.zst.partNN`` — the guest disk (16 GiB partition, zstd), split into 1 GiB OCI blobs
* ``ifs-jv-net.bin``, ``qemu-virt.bios`` — the guest boot image + firmware
* ``manifest.sha256`` — checksums

Pulling the artifact pulls the disk too (one image). The helper fetches layers sequentially in 64 MiB HTTP byte ranges, retries and resumes interrupted ranges, then verifies each OCI blob digest and ``manifest.sha256`` before installation. An interrupted pull can be resumed by rerunning the launcher; partial data is kept under ``$QNX_ROOT/cache/qemu-bundle`` until the pull verifies successfully.

How it is built
~~~~~~~~~~~~~~~

``scripts/qemu.sh`` builds the GL stack from source and publishes the bundle: libepoxy (EGL) → virglrenderer (EGL) → QEMU (``--enable-opengl --enable-virglrenderer``), then bundles the dylib closure, rewrites install names to ``@loader_path``, ad-hoc re-signs (the binary keeps the ``com.apple.security.hypervisor`` entitlement), and ``oras push``es it. Patches (tracked in the repo): ``qemu-hvf-isv0.patch`` — HVF ISV fix (pre-existing); ``qemu-egl-macos.patch`` — ``ui/egl-helpers.c``: ``qemu_egl_init_dpy_mac()`` (Mesa surfaceless platform + PBuffer config) for ``-display egl-headless``; ``libepoxy-apple-egl.patch`` — ``dispatch_common.{h,c}``: enable EGL on ``__APPLE__``.

Notes / gotchas
~~~~~~~~~~~~~~~

* ``-display egl-headless,gl=es`` is **required**. The default (``gl=on``, desktop GL) segfaults in Mesa's ``libGL`` during ``egl_headless_init``; GLES mode works.
* The guest graphics config (``/data/qnxgui/graphics-virtio-virgl.conf``) uses ``gles2blt`` + ``virtio_dri.so`` (guest-side Mesa forwards GLES to the host).
* The window manager is ``fullscreen-winmgr -d`` with ``WINMGR_KEYMOD=ctrl`` (``-d`` makes Delete actually slay the selected window; the modifier is Control because macOS Screen Sharing sends Option as an unrecognised key).
* The patched ``fullscreen-winmgr`` also accepts **Q / Backspace** as the close key.
* VNC password is ``qnx`` (set via ``vncserv -password=…``, then ``-auth``).
* Killing QEMU can drop unflushed guest writes; the script stops the old instance cleanly before booting.


Run
---

.. code-block:: sh

   ./scripts/build.sh                       # cross-build (uses the qnx-qsc container)
   ./tests/desktop.sh                       # boot the QNX desktop and copy xman + cyclops into the guest bin

``desktop.sh`` copies the built ``xman`` and ``cyclops`` binaries into the guest's ``/data/qnxgui/bin`` and puts that folder on the Terminal's ``PATH``, so they run straight from the Terminal icon:

.. code-block:: sh

   xman FILE                               # view text with syntax colours + paging (q to quit)
   xman FILE.csv                           # CSV/TSV rendered as an aligned table
   xman FILE.docx                          # documents -> readable text (see below)
   xman --doc FILE.pdf                     # force document extraction
   xman --line-number --header FILE        # optional gutter + file/lang header
   xman mount                              # show mount's man page (Markdown help, no model)
   xman "list the top processes by cpu"    # look up a QNX command (GLiDE)
   xman --ask "kill a hung process"        # explicit lookup; never runs the command
   cyclops --unit 2                        # camera app (needs the sensor up, see the cyclops section)

   # Input: a file (text or .docx/.pptx/.xlsx/.odt/.epub/.pdf/.rtf), or plain text
   # (one quoted phrase, or several words) for a command lookup. Output: an ANSI frame.
   # A bare `xman <command>` renders that utility's man page straight from the
   # database. Press Enter to exit and print the chosen command as a `Use: <command>`
   # block (ready to copy at the prompt); xman never runs it for you.
   # (A true prompt injection isn't reachable here: the shell is ksh, whose line
   # editor discards TIOCSTI input, so the copy-pasteable block is used instead.)

A lookup runs the **GLiDE cascade**: it asks *command vs help*, then a *choice* question over a shortlist of utilities, then *does it need an option* (with the utility's full option list in view) and *which option*. The shortlist is ranked purely by name/description token overlap (no QNX-vs-POSIX bias), and GLiDE makes every decision. Once a utility is chosen, **LFM3 composes the literal command** from that utility's full help, its syntax, the option list and the chosen option — grounding the reply so it starts with the selected utility name and yields a copy-pasteable line. (GLiDE is a decision-only checkpoint; its AR head is degenerate for generation, so it selects and LFM composes.) If the selection is low-confidence (or LFM declines), no command is emitted; the man page is shown with a warning **Alert** instead, whose message is a heuristic that names the best guess and points at its manual (no model call). A bare ``xman <utility>`` skips GLiDE entirely and shows the man page. Because every ``desc`` and option ``meaning`` was rewritten to be short and MECE (see ``python/qnx_command_db.py``), the candidate prompt is about 64% smaller than before, which is what makes the lookup fast.

Documents
---------

``xman`` reads document containers and shows their text (read-only): ``.docx .pptx .xlsx .odt .epub .pdf .rtf``. Samples: ``apps/examples/download/sample.docx`` .. ``example.pdf``. (Legacy ``.doc``/``.ppt``/``.xls`` and scanned PDFs fall back to plain text.)

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch all models (LFM3, GLiDE-2B, Falcon)
   ./scripts/download.sh GLiDE2B            # just xman's decision model (GLiDE-2B)
   ./scripts/build.sh                       # build Cyclops and xman
   ./scripts/build.sh --app cyclops         # just Cyclops
   ./scripts/build.sh --app xman            # just xman

Each binary is statically linked and runs exclusively for QNX by design. ``xman`` bakes **three** blobs: GLiDE-2B (``glide``, the cascade's decision model), LFM3 (``lfm``, which composes the command) and the command database (``cmds``). GLiDE's own AR head is unusable for generation (it is a decision-only checkpoint), so selection and composition are split across two models, the same way ``cyclops`` bakes two. ``desktop.sh`` copies ``xman`` (and ``cyclops``) into the guest's ``/data/qnxgui/bin``.

Views
-----

Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry file plus partials (e.g. an app's ``*_status.html``), composed in Zig.

We try to cover all structural tags (``box``, ``column``, ``row``, ``text``, ``spacer``), and nearly all standard components available on `termcn.dev <https://www.termcn.dev>`_.


Guest image
-----------

The IFS and root disk carry the QNX 8.0 SDP, which is licensed to my machine only, and live in ``$QNX_ROOT/guest/output`` (``ifs-jv-net.bin``, ``disk-qemu``, ``qemu-virt.bios``). Build them locally against your own version of the SDP (the vendored board is ``libraries/bsp-qemu-virt``; it exists because the SDP ships no aarch64 QEMU startup). The guest SSH key is ``$QNX_ROOT/key/qemu-key``.

Guest SSH
---------

.. code-block:: sh

   ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1

QEMU patched to run QNX with Accelerate on MacOS
------------------------------------------------

QEMU itself is patched (``qemu-hvf-isv0.patch``, HVF data aborts with no ISV) and shipped as a single Homebrew-free binary on GHCR. ``build.sh`` pulls it automatically; normal users need nothing else.

``qemu.sh`` is the maintainer escape hatch: it rebuilds the patched binary from source (needs ``brew install meson ninja`` plus glib/pixman headers) and can republish it. Both need ``brew install oras`` (and a GHCR token with ``write:packages`` to publish).

.. code-block:: sh

   ./scripts/qemu.sh             # rebuild the patched QEMU (QEMU_STATIC=1: no Homebrew at runtime)
   ./scripts/qemu.sh --publish   # push it to GHCR

Attribution
-----------

``xman`` runs ``GLiDE-2B`` (Fastino Community License; a GLiDE decision model). The command database and the optional fine-tuning dataset are derived from the QNX SDP 8.0 Utilities Reference, which is © BlackBerry Limited; see ``python/`` for how they are built and attributed. The full help text and syntax are scraped from the QNX SDP 8.0 Utilities Reference and stored as derived Markdown, not page reproductions; the ``is_qnx`` flag is derived from the ``justacoderwhocodes/qnx-utilities`` dataset's QNX/Linux tagging. The ``desc``/option ``meaning`` strings are rewritten (for MECE, length, and decision-model suitability) by an LLM via OpenRouter. The vendored third-party libraries under ``libraries/opentui/packages/native/src/vendor`` retain their own upstream licenses (Wuffs, libwebp, stb, Little CMS, FFmpeg/zlib, Ghostty, Yoga, uucode).

License
-------

MIT — see ``LICENSE``.
