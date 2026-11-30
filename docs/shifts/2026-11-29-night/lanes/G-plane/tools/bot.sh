#!/bin/bash
# G-plane: one bot of the house game through the governor, its summary and metrics printed. bot.sh <test.gd> [frames] [seed] [pack]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-plane
T=$1; FR=${2:-6000}; SD=${3:-1}; P=${4:-$W/engine/packs/biplane_duel}
O=$W/.tl/plane/bot_$(basename $T .gd)_$SD.json
cd $W && bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh 1 plane -- bash engine/tools/tl.sh bot --pack=$P --test=tests/$T --frames=$FR --seed=$SD > $O.log 2>&1
grep -i "SCRIPT ERROR\|Parse Error\|ERROR:" $O.log | head -8
tail -1 $O.log > $O
python -c "
import json,sys; d=json.loads(open('$O').read()); b=d.get('bot',{}); r=b.get('result',{})
print('ok' if d.get('ok') else 'FAIL', d.get('outcome'), 'frames', d.get('frames'))
print(' ', r.get('summary','')[:900])
m=r.get('metrics',{}); print('  metrics', json.dumps(m)[:2500])
for c in d.get('checks',[]):
  if not c['ok']: print('  check', c['id'], c['detail'][:300])
"
