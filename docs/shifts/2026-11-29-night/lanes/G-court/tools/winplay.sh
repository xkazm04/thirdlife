#!/bin/bash
# G-court: a pack PLAYED in a window through raw key events (--devices), filmed by the engine's movie writer, under the shared window lock.
#   winplay.sh <pack dir> <devices.json> <frames> <out.mp4> [seed]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-court
pack="$1"; dev="$2"; nfr="$3"; out="$4"; seed="${5:-1}"
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
RAW=$W/.tl/court/raw; mkdir -p "$RAW"
name="$(basename "${out%.mp4}")"; avi="$RAW/$name.avi"; rm -f "$avi"
bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-27-night/tools/room.sh --wait
d="$(cygpath -u "${TEMP:-/tmp}")"; LD="$d/thirdlife_window.lock"
while ! mkdir "$LD" 2>/dev/null; do h="$(cat "$LD/pid" 2>/dev/null)"; if [ -n "$h" ] && ! kill -0 "$h" 2>/dev/null && ! tasklist //FI "PID eq ${h#win:}" //NH 2>/dev/null | grep -q " ${h#win:} "; then rm -rf "$LD"; continue; fi; sleep 2; done
echo $$ > "$LD/pid"; trap 'rm -rf "$LD"' EXIT
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution 1280x720 --rendering-driver d3d12 --fixed-fps 60 --write-movie "$avi" --path $W/engine --quit-after "$((nfr + 30))" res://kernel/host/host.tscn -- worker --mode=play "--pack=$(cygpath -m "$pack")" "--seed=$seed" "--frames=$nfr" "--devices=$(cygpath -m "$dev")" "--record=$RAW/$name.input.json" > "$RAW/$name.log" 2>&1
rm -rf "$LD"; trap - EXIT
[ -s "$avi" ] || { echo "FAIL no movie"; tail -5 "$RAW/$name.log"; exit 1; }
ffmpeg -y -loglevel error -i "$avi" -vf scale=960:-2 -c:v libx264 -pix_fmt yuv420p -crf 30 -r 30 "$out" || exit 1
ffmpeg -y -loglevel error -i "$avi" -vf "fps=1/4,scale=480:270,tile=4x4" -frames:v 1 -update 1 "${out%.mp4}_sheet.jpg"
rm -f "$avi"; echo "clip $out"; grep -c "SCRIPT ERROR" "$RAW/$name.log" | sed 's/^/script errors: /'
