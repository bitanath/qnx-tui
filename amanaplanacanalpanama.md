# Porting Queen to QNX — current state

> **QNX aarch64le only.** macOS is a cross-compile host. Nothing is verified unless it ran on the
> guest. Last updated: 2026-11-19

## Rules

1. Every test runs on the QEMU QNX aarch64 guest via `./tests/test.sh`.
2. Nothing is built for macOS; `build.sh` emits `aarch64-other` objects and `qcc` links them.
3. Zig has no QNX OS tag and its test runner is broken on `other`, so tests are plain programs with
   manual asserts.
4. `build.sh` wipes what it generated: only `interface/build/bin` and the generated views survive.
5. `run.sh` never builds; `build.sh` never runs.

## Verified on the guest

| Gate | Evidence |
|---|---|
| boot / `qcc` | QNX under QEMU + HVF (`-smp 8 -cpu host`) |
| Zig → QNX | `zig build-obj` → `qcc` link → runs |
| ABI | exact vs `qcc` (stat/mutex/cond/dirent, offsets/align) |
| elthur | LFM3-1.7B and Qwen3.5-4B generate |
| OpenTUI | compiles, links and renders |
| components | 30 render (`tests/test.sh` → `render.zig`) |

## Benchmarks

`QNX_TUI_STATS=1 ./scripts/run.sh --prompt …` prints prefill (time to first token) / decode and the
comptime kernels the binary got. Baked binaries, 8 vCPU / 10 GB: a 319-token prompt, an 891-token
prompt, then a ~250-token generation.

| Model | prefill (tok/s) | decode (tok/s) |
|---|---|---|
| LFM3-1.7B-Q5_K_M | ~120 / ~110 / ~104 | ~39 / ~37 / ~42 |
| Qwen3.5-4B-Q5_K_M | ~46 / ~42 / ~38 | ~14 / ~13 / ~14 |

The kernels are a build flag: a bare `aarch64-other` is `generic`, so `dotprod`/`i8mm`/`fullfp16`
are all off and only the portable fallbacks compile (~3× slower prefill). `build.sh` passes
`-mcpu=generic+dotprod+i8mm+fullfp16`; `QNX_TUI_MCPU` overrides it.

## Layout

- **`apps/`** — the two standalone tools, each a self-contained binary with its own GGUF baked in:
  `swatcat` (file viewer, **LFM**; `--doc` markdown + `--tui` interactive harness) and `oxtail`
  (log tailer + action taker, **Qwen**; `--csv` table). Views live in `apps/<name>/views/*.html`.
  Both are **stubs** — the shell, render modes and model all work; the real behaviour is `TODO`
  in `apps/<name>/<name>.zig`.
- **`interface/app/`** — `main` (the framework **smoke test**: loads the baked model, runs one
  generation, exits), `kits` (the shared app kit: logging, token sink + stats, model bootstrap,
  and stdin/file/`-- CMD` input sources + framed/plain output), `llms` (elthur streaming wrapper),
  `dsl` (substrate over OpenTUI), `transpiler` (`.html` → Zig), `session` (the `--tui` harness,
  shared with swatcat), `scene`, `terminal` (all are named modules so an app under `apps/` can use
  them).
- **`interface/agents/`** — the engine, **9 files, LFM/Qwen-only**: `index` (C ABI), `constants`
  (types/config + logging/time), `accelerator` (own-exe/GGUF mapping, threads, streaming `Session`),
  `ops` (GGUF parse + weight load), `tfm` (forward pass), `genny` (generation + tokenizers/chat),
  `decisions` (System One scoring), `mats` (matmul + integer GEMM + i8mm), `dequant` (dequant +
  row/vec dots). Only `lfm3`, `qwen35` and `modern-bert` load; any other architecture is rejected.
- **`interface/components/`** (22) and **`interface/layout/`** (16) — hand-written Zig;
  **`interface/theme/`** — 6 palettes.
- **`libraries/`** — `opentui` (vendored native), `qnx` (libc paths, translate-c output, shims,
  build opts), `bsp-qemu-virt`, `zig-lib` (provisioned per build, never committed).
- **Views**: one root element per `.html`; a view may be split into an entry file plus partials, each
  transpiled to a `build(g, parent, index, a, args, views)` and composed in Zig by index.
- **Binaries**: the GGUF is **appended** to each (`qnx-tui`, `oxtail`, `swatcat`; 80-byte `ELTHBLOB`
  trailer, Queen's format); `accelerator.zig` mmaps it from `/proc/self/exefile`.
  `$ELTHUR_MODEL` / `--model` override. `build.sh` uses a small `OT_CORE` module set for the apps
  (Zig rejects a declared-but-unreached module) and the full `OT` for the host + render test.
- Regression method: greedy output is compared **byte-for-byte** against the pre-refactor golden,
  plus the speed check. A build without the CPU features can't look merely "a bit slow".

## Remaining

- **Apps are stubs**: implement oxtail's tail loop / rule matching / action dispatch and swatcat's
  read / page / scroll (both marked `TODO` in `apps/<name>/<name>.zig`).
- Event loop: bracketed paste, resize (`SIGWINCH`), and a signal handler so an external SIGTERM
  still restores the terminal.
- `tui.html` is hardcoded, lets add functionality.
- The transpiler covers layout only — no component tags, no `if`/`for`, no `<include>` (partials
  are composed in Zig).
- Gotchas: guest stacks are small (big-stack thread); deploy is decided by a guest size+mtime stamp
  (`/tmp/.<tool>_id`), not a hash; HVF needs the patched QEMU (`scripts/setup.sh --qemu`); a `--doc`
  longer than the terminal is clipped (no scrolling).
