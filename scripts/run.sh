#!/usr/bin/env bash
# qnx-tui run — deploy a QNX aarch64le binary and run it on the guest.
#
#   ./scripts/run.sh [--prompt "TEXT"] [--stream] [--model PATH]   # qnx-tui smoke test
#
#   ./scripts/run.sh oxtail  [--csv FILE] [--prompt "TEXT"] [--stream]
#   ./scripts/run.sh swatcat [FILE] [--doc FILE] [--tui] [--prompt "TEXT"] [--stream]
#
# The first token selects the binary (default: the framework smoke test). `--model` overrides
# the framework binary's baked GGUF; the apps keep theirs. Local file arguments to an app
# (`--csv FILE`, `--doc FILE`, a bare FILE) are copied to the guest automatically.
#
# It never builds: run scripts/build.sh first. Every binary always executes on the guest;
# progress notes go to stderr, the frame/tokens to stdout.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEY="${QNX_KEY:-$HOME/.qnx_workspace/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
SCP=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -P "$PORT")

# Progress goes to stderr: stdout is reserved for the running program's output, so
# `./scripts/run.sh oxtail | grep …` sees only the app, never these notes.
step() { printf '\n== [%s] %s ==\n' "$1" "$2" >&2; }
note() { printf '   %s\n' "$1" >&2; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }
guest() { ssh "${SSH[@]}" "$HOST" "$@" </dev/null; }
guest_has() { guest "test -e '$1'" >/dev/null 2>&1; }

# POSIX single-quoting for the remote shell. bash's `printf %q` emits `$'...'` when the value
# contains a newline, and QNX's sh takes the `$` literally, so a multi-line --prompt arrives
# mangled ("no closing quote"). Single quotes are understood by every sh.
sh_quote() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }

# ---------------------------------------------------------------------------
# which binary
# ---------------------------------------------------------------------------
TOOL="qnx-tui"
case "${1:-}" in
  qnx-tui|oxtail|swatcat) TOOL="$1"; shift ;;
esac
BIN="$ROOT/interface/build/bin/${TOOL}_aarch64le"
MODEL_ZIG="$ROOT/interface/build/model.zig"
[ "$TOOL" = "qnx-tui" ] || MODEL_ZIG="$ROOT/interface/build/$TOOL/model.zig"
REMOTE="/tmp/${TOOL}_aarch64le"
STAMP="/tmp/.${TOOL}_id"

# ---------------------------------------------------------------------------
# flags (the framework smoke test takes --prompt; apps take a free-form argv)
# ---------------------------------------------------------------------------
MODE=""
VALUE=""
MODEL=""
STREAM=0
PROMPT=""
APP_ARGS=()
if [ "$TOOL" = "qnx-tui" ]; then
  while [ $# -gt 0 ]; do
    case "$1" in
      --prompt)
        [ $# -ge 2 ] || die "--prompt needs a value"
        PROMPT="$2"; shift 2 ;;
      --model)
        [ $# -ge 2 ] || die "--model needs a value"
        MODEL="$2"; shift 2 ;;
      --stream) STREAM=1; shift ;;
      -h|--help)
        sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
        exit 0 ;;
      *) die "unknown flag: $1 (try --help)" ;;
    esac
  done
else
  # Apps: everything is passed through to the binary verbatim.
  APP_ARGS=("$@")
fi
[ -x "$BIN" ] || die "$BIN is missing — run scripts/build.sh first"
# The GGUF is baked into the binary by build.sh; --model overrides it at run time.
MODEL_NAME=$(sed -n 's/^pub const name = "\(.*\)";$/\1/p' "$MODEL_ZIG" 2>/dev/null || true)
OVERRIDE=0

# ---------------------------------------------------------------------------
step 1/5 "guest $HOST:$PORT"
uname_out=$(guest 'uname -a' 2>/dev/null || true)
if [ -z "$uname_out" ]; then
  note "not reachable — booting it"
  "$ROOT/scripts/setup.sh" --boot
  uname_out=$(guest 'uname -a' 2>/dev/null || true)
  [ -n "$uname_out" ] || die "guest still unreachable after setup.sh --boot"
  note "up"
else
  note "reachable"
fi
note "$(printf '%s' "$uname_out" | cut -c1-60)"

# ---------------------------------------------------------------------------
if [ -n "$MODEL" ]; then
  step 2/5 "model override"
  HOST_FILE=$(sed -n 's/^pub const host_file = "\(.*\)";$/\1/p' "$MODEL_ZIG")
  GUEST_PATH=$(sed -n 's/^pub const guest_path = "\(.*\)";$/\1/p' "$MODEL_ZIG")
  MODEL_ARG="$MODEL"
  # A bare name means the file the build was configured for, fetched by download.sh.
  if [ "$MODEL_ARG" = "$HOST_FILE" ] || [ "$MODEL_ARG" = "$GUEST_PATH" ]; then
    if ! guest_has "$GUEST_PATH" && [ ! -f "$ROOT/$HOST_FILE" ]; then
      die "no model: run scripts/download.sh $MODEL_NAME (or pass --model PATH)"
    fi
  fi
  if guest_has "$MODEL_ARG"; then
    note "$MODEL_ARG (already on the guest)"
  elif [ -f "$MODEL_ARG" ]; then
    size=$(du -h "$MODEL_ARG" | cut -f1)
    note "copying $MODEL_ARG ($size) -> guest:$GUEST_PATH"
    scp "${SCP[@]}" "$MODEL_ARG" "$HOST:$GUEST_PATH" >/dev/null
    MODEL_ARG="$GUEST_PATH"
  elif [ -f "$ROOT/$MODEL_ARG" ]; then
    size=$(du -h "$ROOT/$MODEL_ARG" | cut -f1)
    note "copying $ROOT/$MODEL_ARG ($size) -> guest:$GUEST_PATH"
    scp "${SCP[@]}" "$ROOT/$MODEL_ARG" "$HOST:$GUEST_PATH" >/dev/null
    MODEL_ARG="$GUEST_PATH"
  else
    die "model not found: $MODEL_ARG (run scripts/download.sh $MODEL_NAME, or pass --model PATH)"
  fi
  OVERRIDE=1
else
  step 2/5 "model"
  note "$MODEL_NAME baked into $(basename "$BIN") — nothing to deploy"
fi

# ---------------------------------------------------------------------------
step 3/5 "input"
RUN_ARGS=()
if [ "$TOOL" = "qnx-tui" ]; then
  if [ -n "$PROMPT" ]; then
    RUN_ARGS=(--prompt "$PROMPT")
    note "prompt: $PROMPT"
  else
    note "smoke test (default prompt)"
  fi
  [ "$OVERRIDE" = 1 ] && RUN_ARGS+=(--model "$MODEL_ARG")
  [ "$STREAM" = 1 ] && RUN_ARGS+=(--stream)
else
  # Apps: copy any local file argument to the guest (`--csv FILE`, `--doc FILE`, a bare FILE).
  i=0
  while [ "$i" -lt "${#APP_ARGS[@]}" ]; do
    a="${APP_ARGS[$i]}"
    if [ -f "$a" ]; then
      note "copying $a -> guest:/tmp/$(basename "$a")"
      scp "${SCP[@]}" "$a" "$HOST:/tmp/" >/dev/null
      APP_ARGS[$i]="/tmp/$(basename "$a")"
    fi
    i=$(( i + 1 ))
  done
  note "$TOOL ${APP_ARGS[*]:-}"
  if [ "${#APP_ARGS[@]}" -gt 0 ]; then RUN_ARGS+=("${APP_ARGS[@]}"); fi
fi

# ---------------------------------------------------------------------------
step 4/5 "deploy $(basename "$BIN")"
# Identity stamp, not a content hash: a build always relinks, so size+mtime changes whenever the
# binary does. That answers "is the guest's copy current?" in one round trip — hashing a multi-GB
# binary cost ~30s on every run, warm or not.
local_meta=$(stat -f '%z %m' "$BIN" 2>/dev/null || stat -c '%s %Y' "$BIN")
local_size="${local_meta%% *}"
local_id="${local_meta%% *}:${local_meta##* }"

remote_info=$(guest "cat $STAMP 2>/dev/null | tr -d '\n'; echo; wc -c < $REMOTE 2>/dev/null" 2>/dev/null || true)
remote_id=$(printf '%s\n' "$remote_info" | sed -n '1p')
remote_size=$(printf '%s\n' "$remote_info" | sed -n '2p' | tr -d ' \n')

up_to_date=0
if [ -n "$remote_id" ] && [ "$local_id" = "$remote_id" ] && [ "$local_size" = "$remote_size" ]; then
  up_to_date=1
elif [ -n "$remote_size" ] && [ "$local_size" = "$remote_size" ]; then
  # A deploy from before the stamp existed: check its content once, then record the stamp.
  local_sum=$(cksum < "$BIN" | awk '{print $1}')
  remote_sum=$(guest "cksum < $REMOTE" 2>/dev/null | awk '{print $1}' || true)
  if [ -n "$remote_sum" ] && [ "$local_sum" = "$remote_sum" ]; then
    up_to_date=1
  fi
fi

if [ "$up_to_date" = 1 ]; then
  note "up to date on the guest"
else
  # Only relevant when we are about to write, and only pre-bake guests have these: the model is
  # now inside the binary, so a leftover GGUF is dead weight on a small disk.
  if [ "$OVERRIDE" = 0 ] && { guest_has /tmp/lfm3.gguf || guest_has /tmp/qwen.gguf; }; then
    note "removing the guest's now-obsolete model copies"
    guest 'rm -f /tmp/lfm3.gguf /tmp/qwen.gguf'
  fi
  note "copying ($(du -h "$BIN" | cut -f1))"
  scp "${SCP[@]}" "$BIN" "$HOST:$REMOTE" >/dev/null
  note "done"
fi

# Keep the stamp current so the next run stays O(1).
if [ "$remote_id" != "$local_id" ]; then
  guest "printf '%s\n' '$local_id' > $STAMP" 2>/dev/null || true
fi

# ---------------------------------------------------------------------------
step 5/5 "run"
note "$TOOL ${RUN_ARGS[*]:-}"
# QNX_TUI_STATS=1 adds per-phase prefill/decode rates (on stderr), for benchmarks.
env_prelude=""
[ -n "${QNX_TUI_STATS:-}" ] && env_prelude="export QNX_TUI_STATS=1; "
remote_cmd="${env_prelude}chmod +x $REMOTE && exec $REMOTE"
if [ "${#RUN_ARGS[@]}" -gt 0 ]; then
  for a in "${RUN_ARGS[@]}"; do remote_cmd+=" $(sh_quote "$a")"; done
fi
printf '\n' >&2
# A pty (`-tt`) is only for interactive runs. When stdin is piped, allocate none, so the local
# pipe reaches the remote program's stdin and its stdout comes straight back (bare `ssh`).
use_tty=1
if [ ! -t 0 ]; then
  use_tty=0
  if [ "${#RUN_ARGS[@]}" -gt 0 ]; then
    for a in "${RUN_ARGS[@]}"; do [ "$a" = "--tui" ] && use_tty=1; done
  fi
fi
if [ "$use_tty" = 1 ]; then
  ssh -tt "${SSH[@]}" "$HOST" "$remote_cmd"
else
  ssh "${SSH[@]}" "$HOST" "$remote_cmd"
fi
