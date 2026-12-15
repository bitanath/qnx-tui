qnx-tui
=======

An interactive applications framework layer for **QNX 8.0** that bakes in real GGUF based VLM/LLM intelligence for custom image or text processing. This unlocks **several opportunities** for **Agentic QNX applications** that would otherwise need to heuristically analyse data. Our inference framework is QNX specific and CPU only but also CPU agnostic, so while we test on an qemu-aarch64 using QEMU, the code is written in Zig and can cross compile cpu architectures without many changes.

**AI Usage** While most of the code have been written using AI assistance all of this Readme and the Agents Instructions was written by humans.

We support **both standard autoregressive LLMs and System One (pure decision) models** in order for you to build your own apps on our framework, with a couple of ``examples provided in apps/``. xman uses a supervised **linear decision head** grafted onto **Qwen3.5-2B**: the same GGUF still generates text, while command selection scores candidates grounded by deterministic retrieval. This bounds the candidate set but does not guarantee correct selections; deployment is gated on comparison with GLiDE.

Use *plain HTML* with our own *Zig DSL* to build a *Declarative User Interface* to use on the terminal or as an App inside QNX. Use *Zig + qnx-patch* in order to patch the Zig stdlib for QNX compatibility. NOTE: Zig already mostly supports a QNX target using the ``-other`` we just add the ``.other`` case to almost every switch in the std. The only notable fixes are in ``rusage`` and ``timeval`` that basically now follows QNX timestamp reporting in int64 instead of int32.

✨ Originally built for the QNX Hackathon c.2026

Hook up your agentic console
-----------------------------
Check out `AGENTS.md`_ for an agent overview on how to develop using the TUI framework. For the skills you can use `SKILLS.md`_ and add it to your favorite harness or console or directly provide the document to your agent. Currently we only support Qwen 3.5 and LFM 2.5/3 architectures for LLMs and Falcon Perception for VLM, and although more support is planned in the coming time but not committed to.

Samples and How to Build
-------------------------

We build two interactive applications, one for Textual Intelligence and one for Visual Intelligence the  to demonstrate the QNX framework, running on QEMU on a Macbook Pro.

============  ========================================================================  =========================
App           What it is                                                                 Model
============  ========================================================================  =========================
``xman``      look up QNX specific utilities neatly formatted in Markdown                 Qwen3.5-2B (+decision head)
``cyclops``   Camera GUI with message passing alerts into ``slog2``                      Falcon-Perception-0.6B
============  ========================================================================  =========================

``qnx-tui`` itself is just a framework. You can use it to build apps using the below components library. Check out `apps/`_ to view our built examples and `scripts/build.sh`_ and `tests/desktop.sh`_ to run our apps. Use `scripts/qemu.sh` in order to build QEMU from scratch, which is needed to develop on MacOS with Apple Hypervisor that allows for hardware acceleration.

Build & run once QEMU is up
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   ./scripts/build.sh         # optionally --app cyclops or --app xman
   ./tests/desktop.sh         # boot the GL desktop (VNC) with the binaries copied in
   ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1
   cyclops                       # then type an instruction
   xman                           # then type an instruction

``tests/desktop.sh`` calls ``apps/cyclops/install/install.sh`` and also copies the xman executable on every boot. This deploys the Cyclops icon and starts the virtual-camera ``sensor`` stack with XMan accessible from the terminal and Cyclops launchable from the desktop immediately.


Component gallery
-----------------

Click a screenshot to view the declarative HTML source for that example. You can find more examples in `apps/examples`_ The DSL for the components can be inspected under `interface/components`_

.. |directory-tree| image:: apps/examples/screenshots/directory-tree.png
   :target: apps/examples/directory-tree.html
   :alt: Directory Tree example
   :width: 180px

.. |file-change| image:: apps/examples/screenshots/file-change.png
   :target: apps/examples/file-change.html
   :alt: File change example
   :width: 180px

.. |bar-chart| image:: apps/examples/screenshots/bar-chart.png
   :target: apps/examples/bar-chart.html
   :alt: Bar Chart component example
   :width: 180px

.. |chat-thread| image:: apps/examples/screenshots/chat-thread.png
   :target: apps/examples/chat-thread.html
   :alt: Chat thread example
   :width: 180px

.. |token-usage| image:: apps/examples/screenshots/token-usage.png
   :target: apps/examples/token-usage.html
   :alt: Token usage example
   :width: 180px

.. |table| image:: apps/examples/screenshots/table.png
   :target: apps/examples/table.html
   :alt: Table component example
   :width: 180px

.. |heatmap| image:: apps/examples/screenshots/heatmap.png
   :target: apps/examples/heatmap.html
   :alt: Heat map example
   :width: 180px

.. |radar| image:: apps/examples/screenshots/dither-radar-chart.png
   :target: apps/examples/dither-radar-chart.html
   :alt: Dither radar chart example
   :width: 180px

.. |line-chart| image:: apps/examples/screenshots/line-chart.png
   :target: apps/examples/line-chart.html
   :alt: Line Chart example
   :width: 180px

.. |pie-chart| image:: apps/examples/screenshots/pie-chart.png
   :target: apps/examples/pie-chart.html
   :alt: Pie Chart example
   :width: 180px


+------------------+----------------+---------------+
| |directory-tree| | |file-change|  | |bar-chart|   |
+------------------+----------------+---------------+
| |token-usage|    | |table|        | |heatmap|     |
+------------------+----------------+---------------+
| |radar|          | |line-chart|   | |pie-chart|   |
+------------------+----------------+---------------+

We try to cover nearly all standard components available on `termcn.dev <https://www.termcn.dev>`_ for Ink or Opentui based TUIs. You can also create a new component if you are dissatisfied with these options, the detailed steps are available at `AGENTS.md <./AGENTS.md>`_


Actual Use Cases - Open Vocabulary Automotive Detection AND Open Vocabulary Developer Documentation
------------------------------------------------------------------------------------------------------
As described in the samples above, we use our framework to attempt to solve *two real hard problems* that are *specific to the usage of QNX OS*. These hard problems can be elucidated as follows:-

* Easy to build tools like ``YOLO`` or ``man`` when detection surface is known, but much harder to frame an actual free text user intent as detection or retrieval problem
   - Vocabulary is infinite and non injective, i.e. ``YOLO`` trained on ``**red cars**`` will fail on ``**red BMW**``
   - Similarly textual intent is often imprecise i.e. ``list directories by size`` humanly would result in ``ls -lhS`` but AI might treat as ``du -h``
* Small LLMs and VLMs (often around the 1B - 3B parameter mark) are especially good at solving these targeted but ambiguous problems
* We target the **generic solution** over a specific solution, i.e. we believe a detector that identifies both *red BMW* and *crimson car* wins over a generic cars detector.

To this end, and in a non-contrived manner we load our apps into QNX 8.0 with QNX Everywhere desktop that can be run over VNC on our patched QEMU with hardware acceleration demoing these products over a VNC instance.

Cyclops
~~~~~~~~

``cyclops`` is a **generic open-vocabulary camera app** for the QNX desktop. It is a **camera** pipeline in which frames arrive through the QNX Sensor Framework / Camera Library and **writes alerts to slog2** and **displays through a QNX Screen window** on the desktop (VNC).

Some examples of freeform text inputs:
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
* Detect all cars -> Draws object detecton boxes with all cars marked
* Show only red cars -> Draws object detecton boxes with only red cars marked
* Highlight red BMW -> Draws object detecton boxes only around the red BMW
* Alert me on bike in car lane -> Passes SLOG NOTICE to slog2 with Bike in Car Lane and Draws object detection box around the bike

Execution Pipeline Diagram
^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: text

   camera (external_camera / USB UVC) ──┐
                                        ├─▶ QNX Sensor Framework ─▶ libcam ─▶ cyclops ────────────────┐
   virtual camera (file_camera MOV) ─────┘                                                             │
                                                                                                      ▼
      typed instruction ─▶ LFM3-1.7B (parse JSON) ─▶ Falcon-Perception (detect) ─▶ Nano (tracker) ─▶ Screen window
                                                            └─▶ slog2 alert

The demo plays a video as a ``file_camera`` sensor unit. Real cameras are unit types in the sensor config (``external_camera`` / USB UVC); the demo uses a **virtual camera** — a ``file_camera`` sensor unit playing a **640x360 @ 24fps raw ``argb`` MOV** of some cars and a couple of bikes in the car lane.

**Video Attribution** : `pixabay.com (Various Photography) <https://pixabay.com/videos/car-highway-traffic-vehicle-2165/>`_


Performance you should know about
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
The performance figures are recorded on a Macbook pro with Apple Silicon and are CPU only. Note for most cases we are competitive with the industry standard llama cpp despite running on QEMU with HVF rather than native. Also note that for detection we use Falcon Perception unquantized in FP16 precision while LFM is used mixed bit quantized Q5_K_M.


+-------------------+---------------------+----------------------+
| Benchmark         | qnx-tui             | llama.cpp (CPU only) |
+===================+=====================+======================+
| Falcon Perception | 0.5 fps             | 1.1 fps              |
+-------------------+---------------------+----------------------+
| Qwen 3.5-4B       | 106 tok/s prefill   | 114 tok/s prefill    |
|                   | 27.2 tok/s decode   | 29.3 tok/s decode    |
+-------------------+---------------------+----------------------+
| LFM 2.6B          | 178.3 tok/s prefill | 177.2 tok/s prefill  |
|                   | 45.6 tok/s decode   | 57.4 tok/s decode    |
+-------------------+---------------------+----------------------+
| LFM 1.7B          | 259.9 tok/s prefill | 297.3 tok/s prefill  |
|                   | 73.2 tok/s decode   | 84.4 tok/s decode    |
+-------------------+---------------------+----------------------+


LFM 1.7B is a small language model that parses the user intent into alert/display/keywords to pass on to the detector. Since QNX is a real time OS we use Nano Tracker to track detected boxes in real-time (30 fps) while Falcon-Perception-0.6B (0.5 fps) runs in the background for the next detection.

Downstream actions
^^^^^^^^^^^^^^^^^^^
The display highlights both single turn detections and continuous tracking but only for those boxes that have been asked for in free text.

When the action is ``alert`` and a detection for the current query returns at least one box, cyclops writes a **NOTICE (severity 4)** to the slog2 buffer set named ``cyclops``.


TODO: XMan
~~~~~~~~~~~
``xman`` is an **open-vocabulary man page terminal utility** for QNX specific utilities. It intelligently understands a user question and uses **deterministic AI** as a **System One model** and **is a Terminal Utility** which unlike Cyclops, XMan runs entirely in the terminal (``st`` over VNC, or ``SSH``) without a QNX Screen window with diagnostics to ``slog2``.

NOTE: It works with both ``"quote escaped"`` and ``freeform`` command line parameters, with exceptions thrown for non quote escaped hash bang like characters like ``!`` etc that cannot be process as a system argv. Only the top alias is taken for a parameter for example if ``-s`` and ``-S`` do the same thing then ``-s`` is always returned.

Some examples of freeform text inputs to xman
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
* ``xman "How do I list hidden directories and files?"`` -> Outputs a neatly formatted man page for ``ls -al``
* ``xman how to livestream monitor system logs`` -> Outputs a neatly formatted man page for ``slog2info -w``
* ``xman long.csv`` -> Paginated and Formatted markdown table with the csv contents
* ``xman example.pdf`` -> Text content of the pdf, paginated by the document pages

Execution Pipeline Diagram
^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: text

   xman FILE (text · code · markdown) ──────┐
                                            │
   xman FILE.csv · .tsv ────────────────────┤─▶ classify ─▶ syntax highlight ─▶ pager ─▶ st / SSH
   xman FILE (.docx .pptx .xlsx .odt .epub ─┤           ├─▶ table_format ──────────▶ pager
        .pdf .rtf) ─────────────────────────┘           └─▶ extract text ─▶ Markdown ─▶ pager

   xman "freeform text" ─┐
                         ├─▶ cmds DB ─▶ retrieve (K=8) ─▶ Qwen3.5-2B (linear head choose) ─▶ option gate ─▶ compose ──────────▶ pager
   xman <utility> ───────┤                                 └─▶ not convinced ─▶ man page + ⚠ Alert ─▶ pager
                         └─▶ exact utility name ─▶ man page (fast path, no model) ────────────────────────────▶ pager

``xman FILE`` is a *viewer*: it reads up to 8 MB, classifies the bytes, and renders through the pager — magic-byte extraction for containers (``.docx .pptx .xlsx .odt .epub .pdf .rtf``), an aligned table for ``.csv`` OR ``.tsv``, and syntax highlighting for *text/code/Markdown*. When stdout is piped it is just a byte-exact ``cat``. ``xman "<command>"`` is a *lookup*: a deterministic retrieval shortlist over the baked QNX utility database, arbitrated by **Qwen3.5-2B** with a grafted **linear decision head**. Pressing Enter drops the chosen command at the shell prompt.

Ctrl+T opens the language selector for command help, plain/Markdown files and extracted documents. Translation sends the full displayed page off the render thread with policy-specific instructions to preserve command flags and document structure; selecting English restores the original. Inputs are bounded to 12,000 bytes and the actual 4096-token context with 1024 tokens reserved for output; truncated, failed or stale results retain the original. Large-document chunking is not implemented. ``--model PATH`` overrides ``QNX_AGENT_MODEL_QWEN``; ``QNX_XMAN_MODEL`` is the build-time path to the frozen graft. Download it with ``./scripts/download.sh QWEN``, build with ``./scripts/build.sh --app xman``, and install only xman on the running guest with ``./tests/desktop.sh --install-xman`` (no QEMU/Cyclops restart).

See ``python/plato-key/README.md`` and the model card for methodology and licensing: the derived readout is under Fastino Community License, while unchanged Qwen components retain Apache-2.0.

**Utilities Documentation** : `qnx.com (QNX SDP Utilities Reference) <https://www.qnx.com/developers/docs/8.0/com.qnx.doc.neutrino.utilities/topic/about.html>`_

Vendored third-party libraries and local patches
------------------------------------------------

``libraries/opentui/packages/native/src/vendor`` (OpenTUI inspired), plus the built QEMU and the ``libraries/bsp-qemu-virt`` board. Full pins and upstream/patched SHA-256s are declared in ``update.sh``, ``update-zig-deps.sh`` and ``scripts/build-ffmpeg.ts``.

.. list-table::
   :header-rows: 1
   :widths: 20 12 16 52

   * - Component
     - Pin
     - License
     - Local changes
   * - **Wuffs** ``src/vendor/wuffs``
     - ``ec71f9c6d8``
     - Apache-2.0
     - unmodified; base, Adler-32, CRC-32, Deflate, zlib, LZW, PNG, GIF modules only
   * - **libwebp** ``src/vendor/libwebp``
     - 1.6.0
     - BSD-3-Clause
     - unmodified; decoder subset per ``FILES`` (encoders, muxers, tools excluded)
   * - **stb_image_resize2** ``src/vendor/stb``
     - ``904aa67e1e``
     - MIT/public domain
     - ``stb_image_resize2-alignment.patch``: ``memcpy`` for unaligned coefficient copies
   * - **stb_image.h** ``src/vendor/stb``
     - ``f0569113c9``
     - MIT/public domain
     - ``stb_image-strict-jpeg.patch``: adds ``STBI_STRICT_JPEG``; JPEG decoder only
   * - **Little CMS** ``src/vendor/lcms2``
     - 2.19.1
     - MIT
     - unmodified; core per ``FILES`` (utilities, tests, GPL plugins excluded)
   * - **FFmpeg** (built; ``src/video-shim.c``)
     - 9.0.2
     - LGPL-2.1-or-later
     - unmodified; decode-only static (MOV/MP4, H.264, AAC, swscale, swresample; VideoToolbox behind ``OPENTUI_EXPERIMENTAL_VIDEO_HWACCEL=1``); links zlib 1.3.2 (zlib), NASM 3.02 build-host only
   * - **Ghostty** ``zig-deps.tar.gz``
     - ``aeda37b305``
     - MIT
     - ``ghostty-shared-deps`` (drop unused GUI frame data); ``ghostty-zig-0.17`` (Zig 0.17 rejects only); drop when pin ≥ ``3d07ef9``
   * - **uucode** ``zig-deps.tar.gz``
     - ``d500967`` / ``ea62149``
     - MIT
     - unmodified Zig 0.17 ports (opentui/ghostty copies; identical Unicode data)
   * - **Yoga** ``zig-deps.tar.gz``
     - ``41118bd3a8``
     - MIT
     - 11 layout/cache patches: error-boundary, cache-rounding, node-reuse, absolute-edge-rounding, finite-percent, measure-height-cap, cache-margin, measure-cache-bounds, cache-owner-size, list-layout, hidden-dirty (``zig-deps/*.patch``)
   * - **miniaudio** ``src/vendor/miniaudio``
     - v0.11.22
     - public domain/MIT-0
     - unmodified
   * - **QEMU** (built; ``scripts/qemu.sh``)
     - 8.2.2
     - GPL-2.0
     - ``qemu-hvf-isv0`` (emulate ``ISV=0`` MMIO aborts for QNX GICv3 under HVF); ``qemu-egl-macos`` (``qemu_egl_init_dpy_mac()`` for ``-display egl-headless``); companion ``libepoxy-apple-egl`` (EGL on ``__APPLE__``)
   * - **qemu-virt BSP** ``libraries/bsp-qemu-virt``
     - ``joexue/qemu-virt``
     - MIT, © 2024 Joe Xue
     - ``smp.c``: PSCI startup for ``-smp > 1``; ``gic_v3.c``: GICC callout only when a GICC base exists
   * - **xman command DB** ``python/fixtures/dataset_qnx_commands.json``
     - —
     - Derived from the QNX SDP 8.0 Utilities Reference, © BlackBerry Limited
     - help and syntax stored as derived Markdown, not page reproductions

.. note::

   The QNX 8.0 SDP is licensed to myself only, so you must build the project locally against your own SDP (outputs to ``$QNX_ROOT/guest/output``). Some patches touch further non-vendored sources like ``st-truecolor.patch`` adds 24-bit direct colour to ``st`` to allow our ``set_colour()`` and ``st-link-order.patch`` links the
   staged cairo/fontconfig ahead of the SDP's, also ``zig-qnx.patch`` adds QNX support to the Zig stdlib. All are applied by ``scripts/build.sh`` — it cross-builds ``st`` and patches the Zig std (into ``libraries/zig-lib``).


Models and Attributed Licenses
-------------------------------

The models are converted to GGUF by me where unavailable and inferenced using the self written Zig framework. We follow the original licenses of the models, with this inference and application code being licensed under Apache 2.0 as specified in the `LICENSE file <./LICENSE>`_

+--------------------------------+----------------------------------------+--------------------------------------+----------------------------------+
| Model                          | GGUF / weights                         | Upstream model                       | License                          |
+================================+========================================+======================================+==================================+
| ``LFM3-1.7B`` (Q5_K_M) — LLM   | `LFM3-1.7B GGUF`_                      | `LFM3-1.7B`_                         | `LFM Open License v1.0`_         |
| cyclops intent parse           |                                        |                                      |                                  |
+--------------------------------+----------------------------------------+--------------------------------------+----------------------------------+
| ``xman Qwen decision graft``   | Q5_K_M backbone + corrected F32        | Qwen3.5-2B (Alibaba Cloud),          | Qwen: Apache-2.0;                |
| (``cls.output.weight``)        | head (``python/plato-key/``)           | Unsloth quantization, Fastino GLiDE  | derived head: Fastino            |
|                                |                                        | readout initialization               | Community License                |
|                                |                                        |                                      | (see python/plato-key/README.md) |
+--------------------------------+----------------------------------------+--------------------------------------+----------------------------------+
| ``Falcon-Perception-0.6B``     | `Falcon-Perception GGUF`_              | `Falcon-Perception-0.6B`_            | `Falcon-LLM License`_            |
| (F16) — open-vocabulary        |                                        |                                      |                                  |
| detector for cyclops           |                                        |                                      |                                  |
+--------------------------------+----------------------------------------+--------------------------------------+----------------------------------+
| ``NanoTrack V3`` — real-time   | ``nanotrack_v3.bin``                   | `NanoTrack`_                         | `Apache-2.0`_                    |
| tracker for cyclops            | (``python/nanotrack/``)                |                                      |                                  |
+--------------------------------+----------------------------------------+--------------------------------------+----------------------------------+

.. _LFM3-1.7B GGUF: https://huggingface.co/LiquidAI/LFM3-1.7B-GGUF
.. _LFM3-1.7B: https://huggingface.co/LiquidAI/LFM3-1.7B
.. _LFM Open License v1.0: https://huggingface.co/LiquidAI/LFM3-1.7B/blob/main/LICENSE
.. _Falcon-Perception GGUF: https://huggingface.co/justacoderwhocodes/Falcon-Perception-0.6B-GGUF
.. _Falcon-Perception-0.6B: https://huggingface.co/tiiuae/Falcon-Perception-0.6B
.. _Falcon-LLM License: https://huggingface.co/tiiuae/Falcon-Perception-0.6B/blob/main/LICENSE
.. _NanoTrack: https://github.com/HonglinChu/NanoTrack
.. _Apache-2.0: https://www.apache.org/licenses/LICENSE-2.0

.. _AGENTS.md: ./AGENTS.md
.. _SKILLS.md: ./SKILLS.md
.. _apps/: ./apps
.. _apps/examples: ./apps/examples
.. _interface/components: ./interface/components
.. _scripts/build.sh: ./scripts/build.sh
.. _tests/desktop.sh: ./tests/desktop.sh
