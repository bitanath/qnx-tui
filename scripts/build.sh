#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$(cd "$(dirname "$0")/.." && pwd)/tests/lib.sh"

usage() { printf 'usage: %s [--app xman] [--model LFM] [--clean]\n' "$0" >&2; exit 2; }

APP_NAMES=(xman cyclops)
app_model() { case "$1" in xman) printf 'GLIDE2B' ;; cyclops) printf 'FALCON' ;; *) printf 'LFM' ;; esac; }

model_fields() {
  case "$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')" in
    LFM)      printf 'LFM LFM3-1.7B-Q5_K_M.gguf' ;;
    GLIDE2B)  printf 'GLiDE-2B GLiDE-2B-Q5_K_M.gguf' ;;
    FALCON)   printf 'FALCON Falcon-Perception-0.6B-F16.gguf' ;;
    *) return 1 ;;
  esac
}

BUILD_FRAMEWORK=1
CLEAN=0
APPS=()
MODEL="LFM"
while [ $# -gt 0 ]; do
  case "$1" in
    --app)
      [ $# -ge 2 ] || usage
      APPS=("$2"); BUILD_FRAMEWORK=0; shift 2 ;;
    --model)
      [ $# -ge 2 ] || usage
      MODEL="$2"; shift 2 ;;
    --clean) CLEAN=1; shift ;;
    -h|--help)
      cat <<'USAGE'
qnx-tui build — QNX aarch64le only. No host build, no other target, ever.

  ./scripts/build.sh [--app xman] [--model LFM] [--clean]

Builds the framework's smoke-test binary (qnx-tui) plus the apps in apps/ (xman).
Each gets its OWN GGUF **baked into the executable**:

  qnx-tui  framework smoke test          --model (default LFM)
  xman     view text/documents + command lookup   GLiDE-2B

`--app NAME` builds only that app (and skips the framework binary); `--model` overrides
the framework binary's model only — the apps keep their fixed models. Neither flag
downloads anything: scripts/download.sh does that.

Cleans everything it generated last time, then:
  1. provisions the QNX-patched Zig std            -> libraries/zig-lib
  2. transpiles apps/<name>/views/*.html           -> interface/build/<name>/*.zig
  3. builds the Unicode tables OpenTUI needs       -> libraries/opentui/.../z_tables.zig
  4. compiles the Zig objects for aarch64-other    -> interface/build/obj
  5. qcc-links them inside the qnx-qsc container   -> interface/build/bin
  6. appends each GGUF + ELTHBLOB trailer          -> self-contained executables
  7. removes what only the build needed

Zig has no QNX OS tag, so it emits generic-ELF objects and qcc does the final link.

`--clean` removes the generated artifacts (interface/build except model.zig, libraries/zig-lib,
the uucode tables) and exits.

This only produces the binaries; it does not touch the guest. ./tests/desktop.sh boots the
QNX desktop on QEMU and prints the VNC link.
USAGE
      exit 0 ;;
    *) usage ;;
  esac
done
[ "${#APPS[@]}" -ne 0 ] || APPS=("xman")
for a in "${APPS[@]}"; do
  printf '%s\n' "${APP_NAMES[@]}" | grep -qx "$a" || { printf 'error: unknown app %s\n' "$a" >&2; usage; }
done

case "$(printf '%s' "$MODEL" | tr '[:lower:]' '[:upper:]')" in
  LFM) MODEL="LFM" ;;
  *) printf 'error: --model takes LFM (got %s)\n' "$MODEL" >&2; usage ;;
esac
read -r MODEL_NAME MODEL_FILE <<<"$(model_fields "$MODEL")"

N="$ROOT/libraries/opentui/packages/native"
U="$N/zig-deps/uucode-opentui"
Q="$ROOT/libraries/qnx"          # committed QNX build inputs
G="$Q/opentui"              # committed translate-c output + QNX shims
B="$ROOT/interface/build"         # everything this script generates
ZLIB="$ROOT/libraries/zig-lib"   # provisioned (never committed)
ARCH="aarch64le"
ZIG_ARCH="aarch64"
QCC_V="gcc_ntoaarch64le"
MCPU="${QNX_TUI_MCPU:-generic+dotprod+i8mm+fullfp16}"
SDP="${QNX_SDP:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/sdp}"
SDP_C="$(printf '%s' "$SDP" | sed -E 's|^/Users/|/home/|')"
DESKTOP="${QNX_DESKTOP:-${QNX_ROOT:-$HOME/.qnx/qnx-env}/sdp-desktop}"
DESKTOP_LIB_C="$(printf '%s/target/qnx/aarch64le/lib' "$DESKTOP" | sed -E 's|^/Users/|/home/|')"

step() { printf '\n== [%s] %s ==\n' "$1" "$2"; }
hostpath() { printf '%s' "$1" | sed -E 's|^/Users/|/home/|'; }

write_model_zig() {
  cat > "$1" <<EOF
pub const name = "$2";
EOF
}

write_flags_zig() { # <path> <true|false>
  cat > "$1" <<EOF
pub const selftest = $2;
EOF
}

if [ "$CLEAN" = 1 ]; then
  echo "clean: removing generated build artifacts (keeping $B/model.zig)"
  if [ -d "$B" ]; then
    find "$B" -mindepth 1 -maxdepth 1 ! -name model.zig -exec rm -rf {} +
  fi
  rm -rf "$ZLIB" "$U/src/z_tables.zig"
  echo "   removed: interface/build (except model.zig), libraries/zig-lib, uucode tables"
  exit 0
fi

# Python venv for the optional tooling (created once; the build itself uses system python3).
[ -x "$ROOT/python/venv/bin/python" ] || {
  command -v python3 >/dev/null || die "python3 is required to set up python/venv"
  python3 -m venv "$ROOT/python/venv"
  "$ROOT/python/venv/bin/pip" install -q -r "$ROOT/python/requirements.txt"
}

step 1/8 "clean: removing whatever a previous build generated"
rm -rf "$B/obj" "$B"/*.zig "$ZLIB" "$U/src/z_tables.zig"
for n in "${APP_NAMES[@]}"; do rm -rf "$B/$n"; done
mkdir -p "$B" "$B/obj" "$B/bin"
echo "   cleared objects, generated views, libraries/zig-lib, uucode tables (bin/ kept)"

write_model_zig "$B/model.zig" "$MODEL_NAME"
write_flags_zig "$B/flags_framework.zig" false
write_flags_zig "$B/flags_probe.zig" true
echo "   framework model: $MODEL_NAME ($MODEL_FILE)"
for n in "${APPS[@]}"; do
  echo "   app $n model: $(app_model "$n")"
done

step 2/8 "provision the QNX-patched Zig std -> libraries/zig-lib"
STD_DIR="$(zig env | sed -n 's/.*\.std_dir = "\([^"]*\)".*/\1/p')"
if [ -z "$STD_DIR" ] || [ ! -d "$STD_DIR" ]; then
  echo "error: could not locate the installed Zig std dir (set ZIG_STD_DIR)" >&2
  exit 1
fi
cp -R "$(dirname "$STD_DIR")" "$ZLIB"
rm -f "$ZLIB/.DS_Store"
( cd "$ZLIB" && patch -p1 --quiet < "$ROOT/zig-qnx.patch" )
echo "   $(grep -c '^@@' "$ROOT/zig-qnx.patch") hunks applied"

step 3/8 "transpile the views -> interface/build/<app>/"
zig build-exe -femit-bin="$B/transpile-ui" -Mroot="$ROOT/interface/app/transpiler.zig"
for n in "${APPS[@]}"; do
  mkdir -p "$B/$n"
  [ -d "$ROOT/apps/$n/views" ] || continue
  "$B/transpile-ui" --out-dir "$B/$n" --module dsl "$ROOT"/apps/"$n"/views/*.html
done

# MARK: -termcn component examples and the kitchen sink (developer reference + the gallery source). Transpiling them validates the markup against the registry.
if compgen -G "$ROOT/apps/examples/*.html" >/dev/null; then
  mkdir -p "$B/examples"
  "$B/transpile-ui" --out-dir "$B/examples" --module dsl \
    --components-module interface "$ROOT"/apps/examples/*.html
fi
rm -f "$B/transpile-ui" "$B/transpile-ui.o"
ls -1 "$B"/*/*.zig 2>/dev/null | sed 's|.*/interface/build/|   |' || true

step 4/8 "build OpenTUI's Unicode tables"
zig build-exe -fllvm \
  --dep build_config --dep config.zig --dep storage.zig --dep types.zig \
  -Mroot="$U/src/generate.zig" \
  --dep config.zig --dep storage.zig -Mbuild_config="$G/uucode_build_config.zig" \
  --dep storage.zig --dep types.zig -Mconfig.zig="$U/src/config.zig" \
  -Mtypes.zig="$U/src/types.zig" \
  --dep config.zig -Mstorage.zig="$U/src/storage.zig" \
  -femit-bin="$B/uucode_gen"
( cd "$U" && "$B/uucode_gen" "$U/src/z_tables.zig" )
rm -f "$B/uucode_gen" "$B/uucode_gen.o"
echo "   $(wc -c < "$U/src/z_tables.zig" | tr -d ' ') bytes"

OT_CORE=(
  --dep opentui -Mdsl="$ROOT/interface/app/dsl.zig"
  --dep build_options --dep ghostty_vt_options --dep context_abi_c --dep yoga --dep uucode --dep miniaudio \
    -Mopentui="$N/src/opentui.zig"
  -Mbuild_options="$G/build_options.zig"
  -Mghostty_vt_options="$G/ghostty_vt_options.zig"
  -Mcontext_abi_c="$G/context_abi_c.zig"
  -Myoga="$G/yoga.zig"
  -Mminiaudio="$G/miniaudio.zig"
  --dep types.zig --dep config.zig --dep tables -Muucode="$U/src/root.zig"
  --dep storage.zig --dep types.zig -Mconfig.zig="$U/src/config.zig"
  --dep config.zig -Mstorage.zig="$U/src/storage.zig"
  -Mtypes.zig="$U/src/types.zig"
  --dep config.zig --dep storage.zig --dep build_config -Mtables="$U/src/z_tables.zig"
  --dep config.zig --dep storage.zig -Mbuild_config="$U/src/z_build_config.zig"
)
SCENE_MODULES=(
  -Mterminal="$ROOT/interface/app/terminal.zig"
  --dep dsl --dep terminal -Mscene="$ROOT/interface/app/scene.zig"
)
SPEC=( -Mspec="$ROOT/interface/layout/card_spec.zig" )
THEME=( -Mtheme="$ROOT/interface/theme/theme.zig" )
WIDTH=( --dep uucode -Mwidth="$ROOT/interface/library/table_width.zig" )
TABLE=( --dep width -Mtable_format="$ROOT/interface/library/table_format.zig" )
STREAM=( -Mstreaming_status="$ROOT/interface/utils/streaming_status.zig" )
COMPONENTS=( --dep dsl --dep spec --dep streaming_status --dep width --dep table_format \
  -Mcomponents="$ROOT/interface/components/all.zig" )
SESSION_MODULE=( --dep dsl --dep scene --dep terminal \
  -Msession="$ROOT/interface/app/session.zig" )
KITS=( --dep agents --dep llms --dep terminal \
  --dep qnx_tail --dep qnx_slog2 \
  -Mkits="$ROOT/interface/app/kits.zig" \
  -Mqnx_tail="$ROOT/interface/library/qnx_tail.zig" \
  -Mqnx_slog2="$ROOT/interface/library/qnx_slog2.zig" )
SPARK=( --dep dither_utils -Msparkline_utils="$ROOT/interface/utils/sparkline_utils.zig" )
DITHER=( -Mdither_utils="$ROOT/interface/utils/dither_utils.zig" )
IFACE=( --dep dsl --dep spec --dep components --dep width --dep sparkline_utils --dep dither_utils --dep theme \
  -Minterface="$ROOT/interface/layout/all.zig" )
CLI=( --dep streaming_status -Mcli_status="$ROOT/interface/components/cli_status.zig" )
OT=( "${OT_CORE[@]}" "${SPEC[@]}" "${THEME[@]}" "${WIDTH[@]}" "${TABLE[@]}" \
  "${COMPONENTS[@]}" "${STREAM[@]}" "${SPARK[@]}" "${DITHER[@]}" "${IFACE[@]}" "${CLI[@]}" )

zig_obj() { # zig_obj <root> <out.o> [extra zig args...]
  local root="$1" out="$2"; shift 2
  zig build-obj -target "$ZIG_ARCH-other" -mcpu="$MCPU" -lc -fPIC \
    --libc "$Q/qnx-libc-$ARCH.txt" --zig-lib-dir "$ZLIB" -OReleaseFast "$@" \
    -femit-bin="$out"
}

step 5/8 "compile the Zig objects"
echo "   kernels: -mcpu=$MCPU (dotprod/i8mm/fullfp16 gate the GEMM paths)"

if [ "$BUILD_FRAMEWORK" = 1 ]; then
  echo "   qnx-tui (smoke test, model $MODEL)"
  zig_obj "$ROOT/interface/app/main.zig" "$B/obj/qnx-tui_$ARCH.o" \
    --dep agents --dep build_opts --dep model --dep build_flags \
    -Mroot="$ROOT/interface/app/main.zig" \
    --dep build_opts -Magents="$ROOT/interface/agents/index.zig" \
    -Mbuild_opts="$Q/build_opts_qnx.zig" \
    -Mmodel="$B/model.zig" \
    -Mbuild_flags="$B/flags_framework.zig"
fi

for n in "${APPS[@]}"; do
  am="$(app_model "$n")"
  read -r amname amfile <<<"$(model_fields "$am")"
  write_model_zig "$B/$n/model.zig" "$amname"
  echo "   $n (self-contained app, model $am)"
  case "$n" in
    xman)
      ROOT_DEPS=( --dep agents --dep build_opts --dep model --dep dsl --dep views --dep llms \
        --dep scene --dep terminal --dep session --dep components --dep kits \
        --dep width --dep table_format )
      MORE=( "${OT_CORE[@]}" "${SCENE_MODULES[@]}" )
      EXTRA=( "${SPEC[@]}" "${THEME[@]}" "${WIDTH[@]}" "${TABLE[@]}" "${STREAM[@]}" \
        "${COMPONENTS[@]}" "${SPARK[@]}" "${DITHER[@]}" "${IFACE[@]}" \
        "${SESSION_MODULE[@]}" "${KITS[@]}" ) ;;
    cyclops)
      ROOT_DEPS=( --dep agents --dep model --dep llms --dep qnx_slog2 )
      MORE=( -Mqnx_slog2="$ROOT/interface/library/qnx_slog2.zig" )
      EXTRA=() ;;
    *)
      ROOT_DEPS=( --dep agents --dep build_opts --dep model --dep dsl --dep views --dep llms \
        --dep scene --dep terminal --dep kits )
      MORE=( "${OT_CORE[@]}" "${SCENE_MODULES[@]}" )
      EXTRA=( "${SPEC[@]}" "${THEME[@]}" "${WIDTH[@]}" "${TABLE[@]}" "${STREAM[@]}" \
        "${COMPONENTS[@]}" "${SPARK[@]}" "${DITHER[@]}" "${IFACE[@]}" "${KITS[@]}" ) ;;
  esac
  VARG=()
  if [ -f "$B/$n/views.zig" ]; then VARG=( --dep dsl --dep interface -Mviews="$B/$n/views.zig" ); fi
  zig_obj "$ROOT/apps/$n/$n.zig" "$B/obj/${n}_$ARCH.o" \
    ${ROOT_DEPS[@]+"${ROOT_DEPS[@]}"} \
    -Mroot="$ROOT/apps/$n/$n.zig" \
    --dep build_opts -Magents="$ROOT/interface/agents/index.zig" \
    -Mbuild_opts="$Q/build_opts_qnx.zig" \
    -Mmodel="$B/$n/model.zig" \
    ${VARG[@]+"${VARG[@]}"} \
    --dep agents -Mllms="$ROOT/interface/app/llms.zig" \
    ${MORE[@]+"${MORE[@]}"} ${EXTRA[@]+"${EXTRA[@]}"}
done

echo "   qnx-tui_selftest (main.zig --selftest, full UI, no model)"
zig_obj "$ROOT/interface/app/main.zig" "$B/obj/qnx-tui_selftest_$ARCH.o" \
  --dep agents --dep build_opts --dep model --dep build_flags \
  --dep dsl --dep components --dep interface --dep cli_status \
  --dep spec --dep streaming_status --dep theme \
  -Mroot="$ROOT/interface/app/main.zig" \
  --dep build_opts -Magents="$ROOT/interface/agents/index.zig" \
  -Mbuild_opts="$Q/build_opts_qnx.zig" \
  -Mmodel="$B/model.zig" \
  -Mbuild_flags="$B/flags_probe.zig" \
  "${OT[@]}"

ls -l "$B/obj"/*.o | awk '{printf "   %8.1f KB  %s\n", $5/1024, $9}'

ensure_host
step 6/8 "qcc link (Yoga + shims + qcc) inside qnx-qsc"
CB="$(hostpath "$B")"
CROOT="$(hostpath "$ROOT")"
UI_BINS=""
[ "$BUILD_FRAMEWORK" = 1 ] && UI_BINS="qnx-tui"
for n in "${APPS[@]}"; do UI_BINS="$UI_BINS $n"; done
UI_BINS="$UI_BINS qnx-tui_selftest"
docker exec qnx-qsc bash -c "
  set -e
  source '$SDP_C/qnxsdp-env.sh' >/dev/null 2>&1
  cd '$CROOT'
  Y=libraries/opentui/packages/native/zig-deps/yoga
  FLAGS=\"-std=c++20 -fexceptions -frtti -fvisibility-inlines-hidden -fno-semantic-interposition -fPIC -I\$Y -Ilibraries/opentui/packages/native/src\"
  mkdir -p '$CB/obj/yoga'
  echo '   yoga: 20 C++ sources'
  n=0
  for f in \$Y/yoga/YGConfig.cpp \$Y/yoga/YGEnums.cpp \$Y/yoga/YGNode.cpp \$Y/yoga/YGNodeLayout.cpp \
           \$Y/yoga/YGNodeStyle.cpp \$Y/yoga/YGPixelGrid.cpp \$Y/yoga/YGValue.cpp \
           \$Y/yoga/algorithm/AbsoluteLayout.cpp \$Y/yoga/algorithm/Baseline.cpp \
           \$Y/yoga/algorithm/Cache.cpp \$Y/yoga/algorithm/CalculateLayout.cpp \
           \$Y/yoga/algorithm/FlexLine.cpp \$Y/yoga/algorithm/PixelGrid.cpp \
           \$Y/yoga/config/Config.cpp \$Y/yoga/debug/AssertFatal.cpp \$Y/yoga/debug/Log.cpp \
           \$Y/yoga/event/event.cpp \$Y/yoga/node/LayoutResults.cpp \$Y/yoga/node/Node.cpp; do
    n=\$((n+1))
    printf '   yoga %2d/20\n' \$n
    ntoaarch64-g++ \$FLAGS -c \"\$f\" -o '$CB/obj/yoga/yv_'\$n.o
  done
  ntoaarch64-g++ \$FLAGS -c libraries/opentui/packages/native/src/yoga-bridge.cpp -o '$CB/obj/yoga/yoga_bridge.o'
  ntoaarch64-gcc -c libraries/qnx/opentui/qnx_shims.c -o '$CB/obj/yoga/shims.o'
  UI_OBJS='$CB/obj/yoga/'*.o

  for b in $UI_BINS; do
    echo \"   linking \$b\"
    XLIB=''
    case \"\$b\" in xman) XLIB='-lslog2' ;; cyclops) XLIB='-lscreen -lslog2' ;; esac
    qcc -V$QCC_V '$CB/obj/'\$b'_$ARCH.o' \$UI_OBJS \$XLIB -o '$CB/bin/'\$b'_$ARCH' -lm -lc++ -lsocket -lslog2parse
  done

  file '$CB/bin/'*_$ARCH | sed 's/^/   /'
"

step 7/8 "bake the GGUFs into the executables"
bake() { # bake <bin-name> <gguf-basename>
  local bin="$B/bin/$1_$ARCH" gguf="$ROOT/$2"
  require_model "$2"
  printf '   %s + %s\n' "$1" "$2"
  python3 - "$bin" "$gguf" <<'PY'
import os, struct, sys

exe, model = sys.argv[1], sys.argv[2]
ALIGN = 16384  # 4x the QNX page: the loader can only map at page boundaries

size = os.path.getsize(exe)
model_offset = -(-size // ALIGN) * ALIGN
model_length = os.path.getsize(model)
mapped_length = -(-model_length // ALIGN) * ALIGN

with open(exe, "ab") as out:
    out.write(b"\0" * (model_offset - size))
    with open(model, "rb") as m:
        while chunk := m.read(1 << 22):
            out.write(chunk)
    out.write(b"ELTHBLOB")                                            # magic
    out.write(struct.pack("<II", 1, 0))                               # version, flags
    out.write(struct.pack("<QQQQ", model_offset, model_length, mapped_length, size))
    out.write(b"\0" * 32)                                             # digest (unused)

print(f"      +{model_length} bytes at offset {model_offset} -> {os.path.getsize(exe)} bytes total")
PY
}

bake_multi() { # bake_multi <bin-name> name1 gguf1 [name2 gguf2 ...] -> ELTHBLB2 table
  local bin="$B/bin/$1_$ARCH"; shift
  local args=()
  while [ $# -ge 2 ]; do
    local gguf="$ROOT/$2"
    require_model "$2"
    printf '   %s <- %s (as "%s")\n' "$1" "$2" "$1"
    args+=("$1" "$gguf")
    shift 2
  done
  python3 - "$bin" "${args[@]}" <<'PY'
import os, struct, sys

exe = sys.argv[1]
pairs = sys.argv[2:]
ALIGN = 16384          # 4x the QNX page: the loader can only map at page boundaries
NAME_MAX = 16          # keep in sync with interface/agents/accelerator.zig
MAX_MODELS = 4

before_size = os.path.getsize(exe)
entries = []
with open(exe, "ab") as out:
    for i in range(0, len(pairs), 2):
        name, model = pairs[i], pairs[i + 1]
        size = out.tell()
        model_offset = -(-size // ALIGN) * ALIGN
        out.write(b"\0" * (model_offset - size))
        model_length = os.path.getsize(model)
        with open(model, "rb") as m:
            while chunk := m.read(1 << 22):
                out.write(chunk)
        entries.append((name, model_offset, model_length))
        print(f"      {name}: +{model_length} bytes at offset {model_offset}")
    out.write(b"ELTHBLB2")                                    # magic
    out.write(struct.pack("<II", 2, len(entries)))            # version, count
    for i in range(MAX_MODELS):
        if i < len(entries):
            name, off, ln = entries[i]
            out.write(name.encode("ascii")[: NAME_MAX - 1].ljust(NAME_MAX, b"\0"))
            out.write(struct.pack("<QQ", off, ln))
        else:
            out.write(b"\0" * 32)
    out.write(struct.pack("<Q", before_size))
    out.write(b"\0" * 32)                                     # digest (unused)
print(f"      -> {os.path.getsize(exe)} bytes total")
PY
}

[ "$BUILD_FRAMEWORK" = 1 ] && bake qnx-tui "$MODEL_FILE"
for n in "${APPS[@]}"; do
  if [ "$n" = cyclops ]; then
    # HACK we add TWO llms to the blob markers and load using embedded files zig $QNX_AGENT_MODEL_LFM / $QNX_AGENT_MODEL_FALCON (approach B).
    read -r _ lfmfile <<<"$(model_fields LFM)"
    read -r _ falconfile <<<"$(model_fields FALCON)"
    bake_multi cyclops lfm "$lfmfile" falcon "$falconfile" nanotrack "python/nanotrack/nanotrack_v3.bin"
  elif [ "$n" = xman ]; then
    # HACK GLiDE-2B decision model ("glide") + the command database ("cmds") -> load using embedded files
    read -r _ amfile <<<"$(model_fields GLIDE2B)"
    bake_multi xman glide "$amfile" cmds "python/fixtures/dataset_qnx_commands.json"
  else
    read -r _ amfile <<<"$(model_fields "$(app_model "$n")")"
    bake "$n" "$amfile"
  fi
done

step 8/8 "clean up what only the build needed"
rm -rf "$B/obj" "$ZLIB" "$U/src/z_tables.zig"
echo "   removed interface/build/obj, libraries/zig-lib, uucode tables"
ls -l "$B/bin" | awk 'NR>1 {printf "   %8.1f KB  %s\n", $5/1024, $9}'
echo
echo "build: OK — binaries in interface/build/bin"
echo "   ./tests/desktop.sh          boot the QNX desktop on QEMU + print the VNC link"
