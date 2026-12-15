#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/tests/lib.sh"

usage() { printf 'usage: %s [LFM|GLiDE2B|QWEN|FALCON]\n' "$0" >&2; exit 2; }

WANT="${1:-}"
[ $# -le 1 ] || usage
if [ -n "$WANT" ]; then
  case "$(printf '%s' "$WANT" | tr '[:lower:]' '[:upper:]')" in
    LFM) WANT="LFM" ;;
    GLIDE2B) WANT="GLiDE2B" ;;
    QWEN) WANT="QWEN" ;;
    FALCON) WANT="FALCON" ;;
    *) printf 'error: takes LFM, GLiDE2B, QWEN or FALCON (got %s)\n' "$WANT" >&2; usage ;;
  esac
fi

command -v curl >/dev/null || { echo "error: curl is required" >&2; exit 1; }

download() { # download <name> <file> <bytes> <url> all the models in my HF (justacoderwhocodes)
  local name="$1" file="$2" want="$3" url="$4" path="$ROOT/$file"
  step "$name — $file"
  if [ -f "$path" ]; then
    local have
    have=$(stat -f %z "$path" 2>/dev/null || stat -c %s "$path")
    if [ "$have" = "$want" ]; then
      note "already downloaded"
      return 0
    fi
    note "resuming ($have / $want bytes)"
  fi
  note "$url"
  curl -fL --retry 3 --retry-delay 2 -C - --progress-bar -o "$path" "$url"
  local have
  have=$(stat -f %z "$path" 2>/dev/null || stat -c %s "$path")
  [ "$have" = "$want" ] || { echo "error: $file is $have bytes, expected $want — re-run to resume" >&2; exit 1; }
  note ok
}

found=0
for entry in "${MODELS[@]}"; do
  IFS='|' read -r name file bytes url <<<"$entry"
  if [ -z "$WANT" ] || [ "$WANT" = "$name" ]; then
    download "$name" "$file" "$bytes" "$url"
    found=1
  fi
done
[ "$found" = 1 ] || usage
