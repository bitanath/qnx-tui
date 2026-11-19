#!/usr/bin/env bash
# qnx-tui environment setup — the parts that are not the build and not a run.
#
#   ./scripts/setup.sh            colima + qnx-qsc container + the guest, then wait for ssh
#   ./scripts/setup.sh --boot     boot the guest only (what run.sh calls if it is down)
#   ./scripts/setup.sh --qemu     build the ISV-patched QEMU that makes HVF work
#
# Everything here persists across reboots; run.sh re-runs --boot if the guest is down.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDP="${QNX_SDP:-/home/bitan/.qnx800}"          # path as seen inside the container
KEY="${QNX_KEY:-$HOME/.qnx_workspace/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"
WORK="${QNX_WORK:-$HOME/.qnx_workspace/qemu-aarch64le/output}"
SMP="${SMP:-8}"
MEM="${MEM:-10240}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
     -o ConnectTimeout=8 -i "$KEY" -p "$PORT")
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }

# ---------------------------------------------------------------------------
boot_guest() {
  step 3/3 "guest (QEMU + HVF)"
  if guest ':' 2>/dev/null; then
    echo "   already reachable"
    return 0
  fi

  local qemu="$HOME/qemu-hvf/bin/qemu-system-aarch64" accel cpu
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

# ---------------------------------------------------------------------------
build_qemu() {
  step 1/1 "build the ISV-patched QEMU (HVF needs it)"
  local version="${QEMU_VERSION:-8.2.2}"
  local work="${QEMU_BUILD_DIR:-$HOME/qemu-build}"
  local prefix="${PREFIX:-$HOME/qemu-hvf}"
  local jobs="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 8)}"

  mkdir -p "$work"; cd "$work"
  [ -f "qemu-$version.tar.xz" ] || curl -fL --retry 3 -o "qemu-$version.tar.xz" \
      "https://download.qemu.org/qemu-$version.tar.xz"
  [ -d "qemu-$version" ] || tar xf "qemu-$version.tar.xz"
  cd "qemu-$version"

  # Apple's HVF reports MMIO data aborts with no instruction syndrome (ESR_EL2.ISV == 0)
  # for post-indexed/pair/SIMD accesses, which is how QNX's out32s() compiles; upstream
  # QEMU asserts. The patch decodes and emulates the access instead.
  if patch -p1 --forward --dry-run < "$ROOT/qemu-hvf-isv0.patch" >/dev/null 2>&1; then
    patch -p1 < "$ROOT/qemu-hvf-isv0.patch"
  else
    echo "   (patch already applied, or does not apply cleanly — continuing)"
  fi

  rm -rf build && mkdir build && cd build
  echo "   configuring (aarch64-softmmu only)"
  ../configure --prefix="$prefix" --target-list=aarch64-softmmu \
    --disable-werror --disable-docs --disable-tools --disable-guest-agent \
    --disable-gtk --disable-sdl --disable-vnc --disable-curses \
    --disable-capstone --disable-glusterfs --disable-libssh \
    --disable-brlapi --disable-curl --disable-opengl >/dev/null
  echo "   building (-j$jobs)"
  make -j"$jobs" >/dev/null
  make install >/dev/null
  "$prefix/bin/qemu-system-aarch64" --version | head -1
}

# ---------------------------------------------------------------------------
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
