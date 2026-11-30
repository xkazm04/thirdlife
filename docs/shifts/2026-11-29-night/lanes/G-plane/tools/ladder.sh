#!/bin/bash
# G-plane: tl ladder on a copy of biplane_duel whose manifest names the ladder cells (the house manifest does not: the gate
# would play 15 more matches). ladder.sh <seeds> <par> [cells]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-plane
C=${LADDER_COPY:-$W/.tl/plane/ladderpack}
rm -rf $C; cp -r ${LADDER_SRC:-$W/engine/packs/biplane_duel} $C
python - "$C" <<'PY'
import json, os, sys
c = sys.argv[1]; m = json.load(open(c + "/pack.json"))
m["tests"] = sorted("tests/" + f for f in os.listdir(c + "/tests") if f.startswith("bot_ladder_") and f.endswith(".gd"))
json.dump(m, open(c + "/pack.json", "w"), indent=2)
PY
cd $W && node devx/bin/tl.mjs ladder --pack $C --seeds "$1" --par "$2" ${3:+--cells $3}
