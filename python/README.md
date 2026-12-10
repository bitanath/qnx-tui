# python/ — model tooling

- `convert_all_models.py` — one GGUF converter:
  - `falcon <Falcon-Perception-0.6B.safetensors> <out.gguf> [--q5k|--q8|--all-f32]` (`--validate <gguf>` to inspect)
  - `glide <llama.cpp-converted.gguf> <out.gguf> --readout readout.safetensors` (grafts `cls.output.weight`)
  - `lfm <hf-dir|repo> <out.gguf> [--quant Q5_K_M]` (wraps llama.cpp)
- `falcon_perception_pure.py` — pure-PyTorch Falcon-Perception 0.6B reference + detection driver
  (`--image frame.png --query car`), for parity-testing the Zig engine.
- `falcon_tokenizer.json` — the reference tokenizer.
- `fixtures/dataset_qnx_commands.json` — the frozen command DB baked into `xman` (no local regeneration).

## venv

`scripts/build.sh` creates `python/venv` (from `requirements.txt`) on its first run. To use the
tooling directly:

```sh
./python/venv/bin/python convert_all_models.py --help
```
