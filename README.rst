qnx-tui
=======

An interactive terminal framework for **QNX 8.0 aarch64le** that bakes in real intelligence for custom processing.
We support both standard autoregressive LLMs and System One (pure decision) models in order for you to build your own apps.
Intelligence is baked in through GGML and our custom inference library using GGUF quantized models, licenses and attribution included.

Use plain HTML with our own Zig DSL to build a declarative User Interface to use on the terminal.

✨ Originally built for the QNX Hackathon c.2026


Samples
--------
We build several interactive applications to demonstrate our framework on QEMU running on Macbook Pro.

===========  ==================================================  =======
App          What it is                                           LLM
===========  ==================================================  =======
``swatcat``  file viewer (+ ``--doc``, ``--tui``)                  LFM
``oxtail``   log tailer + action taker (``--csv``)                Qwen
``decide``   structured decision, JSON request / response         GLiDE
===========  ==================================================  =======

``qnx-tui`` itself is just a smoke test: it loads the baked model, runs one generation and exits. Each app showcases its own functionality.

Run
---

.. code-block:: sh

   ./scripts/setup.sh                       # once per reboot: colima + qnx-qsc + boot the guest
   ./scripts/build.sh                       # cross-build the smoke test + both apps

   ./scripts/run.sh                         # qnx-tui: LLM smoke test
   ./scripts/run.sh --prompt "hello"        # qnx-tui: LLM answers to the prompt

   ./scripts/run.sh oxtail  --csv data.csv            # oxtail: width-aligned table
   ./scripts/run.sh oxtail  --slog2                   # oxtail: live QNX slog2 records
   ./scripts/run.sh oxtail  --follow /tmp/log         # oxtail: tail a file live
   printf 'log line\n' | ./scripts/run.sh oxtail      # oxtail: tail a pipe
   ./scripts/run.sh oxtail -- ps -A             # oxtail: tail a command
   ./scripts/run.sh swatcat FILE                # swatcat: cat-like viewer shell for a single file
   ./scripts/run.sh swatcat --doc file.md        # swatcat: cat a markdown document to the terminal
   ./scripts/run.sh swatcat --tui               # swatcat: interaction harness (keys + clicks)

   echo '{"state":"…","questions":{"q":{"type":"choice","criteria":{…}}}}' \
     | ./scripts/run.sh decide             # decide: JSON in -> JSON probs

   # Basically -> Input: a file, `-` (stdin), `-- CMD ...`, or a pipe. Output: an ANSI frame on a terminal

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch all GGUFs first
   ./scripts/build.sh                       # qnx-tui (LFM) + oxtail (Qwen) + swatcat (LFM) + decide (GLiDE)
   ./scripts/build.sh --app oxtail          # just one app
   ./scripts/build.sh --model LFM|Qwen      # the smoke test's baked model (default LFM)

Each binary is statically linked and runs exclusively for QNX by design. An app's model is fixed (``swatcat``=LFM, ``oxtail``=Qwen).

Views
-----

Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry file plus partials (e.g. an app's ``*_status.html``), composed in Zig.


Guest image
-------------

The IFS and root disk carry the QNX 8.0 SDP, which is licensed to my machine only. Build it locally using the script with your own version of SDP, once (the vendored board is
``libraries/bsp-qemu-virt``; it exists because the SDP ships no aarch64 QEMU startup).

``--ssh-ident`` must be the public key matching the private key ``run.sh`` uses (``$QNX_ROOT/key/qemu-key``).

Guest SSH
-----------

.. code-block:: sh

   ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1

QEMU patched to run QNX
------------------------

QEMU itself is patched (``qemu-hvf-isv0.patch``, HVF data aborts with no ISV) and can be shipped as a single Homebrew-free binary on GHCR. Building it needs ``brew install meson ninja`` plus glib/pixman headers:

.. code-block:: sh

   ./scripts/setup.sh --qemu     # build it (QEMU_STATIC=1 default: no Homebrew at runtime)
   ./scripts/consume.sh          # pull, boot, then run the project on the guest

``publish.sh`` and ``consume.sh`` need ``brew install oras`` (and a GHCR token with ``write:packages`` if you want to publish to GHCR)

License
-------

MIT — see ``LICENSE``.
