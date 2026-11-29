#!/bin/bash
# G-court: a window clip of a pack played by one of its bots (engine movie writer, 60 fps), under the shared window lock.
#   clip.sh <tests/x.gd> <frames> <out.mp4> [seed] [from frame] [pack dir]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-court
test="$1"; nfr="$2"; out="$3"; seed="${4:-1}"; from="${5:-0}"; pack="${6:-$W/engine/packs/half_court}"
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
RAW=$W/.tl/court/raw; mkdir -p "$RAW"
name="$(basename "${out%.mp4}")"; avi="$RAW/$name.avi"; rm -f "$avi"
bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-27-night/tools/room.sh --wait
d="$(cygpath -u "${TEMP:-/tmp}")"; LD="$d/thirdlife_window.lock"
while ! mkdir "$LD" 2>/dev/null; do h="$(cat "$LD/pid" 2>/dev/null)"; if [ -n "$h" ] && ! kill -0 "$h" 2>/dev/null && ! tasklist //FI "PID eq ${h#win:}" //NH 2>/dev/null | grep -q " ${h#win:} "; then rm -rf "$LD"; continue; fi; sleep 2; done
echo $$ > "$LD/pid"; trap 'rm -rf "$LD"' EXIT
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution 1280x720 --rendering-driver d3d12 --fixed-fps 60 --write-movie "$avi" --path $W/engine --quit-after "$((nfr + 30))" res://kernel/host/host.tscn -- worker --mode=bot "--pack=$(cygpath -m "$pack")" "--test=$test" "--seed=$seed" "--frames=$nfr" "--report=$RAW/$name.json" > "$RAW/$name.log" 2>&1
rm -rf "$LD"; trap - EXIT
[ -s "$avi" ] || { echo "FAIL no movie"; tail -5 "$RAW/$name.log"; exit 1; }
ffmpeg -y -loglevel error -ss "$(awk "BEGIN{print $from/60}")" -i "$avi" -vf scale=960:-2 -c:v libx264 -pix_fmt yuv420p -crf 30 -r 30 "$out" || exit 1
ffmpeg -y -loglevel error -i "$out" -vf "fps=1/2,scale=480:270,tile=4x3" -frames:v 1 -update 1 "${out%.mp4}_sheet.jpg"
rm -f "$avi"; echo "clip $out"; grep -c "SCRIPT ERROR" "$RAW/$name.log" | sed 's/^/script errors: /'
