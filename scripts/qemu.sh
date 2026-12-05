#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

# qemu.sh — MAINTAINER ESCAPE HATCH. Normal users never need this: build.sh pulls
# the patched QEMU from GHCR. This rebuilds it from source (the HVF ISV patch,
# statically linked, no Homebrew at runtime) and can republish it.
#
#   ./scripts/qemu.sh             build  -> $QNX_ROOT/qemu/bin/qemu-system-aarch64
#   ./scripts/qemu.sh --publish   push the built binary to GHCR
#
# Building needs: brew install meson ninja glib pixman libslirp gettext pcre2

usage() {
  cat <<'USAGE'
qemu.sh — build (or publish) the patched, Homebrew-free QEMU. Maintainer only.

  ./scripts/qemu.sh             build locally (QEMU_STATIC=1 by default)
  ./scripts/qemu.sh --publish   push the built binary to GHCR (needs oras)

  env: QEMU_VERSION (default 8.2.2)   QEMU_REGISTRY   QEMU_TAG
       QEMU_STATIC (default 1)        QEMU_BUILD_DIR  PREFIX  JOBS
USAGE
}

PUBLISH=0
case "${1:-}" in
  "" ) ;;
  --publish) PUBLISH=1 ;;
  -h|--help) usage; exit 0 ;;
  *) printf 'error: unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
esac
[ $# -le 1 ] || { printf 'error: too many arguments\n' >&2; usage >&2; exit 2; }

build_static_libffi() { # <destdir>  — Homebrew ships no libffi.a
  local dest="$1" version="${LIBFFI_VERSION:-3.8.2}"
  local src="$work/libffi-$version"
  [ -f "$work/libffi-$version.tar.gz" ] || curl -fL --retry 3 -o "$work/libffi-$version.tar.gz" \
      "https://github.com/libffi/libffi/releases/download/v$version/libffi-$version.tar.gz"
  [ -d "$src" ] || tar xf "$work/libffi-$version.tar.gz" -C "$work"
  ( cd "$src" && ./configure --prefix="$work/ffi-prefix" --enable-static --disable-shared >/dev/null 2>&1 \
      && make -j"$jobs" >/dev/null 2>&1 )
  local a; a="$(find "$src" -name libffi.a -path '*.libs*' 2>/dev/null | head -1)"
  [ -n "$a" ] || die "could not build static libffi"
  cp -f "$a" "$dest/libffi.a"
}

make_private_pc_dir() { # <pcdir> <slibs> <brew_prefix>
  local pcdir="$1" slibs="$2" bp="$3" pkg
  rm -rf "$pcdir"; mkdir -p "$pcdir"
  local -a search=("$slibs" "$bp/opt/glib/lib" "$bp/opt/pixman/lib" \
    "$bp/opt/libslirp/lib" "$bp/opt/gettext/lib" "$bp/opt/pcre2/lib")
  for pkg in glib-2.0 gobject-2.0 gio-2.0 gio-unix-2.0 \
             gmodule-2.0 gmodule-no-export-2.0 gmodule-export-2.0 \
             pixman-1 slirp ; do
    pkg-config --exists "$pkg" 2>/dev/null || continue
    local ver cflags libs tok name f d inlined=""
    ver="$(pkg-config --modversion "$pkg")"
    cflags="$(pkg-config --cflags "$pkg")"
    libs="$(pkg-config --static --libs "$pkg")"
    for tok in $libs; do
      case "$tok" in
        -l*)
          name="${tok#-l}"; f=""
          for d in "${search[@]}"; do
            if [ -f "$d/lib$name.a" ]; then f="$d/lib$name.a"; break; fi
          done
          if [ -n "$f" ]; then inlined="$inlined $f"; else inlined="$inlined $tok"; fi ;;
        *) inlined="$inlined $tok" ;;
      esac
    done
    printf 'Name: %s\nDescription: private static %s for qnx-tui\nVersion: %s\nCflags: %s\nLibs: %s\n' \
      "$pkg" "$pkg" "$ver" "$cflags" "$inlined" > "$pcdir/$pkg.pc"
  done
}

build_qemu() {
  step build "ISV-patched, Homebrew-free QEMU (HVF needs the patch)"
  local version="$QEMU_VERSION"
  local work="${QEMU_BUILD_DIR:-$QNX_ROOT/qemu-build}"
  local prefix="${PREFIX:-$QNX_ROOT/qemu}"
  local jobs="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 8)}"
  local static="${QEMU_STATIC:-1}"
  local brew_prefix; brew_prefix="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"

  command -v meson >/dev/null 2>&1 || die "meson is required (brew install meson ninja)"
  command -v ninja >/dev/null 2>&1 || die "ninja is required (brew install meson ninja)"
  if [ "$static" = 1 ]; then
    local missing=""
    for pkg in glib-2.0 gobject-2.0 gio-2.0 pixman-1 slirp; do
      pkg-config --exists "$pkg" 2>/dev/null || missing="$missing $pkg"
    done
    [ -z "$missing" ] || die "missing build-time pkg-config deps:$missing (brew install glib pixman libslirp gettext pcre2)"
  fi

  mkdir -p "$work"; cd "$work"
  [ -f "qemu-$version.tar.xz" ] || curl -fL --retry 3 -o "qemu-$version.tar.xz" \
      "https://download.qemu.org/qemu-$version.tar.xz"
  [ -d "qemu-$version" ] || tar xf "qemu-$version.tar.xz"
  cd "qemu-$version"

  if patch -p1 --forward --dry-run < "$ROOT/qemu-hvf-isv0.patch" >/dev/null 2>&1; then
    patch -p1 < "$ROOT/qemu-hvf-isv0.patch"
  else
    note "(patch already applied, or does not apply cleanly — continuing)"
  fi

  # QEMU_STATIC=1: build a static libffi (Homebrew ships none) and point meson at
  # private .pc files whose Libs: are the static archives. Result: no Homebrew
  # runtime dependency.
  local -a pkg_env=()
  if [ "$static" = 1 ]; then
    local slibs="$work/static-libs"
    rm -rf "$slibs"; mkdir -p "$slibs"
    build_static_libffi "$slibs"
    local pcdir="$work/private-pc"
    make_private_pc_dir "$pcdir" "$slibs" "$brew_prefix"
    pkg_env=(PKG_CONFIG_PATH="$pcdir")
  fi

  rm -rf build && mkdir build && cd build
  note "configuring (aarch64-softmmu only; static=$static)"
  env ${pkg_env[@]+"${pkg_env[@]}"} ../configure --prefix="$prefix" --target-list=aarch64-softmmu \
    --disable-werror --disable-docs --disable-tools --disable-guest-agent \
    --disable-gtk --disable-sdl --disable-vnc --disable-curses \
    --disable-capstone --disable-glusterfs --disable-libssh \
    --disable-brlapi --disable-curl --disable-opengl \
    --disable-modules --disable-gnutls --disable-libusb --disable-png \
    --disable-zstd --disable-vde --disable-nettle --disable-gcrypt >/dev/null
  note "building (-j$jobs)"
  make -j"$jobs" >/dev/null
  make install >/dev/null
  "$prefix/bin/qemu-system-aarch64" --version | head -1

  if [ "$static" = 1 ]; then
    if otool -L "$prefix/bin/qemu-system-aarch64" | grep -q "$brew_prefix"; then
      note "warning: still links Homebrew dylibs:"
      otool -L "$prefix/bin/qemu-system-aarch64" | grep "$brew_prefix" >&2
      return 1
    fi
    note "self-contained: no Homebrew dylib dependencies"
  fi
  note "built $QEMU_BIN"
}

publish() {
  command -v oras >/dev/null 2>&1 || die "oras is required (brew install oras)"
  command -v otool >/dev/null 2>&1 || die "otool is required (Xcode Command Line Tools)"
  [ -x "$QEMU_BIN" ] || die "no $QEMU_BIN — run ./scripts/qemu.sh first"

  step publish "check $QEMU_BIN"
  if otool -L "$QEMU_BIN" | grep -q '/opt/homebrew'; then
    printf 'error: %s still links Homebrew dylibs:\n' "$QEMU_BIN" >&2
    otool -L "$QEMU_BIN" | grep '/opt/homebrew' >&2
    die "rebuild with ./scripts/qemu.sh (QEMU_STATIC=1) first"
  fi
  note "no Homebrew dylib dependencies"
  note "$("$QEMU_BIN" --version | head -1)"

  local stage; stage="$(mktemp -d)"
  cp -f "$QEMU_BIN" "$stage/qemu-system-aarch64"
  local sha; sha="$(shasum -a 256 "$stage/qemu-system-aarch64" | awk '{print $1}')"
  printf '%s  qemu-system-aarch64\n' "$sha" > "$stage/qemu-system-aarch64.sha256"
  note "sha256 $sha"

  step publish "oras push $QEMU_REGISTRY:$QEMU_TAG"
  if [ -n "${GHCR_TOKEN:-}" ]; then
    printf '%s' "$GHCR_TOKEN" | oras login ghcr.io -u "${GHCR_USER:-bitanath}" --password-stdin
  fi
  local revision source
  revision="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
  source="$(git -C "$ROOT" remote get-url origin 2>/dev/null || echo "$ROOT")"
  ( cd "$stage" && oras push "$QEMU_REGISTRY:$QEMU_TAG" \
    --artifact-type application/vnd.qnx-tui.qemu.binary \
    --annotation "org.opencontainers.image.title=qemu-system-aarch64" \
    --annotation "org.opencontainers.image.version=$QEMU_VERSION" \
    --annotation "org.opencontainers.image.revision=$revision" \
    --annotation "org.opencontainers.image.source=$source" \
    --annotation "dev.qnx-tui.platform=macos/arm64" \
    --annotation "dev.qnx-tui.patch=isv0" \
    --annotation "dev.qnx-tui.qemu-version=$("$QEMU_BIN" --version | head -1)" \
    --annotation "dev.qnx-tui.sha256=$sha" \
    qemu-system-aarch64:application/octet-stream \
    qemu-system-aarch64.sha256:text/plain )
  rm -rf "$stage"

  echo
  echo "publish: OK — $QEMU_REGISTRY:$QEMU_TAG"
}

if [ "$PUBLISH" = 1 ]; then publish; else build_qemu; fi
