#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"

REGISTRY="${QEMU_REGISTRY:-ghcr.io/bitanath/qemu-system-aarch64}"
VERSION="${QEMU_VERSION:-8.2.2}"
TAG="${QEMU_TAG:-$VERSION-isv0}"
BIN="${QEMU_BIN:-$QNX_ROOT/qemu/bin/qemu-system-aarch64}"

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }

command -v oras >/dev/null 2>&1 || die "oras is required (brew install oras)"
command -v otool >/dev/null 2>&1 || die "otool is required (Xcode Command Line Tools)"
[ -x "$BIN" ] || die "no binary at $BIN — run ./scripts/setup.sh --qemu first"

step 1/3 "check $BIN"
if otool -L "$BIN" | grep -q '/opt/homebrew'; then
  printf 'error: %s still links Homebrew dylibs:\n' "$BIN" >&2
  otool -L "$BIN" | grep '/opt/homebrew' >&2
  printf '       rebuild with ./scripts/setup.sh --qemu (QEMU_STATIC=1) first.\n' >&2
  exit 1
fi
note "no Homebrew dylib dependencies"
note "$("$BIN" --version | head -1)"

step 2/3 "stage the payload"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp -f "$BIN" "$stage/qemu-system-aarch64"
sha=$(shasum -a 256 "$stage/qemu-system-aarch64" | awk '{print $1}')
printf '%s  qemu-system-aarch64\n' "$sha" > "$stage/qemu-system-aarch64.sha256"
note "sha256 $sha"

step 3/3 "oras push $REGISTRY:$TAG"
if [ -n "${GHCR_TOKEN:-}" ]; then
  printf '%s' "$GHCR_TOKEN" | oras login ghcr.io -u "${GHCR_USER:-bitanath}" --password-stdin
fi
revision="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
source="$(git -C "$ROOT" remote get-url origin 2>/dev/null || echo "$ROOT")"
( cd "$stage" && oras push "$REGISTRY:$TAG" \
  --artifact-type application/vnd.qnx-tui.qemu.binary \
  --annotation "org.opencontainers.image.title=qemu-system-aarch64" \
  --annotation "org.opencontainers.image.version=$VERSION" \
  --annotation "org.opencontainers.image.revision=$revision" \
  --annotation "org.opencontainers.image.source=$source" \
  --annotation "dev.qnx-tui.platform=macos/arm64" \
  --annotation "dev.qnx-tui.patch=isv0" \
  --annotation "dev.qnx-tui.qemu-version=$("$BIN" --version | head -1)" \
  --annotation "dev.qnx-tui.sha256=$sha" \
  qemu-system-aarch64:application/octet-stream \
  qemu-system-aarch64.sha256:text/plain )

echo
echo "publish: OK — $REGISTRY:$TAG"
echo "   consume with: ./scripts/consume.sh"
