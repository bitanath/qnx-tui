qnx-tui
=======

A terminal UI/CLI framework for **QNX 8.0 aarch64le**. macOS is only a cross-compile/deploy
host. It ships a reference host plus the apps under ``apps/`` — each a standalone binary with
its own GGUF **baked in**.

Apps
----

===========  =========================================  =======
App          What it is                                 Model
===========  =========================================  =======
``swatcat``  cat-like file viewer (stub)                LFM
``oxtail``   log tailer + action taker (stub)           Qwen
===========  =========================================  =======

Both apps are **stubs**: the shell (views + baked model) builds and runs; the real
behaviour is left as ``TODO`` in ``apps/<name>/<name>.zig``.

Run
---

.. code-block:: sh

   ./scripts/setup.sh                       # once per reboot: colima + qnx-qsc + boot the guest
   ./scripts/build.sh                       # cross-build the framework host + both apps

   ./scripts/run.sh --prompt "hello"        # framework host: model answer
   ./scripts/run.sh --csv  data.csv         # framework host: table
   ./scripts/run.sh --doc  file.md          # framework host: markdown
   ./scripts/run.sh --tui                   # framework host: interaction harness (no model)

   ./scripts/run.sh oxtail  [args...]       # oxtail app
   ./scripts/run.sh swatcat [args...]       # swatcat app

   # host flags: --prompt TEXT --csv FILE --doc FILE --tui --model PATH --stream

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch both GGUFs first
   ./scripts/build.sh                       # framework (LFM) + oxtail (Qwen) + swatcat (LFM)
   ./scripts/build.sh --app oxtail          # just one app
   ./scripts/build.sh --model LFM|Qwen      # framework host's baked model (default LFM)

Each binary is self-contained: the GGUF is appended (``ELTHBLOB`` trailer), so nothing else is
deployed. An app's model is fixed (``swatcat``=LFM, ``oxtail``=Qwen).

Views
-----

Layouts are authored in HTML (``interface/views/*.html`` for the host, ``apps/<name>/*.html``
for each app) and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per
file; a view can be split into an entry file plus partials, composed in Zig.

Test
----

.. code-block:: sh

   ./tests/test.sh
   ./tests/interactive.sh 60 '1t3rq'

Guest
-----

.. code-block:: sh

   ssh -i ~/.qnx_workspace/qemu-key -p 2222 root@127.0.0.1

License
-------

MIT — see ``LICENSE``.
