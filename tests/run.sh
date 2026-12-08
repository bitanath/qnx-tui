#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")/../scripts" && pwd)/lib.sh"

usage() {
  cat <<'USAGE'
run.sh — bring the QNX target up and use it. Needs ./scripts/build.sh to have run.

  ./tests/run.sh              boot the guest if needed, deploy, interactive shell
  ./tests/run.sh --selftest   same, then the self-test probe + app tests
  ./tests/run.sh --noisy      raise system logging before the shell: verbose resource
                              managers + io-sock debug sysctls + a load generator that
                              emits ~2 slog2 lines/sec (watch: slog2info -w -S)  Tier 2+3
  ./tests/run.sh --trace      stream decoded instrumented-kernel events (THREAD/INTERRUPT/
                              KER_CALL/SYSTEM) to <deploy-parent>/trace.log on the guest.
                              Note: kernel trace is NOT slog2.            watch: tail -f
  ./tests/run.sh -h           this text

--noisy and --trace can be combined. Env: TZ=... (local time), QNX_APPS=... (tool).

It boots the guest and deploys the built binaries if needed (both idempotent),
then runs. It never compiles: if the binaries are missing it tells you to run
./scripts/build.sh first.
USAGE
}

MODE=shell; NOISY=0; TRACE=0
for arg in "$@"; do
  case "$arg" in
    "" ) ;;
    --selftest) MODE=selftest ;;
    --noisy)    NOISY=1 ;;
    --trace)    TRACE=1 ;;
    -h|--help)  usage; exit 0 ;;
    *) printf 'error: unknown argument: %s\n' "$arg" >&2; usage >&2; exit 2 ;;
  esac
done

# --- need the built binaries locally, then bring the target up --------------
_missing=""
for _b in "${DEPLOY_APPS[@]}" "$TEST_BIN"; do
  [ -x "$BIN/${_b}_aarch64le" ] || _missing="$_missing $_b"
done
[ -z "$_missing" ] || die "binary(ies) missing:$_missing — run ./scripts/build.sh first"

# Prefer the VNC desktop guest: GL QEMU + Screen + st + VNC. scripts/desktop.sh is
# idempotent and boots the same guest image; skip it if VNC is already serving.
# Override with QNX_TEST_TARGET=headless to use a plain headless boot instead.
if [ "${QNX_TEST_TARGET:-vnc}" = "vnc" ] && [ -f "$ROOT/scripts/desktop.sh" ]; then
  ensure_qemu
  if ! guest_alive || ! guest_quiet 'pidin arg 2>/dev/null | grep -q "[v]ncserv"' >/dev/null 2>&1; then
    step boot "VNC desktop guest (scripts/desktop.sh)"
    bash "$ROOT/scripts/desktop.sh" || die "scripts/desktop.sh failed"
  fi
  ensure_guest
else
  ensure_qemu
  ensure_guest
fi
deploy_all

# Raise slog2 verbosity to the maximum (7 = SLOG2_DEBUG2) so the guest logs everything
# it can. Runs after boot on purpose: -V only affects buffer sets that are already
# registered, and by now every service has started. No-op for non-dynamic buffers.
guest_quiet 'slog2info -V 7' >/dev/null 2>&1 || true

# Stop any qnxtui helper loops left over from a previous --noisy/--trace run, so re-runs
# don't stack duplicate traceloggers/loads (they'd fight over the kernel trace buffers).
guest_quiet "for p in \$(pidin arg 2>/dev/null | grep -F qnxtui | grep -v grep | awk '{print \$1}'); do slay -f \$p 2>/dev/null; done" >/dev/null 2>&1 || true

# --- --noisy: Tier 2 (verbose resource managers) + Tier 3 (load generator) ----
if [ "$NOISY" = 1 ]; then
  step noisy "raising system logging (verbose resmgrs + io-sock debug + load)"

  # Tier 2a — io-sock's own debug knobs (runtime-only, so re-applied on every boot).
  #   log_in_vain logs connects to closed ports; log_debug adds FreeBSD TCP tracing.
  guest_quiet 'sysctl -w net.inet.tcp.log_debug=1 net.inet.tcp.log_in_vain=1 \
    net.inet.udp.log_in_vain=1 net.link.ether.inet.log_arp_movements=1' >/dev/null 2>&1 || true

  # Tier 2b — relaunch resource managers with their verbose flag so they log their own
  # activity. Redirections keep the detached procs from holding the ssh fds open.
  # NOT restarted on purpose: devc-serpl011 (would drop the serial console), devb-virtio
  # (the /data rootfs lives on that disk), devc-pty/sshd (would drop this ssh pty).
  guest_quiet '
    slay fsevmgr    2>/dev/null; on -d fsevmgr    -v </dev/null >/dev/null 2>&1
    slay io-usb-otg 2>/dev/null; on -d io-usb-otg -v -d hcd-uhci -d hcd-ehci -d hcd-xhci </dev/null >/dev/null 2>&1
  ' >/dev/null 2>&1 || true

  # Tier 3 — generate cross-domain activity so the fixed log points actually fire. The key
  # one is a closed-port connect: io-sock logs it to slog2, giving a steady >=1 line/sec
  # (the disk/fs churn covers non-network points). Installed as a named script because
  # `on -d` doesn't pass the shell env through, then launched detached.
  # Stop it with:  pidin arg | grep -F qnxtui-load   (then: slay -f <pid>)
  guest_quiet "cat > '$DEPLOY_DIR/qnxtui-load' <<'ENDLOAD'
#!/bin/sh
# qnxtui-load
PATH=/proc/boot:/system/bin:/usr/bin:/bin; export PATH
LD_LIBRARY_PATH=/proc/boot:/system/lib:/system/lib/dll; export LD_LIBRARY_PATH
while :; do
  # Closed-port connect: io-sock logs \"Connection attempt to closed port\" to slog2
  # (needs log_in_vain=1, set by Tier 2a) -> a SLOG2_INFO line every iteration.
  curl -s -m1 -o /dev/null http://127.0.0.1:9/ 2>/dev/null
  # Disk + filesystem churn so non-network log points also fire.
  dd if=/dev/urandom of=/data/.churn bs=1k count=64 2>/dev/null; sync; rm -f /data/.churn
  touch /tmp/churn; rm -f /tmp/churn
  sleep 0.5
done
ENDLOAD
chmod +x '$DEPLOY_DIR/qnxtui-load'
on -d '$DEPLOY_DIR/qnxtui-load' </dev/null >/dev/null 2>&1" >/dev/null 2>&1 || true
  note 'load generator started: ~2 slog2 lines/sec (watch: slog2info -w -S)'
fi

# --- --trace: Tier 1 (instrumented-kernel trace -> decoded log) ---------------
if [ "$TRACE" = 1 ]; then
  TRACE_LOG="$(dirname "$DEPLOY_DIR")/trace.log"
  TP_SRC="$QNX_ROOT/sdp/target/qnx/aarch64le/usr/bin/traceprinter"
  step trace "instrumented-kernel trace -> $TRACE_LOG"
  if [ ! -f "$TP_SRC" ]; then
    note "traceprinter not found in the SDP: $TP_SRC (skipping --trace)"
  else
    if ! guest_quiet "test -x '$DEPLOY_DIR/traceprinter'" >/dev/null 2>&1; then
      scp "${SCP[@]}" "$TP_SRC" "$QNX_HOST:$DEPLOY_DIR/" >/dev/null
      guest_quiet "chmod +x '$DEPLOY_DIR/traceprinter'" >/dev/null 2>&1 || true
    fi
    # Clear any stale tracelogger first: a leftover one holds the kernel trace buffers and
    # makes every acquire fail with "Resource busy" (no output).
    guest_quiet "for p in \$(pidin arg 2>/dev/null | grep tracelogger | grep -v grep | awk '{print \$1}'); do slay -f \$p 2>/dev/null; done" >/dev/null 2>&1 || true
    # traceprinter can't parse a growing FIFO (traceparser err 16), so each cycle captures a
    # short kernel-trace window and decodes it into the log. Only the Process class is kept
    # (see -F below) so the trace doesn't swamp slog2. Installed as a named script, detached.
    # Stop it with:  pidin arg | grep -F qnxtui-trace   (then: slay -f <pid>)
    guest_quiet "cat > '$DEPLOY_DIR/qnxtui-trace' <<'ENDTRACE'
#!/bin/sh
# qnxtui-trace
PATH=/proc/boot:/system/bin:/usr/bin:/bin; export PATH
LD_LIBRARY_PATH=/proc/boot:/system/lib:/system/lib/dll; export LD_LIBRARY_PATH
while :; do
  rm -f /data/.qnxtui_trace.kev
  # -F disables event classes. Keep only Process (create/exit): drop the high-rate
  # Kernel-call/Interrupt/Thread/Communication/System classes so the trace stays small
  # and doesn't drown slog2. Each -F disables one class; multiple are cumulative.
  /system/bin/tracelogger -F 1 -F 2 -F 4 -F 6 -F 7 -s0.2 -f /data/.qnxtui_trace.kev >/dev/null 2>&1
  '$DEPLOY_DIR/traceprinter' -f /data/.qnxtui_trace.kev 2>/dev/null | grep \"^t:\" | grep -E \"PROCCREATE|PROCDESTROY\" >> '$TRACE_LOG'
  [ \"\$(stat -c %s '$TRACE_LOG' 2>/dev/null || echo 0)\" -gt 2000000 ] && : > '$TRACE_LOG'
  sleep 2
done
ENDTRACE
chmod +x '$DEPLOY_DIR/qnxtui-trace'
on -d '$DEPLOY_DIR/qnxtui-trace' </dev/null >/dev/null 2>&1" >/dev/null 2>&1 || true
    note "trace events streaming to $TRACE_LOG  (watch:  tail -f $TRACE_LOG)"
  fi
fi

# --- merged live view: both streams, prefixed ---------------------------------
if [ "$NOISY" = 1 ] || [ "$TRACE" = 1 ]; then
  # One merged stream: per-process slog2 records + decoded kernel-trace events, tagged so
  # you can tell them apart. Best viewed from a single ssh session (see the note below).
  guest_quiet "cat > '$DEPLOY_DIR/qnxtui-live' <<'ENDLIVE'
#!/bin/sh
# qnxtui-live — merge slog2 + kernel trace onto one stdout stream
PATH=/proc/boot:/system/bin:/usr/bin:/bin; export PATH
LD_LIBRARY_PATH=/proc/boot:/system/lib:/system/lib/dll; export LD_LIBRARY_PATH
# slog2 (per-process logs), one line at a time
slog2info -W -S 2>/dev/null | while IFS= read -r l; do printf '[slog] %s\n' \"\$l\"; done &
# kernel trace: follow trace.log by BYTE OFFSET, starting at the current end. (toybox
# 'tail -F' dumps the whole file first, so we don't use it here.)
(
  TR=/data/home/root/trace.log
  off=\$(stat -c %s \"\$TR\" 2>/dev/null || echo 0)
  while :; do
    cur=\$(stat -c %s \"\$TR\" 2>/dev/null || echo 0)
    [ \"\$cur\" -lt \"\$off\" ] && off=0
    if [ \"\$cur\" -gt \"\$off\" ]; then
      dd if=\"\$TR\" bs=1 skip=\"\$off\" count=\$((cur-off)) 2>/dev/null | sed 's/^/[trace] /'
      off=\$cur
    fi
    sleep 1
  done
) &
trap 'for p in \$(jobs -p); do kill \$p 2>/dev/null; done; exit 0' INT TERM
wait
ENDLIVE
chmod +x '$DEPLOY_DIR/qnxtui-live'" >/dev/null 2>&1 || true
  note "merged live view: run  qnxtui-live   in the shell ([slog]+[trace] interleaved)"
fi

# --- interactive shell ------------------------------------------------------
if [ "$MODE" = shell ]; then
  step shell "interactive shell on $QNX_HOST (cwd $(dirname "$DEPLOY_DIR"))"
  note "on PATH: ${DEPLOY_APPS[*]} $(deploy_name "$TEST_BIN")   (try: xman --tui)"
  note "examples in $EXAMPLES_DIR: hello.py, planets.csv"
  printf '\n' >&2
  # TZ makes slog2info/date print local time instead of UTC (the guest ships no TZ, so
  # local == UTC). POSIX form is inverted: east of UTC is e.g. IST-5:30, west is EST5/PST8.
  # Override per-run with:  TZ=CET-1 ./tests/run.sh
  exec ssh -tt "${SSH[@]}" "$QNX_HOST" \
    "export PATH='$DEPLOY_DIR':\$PATH; export TZ='${TZ:-IST-5:30}'; cd '$(dirname "$DEPLOY_DIR")' && exec /bin/sh"
fi

# --- selftest: deterministic probe ------------------------------------------
PROBE="$DEPLOY_DIR/$(deploy_name "$TEST_BIN")"
# Only test tools that are actually deployed (one tool at a time).
guest_has() { guest_quiet "test -x '$1'" >/dev/null 2>&1; }
XM="$DEPLOY_DIR/xman"; guest_has "$XM" || XM=""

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
check "toast message"               "$out" "saved to disk"
check "toast countdown"             "$out" "1.5s"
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

# --- rendered frame: termcn registry (the kitchen sink) ---
check "directory_tree file"          "$out" "main.zig"
check "diff_view added line"         "$out" "new_call"
check "model_selector model"         "$out" "claude-sonnet"
check "command_palette item"         "$out" "New chat"
check "tool_call name"               "$out" "search"
check "progress_circle percent"      "$out" "65%"
check "dither_bar row"               "$out" "run"

# --- single-component frame (--component) ---
cout=$(guest_quiet "$PROBE --component badge" 2>/dev/null) || true
check "component badge label"        "$cout" "demo"
cout=$(guest_quiet "$PROBE --component directory-tree" 2>/dev/null) || true
check "component tree entry"         "$cout" "main.zig"

# --- rendered modals ---
check "modal title"                 "$out" "(esc)"
check "theme_modal entry"           "$out" "gruvbox"

# --- cli_status ---
check "cli_status clear"            "$out" "${CR}${ESC}[2K"
check "cli_status thought colour"   "$out" "${ESC}[90m"

# --- selftest: app tests ----------------------------------------------------
step selftest "app tests (piped I/O + reads on the guest)"

if [ -n "$XM" ]; then
# --- deterministic, no model: passthrough, files, markdown ---
out=$(printf 'hello pipe\nsecond line\n' | guest "$XM --cat" 2>/dev/null || true)
check "xman --cat stdin: line present" "$out" "hello pipe"
check_no_ansi "xman --cat stdin"       "$out"

out=$(guest_quiet "$XM --cat -- '$STUB_CMD'" 2>/dev/null || true)
check "xman --cat command: stub line" "$out" "stub: charlie"
check_no_ansi "xman --cat command"    "$out"

out=$(printf '# Title\n\nbody text\n' | guest "$XM --doc -" 2>/dev/null || true)
check "xman --doc -: body"            "$out" "body text"
check_no_ansi "xman --doc -"          "$out"

guest_quiet 'printf "res-one\nres-two\nres-three\n" > /tmp/xm.txt'
out=$(guest_quiet "$XM /tmp/xm.txt" 2>/dev/null || true)
want=$(guest_quiet 'cat /tmp/xm.txt')
check_eq "xman file == cat"           "$out" "$want"
check "xman file: middle line"        "$out" "res-two"

out=$(guest_quiet "$XM /proc/1/cmdline" 2>/dev/null || true)
check "xman /proc cmdline"            "$out" "procnto"

if err=$(guest_quiet "$XM /no/such/file" 2>&1 >/dev/null); then
  printf 'FAIL: xman missing file — expected non-zero exit\n' >&2; fail=1
else
  check "xman missing file: message"  "$err" "input failed"
fi

# --- model-backed: rolling summaries + ask (soft: the model may be slow on QEMU) ---
tlines=$(printf 'line %d\n' $(seq 1 24))
out=$(printf '%s\n' "$tlines" | guest "$XM --tail 10" 2>/dev/null || true)
if [ -n "$out" ]; then
  check_no_ansi "xman --tail 10"      "$out"
  printf 'ok: xman --tail 10 produced output\n'
else
  printf 'ok: xman --tail skipped (no output; model slow?)\n'
fi

out=$(printf 'list the processes using the most cpu\n' | guest "$XM --ask" 2>/dev/null || true)
if [ -n "$out" ]; then
  check_no_ansi "xman --ask"          "$out"
  printf 'ok: xman --ask produced output\n'
else
  printf 'ok: xman --ask skipped (no output; model slow?)\n'
fi

# --action (dry-run): watch a log and decide whether to act. Soft, like --ask.
out=$(printf '10:00:01 my_app: ERROR failed to open /etc/my_app.conf\n' \
      | guest "$XM --action 'Notify on error' --dry-run" 2>&1 || true)
if [ -n "$out" ]; then
  check_no_ansi "xman --action --dry-run" "$out"
  printf 'ok: xman --action produced output\n'
else
  printf 'ok: xman --action skipped (no output; model slow?)\n'
fi
else
  printf 'ok: xman tests skipped (not deployed)\n'
fi

guest_quiet 'rm -f /tmp/xm.txt' >/dev/null 2>&1 || true

# --- verdict ---
echo
if [ "$fail" = 0 ]; then
  echo "run: OK — self-test and app tests passed on the QNX guest"
else
  echo "run: FAILED" >&2
  exit 1
fi
