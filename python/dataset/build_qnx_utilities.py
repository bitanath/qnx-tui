#!/usr/bin/env python3
"""Build the `xman` QNX command-assistant SFT dataset from the QNX SDP 8.0 Utilities Reference.

One dataset, two instruction styles, a single HF `messages` schema, split into
`train` and `eval`:

  * ask    — a plain-language question -> an answer + `command:` line (`xman --ask`)
  * action — an ACTION plus log lines -> `command:` or `no action` (`xman --tail --action`)

Each utility page is scraped for its short description, prose Description, `Options:`
list, and Syntax block. Its questions (labelled help/intent by Jev) become:

  * help rows     — "<info>\\n\\n<description>\\n\\nOptions:\\n<all options>\\n\\ncommand: <syntax>"
  * intent rows   — "<info>\\n\\n<sentence>\\n\\ncommand: <synthesized specific invocation>"
  * coverage rows — one per option no intent exercised, so every flag is seen

Intent/coverage commands are synthesized with Cerebras and kept only if they pass a
deterministic syntax check and (for intents) a reasonableness verify; anything no option
can satisfy falls back to a description + synopsis row. Results are cached in
questions_cache.json (resumable).

Action rows come from curated, docs-grounded ACTION_SEEDS (see ACTION_SYSTEM).
Everything is one dataset; only the splits differ.

Examples
--------
Run through the local venv (never install packages globally):

    ./python/bootstrap.sh
    ./python/venv/bin/python dataset/build_qnx_utilities.py --out qnx_utilities.jsonl
    ./python/venv/bin/python dataset/build_qnx_utilities.py --out qnx_utilities.jsonl \
        --push --hf-repo justacoderwhocodes/qnx-utilities

Uploading is **private by default** (add `--public` to override). `--push-only`
uploads the already-built files without rebuilding (no scrape needed).

Only the standard library is required to build the file; `--push`/`--push-only`
need `huggingface_hub` (and `HF_TOKEN` in the environment).

The QNX documentation is (C) BlackBerry Limited. This script stores derived
instruction/answer pairs, not verbatim page dumps; keep the attribution below
in any redistribution.
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

BASE = "https://www.qnx.com/developers/docs/8.0/com.qnx.doc.neutrino.utilities/topic"
LETTERS = "abcdefghijklmnopqrstuvwxyz"

ASK_SYSTEM = (
    "You are xman, a command assistant for QNX 8.0 on aarch64. The user asks in "
    "plain language. Reply with one or two sentences of explanation, then a final "
    "line exactly of the form `command: <one command line>`. Prefer the QNX "
    "utilities (pidin, slog2info, use, hogs, on, slay, etc.). If the command is "
    "specific to QNX (it is not a POSIX or Linux command), say so and note that it "
    "does not generalize to Linux. If you cannot answer safely, say so and omit the "
    "command line. Do not wrap the command in quotes or backticks."
)

# The `xman --tail FILE --action "..."` contract: given an ACTION and a batch of
# log lines, either produce one `command:` line or reply exactly `no action`.
# name -> generated user questions (filled from questions_cache.json; see generate_questions.py)
QUESTIONS: dict[str, list[str]] = {}

ACTION_SYSTEM = (
    "You are xman watching a live log on QNX 8.0 (aarch64). The user gives an "
    "ACTION. Each batch may contain unrelated lines. Decide whether the ACTION "
    "applies to anything in the batch. If it applies, reply with one short sentence "
    "and a final line exactly `command: <one command line>` to carry it out on QNX. "
    "If it does not apply, reply exactly: no action"
)

# Curated action/answer pairs (grounded in the QNX docs). A "no action" answer is
# the negative class. Commands write to slog2 via /dev/slog2/<severity>, which is
# how slogger2 receives messages.
ACTION_SEEDS: list[tuple[str, str, str, str]] = [
    ("Notify on error",
     "10:00:00 boot: starting services\n"
     "10:00:00 io: /dev/uart0 ready\n"
     "10:00:01 io-sock: connection attempt to closed port 127.0.0.1:9\n"
     "10:00:02 my_app: ERROR failed to open /etc/my_app.conf\n"
     "10:00:03 cron: hourly job done\n"
     "10:00:04 net: link up at 1000 Mb/s",
     "Write the error to the error buffer of the system log (slogger2).",
     'echo "ALERT: ERROR detected in log" > /dev/slog2/error'),
    ("Notify on error",
     "10:00:00 boot: starting services\n"
     "10:00:01 my_app: service ready\n"
     "10:00:02 my_app: listening on port 8080\n"
     "10:00:03 cron: hourly job done\n"
     "10:00:04 net: link up at 1000 Mb/s",
     "No error appears in these lines, so no action is taken.",
     "no action"),
    ("Log warnings to slog",
     "10:00:00 boot: starting services\n"
     "10:00:01 my_app: connected to peer\n"
     "10:00:02 my_app: WARNING disk usage above 90%\n"
     "10:00:03 my_app: continuing normally\n"
     "10:00:04 cron: hourly job done",
     "Write the warning to the warning buffer of the system log.",
     'echo "WARNING: disk usage above 90%" > /dev/slog2/warning'),
    ("Broadcast a message to the system log",
     "10:00:00 boot: starting services\n"
     "10:00:01 net: link up at 1000 Mb/s\n"
     "10:00:05 my_app: checkpoint reached\n"
     "10:00:06 my_app: resuming work\n"
     "10:00:07 cron: hourly job done",
     "Send the message to the info buffer of the system log.",
     'echo "checkpoint reached" > /dev/slog2/info'),
    ("Restart a server that stopped responding",
     "10:00:00 boot: starting services\n"
     "10:00:59 monitor: periodic check\n"
     "10:01:00 monitor: my_server missed an unblock pulse\n"
     "10:01:01 monitor: retrying\n"
     "10:01:02 cron: hourly job done",
     "server-monitor watches designated servers and runs an action when they stop responding.",
     "server-monitor 30 my_server on -d my_server"),
    ("Kill a hung process",
     "10:00:00 boot: starting services\n"
     "10:01:58 my_app: handled request 41\n"
     "10:02:00 my_app: not responding\n"
     "10:02:01 my_app: queue depth 128\n"
     "10:02:02 cron: hourly job done",
     "slay kills or modifies a process by name or ID.",
     "slay my_app"),
    ("Capture a kernel trace to a file",
     "10:00:00 boot: starting services\n"
     "10:02:59 my_app: request 12 in 3ms\n"
     "10:03:00 my_app: latency spike detected\n"
     "10:03:01 my_app: request 13 in 9ms\n"
     "10:03:02 cron: hourly job done",
     "tracelogger records tracing information into an event file.",
     "tracelogger -s 10 -f /tmp/trace.kev"),
    ("Send a program's output to the system log",
     "10:00:00 boot: starting services\n"
     "10:03:59 cron: idle\n"
     "10:04:00 starting my_service\n"
     "10:04:01 my_service: ready\n"
     "10:04:02 net: link up at 1000 Mb/s",
     "Redirect a program's stdout and stderr to slog2 buffers.",
     "my_service >/dev/slog2/stdout 2>/dev/slog2/stderr"),
    ("Show the latest system log entries",
     "10:00:00 boot: starting services\n"
     "10:04:59 cron: idle\n"
     "10:05:00 need a status snapshot\n"
     "10:05:01 net: link up at 1000 Mb/s\n"
     "10:05:02 cron: hourly job done",
     "slog2info displays messages from the system log.",
     "slog2info"),
    ("List the message queues",
     "10:00:00 boot: starting services\n"
     "10:05:59 cron: idle\n"
     "10:06:00 checking IPC state\n"
     "10:06:01 net: link up at 1000 Mb/s\n"
     "10:06:02 cron: hourly job done",
     "mqueue displays the message queue manager's state.",
     "mqueue"),
    ("Notify me when the disk is full",
     "10:00:00 boot: starting services\n"
     "10:06:59 cron: idle\n"
     "10:07:00 df: /data 12G free\n"
     "10:07:01 my_app: cache warmed\n"
     "10:07:02 net: link up at 1000 Mb/s",
     "The condition is not present, so no action is taken.",
     "no action"),
    ("Notify me when the disk is full",
     "10:00:00 boot: starting services\n"
     "10:06:59 cron: idle\n"
     "10:07:00 df: /data 0G free, No space left on device\n"
     "10:07:01 my_app: write failed\n"
     "10:07:02 net: link up at 1000 Mb/s",
     "The disk is full; report it to the system log.",
     'echo "ALERT: /data is full" > /dev/slog2/error'),
]

# Every entry in a letter page's table of contents: an <a> to topic/<letter>/<file>.
# We take the name from the link text and read the description from the page itself,
# so entries whose tooltip is absent are still covered.
ALL_LINK_RE = re.compile(r'<a href="[^"]*?/topic/([a-z])/([^"/]+\.html)"[^>]*>(.*?)</a>', re.S)
SYNTAX_RE = re.compile(r"(?:Syntax|Synopsis|Usage):</h2>\s*<pre[^>]*>(.*?)</pre>", re.S)
# The page's own short description is the first shortdesc paragraph after the <h1>
# (the earlier ones belong to the breadcrumb/tooltips and repeat the book blurb).
DESC_RE = re.compile(r'</h1>.*?<p class="[^"]*shortdesc[^"]*">(.*?)</p>', re.S)
# The full "Options" definition list and the prose "Description" section; these ground
# the help answers and the LLM command synthesis.
OPTIONS_RE = re.compile(r"Options:</h2>\s*(<dl.*?</dl>)", re.S)
OPTION_PAIR_RE = re.compile(r"<dt[^>]*>(.*?)</dt>\s*<dd[^>]*>(.*?)</dd>", re.S)
DESCRIPTION_RE = re.compile(r"Description:</h2>(.*?)(?=<h2|<div class=\"[^\"]*relinfo)", re.S)

QNX_TAG = " (QNX-specific; does not generalize to Linux)"


def fetch(url: str, retries: int = 3) -> str | None:
    req = urllib.request.Request(url, headers={"User-Agent": "qnx-tui-dataset/1.0"})
    for attempt in range(retries):
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                return resp.read().decode("utf-8", "replace")
        except (urllib.error.URLError, TimeoutError) as exc:
            if attempt == retries - 1:
                print(f"  ! {url}: {exc}", file=sys.stderr)
                return None
            time.sleep(1.5 * (attempt + 1))
    return None


def strip_tags(fragment: str) -> str:
    text = re.sub(r"<[^>]+>", "", fragment)
    text = html.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def parenthetical_free(desc: str) -> str:
    # Drop trailing qualifiers like "(POSIX, toybox)" or "(QNX OS)".
    return re.sub(r"\s*\([^)]*\)\s*$", "", desc).strip(" .")


# Leading verbs common in the Utilities Reference descriptions. Used only to decide
# whether a description can be framed as an intent ("how do i <verb> ..."); otherwise
# the question is phrased around the command name.
VERBS = frozenset({
    "report", "display", "print", "list", "show", "change", "create", "delete",
    "remove", "copy", "move", "rename", "kill", "stop", "start", "restart", "send",
    "receive", "watch", "monitor", "search", "find", "sort", "merge", "split",
    "join", "set", "get", "write", "read", "compile", "convert", "check", "test",
    "mount", "unmount", "trace", "control", "manage", "generate", "calculate",
    "update", "repair", "format", "dump", "load", "run", "execute", "invoke",
    "launch", "query", "reset", "refresh", "scan", "sync", "verify", "encrypt",
    "decrypt", "hash", "compress", "decompress", "archive", "extract", "count",
    "measure", "benchmark", "sleep", "wait", "trigger", "notify", "log", "tail",
    "follow", "redirect", "filter", "parse", "validate", "build", "package",
    "install", "upload", "download", "transfer", "ping", "probe", "configure",
    "enumerate", "allocate", "free", "lock", "unlock", "schedule", "suspend",
    "resume", "terminate", "slay", "reload", "reconnect", "broadcast", "publish",
    "subscribe", "connect", "disconnect", "bind", "listen", "accept", "block",
    "unblock", "attach", "detach", "open", "close", "flush", "truncate", "backup",
    "restore", "eject", "mount", "erase", "wipe", "swap", "mirror", "encrypt",
    "define", "specify", "declare", "describe", "provide", "perform", "switch",
})


def _pick(pool: list[str], start: int, n: int) -> list[str]:
    out: list[str] = []
    for k in range(len(pool)):
        v = pool[(start + k) % len(pool)]
        if v not in out:
            out.append(v)
        if len(out) == n:
            break
    return out


SYNONYMS = [
    ("create", "make"), ("create", "build"), ("image", "img"), ("image", "disk image"),
    ("remove", "delete"), ("delete", "remove"), ("display", "show"), ("display", "list"),
    ("information", "info"), ("terminate", "kill"), ("stop", "kill"), ("copy", "duplicate"),
    ("calculate", "compute"), ("obtain", "get"), ("print", "show"), ("medium", "media"),
]


def strip_articles(s: str) -> str:
    return re.sub(r"(?i)\b(?:a|an|the)\s+", "", s)


def _soft_lower(d: str) -> str:
    if not d:
        return d
    first = d.split(" ", 1)[0]
    if first.isupper() or any(c.isupper() for c in first[1:]):
        return d
    return d[0].lower() + d[1:]


def _swap_word(p: str, a: str, b: str) -> str:
    return re.sub(r"(?i)\b" + re.escape(a) + r"\b", b, p, count=1)


def _synonym_forms(p: str, limit: int = 4) -> list[str]:
    out = [p]
    used: set[str] = set()
    for a, b in SYNONYMS:
        if len(out) >= limit:
            break
        if a in used:
            continue
        if re.search(r"(?i)\b" + re.escape(a) + r"\b", p):
            used.add(a)
            out.append(_swap_word(p, a, b))
    return out


def _split_list(raw: str) -> list[str]:
    parts = re.split(r"\s*,\s*|\s+or\s+|\s+and\s+", raw)
    out = []
    for x in parts:
        x = re.sub(r"(?i)^(or|and)\s+", "", x.strip()).strip(" .")
        x = _soft_lower(strip_articles(x))
        if x:
            out.append(x)
    return out


def _name_variants(name: str) -> list[str]:
    return [
        f"what does {name} do?",
        f"what is {name}?",
        f"how do i use {name}",
        f"how do i use {name}?",
        f"command for {name}",
        f"i need {name}",
        f"how to use {name}",
        f"show me {name}",
        f"what is {name} for?",
        f"help me with {name}",
        f"explain {name}",
        f"{name} command",
    ]


def command_variants(name: str, desc: str) -> list[str]:
    """Many casual, short phrasings: list items expanded, articles dropped, synonyms, mixed ?/~?."""
    d = parenthetical_free(desc)
    if _soft_lower(strip_articles(d).strip()).split(" ", 1)[0].lower().rstrip(".") not in VERBS:
        return _name_variants(name)
    items: list[str] = []
    m = re.search(r"(?i),?\s*(?:such as|e\.g\.,?|for example)\s+(.+)$", d)
    if m:
        items = _split_list(m.group(1))
        d = d[: m.start()].strip(" ,")
    main = _soft_lower(strip_articles(d).strip().rstrip("."))
    phrases = [main]
    if items and " " in main:
        head = main.rsplit(" ", 1)[0]
        phrases += [f"{head} {it}" for it in items]

    out: list[str] = []
    for p in phrases:
        out += [
            p, f"how to {p}", f"i want to {p}", f"need to {p}",
            f"how do i {p}?", f"can you {p}?", f"what is the command to {p}?",
        ]
        for sp in _synonym_forms(p, 4):
            if sp != p:
                out += [sp, f"how to {sp}", f"i want to {sp}"]
    out += [f"what does {name} do?", f"how do i use {name}", f"command for {name}", f"i need {name}"]

    uniq: list[str] = []
    for x in out:
        x = _soft_lower(x.strip())
        if x and x not in uniq and len(x) <= 90:
            uniq.append(x)
    return uniq[:40] or [f"what is the command for {name}?"]


def collect_entries(letter: str) -> list[tuple[str, str, str]]:
    """Return (letter, stem, name) for every topic/<letter>/<name>.html on the letter page."""
    doc = fetch(f"{BASE}/utils-{letter}.html")
    if not doc:
        return []
    seen: set[str] = set()
    out: list[tuple[str, str, str]] = []
    for m in ALL_LINK_RE.finditer(doc):
        if m.group(1) != letter:
            continue
        stem = m.group(2)[:-5]
        if stem in seen:
            continue
        seen.add(stem)
        out.append((letter, stem, strip_tags(m.group(3)) or stem))
    return out


def page_info(letter: str, stem: str) -> tuple[str, str | None, list[tuple[str, str]], str]:
    """Return (description, syntax, options, description_text) parsed from one utility page.

    `options` is the `Options:` list as (flag, meaning) pairs; `description_text` is the
    prose `Description:` section. Both ground the help answers and the LLM synthesis.
    """
    doc = fetch(f"{BASE}/{letter}/{stem}.html")
    if not doc:
        return "", None, [], ""
    dm = DESC_RE.search(doc)
    desc = strip_tags(dm.group(1)) if dm else ""
    sm = SYNTAX_RE.search(doc)
    syn = strip_tags(sm.group(1)) if sm else None
    opts: list[tuple[str, str]] = []
    om = OPTIONS_RE.search(doc)
    if om:
        opts = [(strip_tags(a), strip_tags(b)) for a, b in OPTION_PAIR_RE.findall(om.group(1))]
    drm = DESCRIPTION_RE.search(doc)
    descr = strip_tags(drm.group(1)) if drm else ""
    return desc, (syn or None), opts, descr


PORTABLE_TAGS = ("POSIX", "UNIX", "GNU", "toybox", "BSD", "(Linux")


def is_qnx_specific(desc: str) -> bool:
    # The reference tags QNX utilities "(QNX OS)"; untagged daemons/resmgrs are also
    # QNX-only. Anything tagged POSIX/UNIX/GNU/toybox/BSD is treated as portable.
    if "(QNX OS)" in desc or "(QNX)" in desc:
        return True
    return not any(tag in desc for tag in PORTABLE_TAGS)


def file_variants(path: str, desc: str) -> list[str]:
    """Casual, purpose-based questions for a configuration file (no path in the wording)."""
    d = parenthetical_free(desc)
    base = re.sub(r"(?i)\s*configuration files?$", "", d).strip()
    base = re.sub(r"(?i)^file for\s+", "", base).strip()
    base = re.sub(r"(?i)^configuration file for\s+", "", base).strip()
    base = re.sub(r"(?i)\s+configuration$", "", base).strip()
    base = re.sub(r"(?i)^(openssh|gnu|the)\s+", "", base).strip()
    base = base.lower()
    idx = int(hashlib.md5(path.encode()).hexdigest(), 16)
    if base.split(" ", 1)[0] in VERBS:
        # verb-phrase description: frame as an intent
        q_pool = [f"how do i {base}?", f"where do i {base}?"]
        s_pool = [base, f"how to {base}", f"i want to {base}", f"need to {base}"]
        return _pick(q_pool, idx, 2) + _pick(s_pool, idx + 1, 2)
    noun = f"{base} config" if "configuration file" in d.lower() else base
    plural = base.endswith("s")
    where = f"where are {noun}?" if plural else f"where is {noun}?"
    what = f"what are {noun}?" if plural else f"what is {noun}?"
    q_pool = [where, what, f"how do i view {noun}?"]
    s_pool = [f"show {noun}", f"view {noun}", f"how to view {noun}", f"i want to see {noun}", f"check {noun}"]
    return _pick(q_pool, idx, 2) + _pick(s_pool, idx + 1, 2)


def config_rows(path: str, desc: str) -> list[dict]:
    info = f"{path} — {desc} (configuration file)" if desc else f"{path} (configuration file)"
    if desc and "(QNX OS)" in desc:
        info += " (QNX-specific; does not generalize to Linux)"
    answer = f"{info}\n\ncommand: cat {path}"
    return [{"messages": [
        {"role": "system", "content": ASK_SYSTEM},
        {"role": "user", "content": q},
        {"role": "assistant", "content": answer},
    ]} for q in (QUESTIONS.get(path) or file_variants(path, desc))]


# ---------------------------------------------------------------------------
# LLM help: classify questions with Jev (OpenRouter) and synthesize commands
# with Cerebras. Results are cached in questions_cache.json (see QUESTIONS).
# ---------------------------------------------------------------------------
OPENROUTER_DECISIONS = "https://openrouter.ai/api/alpha/decisions"
OPENROUTER_CHAT = "https://openrouter.ai/api/v1/chat/completions"
JEV_MODEL = "typesafe/jev-1.13"
CEREBRAS_CHAT = "https://api.cerebras.ai/v1/chat/completions"
GEN_CMD_MODEL = "qwen-3.8-27b"
# If Cerebras runs out of credits, fall back to OpenRouter for chat completions.
FALLBACK_MODEL = "deepseek/deepseek-v4.1-flash"
_CEREBRAS_DEAD = False

# help = a general "what is / how do i use / its options / the default action" question.
# intent = a specific behaviour or nuance that needs a particular option/flag.
CLASSIFY_CRITERIA = {
    "help": ("asking generally what the command is or does, how to use or run it, its "
             "syntax or options, or to do its default/general action with no particular "
             "option or behaviour named"),
    "intent": ("asking for a specific behaviour, result, or nuance that requires a "
               "particular option or flag, not just the command's general or default use"),
}

# Operand rule: keep synthesized commands free of invented names.
_OPERAND_RULE = (
    "Operands: use one ONLY if the text above gives it (that exact value); otherwise use a "
    "generic placeholder such as <file>, <pid>, <dir>, or omit it. Never invent filenames, "
    "process names, or doc labels such as (host) or (target)."
)

# Cap the prose Description and the Options block embedded in help/fallback rows (some pages
# have multi-KB descriptions; help rows carrying the full text ran to ~100 KB / ~26k tokens).
_DESC_CAP = 600
_OPTS_CAP = 2000


def _cap_desc(descr: str) -> str:
    if len(descr) <= _DESC_CAP:
        return descr
    return descr[:_DESC_CAP].rsplit(" ", 1)[0] + " …"


def _options_block(opts: list[tuple[str, str]]) -> str:
    lines: list[str] = []
    total = 0
    for i, (k, v) in enumerate(opts):
        line = f"  {k}  {v}"
        if total and total + len(line) > _OPTS_CAP:
            lines.append(f"  … ({len(opts) - i} more options)")
            break
        lines.append(line)
        total += len(line) + 1
    return "\n".join(lines)


def _post(url: str, body: dict, headers: dict, timeout: int = 90, tries: int = 6) -> dict | None:
    data = json.dumps(body).encode()
    for attempt in range(tries):
        req = urllib.request.Request(url, data=data, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return json.load(resp)
        except urllib.error.HTTPError as exc:
            if exc.code == 429:  # rate limited: back off and retry
                time.sleep(2 ** attempt)
                continue
            print(f"  ! POST {url}: HTTP {exc.code}", file=sys.stderr)
            return None
        except Exception as exc:  # noqa: BLE001 - network errors are non-fatal
            print(f"  ! POST {url}: {exc}", file=sys.stderr)
            time.sleep(1.5 * (attempt + 1))
    print(f"  ! POST {url}: giving up after {tries} tries (429)", file=sys.stderr)
    return None


def jev_classify(name: str, desc: str, q: str) -> str | None:
    """Classify one question as "help" or "intent" via TypeSafe Jev; None on failure."""
    key = os.environ.get("OPENROUTER_API_KEY")
    if not key or not q:
        return None
    data = _post(OPENROUTER_DECISIONS, {
        "model": JEV_MODEL,
        "state": f"Command: {name} — {desc}. User question: {q}",
        "questions": {"class": {"type": "choice",
                                 "instructions": "Classify help vs intent.",
                                 "criteria": CLASSIFY_CRITERIA}},
    }, {"Authorization": f"Bearer {key}", "Content-Type": "application/json"}, timeout=60)
    if not data:
        return None
    ans = (data.get("answers") or {}).get("class") or {}
    ch = ans.get("choice")
    return ch if ch in ("help", "intent") else None


def _http(url: str, body: dict, headers: dict, timeout: int = 90,
          tries: int = 6) -> tuple[dict | None, int]:
    """POST and return (json, status). Retries 429 with backoff; returns the HTTP status so
    callers can detect credit/auth failures (e.g. 402)."""
    data = json.dumps(body).encode()
    status = 0
    for attempt in range(tries):
        req = urllib.request.Request(url, data=data, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return json.load(resp), 200
        except urllib.error.HTTPError as exc:
            status = exc.code
            if exc.code == 429:  # rate limited: back off and retry
                time.sleep(2 ** attempt)
                continue
            print(f"  ! POST {url}: HTTP {exc.code}", file=sys.stderr)
            return None, status
        except Exception as exc:  # noqa: BLE001 - network errors are non-fatal
            print(f"  ! POST {url}: {exc}", file=sys.stderr)
            time.sleep(1.5 * (attempt + 1))
    print(f"  ! POST {url}: giving up after {tries} tries (last HTTP {status})", file=sys.stderr)
    return None, status


def _content(data: dict | None) -> str | None:
    try:
        return data["choices"][0]["message"]["content"].strip()
    except (KeyError, IndexError, AttributeError, TypeError):
        return None


def _openrouter_chat(payload: dict) -> str | None:
    """Chat completion via OpenRouter (used when Cerebras is out of credits)."""
    key = os.environ.get("OPENROUTER_API_KEY")
    if not key:
        return None
    body = {"model": FALLBACK_MODEL, "messages": payload["messages"],
            "temperature": payload.get("temperature", 0.3),
            # The fallback model reasons before answering; give it room so the answer
            # isn't starved of tokens (which shows up as empty content).
            "max_tokens": max(payload.get("max_tokens", 300), 1500)}
    if "response_format" in payload:
        body["response_format"] = payload["response_format"]
    body["reasoning_effort"] = payload.get("reasoning_effort", "none")
    data, _ = _http(OPENROUTER_CHAT, body,
                    {"Authorization": f"Bearer {key}", "Content-Type": "application/json"})
    return _content(data)


def _cerebras(payload: dict) -> str | None:
    """Chat completion via Cerebras; falls back to OpenRouter if Cerebras is out of credits."""
    global _CEREBRAS_DEAD
    key = os.environ.get("CEREBRAS_API_KEY")
    if key and not _CEREBRAS_DEAD:
        data, status = _http(CEREBRAS_CHAT, payload,
                             {"Authorization": f"Bearer {key}", "Content-Type": "application/json"})
        if data is not None:
            return _content(data)
        if status in (401, 402, 403):
            print(f"  ! Cerebras unavailable (HTTP {status}); using OpenRouter/{FALLBACK_MODEL}",
                  file=sys.stderr)
            _CEREBRAS_DEAD = True
    return _openrouter_chat(payload)


def _flags_allowed(syn: str, opts: list[tuple[str, str]]) -> tuple[set[str], set[str]]:
    """Short flags and long options the utility accepts (synopsis unions Options list)."""
    flags: set[str] = set()
    long: set[str] = set()
    for grp in re.findall(r"\[([^\]]*)\]", syn):
        for tok in grp.split():
            m = re.fullmatch(r"-([A-Za-z]{2,})", tok)
            if m:
                flags.update("-" + ch for ch in m.group(1))
            elif re.fullmatch(r"-[A-Za-z]", tok):
                flags.add(tok)
    for k, _ in opts:
        kk = k.split()[0]
        if re.fullmatch(r"-[A-Za-z]", kk):
            flags.add(kk)
    for m in re.finditer(r"--[A-Za-z][\w-]*", syn):
        long.add(m.group(0)[2:].split("=")[0])
    for k, _ in opts:
        if k.startswith("--"):
            m = re.match(r"--([A-Za-z][\w-]*)", k)
            if m:
                long.add(m.group(1))
    return flags, long


def _page_words(descr: str, syn: str, opts: list[tuple[str, str]]) -> set[str]:
    text = descr + " " + syn + " " + " ".join(k + " " + v for k, v in opts)
    return {w.lower() for w in re.findall(r"[A-Za-z0-9][\w.+-]*", text)}


def _cmd_of(text: str) -> str:
    _, _, cmd = text.partition("command: ")
    return cmd.splitlines()[0].strip() if cmd else ""


def _syntax_ok(cmd: str, base: str, flags: set[str], long: set[str], pw: set[str],
               strict_operands: bool = True) -> tuple[bool, str]:
    """Deterministic check: head must be the utility, flags must exist, operands must be
    placeholders / path-like / quantities / values present on the page (no fabrication).

    With `strict_operands=False` the operand test is skipped (used when a semantic verifier
    judges the command) so positional-key tools like `ar rcs …` are not wrongly rejected.
    """
    toks = cmd.split()
    if not toks:
        return False, "empty command"
    if toks[0].split("/")[-1].lower() != base:
        return False, f"head must be '{base}'"
    for m in re.finditer(r"(?<![\w-])(-{1,2}[A-Za-z][\w-]*)", cmd):
        f = m.group(1)
        if f.startswith("--"):
            if f[2:].split("=")[0] not in long:
                return False, f"unknown option {f}"
        else:
            for ch in f[1:]:
                if "-" + ch not in flags:
                    return False, f"unknown flag {f}"
    for t in toks[1:]:
        if t.startswith("-"):
            continue
        tt = t.strip("\"'").strip()
        if ("<" in tt or tt.startswith("[") or re.fullmatch(r"%\w+", tt)
                or re.fullmatch(r"[-\d.,:]+", tt) or re.fullmatch(r"[/~.][\w/.-]*", tt)):
            continue
        if "(" in tt or ")" in tt:
            return False, f"doc label '{t}' in command"
        w = tt.strip("[]()").lower()
        if w and w in pw:
            continue
        if not strict_operands:
            continue
        return False, f"invented operand '{t}'"
    return True, "ok"


def _context(base: str, desc: str, syn: str, opts: list[tuple[str, str]], descr: str) -> str:
    ob = "\n".join(f"{k}: {v}" for k, v in opts)
    # Keep the model input small: the options + synopsis carry the grounding; the prose
    # Description is trimmed (it can be several KB on some pages) to bound token cost.
    return (f"Command: {base}\nDescription: {desc}\n\nDescription text:\n{_cap_desc(descr)}\n\n"
            f"Syntax: {syn}\n\nAll options:\n{ob}")


def _verify(name: str, question: str, cmd: str, opts: list[tuple[str, str]]) -> tuple[str, str]:
    """Reasonableness verdict via Jev (OpenRouter Decisions): ok / wrong / none.

    Uses the cheap System-One decision model rather than Cerebras so verification
    doesn't double the generation bill.
    """
    key = os.environ.get("OPENROUTER_API_KEY")
    if not key:
        return "ok", ""
    state = ("Command options (flag: meaning):\n" + "\n".join(f"{k}: {v}" for k, v in opts)
             + f"\n\nUser request: {question}\nProposed command: {cmd}")
    data = _post(OPENROUTER_DECISIONS, {
        "model": JEV_MODEL,
        "state": state,
        "questions": {"verdict": {
            "type": "choice",
            "instructions": "Does the proposed command accomplish the user's request?",
            "criteria": {
                "ok": "the command would accomplish the request (fine even if another option "
                      "could also work, or if the default behaviour satisfies it)",
                "wrong": "the command would NOT accomplish the request, but a different option "
                         "in the list would",
                "none": "NO option in the list can accomplish the request",
            }}},
    }, {"Authorization": f"Bearer {key}", "Content-Type": "application/json"}, timeout=60)
    if not data:
        return "ok", ""
    ans = (data.get("answers") or {}).get("verdict") or {}
    v = ans.get("choice")
    return (v, "") if v in ("ok", "wrong", "none") else ("ok", "")


def _verify_cerebras(name: str, question: str, cmd: str,
                     opts: list[tuple[str, str]]) -> tuple[str, str]:
    """Reasonableness verdict via Cerebras (accurate) -- used to recover fallback answers."""
    out = _cerebras({"model": GEN_CMD_MODEL, "messages": [
        {"role": "system", "content": "You check whether a proposed QNX command accomplishes a "
                                      "request. Judge reasonableness, not perfection. JSON only."},
        {"role": "user", "content": "Options (flag: meaning):\n"
         + "\n".join(f"{k}: {v}" for k, v in opts)
         + f"\n\nUser request: {question}\nProposed command: {cmd}\n\n"
         'Return strict JSON {"verdict":"ok"|"wrong"|"none","why":"<short>"}. '
         'ok = the command WOULD accomplish the request (default behaviour counts). '
         'wrong = it would not, but a different option would. none = no option can.'}],
        "response_format": {"type": "json_object"}, "temperature": 0.0, "max_tokens": 150})
    if not out:
        return "ok", ""
    try:
        d = json.loads(out)
        return d.get("verdict", "ok"), d.get("why", "")
    except Exception:  # noqa: BLE001
        return "ok", ""


def _verify_bare(name: str, question: str, cmd: str,
                 opts: list[tuple[str, str]]) -> tuple[str, str]:
    """Strict bare-command check: is `<cmd>` alone (no options, no arguments) enough?"""
    out = _cerebras({"model": GEN_CMD_MODEL, "messages": [
        {"role": "system", "content": "You check whether running a QNX utility with NO options "
                                      "and NO arguments accomplishes a request. JSON only."},
        {"role": "user", "content": f"Utility: {cmd}\nUser request: {question}\n\n"
         'Return strict JSON {"verdict":"ok"|"wrong","why":"<short>"}. '
         f'ok = running just "{cmd}" with no options and no arguments would fully accomplish the '
         'request. wrong = it would not (it needs a flag or an argument, or the utility does not '
         'do this).'}],
        "response_format": {"type": "json_object"}, "temperature": 0.0, "max_tokens": 120})
    if not out:
        return "wrong", ""
    try:
        d = json.loads(out)
        return d.get("verdict", "wrong"), d.get("why", "")
    except Exception:  # noqa: BLE001
        return "wrong", ""


def synthesize_command(name: str, base: str, desc: str, syn: str,
                       opts: list[tuple[str, str]], descr: str, question: str,
                       tries: int = 3, verify_fn=_verify,
                       strict_operands: bool = True) -> str | None:
    """One assistant body (short sentence + `command:` line) for an intent question.

    Returns None (drop the row) if the command never passes the syntax check and the
    semantic verify, or if no option can satisfy the request.
    """
    ctx = _context(base, desc, syn, opts, descr)
    flags, long = _flags_allowed(syn, opts)
    pw = _page_words(descr, syn, opts)
    prior = ""
    for _ in range(tries):
        out = _cerebras({"model": GEN_CMD_MODEL, "messages": [
            {"role": "system", "content": "You pick the exact QNX shell command. Plain text only."},
            {"role": "user", "content": ctx + f"\n\nUser request: {question}\n\nReply one short "
             "sentence, then a final line exactly:\ncommand: <best concrete invocation>.\n"
             + _OPERAND_RULE + prior}],
            "reasoning_effort": "none", "temperature": 0.3, "max_tokens": 300})
        if not out:
            return None
        ok, why = _syntax_ok(_cmd_of(out), base, flags, long, pw, strict_operands)
        if not ok:
            prior = f"\n\nIMPORTANT: previous answer failed: {why}. Fix the operand/flag and try again."
            continue
        verdict, vwhy = verify_fn(name, question, _cmd_of(out), opts)
        if verdict == "ok":
            return out
        if verdict == "none":
            return None
        extra = f" ({vwhy})" if vwhy else ""
        prior = (f"\n\nIMPORTANT: the option you chose is wrong{extra}. "
                 "Pick the option whose description matches the request.")
    return None


def _uses_flag(cmd: str, flag: str) -> bool:
    """True if `cmd` invokes `flag` (a short flag may be bundled, e.g. -a in -aU)."""
    if flag.startswith("--"):
        return re.search(r"(?<![\w-])" + re.escape(flag) + r"(?![\w-])", cmd) is not None
    ch = flag[1]
    for m in re.finditer(r"(?<![\w-])-([A-Za-z]+)", cmd):
        if ch in m.group(1):
            return True
    return False


def synthesize_coverage(name: str, base: str, desc: str, syn: str,
                        opts: list[tuple[str, str]], descr: str,
                        flag: str, fdesc: str, tries: int = 3) -> dict | None:
    """A {question, explanation, command} row that exercises `flag`, or None."""
    ctx = _context(base, desc, syn, opts, descr)
    flags, long = _flags_allowed(syn, opts)
    pw = _page_words(descr, syn, opts)
    prior = ""
    for _ in range(tries):
        out = _cerebras({"model": GEN_CMD_MODEL, "messages": [
            {"role": "system", "content": "You write one short casual user question and the "
                                          "matching QNX command. JSON only."},
            {"role": "user", "content": ctx + f"\n\nTarget option: {flag} — {fdesc}\n\n"
             + _OPERAND_RULE + prior + "\n\n"
             + 'Return strict JSON {"question":"<3-14 word lowercase casual request implying this '
               'option, naming no specific file or process>","explanation":"<one short sentence '
               'naming the option>","command":"<' + base + ' with this option>"}'}],
            "response_format": {"type": "json_object"}, "reasoning_effort": "none",
            "temperature": 0.6, "max_tokens": 300})
        if not out:
            return None
        try:
            j = json.loads(out)
        except Exception:  # noqa: BLE001
            continue
        cmd = j.get("command", "").strip()
        ok, why = _syntax_ok(cmd, base, flags, long, pw)
        if ok and _uses_flag(cmd, flag):
            return {"question": j.get("question", "").strip(),
                    "explanation": j.get("explanation", "").strip(),
                    "command": cmd}
        if ok:
            why = f"the command must use the target option {flag}"
        prior = (f"\n\nIMPORTANT: previous command failed: {why}. Use the target option, "
                 "no doc label; a <placeholder> or omit the operand.")
    return None


def _row(question: str, answer: str) -> dict:
    return {"messages": [
        {"role": "system", "content": ASK_SYSTEM},
        {"role": "user", "content": question},
        {"role": "assistant", "content": answer},
    ]}


def pick_help(helps: list[str], n: int = 2) -> list[str]:
    """Choose up to n representative help questions (preferring explicit 'what does …' frames)."""
    a = [q for q in helps if re.match(r"(?i)^what (does|is)", q)]
    b = [q for q in helps if q not in a and re.match(r"(?i)(tell me|explain|help me|how to use)", q)]
    c = [q for q in helps if q not in a and q not in b]
    return (a + b + c)[:n]


def _synopsis_body(info: str, descr: str, syn: str) -> str:
    """Honest fallback answer: the page description followed by the syntax synopsis.

    Used when no single option can satisfy a question (e.g. driver/daemon pages),
    matching the non-runnable `command: <synopsis>` style of the help rows.
    """
    head = f"{info}\n\n{_cap_desc(descr)}" if descr else info
    return f"{head}\n\ncommand: {syn}"


def _fallback_question(base: str, flag: str, fdesc: str) -> str:
    """Deterministic question for a flag that has no synthesized coverage row."""
    core = re.sub(r"^\([^)]*\)\s*", "", (fdesc or "").strip().rstrip(".").lower())
    q = f"how do i {core}" if core else f"what does the {flag} option do?"
    return q[:90]


def utility_rows(name: str, desc: str, syn: str,
                 opts: list[tuple[str, str]], descr: str, no_llm: bool = False) -> list[dict]:
    """Build every row for one utility: help (full options), intent, and flag coverage.

    Labels/answers live in QUESTIONS[name] = {"help":[...], "intent":[...], "answers":{q: body},
    "coverage":{flag: {question, explanation, command}}, "fallback_qs":[...],
    "fallback_flags":{flag: question}}. Missing answers are synthesized and cached; anything no
    option can satisfy falls back to an honest description + synopsis row (_synopsis_body).
    """
    base = re.split(r"\s*\(", name)[0].strip()
    if desc:
        info = f"{name} — {desc}".rstrip(" .")
        if is_qnx_specific(desc):
            info += QNX_TAG
    else:
        info = name

    entry = QUESTIONS.get(name)
    if not isinstance(entry, dict):
        entry = {"help": [], "intent": []}
        QUESTIONS[name] = entry
    helps = entry.setdefault("help", [])
    intents = entry.setdefault("intent", [])
    answers = entry.setdefault("answers", {})
    coverage = entry.setdefault("coverage", {})
    fallback_qs = entry.setdefault("fallback_qs", [])
    fallback_flags = entry.setdefault("fallback_flags", {})

    rows: list[dict] = []

    # Help: up to two questions, each carrying the full option list + synopsis.
    ob = _options_block(opts)
    opts_section = f"\n\nOptions:\n{ob}" if ob else ""
    help_body = f"{info}\n\n{_cap_desc(descr)}{opts_section}\n\ncommand: {syn}"
    for q in pick_help(helps, 2):
        rows.append(_row(q, help_body))

    flags, _ = _flags_allowed(syn, opts)
    fb_body = _synopsis_body(info, descr, syn)

    # Intent: cached answer, else synthesize; anything impossible gets the synopsis fallback.
    def _intent(q: str) -> tuple[str | None, bool]:
        if q in fallback_qs:
            return None, True  # already recovered -> synopsis
        ans = answers.get(q)
        if ans is None and not no_llm:
            ans = synthesize_command(name, base, desc, syn, opts, descr, q)
        return ans, False

    with ThreadPoolExecutor(max_workers=4) as ex:
        ires = list(ex.map(_intent, intents))
    used: set[str] = set()
    for q, (ans, already_fallback) in zip(intents, ires):
        if already_fallback:
            rows.append(_row(q, fb_body))
            continue
        if ans is None:
            fallback_qs.append(q)  # recover: honest description + synopsis
            rows.append(_row(q, fb_body))
            continue
        answers[q] = ans
        used |= set(re.findall(r"(?<![\w-])-[A-Za-z]+", _cmd_of(ans)))
        rows.append(_row(q, f"{info}\n\n{ans}"))

    # Coverage: one row per flag that no intent exercise touched.
    todo = [f for f in sorted(flags) if f not in used and f not in coverage and f not in fallback_flags]
    if todo and not no_llm:
        def _cov(f: str) -> tuple[str, dict | None]:
            fd = next((d for k, d in opts if k.split()[0].strip(",") == f), "")
            return f, synthesize_coverage(name, base, desc, syn, opts, descr, f, fd)

        with ThreadPoolExecutor(max_workers=4) as ex:
            cres = list(ex.map(_cov, todo))
        for f, c in cres:
            if c:
                coverage[f] = c
    for f in sorted(flags):
        if f in used:
            continue
        cov = coverage.get(f)
        if cov is not None:
            rows.append(_row(cov["question"],
                             f'{info}\n\n{cov["explanation"]}\n\ncommand: {cov["command"]}'))
            continue
        # Recover: no synthesized coverage row -> honest description + synopsis.
        if f not in fallback_flags:
            fd = next((d for k, d in opts if k.split()[0].strip(",") == f), "")
            fallback_flags[f] = _fallback_question(base, f, fd)
        rows.append(_row(fallback_flags[f], fb_body))
    return rows


def rows_for(name: str, desc: str, syn: str) -> list[dict]:
    """Deprecated flat fallback (used only when no labels/options are available)."""
    if desc:
        info = f"{name} — {desc}".rstrip(" .")
        if is_qnx_specific(desc):
            info += QNX_TAG
    else:
        info = name
    answer = f"{info}\n\ncommand: {syn}"
    return [_row(q, answer) for q in (QUESTIONS.get(name) or command_variants(name, desc))]


def entry_from_page(letter: str, stem: str, name: str) -> dict:
    desc, syn, opts, descr = page_info(letter, stem)
    return {"letter": letter, "stem": stem, "name": name, "desc": desc,
            "syn": syn, "opts": opts, "descr": descr}


def gather_entries(args) -> list[dict]:
    """Entries (letter, stem, name, desc, syn, opts, descr) via --only-utils, the scrape
    cache, or a fresh scrape of the Utilities Reference."""
    if args.only_utils:
        want = {s.strip() for s in args.only_utils.split(",") if s.strip()}
        found: list[dict] = []
        for letter in LETTERS:
            for (l, stem, name) in collect_entries(letter):
                if name in want:
                    found.append(entry_from_page(l, stem, name))
                    time.sleep(0.05)
            if {e["name"] for e in found} >= want:
                break
        print(f"only: fetched {len(found)} entries ({', '.join(e['name'] for e in found)})")
        return found
    if args.cache and not args.no_cache and os.path.exists(args.cache):
        with open(args.cache, encoding="utf-8") as fh:
            entries = json.load(fh)
        print(f"loaded {len(entries)} entries from cache {args.cache}")
        return entries
    entries: list[dict] = []
    for letter in LETTERS:
        found = collect_entries(letter)
        print(f"  {letter.upper()}: {len(found)} utilities")
        for (l, stem, name) in found:
            entries.append(entry_from_page(l, stem, name))
            time.sleep(0.05)  # be polite to the docs server
            if args.limit and len(entries) >= args.limit:
                break
        if args.limit and len(entries) >= args.limit:
            break
    if args.cache:
        with open(args.cache, "w", encoding="utf-8") as fh:
            json.dump(entries, fh, ensure_ascii=False, indent=1)
        print(f"wrote scrape cache -> {args.cache} ({len(entries)} entries)")
    return entries


def classify_entries(entries: list[dict]) -> int:
    """Turn any flat (unlabeled) question list into {"help":[...], "intent":[...]} via Jev."""
    changed = 0
    for e in entries:
        name = e.get("name", "")
        if name.startswith("/"):
            continue  # configuration files are always viewed with cat
        v = QUESTIONS.get(name)
        if not isinstance(v, list) or not v:
            continue
        desc = e.get("desc", "")
        help_qs: list[str] = []
        intent_qs: list[str] = []
        with ThreadPoolExecutor(max_workers=8) as ex:
            labels = list(ex.map(lambda q: jev_classify(name, desc, q), v))
        for q, c in zip(v, labels):
            (help_qs if c == "help" else intent_qs).append(q)
        QUESTIONS[name] = {"help": help_qs, "intent": intent_qs}
        changed += 1
    return changed


def recover_fallbacks(entries: list[dict], workers: int = 3) -> int:
    """Re-attempt synopsis-fallback intents with the accurate Cerebras verifier.

    For each fallback question: try a synthesized flag command, else try the bare command,
    else leave it as the synopsis fallback. Recovers the questions the (noisy) Jev verifier
    wrongly rejected. Returns the number recovered.
    """
    by_name = {e["name"]: e for e in entries}
    # Demote weak bare answers from an earlier lenient pass so they get re-evaluated strictly.
    for name, ent in QUESTIONS.items():
        if not isinstance(ent, dict):
            continue
        answers = ent.get("answers")
        if not isinstance(answers, dict):
            continue
        fq = ent.setdefault("fallback_qs", [])
        for q, a in list(answers.items()):
            if a.startswith("Run ") and "with no options for this." in a:
                del answers[q]
                if q not in fq:
                    fq.append(q)

    tasks: list[tuple[str, dict, str]] = []
    for name, ent in QUESTIONS.items():
        if not isinstance(ent, dict):
            continue
        e = by_name.get(name)
        if not e or not e.get("syn"):
            continue
        for q in ent.get("fallback_qs", []):
            tasks.append((name, e, q))
    print(f"recover: re-synthesizing {len(tasks)} fallback answers "
          f"(Cerebras verify, {workers} workers)")

    def work(t: tuple[str, dict, str]) -> tuple[str, str, str | None]:
        name, e, q = t
        base = re.split(r"\s*\(", name)[0].strip()
        ans = synthesize_command(name, base, e.get("desc", ""), e["syn"], e.get("opts", []),
                                 e.get("descr", ""), q, verify_fn=_verify_cerebras,
                                 strict_operands=False)
        if ans is None and _verify_bare(name, q, base, e.get("opts", []))[0] == "ok":
            ans = f"Run {base} with no options for this.\n\ncommand: {base}"
        return name, q, ans

    with ThreadPoolExecutor(max_workers=workers) as ex:
        res = list(ex.map(work, tasks))
    recovered = 0
    for name, q, ans in res:
        if ans is None:
            continue
        ent = QUESTIONS[name]
        ent.setdefault("answers", {})[q] = ans
        fq = ent.get("fallback_qs", [])
        if q in fq:
            fq.remove(q)
        recovered += 1
    return recovered


def build_rows(entries: list[dict], no_llm: bool = False, flush=None) -> list[dict]:
    rows: list[dict] = []
    for i, e in enumerate(entries, 1):
        name = e.get("name", "")
        desc = e.get("desc", "")
        if name.startswith("/"):
            rows += config_rows(name, desc)  # configuration files are viewed with cat
        else:
            syn = e.get("syn")
            if syn and len(syn) <= 300:
                rows += utility_rows(name, desc, syn, e.get("opts", []), e.get("descr", ""), no_llm)
        if flush and i % 20 == 0:
            flush()
            print(f"  ... built {i}/{len(entries)} utilities")
    return rows


def action_row(action: str, log_sample: str, info: str, command: str) -> dict:
    user = (
        f"ACTION: {action}\n\nLOG LINES:\n{log_sample}\n---\n"
        "Some lines may be unrelated. If the ACTION applies to any of these lines, "
        "reply with a short note and a final `command:` line; otherwise reply exactly: no action"
    )
    answer = "no action" if command.strip().lower() == "no action" else f"{info}\n\ncommand: {command}"
    return {"messages": [
        {"role": "system", "content": ACTION_SYSTEM},
        {"role": "user", "content": user},
        {"role": "assistant", "content": answer},
    ]}


def build_action_rows() -> list[dict]:
    return [action_row(*seed) for seed in ACTION_SEEDS]


def sha_bucket(text: str) -> int:
    return int(hashlib.md5(text.encode()).hexdigest(), 16) % 100


def split_rows(rows: list[dict], eval_pct: int = 10) -> tuple[list[dict], list[dict]]:
    train, ev = [], []
    for row in rows:
        (ev if sha_bucket(row["messages"][1]["content"]) < eval_pct else train).append(row)
    return train, ev


def is_action_row(row: dict) -> bool:
    return row["messages"][1]["content"].startswith("ACTION:")


def dedupe_rows(rows: list[dict]) -> list[dict]:
    seen: set[str] = set()
    out: list[dict] = []
    for row in rows:
        key = json.dumps(row["messages"], ensure_ascii=False)
        if key not in seen:
            seen.add(key)
            out.append(row)
    return out


def ensure_action_eval(train: list[dict], ev: list[dict], minimum: int = 2) -> tuple[list[dict], list[dict]]:
    # The curated action set is tiny; reserve a few for eval so the capability is held out too.
    need = minimum - sum(1 for r in ev if is_action_row(r))
    if need <= 0:
        return train, ev
    kept: list[dict] = []
    moved = 0
    for r in train:
        if moved < need and is_action_row(r):
            ev.append(r)
            moved += 1
        else:
            kept.append(r)
    return kept, ev


def ensure_eval(train: list[dict], ev: list[dict]) -> tuple[list[dict], list[dict]]:
    # A tiny dataset can hash entirely into train; keep at least one eval row.
    if not ev and len(train) > 1:
        ev = [train.pop()]
    return train, ev


def write_jsonl(path: str, rows: list[dict]) -> None:
    with open(path, "w", encoding="utf-8") as fh:
        for row in rows:
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(f"wrote {len(rows):>5} rows -> {path}")


def write_card(path: str, train: int, ev: int, n_actions: int) -> None:
    front = (
        "---\n"
        "license: other\n"
        "license_name: qnx-documentation-derived\n"
        "pretty_name: qnx-utilities\n"
        "task_categories:\n"
        "- text-generation\n"
        "language:\n"
        "- en\n"
        "tags:\n"
        "- qnx\n"
        "- command-line\n"
        "- sft\n"
        "- conversational\n"
        "size_categories:\n"
        "- 1K<n<10K\n"
        "configs:\n"
        "- config_name: default\n"
        "  data_files:\n"
        "  - split: train\n"
        "    path: qnx_utilities.jsonl\n"
        "  - split: eval\n"
        "    path: qnx_utilities_eval.jsonl\n"
        "---\n\n"
    )
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(
            front +
            "# qnx-utilities\n\n"
            "Instruction/answer pairs for the `xman` QNX 8.0 command assistant, in two styles in the "
            "same dataset (one `messages` schema, split into train/eval):\n\n"
            "- **ask** — a plain-language question -> a short explanation and a final `command:` line "
            "(`xman --ask`). Includes configuration files (viewed with `cat <path>`). "
            "QNX-specific utilities are tagged \"(QNX-specific; does not generalize to Linux)\".\n"
            "- **action** — an ACTION plus log lines -> `command:` or exactly `no action` "
            f"(`xman --tail FILE --action \"...\"`); {n_actions} rows.\n\n"
            "- Format: Hugging Face conversational SFT (`messages`, roles system/user/assistant).\n"
            f"- Splits: {train} train, {ev} eval.\n\n"
            "## Provenance\n\n"
            "Derived from the QNX SDP 8.0 Utilities Reference "
            "(https://www.qnx.com/developers/docs/8.0/com.qnx.doc.neutrino.utilities/topic/about.html); "
            "action rows also use `/dev/slog2/<severity>` (slogger2). "
            "The QNX documentation is (C) BlackBerry Limited; this dataset stores derived "
            "instruction/answer pairs (utility descriptions and syntax), not full page reproductions.\n"
        )
    print(f"wrote dataset card -> {path}")


def _command_of(answer: str) -> str:
    _, _, cmd = answer.partition("\n\ncommand: ")
    return cmd.strip()


def _bin_of(command_line: str) -> str:
    """Just the command name: first token, path-stripped, no options/arguments."""
    toks = command_line.strip().split()
    if not toks:
        return command_line.strip()
    if len(toks) >= 2 and toks[0].lower() == "no" and toks[1].lower() == "action":
        return "no action"
    return os.path.basename(toks[0])


def append_readme_tables(path: str, rows: list[dict]) -> None:
    """Append two tables: explanations (one random question per command) and detailed actions."""
    expl: dict[tuple[str, str], list[str]] = {}
    acts: list[tuple[str, str, str]] = []  # (action, log_lines, result command)
    for r in rows:
        user = r["messages"][1]["content"]
        ans = r["messages"][2]["content"]
        if user.startswith("ACTION:"):
            action = user.splitlines()[0].split("ACTION:", 1)[-1].strip()
            logs = user.split("LOG LINES:\n", 1)[-1].split("\n---", 1)[0].strip() if "LOG LINES:" in user else ""
            acts.append((action, logs, _command_of(ans) or "no action"))
        else:
            typ = "QNX" if "(QNX-specific" in ans else "Linux"
            expl.setdefault((typ, _command_of(ans)), []).append(user)

    def esc(s: str) -> str:
        return s.replace("|", "\\|").replace("\n", "<br>").strip()

    lines = ["", "**Explanations (QNX / Linux)**", "",
             "| command | question | type |", "| --- | --- | --- |"]

    # QNX entries first, then Linux; each group in reverse alphabetical order by command.
    def _cmd_key(item: tuple[str, str]) -> tuple[str, str]:
        return (_bin_of(item[1]), item[1])

    qnx_keys = sorted((k for k in expl if k[0] == "QNX"), key=_cmd_key, reverse=True)
    linux_keys = sorted((k for k in expl if k[0] == "Linux"), key=_cmd_key, reverse=True)
    for (typ, full) in qnx_keys + linux_keys:
        pool = expl[(typ, full)]
        i = int(hashlib.md5(f"{typ}{full}".encode()).hexdigest(), 16) % len(pool)
        lines.append(f"| {esc(_bin_of(full))} | {esc(pool[i])} | {typ} |")

    lines += ["", "**Actions (watch the `slog2info` stream, run when the user action applies)**", "",
              "| action | log lines | result command | outcome | how to run |",
              "| --- | --- | --- | --- | --- |"]
    for action, logs, cmd in acts:
        outcome = "no action" if cmd.lower() == "no action" else "triggers"
        run = f'slog2info -w -S | xman --action "{action}"'
        lines.append(f"| {esc(action)} | {esc(logs)} | {esc(cmd)} | {outcome} | {esc(run)} |")

    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    print(f"appended README tables -> {path} (explanations={len(expl)}, actions={len(acts)})")


def push(repo: str, train_path: str, eval_path: str, card_path: str | None = None,
         private: bool = True) -> None:
    """Upload the built files (and card) to a Hub **dataset** repo.

    Private by default. Uses the Hub API directly (rather than
    `DatasetDict.push_to_hub`) so the hand-written dataset card in `card_path`
    becomes the repo `README.md` instead of a generated one.
    """
    from huggingface_hub import HfApi, create_repo  # imported lazily

    create_repo(repo, repo_type="dataset", private=private, exist_ok=True)
    api = HfApi()
    api.upload_file(path_or_fileobj=train_path, path_in_repo="qnx_utilities.jsonl",
                    repo_id=repo, repo_type="dataset", commit_message="Upload train split")
    api.upload_file(path_or_fileobj=eval_path, path_in_repo="qnx_utilities_eval.jsonl",
                    repo_id=repo, repo_type="dataset", commit_message="Upload eval split")
    if card_path and os.path.exists(card_path):
        api.upload_file(path_or_fileobj=card_path, path_in_repo="README.md",
                        repo_id=repo, repo_type="dataset", commit_message="Upload dataset card")
    vis = "private" if private else "public"
    print(f"pushed ({vis}) -> https://huggingface.co/datasets/{repo}")


# ---------------------------------------------------------------------------
# Optional: generate the user questions with the Cerebras API.
# ---------------------------------------------------------------------------

CEREBRAS_API = "https://api.cerebras.ai/v1/chat/completions"
GEN_MODEL = "qwen-3.8-27b"
PRICE_IN = 0.99 / 1_000_000
PRICE_OUT = 1.49 / 1_000_000
_GEN_EQ = chr(39)
_GEN_BT = chr(96)
GEN_SYSTEM = ("You generate short casual user phrasings for a QNX command assistant. "
              "Output only strict JSON.")
GEN_Q_STARTS = (
    "how do i", "how does", "how can", "how is", "how are", "how would", "what is",
    "what are", "what does", "what's", "whats", "can you", "can i", "could you",
    "could i", "do i", "does ", "is ", "are ", "where", "which", "who", "why",
    "should i", "would", "will", "may i", "when", "any way to", "is there",
)


def _gen_prompt(name: str, desc: str, syn: str, kind: str) -> str:
    if kind == "configuration file":
        named = ('"named": short casual phrasings that mention the file path (e.g. '
                 '"show /etc/fstab", "what is /etc/fstab", "cat /etc/fstab")')
        purpose = ('"purpose": goal-based phrasings in the user\'s own words that do NOT '
                   'name the path; say what the user wants to view or configure.')
    else:
        named = ('"named": short casual phrasings that mention the command name (e.g. '
                 '"help X", "what does X do", "tell me about X", "X?", "how to use X", '
                 '"X command", "i need X", "explain X"). Vary the frame; do not repeat a frame.')
        purpose = ('"purpose": goal-based phrasings in the user\'s own words that do NOT '
                   'name the command; say what the user wants to do, derived from the '
                   'description/syntax. If the description contains a list like '
                   '"such as A, B, or C", expand it into separate phrasings. Use natural synonyms.')
    return (
        f"Type: {kind}\nCommand name: {name}\nDescription: {desc}\nSyntax: {syn}\n\n"
        'Return strict JSON: {"named": [12 strings], "purpose": [24 strings]}.\n'
        f'- {named}\n- {purpose}\n'
        'Rules for all: 3-14 words, lowercase, no quotes/backticks, no trailing period, no duplicates.'
    )


def _gen_clean(q: str) -> str:
    q = q.strip().strip('"').strip(_GEN_EQ).strip(_GEN_BT).strip()
    q = " ".join(q.split())
    if q.endswith("."):
        q = q[:-1]
    low = q.lower()
    interrogative = low.startswith(GEN_Q_STARTS) and not low.startswith("how to ")
    if interrogative and not q.endswith("?"):
        q += "?"
    elif not interrogative and q.endswith("?"):
        q = q[:-1]
    return q


def generate_one(name: str, desc: str, syn: str, kind: str, model: str, key: str,
                 usage: dict, timeout: int = 120, tries: int = 4) -> list[str]:
    body = json.dumps({
        "model": model,
        "messages": [{"role": "system", "content": GEN_SYSTEM},
                     {"role": "user", "content": _gen_prompt(name, desc, syn, kind)}],
        "response_format": {"type": "json_object"},
        "reasoning_effort": "none",
        "temperature": 0.9, "top_p": 0.95, "max_tokens": 2500,
    }).encode()
    req = urllib.request.Request(CEREBRAS_API, data=body, headers={
        "Authorization": f"Bearer {key}", "Content-Type": "application/json"})
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                data = json.load(r)
            u = data.get("usage") or {}
            usage["calls"] += 1
            usage["prompt_tokens"] += u.get("prompt_tokens", 0)
            usage["completion_tokens"] += u.get("completion_tokens", 0)
            usage["total_tokens"] += u.get("total_tokens",
                                           u.get("prompt_tokens", 0) + u.get("completion_tokens", 0))
            txt = (data["choices"][0]["message"].get("content") or "").strip()
            if txt.startswith(_GEN_BT * 3):
                txt = txt.split("\n", 1)[1].rsplit(_GEN_BT * 3, 1)[0]
            obj = json.loads(txt)
            named = [_gen_clean(x) for x in obj.get("named", [])][:8]
            purpose = [_gen_clean(x) for x in obj.get("purpose", [])][:16]
            out, seen = [], set()
            for q in named + purpose:
                k = q.lower()
                if q and k not in seen:
                    seen.add(k)
                    out.append(q)
            return out
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8", "replace")[:200]
            print(f"    ! {name}: HTTP {exc.code} {detail}", file=sys.stderr)
            if exc.code in (400, 401, 403):
                break
            time.sleep(2 * (attempt + 1))
        except Exception as exc:  # noqa: BLE001
            print(f"    ! {name}: {exc}", file=sys.stderr)
            time.sleep(2 * (attempt + 1))
    return []


def run_generation(scrape_path: str, out_path: str, model: str, only: str,
                   limit: int | None, force: bool, sleep: float) -> None:
    """Generate user questions with Cerebras into `out_path` (resumable)."""
    key = os.environ.get("CEREBRAS_API_KEY")
    if not key:
        print("error: CEREBRAS_API_KEY not set", file=sys.stderr)
        return
    if not os.path.exists(scrape_path):
        print(f"error: no scrape cache {scrape_path} (scrape first)", file=sys.stderr)
        return
    entries = json.load(open(scrape_path, encoding="utf-8"))
    done: dict[str, list[str]] = {}
    if os.path.exists(out_path) and not force:
        done = json.load(open(out_path, encoding="utf-8"))
    todo = [e for e in entries if e["name"].startswith("/") or e.get("syn")]
    if only:
        want = {s.strip() for s in only.split(",") if s.strip()}
        todo = [e for e in todo if e["name"] in want]
    if limit:
        todo = todo[:limit]

    usage = {"calls": 0, "prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0}
    print(f"generate: {len(todo)} entries ('{model}') | already: {len(done)}")
    made = 0
    for i, e in enumerate(todo, 1):
        name = e["name"]
        if name in done and not force:
            continue
        kind = "configuration file" if name.startswith("/") else "command"
        qs = generate_one(name, e.get("desc", ""), e.get("syn") or "(no separate syntax)",
                          kind, model, key, usage)
        if not qs:
            print(f"  [{i}/{len(todo)}] {name}: FAILED")
            continue
        done[name] = qs
        made += 1
        with open(out_path, "w", encoding="utf-8") as fh:
            json.dump(done, fh, ensure_ascii=False, indent=1)
        print(f"  [{i}/{len(todo)}] {name}: {len(qs)} questions")
        if sleep:
            time.sleep(sleep)

    cost = usage["prompt_tokens"] * PRICE_IN + usage["completion_tokens"] * PRICE_OUT
    stats = dict(usage)
    stats["model"] = model
    stats["cost_usd"] = round(cost, 6)
    with open(out_path + ".usage.json", "w", encoding="utf-8") as fh:
        json.dump(stats, fh, indent=1)
    print(f"CEREBRAS usage: {usage['calls']} calls | {usage['prompt_tokens']} in + "
          f"{usage['completion_tokens']} out = {usage['total_tokens']} tokens | ${cost:.4f}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Build the qnx-utilities SFT dataset.")
    ap.add_argument("--out", default="qnx_utilities.jsonl", help="train output JSONL")
    ap.add_argument("--out-eval", default="qnx_utilities_eval.jsonl", help="eval output JSONL")
    ap.add_argument("--card", default="README.md", help="dataset card path")
    ap.add_argument("--limit", type=int, default=None, help="cap utilities (not rows)")
    ap.add_argument("--only-utils", default="", help="comma-separated utility names to build (dry run)")
    ap.add_argument("--eval-pct", type=int, default=10, help="eval split percentage")
    ap.add_argument("--push", action="store_true", help="push to the Hugging Face Hub (private)")
    ap.add_argument("--push-only", action="store_true",
                    help="upload the existing --out/--out-eval/--card without rebuilding")
    ap.add_argument("--public", action="store_true",
                    help="make the Hub dataset public (default: private)")
    ap.add_argument("--hf-repo", default="justacoderwhocodes/qnx-utilities", help="dataset repo id")
    ap.add_argument("--no-actions", action="store_true", help="do not include action rows")
    ap.add_argument("--reuse", action="append", default=[],
                    help="load utility rows from a JSONL instead of scraping (repeatable)")
    ap.add_argument("--cache", default="scrape_cache.json",
                    help="scraped (name,desc,syn,opts,descr) cache: loaded if present, written after a scrape")
    ap.add_argument("--no-cache", action="store_true", help="ignore the cache and scrape afresh")
    ap.add_argument("--questions-cache", default="questions_cache.json",
                    help="LLM questions+labels+answers cache (see --generate-questions/--classify)")
    ap.add_argument("--generate-questions", action="store_true",
                    help="generate user questions with the Cerebras API before building")
    ap.add_argument("--classify", action="store_true",
                    help="force (re)classification of flat questions with Jev even if already labeled")
    ap.add_argument("--no-llm", action="store_true",
                    help="offline build: use cached labels/answers only, make no API calls")
    ap.add_argument("--recover", action="store_true",
                    help="re-synthesize synopsis-fallback answers with the Cerebras verifier")
    ap.add_argument("--recover-workers", type=int, default=3,
                    help="concurrency for --recover (2-4 to avoid rate limits)")
    ap.add_argument("--model", default=GEN_MODEL, help="Cerebras model for --generate-questions")
    ap.add_argument("--only", default="", help="comma-separated names to (re)generate questions for")
    ap.add_argument("--gen-limit", type=int, default=None)
    ap.add_argument("--gen-force", action="store_true", help="regenerate questions even if cached")
    ap.add_argument("--gen-sleep", type=float, default=0.0)
    args = ap.parse_args()

    if args.push_only:
        if not os.environ.get("HF_TOKEN"):
            print("warning: HF_TOKEN not set; push may fail", file=sys.stderr)
        push(args.hf_repo, args.out, args.out_eval, args.card, private=not args.public)
        return 0

    if args.generate_questions:
        run_generation(args.cache, args.questions_cache, args.model, args.only,
                       args.gen_limit, args.gen_force, args.gen_sleep)

    global QUESTIONS
    if os.path.exists(args.questions_cache):
        QUESTIONS = json.load(open(args.questions_cache, encoding="utf-8"))
        flat = sum(1 for v in QUESTIONS.values() if isinstance(v, list))
        print(f"loaded {len(QUESTIONS)} question sets from {args.questions_cache} ({flat} unlabeled)")

    def write_questions() -> None:
        with open(args.questions_cache, "w", encoding="utf-8") as fh:
            json.dump(QUESTIONS, fh, ensure_ascii=False, indent=1)

    if args.reuse:
        rows: list[dict] = []
        for path in args.reuse:
            with open(path, encoding="utf-8") as fh:
                rows += [json.loads(line) for line in fh if line.strip()]
        # Drop action rows then de-duplicate, so re-running --reuse is idempotent.
        rows = dedupe_rows([r for r in rows if not is_action_row(r)])
        print(f"reused {len(rows)} utility rows from {', '.join(args.reuse)}")
    else:
        if args.classify and not args.no_llm:
            # Reset labels so classify_entries re-runs on every question.
            for e in gather_entries(args):
                QUESTIONS.pop(e["name"], None)
        entries = gather_entries(args)
        if not entries:
            print("error: no entries (docs reachable?)", file=sys.stderr)
            return 1
        if not args.no_llm:
            changed = classify_entries(entries)
            write_questions()
            print(f"classified {changed} question sets with Jev -> {args.questions_cache}")
            if args.recover:
                n = recover_fallbacks(entries, workers=args.recover_workers)
                write_questions()
                print(f"recovered {n} fallback answers -> {args.questions_cache}")
        rows = build_rows(entries, args.no_llm, flush=(None if args.no_llm else write_questions))
        if not rows:
            print("error: no rows built (docs reachable?)", file=sys.stderr)
            return 1
        write_questions()  # persist labels + answers/coverage + fallback markers
        print(f"updated questions cache -> {args.questions_cache}")

    n_actions = 0
    if not args.no_actions:
        arows = build_action_rows()
        n_actions = len(arows)
        rows = rows + arows
        print(f"added {n_actions} action rows")

    rows = dedupe_rows(rows)
    train, ev = ensure_eval(*split_rows(rows, args.eval_pct))
    train, ev = ensure_action_eval(train, ev)
    write_jsonl(args.out, train)
    write_jsonl(args.out_eval, ev)
    write_card(args.card, len(train), len(ev), n_actions)
    append_readme_tables(args.card, rows)

    if args.push:
        if not os.environ.get("HF_TOKEN"):
            print("warning: HF_TOKEN not set; push may fail", file=sys.stderr)
        push(args.hf_repo, args.out, args.out_eval, args.card, private=not args.public)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
