#!/bin/bash
# G-kart: tl ladder on a copy of bumper_kart_football whose manifest names the ladder and ablation cells (the house
# manifest does not: the gate would play 23 more matches). ladder.sh <seeds> <par> [cells, comma-separated]
#   cells: <level>_<hand> (rookie|pro|allstar x idle|newcomer|regular|sharp|perfect) and abl<cell>_regular (1 v 1 ablation)
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-kart
C=$W/.tl/kart/ladderpack
rm -rf $C; mkdir -p $W/.tl/kart; cp -r $W/engine/packs/bumper_kart_football $C
python - "$C" <<'PY'
import json, os, sys
c = sys.argv[1]; m = json.load(open(c + "/pack.json"))
m["tests"] = sorted("tests/" + f for f in os.listdir(c + "/tests") if f.startswith("bot_ladder_") and f.endswith(".gd"))
json.dump(m, open(c + "/pack.json", "w"), indent=2)
PY
[ "$1" = copy ] && exit 0
cd $W && bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh "$2" kart -- node devx/bin/tl.mjs ladder --pack $C --seeds "$1" --par "$2" ${3:+--cells $3}
