# Plato's Key — Qwen decision-head graft

This directory contains the small reproducible toolchain for the xman Qwen
decision head. Plato's Key fits only the added 255 × 2048 F32
`cls.output.weight` tensor, initialized from GLiDE's readout, then
`python/convert_all_models.py` appends it to the Qwen3.5-2B GGUF.
The Qwen backbone, tokenizer, embeddings, output normalization and generation
weights stay byte-for-byte unchanged; no separate GLiDE backbone is shipped.

## Final measured artifact

- Public GGUF: [Qwen-3.5-2B-GRAFT](https://huggingface.co/justacoderwhocodes/Qwen-3.5-2B-GRAFT)
- Fresh request-disjoint confirmation: Qwen **196/200 (98%)**, original GLiDE
  **195/200 (97.5%)**; paired results were 193 both correct, 3 Qwen-only,
  2 GLiDE-only, and 2 both wrong.
- Expanded development cohort: **1700/1700**. This is fitted development data,
  not independent accuracy evidence.
- Frozen head SHA-256:
  `f7215d32a4de7985d764a02cfb07faf2b88270cf8f86cb76dbd1271c0556c3e4`.
- GGUF SHA-256:
  `b4fd68e7362d65a7bdb938a56b4457f1ee3ee4901aa21f15342740ab48b57322`.

This satisfies the project's sample-level GLiDE-parity gate, not a claim of
perfect accuracy or broad statistical equivalence. See the public model card
for evaluation limits, paired results, attribution, and both applicable licenses.

## Toolchain

- `build_decision_set.py` creates aligned decision requests from the command
  database and grouped QNX training examples. `--development` and
  `--confirmation` require explicit output paths and exclusions, so inspected
  requests cannot silently be reused as fresh confirmation data.
- `capture_host.zig` captures Qwen/GLiDE hidden states and contains the
  deterministic `--fit-head` and `--evaluate-head` modes used for the frozen
  correction. It also provides `--check-graft` for runtime regression checks.
- `prompt.py` is the shared request prompt builder used by the cohort script and
  the runtime prompt-parity test.

Keep large captures, temporary GGUFs, reports, and fitted heads in an explicit
host scratch directory such as `$EXPERIMENT`; do not store them in this source
folder or check them in. Example host build on Apple Silicon:

```sh
EXPERIMENT="$HOME/plato-key-run"
mkdir -p "$EXPERIMENT"
zig build-exe -O ReleaseFast -mcpu=native -lc -framework Accelerate \
  -femit-bin="$EXPERIMENT/capture_host" \
  --dep agents --dep build_opts -Mroot=python/plato-key/capture_host.zig \
  --dep build_opts -Magents=interface/agents/index.zig \
  -Mbuild_opts=libraries/qnx/build_opts.zig
```

Use request-disjoint development and confirmation cohorts. Fit and freeze the
head before capturing/scoring confirmation examples; never tune on the final
confirmation set. `scripts/build.sh --app xman` pins the published graft
checksum and bakes it as the named `qwen` model alongside the `cmds` database.

**Built with Fastino GLiDE.** The derivative readout is subject to the Fastino
Community License; unchanged Qwen components retain Apache-2.0. Do not describe
the complete graft as Apache-only.
