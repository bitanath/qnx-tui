qnx-tui
=======

An interactive terminal framework for **QNX 8.0 aarch64le** that bakes in real GGUF based LLM intelligence for custom processing on the terminal.
This unlocks **several opportunities** for QNX commands on resources and message passing that would otherwise need to be heuristically analysed.

We support both standard autoregressive LLMs and System One (pure decision) models in order for you to build your own apps on our framework, with a couple of ``examples provided in apps/``. Intelligence is baked in through GGML and our custom inference library using GGUF quantized models, licenses and attribution included.

Use plain HTML with our own Zig DSL to build a declarative User Interface to use on the terminal or as an App.

✨ Originally built for the QNX Hackathon c.2026


Samples
--------
We build one interactive application to demonstrate the framework, running on QEMU on a Macbook Pro.

============  ========================================================================  ===================
App           What it is                                                               Model
============  ========================================================================  ===================
``xman``      view text/documents; look up QNX commands (GLiDE cascade)               GLiDE-2B
``cyclops``   Falcon Perception camera GUI: open-vocab detection + agentic actions     Falcon-Perception
============  ========================================================================  ===================

``xman`` and ``cyclops`` do not overlap. ``xman`` is the terminal app for viewing
text and documents and for looking up QNX commands; ``cyclops`` is the graphical camera app.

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
``apps/cyclops/vcam.sh``), so no on-target codec is needed. The shipped default feed is
``python/vcam_bike.mov`` (so the *"spot a bike"* example works out of the box); override
it with ``VCAM_MOV=… apps/cyclops/install/install.sh``.

Because inference is slower than the camera (24 fps), detection runs on one frame at a
time while the last boxes are held across the intervening frames. ``cyclops`` is launched
from the desktop home screen's Cyclops icon.

Run Cyclops and an ``xman`` command lookup one at a time; they can't both hold their models
in the guest.

Run
---

.. code-block:: sh

   ./scripts/build.sh                       # cross-build (uses the qnx-qsc container)
   ./tests/desktop.sh                       # boot the QNX desktop and copy xman + cyclops into the guest bin

``desktop.sh`` copies the built ``xman`` and ``cyclops`` binaries into the guest's
``/data/qnxgui/bin`` and puts that folder on the Terminal's ``PATH``, so they run
straight from the Terminal icon:

.. code-block:: sh

   xman FILE                               # view text with syntax colours + paging (q to quit)
   xman FILE.csv                           # CSV/TSV rendered as an aligned table
   xman FILE.docx                          # documents -> readable text (see below)
   xman --doc FILE.pdf                     # force document extraction
   xman --line-number --header FILE        # optional gutter + file/lang header
   xman "list the top processes by cpu"    # look up a QNX command (GLiDE)
   xman --ask "kill a hung process"        # explicit lookup; never runs the command
   cyclops --unit 2                        # camera app (needs the sensor up, see cyclops/README.md)

   # Input: a file (text or .docx/.pptx/.xlsx/.odt/.epub/.pdf/.rtf), or plain text
   # (one quoted phrase, or several words) for a command lookup. Output: an ANSI frame.

Documents
---------

``xman`` reads document containers and shows their text (read-only):
``.docx .pptx .xlsx .odt .epub .pdf .rtf``. Samples: ``apps/examples/download/sample.docx`` ..
``sample.pdf``.
(Legacy ``.doc``/``.ppt``/``.xls`` and scanned PDFs fall back to plain text.)

Build
-----

.. code-block:: sh

   ./scripts/download.sh GLiDE2B            # fetch xman's model (GLiDE-2B)
   ./scripts/build.sh                       # compile qnx-tui (LFM) + xman (GLiDE-2B)
   ./scripts/build.sh --app xman            # just the app
   ./scripts/build.sh --model LFM           # the smoke test's baked model (default LFM)

Each binary is statically linked and runs exclusively for QNX by design. ``xman``'s model is GLiDE-2B (a GLiDE decision model) with the command database baked alongside it. ``desktop.sh`` copies ``xman`` (and ``cyclops``) into the guest's ``/data/qnxgui/bin``.

Views
-----

Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry file plus partials (e.g. an app's ``*_status.html``), composed in Zig.

We try to cover all structural tags (``box``, ``column``, ``row``, ``text``, ``spacer``), and nearly all standard components available in [https://www.termcn.dev](https://www.termcn.dev) .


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

QEMU patched to run QNX with Accelerate on MacOS
-------------------------------------------------

QEMU itself is patched (``qemu-hvf-isv0.patch``, HVF data aborts with no ISV) and shipped as a single Homebrew-free binary on GHCR. ``build.sh`` pulls it automatically; normal users need nothing else.

``qemu.sh`` is the maintainer escape hatch: it rebuilds the patched binary from source (needs
``brew install meson ninja`` plus glib/pixman headers) and can republish it. Both need
``brew install oras`` (and a GHCR token with ``write:packages`` to publish).

.. code-block:: sh

   ./scripts/qemu.sh             # rebuild the patched QEMU (QEMU_STATIC=1: no Homebrew at runtime)
   ./scripts/qemu.sh --publish   # push it to GHCR

Attribution
-----------

``xman`` runs ``GLiDE-2B`` (Fastino Community License; a GLiDE decision model). The
command database and the optional fine-tuning dataset are derived from the QNX SDP 8.0
Utilities Reference, which is © BlackBerry Limited; see ``python/`` for how
they are built and attributed.

License
-------

MIT — see ``LICENSE``.
