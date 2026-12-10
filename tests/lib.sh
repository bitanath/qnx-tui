#!/usr/bin/env bash
# lib.sh — internal helpers sourced by the qnx-tui scripts. Not an entrypoint.
#
# Everything the entrypoints share lives here once: repo paths, the guest
# connection, logging, host/guest/QEMU readiness, deploy, and the assertion
# helpers used by `run.sh --selftest`.
#
# Sourced with:  source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Callers set `set -euo pipefail` themselves; this file only defines things.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# --- connection -------------------------------------------------------------
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
QNX_KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
QNX_PORT="${QNX_PORT:-2222}"
QNX_HOST="${QNX_HOST:-root@127.0.0.1}"
DEPLOY_DIR="${QNX_DEPLOY_DIR:-/data/home/root/bin}"
EXAMPLES_DIR="${QNX_EXAMPLES_DIR:-$(dirname "$DEPLOY_DIR")/examples}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
     -o ConnectTimeout=8 -i "$QNX_KEY" -p "$QNX_PORT")
SCP=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
     -i "$QNX_KEY" -P "$QNX_PORT")

# --- logging ----------------------------------------------------------------
step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die()  { printf 'error: %s\n' "$1" >&2; exit 1; }

# --- guest ------------------------------------------------------------------
guest()       { ssh "${SSH[@]}" "$QNX_HOST" "$@"; }              # inherits stdin
guest_quiet() { ssh "${SSH[@]}" "$QNX_HOST" "$@" </dev/null; }   # no stdin
guest_alive() { # a couple of retries: QNX sshd can briefly refuse under rapid connects
  local i
  for i in 1 2 3; do
    ssh "${SSH[@]}" "$QNX_HOST" ':' >/dev/null 2>&1 </dev/null && return 0
    sleep 1
  done
  return 1
}

# --- repo paths / invariants ------------------------------------------------
BUILD="$ROOT/interface/build"
BIN="$BUILD/bin"
EXAMPLES="$ROOT/libraries/examples"
APPS=(xman)
# Which app(s) to keep on the guest. We keep one tool at a time: anything else
# already deployed is removed before the push. Override with QNX_APPS.
# shellcheck disable=SC2206
DEPLOY_APPS=(${QNX_APPS:-xman})
TEST_BIN="qnx-tui_selftest"
MODELS=(LFM3-1.7B-Q5_K_M.gguf GLiDE-0.8B-Q5_K_M.gguf)

# guest-side name for a locally-built <name>_aarch64le
deploy_name() {
  case "$1" in
    "$TEST_BIN") printf 'selftest' ;;
    *) printf '%s' "$1" ;;
  esac
}

require_models() {
  local missing="" f
  for f in "${MODELS[@]}"; do
    [ -f "$ROOT/$f" ] || missing="$missing $f"
  done
  [ -z "$missing" ] || die "model(s) missing:$missing — run ./scripts/download.sh"
}

require_binaries() {
  local missing="" b
  for b in "${APPS[@]}" "$TEST_BIN"; do
    [ -x "$BIN/${b}_aarch64le" ] || missing="$missing $b"
  done
  [ -z "$missing" ] || die "binary(ies) missing:$missing — run ./scripts/build.sh"
}

# --- host (colima + the qnx-qsc container) ----------------------------------
qsc_running() { docker inspect -f '{{.State.Status}}' qnx-qsc 2>/dev/null | grep -qx running; }

ensure_host() {
  step host "colima (Linux VM)"
  if colima status >/dev/null 2>&1; then note "already running"; else colima start; fi
  step host "qnx-qsc container (QNX SDP)"
  if qsc_running; then
    note "already running"
  else
    docker start qnx-qsc >/dev/null && note "started"
  fi
}

# --- patched GL QEMU (bundled, self-contained) ------------------------------
# The GHCR artifact carries the GL QEMU + its whole dylib closure (lib/) and the
# guest images (disk-qemu.zst, ifs-jv-net.bin, qemu-virt.bios) + manifest.sha256.
QEMU_DIR="$QNX_ROOT/qemu"
QEMU_BIN="$QEMU_DIR/bin/qemu-system-aarch64"
QEMU_LIB="$QEMU_DIR/bin/lib"
QEMU_REGISTRY="${QEMU_REGISTRY:-ghcr.io/bitanath/qemu-system-aarch64}"
QEMU_VERSION="${QEMU_VERSION:-8.2.2}"
QEMU_TAG="${QEMU_TAG:-$QEMU_VERSION-isv0}"

# where the GL QEMU finds its bundled dylibs (incl. libepoxy's dlopen of libEGL)
qemu_env() { printf 'DYLD_LIBRARY_PATH=%s' "$QEMU_LIB"; }

_qemu_ready() {
  [ -x "$QEMU_BIN" ] && [ -d "$QEMU_LIB" ] \
    && [ -f "$WORK/disk-qemu" ] && [ -f "$WORK/ifs-jv-net.bin" ] && [ -f "$WORK/qemu-virt.bios" ]
}

ensure_qemu() {
  step qemu "patched GL QEMU (bundled)"
  if _qemu_ready && [ "${FORCE_QEMU:-0}" != 1 ]; then
    note "present: $QEMU_BIN (+ $(ls "$QEMU_LIB" | wc -l | tr -d ' ') libs) (FORCE_QEMU=1 to re-pull)"
    return
  fi
  command -v python3 >/dev/null 2>&1 || die "python3 required to pull QEMU"
  local start=$SECONDS
  note "pull $QEMU_REGISTRY:$QEMU_TAG (multi-GB; this can take a while)"
  local stage="$QNX_ROOT/cache/qemu-bundle"
  mkdir -p "$stage"
  python3 "$ROOT/scripts/pull-qemu-bundle.py" "$QEMU_REGISTRY:$QEMU_TAG" "$stage" || {
    die "resumable QEMU bundle pull failed; partial verified ranges are retained at $stage — rerun to resume"
  }
  ( cd "$stage" && shasum -a 256 -c manifest.sha256 )
  # QEMU binary + bundled dylibs (@loader_path/lib)
  mkdir -p "$QEMU_DIR/bin"
  install -m 0755 "$stage/qemu-system-aarch64" "$QEMU_BIN"
  rm -rf "$QEMU_LIB"; mkdir -p "$QEMU_LIB"
  cp -f "$stage"/lib/*.dylib "$QEMU_LIB"/
  # guest images
  mkdir -p "$WORK"
  install -m 0644 "$stage/ifs-jv-net.bin" "$WORK/ifs-jv-net.bin"
  install -m 0644 "$stage/qemu-virt.bios" "$WORK/qemu-virt.bios"
  if [ ! -f "$WORK/disk-qemu" ]; then
    note "expanding disk-qemu (~16 GiB) ..."
    cat "$stage"/disk-qemu.zst.part* > "$stage/disk-qemu.zst"
    zstd -d -f "$stage/disk-qemu.zst" -o "$WORK/disk-qemu"
  fi
  rm -rf "$stage"
  note "installed $QEMU_BIN + $(ls "$QEMU_LIB" | wc -l | tr -d ' ') libs ($((SECONDS - start))s)"
}

# --- guest boot -------------------------------------------------------------
WORK="${QNX_WORK:-$QNX_ROOT/guest/output}"
SMP="${SMP:-8}"
MEM="${MEM:-10240}"

boot_guest() {
  step boot "QEMU + HVF"
  if guest_alive; then note "already reachable"; return 0; fi

  local qemu="$QEMU_BIN" accel cpu
  if [ -x "$qemu" ]; then
    accel="${ACCEL:-hvf}"; cpu="${CPU:-host}"
  else
    qemu="$(command -v qemu-system-aarch64 || true)"
    [ -n "$qemu" ] || die "no qemu-system-aarch64 (run ./scripts/qemu.sh)"
    note "patched QEMU not found; using TCG (slow)"
    accel="${ACCEL:-tcg,thread=multi}"; cpu="${CPU:-max}"
  fi

  local f
  for f in ifs-jv-net.bin disk-qemu qemu-virt.bios; do
    [ -f "$WORK/$f" ] || die "missing guest image $WORK/$f"
  done

  pkill -f 'qemu-system-aarch64' 2>/dev/null || true
  sleep 1
  ( cd "$WORK" && "$qemu" \
      -M virt,gic-version=3 -accel "$accel" -cpu "$cpu" -smp "$SMP" -m "$MEM" \
      -bios qemu-virt.bios \
      -device loader,file=ifs-jv-net.bin,addr=0x40200000,force-raw=true \
      -drive file=disk-qemu,if=none,id=drv0,format=raw -device virtio-blk-device,drive=drv0 \
      -netdev "user,id=net0,hostfwd=tcp::${QNX_PORT}-:22" -device virtio-net-device,netdev=net0 \
      -serial file:serial-run.log -display none -monitor none \
      -daemonize -pidfile qemu.pid )
  note "booted: -smp $SMP -cpu $cpu -accel $accel (serial -> $WORK/serial-run.log)"

  local start=$SECONDS i
  printf '   waiting for ssh'
  for i in $(seq 1 60); do
    sleep 2
    if guest_alive; then printf ' ok (%ss)\n' "$((SECONDS - start))"; return 0; fi
    printf ' %ss' "$((SECONDS - start))"
  done
  printf '\n'
  die "guest did not come up (see $WORK/serial-run.log)"
}

ensure_guest() { if guest_alive; then note "guest reachable"; else boot_guest; fi; }

# --- deploy -----------------------------------------------------------------
push_bin() { # push_bin <name>
  local name="$1"
  local local_bin="$BIN/${name}_aarch64le" remote="$DEPLOY_DIR/$(deploy_name "$name")"
  local stamp="$DEPLOY_DIR/.$(deploy_name "$name").stamp"
  local local_id have
  local_id="$(stat -f '%z:%m' "$local_bin" 2>/dev/null || stat -c '%s:%Y' "$local_bin")"
  have="$(guest_quiet "cat '$stamp' 2>/dev/null" | tr -d ' \n' || true)"
  if [ "$have" = "$local_id" ]; then note "$(deploy_name "$name") (up to date)"; return; fi
  local start=$SECONDS
  note "push $(deploy_name "$name") ($(du -h "$local_bin" | cut -f1)) ..."
  scp "${SCP[@]}" "$local_bin" "$QNX_HOST:$remote" >/dev/null
  guest_quiet "chmod +x '$remote'; printf '%s' '$local_id' > '$stamp'" >/dev/null 2>&1 || true
  note "  done ($((SECONDS - start))s)"
}

deploy_examples() {
  [ -d "$EXAMPLES" ] || return 0
  step examples "examples -> $QNX_HOST:$EXAMPLES_DIR"
  guest_quiet "mkdir -p '$EXAMPLES_DIR'" >/dev/null 2>&1 \
    || die "cannot create $EXAMPLES_DIR on the guest"
  local f
  for f in "$EXAMPLES"/*; do
    [ -f "$f" ] || continue
    scp "${SCP[@]}" "$f" "$QNX_HOST:$EXAMPLES_DIR/" >/dev/null
    note "$(basename "$f")"
  done
}

deploy_all() {
  step deploy "apps -> $QNX_HOST:$DEPLOY_DIR"
  guest_quiet "mkdir -p '$DEPLOY_DIR'" >/dev/null 2>&1 \
    || die "cannot create $DEPLOY_DIR on the guest"
  # Drop tools from earlier layouts so the guest never keeps a renamed/removed app.
  local a b
  for a in swatcat oxtail decide; do
    guest_quiet "rm -f '$DEPLOY_DIR/$a' '$DEPLOY_DIR/.$a.stamp'" >/dev/null 2>&1 || true
  done
  local keep=" ${DEPLOY_APPS[*]} ${TEST_BIN} "
  # One tool at a time: drop any deployed app we're not deploying now, so the
  # guest never accumulates stale (multi-GB) tools.
  for a in "${APPS[@]}"; do
    case "$keep" in
      *" $a "*) ;;
      *)
        guest_quiet "rm -f '$DEPLOY_DIR/$(deploy_name "$a")' '$DEPLOY_DIR/.$(deploy_name "$a").stamp'" >/dev/null 2>&1 || true
        note "removed $(deploy_name "$a") (one tool at a time)" ;;
    esac
  done
  for b in "${DEPLOY_APPS[@]}" "$TEST_BIN"; do
    if [ -x "$BIN/${b}_aarch64le" ]; then push_bin "$b"; else note "$(deploy_name "$b") (not built; skipped)"; fi
  done
  deploy_examples
}

# --- assertions (run.sh --selftest) -----------------------------------------
fail=0
check() { # check <label> <haystack> <needle>
  if [[ "$2" == *"$3"* ]]; then
    printf 'ok: %s\n' "$1"
  else
    printf 'FAIL: %s — expected %q\n' "$1" "$3" >&2
    fail=1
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
check_no_ansi() { # check_no_ansi <label> <bytes>
  if [[ "$2" == *$'\x1b'* ]]; then
    printf 'FAIL: %s — output contains ANSI escapes\n' "$1" >&2
    fail=1
  else
    printf 'ok: %s (plain)\n' "$1"
  fi
}
