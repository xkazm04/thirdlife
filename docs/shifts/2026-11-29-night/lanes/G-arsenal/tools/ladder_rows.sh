#!/bin/bash
# G-arsenal's ladder, one row (level_hand cell) per governor slot: the house pack copied to .tl/ladder/<name> with a manifest
# naming the 15 cells (as ladder.sh), then three workers, each running its cells one at a time as
# `slot.sh 1 arsenal -- tl ladder --cells <cell> --par 1`. Results: .tl/ladder/rows/<cell>.txt; the table: ladder_table.mjs.
#   bash ladder_rows.sh [pack dir] [seeds 6] ["levels", default "rookie pro all_star"]
R="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
SRC="${1:-$R/engine/packs/arsenal_hockey}"; SEEDS="${2:-6}"; LEVELS="${3:-rookie pro all_star}"
SLOT=C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh
NAME="$(basename "$SRC")"; DST="$R/.tl/ladder/$NAME"; OUT="$R/.tl/ladder/rows"
rm -rf "$DST" "$OUT"; mkdir -p "$(dirname "$DST")" "$OUT"; cp -r "$SRC" "$DST"
node -e '
const f = process.argv[1], j = require(f);
j.tests = ["tests/bot_skin.gd"].filter((t) => j.tests.includes(t));
for (const l of ["rookie", "pro", "all_star"]) for (const h of ["idle", "newcomer", "regular", "sharp", "perfect"]) j.tests.push(`tests/bot_ladder_${l}_${h}.gd`);
require("fs").writeFileSync(f, JSON.stringify(j, null, 2));' "$(cygpath -m "$DST/pack.json" 2>/dev/null || echo "$DST/pack.json")"
CELLS=(); for l in $LEVELS; do for h in idle newcomer regular sharp perfect; do CELLS+=("${l}_$h"); done; done
work() { for ((i=$1; i<${#CELLS[@]}; i+=3)); do c=${CELLS[$i]}; (cd "$R" && bash $SLOT 1 arsenal -- node devx/bin/tl.mjs ladder --pack "$DST" --seeds "$SEEDS" --par 1 --cells "$c" > "$OUT/$c.txt" 2>&1); done; }
work 0 & work 1 & work 2 & wait
echo "ladder_rows done $(ls "$OUT" | wc -l) cells"
