#!/usr/bin/env bash
# vcam.sh — build the uncompressed raw MOV that a QNX `file_camera` plays as a
# virtual camera. Generic: give it any source clip.
#
#   apps/cyclops/vcam.sh INPUT [OUTPUT] [DURATION] [WIDTH] [HEIGHT] [FPS]
#
# Defaults: OUTPUT=<repo>/python/vcam.mov  DURATION=20  WIDTH=640  HEIGHT=360  FPS=24
# The MOV is uncompressed (argb rawvideo) so the guest needs no video codec; deploy
# it to the file_camera's address and (re)start `sensor`.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
IN="${1:?usage: vcam.sh INPUT [OUTPUT] [DURATION] [WIDTH] [HEIGHT] [FPS]}"
OUT="${2:-$ROOT/python/vcam.mov}"
DUR="${3:-20}"
W="${4:-640}"
H="${5:-360}"
FPS="${6:-24}"

command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg not found" >&2; exit 1; }
[ -f "$IN" ] || { echo "input not found: $IN" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"
ffmpeg -hide_banner -loglevel error -y \
  -i "$IN" -t "$DUR" -vf "scale=${W}:${H}" -r "$FPS" \
  -pix_fmt argb -c:v rawvideo -f mov "$OUT"

printf 'wrote %s (%sx%s @ %sfps, %ss, %s)\n' \
  "$OUT" "$W" "$H" "$FPS" "$DUR" "$(du -h "$OUT" | cut -f1)"
