#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/interface/build/bin"
KEY="${QNX_KEY:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/key/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")

# The `-- CMD` child is a guest shell one-liner (no separate stub binary).
STUB_CMD='echo stub: alpha; echo stub: bravo; echo stub: charlie; echo stub: delta; echo stub: echo'

step() { printf '\n== %s ==\n' "$1" >&2; }
note() { printf '   %s\n' "$1" >&2; }
fail=0
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

check() { # check <label> <haystack> <needle>  (literal substring; no pipe/SIGPIPE)
  if [[ "$2" == *"$3"* ]]; then
    printf 'ok: %s\n' "$1"
  else
    printf 'FAIL: %s — expected %q in:\n%s\n' "$1" "$3" "$2" >&2
    fail=1
  fi
}
check_no_ansi() { # check_no_ansi <label> <bytes>
  if [[ "$2" == *$'\x1b'* ]]; then
    printf 'FAIL: %s — output contains ANSI escapes\n' "$1" >&2
    fail=1
  else
    printf 'ok: %s (plain)\n' "$1"
  fi
}

check_eq() { # check_eq <label> <got> <want>
  if [ "$2" = "$3" ]; then
    printf 'ok: %s\n' "$1"
  else
    printf 'FAIL: %s — got %q want %q\n' "$1" "$2" "$3" >&2
    fail=1
  fi
}

step "guest $HOST:$PORT"
guest ':' 2>/dev/null || "$ROOT/scripts/setup.sh" --boot

step "oxtail (Qwen): piped stdin + command"
out=$(printf 'alpha\nbeta\ngamma\n' | "$ROOT/scripts/run.sh" oxtail 2>/dev/null)
check "oxtail stdin: line present" "$out" "alpha"
check_no_ansi "oxtail stdin" "$out"

out=$("$ROOT/scripts/run.sh" oxtail -- "$STUB_CMD" 2>/dev/null)
check "oxtail command: stub line present" "$out" "stub: echo"
check_no_ansi "oxtail command" "$out"

out=$(printf 'name,tok/s\nprefill,104\ndecode,36\n' | "$ROOT/scripts/run.sh" oxtail --csv - 2>/dev/null)
check "oxtail --csv -: header" "$out" "tok/s"
check "oxtail --csv -: row" "$out" "prefill"
check_no_ansi "oxtail --csv -" "$out"

guest 'rm -f /tmp/oxtail_aarch64le' >/dev/null

step "swatcat (LFM): piped stdin + command"
out=$(printf 'hello pipe\nsecond line\n' | "$ROOT/scripts/run.sh" swatcat 2>/dev/null)
check "swatcat stdin: line present" "$out" "hello pipe"
check_no_ansi "swatcat stdin" "$out"

out=$("$ROOT/scripts/run.sh" swatcat -- "$STUB_CMD" 2>/dev/null)
check "swatcat command: stub line present" "$out" "stub: charlie"
check_no_ansi "swatcat command" "$out"

out=$(printf '# Title\n\nbody text\n' | "$ROOT/scripts/run.sh" swatcat --doc - 2>/dev/null)
check "swatcat --doc -: body" "$out" "body text"
check_no_ansi "swatcat --doc -" "$out"

guest 'rm -f /tmp/swatcat_aarch64le' >/dev/null

step "native reads: resource + tail + slog2"

# --- resource: a plain file, byte-for-byte against `cat` ---
guest 'printf "res-one\nres-two\nres-three\n" > /tmp/sc.txt'
out=$("$ROOT/scripts/run.sh" swatcat /tmp/sc.txt 2>/dev/null)
want=$(guest 'cat /tmp/sc.txt')
check_eq "swatcat resource: file == cat" "$out" "$want"
check "swatcat resource: middle line" "$out" "res-two"

# --- resource: a /proc node ---
out=$("$ROOT/scripts/run.sh" swatcat /proc/1/cmdline 2>/dev/null)
check "swatcat resource: /proc cmdline" "$out" "procnto"

# --- cap: a 12 MiB file is read only up to the 8 MiB ceiling ---
guest 'dd if=/dev/zero of=/tmp/big.bin bs=1048576 count=12 2>/dev/null'
n=$("$ROOT/scripts/run.sh" swatcat /tmp/big.bin 2>/dev/null | wc -c | tr -d ' ')
check_eq "swatcat resource: 8 MiB cap" "$n" "8388608"

# --- errors: a missing resource fails cleanly ---
if err=$("$ROOT/scripts/run.sh" swatcat /no/such/resource 2>&1 >/dev/null); then
  printf 'FAIL: swatcat missing resource — expected non-zero exit\n' >&2; fail=1
else
  check "swatcat missing resource: message" "$err" "input failed"
fi

# --- tail: follow a file as it grows ---
"$ROOT/scripts/run.sh" oxtail --help >/dev/null 2>&1 || true   # ensure it is deployed
out=$(guest 'rm -f /tmp/ot.log; touch /tmp/ot.log; ( sleep 0.5; for i in 1 2 3 4 5; do echo line$i >> /tmp/ot.log; sleep 0.4; done ) & exec /tmp/oxtail_aarch64le --follow /tmp/ot.log' 2>/dev/null)
check "oxtail --follow: early line" "$out" "line1"
check "oxtail --follow: late line"  "$out" "line5"

# --- slog2: read the live buffers, cross-checked against slog2info ---
out=$(guest '/tmp/oxtail_aarch64le --slog2 --limit 50' 2>/dev/null)
ref=$(guest 'slog2info 2>/dev/null | head -300')
if [ -z "$out" ]; then
  printf 'FAIL: oxtail --slog2 produced no records\n' >&2; fail=1
else
  tok=$(printf '%s\n' "$out" | cut -f3- | grep -oE '[A-Za-z_][A-Za-z0-9_]{3,}' | head -1)
  if [ -n "$tok" ] && [ -n "$ref" ]; then
    check "oxtail --slog2: shared token with slog2info ($tok)" "$ref" "$tok"
  else
    printf 'FAIL: slog2 cross-check — no token/ref (%q)\n' "$tok" >&2; fail=1
  fi
fi

guest 'rm -f /tmp/sc.txt /tmp/big.bin /tmp/ot.log' >/dev/null

echo
if [ "$fail" = 0 ]; then
  echo "pipes: OK (all checks ran on the QNX guest)"
else
  echo "pipes: FAILED" >&2
  exit 1
fi
