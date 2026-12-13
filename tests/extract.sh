#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
REMOTE_BIN="/data/qnxgui/bin/xman-extract-test"
REMOTE_XLSX="/data/qnxgui/xman-extract-order.xlsx"
REMOTE_DOCX="/data/qnxgui/xman-extract-pages.docx"
EXAMPLES="/data/home/root/examples"
SSH=(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -i "$KEY" -p 2222 root@127.0.0.1)
TMP="$(mktemp -d "${TMPDIR:-$HOME/.qnx/qnx-env/cache}/xman-extract.XXXXXX")"

cleanup() {
  "${SSH[@]}" "rm -f '$REMOTE_BIN' '$REMOTE_XLSX' '$REMOTE_DOCX'" >/dev/null 2>&1 || true
  rm -rf "$TMP"
}
trap cleanup EXIT

fail() {
  printf 'extract test failed: %s\n' "$*" >&2
  exit 1
}

"${SSH[@]}" 'test -d /data/home/root/examples' >/dev/null 2>&1 || fail "QEMU guest/examples unavailable; start the existing QEMU desktop first"

BIN="${XMAN_BIN:-$ROOT/interface/build/bin/xman_aarch64le}"
if [ "${XMAN_SKIP_BUILD:-0}" != 1 ]; then "$ROOT/scripts/build.sh" --app xman; fi
[ -s "$BIN" ] || fail "XMan binary was not built"

cat "$BIN" | "${SSH[@]}" "cat > '$REMOTE_BIN' && chmod +x '$REMOTE_BIN'" || fail "could not copy the test binary to /data"

run_doc() {
  local name="$1"
  run_path "$EXAMPLES/$name" "$TMP/$name.out"
}

run_path() {
  local path="$1" output="$2"
  "${SSH[@]}" "export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll; export LD_PRELOAD=/proc/boot/libm.so.3; '$REMOTE_BIN' '$path'" > "$output"
}

has() {
  local file="$1" text="$2"
  grep -Fq -- "$text" "$file" || fail "missing '$text' in $(basename "$file")"
}

run_doc sample.rtf
has "$TMP/sample.rtf.out" "Hello bold world!"
has "$TMP/sample.rtf.out" "Second italic line."

run_doc sample.odt
has "$TMP/sample.odt.out" "OpenDocument text sample."
has "$TMP/sample.odt.out" "Second ODT paragraph."

run_doc sample.docx
has "$TMP/sample.docx.out" "Hello from a DOCX document."
has "$TMP/sample.docx.out" "Second paragraph with bold-ish text."

run_doc sample.epub
has "$TMP/sample.epub.out" "The first chapter of the book."
has "$TMP/sample.epub.out" "The second chapter."

run_doc sample.xlsx
has "$TMP/sample.xlsx.out" "# Planets"
has "$TMP/sample.xlsx.out" "Mars"
has "$TMP/sample.xlsx.out" "| name | diameter_km | moons |"
has "$TMP/sample.xlsx.out" "| Mars | 6792 | 2 |"
has "$TMP/sample.xlsx.out" "# Continents"
has "$TMP/sample.xlsx.out" "| continent | largest_country |"
has "$TMP/sample.xlsx.out" "| Asia | Russia |"
has "$TMP/sample.xlsx.out" "| Europe | Russia |"
has "$TMP/sample.xlsx.out" "| Antarctica | No sovereign country |"

python3 - "$TMP" <<'PY'
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile
import sys

root = Path(sys.argv[1])
with ZipFile(root / "order.xlsx", "w", ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", "<Types/>")
    z.writestr("xl/workbook.xml", """<workbook xmlns:r='r'><sheets><sheet name='Sheet Alpha' sheetId='2' r:id='rId2'/><sheet name='Sheet Beta' sheetId='1' r:id='rId1'/></sheets></workbook>""")
    z.writestr("xl/_rels/workbook.xml.rels", """<Relationships><Relationship Id='rId1' Target='worksheets/sheet1.xml'/><Relationship Id='rId2' Target='worksheets/sheet2.xml'/></Relationships>""")
    z.writestr("xl/sharedStrings.xml", """<sst><si><t>Name</t></si><si><t>Value</t></si><si><t>Alpha row</t></si><si><t>First sheet</t></si><si><t>Beta row</t></si><si><t>Second sheet</t></si></sst>""")
    z.writestr("xl/worksheets/sheet1.xml", """<worksheet><sheetData><row><c r='A1' t='s'><v>0</v></c><c r='B1' t='s'><v>1</v></c></row><row><c r='A2' t='s'><v>4</v></c><c r='B2' t='s'><v>5</v></c></row></sheetData></worksheet>""")
    z.writestr("xl/worksheets/sheet2.xml", """<worksheet><sheetData><row><c r='A1' t='s'><v>0</v></c><c r='B1' t='s'><v>1</v></c></row><row><c r='A2' t='s'><v>2</v></c><c r='B2' t='s'><v>3</v></c></row></sheetData></worksheet>""")

with ZipFile(root / "pages.docx", "w", ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", "<Types/>")
    z.writestr("word/document.xml", """<w:document xmlns:w='w'><w:body><w:p><w:pPr><w:pStyle w:val='Heading1'/></w:pPr><w:r><w:t>Metadata Heading</w:t></w:r></w:p><w:p><w:r><w:t>Page one text.</w:t><w:br w:type='page'/><w:t>Page two text.</w:t></w:r></w:p><w:p><w:pPr><w:outlineLvl w:val='1'/></w:pPr><w:r><w:t>Metadata Subheading</w:t></w:r></w:p></w:body></w:document>""")
    z.writestr("word/styles.xml", """<w:styles xmlns:w='w'><w:style w:type='paragraph' w:styleId='Heading1'><w:name w:val='heading 1'/></w:style></w:styles>""")
PY
cat "$TMP/order.xlsx" | "${SSH[@]}" "cat > '$REMOTE_XLSX'" || fail "could not upload workbook-order fixture"
cat "$TMP/pages.docx" | "${SSH[@]}" "cat > '$REMOTE_DOCX'" || fail "could not upload DOCX page fixture"
run_path "$REMOTE_XLSX" "$TMP/order.xlsx.out"
python3 - "$TMP/order.xlsx.out" <<'PY'
from pathlib import Path
import sys
text = Path(sys.argv[1]).read_text()
if text.index("# Sheet Alpha") > text.index("# Sheet Beta"):
    raise SystemExit("XLSX sheets were not emitted in workbook relationship order")
if text.count("# Sheet ") != 2:
    raise SystemExit("XLSX did not produce one logical page per sheet")
PY
run_path "$REMOTE_DOCX" "$TMP/pages.docx.out"
python3 - "$TMP/pages.docx.out" <<'PY'
from pathlib import Path
import sys
text = Path(sys.argv[1]).read_text()
if text.count("# Page ") != 2:
    raise SystemExit("DOCX page-break metadata did not produce two pages")
for marker in ("# Metadata Heading", "Page one text.", "Page two text.", "## Metadata Subheading"):
    if marker not in text:
        raise SystemExit(f"DOCX metadata rendering is missing {marker!r}")
if text.index("Page one text.") > text.index("Page two text."):
    raise SystemExit("DOCX text crossed a page break out of order")
PY

run_doc example.pptx
has "$TMP/example.pptx.out" "Data & Narratives"
has "$TMP/example.pptx.out" "A bit of background"
has "$TMP/example.pptx.out" "Learning from data journalism practice"
has "$TMP/example.pptx.out" "Data visualisation history"
if grep -Fq "style.visibility" "$TMP/example.pptx.out"; then fail "PPTX animation metadata leaked into the extracted text"; fi
thanks="Thanks for sharing your time, hope this benefits your practice."
count="$(grep -Fo -- "$thanks" "$TMP/example.pptx.out" | wc -l | tr -d ' ')"
[ "$count" = 1 ] || fail "PPTX closing line appeared $count times"
python3 - "$TMP/example.pptx.out" <<'PY'
from pathlib import Path
import sys
text = Path(sys.argv[1]).read_text()
pages = text.split("\n---\n")
if len(pages) != 9:
    raise SystemExit(f"PPTX produced {len(pages)} pages, expected one for each of 9 slides")
if "Data &amp; Narratives" not in pages[0] and "Data & Narratives" not in pages[0]:
    raise SystemExit("PPTX slide title placeholder was not used as the first page title")
if "Thanks for sharing your time" not in pages[-1]:
    raise SystemExit("PPTX slide order did not preserve the closing slide")
PY

run_doc example.pdf
python3 - "$TMP/example.pdf.out" <<'PY'
import sys
from pathlib import Path

text = Path(sys.argv[1]).read_bytes().decode("utf-8")
controls = [ord(c) for c in text if ord(c) < 32 and c not in "\n\r\t"]
if controls:
    raise SystemExit(f"PDF output contains control bytes: {controls[:12]}")
for phrase in ("Canonical Problem Forms", "A linear program or LP is an optimization problem", "Fundamental problem in convex optimization"):
    if phrase not in text:
        raise SystemExit(f"PDF output is missing {phrase!r}")
if text.count("Canonical Problem Forms") != 1:
    raise SystemExit(f"PDF title repeated {text.count('Canonical Problem Forms')} times")
if "## Linear program" not in text:
    raise SystemExit("PDF font-size metadata did not promote the title to a heading")
if "•" not in text:
    raise SystemExit("PDF bullet/font encoding was not decoded")
if text.count("# Page ") != 6 or len(text.split("\n---\n")) != 6:
    raise SystemExit("PDF page tree was not rendered as six ordered logical pages")
PY

printf 'q\n' | timeout 15 ssh -tt -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -i "$KEY" -p 2222 root@127.0.0.1 \
  "export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll; export LD_PRELOAD=/proc/boot/libm.so.3; TERM=xterm-256color '$REMOTE_BIN' '$EXAMPLES/sample.rtf'" \
  > "$TMP/pager.ansi" 2> "$TMP/pager.err" || fail "interactive pager did not exit after q"
python3 - "$TMP/pager.ansi" <<'PY'
import re
import sys
from pathlib import Path

raw = Path(sys.argv[1]).read_bytes().decode("utf-8", "replace")
screen_text = re.sub(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))", "", raw)
for phrase in ("Hello bold world!", "Second italic line."):
    count = screen_text.count(phrase)
    if count != 1:
        raise SystemExit(f"TTY pager rendered {phrase!r} {count} times, expected once")
PY

# Opt-in: this integration check loads GLiDE to exercise the real alert route.
if [ "${XMAN_TEST_ALERT:-0}" = 1 ]; then
  python3 - "$KEY" "$REMOTE_BIN" "$TMP/alert.ansi" <<'PY'
import re
import os
import pty
import select
import subprocess
import sys
import time
from pathlib import Path

key, remote_bin, output = sys.argv[1:]
remote = (
    "export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll; "
    "export LD_PRELOAD=/proc/boot/libm.so.3; "
    f"TERM=xterm-256color '{remote_bin}' 'system logs that keep refreshing'"
)
command = [
    "-tt", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
    "-o", "LogLevel=ERROR", "-o", "ConnectTimeout=5", "-i", key,
    "-p", "2222", "root@127.0.0.1", remote,
]
master, slave = pty.openpty()
child = subprocess.Popen(["ssh", *command], stdin=slave, stdout=slave, stderr=slave, close_fds=True)
os.close(slave)
received = bytearray()
try:
    deadline = time.monotonic() + 180
    marker = b"The model isn't convinced"
    while marker not in received and time.monotonic() < deadline:
        ready, _, _ = select.select([master], [], [], min(1.0, deadline - time.monotonic()))
        if ready:
            try:
                received.extend(os.read(master, 4096))
            except OSError:
                break
        elif child.poll() is not None:
            break
    if marker not in received:
        raise SystemExit("timed out before XMan displayed its Alert view")
    os.write(master, b"q")
    deadline = time.monotonic() + 30
    while child.poll() is None and time.monotonic() < deadline:
        ready, _, _ = select.select([master], [], [], min(1.0, deadline - time.monotonic()))
        if ready:
            try:
                received.extend(os.read(master, 4096))
            except OSError:
                break
    if child.poll() is None:
        raise SystemExit("XMan pager did not exit after q")
    if child.returncode != 0:
        raise SystemExit(f"XMan alert lookup exited with {child.returncode}")
    raw = received.decode("utf-8", "replace")
finally:
    if child.poll() is None:
        child.kill()
        child.wait()
    os.close(master)
Path(output).write_text(raw)
screen = re.sub(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))", "", raw)
if "The model isn't convinced" not in screen:
    raise SystemExit("the XMan lookup did not render its Alert view")
PY
fi

printf '\033[Cq' | timeout 15 ssh -tt -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -i "$KEY" -p 2222 root@127.0.0.1 \
  "export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll; export LD_PRELOAD=/proc/boot/libm.so.3; TERM=xterm-256color '$REMOTE_BIN' '$REMOTE_XLSX'" \
  > "$TMP/pages.ansi" 2> "$TMP/pages.err" || fail "multi-sheet pager did not exit after q"
python3 - "$TMP/pages.ansi" <<'PY'
import re
import sys
from pathlib import Path
raw = Path(sys.argv[1]).read_bytes().decode("utf-8", "replace")
screen = re.sub(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))", "", raw)
for text in ("Alpha row", "Beta row", "Page 1/2", "Page 2/2"):
    if text not in screen:
        raise SystemExit(f"multi-sheet TTY navigation did not render {text!r}")
PY

if [ "${XMAN_NO_INSTALL:-0}" != 1 ]; then
  "${SSH[@]}" "mv '$REMOTE_BIN' /data/qnxgui/bin/xman && chmod +x /data/qnxgui/bin/xman" || fail "could not install the verified XMan binary"
  REMOTE_BIN=""
fi
printf 'XMan extraction and TTY display checks passed.\n'
