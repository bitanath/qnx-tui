#!/usr/bin/env bash
# Generate QNX ABI definitions with `zig translate-c`, using qcc's own predefined
# macros (without them the QNX headers refuse to preprocess).
#
#   ./libraries/qnx/gen/translate.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
QNX_SDP="${QNX_SDP:-$HOME/.qnx800}"
T="$QNX_SDP/target/qnx"
GEN="$ROOT/libraries/qnx/gen"

# 1) qcc's predefines (needs the x86_64 Linux host tools -> run in the container)
docker exec qnx-qsc bash -c "source '$QNX_SDP/qnxsdp-env.sh' >/dev/null 2>&1; echo '' | qcc -Vgcc_ntox86_64 -dM -E -" \
  > "$GEN/qcc_defines.txt"

# 2) turn them into -D flags (values with spaces are dropped; see wrap.h needs)
python3 - "$GEN/qcc_defines.txt" > "$GEN/defines.args" <<'PY'
import re,sys
skip={'__GNUC__','__GNUC_MINOR__','__GNUC_PATCHLEVEL__','__VERSION__','__clang__','__GNUC_STDC_INLINE__'}
for line in open(sys.argv[1]):
    m=re.match(r'#define\s+(\S+)(?:\s+(.*))?$', line.strip())
    if not m: continue
    n,v=m.group(1),m.group(2)
    if n in skip: continue
    if v is None: print('-D'+n); continue
    v=v.strip()
    if ' ' in v or '(' in v or v.startswith('"'): continue
    print('-D'+n+('='+v if v else ''))
PY

# 3) translate
zig translate-c -target x86_64-other \
  --libc "$GEN/qnx-libc-x86_64.txt" \
  --zig-lib-dir "$ROOT/libraries/zig-lib" \
  -I"$T/usr/include" -I"$T/usr/include/x86_64" \
  $(cat "$GEN/defines.args") "$GEN/wrap.h" > "$GEN/qnx_abi.zig"

echo "wrote $GEN/qnx_abi.zig ($(wc -l < "$GEN/qnx_abi.zig") lines)"
