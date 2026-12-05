qnx-tui
=======

An interactive terminal framework for **QNX 8.0 aarch64le** that bakes in real intelligence for custom processing on the terminal.
This unlocks **several opportunities** for QNX commands on resources and message passing that would otherwise need to be heuristically analysed.

We support both standard autoregressive LLMs and System One (pure decision) models in order for you to build your own apps on our framework, with several ``examples provided in apps/``. Intelligence is baked in through GGML and our custom inference library using GGUF quantized models, licenses and attribution included.

Use plain HTML with our own Zig DSL to build a declarative User Interface to use on the terminal.

✨ Originally built for the QNX Hackathon c.2026


Samples
--------
We build several interactive applications to demonstrate our framework on QEMU running on Macbook Pro.

===========  ==================================================  =======
App          What it is                                           LLM
===========  ==================================================  =======
``swatcat``  file viewer (+ ``--doc``, ``--tui``)                  Qwen
``oxtail``   log tailer + action taker (``--csv``)                Qwen
``decide``   structured decision, JSON request / response         GLiDE
===========  ==================================================  =======

``qnx-tui`` itself is just a smoke test: it loads the baked model, runs one generation and exits. Each app showcases its own functionality.

Run
---

.. code-block:: sh

   ./scripts/build.sh                       # cross-build (uses the qnx-qsc container)
   ./tests/run.sh                           # boot the target if needed, deploy, interactive shell
   ./tests/run.sh --selftest                # same, then the self-test + app tests

Inside that shell the apps are on `PATH`, and the example files are in `./examples`:

.. code-block:: sh

   swatcat examples/hello.py               # cat with syntax colours + paging (↑↓ ←→ q)
   swatcat examples/planets.csv            # CSV/TSV rendered as an aligned table
   swatcat examples/sample.docx            # documents -> readable text (see below)
   swatcat --summary examples/sample.pdf   # extract + summarise a document (LLM)
   swatcat --summary examples/hello.py     # summarise a document (LLM)
   swatcat --line-number --header FILE     # optional gutter + file/lang header
   swatcat --doc NOTES.md                  # render markdown (headings, tables, code)
   swatcat --tui                           # interaction harness (keys + clicks)

   oxtail --slog2                          # live QNX slog2 records
   oxtail --follow /tmp/log                # tail a file live
   printf 'log line\n' | oxtail            # tail a pipe
   oxtail -- ps -A                         # tail a command

   echo '{"state":"…","questions":{"q":{"type":"choice","criteria":{…}}}}' \
     | decide                               # decide: JSON in -> JSON probs

   # Input: a file, `-` (stdin), `-- CMD ...`, or a pipe. Output: an ANSI frame on a terminal.

Documents
---------

``swatcat`` reads document containers and shows their text (read-only):
``.docx .pptx .xlsx .odt .epub .pdf .rtf``. Add ``--summary`` for a plain-language
summary. Examples: ``examples/sample.docx`` .. ``examples/sample.pdf``.
(Legacy ``.doc``/``.ppt``/``.xls`` and scanned PDFs fall back to a resource summary.)

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch all GGUFs first
   ./scripts/build.sh                       # compile qnx-tui (LFM) + oxtail (Qwen) + swatcat (Qwen) + decide (GLiDE)
   ./scripts/build.sh --app oxtail          # just one app
   ./scripts/build.sh --model LFM|Qwen      # the smoke test's baked model (default LFM)

Each binary is statically linked and runs exclusively for QNX by design. An app's model is fixed (``swatcat``=Qwen, ``oxtail``=Qwen). Deploy keeps one tool on the guest (``QNX_APPS``, default ``swatcat``); others are removed.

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

License
-------

MIT — see ``LICENSE``.
