#!/usr/bin/env bash
# python/bootstrap.sh — create/refresh the local venv for the python/ tooling.
#
# Everything here installs into ./venv. NEVER install these packages into the
# system Python (no `sudo pip`, no `pip install` outside this venv).
#
#   ./python/bootstrap.sh                 # create + install requirements
#   ./python/venv/bin/python dataset/build_qnx_utilities.py --help
#
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
VENV="$HERE/venv"
PY="${PYTHON:-python3}"

if [ ! -x "$VENV/bin/python" ]; then
  command -v "$PY" >/dev/null 2>&1 || { echo "error: $PY not found (set PYTHON=...)" >&2; exit 1; }
  echo "creating venv -> $VENV ($("$PY" --version 2>&1))"
  "$PY" -m venv "$VENV"
fi

echo "using $("$VENV/bin/python" --version)"
"$VENV/bin/python" -m pip install --upgrade pip >/dev/null

if [ -f "$HERE/requirements.txt" ]; then
  "$VENV/bin/pip" install -r "$HERE/requirements.txt"
fi

echo
echo "ready. Run tools with:"
echo "   $VENV/bin/python dataset/build_qnx_utilities.py --help"
echo "   source $VENV/bin/activate   # optional, for an interactive shell"
