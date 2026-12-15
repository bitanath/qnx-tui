---
name: qnx-tui
description: Build QNX 8.0 applications with qnx-tui — declarative HTML/Zig UI, in-process GGUF LLM/decision/VLM inference. Use when authoring apps, components, views, or model integration for qnx-tui.
---

# qnx-tui skill

Condensed, harness-loadable version of `AGENTS.md`. Full detail lives there.

## Target and constraints

- **Target:** QNX 8.0, `aarch64le` — tested on Apple Silicon via QEMU (HVF). Cross-build only, never a native macOS/Linux app build.
- **Toolchain:** Zig **0.17.1**; the SDP + `qnx-qsc` container are used by `scripts/build.sh`.
- **Language:** Zig executable linked for QNX; UI is declarative HTML transpiled to Zig at build time.
- **Models:** GGUF run in-process via `interface/agents/`, baked as blobs into the executable by `scripts/build.sh`; no model server.
- **Concurrency:** keep inference / camera / blocking I/O off the render thread; hand results back to the UI thread and reject stale results with a request/generation ID.

## Create an app (standard way)

0. Clone on macOS Apple Silicon, install **Zig 0.17.1**, run `tests/desktop.sh` (auto-pulls the patched QEMU + guest). Use `scripts/qemu.sh` only to rebuild/re-publish QEMU.
1. Pick a short lowercase name, e.g. `watchtower`.
2. Entry point: `apps/<name>/<name>.zig`.
3. Views: `apps/<name>/views/*.html` (one root element per file; split into entry + partials, compose in Zig).
4. Import only the modules needed: `agents` (models/decisions/Falcon/blobs), `llms` (chat/stream), `dsl`, `views`, `scene`, `components`, `terminal`.
5. Register the app + model in `scripts/build.sh` (see Build wiring).
6. Build QNX (aarch64le by default) and run in the QEMU desktop.
- Reference markup in `apps/examples/*.html`; `apps/examples/kitchen-sink.html` shows every component.
- **Never copy generated files** from `interface/build/` into app source.

## Components

Markup in `apps/<name>/views/*.html` transpiles to Zig under `interface/build/<name>/`, imported through the `views` module.

| Category          | Tags                                                                                                                  |
|-------------------|-----------------------------------------------------------------------------------------------------------------------|
| **Layout**        | `column` `row` `box` `center` `stack` `grid` `columns` `text` `spacer` `divider` `aspect-ratio` `scroll-view`         |
| **Content**       | `big-text` `badge` `tag` `banner` `link` `key-value` `card` `table` `markdown` `wrap-table`                           |
| **Feedback**      | `alert` `toast` `spinner` `progress-bar` `progress-circle` `multi-progress`                                           |
| **Input**         | `text-input` `text-area` `checkbox` `checkbox-group` `radio-group` `model-selector`                                   |
| **Overlay**       | `command-palette` `drawer` `modal` `dialog` `popover` `tooltip` `directory-tree`                                      |
| **Chat**          | `chat-message` `chat-thread` `streaming-text` `thinking-block` `tool-call` `tool-approval` `token-usage`              |
| **Data-viz**      | `bar-chart` `line-chart` `pie-chart` `grouped-bars` `sparkline` `gauge` `heatmap`                                     |
| **Dither Charts** | `dither-area-chart` `dither-bar-chart` `dither-line-chart` `dither-pie-chart` `dither-radar-chart` `dither-sparkline` |
| **Diff**          | `diff-view` `file-change`                                                                                              |


- Names are case-insensitive; unsupported attributes fail transpilation — copy exact attributes from `apps/examples`.
- Dynamic values are `{name}` holes supplied by the generated view's typed `Args` passed to its `build`.
- New component: add `interface/components/<name>.zig` (`pub const Options` + `pub fn build`) and one `eq(tag, "<name>")` arm in `interface/layout/registry.zig`.

## Compose and render

```zig
const dsl = @import("dsl");
const scene = @import("scene");
const views = @import("views");

var ui = try scene.open(allocator, io, .{ .w = 80, .h = 24 });
defer ui.deinit();
const root = try scene.root(&ui.g);
var page = views.main.Views{};
_ = try views.main.build(&ui.g, root, 0, allocator, .{}, &page);

var sink = dsl.MemorySink.init(frame_allocator);
defer sink.deinit();
_ = try ui.g.render(dsl.rgb(0x0a, 0x0a, 0x0a, 0xff), &sink);
const ansi_frame = sink.slice();
```

## Model integration

Three varieties: autoregressive **text** LLMs, **decision** ("System One") models, and open-vocabulary **vision** (Falcon). Supported quantizations: Q5_KM, Q8_0, F16.

- **Text** — `llms.run` with messages/system/generation + a sink whose `emit` receives token/tool-call/done events. Create the model once (`agents.model_create_ex_named(...)`), reuse, free at shutdown. Token chunks are borrowed for the `emit` call; copy to keep. See `PrintSink` (`interface/app/main.zig`) and `CollectSink` (`apps/cyclops/cyclops.zig`).
- **Decision** — `agents.model_decision` scores labelled options from a sentinel-terminated JSON request; `model_decision_score` handles simple prompt/options tasks. xman uses Qwen3.5-2B with a GLiDE-derived `cls.output.weight` head; Plato's Key fitting and graft tooling is in `python/plato-key/`. The Qwen backbone and generation weights are unchanged. Never treat a score as authorization for a dangerous action.
- **Vision** — `agents.cyclops_detect(model, rgb, w, h, query_z, boxes, boxes.len, ...)`. `rgb` is contiguous interleaved **RGB8** (`w*h*3`); the query must be zero-terminated; the caller owns the frame for the whole synchronous call. Set `cyclops_set_max_dim` once. `agents.Box` has normalized `x/y/w/h` + `score`. Pair decision selection with autoregressive generation when a readable explanation is needed, keeping the selected outcome explicit.

## Build wiring and model blobs

In `scripts/build.sh` to add an app:

1. Add the name to `APP_NAMES` and its default model in `app_model()`.
2. Ensure the model has a `model_fields()` entry (or a download path in `tests/lib.sh` / `scripts/download.sh`) so `model.zig` is generated under `interface/build/<name>/`.
3. Add the per-app module `--dep`/`-M` wiring (views auto-transpile when `apps/<name>/views/*.html` exists).
4. Add the app to the link-libraries case if it uses QNX libs (Screen, slog2).
5. Add its baking rule near the end: `bake <app> <gguf>` (one blob, `model_create*` / `QNX_AGENT_MODEL`) or `bake_multi <app> <name> <gguf> ...` (named blobs; load with `model_create_ex_named("name", ...)` / `model_blob("name",&len)`). Keep app name, blob name, rule, and lookup string identical.

## Build, run, validate

```sh
./scripts/download.sh <model>   # LFM, GLiDE2B (legacy/not baked), or FALCON; omit for all
./scripts/build.sh              # default xman + cyclops (or --app <name>)
./tests/desktop.sh              # boot QEMU desktop + install built apps
open vnc://localhost:5900       # password: qnx
```

- Edit **both** `scripts/build.sh` and `tests/desktop.sh` for a new deployable app.
- Before finishing: run the narrowest relevant build/test and report unavailable prerequisites; cover model-load failure, empty/no-match, stale async, allocation/error paths, and UI responsiveness under long inference; don't block the render thread; document new env vars with safe defaults.

## Gotchas

- **Patch, never edit vendored code** — changes live in tracked patches (`src/vendor/stb/patches/*`, `src/vendor/zig-deps/*.patch`, repo-root `*.patch`). Regenerate via `bun run vendor:update:images` / `vendor:update:zig`; `zig-deps.sha256`+`test:native` guard the Zig deps.
- Only `src/image-resize-shim.c` builds with `-fno-sanitize=bounds` (upstream SIMD sRGB pre-array pointer); keep it scoped, never add `pointer-overflow`.
- **FFmpeg is built, not vendored**; one build at a time; Windows hosts can't build it.
- **QNX-TUI build patches:** `scripts/build.sh` applies `zig-qnx.patch` (step 2/9, into `libraries/zig-lib` — generated) and builds the vendored `st` (step 8/9, `libraries/simple-terminal` + `st-truecolor.patch`/`st-link-order.patch`) → `interface/build/bin/st_aarch64le`; `tests/desktop.sh` prefers repo-built binaries then falls back to `$QNX_ROOT/desktop-build`.
- **Guest SSH key is automatic:** `tests/desktop.sh` generates `$QNX_ROOT/key/qemu-key` and serves the public key over QEMU user-net TFTP; the guest appends it to `/data/home/root/.ssh/authorized_keys` at boot (`sshkey-inject-guest.patch`), so no private key is shipped.
- **QEMU/HVF:** needs `qemu-hvf-isv0.patch`; `-display egl-headless,gl=es` required; Ctrl+Tab switch, Ctrl+Q / Ctrl+Shift+Delete close; VNC password `qnx`; guest ssh `ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1`; stop QEMU cleanly.
- The QNX 8.0 SDP guest image is licensed to the author only; not redistributed.

## Source of truth

`AGENTS.md`, `interface/app/{transpiler,dsl,scene,terminal,session,llms}.zig`, `interface/layout/registry.zig`, `interface/components/all.zig`, `interface/agents/index.zig`, `interface/theme/theme.zig`, `scripts/build.sh`, `tests/desktop.sh`, `apps/examples/*.html`, `apps/xman/`, `apps/cyclops/`, `python/plato-key/`.
