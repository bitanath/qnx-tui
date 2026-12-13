# QNX-TUI app authoring guide

This file is a practical, machine-readable starting point for AI agents building **new applications** with QNX-TUI. It describes the framework and its app/build conventions; it is not a walkthrough of any existing application.

## Target and constraints

- **Target:** QNX 8.0, `aarch64le`. The repository's supported build is a QNX cross-build; do not assume a native macOS/Linux app build.
- **Language:** Zig. The app is a Zig executable linked for QNX, with the UI described in HTML-like markup and transpiled to Zig at build time.
- **Models:** GGUF models run in-process through `interface/agents/`. Models and optional named data blobs are baked into the executable by `scripts/build.sh`; no model server is required.
- **Framework layers:** HTML views are transpiled by `interface/app/transpiler.zig`; layout/components live in `interface/layout/` and `interface/components/`; inference interfaces live in `interface/agents/` and `interface/app/llms.zig`.
- Keep expensive inference, camera/device I/O, and blocking work off the UI/render loop. Transfer completed results to the UI thread and reject stale results using a request/generation ID.

## Create an app

1. Choose a short, lowercase app name, for example `watchtower`.
2. Add the executable entry point at `apps/<name>/<name>.zig`.
3. Add declarative view files at `apps/<name>/views/*.html`. Use one root element per file. Give files meaningful names (`main.html`, `status.html`, `empty-state.html`) and compose multiple generated views from Zig as needed.
4. Import only the framework modules the app needs. Common modules include:
   - `agents` for model creation, decision APIs, Falcon detection, and named blobs.
   - `llms` for chat-message conversion and streamed LLM generation.
   - `dsl`, `views`, `scene`, `components`, and `terminal` for declarative UI and rendering.
5. Register the app and its model in `scripts/build.sh` (see **Build wiring** below).
6. Build for QNX, then run the binary on a QNX device or in the QEMU desktop.

Use the existing markup samples in `apps/examples/*.html` as syntax references. Examples include `box.html`, `columns.html`, `table.html`, `chat-thread.html`, `progress-bar.html`, and `kitchen-sink.html`. Do not copy generated files from `interface/build/` into the app source.

## Declarative UI workflow

Write markup in `apps/<name>/views/*.html`; the build transpiles it into generated Zig view modules under `interface/build/<name>/`. The app imports those generated modules through the `views` module wired by `scripts/build.sh`.

```html
<column grow="1" padding="1" gap="1">
  <text fg="#fab283">Device status</text>
  <row gap="1">
    <Badge variant="success">Connected</Badge>
    <progress-bar value="72" label="sensors"/>
  </row>
</column>
```

- Structural tags include `column`, `row`, `box`, `center`, `stack`, `grid`, `text`, and `spacer`.
- Component names are case-insensitive. Prefer the existing examples for exact attributes and supported values; unsupported attributes fail during transpilation.
- Dynamic values are expressed as `{name}` holes and supplied by the generated view's typed `Args` when calling its `build` function. Inspect nearby generated view usage only to confirm signatures; generated output is disposable.
- The examples directory is a component/source gallery, not an application root: `apps/examples/*.html` files are transpiled together as standalone samples by the build.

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

### LLM generation (LFM3 or another generative GGUF)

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

The actual streaming sink pattern is in `interface/app/main.zig` (`PrintSink`) and `apps/cyclops/cyclops.zig` (`CollectSink`). Token chunks are borrowed for the duration of `emit`; copy them if they must outlive the callback. For UI apps, let the worker own generation and send tokens/results through a bounded queue or a synchronized snapshot; mutate UI scene state on the render thread.

### Decision-only models (GLiDE and similar)

Use `agents.model_decision` for structured choices; decision checkpoints are not necessarily usable for normal text generation. It accepts a **sentinel-terminated JSON request** containing one state string and a question with labelled criteria, then writes one probability per criterion to the output buffer. The return value is the number of scores; a negative value indicates an error.

```json
{"state":"temperature=78; pressure=normal","questions":{"alert":{"type":"choice","instructions":"Is attention required?","criteria":{"A":"alert","B":"no alert"}}}}
```

In Zig, create the decision model with `agents.model_create_ex_named("glide", system_z, token_limit, 0.0, 0.0, 0)`, convert the request to a zero-terminated slice (`allocator.dupeSentinel(u8, json, 0)`), and call `agents.model_decision(model, request.ptr, &scores, scores.len)`. Choose the highest probability and apply an application-defined confidence/margin policy; do not treat a model score as an authorization to perform a dangerous action.

For a simple preformatted prompt/options task, `agents.model_decision_score(model, prompt_z, option_count, temperature, &scores)` is also available. `model_is_decision` can distinguish decision models where the app accepts more than one model type.

Pair GLiDE with an LLM when the app needs a readable explanation or a grounded composed response: let the decision model select/route, then pass the selected outcome plus trusted application state to `llms.run`. Keep the decision result explicit; do not ask a decision-only model to generate prose.

### Visual perception (Falcon-Perception)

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
- `agents.Box` contains normalized center coordinates (`x`, `y`), normalized `w`/`h`, and `score`. Validate/count-check results before drawing or tracking them.
- The query must be zero-terminated. The caller owns the frame memory for the entire synchronous `cyclops_detect` call.
- Set the max dimension once before detection if needed; this config is shared by Falcon in the process. Run inference off the UI thread and publish a copied result tagged with the request/query generation and source-frame timestamp.

## Build wiring and model blobs

`scripts/build.sh` currently registers app names in `APP_NAMES` and chooses each default app model in `app_model()`. To add an app:

1. Add the name to `APP_NAMES` and select its default model in `app_model()`.
2. Ensure the model has an entry in `model_fields()` (or add a new model download/provisioning path in `tests/lib.sh` and `scripts/download.sh`). `model.zig` is generated under `interface/build/<name>/` and supplies the baked model name.
3. Add/update the per-app module dependency case in the build loop. Root imports must have matching `--dep`/`-M` wiring; add only the modules and native libraries the app actually uses. Views are transpiled automatically when `apps/<name>/views/*.html` exists.
4. Add the app to the link libraries case if it uses QNX native libraries (for example, Screen or slog2).
5. Add its model-baking rule near the end of `scripts/build.sh`:
   - `bake <app> <gguf>` stores one default blob, loaded by `model_create*` / `QNX_AGENT_MODEL`.
   - `bake_multi <app> <name> <gguf> ...` stores named blobs. Load a model with `model_create_ex_named("name", ...)`, or retrieve non-model data with `model_blob("name", &len)`. Named overrides use `QNX_AGENT_MODEL_<NAME>` (uppercase), e.g. `QNX_AGENT_MODEL_LFM` or `QNX_AGENT_MODEL_FALCON`.
   - Keep the app name, model name, baking rule, and runtime lookup string identical. `scripts/build.sh` writes the blob trailer and keeps the GGUF/data inside the QNX executable.

The default app model is selected at build time. To use several models in one process, bake named blobs and load each by its name. Do not assume `@embedFile` includes every named model; follow the build's `bake_multi`/`model_blob` path.

## Build, deploy, and validation

```sh
./scripts/download.sh <model>             # LFM, GLiDE2B, or FALCON; omit to fetch all
./scripts/build.sh --app <name>            # QNX aarch64le cross-build
./tests/desktop.sh                         # start QEMU desktop and install built apps
open vnc://localhost:5900                  # view desktop (password: qnx)
```

`./scripts/build.sh` builds the registered apps by default. The build requires the configured QNX SDP/QNX container and its host tools; it is not a host-native build. `scripts/download.sh` provisions the model files expected by the build. `tests/desktop.sh` installs the currently registered demo executables; update its app list/copy logic when adding an app that should be deployed automatically.

Before finishing an app change:

- Run the narrowest relevant tests/build and report any unavailable QNX/container/model prerequisite rather than claiming an unrun validation.
- Test model-load failure, empty/no-match results, stale async results, allocation/error paths, and UI responsiveness under long inference.
- Do not launch blocking inference, camera reads, disk/network I/O, or an unbounded catch-up loop on the render thread.
- Document any new environment variables and provide safe defaults.

## Generated files and change boundaries

- **Edit:** `apps/<name>/*.zig`, `apps/<name>/views/*.html`, framework source under `interface/`, and the build/deploy scripts when integration requires it.
- **Generated/disposable:** `interface/build/`, `libraries/zig-lib/`, and the generated OpenTUI Unicode table (`libraries/opentui/packages/native/zig-deps/uucode-opentui/src/z_tables.zig`). `scripts/build.sh --clean` removes generated build artifacts; do not hand-edit them or run cleanup to remove user data.
- Do not overwrite or revert unrelated working-tree changes. Avoid broad formatting/reorganization while adding an app.
- Keep model licensing and attribution with downloaded or converted model assets, as the existing model docs/build inputs require.

## Useful source-of-truth paths

| Purpose | Path |
| --- | --- |
| App authoring guide | `AGENTS.md` |
| HTML-to-Zig transpiler | `interface/app/transpiler.zig` |
| DSL and scene helpers | `interface/app/dsl.zig`, `interface/app/scene.zig` |
| Component registry/implementations | `interface/layout/registry.zig`, `interface/components/` |
| Model creation, blobs, decisions, Falcon | `interface/agents/index.zig` |
| LLM chat/stream helper | `interface/app/llms.zig` |
| Build and model baking | `scripts/build.sh`, `scripts/download.sh`, `tests/lib.sh` |
| Declarative markup samples | `apps/examples/*.html` |
| Rendered component samples | `apps/examples/screenshots/*.png` |
