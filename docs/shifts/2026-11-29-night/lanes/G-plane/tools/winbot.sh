#!/bin/bash
# G-plane: a bot test played in a WINDOW (the real renderer, the real HUD), filmed at a fixed 60 fps. The person's hand is
# the test's TLHand: it presses the declared keys through ctx.input as a person does. Takes the shared window lock.
#   winbot.sh <pack dir> <tests/x.gd> <frames> <out.avi> [seed]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-plane
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
d="$(cygpath -u "${TEMP:-/tmp}")"; L="$d/thirdlife_window.lock"
while ! mkdir "$L" 2>/dev/null; do
  h="$(cat "$L/pid" 2>/dev/null)"; if [ -n "$h" ] && ! kill -0 "$h" 2>/dev/null && ! tasklist //FI "PID eq ${h#win:}" //NH 2>/dev/null | grep -q " ${h#win:} "; then rm -rf "$L"; continue; fi
  sleep 2
done
echo $$ > "$L/pid"; trap 'rm -rf "$L"' EXIT
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution 960x540 --fixed-fps 60 --write-movie "$4" --path "$W/engine" res://kernel/host/host.tscn -- worker --mode=bot --pack="$1" --test="$2" --frames="$3" --seed="${5:-1}" --result="$W/.tl/plane/winbot.result.json"
echo "winbot exit $?"
