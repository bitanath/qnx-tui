#!/usr/bin/env bash
# qnx-tui models — fetch the GGUFs the port supports. Exactly two, nothing else.
#
#   ./scripts/download.sh            # both
#   ./scripts/download.sh LFM        # LFM3-1.7B (smaller, faster: the build default)
#   ./scripts/download.sh Qwen       # Qwen3.5-4B
#
# Files land in the repo root, where scripts/build.sh and run.sh expect them. Downloads are
# resumable (curl -C -) and verified against the expected size, so re-running is cheap.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# name | file | bytes | url
MODELS=(
  "LFM|LFM3-1.7B-Q5_K_M.gguf|1258663200|https://huggingface.co/LiquidAI/LFM3-1.7B-GGUF/resolve/main/LFM3-1.7B-Q5_K_M.gguf"
  "Qwen|Qwen3.5-4B-Q5_K_M.gguf|3143656608|https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q5_K_M.gguf"
)

usage() { printf 'usage: %s [LFM|Qwen]\n' "$0" >&2; exit 2; }

WANT="${1:-}"
[ $# -le 1 ] || usage
if [ -n "$WANT" ]; then
  case "$(printf '%s' "$WANT" | tr '[:lower:]' '[:upper:]')" in
    LFM) WANT="LFM" ;;
    QWEN) WANT="Qwen" ;;
    *) printf 'error: takes LFM or Qwen (got %s)\n' "$WANT" >&2; usage ;;
  esac
fi

command -v curl >/dev/null || { echo "error: curl is required" >&2; exit 1; }

step() { printf '\n== %s ==\n' "$1"; }
note() { printf '   %s\n' "$1"; }

download() { # download <name> <file> <bytes> <url>
  local name="$1" file="$2" want="$3" url="$4" path="$ROOT/$file"

  step "$name — $file"
  if [ -f "$path" ]; then
    local have
    have=$(stat -f %z "$path" 2>/dev/null || stat -c %s "$path")
    if [ "$have" = "$want" ]; then
      note "already downloaded ($(echo "$want" | awk '{printf "%.2f GB", $1/1e9}'))"
      return 0
    fi
    note "resuming ($have / $want bytes)"
  else
    note "downloading $(echo "$want" | awk '{printf "%.2f GB", $1/1e9}')"
  fi
  note "$url"

  curl -fL --retry 3 --retry-delay 2 -C - --progress-bar -o "$path" "$url"

  local have
  have=$(stat -f %z "$path" 2>/dev/null || stat -c %s "$path")
  [ "$have" = "$want" ] || {
    echo "error: $file is $have bytes, expected $want — re-run to resume" >&2
    exit 1
  }
  note "ok"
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

echo
echo "models ready in $ROOT — next: ./scripts/build.sh --model ${WANT:-LFM}"
