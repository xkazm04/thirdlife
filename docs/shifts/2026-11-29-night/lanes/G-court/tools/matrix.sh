#!/bin/bash
# matrix.sh [seeds] [hand] [par, default 3; through slot.sh with k = par]: the mechanic matrix by ablation, on a copy of the house pack whose manifest names only the
# matrix cells (the house manifest stays lean for the gate). Cells: the full hand, the hand without one verb, the hand with
# one verb only (moving is always there); level PRO.
W=/c/Users/kazda/kiro/third-life/.claude/worktrees/d29-court; M=$W/.tl/court/matrix; seeds=${1:-12}; hand=${2:-regular}
rm -rf $M; mkdir -p $M; cp -r $W/engine/packs/half_court/{pack.json,scripts,data,tests} $M/
cd $M && python - "$hand" <<'PY'
import json,sys,os
hand=sys.argv[1]
verbs=["shoot","pass","steal","shove","jump","turbo","dunk","call"]
cells=[]
def cell(name,body):
    n=f"tests/bot_ladder_{name}_{hand}.gd"
    open(n,"w").write('extends "support/pilot.gd"\n\nfunc _init() -> void:\n\tlevel = 1\n\thand_profile = "%s"\n%s' % (hand, body))
    cells.append(n)
cell("full","")
for v in verbs:
    cell("no-"+v, '\tverbs["%s"] = false\n' % v)
for v in ["shoot","pass","steal","shove","jump","dunk"]:
    body="".join('\tverbs["%s"] = %s\n' % (k, "true" if k==v or (v in ("shove","dunk") and k=="turbo") else "false") for k in verbs)
    cell("only-"+v, body)
p=json.load(open("pack.json")); p["tests"]=cells; json.dump(p,open("pack.json","w"),indent=2)
PY
cd $W && node devx/bin/tl.mjs ladder --pack $M --seeds $seeds --par ${3:-3}
