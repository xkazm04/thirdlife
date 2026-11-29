#!/bin/bash
# ladder.sh <tag> [seeds] [cells] [par, default 3; run it through slot.sh with k = par]: tl ladder on a frozen snapshot of the house pack whose manifest names the ladder cells
# (the house manifest leaves them out: the gate stays lean; tl ladder finds cells by the manifest)
W=/c/Users/kazda/kiro/third-life/.claude/worktrees/d29-court; S=$W/.tl/court/snap_$1
rm -rf $S; mkdir -p $S; cp -r $W/engine/packs/half_court/{pack.json,scripts,data,tests} $S/
cd $S && python -c "
import json,glob,os
p=json.load(open('pack.json')); p['tests']=sorted('tests/'+os.path.basename(f) for f in glob.glob('tests/bot_ladder_*.gd')); json.dump(p,open('pack.json','w'),indent=2)"
cd $W && node devx/bin/tl.mjs ladder --pack $S --seeds ${2:-8} --par ${4:-3} ${3:+--cells $3} > $W/.tl/court/runs/ladder_$1.txt 2>&1
echo "exit $?" >> $W/.tl/court/runs/ladder_$1.txt
