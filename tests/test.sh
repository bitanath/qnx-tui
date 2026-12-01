#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/interface/build/bin"
KEY="${QNX_KEY:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/key/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
SCP=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -P "$PORT")

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

step 1/2 "guest $HOST:$PORT"
if guest ':' 2>/dev/null; then
  note "reachable"
else
  note "not reachable — booting it"
  "$ROOT/scripts/setup.sh" --boot
fi

step 2/2 "run the test programs"
for name in modules render; do
  [ -x "$BIN/${name}_aarch64le" ] || die "$BIN/${name}_aarch64le is missing — run scripts/build.sh first"
  note "$name: deploying"
  scp "${SCP[@]}" "$BIN/${name}_aarch64le" "$HOST:/tmp/${name}_aarch64le" >/dev/null
  note "$name: running"
  printf '\n'
  ssh -tt "${SSH[@]}" "$HOST" "chmod +x /tmp/${name}_aarch64le && exec /tmp/${name}_aarch64le"
  printf '\n'
done

echo
echo "tests: OK (all checks ran on the QNX guest)"
