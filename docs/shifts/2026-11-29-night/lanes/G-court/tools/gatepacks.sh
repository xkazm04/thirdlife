#!/bin/bash
# gatepacks.sh: the gate's packs step on the house game alone (TL_GATE_PACKS_DIR = a root holding only a copy of it)
W=/c/Users/kazda/kiro/third-life/.claude/worktrees/d29-court; R=$W/.tl/court/gateroot
rm -rf $R; mkdir -p $R/half_court; cp -r $W/engine/packs/half_court/{pack.json,README.md,scripts,data,tests} $R/half_court/
cd $W && TL_GATE_PACKS_DIR="$(cygpath -w $R)" node devx/bin/tl.mjs check --tier full --only packs 2>&1 | grep -E "PASS|FAIL|NOT RUN|tl.devx" | cut -c1-400
