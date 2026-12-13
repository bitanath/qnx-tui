#!/usr/bin/env python3
"""qnx_command_db.py — build the xman QNX 8.0 command database.

One script does the whole job:

  scrape   fetch the QNX 8.0 Utilities Reference, convert each utility page to
           Markdown (full help text, no truncation), cached on disk
  isqnx    derive the `is_qnx` flag from the HF qnx-utilities README
           (QNX-exclusive utilities with no Linux counterpart)
  soak     pick the best LLM for the rewrite by scoring candidates on a sample
  rewrite  LLM-rewrite every `desc` and option `meaning` to be MECE and short,
           giving the model the ENTIRE catalog so the descs never overlap
  build    merge everything and validate -> python/fixtures/dataset_qnx_commands.json
  train    synthesize the NL->command chat set -> python/fixtures/qnx_train_grouped.jsonl

Run `python/qnx_command_db.py all` for the full pipeline. Every network step is
cached under python/.cache/qnxdocs, so re-runs are cheap and resumable.

No third-party packages: only the Python standard library is used.

  export OPENROUTER_API_KEY=...      (required for soak/rewrite)
  export HF_TOKEN=...                (optional; for the is_qnx source of truth)
"""

from __future__ import annotations

import argparse
import concurrent.futures as cf
import hashlib
import html
import json
import os
import random
import re
import sys
import time
import urllib.error
import urllib.request
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CACHE = ROOT / ".cache" / "qnxdocs"
DB_PATH = ROOT / "fixtures" / "dataset_qnx_commands.json"
BACKUP_PATH = ROOT / "fixtures" / "dataset_qnx_commands.v1.json"

DOC_BASE = "https://www.qnx.com/developers/docs/8.0/com.qnx.doc.neutrino.utilities/topic"
LETTERS = "abcdefghijklmnopqrstuvwxyz"
HF_README = "https://huggingface.co/datasets/justacoderwhocodes/qnx-utilities/raw/main/README.md"
OR_URL = "https://openrouter.ai/api/v1/chat/completions"

# Candidate rewrite models. The `:free` slugs are the free tier; several free
# endpoints are gated by the account's data-policy setting, so the soak test
# scores whatever is actually reachable and the best one wins.
MODEL_CANDIDATES = [
    "nvidia/nemotron-3-ultra-550b-a55b",
    "nvidia/nemotron-3.5-lightning",
    "meta/muse-ember-1.1:free",
    "recursive/flint-v1.1:free",
]

DESC_MAX = 40
MEANING_MAX = 32
BATCH = 8  # utilities rewritten per model call (the whole catalog is always sent)

# --------------------------------------------------------------------------- #
#  Tiny tolerant HTML -> tree, then tree -> Markdown (stdlib only)
# --------------------------------------------------------------------------- #

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link",
        "meta", "param", "source", "track", "wbr"}


class Node:
    __slots__ = ("tag", "attrs", "children")

    def __init__(self, tag, attrs):
        self.tag = tag
        self.attrs = attrs
        self.children: list = []

    def cls(self):
        return self.attrs.get("class", "")

    def text(self):
        out = []
        for c in self.children:
            out.append(c if isinstance(c, str) else c.text())
        return "".join(out)


class Tree(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("root", {})
        self.stack = [self.root]

    def handle_starttag(self, tag, attrs):
        node = Node(tag, dict(attrs))
        self.stack[-1].children.append(node)
        if tag not in VOID:
            self.stack.append(node)

    def handle_startendtag(self, tag, attrs):
        self.stack[-1].children.append(Node(tag, dict(attrs)))

    def handle_endtag(self, tag):
        for i in range(len(self.stack) - 1, 0, -1):
            if self.stack[i].tag == tag:
                del self.stack[i:]
                return

    def handle_data(self, data):
        self.stack[-1].children.append(data)


INLINE_CODE_CLASSES = {"cmdname", "varname", "option", "filepath", "const",
                       "filename", "parmname"}


def _ws(s):
    return re.sub(r"\s+", " ", s).strip()


def plain(node):
    """Plain text of a node, no Markdown decoration."""
    return _ws(node.text())


def inline(node):
    """Render a node's children as inline Markdown."""
    out = []
    for c in node.children:
        if isinstance(c, str):
            out.append(c)
            continue
        tag = c.tag
        if tag == "span" and "label" in c.cls().split():
            continue
        if tag == "br":
            out.append(" ")
            continue
        if tag in ("code", "var"):
            out.append("`" + _ws(c.text()) + "`")
            continue
        if tag in INLINE_CODE_CLASSES or any(
                k in INLINE_CODE_CLASSES for k in c.cls().split()):
            t = _ws(c.text())
            out.append(("`" + t + "`") if t else "")
            continue
        if tag in ("em", "i"):
            t = inline(c)
            out.append(("*" + t + "*") if t.strip() else t)
            continue
        if tag in ("strong", "b"):
            t = inline(c)
            out.append(("**" + t + "**") if t.strip() else t)
            continue
        out.append(inline(c))
    return "".join(out)


def _code_text(node):
    return node.text().replace("\r\n", "\n").strip("\n")


def _render_dl(node):
    """A definition list: dt/dd pairs -> Markdown list."""
    lines = []
    items = [c for c in node.children if isinstance(c, Node)]
    i = 0
    while i < len(items):
        if items[i].tag == "dt":
            flag = plain(items[i])
            meaning = ""
            if i + 1 < len(items) and items[i + 1].tag == "dd":
                meaning = _ws(inline(items[i + 1]))
                i += 1
            if flag and meaning:
                lines.append(f"- **{flag}** — {meaning}")
            elif flag:
                lines.append(f"- **{flag}**")
            i += 1
        else:
            sub = renders(items[i])
            if sub:
                lines.append(sub)
            i += 1
    return "\n".join(lines)


def _render_table(node):
    rows = []

    def collect(n):
        if n.tag == "tr":
            cells = [c for c in n.children if isinstance(c, Node) and c.tag in ("th", "td")]
            rows.append([_ws(inline(c)) for c in cells])
        for c in n.children:
            if isinstance(c, Node):
                collect(c)

    collect(node)
    if not rows:
        return ""
    ncol = max(len(r) for r in rows)
    rows = [r + [""] * (ncol - len(r)) for r in rows]
    head = rows[0]
    out = ["| " + " | ".join(head) + " |",
           "| " + " | ".join(["---"] * ncol) + " |"]
    for r in rows[1:]:
        out.append("| " + " | ".join(r) + " |")
    return "\n".join(out)


def _render_list(node, ordered):
    lines = []
    n = 0
    for c in node.children:
        if not isinstance(c, Node):
            continue
        if c.tag != "li":
            sub = renders(c)
            if sub:
                lines.append(sub)
            continue
        n += 1
        prefix = f"{n}. " if ordered else "- "
        body = renders(c).strip()
        body = body.replace("\n", "\n  ")
        lines.append(prefix + body)
    return "\n".join(lines)


def renders(node):
    """Render a container node's block children as Markdown blocks."""
    blocks = []
    for c in node.children:
        if isinstance(c, str):
            t = c.strip()
            if t:
                blocks.append(t)
            continue
        blocks.extend(render_one(c))
    return "\n\n".join(b for b in blocks if b and b.strip())


def render_one(c):
    tag, cl = c.tag, c.cls()
    cls = cl.split()
    if tag == "span" and "label" in cls:
        return [""]
    if tag == "h1":
        return [""]  # the title is rendered as `# Name` by the app
    if tag in ("h2", "h3", "h4", "h5", "h6"):
        t = _ws(inline(c))
        return [("#" * int(tag[1]) + " " + t) if t else ""]
    if tag == "pre":
        txt = _code_text(c)
        return ["```text\n" + txt + "\n```"] if txt else [""]
    if tag == "p":
        if "shortdesc" in cls:
            return [""]
        t = _ws(inline(c))
        if t.startswith("Page updated:") or t.startswith("Copyright "):
            return [""]
        return ["**Note:** " + t if "note" in cls else t] if t else [""]
    if tag == "dl":
        return [_render_dl(c)]
    if tag == "table":
        return [_render_table(c)]
    if tag in ("ul",):
        return [_render_list(c, False)]
    if tag in ("ol",):
        return [_render_list(c, True)]
    if tag == "br":
        return [""]
    if tag in ("article", "div", "section", "main", "refbody", "body",
               "topic", "refsyn", "conbody", "simpletable", "tbody", "thead"):
        return [renders(c)]
    # default: inline if it has text, else recurse
    t = _ws(inline(c))
    if t:
        return [t]
    return [renders(c)]


def html_to_markdown(fragment_html):
    tree = Tree()
    tree.feed(fragment_html)
    md = renders(tree.root).strip()
    # strip the doc footer / labels that survive tag-level filtering
    lines = [ln for ln in md.splitlines()
             if not ln.strip().startswith("Page updated:")
             and not ln.strip().startswith("Copyright ")]
    return "\n".join(lines).strip()


def article_body(page_html):
    """Extract the <article> (main content) subtree from a QNX doc page."""
    i = page_html.find("<article")
    if i < 0:
        return "", ""
    j = page_html.find("</article>", i)
    frag = page_html[i:j + len("</article>")]
    title = ""
    m = re.search(r'<h1[^>]*>(.*?)</h1>', frag, re.S)
    if m:
        title = _ws(re.sub("<[^>]+>", "", m.group(1)))
    return frag, title


def strip_syntax_section(md):
    """Drop the leading `## Syntax:` heading + its code fence (rendered as `> syntax`)."""
    m = re.search(r"^#+\s*Syntax:?\s*\n+```[^\n]*\n.*?\n```\s*", md, re.S | re.M)
    if m:
        return (md[:m.start()] + md[m.end():]).strip()
    return md


# --------------------------------------------------------------------------- #
#  HTTP helpers
# --------------------------------------------------------------------------- #

def http_get(url, headers=None, retries=4, timeout=60):
    last = None
    for k in range(retries):
        try:
            req = urllib.request.Request(url, headers=headers or {})
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read().decode("utf-8", "replace")
        except Exception as e:  # noqa: BLE001
            last = e
            time.sleep(1.5 * (k + 1))
    raise RuntimeError(f"GET {url} failed: {last}")


def http_post_json(url, payload, headers=None, retries=5, timeout=180):
    body = json.dumps(payload).encode()
    h = {"Content-Type": "application/json", **(headers or {})}
    last = None
    for k in range(retries):
        try:
            req = urllib.request.Request(url, data=body, headers=h)
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return json.loads(r.read().decode())
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")
            last = f"HTTP {e.code}: {detail[:300]}"
            if e.code in (429, 500, 502, 503, 524):
                time.sleep(2.0 * (k + 1))
                continue
            raise RuntimeError(last)
        except Exception as e:  # noqa: BLE001
            last = e
            time.sleep(1.5 * (k + 1))
    raise RuntimeError(f"POST {url} failed: {last}")


# --------------------------------------------------------------------------- #
#  scrape
# --------------------------------------------------------------------------- #

def cache_path(*parts):
    p = CACHE.joinpath(*parts)
    p.parent.mkdir(parents=True, exist_ok=True)
    return p


def fetch_letter(letter):
    p = cache_path(f"utils-{letter}.html")
    if not p.exists():
        p.write_text(http_get(f"{DOC_BASE}/utils-{letter}.html"), "utf-8")
    return p.read_text("utf-8")


def build_name_map():
    """name (lowercased) -> (href, shortdesc) from the per-letter index pages."""
    name_map = {}
    for letter in LETTERS:
        page = fetch_letter(letter)
        tree = Tree()
        tree.feed(page)
        for a in iter_nodes(tree.root):
            if a.tag != "a":
                continue
            href = a.attrs.get("href", "")
            m = re.search(r"/topic/[a-z]/([^/\"]+\.html)$", href)
            if not m:
                continue
            name = _ws(a.text())
            if not name or len(name) > 80:
                continue
            # tooltip shortdesc lives in the sibling wh-tooltip
            short = ""
            parent = a  # find via depth-first is awkward; scan the raw slice
            key = name.lower()
            if key not in name_map:
                name_map[key] = (href, short)
    # second pass: attach shortdescs by scanning raw html
    for letter in LETTERS:
        page = fetch_letter(letter)
        for m in re.finditer(
                r'href="([^"]*/topic/[a-z]/[^/"]+\.html)"[^>]*>(?:<span[^>]*>)?([^<]+)<.*?'
                r'shortdesc[^>]*>(.*?)</p>', page, re.S):
            href, name, desc = m.group(1), _ws(html.unescape(m.group(2))), m.group(3)
            key = name.lower()
            if key and key in name_map and not name_map[key][1]:
                d = _ws(re.sub("<[^>]+>", "", desc))
                d = re.sub(r"\s*\(QNX OS\)$", "", d)
                name_map[key] = (name_map[key][0], d)
    return name_map


def iter_nodes(node):
    for c in node.children:
        if isinstance(c, Node):
            yield c
            yield from iter_nodes(c)


def resolve_href(href):
    if href.startswith("http"):
        return href
    if href.startswith("../../"):
        return "https://www.qnx.com/developers/docs/8.0/" + href[6:]
    if href.startswith("../"):
        return f"{DOC_BASE}/{href[3:]}"
    return f"{DOC_BASE}/{href.lstrip('/')}"


def scrape(limit=0, force=False):
    name_map = build_name_map()
    db = load_db()
    pages = db["pages"]
    resolved = []
    for i, page in enumerate(pages):
        if limit and i + 1 > limit:
            break
        key = page["name"].strip().lower()
        ent = name_map.get(key)
        if not ent:
            ent = name_map.get(key + " (target)") or name_map.get(key + " (host)")
        if not ent:
            # try the first token before a comma or bracket
            first = re.split(r"[,(]", key)[0].strip()
            ent = name_map.get(first)
        if not ent:
            resolved.append((page, None, "", ""))
            continue
        href, short = ent
        url = resolve_href(href)
        h = hashlib.sha1(url.encode()).hexdigest()[:16]
        resolved.append((page, url, h, short))

    # fetch every uncached page concurrently
    todo = [(url, h) for _, url, h, _ in resolved if url and not cache_path("pages", h + ".html").exists()]
    if todo:
        print(f"    fetching {len(todo)} page(s) ...")
        with cf.ThreadPoolExecutor(max_workers=12) as ex:
            futs = {ex.submit(http_get, url): (url, h) for url, h in todo}
            done = 0
            for fut in cf.as_completed(futs):
                url, h = futs[fut]
                try:
                    cache_path("pages", h + ".html").write_text(fut.result(), "utf-8")
                except Exception as e:  # noqa: BLE001
                    print(f"    ! {url}: {e}")
                done += 1
                if done % 50 == 0:
                    print(f"    fetched {done}/{len(todo)}")

    out = []
    for page, url, h, short in resolved:
        if not url:
            out.append({**page, "_doc": "MISSING"})
            continue
        p = cache_path("pages", h + ".html")
        if not p.exists():
            out.append({**page, "_doc": "MISSING"})
            continue
        md_path = cache_path("md", h + ".md")
        meta_path = cache_path("md", h + ".json")
        if force or not md_path.exists():
            frag, title = article_body(p.read_text("utf-8"))
            body = strip_syntax_section(html_to_markdown(frag))
            md_path.write_text(body, "utf-8")
            meta_path.write_text(json.dumps({"title": title, "url": url, "short": short}), "utf-8")
        body = md_path.read_text("utf-8")
        meta = json.loads(meta_path.read_text("utf-8"))
        out.append({**page, "_doc": meta.get("title", page["name"]),
                    "_help": body, "_short": meta.get("short", ""), "_url": url})
    wrote = json.dumps({"version": db.get("version", 1), "pages": out},
                       indent=2, ensure_ascii=False)
    cache_path("scraped.json").write_text(wrote, "utf-8")
    got = sum(1 for p in out if p.get("_help"))
    print(f"  scrape: {len(out)} pages, {got} with doc help -> {cache_path('scraped.json')}")
    return out


# --------------------------------------------------------------------------- #
#  isqnx  (HF README)
# --------------------------------------------------------------------------- #

def fetch_hf_readme():
    p = cache_path("hf_readme.md")
    if p.exists():
        return p.read_text("utf-8")
    token = os.environ.get("HF_TOKEN")
    headers = {"Authorization": f"Bearer {token}"} if token else {}
    txt = http_get(HF_README, headers=headers)
    p.write_text(txt, "utf-8")
    return txt


def qnx_exclusive_set():
    """Return the set of lowercase command names tagged QNX-only (no Linux counterpart)."""
    md = fetch_hf_readme()
    qnx, lin = set(), set()
    for ln in md.splitlines():
        if not ln.startswith("|"):
            continue
        cells = [c.strip() for c in ln.strip("|").split("|")]
        if len(cells) < 3:
            continue
        cmd, typ = cells[0], cells[-1]
        if cmd in ("command", "---") or set(cmd) <= set("-: "):
            continue
        if typ == "QNX":
            qnx.add(cmd.lower())
        elif typ == "Linux":
            lin.add(cmd.lower())
    return qnx - lin


def page_is_qnx(name, exclusive, doc_short):
    tokens = [t.strip().lower() for t in re.split(r"[,(]", name)]
    for t in tokens:
        base = re.sub(r"-version$", "", t)
        if t in exclusive or base in exclusive:
            return True
    # fall back to the doc subtitle "(QNX OS)" tag only if the HF set is unavailable
    if not exclusive and re.search(r"\(QNX OS\)", doc_short):
        return True
    return False


# --------------------------------------------------------------------------- #
#  LLM: soak + rewrite
# --------------------------------------------------------------------------- #

SYSTEM_PROMPT = (
    "You are curating the command database for `xman`, a QNX 8.0 command assistant. "
    "A tiny decision model reads your text and must pick exactly one utility (or one option) "
    "from a candidate list, so every description must be MECE — mutually exclusive and "
    "collectively exhaustive.\n"
    "RULES\n"
    "1. desc: <= 40 characters. A terse imperative or noun phrase naming the utility's unique "
    "job. No trailing period. It MUST not be interchangeable with any other utility's desc in "
    "the catalog: lean on the distinctive verb/object (e.g. build an image, mount a filesystem, "
    "list open sockets). Never repeat another desc's wording.\n"
    f"2. option meaning: <= {MEANING_MAX} characters, terse, distinct within the page.\n"
    f"3. option flag: reproduce the flag EXACTLY as given, including any argument "
    "placeholder (e.g. `-C type`, `-i init_lvls`, `-o options`). Never shorten, never drop "
    "the placeholder, never invent a flag. MERGE flags that are exact aliases (identical "
    "behaviour) into one entry, keeping the canonical spelling; NEVER merge flags with "
    "different behaviour.\n"
    "4. You are given the ENTIRE catalog (every utility name + current desc) so every new desc "
    "is globally distinct. Use it.\n"
    "5. Output STRICT JSON only, no prose, no code fences."
)


def catalog_lines(pages):
    lines = []
    for p in pages:
        lines.append(f"{p['name']}: {p.get('desc', '')}")
    return "\n".join(lines)


def rewrite_user_message(catalog, batch):
    items = []
    for p in batch:
        opts = "\n".join(f"    {o['flag']} — {o['meaning']}" for o in p.get("options", []))
        items.append(
            f"- name: {p['name']}\n"
            f"  current desc: {p.get('desc','')}\n"
            f"  syntax: {p.get('syntax','')}\n"
            f"  options:\n{opts if opts else '    (none)'}")
    body = "\n".join(items)
    schema = ('{"pages":[{"name":"...","desc":"<=40 chars MECE",'
              '"options":[{"flag":"...","meaning":"<=32 chars"}]}]}')
    return (f"ENTIRE CATALOG (name: current desc):\n{catalog}\n\n"
            f"Rewrite the desc and the option meanings for exactly these utilities, keeping "
            f"their order and their exact `name` strings. Return every option (merged aliases) "
            f"or an empty list if there are none.\n\n{body}\n\n"
            f"Return JSON exactly like: {schema}")


def parse_json_object(text):
    if not text:
        return None
    t = text.strip()
    t = re.sub(r"^```(?:json)?|```$", "", t, flags=re.M).strip()
    s, e = t.find("{"), t.rfind("}")
    if s < 0:
        return None
    candidates = [t[s:e + 1]] if e > s else []
    if e > s:
        candidates.append(_balance(t[s:]))
    for cand in candidates:
        try:
            return json.loads(cand)
        except Exception:  # noqa: BLE001
            continue
    try:
        obj, _ = json.JSONDecoder().raw_decode(t[s:])
        return obj
    except Exception:  # noqa: BLE001
        return None


def _balance(s):
    """Best-effort repair of a truncated JSON object: drop to the last complete
    element and close any open brackets."""
    depth, instr, esc = 0, False, False
    end = None
    for i, ch in enumerate(s):
        if instr:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                instr = False
            continue
        if ch == '"':
            instr = True
        elif ch in "{[":
            depth += 1
        elif ch in "}]":
            depth -= 1
            if depth == 0:
                end = i
                break
    if end is not None:
        return s[:end + 1]
    # truncated: cut back to the last '}' at depth>=1 and close open brackets
    cut = s.rfind("}")
    if cut < 0:
        return s
    frag = s[:cut + 1]
    opens = 0
    instr = esc = False
    for ch in frag:
        if instr:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                instr = False
            continue
        if ch == '"':
            instr = True
        elif ch in "{[":
            opens += 1
        elif ch in "}]":
            opens -= 1
    return frag + ("]" if opens > 0 else "") + ("}" if opens > 0 else "")


def llm_chat(model, messages, max_tokens=16000):
    key = os.environ.get("OPENROUTER_API_KEY")
    if not key:
        raise SystemExit("OPENROUTER_API_KEY is not set")
    base = {"model": model, "messages": messages, "max_tokens": max_tokens,
            "temperature": 0.2}
    headers = {"Authorization": f"Bearer {key}",
               "HTTP-Referer": "https://github.com/qnx-tui", "X-Title": "qnx-tui db"}
    attempts = [
        {**base, "reasoning": {"effort": "minimal"}, "response_format": {"type": "json_object"}},
        {**base, "reasoning": {"effort": "minimal"}},
        {**base, "response_format": {"type": "json_object"}},
        base,
    ]
    last = None
    for payload in attempts:
        try:
            d = http_post_json(OR_URL, payload, headers=headers)
        except RuntimeError as e:
            last = str(e)
            continue
        ch = (d.get("choices") or [{}])[0]
        msg = ch.get("message") or {}
        content = msg.get("content")
        if content:
            return content
        if ch.get("finish_reason") == "length":
            last = "length"
            continue
        last = f"no content ({d.get('error')})"
    raise RuntimeError(f"model {model}: {last}")


def score_result(src, out):
    """Score one rewritten batch result against its source."""
    ok = 0
    n = len(src)
    dup_desc = 0
    by_name = {p["name"]: p for p in (out or [])}
    for p in src:
        r = by_name.get(p["name"])
        if not r:
            continue
        d = (r.get("desc") or "").strip()
        if d and len(d) <= DESC_MAX:
            ok += 1
        opts = r.get("options") or []
        for o in opts:
            if len((o.get("meaning") or "")) > MEANING_MAX:
                ok -= 0.3
    descs = [(r.get("desc") or "").strip().lower() for r in (out or []) if r.get("desc")]
    dup_desc = len(descs) - len(set(descs))
    return {"valid": len(out or []), "asked": n, "len_ok": ok, "dup": dup_desc}


def soak(sample=24, models=None):
    models = models or MODEL_CANDIDATES
    all_pages = json.loads(cache_path("scraped.json").read_text("utf-8"))["pages"]
    # take a spread of pages that have options and some that don't
    withopts = [p for p in all_pages if p.get("options")]
    without = [p for p in all_pages if not p.get("options")]
    sample_pages = withopts[:sample - 6] + without[:6]
    results = {}
    for model in models:
        print(f"  soak: {model}", flush=True)
        ok, tried, dup, len_ok = 0, 0, 0, 0.0
        good_batches = 0
        for i in range(0, len(sample_pages), BATCH):
            batch = sample_pages[i:i + BATCH]
            catalog = catalog_lines(all_pages)
            try:
                txt = llm_chat(model, [
                    {"role": "system", "content": SYSTEM_PROMPT},
                    {"role": "user", "content": rewrite_user_message(catalog, batch)}])
                obj = parse_json_object(txt)
            except Exception as e:  # noqa: BLE001
                print(f"    batch {i//BATCH}: {e}", flush=True)
                continue
            if not obj:
                print(f"    batch {i//BATCH}: no JSON", flush=True)
                continue
            s = score_result(batch, obj.get("pages"))
            tried += s["asked"]
            ok += s["valid"]
            len_ok += s["len_ok"]
            dup += s["dup"]
            good_batches += 1
        results[model] = {"batches": good_batches, "asked": tried, "parsed": ok,
                          "len_ok": len_ok, "dup": dup,
                          "score": (ok + len_ok) - 2 * dup}
        print(f"    -> parsed {ok}/{tried}, len_ok {len_ok}, dup {dup}", flush=True)
    best = max(results, key=lambda m: results[m]["score"])
    print(f"  soak winner: {best}", flush=True)
    cache_path("soak.json").write_text(json.dumps({"results": results, "best": best}, indent=2), "utf-8")
    return best


def _canon_flag(src_flags, flag):
    """Map a model-returned flag back to the source flag's exact text so an
    argument placeholder (e.g. `-C type`) is never dropped."""
    flag = _ws(flag)
    if not flag:
        return ""
    ft = flag.split()[0]
    return src_flags.get(ft, flag)


def _batch_complete(batch, obj):
    if not obj:
        return False
    got = {r.get("name") for r in obj.get("pages", []) if isinstance(r, dict)}
    return all(p["name"] in got for p in batch)


def rewrite(model, limit=0, force=False):
    pages = load_db()["pages"]
    rewrite_dir = cache_path("rewrite")
    rewrite_dir.mkdir(parents=True, exist_ok=True)
    catalog = {p["name"]: p.get("desc", "") for p in pages}
    done = 0
    for i in range(0, len(pages), BATCH):
        batch = pages[i:i + BATCH]
        if limit and done >= limit:
            break
        key = hashlib.sha1((model + "|" + "|".join(p["name"] for p in batch)).encode()).hexdigest()[:16]
        out_path = rewrite_dir / (key + ".json")
        obj = None
        if out_path.exists() and not force:
            obj = json.loads(out_path.read_text("utf-8"))
            if not _batch_complete(batch, obj):
                obj = None
        if obj is None:
            cat = "\n".join(f"{n}: {d}" for n, d in catalog.items())
            try:
                txt = llm_chat(model, [
                    {"role": "system", "content": SYSTEM_PROMPT},
                    {"role": "user", "content": rewrite_user_message(cat, batch)}])
                obj = parse_json_object(txt)
            except Exception as e:  # noqa: BLE001
                print(f"    batch {i//BATCH} failed: {e}", flush=True)
                obj = None
            if _batch_complete(batch, obj):
                out_path.write_text(json.dumps(obj, ensure_ascii=False), "utf-8")
            else:
                print(f"    batch {i//BATCH}: incomplete, will retry later", flush=True)
                obj = None
        if obj is None:
            done += len(batch)
            continue
        by_name = {r["name"]: r for r in obj.get("pages", []) if r.get("name")}
        for p in batch:
            r = by_name.get(p["name"])
            if not r:
                continue
            d = _ws(r.get("desc") or "")
            if d:
                p["desc"] = d[:DESC_MAX]
                catalog[p["name"]] = p["desc"]
            opts = r.get("options")
            if isinstance(opts, list) and opts:
                src_flags = {}
                for o in p.get("options", []):
                    ft = (o.get("flag") or "").split()
                    if ft:
                        src_flags.setdefault(ft[0], o["flag"])
                merged = []
                seen = set()
                for o in opts:
                    flag = _canon_flag(src_flags, o.get("flag") or "")
                    mean = _ws(o.get("meaning") or "")[:MEANING_MAX]
                    if flag and flag not in seen:
                        seen.add(flag)
                        merged.append({"flag": flag, "meaning": mean})
                if merged:
                    p["options"] = merged
        done += len(batch)
        print(f"    rewrite {done}/{len(pages)}", flush=True)
        save_db({"version": 2, "pages": pages})
    repair_duplicates(model, pages, catalog)
    save_db({"version": 2, "pages": pages})
    return pages


def repair_duplicates(model, pages, catalog):
    """If two pages ended up with the same desc, ask the model to differentiate
    them (up to two passes)."""
    for _ in range(2):
        seen = {}
        dups = []
        for p in pages:
            d = p.get("desc", "").strip().lower()
            if d in seen:
                dups.extend([seen[d], p])
            else:
                seen[d] = p
        if not dups:
            return
        uniq = {id(p): p for p in dups}
        group = list(uniq.values())
        print(f"    repair: {len(group)} colliding pages", flush=True)
        for i in range(0, len(group), BATCH):
            batch = group[i:i + BATCH]
            cat = "\n".join(f"{n}: {d}" for n, d in catalog.items())
            user = (rewrite_user_message(cat, batch) +
                    "\n\nNOTE: the descs listed above are currently DUPLICATES of other pages; "
                    "make each new desc distinct from every other page in the catalog.")
            try:
                obj = parse_json_object(llm_chat(model, [
                    {"role": "system", "content": SYSTEM_PROMPT},
                    {"role": "user", "content": user}]))
            except Exception as e:  # noqa: BLE001
                print(f"    repair batch {i//BATCH} failed: {e}", flush=True)
                continue
            by_name = {r["name"]: r for r in (obj or {}).get("pages", []) if r.get("name")}
            for p in batch:
                r = by_name.get(p["name"])
                if not r:
                    continue
                d = _ws(r.get("desc") or "")
                if d:
                    p["desc"] = d[:DESC_MAX]
                    catalog[p["name"]] = p["desc"]


# --------------------------------------------------------------------------- #
#  build + validate
# --------------------------------------------------------------------------- #

def load_db():
    return json.loads(DB_PATH.read_text("utf-8"))


def save_db(db):
    DB_PATH.write_text(json.dumps(db, indent=2, ensure_ascii=False), "utf-8")


# A scraped `## Options:` line: `- **<flag>** — <meaning>` (meaning optional).
_OPT_LINE = re.compile(r"^- \*\*(?P<flag>.+?)\*\*(?:\s+—\s+(?P<meaning>.*))?\s*$")


def extract_doc_options(help_md):
    """Parse the `## Options:` definition list out of a scraped Markdown body.

    The docs are the source of truth for which flags exist; the old database
    only carried a hand-curated subset, so flags like `ls -S` were missing."""
    opts = []
    in_opts = False
    for ln in (help_md or "").splitlines():
        s = ln.strip()
        if s.startswith("## "):
            in_opts = s.lower().startswith("## option")
            continue
        if not in_opts:
            continue
        m = _OPT_LINE.match(s)
        if not m:
            continue
        flag = m.group("flag").strip()
        if flag:
            opts.append({"flag": flag, "meaning": (m.group("meaning") or "").strip()})
    return opts


def _short_flag(flag):
    parts = (flag or "").split()
    return parts[0] if parts else (flag or "")


def merge_options(doc_opts, existing):
    """Doc order + doc flag set, but keep the shorter LLM-rewritten meaning when
    a flag already exists, so build() never throws the rewrite away."""
    known = {}
    for o in existing:
        known.setdefault(_short_flag(o.get("flag", "")), o)
    merged, seen = [], set()
    for o in doc_opts:
        k = _short_flag(o["flag"])
        if not k or k in seen:
            continue
        seen.add(k)
        prev = known.get(k)
        meaning = prev.get("meaning") if prev and prev.get("meaning") else o["meaning"]
        merged.append({"flag": o["flag"], "meaning": meaning or ""})
    for o in existing:  # keep anything the docs section didn't list
        k = _short_flag(o.get("flag", ""))
        if not k or k in seen:
            continue
        seen.add(k)
        merged.append(o)
    return merged


def build():
    scraped = json.loads(cache_path("scraped.json").read_text("utf-8"))
    base = {p["name"]: p for p in load_db()["pages"]}
    exclusive = set()
    try:
        exclusive = qnx_exclusive_set()
        print(f"  isqnx: {len(exclusive)} QNX-exclusive names from HF README")
    except Exception as e:  # noqa: BLE001
        print(f"  isqnx: HF README unavailable ({e}); falling back to doc tag")
    pages = []
    for p in scraped["pages"]:
        name = p["name"]
        cur = base.get(name, p)
        help_md = p.get("_help") or cur.get("help", "")
        pages.append({
            "name": name,
            "aliases": p.get("aliases", []),
            "desc": cur.get("desc", p.get("desc", ""))[:DESC_MAX],
            "is_qnx": page_is_qnx(name, exclusive, p.get("_short", "")),
            "syntax": cur.get("syntax") or p.get("syntax", ""),
            "help": help_md,
            "options": merge_options(extract_doc_options(help_md), cur.get("options", [])),
        })
    db = {"version": 2, "pages": pages}
    save_db(db)
    return validate(db)


def validate(db):
    pages = db["pages"]
    problems = []
    descs = {}
    for p in pages:
        n = p["name"]
        if not p.get("desc"):
            problems.append(f"{n}: empty desc")
        elif len(p["desc"]) > DESC_MAX:
            problems.append(f"{n}: desc {len(p['desc'])}>{DESC_MAX}")
        dc = p["desc"].strip().lower()
        if dc in descs:
            problems.append(f"{n}: duplicate desc with {descs[dc]}: {p['desc']!r}")
        descs[dc] = n
        if not p.get("help"):
            problems.append(f"{n}: empty help")
        flags = set()
        for o in p.get("options", []):
            if not o.get("flag"):
                problems.append(f"{n}: option without flag")
            if o["flag"] in flags:
                problems.append(f"{n}: duplicate flag {o['flag']}")
            flags.add(o["flag"])
    print(f"  validate: {len(pages)} pages, {len(problems)} problem(s)")
    for pr in problems[:40]:
        print("    !", pr)
    return problems


# --------------------------------------------------------------------------- #
#  training set  (fixtures/qnx_train_grouped.jsonl)
# --------------------------------------------------------------------------- #

TRAIN_SYSTEM = (
    "You are xman, a command composer for QNX 8.0. Given a user request, reply with "
    "exactly one line: `command: <the command line>`. Start the command with a QNX "
    "utility name. Use <angle-bracket> placeholders for operands you cannot infer "
    "from the request. If no QNX utility can satisfy the request, reply "
    "`command: NONE`."
)

TRAIN_PATH = ROOT / "fixtures" / "qnx_train_grouped.jsonl"


# Pages whose name is not a runnable command (drivers, shared objects, merged
# pages, glob variants) are not command targets.
def is_command_page(name):
    if any(t in name for t in (".so", ",", " ", "*", "variant")):
        return False
    return re.fullmatch(r"[a-z0-9][a-z0-9._+-]*", name) is not None


def display_name(name):
    return name.split(",")[0].strip()


def clip(s, n=80):
    s = re.sub(r"\s+", " ", s).strip()
    return s if len(s) <= n else s[: n - 1].rstrip() + "…"


def first_sentence(s):
    m = re.split(r"(?<=[.!?])\s", re.sub(r"\s+", " ", s).strip())
    return m[0] if m else s


def questions_for(util, desc, meaning):
    d = first_sentence(desc).rstrip(".").lower()
    d = re.sub(r"^(lists?|shows?|displays?|prints?|outputs?|summar)", r"\1", d)
    if meaning:
        m = clip(first_sentence(meaning).rstrip(".").lower(), 50)
        return [
            f"how do I {d} with {m}?",
            f"{d} ({m})",
            f"I want to {d} — {m}",
        ]
    return [
        f"how do I {d}?",
        f"{d}",
        f"show me how to {d}",
    ]


def make_examples(page, rng):
    util = display_name(page["name"])
    desc = page.get("desc") or ""
    if not desc:
        return []
    options = page.get("options") or []
    # Validate against the flag head ("-w number" -> "-w").
    valid_flags = {o["flag"].split()[0] for o in options if o.get("flag")}

    # A clean flag: -x / -xy / --long, optionally one placeholder argument.
    CLEAN = re.compile(r"^-{1,2}[A-Za-z0-9][A-Za-z0-9-]*(?:\s+[A-Za-z_<][A-Za-z0-9_<>-]*)?$")

    out = []

    def emit(question, command, split):
        # validate: utility exists, every flag token is a real option
        assert command.startswith(util + " ") or command == util
        for tok in command.split()[1:]:
            if tok.startswith("-"):
                assert tok in valid_flags, f"{util}: flag {tok!r} not in options"
        out.append(
            {
                "messages": [
                    {"role": "system", "content": TRAIN_SYSTEM},
                    {"role": "user", "content": question},
                    {"role": "assistant", "content": f"command: {command}"},
                ],
                "split": split,
            }
        )

    # selection-only examples (bare utility)
    for q in questions_for(util, desc, None):
        emit(q, util, "base")

    # selection + option examples
    for o in options:
        flag = (o.get("flag") or "").strip()
        meaning = (o.get("meaning") or "").strip()
        if not meaning or not CLEAN.match(flag):
            continue
        for q in questions_for(util, desc, meaning):
            emit(q, f"{util} {flag}", "opt")

    return out


def train(out=None, eval_frac=0.2, seed=7, split_mode="utility"):
    """Synthesize the NL->command chat set the Colab fine-tuning notebook consumes.

    Reads the built DB and writes `messages` examples, validating every generated
    command's flags against the page's own option list (no execution needed). By
    default the train/eval split is by utility, not by row, so near-duplicate
    questions for the same utility never straddle both sets.
    """
    pages = json.load(open(DB_PATH))["pages"]
    rng = random.Random(seed)

    examples = []
    skipped = 0
    for pg in pages:
        if not is_command_page(pg["name"]):
            skipped += 1
            continue
        examples.extend(make_examples(pg, rng))

    # dedup on (user, assistant)
    seen = set()
    deduped = []
    for ex in examples:
        key = (ex["messages"][1]["content"], ex["messages"][2]["content"])
        if key in seen:
            continue
        seen.add(key)
        deduped.append(ex)

    rng.shuffle(deduped)
    if split_mode == "utility":
        utilities = sorted({
            ex["messages"][2]["content"].removeprefix("command: ").split()[0]
            for ex in deduped
        })
        rng.shuffle(utilities)
        n_eval = max(1, min(len(utilities) - 1, round(len(utilities) * eval_frac)))
        eval_utilities = set(utilities[:n_eval])
        for ex in deduped:
            utility = ex["messages"][2]["content"].removeprefix("command: ").split()[0]
            ex["split"] = "eval" if utility in eval_utilities else "train"
    else:
        n_eval = int(len(deduped) * eval_frac)
        for i, ex in enumerate(deduped):
            ex["split"] = "eval" if i < n_eval else "train"

    dest = Path(out) if out else TRAIN_PATH
    dest.write_text(
        "\n".join(json.dumps(e, ensure_ascii=False) for e in deduped) + "\n"
    )

    tr = sum(1 for e in deduped if e["split"] == "train")
    ev = len(deduped) - tr
    print(f"  pages={len(pages)} command_pages={len(pages) - skipped} skipped={skipped}")
    print(f"  examples={len(deduped)}  train={tr}  eval={ev}  split_mode={split_mode}")
    print(f"  wrote {dest}")


# --------------------------------------------------------------------------- #
#  CLI
# --------------------------------------------------------------------------- #

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd")

    s = sub.add_parser("scrape"); s.add_argument("--limit", type=int, default=0)
    s.add_argument("--force", action="store_true")

    sub.add_parser("isqnx")

    s = sub.add_parser("soak"); s.add_argument("--sample", type=int, default=24)
    s.add_argument("--models", nargs="*")

    s = sub.add_parser("rewrite"); s.add_argument("--model", default=None)
    s.add_argument("--limit", type=int, default=0); s.add_argument("--force", action="store_true")

    sub.add_parser("build")

    s = sub.add_parser("train")
    s.add_argument("--out", default=None)
    s.add_argument("--eval-frac", type=float, default=0.2)
    s.add_argument("--seed", type=int, default=7)
    s.add_argument("--split-mode", choices=("utility", "row"), default="utility")

    s = sub.add_parser("all")
    s.add_argument("--sample", type=int, default=24)
    s.add_argument("--model", default=None)
    s.add_argument("--force", action="store_true")

    args = ap.parse_args(argv)

    if args.cmd == "isqnx":
        ex = qnx_exclusive_set()
        print(f"  {len(ex)} QNX-exclusive names")
        return 0
    if args.cmd == "scrape":
        scrape(limit=args.limit, force=args.force)
        return 0
    if args.cmd == "soak":
        soak(sample=args.sample, models=args.models)
        return 0
    if args.cmd == "rewrite":
        model = args.model
        if not model:
            sp = cache_path("soak.json")
            model = json.loads(sp.read_text("utf-8"))["best"] if sp.exists() else MODEL_CANDIDATES[0]
        rewrite(model, limit=args.limit, force=args.force)
        return 0
    if args.cmd == "build":
        return 1 if build() else 0
    if args.cmd == "train":
        train(out=args.out, eval_frac=args.eval_frac, seed=args.seed, split_mode=args.split_mode)
        return 0
    if args.cmd == "all":
        if not BACKUP_PATH.exists():
            BACKUP_PATH.write_text(DB_PATH.read_text("utf-8"), "utf-8")
        if not cache_path("scraped.json").exists() or args.force:
            scrape(force=args.force)
        model = args.model
        if not model:
            model = soak(sample=args.sample)
        rewrite(model, force=args.force)
        build()
        train()
        return 0
    ap.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
