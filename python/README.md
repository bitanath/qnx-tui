# python/ — dataset + fine-tuning tooling

This directory holds the offline Python tooling for `xman`'s QNX command assistant:

- `dataset/build_qnx_utilities.py` — one script that scrapes the QNX SDP 8.0 Utilities Reference and
  writes **one** conversational SFT dataset in two instruction styles, split into
  `train`/`eval` (optionally pushing it **privately** to the Hugging Face Hub):
  - **ask** rows — question → explanation + `command:` line (for `xman --ask`).
  - **action** rows — ACTION + log lines → `command:` or `no action` (for
    `xman --tail FILE --action "..."`).
  - `qnx_utilities.jsonl` (train) + `qnx_utilities_eval.jsonl` (eval).
  - Each utility page is scraped for its description, **full `Options:` list**, and
    synopsis; the builder writes a local `scrape_cache.json` to skip re-scraping next
    time (`--no-cache` rescrapes).
  - Questions in `questions_cache.json` are **labelled help/intent** by Jev
    (`typesafe/jev-1.13` over OpenRouter's Decisions API; needs `OPENROUTER_API_KEY`).
  - **help** rows (2 per utility) carry the description + **every option** + synopsis.
  - **intent** rows get a synthesized `command:` (Cerebras `qwen-3.8-27b`) guarded by a
    deterministic syntax check and a reasonableness verify; questions no option can satisfy
    (drivers/daemons) fall back to an honest description + synopsis row. **coverage** rows
    then add one row per option no intent exercised, so every flag is trained.
  - Regenerate the questions with `--generate-questions` (Cerebras, `reasoning_effort:
    "none"`, JSON mode); `--only-utils a,b` builds a subset; `--no-llm` rebuilds offline
    from caches; `--classify` forces Jev re-labelling.
  - Action logs include unrelated lines before/after the signal.
- `colab/LFM3_QNX_utilities_SFT.ipynb` — fine-tunes `LiquidAI/LFM3-1.7B` on that dataset
  (TRL SFT + LoRA) and exports **Q5_K_M** GGUF.
- `colab/Falcon-H1-Tiny-Coder-90M_QNX_utilities_SFT.ipynb` — same data/contract, but the much
  smaller `tiiuae/Falcon-H1-Tiny-Coder-90M` (90M hybrid Transformer+Mamba) via TRL + LoRA
  (`target_modules="all-linear"`), merge + **Q5_K_M** GGUF; pushes gated by `PUSH = False`.
- Both notebooks **monitor while training**: every 50 steps they print `command:`-accuracy on a
  slice of the eval set plus a few samples (via the dataset's own system prompt), and run a
  periodic eval loss (`eval_strategy="steps"`). The evaluate cell does a base-vs-fine-tuned
  comparison with the adapter disabled.

## Always use the venv

**Never install packages into the system/global Python.** Everything lives in
`python/venv` (git-ignored).

```sh
./python/bootstrap.sh                 # create python/venv + install requirements.txt
```

Run tools with the venv interpreter (or activate it):

```sh
./python/venv/bin/python dataset/build_qnx_utilities.py --out qnx_utilities.jsonl
# or
source python/venv/bin/activate
python dataset/build_qnx_utilities.py --help
```

The dataset builder itself is standard-library only; `huggingface_hub`
(from `requirements.txt`) is needed only for `--push`/`--push-only`.

**Nothing is pushed unless you explicitly ask.** Uploads are **private by
default** and happen only with `--push` (after a build) or `--push-only` (upload
the already-built files); both need `HF_TOKEN`, and `--public` opts out of
privacy. The Colab notebook gates its upload cell behind `PUSH = False`.
Cross-check the generated `.jsonl` files locally first.

## Colab

The notebook is authored here but runs on Colab, which uses its own throwaway
environment — the venv rule applies to the local repo tooling, not to Colab.
