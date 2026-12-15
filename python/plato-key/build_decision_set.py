#!/usr/bin/env python3
"""Build decision-request cohorts used by xman's Plato's Key Qwen/GLiDE head workflow.

Deterministic teacher (no model needed): the ground-truth utility/flag comes from
`python/fixtures/qnx_train_grouped.jsonl` (NL -> command), and candidate sets mirror
the runtime cascade (retrieval shortlist for utilities, tied options for flags).

Each line:
  {"prompt": <exact runtime prompt>, "correct": <slot>, "n_options": N,
   "kind": "utility"|"option", "split": "train"|"eval"}

Usage:
   python/plato-key/build_decision_set.py [--db python/fixtures/dataset_qnx_commands.json]
       [--train python/fixtures/qnx_train_grouped.jsonl] [--out "$EXPERIMENT/examples.jsonl"]
       [--k 8] [--seed 7]

`--platos`, `--confirmation`, and `--development` produce the disjoint request
cohorts used for GLiDE-head capture, fitting, and evaluation. Keep their output
in an explicit host scratch directory, not in this source directory.
"""
from __future__ import annotations

import argparse
import json
import random
import re
from pathlib import Path

import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from prompt import build_prompt  # noqa: E402

UTIL_INSTRUCTIONS = "Which QNX utility should handle this request?"
OPT_INSTRUCTIONS = "Which option of `{util}` does this request need, if any?"


def display_name(name):
    return name.split(",")[0].strip()


def is_command_page(name):
    if any(t in name for t in (".so", ",", " ", "*", "variant")):
        return False
    return re.fullmatch(r"[a-z0-9][a-z0-9._+-]*", name) is not None


def clip(s, n=96):
    s = re.sub(r"\s+", " ", (s or "")).strip()
    return s if len(s) <= n else s[: n - 1].rstrip() + "…"


def evidence(page):
    desc = clip(page.get("desc") or "")
    syntax = clip(page.get("syntax") or "", 120)
    return f"{desc} — {syntax}" if syntax else desc


def command_of(line):
    msgs = line.get("messages")
    if not msgs or len(msgs) < 3:
        return None, None
    user = msgs[1].get("content", "")
    raw = msgs[2].get("content", "")
    if not isinstance(raw, str) or not raw.startswith("command: "):
        return None, None
    return user, raw[len("command: ") :].strip()


def first_token(s):
    return s.split()[0] if s.split() else ""


def plato_subset(examples, exclude=None, confirmation=0, development=0, subset_seed=None):
    """Fixed 300/100/100 split; balance command coverage, never use model scores.

    Prompts are converted back into decision requests so Zig's actual GLiDE
    formatter supplies chat delimiters, whitespace, and candidate labels.
    No descriptions are shortened beyond the original decision-set policy.
    """
    from collections import Counter, defaultdict

    excluded = set()
    for path in (exclude or []):
        for line in path.read_text().splitlines():
            old = json.loads(line)
            if "request" in old:
                state = json.loads(old["request"])["state"]
            else:
                state = old["prompt"].split("Context:\n", 1)[1].split("\n\nQuestion: ", 1)[0]
            excluded.add(state.casefold())
    rows = []
    for e in examples:
        tail = e["prompt"].split("Request:\n", 1)[1]
        state, tail = tail.split("\n\nQuestion: ", 1)
        instructions, tail = tail.split("\n\nOptions:\n", 1)
        options = []
        for line in tail.splitlines():
            match = re.fullmatch(r"(\d+)\. (.*)", line)
            if not match:
                break
            pair = match[2].split(": ", 1)
            options.append((pair[0], pair[-1]))
        if len(options) != e["n_options"]:
            raise ValueError("prompt/candidate count mismatch")
        if state.casefold() in excluded:
            continue
        util = options[e["correct"]][0] if e["kind"] == "utility" else re.search(r"`([^`]+)`", instructions)[1]
        rows.append(dict(e, state=state, instructions=instructions, options=options, utility=util))

    seed = subset_seed if subset_seed is not None else (20261219 if confirmation else 20261216)
    rng = random.Random(seed)
    used = set()
    chosen = []
    phases = [("development", development, "train")] if development else [("confirmation", confirmation, "eval")] if confirmation else [("fit", 300, "train"), ("validation", 100, "train"), ("test", 100, "eval")]
    for phase, count, source_split in phases:
        groups = defaultdict(list)
        for e in rows:
            if e["split"] == source_split and e["state"].casefold() not in used:
                groups[e["utility"]].append(e)
        for items in groups.values():
            rng.shuffle(items)
        commands = list(groups)
        rng.shuffle(commands)
        picked = []
        while len(picked) < count:
            progress = False
            for cmd in commands:
                items = groups[cmd]
                while items and items[-1]["state"].casefold() in used:
                    items.pop()
                if not items:
                    continue
                e = items.pop()
                used.add(e["state"].casefold())
                picked.append(e)
                progress = True
                if len(picked) == count:
                    break
            if not progress:
                raise ValueError(f"not enough disjoint requests for {phase}")
        for e in picked:
            perm = list(range(e["n_options"]))
            rng.shuffle(perm)
            options = [e["options"][i] for i in perm]
            criteria = dict(options)
            if len(criteria) != e["n_options"]:
                raise ValueError("duplicate candidate keys")
            request = {"state": e["state"], "questions": {"q": {"type": "choice", "instructions": e["instructions"], "criteria": criteria}}}
            chosen.append({"request": json.dumps(request, ensure_ascii=False), "correct": perm.index(e["correct"]), "n_options": e["n_options"], "kind": e["kind"], "utility": e["utility"], "phase": phase})
        print(f"{phase}: {len(picked)} prompts, {len({e['utility'] for e in picked})} utilities, kinds={dict(Counter(e['kind'] for e in picked))}")
    print(f"Plato subset: {len(used)} unique requests; {len({e['utility'] for e in chosen})} utilities; seed={seed}")
    return chosen


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    here = Path(__file__).resolve().parent
    root = here.parent
    ap.add_argument("--db", type=Path, default=root / "fixtures/dataset_qnx_commands.json")
    ap.add_argument("--train", type=Path, default=root / "fixtures/qnx_train_grouped.jsonl")
    ap.add_argument("--out", type=Path)
    ap.add_argument("--platos", action="store_true", help="emit 300 fit / 100 validation / 100 test decision requests; requires --out")
    ap.add_argument("--confirmation", type=int, default=0, help="emit N new held-out eval requests; requires --out and --exclude")
    ap.add_argument("--development", type=int, default=0, help="emit N additional training requests; requires --out and --exclude")
    ap.add_argument("--subset-seed", type=int, help="explicit sampling seed for a new development/confirmation round")
    ap.add_argument("--exclude", type=Path, action="append", help="exclude inspected requests; may be repeated")
    ap.add_argument("--k", type=int, default=8, help="utility candidate count (runtime retrieve K=8)")
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()
    if (args.platos or args.confirmation or args.development) and args.out is None:
        ap.error("--platos/--confirmation/--development require an explicit --out in a host scratch directory")
    if args.confirmation < 0 or args.development < 0 or sum(bool(x) for x in (args.platos, args.confirmation, args.development)) > 1:
        ap.error("choose only one positive subset mode")
    if (args.confirmation or args.development) and not args.exclude:
        ap.error("--confirmation/--development require --exclude")
    args.out = args.out or here / "examples.jsonl"

    pages = [p for p in json.loads(args.db.read_text())["pages"] if is_command_page(p["name"])]
    by_name = {display_name(p["name"]): p for p in pages}
    rng = random.Random(args.seed)

    examples = []
    for raw_line in args.train.read_text().splitlines():
        if not raw_line.strip():
            continue
        line = json.loads(raw_line)
        question, command = command_of(line)
        if not question or not command:
            continue
        util = first_token(command)
        page = by_name.get(util)
        if page is None:
            continue
        split = line.get("split", "train")

        # --- utility choice: correct utility + distractors (runtime-like shortlist)
        pool = [p for p in pages if p["name"] != page["name"]]
        rng.shuffle(pool)
        distractors = pool[: max(1, args.k - 1)]
        cand = [(display_name(page["name"]), evidence(page))] + [(display_name(p["name"]), evidence(p)) for p in distractors]
        correct = 0
        if rng.random() < 0.5:  # shuffle so the answer is not always slot 0
            perm = list(range(len(cand)))
            rng.shuffle(perm)
            cand = [cand[i] for i in perm]
            correct = perm.index(0)
        examples.append({
            "prompt": build_prompt(question, UTIL_INSTRUCTIONS, cand),
            "correct": correct,
            "n_options": len(cand),
            "kind": "utility",
            "split": split,
        })

        # --- option choice: correct flag + sibling options
        flags = [t for t in command.split()[1:] if t.startswith("-")]
        opts = page.get("options") or []
        if flags and len(opts) >= 2:
            wanted = flags[0]
            correct_i = None
            cand = []
            for o in opts:
                f = (o.get("flag") or "").split()[0]
                if not f or not f.startswith("-"):
                    continue  # runtime candidates are canonical flags only (no operands)
                cand.append((f, clip(o.get("meaning") or "", 140)))
                if f == wanted.split()[0]:
                    correct_i = len(cand) - 1
            if correct_i is not None and len(cand) >= 2:
                if len(cand) > 6:
                    keep = [correct_i] + rng.sample([i for i in range(len(cand)) if i != correct_i], 5)
                    keep.sort()
                    remap = {old: new for new, old in enumerate(keep)}
                    cand = [cand[i] for i in keep]
                    correct_i = remap[correct_i]
                instr = OPT_INSTRUCTIONS.format(util=display_name(page["name"]))
                examples.append({
                    "prompt": build_prompt(question, instr, cand),
                    "correct": correct_i,
                    "n_options": len(cand),
                    "kind": "option",
                    "split": split,
                })

    if args.platos or args.confirmation or args.development:
        examples = plato_subset(examples, args.exclude, args.confirmation, args.development, args.subset_seed)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("".join(json.dumps(e, ensure_ascii=False) + "\n" for e in examples))
    if args.platos or args.confirmation or args.development:
        print(f"wrote {args.out}: {len(examples)} Plato decision requests")
    else:
        n_train = sum(1 for e in examples if e["split"] == "train")
        print(f"wrote {args.out}: {len(examples)} examples (train={n_train} eval={len(examples) - n_train})")


if __name__ == "__main__":
    main()
