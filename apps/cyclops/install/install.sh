#!/usr/bin/env bash
# TODO: - install.sh — deploy cyclops to the running QNX desktop guest and put its video icon on the home screen, but just run desktop.sh first
#
#   ./apps/cyclops/install/install.sh => Assumes: ./scripts/build.sh --app cyclops has produced
#   interface/build/bin/cyclops_aarch64le, and the guest desktop is up (scripts/desktop.sh).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"
KEY="${QNX_KEY:-$QNX_ROOT/key/qemu-key}"
SSH="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -p 2222 root@127.0.0.1"
SCP="scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $KEY -P 2222"

BIN="$ROOT/interface/build/bin/cyclops_aarch64le"
VCAM="${VCAM_MOV:-$ROOT/python/vcam_cars.mov}"
HERE="$ROOT/apps/cyclops/install"

[ -x "$BIN" ] || { echo "missing $BIN — run ./scripts/build.sh --app cyclops" >&2; exit 1; }
[ -f "$VCAM" ] || { echo "missing virtual-camera MOV $VCAM — see install/sensor_qemu_cyclops.conf" >&2; exit 1; }

say() { printf '== %s\n' "$*"; }

say "deploying cyclops binary + virtual camera"
$SSH 'mkdir -p /data/qnxgui/icons /data/qnxgui/vcam /data/qnxgui/desktop_files'
$SCP "$BIN" root@127.0.0.1:/data/qnxgui/cyclops
$SCP "$VCAM" root@127.0.0.1:/data/qnxgui/vcam/cyclops.mov
$SSH 'chmod +x /data/qnxgui/cyclops'

say "installing desktop icon + launcher entries"
$SCP "$HERE/desktop.conf" root@127.0.0.1:/data/qnxgui/desktop_files/desktop.conf
$SCP "$HERE/cyclops.desktop" root@127.0.0.1:/data/qnxgui/desktop_files/cyclops.desktop
$SCP "$HERE/terminal.desktop" root@127.0.0.1:/data/qnxgui/desktop_files/terminal.desktop 2>/dev/null || \
  $SSH 'cp /system/etc/desktop_files/terminal.desktop /data/qnxgui/desktop_files/' 2>/dev/null || true
$SCP "$HERE/gears.desktop" root@127.0.0.1:/data/qnxgui/desktop_files/gears.desktop 2>/dev/null || \
  $SSH 'cp /system/etc/desktop_files/gears.desktop /data/qnxgui/desktop_files/' 2>/dev/null || true
[ -f "$HERE/cyclops_large.png" ] && $SCP "$HERE/cyclops_large.png" root@127.0.0.1:/data/qnxgui/icons/cyclops_large.png

say "installing the virtual-camera sensor config (needs the sensor service)"
$SCP "$HERE/sensor_qemu_cyclops.conf" root@127.0.0.1:/data/qnxgui/sensor_cyclops.conf
cat <<'NOTE'
   The QNX sensor service must load sensor_qemu_cyclops.conf so unit 2 is the
   file_camera. The exact startup path is platform-specific; on the desktop guest:
       /data/qnxgui/bin/sensor -c /data/qnxgui/sensor_cyclops.conf
   (or replace the active sensor conf and restart `sensor`). Verify with:
       /data/qnxgui/bin/sensor  then  camera_get_supported_cameras(), or just
       launch cyclops and check slog2info.
NOTE

say "relaunching the home screen (demolauncher) from our desktop_files dir"
$SSH 'export LD_LIBRARY_PATH=/data/qnxgui:/data/qnxgui/usr/lib:/data/qnxgui/lib:/data/qnxgui/lib/dll:/proc/boot:/system/lib:/system/lib/dll
      export LD_PRELOAD=/proc/boot/libm.so.3
      slay -f demolauncher 2>/dev/null; sleep 1
      on -d /data/qnxgui/bin/demolauncher -a /data/qnxgui/desktop_files </dev/null >/data/qnxgui/demolauncher.log 2>&1
      sleep 3
      pidin arg 2>/dev/null | grep -q "[d]emolauncher" && echo "   launcher: UP (Cyclops icon added)" || echo "   launcher: FAILED"'

echo
echo "Done. Open vnc://localhost:5900 (password qnx) and click the Cyclops video icon."
echo "Run cyclops directly:  /data/qnxgui/cyclops --unit 2 --query car"
