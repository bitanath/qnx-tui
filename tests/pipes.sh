#!/usr/bin/env bash
# Piped-input / command-output tests for the apps, on the QNX guest.
#
#   ./tests/pipes.sh
#
# Deploys `stub_aarch64le` (a tiny 5-line printer, built by scripts/build.sh) and drives both
# apps through their input sources and plain (piped) output — sequentially, to fit the guest
# disk (oxtail alone is ~3 GB).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/interface/build/bin"
KEY="${QNX_KEY:-$HOME/.qnx_workspace/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
SCP=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -P "$PORT")

step() { printf '\n== %s ==\n' "$1" >&2; }
note() { printf '   %s\n' "$1" >&2; }
fail=0
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

check() { # check <label> <haystack> <needle>
  if printf '%s' "$2" | grep -qF -- "$3"; then
    printf 'ok: %s\n' "$1"
  else
    printf 'FAIL: %s — expected %q in:\n%s\n' "$1" "$3" "$2" >&2
    fail=1
  fi
}
check_no_ansi() { # check_no_ansi <label> <bytes>
  if printf '%s' "$2" | grep -q $'\x1b'; then
    printf 'FAIL: %s — output contains ANSI escapes\n' "$1" >&2
    fail=1
  else
    printf 'ok: %s (plain)\n' "$1"
  fi
}

step "guest $HOST:$PORT"
guest ':' 2>/dev/null || "$ROOT/scripts/setup.sh" --boot

step "deploy stub"
[ -x "$BIN/stub_aarch64le" ] || { printf 'error: missing %s — run scripts/build.sh\n' "$BIN/stub_aarch64le" >&2; exit 1; }
scp "${SCP[@]}" "$BIN/stub_aarch64le" "$HOST:/tmp/stub_aarch64le" >/dev/null

# ---------------------------------------------------------------------------
step "oxtail (Qwen): piped stdin + command"
out=$(printf 'alpha\nbeta\ngamma\n' | "$ROOT/scripts/run.sh" oxtail 2>/dev/null)
check "oxtail stdin: line present" "$out" "alpha"
check_no_ansi "oxtail stdin" "$out"

out=$("$ROOT/scripts/run.sh" oxtail -- /tmp/stub_aarch64le 2>/dev/null)
check "oxtail command: stub line present" "$out" "stub: echo"
check_no_ansi "oxtail command" "$out"

out=$(printf 'name,tok/s\nprefill,104\ndecode,36\n' | "$ROOT/scripts/run.sh" oxtail --csv - 2>/dev/null)
check "oxtail --csv -: header" "$out" "tok/s"
check "oxtail --csv -: row" "$out" "prefill"
check_no_ansi "oxtail --csv -" "$out"

guest 'rm -f /tmp/oxtail_aarch64le' >/dev/null

# ---------------------------------------------------------------------------
step "swatcat (LFM): piped stdin + command"
out=$(printf 'hello pipe\nsecond line\n' | "$ROOT/scripts/run.sh" swatcat 2>/dev/null)
check "swatcat stdin: line present" "$out" "hello pipe"
check_no_ansi "swatcat stdin" "$out"

out=$("$ROOT/scripts/run.sh" swatcat -- /tmp/stub_aarch64le 2>/dev/null)
check "swatcat command: stub line present" "$out" "stub: charlie"
check_no_ansi "swatcat command" "$out"

out=$(printf '# Title\n\nbody text\n' | "$ROOT/scripts/run.sh" swatcat --doc - 2>/dev/null)
check "swatcat --doc -: body" "$out" "body text"
check_no_ansi "swatcat --doc -" "$out"

guest 'rm -f /tmp/swatcat_aarch64le' >/dev/null

echo
if [ "$fail" = 0 ]; then
  echo "pipes: OK (all checks ran on the QNX guest)"
else
  echo "pipes: FAILED" >&2
  exit 1
fi
