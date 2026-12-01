#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOTAL="${1:-90}"
KEYS="${2:-q}"
KEY="${QNX_KEY:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/key/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"
OUT="/tmp/tui-probe.out"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

say() { printf '   %s\n' "$1"; }

for pid in $(guest 'pidin ar | grep -a /tmp/swatcat_aarch64le | grep -v grep | cut -d" " -f1' 2>/dev/null); do
  guest "kill $pid" >/dev/null 2>&1 || true
done

printf '\n== probe: %ss, keys %s ==\n' "$TOTAL" "$KEYS"
: > "$OUT"
(
  i=0
  while [ "$i" -lt 180 ]; do
    grep -aq "sections" "$OUT" 2>/dev/null && break
    sleep 1
    i=$(( i + 1 ))
  done
  sleep 1
  printf '%b' "$KEYS"
) | "$ROOT/scripts/run.sh" swatcat --tui > "$OUT" 2>&1 &
CLIENT=$!

deadline=$(( $(date +%s) + TOTAL ))
while [ "$(date +%s)" -lt "$deadline" ]; do
  if ! kill -0 "$CLIENT" 2>/dev/null; then
    say "client exited after $(( TOTAL - (deadline - $(date +%s)) ))s"
    break
  fi
  say "bytes=$(wc -c < "$OUT" | tr -d ' ')"
  sleep 6
done

if kill -0 "$CLIENT" 2>/dev/null; then
  say "HUNG: still alive after ${TOTAL}s — killing the client and the guest process"
  kill "$CLIENT" 2>/dev/null || true
  for pid in $(guest 'pidin ar | grep -a /tmp/swatcat_aarch64le | grep -v grep | cut -d" " -f1' 2>/dev/null); do
    guest "kill $pid" >/dev/null 2>&1 || true
  done
  wait "$CLIENT" 2>/dev/null || true
  echo "probe: HUNG (terminal may not have been restored)"
  exit 1
fi

wait "$CLIENT" 2>/dev/null || true
echo "probe: client ended (see $OUT)"
