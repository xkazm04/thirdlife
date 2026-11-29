#!/bin/bash
# G-shield: one bot run of a pack in a WINDOW (not headless), filmed with Movie Maker: the hand presses through the
# pack's declared actions as in a headless run, but the frames are the drawn game. Takes the machine's window lock.
#   winbot.sh <pack dir> <test> <seed> <frames> <out.avi> [WxH]
W="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
E="$(cygpath -m "$W/engine")"
PACK="$(cygpath -am "$1")"; T="$2"; SEED="$3"; FR="$4"; OUT="$(cygpath -am "$5")"; WH="${6:-1280x720}"
d="$(cygpath -u "${TEMP:-/tmp}")"; LK="$d/thirdlife_window.lock"
while ! mkdir "$LK" 2>/dev/null; do h="$(cat "$LK/pid" 2>/dev/null)"; if [ -n "$h" ] && ! kill -0 "$h" 2>/dev/null; then rm -rf "$LK"; continue; fi; sleep 2; done
echo $$ > "$LK/pid"; trap 'rm -rf "$LK"' EXIT
REP="$(cygpath -am "${5%.avi}.report.json")"
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution "$WH" --audio-driver Dummy --fixed-fps 60 --write-movie "$OUT" --path "$E" --quit-after "$FR" res://kernel/host/host.tscn -- worker --mode=bot "--pack=$PACK" "--test=$T" "--seed=$SEED" "--frames=$FR" "--report=$REP"
echo "winbot exit $?"
