qnx-tui
=======

An interactive terminal framework for **QNX 8.0 aarch64le** that bakes in real intelligence for custom processing on the terminal.
This unlocks **several opportunities** for QNX commands on resources and message passing that would otherwise need to be heuristically analysed.

We support both standard autoregressive LLMs and System One (pure decision) models in order for you to build your own apps on our framework, with several ``examples provided in apps/``. Intelligence is baked in through GGML and our custom inference library using GGUF quantized models, licenses and attribution included.

Use plain HTML with our own Zig DSL to build a declarative User Interface to use on the terminal.

✨ Originally built for the QNX Hackathon c.2026


Samples
--------
We build one interactive application to demonstrate the framework, running on QEMU on a Macbook Pro.

============  ========================================================================  ===================
App           What it is                                                               Model
============  ========================================================================  ===================
``xman``      open docs, summarize logs, ask for QNX commands (+ ``--tui``)             LFM3
``cyclops``   Falcon Perception camera GUI: open-vocab detection + agentic actions     Falcon-Perception
============  ========================================================================  ===================

``xman`` and ``cyclops`` do not overlap. ``xman`` is the terminal app for documents,
logs and QNX commands; ``cyclops`` is the graphical camera app.

``qnx-tui`` itself is just a smoke test: it loads the baked model, runs one generation and exits. Each app showcases its own functionality.

cyclops — camera perception
---------------------------

``cyclops`` is a **generic** open-vocabulary camera app: type a freeform instruction in
the window (e.g. *"Alert me when you spot a bike"*, *"highlight all cars"*,
*"highlight the red bike"*). A baked **LFM3-1.7B-Q5_K_M** parses it into an action
(alert / highlight) plus the object phrase; `tiiuae/Falcon-Perception-0.6B
<https://huggingface.co/tiiuae/Falcon-Perception>`_ (**detection only** — the semantic
segmentation head is removed) as an **F16** GGUF detects that phrase on the
live frames. Boxes are drawn for *highlight*, and *alert* writes a line to **slog2**.
Both models are baked into the one executable on the framework's custom inference
library (SIMD + threads), in a QNX Screen window on the desktop (VNC).

It is a **camera** pipeline, not a video pipeline: frames arrive through the QNX Sensor
Framework / Camera Library. Real cameras are unit types in the sensor config
(``external_camera`` / USB UVC); the demo uses a **virtual camera** — a ``file_camera``
sensor unit playing a **640x360 @ 24fps raw ``argb`` MOV** (built with
``apps/cyclops/vcam.sh``), so no on-target codec is needed.

Because inference is slower than the camera (24 fps), detection runs on one frame at a
time while the last boxes are held across the intervening frames. ``cyclops`` is launched
from the desktop home screen's single Cyclops icon.

Run
---

.. code-block:: sh

   ./scripts/build.sh                       # cross-build (uses the qnx-qsc container)
   ./tests/run.sh                           # boot the target if needed, deploy, interactive shell
   ./tests/run.sh --selftest                # same, then the self-test + app tests

Inside that shell the apps are on `PATH`, and the example files are in `./examples`:

.. code-block:: sh

   xman examples/hello.py                  # open with syntax colours + paging (↑↓ ←→ q)
   xman examples/planets.csv               # CSV/TSV rendered as an aligned table
   xman examples/sample.docx               # documents -> readable text (see below)
   xman --summary examples/sample.pdf      # extract + summarise a document (LLM)
   xman --line-number --header FILE        # optional gutter + file/lang header
   xman --doc NOTES.md                     # render markdown (headings, tables, code)
   xman --ask "list the top processes by cpu"    # info + a QNX command (LLM)
   xman --ask "..." --run                  # ...validate and run it after a y/N confirm
   xman --tui                              # interaction harness (keys + clicks)

   tail -f check.log | xman                # live-summarise logs, one line every 10
   xman --tail 20 < check.log              # the same, every 20 lines
   xman --tail check.log --action "Notify on error"   # watch a file and act on it
   xman --slog2 10                         # live-summarise slog2info, one line / 10
   slog2info -w -S | xman                  # equivalently, via a pipe

   # Input: a file, `-` (stdin), `-- CMD ...`, or a pipe. Output: an ANSI frame on a terminal.

Documents
---------

``xman`` reads document containers and shows their text (read-only):
``.docx .pptx .xlsx .odt .epub .pdf .rtf``. Add ``--summary`` for a plain-language
summary. Examples: ``examples/sample.docx`` .. ``examples/sample.pdf``.
(Legacy ``.doc``/``.ppt``/``.xls`` and scanned PDFs fall back to plain text.)

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch the GGUFs first (LFM3-1.7B, GLiDE)
   ./scripts/build.sh                       # compile qnx-tui (LFM) + xman (LFM3-1.7B)
   ./scripts/build.sh --app xman            # just the app
   ./scripts/build.sh --model LFM|GLiDE     # the smoke test's baked model (default LFM)

Each binary is statically linked and runs exclusively for QNX by design. ``xman``'s model is LFM3-1.7B. Deploy keeps ``xman`` on the guest (``QNX_APPS``, default ``xman``).

Views
-----

Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry file plus partials (e.g. an app's ``*_status.html``), composed in Zig.

Besides the structural tags (``box``, ``column``, ``row``, ``text``, ``spacer``), any other tag is a termcn component resolved by the ``interface`` registry, e.g. ``<Badge variant="success">Active</Badge>``. The component gallery, per-component HTML examples, and the coverage list live in ``apps/README.md`` and ``apps/examples/``.


Guest image
-------------

The IFS and root disk carry the QNX 8.0 SDP, which is licensed to my machine only, and live in
``$QNX_ROOT/guest/output`` (``ifs-jv-net.bin``, ``disk-qemu``, ``qemu-virt.bios``). Build them
locally against your own version of the SDP (the vendored board is ``libraries/bsp-qemu-virt``; it
exists because the SDP ships no aarch64 QEMU startup). The guest SSH key is
``$QNX_ROOT/key/qemu-key``.

Guest SSH
-----------

.. code-block:: sh

   ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1

QEMU patched to run QNX
------------------------

QEMU itself is patched (``qemu-hvf-isv0.patch``, HVF data aborts with no ISV) and shipped as a
single Homebrew-free binary on GHCR. ``build.sh`` pulls it automatically; normal users need nothing
else.

``qemu.sh`` is the maintainer escape hatch: it rebuilds the patched binary from source (needs
``brew install meson ninja`` plus glib/pixman headers) and can republish it. Both need
``brew install oras`` (and a GHCR token with ``write:packages`` to publish).

.. code-block:: sh

   ./scripts/qemu.sh             # rebuild the patched QEMU (QEMU_STATIC=1: no Homebrew at runtime)
   ./scripts/qemu.sh --publish   # push it to GHCR

Attribution
-----------

``xman`` runs ``LiquidAI/LFM3-1.7B`` (LFM Open License v1.0). The optional
fine-tuning dataset is derived from the QNX SDP 8.0 Utilities Reference, which is
© BlackBerry Limited; see ``python/dataset/`` for how it is built and attributed.

License
-------

MIT — see ``LICENSE``.
