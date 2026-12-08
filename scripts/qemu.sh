#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"

# qemu.sh — build (or publish) the patched, self-contained GL QEMU.
#
# The desktop uses QEMU + HVF + virtio-gpu-gl (real GL). build.sh / desktop.sh
# pull the ready-made bundle from GHCR; normal users never need this script.
# It rebuilds the whole GL stack from source and can republish the bundle.
#
#   ./scripts/qemu.sh             build  -> $QNX_ROOT/qemu/bin/qemu-system-aarch64 (+ lib/)
#   ./scripts/qemu.sh --publish   push the bundle to GHCR (needs oras)
#
# Build needs: brew install meson ninja glib pixman libslirp gettext pcre2
#              (Mesa for the runtime EGL/GL — bundled at publish time)

usage() {
  cat <<'USAGE'
qemu.sh — build (or publish) the patched, self-contained GL QEMU. Maintainer only.

  ./scripts/qemu.sh             build locally (GL: libepoxy + virglrenderer + QEMU)
  ./scripts/qemu.sh --publish   push the bundle (QEMU + libs + guest images) to GHCR

  env: QEMU_VERSION (8.2.2)  QEMU_REGISTRY  QEMU_TAG  QEMU_BUILD_DIR  JOBS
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

WORK="${QEMU_BUILD_DIR:-$QNX_ROOT/qemu-build}"
GLPREFIX="${PREFIX:-$QNX_ROOT/qemu-gl/prefix}"
JOBS="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 8)}"

# --- 1. libepoxy (EGL on macOS) ---------------------------------------------
build_epoxy() {
  step deps "libepoxy (EGL)"
  local v=1.5.10 src="$WORK/libepoxy-$v"
  [ -f "$WORK/libepoxy-$v.tar.gz" ] || curl -fL --retry 3 -o "$WORK/libepoxy-$v.tar.gz" \
      "https://github.com/anholt/libepoxy/releases/download/$v/libepoxy-$v.tar.gz"
  [ -d "$src" ] || tar xf "$WORK/libepoxy-$v.tar.gz" -C "$WORK"
  ( cd "$src" && patch -p1 --forward < "$ROOT/libepoxy-apple-egl.patch" >/dev/null 2>&1 || true )
  rm -rf "$src/build"
  meson setup "$src/build" --prefix="$GLPREFIX" \
    -Degl=yes -Dglx=no -Dx11=false -Dtests=false -Ddocs=false \
    -Dbuildtype=debugoptimized >/dev/null
  ninja -C "$src/build" install >/dev/null
  note "installed libepoxy -> $GLPREFIX/lib/libepoxy.0.dylib"
}

# --- 2. virglrenderer (EGL) -------------------------------------------------
build_virgl() {
  step deps "virglrenderer (EGL)"
  local v=1.3.0 src="$WORK/virglrenderer-$v"
  [ -f "$WORK/virglrenderer-$v.tar.gz" ] || curl -fL --retry 3 -o "$WORK/virglrenderer-$v.tar.gz" \
      "https://gitlab.freedesktop.org/virgl/virglrenderer/-/archive/$v/virglrenderer-$v.tar.gz"
  [ -d "$src" ] || tar xf "$WORK/virglrenderer-$v.tar.gz" -C "$WORK"
  rm -rf "$src/build"
  PKG_CONFIG_PATH="$GLPREFIX/lib/pkgconfig:$(pkg-config --variable pc_path pkg-config)" \
    meson setup "$src/build" --prefix="$GLPREFIX" \
      -Dplatforms=egl -Dvenus=false -Dtests=false -Dvideo=false \
      -Dbuildtype=release >/dev/null
  ninja -C "$src/build" install >/dev/null
  note "installed virglrenderer -> $GLPREFIX/lib/libvirglrenderer.1.dylib"
}

# --- 3. QEMU (HVF ISV + macOS EGL, opengl/virgl) ----------------------------
build_qemu() {
  step qemu "QEMU $QEMU_VERSION + ISV + egl-macos + opengl/virglrenderer"
  local version="$QEMU_VERSION" src="$WORK/qemu-$version"
  [ -f "$WORK/qemu-$version.tar.xz" ] || curl -fL --retry 3 -o "$WORK/qemu-$version.tar.xz" \
      "https://download.qemu.org/qemu-$version.tar.xz"
  [ -d "$src" ] || tar xf "$WORK/qemu-$version.tar.xz" -C "$WORK"
  ( cd "$src" && patch -p1 --forward < "$ROOT/qemu-hvf-isv0.patch"  >/dev/null 2>&1 || true
                 patch -p1 --forward < "$ROOT/qemu-egl-macos.patch" >/dev/null 2>&1 || true )
  rm -rf "$src/build-gl" && mkdir "$src/build-gl" && cd "$src/build-gl"
  PKG_CONFIG_PATH="$GLPREFIX/lib/pkgconfig:$(pkg-config --variable pc_path pkg-config)" \
    "$src/configure" --prefix="$GLPREFIX/qemu-install" --target-list=aarch64-softmmu \
      --disable-werror --disable-docs --disable-tools --disable-guest-agent \
      --disable-gtk --disable-sdl --enable-vnc --disable-curses \
      --disable-capstone --disable-glusterfs --disable-libssh --disable-brlapi --disable-curl \
      --enable-opengl --enable-virglrenderer \
      --disable-modules --disable-gnutls --disable-libusb --disable-png --disable-zstd \
      --disable-vde --disable-nettle --disable-gcrypt >/dev/null
  make -j"$JOBS" >/dev/null
  note "built $src/build-gl/qemu-system-aarch64"
}

# --- 4. bundle: closure -> $QNX_ROOT/qemu/bin (+ lib), @loader_path ----------
QEMU_DIR="$QNX_ROOT/qemu"
QEMU_BIN="$QEMU_DIR/bin/qemu-system-aarch64"
QEMU_LIB="$QEMU_DIR/bin/lib"
QEMU_SRC="$WORK/qemu-$QEMU_VERSION/build-gl/qemu-system-aarch64"

bundle() {
  step bundle "self-contained QEMU + dylib closure"
  [ -x "$QEMU_SRC" ] || die "no built QEMU at $QEMU_SRC"
  command -v otool >/dev/null 2>&1 || die "otool required (Xcode CLT)"
  mkdir -p "$QEMU_DIR/bin"
  python3 - "$QEMU_SRC" "$QEMU_DIR/bin" <<'PY'
import subprocess, os, shutil, sys
qemu_src, outdir = sys.argv[1], sys.argv[2]
# Mesa's EGL is dlopen'd by libepoxy (not in otool -L), so seed it explicitly
mesa = subprocess.check_output(["brew","--prefix","mesa"]).decode().strip()
seeds = [f"{mesa}/lib/libEGL.1.dylib", f"{mesa}/lib/libGLESv1_CM.1.dylib", f"{mesa}/lib/libGLESv2.2.dylib"]

def deps(p):
    try: out = subprocess.check_output(["otool","-L",p], stderr=subprocess.DEVNULL).decode()
    except Exception: return []
    return [l.strip().split(" (")[0] for l in out.splitlines()[1:]
            if l.strip() and not l.strip().startswith(("/System/","/usr/lib/"))]

refs=set(); stack=list(seeds)+deps(qemu_src)
while stack:
    p=stack.pop()
    if p in refs: continue
    rp=os.path.realpath(p)
    if not os.path.exists(rp): continue
    refs.add(p); stack += deps(rp)

by_base={}
for r in sorted(refs): by_base.setdefault(os.path.basename(r), r)

libdir=f"{outdir}/lib"
shutil.rmtree(libdir, ignore_errors=True); os.makedirs(libdir)
shutil.copy2(qemu_src, f"{outdir}/qemu-system-aarch64"); os.chmod(f"{outdir}/qemu-system-aarch64",0o755)
for b,r in by_base.items():
    dst=f"{libdir}/{b}"; shutil.copy2(os.path.realpath(r), dst); os.chmod(dst,0o755)

ref = lambda d,in_lib: f"@loader_path/{os.path.basename(d)}" if in_lib else f"@loader_path/lib/{os.path.basename(d)}"
binp=f"{outdir}/qemu-system-aarch64"
for d in deps(qemu_src):
    subprocess.run(["install_name_tool","-change",d,ref(d,False),binp],stderr=subprocess.DEVNULL)
for b,r in by_base.items():
    lp=f"{libdir}/{b}"
    for d in deps(os.path.realpath(r)):
        subprocess.run(["install_name_tool","-change",d,ref(d,True),lp],stderr=subprocess.DEVNULL)
    subprocess.run(["install_name_tool","-id",f"@loader_path/{b}",lp],stderr=subprocess.DEVNULL)
# dlopen("libEGL.1.dylib") needs an rpath to the bundle lib
subprocess.run(["install_name_tool","-add_rpath","@loader_path/lib",binp],stderr=subprocess.DEVNULL)
subprocess.run(["install_name_tool","-add_rpath","@loader_path",f"{libdir}/libepoxy.0.dylib"],stderr=subprocess.DEVNULL)
subprocess.run(["install_name_tool","-add_rpath","@loader_path",f"{libdir}/libvirglrenderer.1.dylib"],stderr=subprocess.DEVNULL)
# ad-hoc re-sign; the QEMU binary keeps the hypervisor entitlement
ent="/tmp/qemu-hv.entitlements"
open(ent,"w").write('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict><key>com.apple.security.hypervisor</key><true/></dict></plist>\n')
for f in [binp] + [f"{libdir}/{b}" for b in by_base]:
    args=["codesign","--force","--sign","-"]
    if f==binp: args += ["--entitlements",ent]
    subprocess.run(args+[f],stderr=subprocess.DEVNULL)
print(f"bundled 1 binary + {len(by_base)} libs -> {outdir}")
PY
  note "installed $QEMU_BIN (+ lib/)"
}

# --- 5. publish the bundle + guest images to GHCR ---------------------------
publish() {
  command -v oras >/dev/null 2>&1 || die "oras is required (brew install oras)"
  command -v zstd >/dev/null 2>&1 || die "zstd is required (brew install zstd)"
  [ -x "$QEMU_BIN" ] || die "no $QEMU_BIN — run ./scripts/qemu.sh first"
  local stage; stage="$(mktemp -d)"
  cp -f "$QEMU_BIN" "$stage/qemu-system-aarch64"
  mkdir -p "$stage/lib"; cp -f "$QEMU_LIB"/*.dylib "$stage/lib/"
  cp -f "$WORK/ifs-jv-net.bin" "$stage/ifs-jv-net.bin"
  cp -f "$WORK/qemu-virt.bios" "$stage/qemu-virt.bios"
  note "compressing disk-qemu (16 GiB -> zstd, split into 1 GiB layers)"
  head -c 17179869184 "$WORK/disk-qemu" | zstd -T0 -6 --long=27 -o "$stage/disk-qemu.zst" -f
  ( cd "$stage" && split -b 1g -d -a 2 disk-qemu.zst disk-qemu.zst.part && rm -f disk-qemu.zst )
  ( cd "$stage" && { for f in qemu-system-aarch64 ifs-jv-net.bin qemu-virt.bios; do shasum -a 256 "$f"; done
                     for f in disk-qemu.zst.part*; do shasum -a 256 "$f"; done
                     for f in lib/*.dylib; do shasum -a 256 "$f"; done; } > manifest.sha256 )
  [ -n "${GHCR_TOKEN:-}" ] && printf '%s' "$GHCR_TOKEN" | \
    oras login ghcr.io -u "${GHCR_USER:-bitanath}" --password-stdin
  step publish "oras push $QEMU_REGISTRY:$QEMU_TAG"
  local libargs="" diskargs="" f
  for f in "$stage"/lib/*.dylib; do libargs="$libargs ${f#$stage/}:application/octet-stream"; done
  for f in "$stage"/disk-qemu.zst.part*; do diskargs="$diskargs ${f#$stage/}:application/octet-stream"; done
  ( cd "$stage" && oras push "$QEMU_REGISTRY:$QEMU_TAG" \
      --artifact-type application/vnd.qnx-tui.qemu.bundle \
      --annotation "org.opencontainers.image.title=qemu-system-aarch64" \
      --annotation "org.opencontainers.image.version=$QEMU_VERSION" \
      --annotation "dev.qnx-tui.patch=isv0+gl" \
      --annotation "dev.qnx-tui.platform=macos/arm64" \
      qemu-system-aarch64:application/octet-stream \
      ifs-jv-net.bin:application/octet-stream \
      qemu-virt.bios:application/octet-stream \
      manifest.sha256:text/plain \
      $diskargs $libargs )
  rm -rf "$stage"
  echo "publish: OK — $QEMU_REGISTRY:$QEMU_TAG"
}

if [ "$PUBLISH" = 1 ]; then publish; else build_epoxy; build_virgl; build_qemu; bundle; fi
