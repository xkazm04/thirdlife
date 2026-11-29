#!/bin/bash
# G-robot: the packs step's verbs for robot_soccer alone (lint, smoke, every manifest test, invariants), one line each.
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot
P=$W/engine/packs/robot_soccer
OUT=$W/.tl/robot/packgate; mkdir -p $OUT
cd $W
run() { local name="$1"; shift; TL_QUIET=1 bash engine/tools/tl.sh "$@" --pack=$P > $OUT/$name.log 2>&1; local c=$?
  local line; line=$(tail -1 $OUT/$name.log | cut -c1-200); echo "$name exit=$c $(echo "$line" | grep -o '"ok":[a-z]*' | head -1) $(grep -o '"summary":"[^"]*"' $OUT/$name.log | head -1 | cut -c1-160)"; }
run lint lint
run smoke smoke
for t in $(python -c "import json;print(' '.join(json.load(open('$P/pack.json'))['tests']))"); do run "$(basename $t .gd)" bot --test=$t; done
run invariants invariants
