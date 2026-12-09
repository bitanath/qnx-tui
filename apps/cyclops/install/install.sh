#!/usr/bin/env bash
# install.sh — deploy cyclops to the running QNX desktop guest and bring up the
# virtual camera. Idempotent.
#
#   * cyclops binary + the virtual-camera MOV + the one desktop icon
#   * the QNX Sensor Framework (this guest image doesn't ship it): the sf/mm
#     APKs from repo.oss.qnx.com, plus sensor/resarb from the desktop SDP
#   * the sensor service pointed at the file_camera MOV
#
#   Assumes ./scripts/build.sh --app cyclops produced interface/build/bin/cyclops_aarch64le,
#   the guest desktop is up (scripts/desktop.sh), and python/vcam.mov exists
#   (build it: apps/cyclops/vcam.sh <clip>).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
SSH="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -p 2222 root@127.0.0.1"
SCP="scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -P 2222"

BIN="$ROOT/interface/build/bin/cyclops_aarch64le"
VCAM="${VCAM_MOV:-$ROOT/python/vcam.mov}"
HERE="$ROOT/apps/cyclops/install"
SDP="${QNX_DESKTOP:-$QNX_ROOT/sdp-desktop}/target/qnx/aarch64le"
CAMROLL=/data/share/sensor
FEED="$CAMROLL/vcam.mov"
APK_BASE="${SF_APK_BASE:-https://repo.oss.qnx.com/8.0.5/qnx-extra/aarch64}"
APK_VER=8.0.5-r0
SF_APKS="qnx-sf-base qnx-sf-base-utils qnx-sf-sensor qnx-sf-camapi qnx-sf-sfc-libyuv qnx-sf-camera-ipc-server \
qnx-mm-aoi qnx-mm-mmf-core qnx-mm-input-file qnx-mm-playback-mp4-container qnx-mm-output-screen \
qnx-mm-strm qnx-mm-omxil-support qnx-mm-openmaxil-core qnx-mm-playback-buffering \
qnx-mm-playback-streaming qnx-mm-codec-sw qnx-mm-encode-raw-container qnx-mm-encode-mp4-container"

[ -x "$BIN" ] || { echo "missing $BIN — run ./scripts/build.sh --app cyclops" >&2; exit 1; }
[ -f "$VCAM" ] || { echo "missing virtual-camera MOV $VCAM — build it: apps/cyclops/vcam.sh <clip> $VCAM" >&2; exit 1; }

say() { printf '== %s\n' "$*"; }

# ---------------------------------------------------------------------------
say "deploying cyclops binary + virtual camera"
$SSH "mkdir -p /data/qnxgui/icons /data/qnxgui/desktop_files '$CAMROLL'"
$SCP "$BIN" root@127.0.0.1:/data/qnxgui/cyclops
$SSH 'chmod +x /data/qnxgui/cyclops'
$SSH "chown 521:521 '$CAMROLL' 2>/dev/null; chmod 2775 '$CAMROLL' 2>/dev/null; true"
$SCP "$VCAM" root@127.0.0.1:"$FEED"
$SSH "chown 521:521 '$FEED' 2>/dev/null; true"

# ---------------------------------------------------------------------------
say "installing the one desktop icon"
$SCP "$HERE/desktop.conf" root@127.0.0.1:/data/qnxgui/desktop_files/desktop.conf
$SCP "$HERE/cyclops.desktop" root@127.0.0.1:/data/qnxgui/desktop_files/cyclops.desktop
[ -f "$HERE/cyclops_large.png" ] && $SCP "$HERE/cyclops_large.png" root@127.0.0.1:/data/qnxgui/icons/cyclops_large.png
$SSH 'cp /system/etc/desktop_files/terminal.desktop /data/qnxgui/desktop_files/ 2>/dev/null; cp /system/etc/desktop_files/gears.desktop /data/qnxgui/desktop_files/ 2>/dev/null; true'

# ---------------------------------------------------------------------------
# Sensor Framework: this guest image doesn't include it, so fetch the sf/mm
# APKs (public repo), extract the runtime libs, and deploy them with the
# sensor/resarb binaries from the desktop SDP.
say "ensuring the Sensor Framework is on the guest"
if ! $SSH 'test -x /data/qnxgui/bin/sensor' >/dev/null 2>&1; then
  stage="$QNX_ROOT/cache/sf-stage"
  mkdir -p "$stage"
  for p in $SF_APKS; do
    f="$stage/$p-$APK_VER.apk"
    [ -f "$f" ] || curl -fsSL -o "$f" "$APK_BASE/$p-$APK_VER.apk"
    d="$stage/$p"
    [ -d "$d" ] || { mkdir -p "$d"; tar xzf "$f" -C "$d"; }
  done
  tree="$stage/tree"
  rm -rf "$tree"; mkdir -p "$tree/bin" "$tree/usr/lib"
  for d in "$stage"/qnx-sf-* "$stage"/qnx-mm-*; do
    [ -d "$d/usr/lib" ] && cp -a "$d/usr/lib/." "$tree/usr/lib/" 2>/dev/null || true
  done
  # The APK's sensor binary (qnx-sf-base-utils) matches the APK libs; put it in bin/.
  [ -f "$tree/usr/bin/sensor" ] && cp "$tree/usr/bin/sensor" "$tree/bin/sensor"
  cp "$SDP/bin/resarb" "$tree/bin/resarb"
  # strip macOS AppleDouble junk before shipping (the AOI dir scan chokes on it)
  find "$tree" -name '._*' -delete 2>/dev/null || true
  tar czf "$stage/tree.tgz" -C "$tree" bin usr
  $SCP "$stage/tree.tgz" root@127.0.0.1:/tmp/sf.tgz >/dev/null
  $SSH 'mkdir -p /data/qnxgui && cd /data/qnxgui && tar xzf /tmp/sf.tgz && chmod +x /data/qnxgui/bin/sensor /data/qnxgui/bin/resarb'
  $SSH 'cd /data/qnxgui/usr/lib; for l in *.so.*; do ln -sf "$l" "${l%.so.*}.so" 2>/dev/null; done; true'
  # mmedia plugins live under usr/lib/dll/mmedia; make the AOI config point there
  $SSH 'mkdir -p /data/qnxgui/etc/aoi && printf "# AOI config for the file_camera video decode\ndir = \"/data/qnxgui/usr/lib/dll/mmedia\"\nglobalholds = 1\n" > /data/qnxgui/etc/aoi/libcamapi_video.conf && cp /data/qnxgui/etc/aoi/libcamapi_video.conf /data/qnxgui/etc/aoi/default.conf'
else
  echo "   already present"
fi
# The sensor picks its platform from the board name; without it, getPlatform() fails.
$SSH 'getconf MACHINE 2>/dev/null | grep -qv undefined || setconf machine qemu; true'

# ---------------------------------------------------------------------------
say "starting resarb + sensor with the virtual camera (after Screen)"
$SSH '
  export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
  export LD_PRELOAD=/proc/boot/libm.so.3
  export AOI_CONFIG=/data/qnxgui/etc/aoi
  pidin arg 2>/dev/null | grep -q "[r]esarb" || on -d /data/qnxgui/bin/resarb </dev/null >/data/qnxgui/resarb.log 2>&1
  slay -f sensor 2>/dev/null; sleep 1
  on -d /data/qnxgui/bin/sensor -U 521:521 -r /data/share/sensor -c /data/qnxgui/sensor_cyclops.conf </dev/null >/data/qnxgui/sensor.log 2>&1
  sleep 5
  if [ -e /dev/sensor/camera2 ]; then echo "   sensor: UP (file_camera /dev/sensor/camera2)"; else echo "   sensor: FAILED (see /data/qnxgui/sensor.log + slog2info)"; fi
'

# ---------------------------------------------------------------------------
say "relaunching the home screen from our desktop_files"
$SSH 'export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
      export LD_PRELOAD=/proc/boot/libm.so.3
      slay -f demolauncher 2>/dev/null; sleep 1
      on -d /data/qnxgui/bin/demolauncher -a /data/qnxgui/desktop_files </dev/null >/data/qnxgui/demolauncher.log 2>&1
      sleep 3
      pidin arg 2>/dev/null | grep -q "[d]emolauncher" && echo "   launcher: UP (Cyclops icon)" || echo "   launcher: FAILED"'

echo
echo "Done. Open vnc://localhost:5900 (password qnx), click the Cyclops icon, and"
echo "type an instruction (e.g. 'Alert me when you spot a bike'), then press Enter."
echo "Run directly:  /data/qnxgui/cyclops --unit 2"
