# QNX-TUI app authoring guide

This file is a practical, machine-readable starting point for AI agents building **new applications** with QNX-TUI. It describes the framework and its app/build conventions but it is not a walkthrough of any existing application. Existing components to build applications can be viewed in `apps/examples` and some sample apps exist in `apps/`

## Target and constraints

- **Target:** QNX 8.0, `aarch64le` only tested on Apple Silicon hardware with QEMU. The build is a QNX cross-build and not a native macOS/Linux app build.
- **Language:** Zig. The app is a Zig executable linked for QNX, with declarative UI HTML-like markup and transpiled to Zig at build time.
- **Models:** GGUF models run in-process through `interface/agents/` and are baked in as blobs into the executable by `scripts/build.sh` so no model server is required.
- **Framework layers:** HTML views are transpiled by `interface/app/transpiler.zig` and layout/components/agents live in dirs on the `interface/`.
- As a general rule and best practice keep expensive inference especially LLM/VLM work, camera/device I/O, and blocking work off the UI/render loop. Transfer completed results to the UI thread and reject stale results using a request/generation ID.

## Creating an app the standard way

0. Clone this repo to a macOS Apple Silicon system, ensure **Zig 0.17.1** is installed, and run `tests/desktop.sh` (it auto-pulls the patched QEMU + guest image); use `scripts/qemu.sh` only to rebuild/re-publish QEMU from source.
1. Choose a short memorable lowercase app name for example `chonkymonky`.
2. Add the executable entry point at `apps/<name>/<name>.zig`.
3. Add declarative view files at `apps/<name>/views/*.html`. Use one root element per file. Give files meaningful names (`main.html`, `status.html`, `empty-state.html`) and compose multiple generated views from Zig as needed.
4. Import only the framework modules the app needs. Common modules include:
   - `agents` for model creation, decision APIs, Falcon detection, and named blobs.
   - `llms` for chat-message conversion and streamed LLM generation.
   - `dsl`, `views`, `scene`, `components`, and `terminal` for declarative UI and rendering.
5. Register the app and its model in `scripts/build.sh` (see **Build wiring** below).
6. Build for QNX (without any changes it build for _arm64_ processors), then run the binary on a QNX device or in the QEMU desktop.

Use existing markup samples from `apps/examples/*.html` as syntax references. 
View `kitchen-sink.html` for an example of all the components available. 
NEVER copy generated files from `interface/build/` into the app source.

## Declarative UI workflow how to

Write markup in the standard way and contain it in `apps/<name>/views/*.html` and the build transpiles it into generated Zig view modules under `interface/build/<name>/`. The app imports those generated modules through the `views` module wired by `scripts/build.sh`. Layouts are authored in HTML under ``apps/<name>/views/*.html`` and transpiled to Zig by ``interface/app/transpiler.zig``. One root element per file; a view can be split into an entry file plus partials (e.g. an app's ``*_status.html``), composed in Zig.

```html
<column grow="1" padding="1" gap="1">
  <text fg="#fab283">Device status</text>
  <row gap="1">
    <Badge variant="success">Connected</Badge>
    <progress-bar value="72" label="sensors"/>
  </row>
</column>
```
We have the current set of components defined that should be easy to integrate and cover almost all normal workflows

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

> Add `interface/components/<name>.zig` (`pub const Options` + `pub fn build`) and one `eq(tag, "<name>")` arm in `interface/layout/registry.zig` to create a new component if the existing ones do not suffice

### Compose and render a generated view

If a view file is named `main.html`, the generated `views` module exposes `views.main.Views` and `views.main.build`. A minimal scene composition looks like this:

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

The generated view's `Args` replaces the empty argument struct when markup contains holes. Send the rendered frame to the app's terminal or native display backend; keep device/window events and scene mutation on the UI thread.

## Model integration

A limited number of model architectures are available now but maybe some more are on the way idk. For now, we split into 3 varieties, standard LLMs, system one or decision LLMs and Open Vocabulary Detection VLMs

### Autoregressive Text (LFM3 or LFM 2.5 or Qwen 3.5)

Use `interface/app/llms.zig` (`llms`) for chat-oriented streaming. Create the model once, reuse it, and free it when the app shuts down. `llms.run` accepts a message list, system text, generation settings, and a sink whose `emit` method receives token/tool-call/done events.

```zig
const agents = @import("agents");
const llms = @import("llms");

const model = agents.model_create_ex_named("lfm", "You are a concise assistant.", 160, 0.2, 0.9, 40) orelse return error.ModelLoad;
defer agents.model_free(model);

const messages = [_]llms.ChatMessage{
    .{ .role = "user", .content = "Summarize the sensor state." },
};
// Provide `io` and a sink with `pub fn emit(self: *Sink, event: llms.Event) !void`.
const summary = try llms.run(allocator, io, model, .{
    .messages = &messages,
    .system = "Answer briefly and only from the supplied state.",
    .max_tokens = 160,
}, &sink);
```

The actual streaming sink pattern is in `interface/app/main.zig` (`PrintSink`) and `apps/cyclops/cyclops.zig` (`CollectSink`). Token chunks are borrowed for the duration of `emit`; copy them if they must outlive the callback. For UI apps, let the worker own generation and send tokens/results through a bounded queue or a synchronized snapshot; mutate UI scene state on the render thread. Only Q5_KM, Q8_0 and F16 quantizations are supported as of now.

### Decision-only Text (GLiDE - Qwen 3.5 based)

Use `agents.model_decision` for structured choices; decision checkpoints are not necessarily usable for normal text generation. It accepts a **sentinel-terminated JSON request** containing one state string and a question with labelled criteria, then writes one probability per criterion to the output buffer. The return value is the number of scores and a negative value indicates an error.

```json
{
  "state": "temperature=78; pressure=normal",
  "questions": {
    "alert": {
      "type": "choice",
      "instructions": "Is attention required?",
      "criteria": {
        "A": "alert",
        "B": "no alert"
      }
    }
  }
}
```

In Zig, create the decision model with `agents.model_create_ex_named("glide", system_z, token_limit, 0.0, 0.0, 0)`, convert the request to a zero-terminated slice (`allocator.dupeSentinel(u8, json, 0)`), and call `agents.model_decision(model, request.ptr, &scores, scores.len)`. Choose the highest probability and apply an application-defined confidence/margin policy; do not treat a model score as an authorization to perform a dangerous action.

For a simple preformatted prompt/options task, `agents.model_decision_score(model, prompt_z, option_count, temperature, &scores)` is also available. `model_is_decision` can distinguish decision models where the app accepts more than one model type.

Pair GLiDE with an LLM when the app needs a readable explanation or a grounded composed response: let the decision model select/route, then pass the selected outcome plus trusted application state to `llms.run`. Keep the decision result explicit; do not ask a decision-only model to generate prose.

### Autoregressive Vision (Falcon-Perception)

The Falcon API is in `agents` (`interface/agents/index.zig`):

```zig
const model = agents.model_create_ex_named("falcon", "", 32, 0.0, 0.9, 40) orelse return error.ModelLoad;
defer agents.model_free(model);
if (!agents.cyclops_is_model(model)) return error.WrongModel;

agents.cyclops_set_max_dim(448); // optional: cap detector input size/speed trade-off
var boxes: [64]agents.Box = undefined;
const query_z = try allocator.dupeSentinel(u8, "red car", 0);
const count = agents.cyclops_detect(model, rgb.ptr, width, height, query_z.ptr, &boxes, boxes.len, 96);
if (count < 0) return error.DetectionFailed;
```

- `rgb` is a contiguous, interleaved **RGB8** image with at least `width * height * 3` bytes. Convert camera-native channel order/stride first; do not pass RGBA, BGR, or a borrowed camera buffer that can be reused during inference.
- `agents.Box` contains normalized center coordinates (`x`, `y`), normalized `w`/`h`, and `score` so validate/count-check results before drawing or tracking them.
- The query must be zero-terminated because the caller owns the frame memory for the entire synchronous `cyclops_detect` call.
- Set the max dimension once before detection since this config is shared by Falcon in the process and always run inference off the UI thread to publish result tagged with the request/query generation and source-frame timestamp.

## Build wiring and model blobs

`scripts/build.sh` currently registers app names in `APP_NAMES` and chooses each default app model in `app_model()` but in order to add an app:

1. Add the name to `APP_NAMES` and select its default model in `app_model()`.
2. Ensure the model has an entry in `model_fields()` (or add a new model download/provisioning path in `tests/lib.sh` and `scripts/download.sh`) so `model.zig` is generated under `interface/build/<name>/` and supplies the baked model name.
3. Add/update the per-app module dependency case in the build loop since root imports must have matching `--dep`/`-M` wiring also add only the modules and native libraries the app actually uses, keep in mind views are transpiled automatically when `apps/<name>/views/*.html` exists.
4. Add the app to the link libraries case if it uses QNX native libraries (for example, Screen or slog2).
5. Now bake in the model by adding in a rule near the end of `scripts/build.sh`:
   - `bake <app> <gguf>` stores one default blob, loaded by `model_create*` / `QNX_AGENT_MODEL`.
   - `bake_multi <app> <name> <gguf> ...` stores named blobs. Load a model with `model_create_ex_named("name", ...)`, or retrieve non-model data with `model_blob("name", &len)`. Named overrides use `QNX_AGENT_MODEL_<NAME>` (uppercase), e.g. `QNX_AGENT_MODEL_LFM` or `QNX_AGENT_MODEL_FALCON`.
   - Keep app name, model name, baking rule, and runtime lookup string identical so `scripts/build.sh` writes the blob trailer and keeps the data inside the QNX executable.

The default app model is selected at build time. To use several models in one process, bake named blobs and load each by its name. Do not assume `@embedFile` includes every named model and follow the build's `bake_multi`/`model_blob` path.

## Build, deploy, and validation

```sh
./scripts/download.sh <model>              # LFM, GLiDE2B, or FALCON; omit to fetch all models that we use currently in this repo
./scripts/build.sh --app <name>            # QNX aarch64le cross-build woot and omitting a name build the default xman and cyclops apps
./tests/desktop.sh                         # start QEMU desktop and install built apps
open vnc://localhost:5900                  # view desktop (password: qnx) to inspect or test as the end user
```

You must edit BOTH `./scripts/build.sh` and `tests/desktop.sh` to ensure that the new app builds and deploys on the QEMU assuming the configured QNX SDP/QNX container and its host tools already exist.

_Before finishing an app change:_

- Run the narrowest relevant tests/build and report any unavailable QNX/container/model prerequisite rather than claiming an unrun validation.
- Test model-load failure, empty/no-match results, stale async results, allocation/error paths, and UI responsiveness under long inference.
- Do not launch blocking inference, camera reads, disk/network I/O, or an unbounded catch-up loop on the render thread.
- Document any new environment variables and provide safe defaults.

## Important Gotchas and Other Things to Remember

### Vendored third-party code

- **Patch, never edit.** Every change to vendored code is a tracked patch: `src/vendor/stb/patches/*`, `src/vendor/zig-deps/*.patch`, or a repo-root `*.patch` (QEMU, libepoxy, `st`, Zig). A clean upstream file plus its patches must reproduce the checked-in result; never hand-edit a vendored header/`.c`.
- **Regenerate, don't hand-patch.** `bun run vendor:update:images` downloads the pins in `src/vendor/update.sh`, applies the two stb patches, and re-checks upstream *and* patched SHA-256s. `bun run vendor:update:zig` rebuilds `zig-deps.tar.gz` and rewrites `zig-deps.sha256`. That manifest covers the archive, the script, and every `zig-deps/*` file; `bun run test:native` fails if one changes without a new archive. (Run these from the OpenTUI package that owns the scripts.)
- **One scoped sanitizer exception.** Only `src/image-resize-shim.c` builds with `-fno-sanitize=bounds`: the upstream SIMD sRGB idiom forms `fp32_to_srgb8_tab4 - 912`; the reads stay in range, but the pre-array pointer trips C bounds instrumentation. Keep it to that unit; `pointer-overflow` and alignment instrumentation stay on. This is unrelated to the stb coefficient-copy alignment patch.
- **FFmpeg is built, not vendored.** `scripts/build-ffmpeg.ts` runs before every native build: one build at a time (remove a stale lock by hand), and Windows hosts cannot build it — cross-build the prefix on Linux/macOS or fetch the `ffmpeg-x86_64-windows` CI artifact. `-Drequire-video` turns a missing prefix into an error.
- **Drop the Zig 0.17 shim when it lands.** Remove `zig-deps/ghostty-zig-0.17.patch` once the Ghostty pin reaches ghostty-org/ghostty `3d07ef9` or later.

### QNX-TUI build patches

- **`scripts/build.sh` applies `zig-qnx.patch` (step 2/9).** It copies the installed Zig std into `libraries/zig-lib` and `patch -p1`es in QNX support (the `.other` target case; 64-bit `rusage`/`timeval`). `libraries/zig-lib` is generated/disposable — never commit it or hand-edit it.
- **`scripts/build.sh` also builds `st` (step 8/9).** The guest terminal is the vendored QNX `simple-terminal` (`libraries/simple-terminal`, pinned upstream) cross-compiled in `qnx-qsc`, with `st-truecolor.patch` (24-bit direct colour; `set_colour()` otherwise indexes `colours[]` out of bounds and segfaults) and `st-link-order.patch` (link the staged cairo/fontconfig/freetype/pixman before the SDP's) applied to a disposable copy under `interface/build/st-src`. Output: `interface/build/bin/st_aarch64le`. It needs a staged cairo chain — default `${QNX_ROOT}/desktop-build/apps-root`, override with `QNX_ST_STAGE` or build it via `QNX_ST_CHAIN_SRC`.
- **`tests/desktop.sh` prefers repo-built artifacts** (`interface/build/bin/*`) and falls back to `$QNX_ROOT/desktop-build`, so the one-command desktop still works without a build.

### QEMU, HVF, and the desktop

- **HVF needs `qemu-hvf-isv0.patch`.** Apple's hypervisor reports MMIO data aborts with `ESR_EL2.ISV == 0` (QNX's post-indexed `out32s()` triggers it); unpatched QEMU aborts in `hvf_vcpu_exec`. `scripts/qemu.sh` applies it (and the EGL patches) and republishes to GHCR.
- **`-display egl-headless,gl=es` is required.** Desktop GL (`gl=on`) segfaults in Mesa's `libGL` during `egl_headless_init`.
- **Window keys:** Ctrl+Tab switches windows; Ctrl+Q or Ctrl+Shift+Delete closes the selected one. Option never reaches the guest.
- **Access:** VNC password `qnx`; guest shell `ssh -i ~/.qnx/qnx-env/key/qemu-key -p 2222 root@127.0.0.1`.
- **Stop QEMU cleanly.** Killing it can drop unflushed guest writes.
- **BSP specifics:** `-smp > 1` needs the vendored `smp.c` PSCI startup in `libraries/bsp-qemu-virt`; `gic_v3.c` only promotes to memory-mapped GICC callouts when a GICC base is known (QEMU `virt` has none).
- **The guest image is not redistributed.** It carries the QNX 8.0 SDP, licensed to the author only; build it locally (output in `$QNX_ROOT/guest/output`).

## Guest SSH key

`tests/desktop.sh` drives the guest over SSH, so the host needs a key the guest trusts.

- On first run it generates `$QNX_ROOT/key/qemu-key` and copies the public key to `$QNX_ROOT/key/tftp/qemu-key.pub`, which QEMU's user-net TFTP shares. The guest fetches it at boot and appends it to `/home/root/.ssh/authorized_keys` (`sshkey-inject-guest.patch`) — no private key is shipped.
- Enable it by applying the guest hook to the image build, rebuilding, and republishing:
  + `cd "${QNX_DESKTOP:-$QNX_ROOT/sdp-desktop}" && patch -p1 < <repo>/sshkey-inject-guest.patch` (targets `host/common/mkqnximage/inputs/startup.sh`)
  + rebuild the IFS (`ifs-jv-net.bin`), then republish. `qemu.sh` has no registry defaults, so pass them explicitly:
    `GHCR_TOKEN=<pat> GHCR_USER=bitanath QEMU_BUILD_DIR="$QNX_ROOT/guest/output" QEMU_REGISTRY=ghcr.io/bitanath/qemu-system-aarch64 QEMU_TAG=8.2.2-isv0 ./scripts/qemu.sh --publish`
- Until the image is rebuilt, `desktop.sh` still works on a machine whose public key is already baked into the shipped guest image.

## Generated files and change boundaries

- **Edit:** `apps/<name>/*.zig`, `apps/<name>/views/*.html`, framework source under `interface/`, and the build/deploy scripts when integration requires it.
- **Generated/disposable:** `scripts/build.sh --clean` removes generated build artifacts; do not hand-edit them or run cleanup to remove user data.
- Keep model licensing and attribution with downloaded or converted model assets, as the existing model docs/build inputs require.
- Do not overwrite or revert unrelated working-tree changes. Avoid broad formatting/reorganization while adding an app.

## Useful source-of-truth paths

| Purpose                 | Path                                                                      |
|-------------------------|---------------------------------------------------------------------------|
| App authoring           | `AGENTS.md`                                                               |
| Transpiler              | `interface/app/transpiler.zig`                                            |
| DSL                     | `interface/app/dsl.zig`                                                   |
| Scene                   | `interface/app/scene.zig`                                                 |
| Terminal                | `interface/app/terminal.zig`                                              |
| Session                 | `interface/app/session.zig`                                               |
| Kits                    | `interface/app/kits.zig`                                                  |
| slog2 helper            | `interface/library/qnx_slog2.zig`                                         |
| tail helper             | `interface/library/qnx_tail.zig`                                          |
| Component registry      | `interface/layout/registry.zig`                                           |
| Components (barrel)     | `interface/components/all.zig`                                            |
| Charts                  | `interface/layout/*chart*.zig`                                            |
| Gauge                   | `interface/layout/gauge.zig`                                              |
| Dither utils            | `interface/utils/dither_utils.zig`                                        |
| Sparkline utils         | `interface/utils/sparkline_utils.zig`                                     |
| Layout spec             | `interface/layout/card_spec.zig`                                          |
| Theme                   | `interface/theme/theme.zig`                                               |
| Table width             | `interface/library/table_width.zig`                                       |
| Table format            | `interface/library/table_format.zig`                                      |
| Models/decisions/Falcon | `interface/agents/index.zig`                                              |
| Kernels/ops             | `interface/agents/mats.zig`, `interface/agents/ops.zig`                   |
| Dequant                 | `interface/agents/dequant.zig`                                            |
| Generation              | `interface/agents/genny.zig`                                              |
| Accelerator             | `interface/agents/accelerator.zig`                                        |
| Falcon                  | `interface/agents/falcon.zig`                                             |
| Vision helpers          | `interface/agents/vis.zig`                                                |
| LLM helper              | `interface/app/llms.zig`                                                  |
| Build + baking          | `scripts/build.sh`                                                        |
| Model download          | `scripts/download.sh`                                                     |
| Shared test lib         | `tests/lib.sh`                                                            |
| Desktop + deploy        | `tests/desktop.sh`                                                        |
| Cyclops install         | `apps/cyclops/install/install.sh`                                         |
| QEMU build/publish      | `scripts/qemu.sh`                                                         |
| QNX build opts          | `libraries/qnx/build_opts.zig`                                            |
| Markup samples          | `apps/examples/*.html`                                                    |
| All-components sample   | `apps/examples/kitchen-sink.html`                                         |
| Screenshots             | `apps/examples/screenshots/*.png`                                         |
| xman app                | `apps/xman/`                                                              |
| cyclops app             | `apps/cyclops/`                                                           |
| QNX ABI                 | `libraries/qnx/qnx_abi.zig`                                               |
| QNX shims               | `libraries/qnx/opentui/qnx_shims.c`                                       |
| translate-c runner      | `libraries/qnx/translate.sh`                                              |
| OpenTUI native          | `libraries/opentui/packages/native/`                                      |
| `st` terminal           | `libraries/simple-terminal/`                                              |
| Zig stdlib patch        | `zig-qnx.patch`                                                           |
| `st` patches            | `st-truecolor.patch`, `st-link-order.patch`                               |
| QEMU patches            | `qemu-hvf-isv0.patch`, `qemu-egl-macos.patch`, `libepoxy-apple-egl.patch` |
| QEMU-virt BSP           | `libraries/bsp-qemu-virt/`                                                |
| Command DB              | `python/qnx_command_db.py`                                                |
| Command fixture          | `python/fixtures/dataset_qnx_commands.json`                                |
| Model conversion        | `python/convert_all_models.py`                                            |
| Attribution             | `README.rst`, `LICENSE`                                                   |
