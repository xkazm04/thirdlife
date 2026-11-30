#!/bin/bash
# G-plane: one ladder cell on a ladder copy (tools/ladder.sh makes it), through the governor; its summary printed. cell.sh <level_hand> [seed] [copy]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-plane; C=${3:-$W/.tl/plane/ladderpack}
cd $W && TL_QUIET=1 bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh 1 plane -- bash engine/tools/tl.sh bot --pack=$C --test=tests/bot_ladder_$1.gd --seed=${2:-1} 2>/dev/null | tail -1 | python -c "
import json,sys; d=json.loads(sys.stdin.read()); r=d.get('bot',{}).get('result',{}); m=r.get('metrics',{})
print('$1 seed ${2:-1}:', r.get('summary','')[:400]); print('  rounds_s', m.get('rounds_s'), 'presses', m.get('presses'), 'in frame', round(m.get('in_frame_share',0),2))"
