#!/usr/bin/env bash
# Harness for exercising the interactive `--tui` session over ssh.
#
#   tests/interactive.sh <total_seconds> <key-sequence>
#
# It can never hang: the sampling loop is bounded, and if the client is still alive at the end
# it is killed along with any orphaned process on the guest, and the run is reported as HUNG.
# That is the failure mode that bit us before — `ssh -tt` does not forward a local pipe EOF to
# the remote pty, so a session that never reads its quit key blocks forever.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOTAL="${1:-90}"
KEYS="${2:-q}"
KEY="${QNX_KEY:-$HOME/.qnx_workspace/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"
OUT="/tmp/tui-probe.out"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

say() { printf '   %s\n' "$1"; }

# Start clean: a leftover session would fight over the pty.
for pid in $(guest 'pidin ar | grep -a /tmp/swatcat_aarch64le | grep -v grep | cut -d" " -f1' 2>/dev/null); do
  guest "kill $pid" >/dev/null 2>&1 || true
done

printf '\n== probe: %ss, keys %s ==\n' "$TOTAL" "$KEYS"
: > "$OUT"
(
  # Wait for the session's first frame before sending anything: the frame is painted after raw
  # mode is on, so keys sent then are read as keys. A fixed sleep is a race — with a multi-GB
  # baked model, run.sh can spend ~30s hashing before it even launches the app, and keys that
  # arrive earlier are swallowed by the line discipline (no newline -> never delivered).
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
