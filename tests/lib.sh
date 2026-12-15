#!/usr/bin/env bash
# lib.sh — shared helpers sourced by the qnx-tui scripts (build.sh, download.sh, qemu.sh).
#
# Sourced with:  source "$(cd "$(dirname "$0")/.." && pwd)/tests/lib.sh"
# Callers set `set -euo pipefail` themselves; this file only defines things.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QNX_ROOT="${QNX_ROOT:-$HOME/.qnx/qnx-env}"

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die()  { printf 'error: %s\n' "$1" >&2; exit 1; }

qsc_running() { docker inspect -f '{{.State.Status}}' qnx-qsc 2>/dev/null | grep -qx running; }

ensure_host() {
  step host "colima (Linux VM)"
  if colima status >/dev/null 2>&1; then note "already running"; else colima start; fi
  step host "qnx-qsc container (QNX SDP)"
  if qsc_running; then
    note "already running"
  else
    docker start qnx-qsc >/dev/null && note "started"
  fi
}

MODELS=(
  "LFM|LFM3-1.7B-Q5_K_M.gguf|1258663200|https://huggingface.co/LiquidAI/LFM3-1.7B-GGUF/resolve/main/LFM3-1.7B-Q5_K_M.gguf"
  "GLiDE2B|GLiDE-2B-Q5_K_M.gguf|1413202080|https://huggingface.co/justacoderwhocodes/GLiDE-2B-GGUF/resolve/main/GLiDE-2B-Q5_K_M.gguf"
  "QWEN|Qwen-3.5-2B-GRAFT.gguf|1437327680|https://huggingface.co/justacoderwhocodes/Qwen-3.5-2B-GRAFT/resolve/main/Qwen-3.5-2B-GRAFT.gguf"
  "FALCON|Falcon-Perception-0.6B-F16.gguf|1256230976|https://huggingface.co/justacoderwhocodes/Falcon-Perception-0.6B-GGUF/resolve/main/Falcon-Perception-0.6B-F16.gguf"
) #MARK: My patched decision/visual intelligence models

require_model() { # require_model <file>
  [ -f "$ROOT/$1" ] || die "model missing: $1 — run ./scripts/download.sh"
}

QEMU_REGISTRY="${QEMU_REGISTRY:-ghcr.io/bitanath/qemu-system-aarch64}" #MARK: - my patched QEMU to ensure HVF
QEMU_VERSION="${QEMU_VERSION:-8.2.2}"
QEMU_TAG="${QEMU_TAG:-$QEMU_VERSION-isv0}"
