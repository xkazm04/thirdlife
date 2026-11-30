#!/bin/bash
# G-plane: a pack played in a WINDOW through a scripted key stream (a person's keys), filmed (fixed 60 fps movie).
#   winplay.sh <pack dir> <devices.json> <frames> <out.avi> [result.json]
# Takes the shared window lock (engine/tools/view.sh's), never kills anything it did not start.
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-plane
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
PACK="$1"; DEV="$2"; FR="$3"; OUT="$4"; RES="${5:-}"
d="${TEMP:-/tmp}"; d="$(cygpath -u "$d")"; L="$d/thirdlife_window.lock"
while ! mkdir "$L" 2>/dev/null; do
  h="$(cat "$L/pid" 2>/dev/null)"; if [ -n "$h" ] && ! kill -0 "$h" 2>/dev/null && ! tasklist //FI "PID eq ${h#win:}" //NH 2>/dev/null | grep -q " ${h#win:} "; then rm -rf "$L"; continue; fi
  sleep 2
done
echo $$ > "$L/pid"; trap 'rm -rf "$L"' EXIT
extra=(); [ -n "$RES" ] && extra=(--result="$RES")
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution 960x540 --write-movie "$OUT" --fixed-fps 60 --path "$W/engine" res://kernel/host/host.tscn -- worker --mode=play --pack="$PACK" --frames="$FR" --devices="$DEV" "${extra[@]}"
echo "winplay exit $?"
