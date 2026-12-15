#!/bin/bash
#
# desktop.sh / run-hvf-gl.sh — ONE command to ~~rule them all~~ bring up the full QNX Everywhere
# desktop on macOS: QEMU + HVF (native CPU) + virtio-gpu-gl (real GL compositor) -> we patched it all in mfer
#
#   bash tests/desktop.sh          (repo)     or
#   bash ~/.qnx/qnx-env/desktop-build/run-hvf-gl.sh
#   open vnc://localhost:5900        (password: qnx)
#
# Self-contained: it pulls the bundled GL QEMU + guest images from GHCR on first run (10+ GB), then boots. Safe to re-run (idempotent).
#
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
WORK="$QNX_ROOT/guest/output"
QEMU_DIR="$QNX_ROOT/qemu"
QEMU="$QEMU_DIR/bin/qemu-system-aarch64"
QEMU_LIB="$QEMU_DIR/bin/lib"
KEY="$QNX_ROOT/key/qemu-key"
KEY_DIR="$QNX_ROOT/key"
KEY_TFTP="$KEY_DIR/tftp"

REGISTRY="${QEMU_REGISTRY:-ghcr.io/bitanath/qemu-system-aarch64}"
TAG="${QEMU_TAG:-8.2.2-isv0}"

SERIAL=/tmp/qnx-serial.log
PIDFILE=/tmp/qnx-qemu.pid
VNCPASS="${VNCPASS:-qnx}"

SSH="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -i $KEY -p 2222 root@127.0.0.1"
SCP="scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -P 2222"

guest() { $SSH "$@"; }
say()   { printf '\033[1;31m==>\033[0m %s\n' "$*"; }
die()   { echo "error: $*" >&2; exit 1; }

# Install only xman on an already-running guest. Do not restart QEMU, Screen,
# terminals, camera services, or replace Cyclops and its artifacts.
if [ "${1:-}" = --install-xman ]; then
  [ "$#" -eq 1 ] || die "usage: $0 --install-xman"
  src="$SCRIPT_DIR/../interface/build/bin/xman_aarch64le"
  [ -s "$src" ] || die "build xman first: ./scripts/build.sh --app xman"
  [ -s "$KEY" ] || die "guest SSH key missing; initialize the desktop first"
  guest 'test -d /data/qnxgui/bin && command -v openssl >/dev/null' \
    || die "running guest with openssl required; no desktop was started or stopped"
  digest="$(shasum -a 256 "$src" | awk '{print $1}')"
  staged="/data/qnxgui/bin/xman.next-$$"
  backup="/data/qnxgui/bin/xman.previous-$(date +%Y%m%d-%H%M%S)-$$"
  trap 'guest "rm -f $staged" >/dev/null 2>&1 || true' EXIT
  say "Staging xman only (Cyclops and desktop remain untouched)"
  $SCP "$src" "root@127.0.0.1:$staged" || die "xman upload failed"
  guest "set -e
    actual=\$(openssl dgst -sha256 '$staged' | awk '{print \$NF}')
    test \"\$actual\" = '$digest'
    chmod 755 '$staged'
    LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/proc/boot:/system/lib:/system/lib/dll '$staged' --help >/dev/null
    if [ -f /data/qnxgui/bin/xman ]; then ln /data/qnxgui/bin/xman '$backup'; fi
    mv -f '$staged' /data/qnxgui/bin/xman
    sync" || die "verification/atomic installation failed; existing xman was not deliberately removed"
  trap - EXIT
  say "Installed xman; previous executable retained at $backup if one existed"
  exit 0
fi
if [ "$#" -ne 0 ]; then
  die "usage: $0 [--install-xman]"
fi

# Generate the guest SSH keypair on first run and publish the public key so a fresh clone authenticates without shipping a private key.
ensure_sshkey() {
  mkdir -p "$KEY_DIR" "$KEY_TFTP"
  if [ ! -s "$KEY" ] || [ ! -s "$KEY.pub" ]; then
    say "Generating guest SSH key -> $KEY"
    rm -f "$KEY" "$KEY.pub"
    ssh-keygen -q -t ed25519 -N '' -C "qnx-tui" -f "$KEY"
  fi
  cp -f "$KEY.pub" "$KEY_TFTP/qemu-key.pub"
}

ensure_artifact() {
  if [ -x "$QEMU" ] && [ -d "$QEMU_LIB" ] \
     && [ -f "$WORK/disk-qemu" ] && [ -f "$WORK/ifs-jv-net.bin" ] && [ -f "$WORK/qemu-virt.bios" ]; then
    return 0
  fi
  command -v python3 >/dev/null 2>&1 || die "python3 is required to download the bundle"
  say "Pulling $REGISTRY:$TAG  (multi-GB, first run only)"
  local stage="$QNX_ROOT/cache/qemu-bundle"
  mkdir -p "$stage"
  [ -f "$SCRIPT_DIR/../scripts/pull-qemu-bundle.py" ] || die "missing $SCRIPT_DIR/../scripts/pull-qemu-bundle.py"
  python3 "$SCRIPT_DIR/../scripts/pull-qemu-bundle.py" "$REGISTRY:$TAG" "$stage" || {
    die "resumable bundle pull failed; partial verified ranges are retained at $stage — rerun to resume"
  }
  ( cd "$stage" && shasum -a 256 -c manifest.sha256 ) || die "checksum failed"
  mkdir -p "$QEMU_DIR/bin"
  install -m 0755 "$stage/qemu-system-aarch64" "$QEMU"
  rm -rf "$QEMU_LIB"; mkdir -p "$QEMU_LIB"; cp -f "$stage"/lib/*.dylib "$QEMU_LIB"/
  mkdir -p "$WORK"
  install -m 0644 "$stage/ifs-jv-net.bin" "$WORK/ifs-jv-net.bin"
  install -m 0644 "$stage/qemu-virt.bios" "$WORK/qemu-virt.bios"
  if [ ! -f "$WORK/disk-qemu" ]; then
    command -v zstd >/dev/null 2>&1 || die "zstd is required to expand the guest disk (brew install zstd)"
    say "Expanding disk-qemu (~16 GiB)"
    # the disk ships as disk-qemu.zst.partNN chunks (GHCR drops one huge blob)
    cat "$stage"/disk-qemu.zst.part* > "$stage/disk-qemu.zst"
    zstd -d -f "$stage/disk-qemu.zst" -o "$WORK/disk-qemu"
  fi
  rm -rf "$stage"
}

# ---------------------------------------------------------------------------
say "Ensuring GL QEMU + guest images"
ensure_artifact

say "Ensuring guest SSH key"
ensure_sshkey

say "Stopping any previous instance"
pkill -f qemu-system-aarch64 2>/dev/null || true
sleep 1

# ---------------------------------------------------------------------------
say "Booting QEMU  (-M virt + HVF + virtio-gpu-gl)"
cd "$WORK" || die "missing $WORK"
DYLD_LIBRARY_PATH="$QEMU_LIB" "$QEMU" \
  -M virt,gic-version=3 -accel hvf -cpu host -smp 8 -m 10240 \
  -bios qemu-virt.bios \
  -device loader,file=ifs-jv-net.bin,addr=0x40200000,force-raw=true \
  -drive file=disk-qemu,if=none,id=drv0,format=raw -device virtio-blk-device,drive=drv0 \
  -device virtio-gpu-gl-device \
  -netdev user,id=net0,hostfwd=tcp::2222-:22,hostfwd=tcp::5900-:5900,tftp="$KEY_TFTP" \
  -device virtio-net-device,netdev=net0 \
  -display egl-headless,gl=es \
  -serial file:"$SERIAL" -daemonize -pidfile "$PIDFILE"

# ---------------------------------------------------------------------------
say "Waiting for guest (ssh)"
for i in $(seq 1 60); do
  if guest "echo UP" >/dev/null 2>&1; then say "    guest up after $((i*2))s"; break; fi
  sleep 2
done
guest "echo UP" >/dev/null 2>&1 || die "guest did not accept our key — rebuild the guest image with sshkey-inject-guest.patch (see $SERIAL)"

# ---------------------------------------------------------------------------
say "Starting guest graphics stack (drm-virtio + Screen/gles2blt + io-hid)"
guest '
export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
export LD_PRELOAD=/proc/boot/libm.so.3
slay -f demolauncher 2>/dev/null; slay -f fullscreen-winmgr 2>/dev/null
slay -f screen 2>/dev/null; slay -f drm-virtio 2>/dev/null; slay -f io-hid 2>/dev/null
sleep 2
on -d /data/qnxgui/bin/drm-virtio -o virtio.device=0x200@0xa003c00:78 </dev/null >/data/qnxgui/drm.log 2>&1
sleep 2
on -d /data/qnxgui/sbin/io-hid -d usb </dev/null >/data/qnxgui/io-hid.log 2>&1
sleep 2
on -d /data/qnxgui/bin/screen -c /data/qnxgui/graphics-virtio-virgl.conf </dev/null >/data/qnxgui/screen.log 2>&1
sleep 5
pidin arg 2>/dev/null | grep "bin/screen" | grep -v grep >/dev/null && echo "    screen: UP" || echo "    screen: FAILED"
'

# ---------------------------------------------------------------------------
say "Ensuring guest apps are installed (gears/maze/teapot/vk)"
SDPBIN="$QNX_ROOT/sdp-desktop/target/qnx/aarch64le/usr/bin"
APPS="gles3-gears gles2-gears gles2-maze gles2-teapot vk-gears vk-maze vk-teapot"
for b in $APPS; do
  [ -f "$SDPBIN/$b" ] && $SCP "$SDPBIN/$b" root@127.0.0.1:/data/qnxgui/"$b" >/dev/null 2>&1
done

# Copy the app binaries into the guest's bin folder (/data/qnxgui/bin — the big /data
# partition; /system is only 77 MB), and put that folder on the Terminal's PATH so they
# run straight from the Terminal icon:  xman FILE        cyclops --unit 2
say "Copying xman + cyclops into the guest bin folder (/data/qnxgui/bin)"
guest 'rm -f /system/bin/xman /system/bin/cyclops /data/qnxgui/xman /data/qnxgui/cyclops; mkdir -p /data/qnxgui/bin'
for app in xman cyclops; do
  src="$SCRIPT_DIR/../interface/build/bin/${app}_aarch64le"
  if [ -f "$src" ]; then
    $SCP "$src" root@127.0.0.1:/data/qnxgui/bin/"$app" >/dev/null 2>&1 \
      && guest "chmod +x /data/qnxgui/bin/$app" && echo "    $app: installed"
  else
    echo "    $app: not built (run ./scripts/build.sh --app $app)"
  fi
done
# Keep the guest's root examples directory in sync with the repo. Replacing
# the directory (rather than just copying over it) removes retired sample files.
EXAMPLES_DIR="$SCRIPT_DIR/../apps/examples/download"
EXAMPLES_ARCHIVE="$QNX_ROOT/cache/examples-$$.tar.gz"
[ -d "$EXAMPLES_DIR" ] || die "missing examples directory: $EXAMPLES_DIR"
mkdir -p "$QNX_ROOT/cache"
say "Syncing apps/examples/download into /data/home/root/examples"
COPYFILE_DISABLE=1 tar -czf "$EXAMPLES_ARCHIVE" --exclude=.DS_Store --exclude='._*' -C "$EXAMPLES_DIR" . \
  || die "could not archive $EXAMPLES_DIR"
guest 'rm -rf /data/home/root/examples.next && mkdir -p /data/home/root/examples.next' \
  || die "could not prepare the guest examples staging directory"
guest 'tar xzf - -C /data/home/root/examples.next' < "$EXAMPLES_ARCHIVE" \
  || die "could not stream and extract examples on the guest"
guest "rm -rf /data/home/root/examples.old && \
  if [ -d /data/home/root/examples ]; then mv /data/home/root/examples /data/home/root/examples.old; fi && \
  mv /data/home/root/examples.next /data/home/root/examples && \
  rm -rf /data/home/root/examples.old" \
  || die "could not sync examples in the guest"
rm -f "$EXAMPLES_ARCHIVE"
# The Terminal icon runs `st /etc/st_boot.sh`; add our bin folder to the shell's PATH.
guest 'grep -q "/data/qnxgui/bin" /etc/st_boot.sh || sed -i "s#^export PATH=#export PATH=/data/qnxgui/bin:#" /etc/st_boot.sh; true'

# patched fullscreen-winmgr: Ctrl+Q / Ctrl+Shift+Del closes the focused window
WMGR="$QNX_ROOT/desktop-build/winmgr-patch/fullscreen-winmgr.patched"
if [ -f "$WMGR" ]; then
  guest 'mkdir -p /data/qnxgui/bin' >/dev/null 2>&1
  $SCP "$WMGR" root@127.0.0.1:/data/qnxgui/bin/fullscreen-winmgr >/dev/null 2>&1
fi

# ---------------------------------------------------------------------------
say "Ensuring terminal (st) support: libs + fonts + fontconfig + terminfo"
APPSROOT="$QNX_ROOT/desktop-build/apps-root/aarch64le/usr/lib"
APPSRC="$QNX_ROOT/desktop-build/apps-src"
FONTSRC="$QNX_ROOT/sdp-desktop/target/qnx/usr/share/fonts"

guest_put() { # LOCALSRC REMOTEDST — copy only if absent on the guest
  [ -f "$1" ] || return 0
  guest "test -s '$2'" 2>/dev/null && return 0
  $SCP "$1" "root@127.0.0.1:$2" >/dev/null 2>&1 || true
}

guest 'mkdir -p /data/qnxgui/fonts /data/qnxgui/terminfo /etc/fonts'
for lib in libcairo.so.2 libpixman-1.so.0 libfreetype.so.6 libfontconfig.so.1 libiconv.so.2; do
  guest_put "$APPSROOT/$lib" "/data/qnxgui/$lib"
done
guest_put "$FONTSRC/DejaVuSansMono.ttf"            /data/qnxgui/fonts/DejaVuSansMono.ttf
guest_put "$FONTSRC/DejaVuSansMono-Bold.ttf"       /data/qnxgui/fonts/DejaVuSansMono-Bold.ttf
guest_put "$FONTSRC/NotoSansMonoCJKkr-Regular.otf" /data/qnxgui/fonts/NotoSansMonoCJKkr-Regular.otf
guest 'cat > /data/qnxgui/fonts/fonts.conf <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>/data/qnxgui/fonts</dir>
  <cachedir>/data/qnxgui/fonts-cache</cachedir>
</fontconfig>
EOF
cp /data/qnxgui/fonts/fonts.conf /etc/fonts/fonts.conf'

# st: prefer the repo build (scripts/build.sh -> interface/build/bin/st_aarch64le),
# fall back to the prebuilt desktop tree.
ST_BIN="$SCRIPT_DIR/../interface/build/bin/st_aarch64le"
[ -x "$ST_BIN" ] || ST_BIN="$APPSRC/simple-terminal/st"
if [ -x "$ST_BIN" ]; then
  $SCP "$ST_BIN" root@127.0.0.1:/data/qnxgui/st >/dev/null 2>&1
  echo "    st: installed ($ST_BIN)"
fi
if ! guest 'test -s /data/qnxgui/terminfo/s/st-256color'; then
  guest_put "$SDPBIN/tic" /data/qnxgui/tic
  ST_INFO="$SCRIPT_DIR/../libraries/simple-terminal/st.info"
  [ -f "$ST_INFO" ] || ST_INFO="$APPSRC/simple-terminal/st.info"
  $SCP "$ST_INFO" root@127.0.0.1:/data/qnxgui/st.info >/dev/null 2>&1
  guest '
    export LD_LIBRARY_PATH=/proc/boot:/system/lib:/system/lib/dll
    chmod +x /data/qnxgui/tic
    rm -rf /data/qnxgui/terminfo && mkdir -p /data/qnxgui/terminfo
    /data/qnxgui/tic -o /data/qnxgui/terminfo /data/qnxgui/st.info 2>/dev/null
    test -s /data/qnxgui/terminfo/s/st-256color && echo "    terminfo: installed" || echo "    terminfo: FAILED"
  '
fi

# make the "Cube" icon launch something that exists (GTK4 demo isn't built)
guest 'test -x /data/qnxgui/gtk4-demo || sed -i "s#/data/qnxgui/gtk4-demo#/data/qnxgui/vk-gears#" /system/etc/desktop_files/cube.desktop 2>/dev/null; true'

# ---------------------------------------------------------------------------
say "Starting window manager (fullscreen-winmgr)"
guest '
export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
export LD_PRELOAD=/proc/boot/libm.so.3
export FONTCONFIG_FILE=/data/qnxgui/fonts/fonts.conf
export TERMINFO=/data/qnxgui/terminfo
export TERM=st-256color
# Control is the taskbar modifier: macOS Screen Sharing sends Option as an
# unrecognised modifier, but Control arrives correctly.
export WINMGR_KEYMOD=ctrl
export WINMGR_HOTKEY=tab
# -d makes Delete actually slay the selected window (without it the winmgr only
# asks the app to close, which the sample apps ignore)
on -d /data/qnxgui/bin/fullscreen-winmgr -s demolauncher,st,gtk,cyclops -d </dev/null >/data/qnxgui/winmgr.log 2>&1
sleep 2
'

# ---------------------------------------------------------------------------
# Deploy the Cyclops desktop entry + icon, start the virtual-camera sensor stack, and start
# the launcher. install.sh is idempotent (it won't re-push the binary/MOV when unchanged), so
# the Cyclops icon in the QNX Sample Applications row is present and live on every boot.
say "Deploying the Cyclops desktop + sensor stack, then starting the launcher"
QNX_ROOT="$QNX_ROOT" bash "$SCRIPT_DIR/../apps/cyclops/install/install.sh"

# ---------------------------------------------------------------------------
say "Starting VNC server (input-capable: mouse + keyboard -> Screen)"
say "    VNC password: $VNCPASS"
guest '
export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
export LD_PRELOAD=/proc/boot/libm.so.3
slay -f vncserv 2>/dev/null; sleep 1
/data/qnxgui/bin/vncserv -password='"$VNCPASS"'
on -d /data/qnxgui/bin/vncserv -display=1 -auth </dev/null >/data/qnxgui/vncserv.log 2>&1
sleep 2
pidin arg 2>/dev/null | grep -q "[v]ncserv" && echo "    vncserv: UP (auth required)" || echo "    vncserv: FAILED"
'

# ---------------------------------------------------------------------------
say "Ready — QNX Everywhere desktop is running (HVF, native speed)"
echo
echo "    View / interact:   open vnc://localhost:5900   (password: $VNCPASS)"
echo "    Guest shell (ssh): ssh -i $KEY -p 2222 root@127.0.0.1"
echo "    Window mgmt:       Ctrl+Tab = switch,  Ctrl+Q / Ctrl+Shift+Del = close"
echo "    Serial log:        $SERIAL"
echo
