#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")/../scripts" && pwd)/lib.sh"

usage() {
  cat <<'USAGE'
run.sh — bring the QNX target up and use it. Needs ./scripts/build.sh to have run.

  ./tests/run.sh              boot the guest if needed, deploy, interactive shell
  ./tests/run.sh --selftest   same, then the self-test probe + app tests
  ./tests/run.sh -h           this text

It boots the guest and deploys the built binaries if needed (both idempotent),
then runs. It never compiles: if the binaries are missing it tells you to run
./scripts/build.sh first.
USAGE
}

MODE=""
case "${1:-}" in
  "" ) MODE=shell ;;
  --selftest) MODE=selftest ;;
  -h|--help) usage; exit 0 ;;
  *) printf 'error: unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
esac
[ $# -le 1 ] || { printf 'error: too many arguments\n' >&2; usage >&2; exit 2; }

# --- need the built binaries locally, then bring the target up --------------
_missing=""
for _b in "${DEPLOY_APPS[@]}" "$TEST_BIN"; do
  [ -x "$BIN/${_b}_aarch64le" ] || _missing="$_missing $_b"
done
[ -z "$_missing" ] || die "binary(ies) missing:$_missing — run ./scripts/build.sh first"

ensure_qemu
ensure_guest
deploy_all

# --- interactive shell ------------------------------------------------------
if [ "$MODE" = shell ]; then
  step shell "interactive shell on $QNX_HOST (cwd $(dirname "$DEPLOY_DIR"))"
  note "on PATH: ${DEPLOY_APPS[*]} $(deploy_name "$TEST_BIN")   (try: swatcat --tui)"
  note "examples in $EXAMPLES_DIR: hello.py, planets.csv"
  printf '\n' >&2
  exec ssh -tt "${SSH[@]}" "$QNX_HOST" \
    "export PATH='$DEPLOY_DIR':\$PATH; cd '$(dirname "$DEPLOY_DIR")' && exec /bin/sh"
fi

# --- selftest: deterministic probe ------------------------------------------
PROBE="$DEPLOY_DIR/$(deploy_name "$TEST_BIN")"
# Only test tools that are actually deployed (one tool at a time).
guest_has() { guest_quiet "test -x '$1'" >/dev/null 2>&1; }
OX="$DEPLOY_DIR/oxtail";  guest_has "$OX" || OX=""
SC="$DEPLOY_DIR/swatcat"; guest_has "$SC" || SC=""

ESC=$'\x1b'
CR=$'\r'
STUB_CMD='echo stub: alpha; echo stub: bravo; echo stub: charlie; echo stub: delta; echo stub: echo'

step selftest "self-test probe (qnx-tui --selftest)"
out=$(guest_quiet "$PROBE --selftest" 2>/dev/null) && rc=0 || rc=$?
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

# --- rendered frame: termcn registry (the kitchen sink) ---
check "directory_tree file"          "$out" "main.zig"
check "diff_view added line"         "$out" "new_call"
check "model_selector model"         "$out" "claude-sonnet"
check "command_palette item"         "$out" "New chat"
check "tool_call name"               "$out" "search"
check "progress_circle percent"      "$out" "65%"
check "dither_bar row"               "$out" "run"

# --- single-component frame (--component) ---
out=$(guest_quiet "$PROBE --component badge" 2>/dev/null) || true
check "component badge label"        "$out" "demo"
out=$(guest_quiet "$PROBE --component directory-tree" 2>/dev/null) || true
check "component tree entry"         "$out" "main.zig"

# --- rendered modals ---
check "modal title"                 "$out" "(esc)"
check "theme_modal entry"           "$out" "gruvbox"
check "answer_modal markdown"       "$out" "bold"
check "answer_modal table"          "$out" "alpha"
check "login_card warning"          "$out" "not logged in"

# --- cli_status ---
check "cli_status clear"            "$out" "${CR}${ESC}[2K"
check "cli_status thought colour"   "$out" "${ESC}[90m"

# --- selftest: app tests ----------------------------------------------------
step selftest "app tests (piped I/O + native reads on the guest)"

if [ -n "$OX" ]; then
out=$(printf 'alpha\nbeta\ngamma\n' | guest "$OX" 2>/dev/null || true)
check "oxtail stdin: line present"  "$out" "alpha"
check_no_ansi "oxtail stdin"        "$out"

out=$(guest_quiet "$OX -- '$STUB_CMD'" 2>/dev/null || true)
check "oxtail command: stub line present" "$out" "stub: echo"
check_no_ansi "oxtail command"      "$out"

out=$(printf 'name,tok/s\nprefill,104\ndecode,36\n' | guest "$OX --csv -" 2>/dev/null || true)
check "oxtail --csv -: header"      "$out" "tok/s"
check "oxtail --csv -: row"         "$out" "prefill"
check_no_ansi "oxtail --csv -"      "$out"
else
  printf 'ok: oxtail tests skipped (not deployed)\n'
fi

if [ -n "$SC" ]; then
out=$(printf 'hello pipe\nsecond line\n' | guest "$SC" 2>/dev/null || true)
check "swatcat stdin: line present" "$out" "hello pipe"
check_no_ansi "swatcat stdin"       "$out"

out=$(guest_quiet "$SC -- '$STUB_CMD'" 2>/dev/null || true)
check "swatcat command: stub line present" "$out" "stub: charlie"
check_no_ansi "swatcat command"     "$out"

out=$(printf '# Title\n\nbody text\n' | guest "$SC --doc -" 2>/dev/null || true)
check "swatcat --doc -: body"       "$out" "body text"
check_no_ansi "swatcat --doc -"     "$out"

# --- native reads: resource + tail + slog2 ---
guest_quiet 'printf "res-one\nres-two\nres-three\n" > /tmp/sc.txt'
out=$(guest_quiet "$SC /tmp/sc.txt" 2>/dev/null || true)
want=$(guest_quiet 'cat /tmp/sc.txt')
check_eq "swatcat resource: file == cat" "$out" "$want"
check "swatcat resource: middle line" "$out" "res-two"

out=$(guest_quiet "$SC /proc/1/cmdline" 2>/dev/null || true)
check "swatcat resource: /proc cmdline" "$out" "procnto"

guest_quiet 'dd if=/dev/zero of=/tmp/big.bin bs=1048576 count=12 2>/dev/null'
n=$(guest_quiet "$SC /tmp/big.bin" 2>/dev/null | wc -c | tr -d ' ' || true)
check_eq "swatcat resource: 8 MiB cap" "$n" "8388608"

if err=$(guest_quiet "$SC /no/such/resource" 2>&1 >/dev/null); then
  printf 'FAIL: swatcat missing resource — expected non-zero exit\n' >&2; fail=1
else
  check "swatcat missing resource: message" "$err" "input failed"
fi
else
  printf 'ok: swatcat tests skipped (not deployed)\n'
fi

if [ -n "$OX" ]; then
out=$(guest_quiet "rm -f /tmp/ot.log; touch /tmp/ot.log; ( sleep 0.5; for i in 1 2 3 4 5; do echo line\$i >> /tmp/ot.log; sleep 0.4; done ) & exec $OX --follow /tmp/ot.log" 2>/dev/null || true)
check "oxtail --follow: early line" "$out" "line1"
check "oxtail --follow: late line"  "$out" "line5"

out=$(guest_quiet "$OX --slog2 --limit 50" 2>/dev/null || true)
ref=$(guest_quiet 'slog2info 2>/dev/null | head -300' || true)
if [ -z "$out" ]; then
  printf 'FAIL: oxtail --slog2 produced no records\n' >&2; fail=1
else
  tok=$(printf '%s\n' "$out" | cut -f3- | grep -oE '[A-Za-z_][A-Za-z0-9_]{3,}' | head -1)
  if [ -n "$tok" ] && [ -n "$ref" ]; then
    check "oxtail --slog2: shared token with slog2info ($tok)" "$ref" "$tok"
  else
    printf 'FAIL: slog2 cross-check — no token/ref (%q)\n' "$tok" >&2; fail=1
  fi
fi
else
  printf 'ok: oxtail tail/slog2 skipped (not deployed)\n'
fi

guest_quiet 'rm -f /tmp/sc.txt /tmp/big.bin /tmp/ot.log' >/dev/null 2>&1 || true

# --- verdict ---
echo
if [ "$fail" = 0 ]; then
  echo "run: OK — self-test and app tests passed on the QNX guest"
else
  echo "run: FAILED" >&2
  exit 1
fi
