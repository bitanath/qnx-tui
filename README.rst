qnx-tui
=======

A terminal UI/CLI framework for **QNX 8.0 aarch64le**. macOS is only a cross-compile/deploy
host. It ships a small smoke-test binary plus the apps under ``apps/`` — each a standalone
binary with its own GGUF **baked in**.

Apps
----

===========  ==================================================  =======
App          What it is                                          Model
===========  ==================================================  =======
``swatcat``  file viewer (+ ``--doc``, ``--tui``) (stub)          LFM
``oxtail``   log tailer + action taker (``--csv``) (stub)        Qwen
``decide``   structured decision, JSON request / response         GLiDE
===========  ==================================================  =======

The apps are **stubs**: the shell, the render modes and the baked model all work; the real
behaviour is left as ``TODO`` in ``apps/<name>/<name>.zig``. ``decide`` is headless: it reads a
JSON request and writes JSON probabilities (GLiDE by default, KnowLine via ``--model``).

``qnx-tui`` itself is just a smoke test: it loads the baked model, runs one generation and
exits. All the product functionality lives in the apps.

Run
---

.. code-block:: sh

   ./scripts/setup.sh                       # once per reboot: colima + qnx-qsc + boot the guest
   ./scripts/build.sh                       # cross-build the smoke test + both apps

   ./scripts/run.sh                         # qnx-tui: model smoke test
   ./scripts/run.sh --prompt "hello"        # qnx-tui: model answer

   ./scripts/run.sh oxtail  --csv data.csv  # oxtail: width-aligned table
   ./scripts/run.sh oxtail  --prompt "..."  # oxtail: model answer
   printf 'log line\n' | ./scripts/run.sh oxtail        # oxtail: tail a pipe
   ./scripts/run.sh oxtail -- ps -A          # oxtail: tail a command
   ./scripts/run.sh swatcat FILE            # swatcat: viewer shell
   ./scripts/run.sh swatcat --doc file.md   # swatcat: markdown document
   ./scripts/run.sh swatcat --tui           # swatcat: interaction harness (keys + clicks)
   cat file | ./scripts/run.sh swatcat      # swatcat: show a pipe

   echo '{"state":"…","questions":{"q":{"type":"choice","criteria":{…}}}}' \
     | ./scripts/run.sh decide             # decide: JSON in -> JSON probs

   # Input: a file, `-` (stdin), `-- CMD ...`, or a pipe. Output: an ANSI frame on a
   # terminal, plain text when piped.

Build
-----

.. code-block:: sh

   ./scripts/download.sh                    # fetch both GGUFs first
   ./scripts/build.sh                       # qnx-tui (LFM) + oxtail (Qwen) + swatcat (LFM)
   ./scripts/build.sh --app oxtail          # just one app
   ./scripts/build.sh --model LFM|Qwen      # the smoke test's baked model (default LFM)

Each binary is self-contained: the GGUF is appended (``ELTHBLOB`` trailer), so nothing else is
deployed. An app's model is fixed (``swatcat``=LFM, ``oxtail``=Qwen).

Views
-----

Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by
``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry
file plus partials (e.g. an app's ``*_status.html``), composed in Zig.

Test
----

.. code-block:: sh

   ./tests/test.sh
   ./tests/interactive.sh 60 '1t3rq'
   ./tests/pipes.sh

Guest
-----

.. code-block:: sh

   ssh -i ~/qnx/key/qemu-key -p 2222 root@127.0.0.1

License
-------

MIT — see ``LICENSE``.
