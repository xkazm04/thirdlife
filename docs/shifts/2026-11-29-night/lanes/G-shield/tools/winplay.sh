#!/bin/bash
# G-shield: one windowed scripted play of a pack through the real input path (Input.parse_input_event), filmed.
#   winplay.sh <pack dir> <devices.json> <frames> <out.avi|-> [result.json] [res WxH]
# Takes the machine-wide window lock (engine/tools/view.sh's), fixed 60 fps, Dummy audio. Run it detached.
W="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
E="$(cygpath -m "$W/engine")"
PACK="$(cygpath -am "$1")"; DEV="$(cygpath -am "$2")"; FR="$3"; OUT="$4"; RES="${5:-}"; WH="${6:-960x540}"
lock_alive() { kill -0 "$1" 2>/dev/null; }
d="$(cygpath -u "${TEMP:-/tmp}")"; LK="$d/thirdlife_window.lock"
while ! mkdir "$LK" 2>/dev/null; do h="$(cat "$LK/pid" 2>/dev/null)"; if [ -n "$h" ] && ! lock_alive "$h"; then rm -rf "$LK"; continue; fi; sleep 2; done
echo $$ > "$LK/pid"; trap 'rm -rf "$LK"' EXIT
mv=(); [ "$OUT" != "-" ] && mv=(--write-movie "$(cygpath -am "$OUT")")
rr=(); [ -n "$RES" ] && rr=("--result=$(cygpath -am "$RES")")
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution "$WH" --audio-driver Dummy --fixed-fps 60 "${mv[@]}" --path "$E" res://kernel/host/host.tscn -- worker --mode=play "--pack=$PACK" --seed=1 "--frames=$FR" "--devices=$DEV" "${rr[@]}"
echo "winplay exit $?"
