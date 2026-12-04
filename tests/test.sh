#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/interface/build/bin"
KEY="${QNX_KEY:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/key/qemu-key}"
PORT="${QNX_PORT:-2222}"
HOST="${QNX_HOST:-root@127.0.0.1}"

SSH=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -p "$PORT")
SCP=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$KEY" -P "$PORT")

PROG="qnx-tui_selftest"
REMOTE="/tmp/${PROG}_aarch64le"

ESC=$'\x1b'
CR=$'\r'

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
note() { printf '   %s\n' "$1"; }
die() { printf 'error: %s\n' "$1" >&2; exit 1; }
guest() { ssh "${SSH[@]}" "$HOST" "$@"; }

fail=0
check() { # check <label> <haystack> <needle>  (literal substring; no pipe/SIGPIPE)
  if [[ "$2" == *"$3"* ]]; then
    printf 'ok: %s\n' "$1"
  else
    printf 'FAIL: %s — expected %q\n' "$1" "$3" >&2
    fail=1
  fi
}

step 1/2 "guest $HOST:$PORT"
if guest ':' 2>/dev/null; then
  note "reachable"
else
  note "not reachable — booting it"
  "$ROOT/scripts/setup.sh" --boot
fi

step 2/2 "run the selftest probe (qnx-tui --selftest)"
[ -x "$BIN/${PROG}_aarch64le" ] || die "$BIN/${PROG}_aarch64le is missing — run scripts/build.sh first"
note "$PROG: deploying"
scp "${SCP[@]}" "$BIN/${PROG}_aarch64le" "$HOST:$REMOTE" >/dev/null
note "$PROG: running"
out=$(ssh "${SSH[@]}" "$HOST" "chmod +x $REMOTE && $REMOTE --selftest" 2>/dev/null) && rc=0 || rc=$?
if [ "$rc" != 0 ]; then
  printf 'FAIL: probe exited %s\n' "$rc" >&2
  fail=1
fi

# --- theme / card_spec / streaming_status module checks ---
check "theme.name"                  "$out" "theme.name=default"
check "theme.border.style"          "$out" "theme.border.style=rounded"
check "theme.primary"               "$out" "theme.primary=#fab283"
check "theme.background"            "$out" "theme.background=#0a0a0a"
check "theme.success"               "$out" "theme.success=#7fd88f"
check "theme.border.color"          "$out" "theme.border.color=#808080"
check "theme.spacing.at(6)"         "$out" "theme.spacing.at(6)=6"
check "theme.typography.sm"         "$out" "theme.typography.sm=dim"
check "theme.themes.len"            "$out" "theme.themes.len=6"
check "theme.themes[5]"             "$out" "theme.themes[5]=tokyo-night"
check "theme.themeByName hit"       "$out" "theme.themeByName(tokyo-night)=tokyo-night"
check "theme.themeByName fallback"  "$out" "theme.themeByName(nope)=default"
check "theme.purple.success"        "$out" "theme.purple.success=#10b981"
check "theme.gruvbox.focus"         "$out" "theme.gruvbox.focus=#fabd2f"
check "theme.nord.primary"          "$out" "theme.nord.primary=#88c0d0"
check "theme.catppuccin.primary"    "$out" "theme.catppuccin.primary=#cba6f7"
check "theme.tokyo-night.primary"   "$out" "theme.tokyo-night.primary=#7aa2f7"
check "card_spec.formatTable header" "$out" "stage    tok/s"
check "card_spec.formatTable row"   "$out" "prefill  104"
check "card_spec.bar"               "$out" "card_spec.bar=█████░░░░░"
check "stream.tailClip"             "$out" "stream.tailClip=…orld"
check "stream.tailClip wide"        "$out" "stream.tailClip.wide=hi there"
check "stream.headClip"             "$out" "stream.headClip=hell…"
check "stream.stripThinking"        "$out" "stream.stripThinking=a b"
check "stream.finalReply"           "$out" "stream.finalReply=hello world"
check "stream.lastThink"            "$out" "stream.lastThink=bar"

# --- rendered frame: components ---
check "text"                        "$out" "hello qnx"
check "bold run"                    "$out" "BOLD"
check "bold attribute"              "$out" "${ESC}[1m"
check "rounded border"              "$out" "╭"
check "background fill"             "$out" "48;2;21;21;21"
check "spinner frame"               "$out" "⠙"
check "spinner label"               "$out" "working"
check "one_line ellipsis"           "$out" "…"
check "divider rule"                "$out" "━"
check "key_value value"             "$out" "lfm3"
check "alert icon"                  "$out" "ℹ"
check "alert title"                 "$out" "Heads up"
check "alert message"               "$out" "something happened"
check "banner accent"               "$out" "┃"
check "banner title"                "$out" "Note:"
check "progress bar fill"           "$out" "█"
check "progress label"              "$out" "download"
check "thinking expanded arrow"     "$out" "▼"
check "thinking content"            "$out" "deep thoughts here"
check "matrix value"                "$out" "+.50"
check "matrix column header"        "$out" "today"
check "factor_bars value"           "$out" "80%"
check "toast message"               "$out" "saved to disk"
check "toast countdown"             "$out" "1.5s"
check "autocomplete item"           "$out" "/status"
check "autocomplete description"    "$out" "export Bee data"
check "table row"                   "$out" "prefill"
check "table value"                 "$out" "104"
check "table separator"             "$out" "├"
check "wrap_table row"              "$out" "alpha item"
check "wrap_table status"           "$out" "completed"
check "tool_approval header"        "$out" "Tool Approval Required"
check "tool_approval risk"          "$out" "[MEDIUM RISK]"
check "tool_approval action"        "$out" "[y] Approve"
check "status_bar chip"             "$out" "focus"
check "gauge value"                 "$out" "50%"
check "heatmap/sparkline block"     "$out" "█"
check "sparkline label"             "$out" "cpu"
check "grouped_bars label"          "$out" "w1"
check "bar_chart label"             "$out" "prefill"
check "line_chart plot"             "$out" "●"
check "line_chart title"            "$out" "latency"
check "pie_chart legend"            "$out" "■"
check "dither_area_chart label"     "$out" "jan"
check "chart_panel title"           "$out" "cpu"
check "markdown heading"            "$out" "Title"
check "markdown paragraph"          "$out" "hello"
check "detail_view heading"         "$out" "Heading"
check "detail_view transcript"      "$out" "hello there"
check "search_results title"        "$out" "Coffee"

# --- rendered modals ---
check "modal title"                 "$out" "(esc)"
check "help_modal command"          "$out" "/activity"
check "commands_modal entry"        "$out" "/quit"
check "theme_modal entry"           "$out" "gruvbox"
check "answer_modal markdown"       "$out" "bold"
check "answer_modal table"          "$out" "alpha"
check "login_card warning"          "$out" "not logged in"

# --- cli_status ---
check "cli_status clear"            "$out" "${CR}${ESC}[2K"
check "cli_status label"            "$out" "queen · 3s · Thinking"
check "cli_status thought colour"   "$out" "${ESC}[90m"

echo
if [ "$fail" = 0 ]; then
  echo "tests: OK (all checks ran on the QNX guest)"
else
  echo "tests: FAILED" >&2
  exit 1
fi
