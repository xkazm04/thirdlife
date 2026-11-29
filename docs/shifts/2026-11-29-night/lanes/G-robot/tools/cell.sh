#!/bin/bash
# G-robot: one ladder cell on the ladder copy (tools/ladder.sh makes it), its metrics printed. cell.sh <level_hand> [seed]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot; C=$W/.tl/robot/ladderpack
cd $W && TL_QUIET=1 bash engine/tools/tl.sh bot --pack=$C --test=tests/bot_ladder_$1.gd --seed=${2:-1} --frames=36000 2>/dev/null | tail -1 | python -c "
import json,sys; d=json.loads(sys.stdin.read()); r=d.get('bot',{}).get('result',{}); m=r.get('metrics',{})
print('$1 seed ${2:-1}:', r.get('summary','')[:200]); print('  bots side', m.get('verbs_bots_side'), 'his side', m.get('verbs_his_side')); print('  boost', m.get('boost_frames'), 'pressure mean', m.get('pressure_frames_mean'), 'n', m.get('pressures'))"
