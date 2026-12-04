#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
CNT_HOME="${QNX_CNT_HOME:-$(printf '%s' "$HOME" | sed -E 's|^/Users/|/home/|')}"
SDP="${QNX_SDP:-$CNT_HOME/.qnx/qnx-env/sdp}"   # path as seen inside the container
KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"
WORK="${QNX_WORK:-$QNX_ROOT/guest/output}"
SMP="${SMP:-8}"
MEM="${MEM:-10240}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
     -o ConnectTimeout=8 -i "$KEY" -p "$PORT")
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }

boot_guest() {
  step 3/3 "guest (QEMU + HVF)"
  if guest ':' 2>/dev/null; then
    echo "   already reachable"
    return 0
  fi

  local qemu="$QNX_ROOT/qemu/bin/qemu-system-aarch64" accel cpu
  if [ -x "$qemu" ]; then
    accel="${ACCEL:-hvf}"; cpu="${CPU:-host}"
  else
    qemu="$(command -v qemu-system-aarch64 || true)"
    [ -n "$qemu" ] || { echo "error: no qemu-system-aarch64 (run --qemu)" >&2; exit 1; }
    echo "   note: patched QEMU not found, using TCG (slow; run --qemu to build it)"
    accel="${ACCEL:-tcg,thread=multi}"; cpu="${CPU:-max}"
  fi

  for f in ifs-jv-net.bin disk-qemu qemu-virt.bios; do
    [ -f "$WORK/$f" ] || { echo "error: missing $WORK/$f" >&2; exit 1; }
  done

  pkill -f 'qemu-system-aarch64' 2>/dev/null || true
  sleep 1
  ( cd "$WORK" && "$qemu" \
      -M virt,gic-version=3 -accel "$accel" -cpu "$cpu" -smp "$SMP" -m "$MEM" \
      -bios qemu-virt.bios \
      -device loader,file=ifs-jv-net.bin,addr=0x40200000,force-raw=true \
      -drive file=disk-qemu,if=none,id=drv0,format=raw -device virtio-blk-device,drive=drv0 \
      -netdev "user,id=net0,hostfwd=tcp::${PORT}-:22" -device virtio-net-device,netdev=net0 \
      -serial file:serial-run.log -display none -monitor none \
      -daemonize -pidfile qemu.pid )
  echo "   booting: -smp $SMP -cpu $cpu -accel $accel (serial -> $WORK/serial-run.log)"

  printf "   waiting for ssh"
  for _ in $(seq 1 60); do
    sleep 2
    if guest ':' 2>/dev/null; then printf ' ok\n'; return 0; fi
    printf '.'
  done
  echo; echo "error: guest did not come up (see $WORK/serial-run.log)" >&2
  exit 1
}

build_static_libffi() { # <destdir>  — Homebrew ships no libffi.a
  local dest="$1" version="${LIBFFI_VERSION:-3.8.2}"
  local src="$work/libffi-$version"
  [ -f "$work/libffi-$version.tar.gz" ] || curl -fL --retry 3 -o "$work/libffi-$version.tar.gz" \
      "https://github.com/libffi/libffi/releases/download/v$version/libffi-$version.tar.gz"
  [ -d "$src" ] || tar xf "$work/libffi-$version.tar.gz" -C "$work"
  ( cd "$src" && ./configure --prefix="$work/ffi-prefix" --enable-static --disable-shared >/dev/null 2>&1 \
      && make -j"$jobs" >/dev/null 2>&1 )
  local a; a="$(find "$src" -name libffi.a -path '*.libs*' 2>/dev/null | head -1)"
  [ -n "$a" ] || { echo "error: could not build static libffi" >&2; exit 1; }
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
  step 1/1 "build the ISV-patched, Homebrew-free QEMU (HVF needs the patch)"
  local version="${QEMU_VERSION:-8.2.2}"
  local work="${QEMU_BUILD_DIR:-$QNX_ROOT/qemu-build}"
  local prefix="${PREFIX:-$QNX_ROOT/qemu}"
  local jobs="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 8)}"
  local static="${QEMU_STATIC:-1}"
  local brew_prefix; brew_prefix="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"

  command -v meson >/dev/null 2>&1 || { echo "error: meson is required (brew install meson ninja)" >&2; exit 1; }
  command -v ninja >/dev/null 2>&1 || { echo "error: ninja is required (brew install meson ninja)" >&2; exit 1; }
  if [ "$static" = 1 ]; then
    local missing=""
    for pkg in glib-2.0 gobject-2.0 gio-2.0 pixman-1 slirp; do
      pkg-config --exists "$pkg" 2>/dev/null || missing="$missing $pkg"
    done
    [ -z "$missing" ] || {
      echo "error: missing build-time pkg-config deps:$missing" >&2
      echo "       install them first: brew install glib pixman libslirp gettext pcre2" >&2
      exit 1
    }
  fi

  mkdir -p "$work"; cd "$work"
  [ -f "qemu-$version.tar.xz" ] || curl -fL --retry 3 -o "qemu-$version.tar.xz" \
      "https://download.qemu.org/qemu-$version.tar.xz"
  [ -d "qemu-$version" ] || tar xf "qemu-$version.tar.xz"
  cd "qemu-$version"

  if patch -p1 --forward --dry-run < "$ROOT/qemu-hvf-isv0.patch" >/dev/null 2>&1; then
    patch -p1 < "$ROOT/qemu-hvf-isv0.patch"
  else
    echo "   (patch already applied, or does not apply cleanly — continuing)"
  fi

  # With QEMU_STATIC=1: build a static libffi (Homebrew ships none) and point
  # meson at private .pc files whose Libs: are the static archives. Meson passes
  # an absolute path through verbatim, whereas Homebrew's .pc files hand out
  # dylibs. The crypto backends are disabled, so QEMU uses its bundled glib hash
  # fallback. Result: no Homebrew runtime dependency.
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
  echo "   configuring (aarch64-softmmu only; static=$static)"
  env ${pkg_env[@]+"${pkg_env[@]}"} ../configure --prefix="$prefix" --target-list=aarch64-softmmu \
    --disable-werror --disable-docs --disable-tools --disable-guest-agent \
    --disable-gtk --disable-sdl --disable-vnc --disable-curses \
    --disable-capstone --disable-glusterfs --disable-libssh \
    --disable-brlapi --disable-curl --disable-opengl \
    --disable-modules --disable-gnutls --disable-libusb --disable-png \
    --disable-zstd --disable-vde --disable-nettle --disable-gcrypt >/dev/null
  echo "   building (-j$jobs)"
  make -j"$jobs" >/dev/null
  make install >/dev/null
  "$prefix/bin/qemu-system-aarch64" --version | head -1

  if [ "$static" = 1 ]; then
    if otool -L "$prefix/bin/qemu-system-aarch64" | grep -q "$brew_prefix"; then
      echo "   warning: still links Homebrew dylibs:" >&2
      otool -L "$prefix/bin/qemu-system-aarch64" | grep "$brew_prefix" >&2
      return 1
    fi
    echo "   self-contained: no Homebrew dylib dependencies"
  fi
}

case "${1:-}" in
  --boot) boot_guest ;;
  --qemu) build_qemu ;;
  "" )
    step 1/3 "colima (Linux VM)"
    if colima status >/dev/null 2>&1; then echo "   already running"; else colima start; fi

    step 2/3 "qnx-qsc container (QNX SDP)"
    if [ "$(docker inspect -f '{{.State.Status}}' qnx-qsc 2>/dev/null)" = "running" ]; then
      echo "   already running"
    else
      docker start qnx-qsc >/dev/null; echo "   started"
    fi
    docker exec qnx-qsc bash -c "source $SDP/qnxsdp-env.sh >/dev/null 2>&1 && qcc -V" | head -1

    boot_guest
    echo
    echo "setup: OK — ./scripts/build.sh && ./scripts/run.sh --tui" ;;
  * ) echo "usage: $0 [--boot|--qemu]" >&2; exit 2 ;;
esac
