#!/usr/bin/env bash
set -euo pipefail


ROOT="$(cd "$(dirname "$0")/.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
REGISTRY="${QEMU_REGISTRY:-ghcr.io/bitanath/qemu-system-aarch64}"
VERSION="${QEMU_VERSION:-8.2.2}"
TAG="${QEMU_TAG:-$VERSION-isv0}"
DEST="$QNX_ROOT/qemu/bin"
WORK="$QNX_ROOT/guest/output"
BIN="$ROOT/interface/build/bin"

SKIP_PULL=0
INTERACTIVE=0
for arg in "$@"; do
  case "$arg" in
    --skip-pull) SKIP_PULL=1 ;;
    --interactive) INTERACTIVE=1 ;;
    *) printf 'error: unknown flag %s\n' "$arg" >&2; exit 2 ;;
  esac
done

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }

if [ "$SKIP_PULL" = 1 ]; then
  step 1/5 "qemu (local)"
  note "skipping pull; using $DEST/qemu-system-aarch64"
else
  step 1/5 "pull $REGISTRY:$TAG"
  command -v oras >/dev/null 2>&1 || die "oras is required (brew install oras)"
  [ -n "${GHCR_TOKEN:-}" ] && printf '%s' "$GHCR_TOKEN" | oras login ghcr.io -u "${GHCR_USER:-bitanath}" --password-stdin
  stage="$(mktemp -d)"
  trap 'rm -rf "$stage"' EXIT
  oras pull "$REGISTRY:$TAG" -o "$stage"
  ( cd "$stage" && shasum -a 256 -c qemu-system-aarch64.sha256 )
  mkdir -p "$DEST"
  install -m 0755 "$stage/qemu-system-aarch64" "$DEST/qemu-system-aarch64"
  note "installed $DEST/qemu-system-aarch64"
fi

step 2/5 "preconditions (assumes ./scripts/build.sh already ran)"
[ -x "$DEST/qemu-system-aarch64" ] || die "no $DEST/qemu-system-aarch64"
for f in ifs-jv-net.bin disk-qemu qemu-virt.bios; do
  [ -f "$WORK/$f" ] || die "missing guest image $WORK/$f — see README.rst \"Guest image\""
done
for b in qnx-tui oxtail swatcat qnx-tui_selftest; do
  [ -x "$BIN/${b}_aarch64le" ] || die "missing $BIN/${b}_aarch64le — run ./scripts/build.sh"
done
note "qemu + guest image + binaries present"

step 3/5 "boot the guest"
"$ROOT/scripts/setup.sh" --boot

step 4/5 "run the project on QNX"
note "run.sh --prompt hello"
"$ROOT/scripts/run.sh" --prompt "hello"

step 5/5 "runtime tests (on the QNX guest)"
"$ROOT/tests/test.sh"
"$ROOT/tests/pipes.sh"
if [ "$INTERACTIVE" = 1 ]; then
  "$ROOT/tests/interactive.sh" 60 '1t3rq'
fi

echo
echo "consume: OK — pulled QEMU boots the QNX guest and the project runs on it"
