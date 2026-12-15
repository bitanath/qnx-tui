#!/usr/bin/env bash
# install.sh — deploy cyclops to the running QNX desktop guest and bring up the virtual
# camera. Idempotent and cheap on repeat runs (unchanged binary/MOV are not re-pushed), so
# tests/desktop.sh calls it on every boot to get the Cyclops icon + a live camera feed.
#
#   * cyclops binary + the virtual-camera MOV + the desktop icon + the QNX Sensor Framework->the sf/mm APKs from repo.oss.qnx.com, plus sensor/resarb from the desktop SDP
#
#   Assumes ./scripts/build.sh --app cyclops produced interface/build/bin/cyclops_aarch64le for this board + a virtual-camera MOV (default python/vcam_bike.mov)

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
SSH="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -p 2222 root@127.0.0.1"
SCP="scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -P 2222"

BIN="$ROOT/interface/build/bin/cyclops_aarch64le"
NOSLOG="$ROOT/interface/build/bin/libnoslog_aarch64le.so"
VCAM="${VCAM_MOV:-$ROOT/python/vcam_bike.mov}"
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

say() { printf '== %s\n' "$*"; }

# put_if_changed SRC DST — copy only when the guest's copy differs (POSIX cksum:
# catches same-size rebuilds), so the 2.5 GB cyclops binary and the 44 MB MOV
# aren't re-pushed on every boot.
put_if_changed() {
  local src="$1" dst="$2" want have
  if [ ! -f "$src" ]; then echo "   skip $dst (local missing: $src)"; return 0; fi
  want=$(cksum "$src" | awk '{print $1"-"$2}')
  have=$($SSH "cksum '$dst' 2>/dev/null || echo 0" | awk '{print $1"-"$2}')
  if [ -n "$want" ] && [ "$want" = "$have" ]; then echo "   $dst up to date"; return 0; fi
  $SCP "$src" "root@127.0.0.1:$dst" >/dev/null && echo "   $dst deployed"
}

say "deploying cyclops binary + virtual camera"
$SSH "mkdir -p /data/qnxgui/icons /data/qnxgui/desktop_files /data/qnxgui/bin '$CAMROLL'"
put_if_changed "$BIN" /data/qnxgui/bin/cyclops
$SSH 'chmod +x /data/qnxgui/bin/cyclops 2>/dev/null; true'
$SSH "chown 521:521 '$CAMROLL' 2>/dev/null; chmod 2775 '$CAMROLL' 2>/dev/null; true"
put_if_changed "$VCAM" "$FEED"
$SSH "chown 521:521 '$FEED' 2>/dev/null; true"
# libnoslog: interposes the sensor's slog2 writes (see apps/cyclops/install/noslog.c)
# so its per-frame INFO/DEBUG spam no longer buries the cyclops NOTICE alerts.
put_if_changed "$NOSLOG" /data/qnxgui/libnoslog.so

# HACK big hack to make this shiiii run
# Guest image doesn't include sensors, so fetch the sf/mm APKs (public repo), extract the runtime libs, and deploy them with the sensor/resarb binaries from the desktop SDP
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
  # FIXME The APK's sensor binary (qnx-sf-base-utils) matches the APK libs so we put it in bin/
  [ -f "$tree/usr/bin/sensor" ] && cp "$tree/usr/bin/sensor" "$tree/bin/sensor"
  cp "$SDP/bin/resarb" "$tree/bin/resarb"
  # TODO strip macOS AppleDouble junk before shipping (the AOI dir scan chokes on it)
  find "$tree" -name '._*' -delete 2>/dev/null || true
  tar czf "$stage/tree.tgz" -C "$tree" bin usr
  $SCP "$stage/tree.tgz" root@127.0.0.1:/tmp/sf.tgz >/dev/null
  $SSH 'mkdir -p /data/qnxgui && cd /data/qnxgui && tar xzf /tmp/sf.tgz && chmod +x /data/qnxgui/bin/sensor /data/qnxgui/bin/resarb'
  $SSH 'cd /data/qnxgui/usr/lib; for l in *.so.*; do ln -sf "$l" "${l%.so.*}.so" 2>/dev/null; done; true'
  # TODO mmedia plugins live under usr/lib/dll/mmedia make the AOI config point there
  $SSH 'mkdir -p /data/qnxgui/etc/aoi && printf "# AOI config for the file_camera video decode\ndir = \"/data/qnxgui/usr/lib/dll/mmedia\"\nglobalholds = 1\n" > /data/qnxgui/etc/aoi/libcamapi_video.conf && cp /data/qnxgui/etc/aoi/libcamapi_video.conf /data/qnxgui/etc/aoi/default.conf'
else
  echo "   already present"
fi

# FIXME The sensor picks platform from the board name without which getPlatform() fails.
$SSH 'getconf MACHINE 2>/dev/null | grep -qv undefined || setconf machine qemu; true'

say "installing the stock desktop + the Cyclops icon (QNX Sample Applications row)"
# Reuse the guest's stock desktop.conf (the real QNX Everywhere layout) instead of shipping
# our own, so the QNX Sample Applications row (gears/cube/maze) stays intact, then append the
# Cyclops launcher right after Maze. The stock desktop.conf is re-copied each run, so the
# append below never duplicates. demolauncher only reads the .desktop files in the -a
# directory it's given (/data/qnxgui/desktop_files), so copy the stock ones it references.
$SSH 'cp /system/etc/desktop_files/desktop.conf /data/qnxgui/desktop_files/desktop.conf
      cp /system/etc/desktop_files/*.desktop /data/qnxgui/desktop_files/ 2>/dev/null; true'
$SCP "$HERE/cyclops.desktop" root@127.0.0.1:/data/qnxgui/desktop_files/cyclops.desktop
$SSH 'cat >> /data/qnxgui/desktop_files/desktop.conf' <<'EOF'

[Launcher]
DesktopFileName=cyclops.desktop
BackgroundIcon=/system/share/icons/grey_large.png
DisplayName=false
Row=2
Order=7
EOF
[ -f "$HERE/cyclops_icon.png" ] && $SCP "$HERE/cyclops_icon.png" root@127.0.0.1:/data/qnxgui/icons/cyclops_icon.png

say "starting the virtual-camera sensor stack (file_camera -> /dev/sensor/camera2)"
# The `sensor` service serves the file_camera (vcam.mov) as /dev/sensor/camera2. Start it
# with the conf under /data/qnxgui/sensor_cyclops.conf (repo file: sensor_qemu_cyclops.conf).
$SCP "$HERE/sensor_qemu_cyclops.conf" root@127.0.0.1:/data/qnxgui/sensor_cyclops.conf
$SSH '
  export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
  export LD_PRELOAD=/proc/boot/libm.so.3
  if [ -s /data/qnxgui/libnoslog.so ]; then export LD_PRELOAD=/proc/boot/libm.so.3:/data/qnxgui/libnoslog.so; fi
  export AOI_CONFIG=/data/qnxgui/etc/aoi
  pidin arg 2>/dev/null | grep -q "[r]esarb" || on -d /data/qnxgui/bin/resarb </dev/null >/data/qnxgui/resarb.log 2>&1
  slay -f sensor 2>/dev/null; sleep 1
  on -d /data/qnxgui/bin/sensor -U 521:521 -r /data/share/sensor -c /data/qnxgui/sensor_cyclops.conf </dev/null >/data/qnxgui/sensor.log 2>&1
  sleep 5
  if [ -e /dev/sensor/camera2 ]; then echo "   sensor: UP (file_camera /dev/sensor/camera2)"; else echo "   sensor: FAILED (see /data/qnxgui/sensor.log)"; fi
'

say "restarting the launcher from the Cyclops desktop"
# The desktop/terminal env must be set here: st loads its fonts at startup, so it inherits
# FONTCONFIG_FILE from the launcher, and the Terminal would otherwise fall back to a
# proportional font (fontconfig only sees the monospace fonts under /data/qnxgui/fonts).
$SSH 'export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
      export LD_PRELOAD=/proc/boot/libm.so.3
      export FONTCONFIG_FILE=/data/qnxgui/fonts/fonts.conf
      export TERMINFO=/data/qnxgui/terminfo
      export TERM=st-256color
      slay -f demolauncher 2>/dev/null; sleep 1
      on -d /data/qnxgui/bin/demolauncher -a /data/qnxgui/desktop_files </dev/null >/data/qnxgui/demolauncher.log 2>&1
      sleep 3
      pidin arg 2>/dev/null | grep -q "[d]emolauncher" && echo "   launcher: UP (Cyclops icon)" || echo "   launcher: FAILED"'

echo
echo "Done. Open vnc://localhost:5900 (password qnx), click the Cyclops icon, and"
echo "type an instruction (e.g. 'Alert me when you spot a bike'), then press Enter."
echo "Run directly:  /data/qnxgui/bin/cyclops --unit 2"
