#!/bin/bash
# G-arsenal's ladder: the house pack copied to .tl/ladder/<name> with a manifest that names the 15 ladder cells
# (tests/bot_ladder_<level>_<hand>.gd, kept out of the house pack's manifest), then `tl ladder` there.
#   bash docs/shifts/2026-11-29-night/lanes/G-arsenal/tools/ladder.sh [pack dir, default engine/packs/arsenal_hockey] [seeds 10] [par 3]
R="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
SRC="${1:-$R/engine/packs/arsenal_hockey}"; SEEDS="${2:-10}"; PAR="${3:-3}"
NAME="$(basename "$SRC")"; DST="$R/.tl/ladder/$NAME"
rm -rf "$DST"; mkdir -p "$(dirname "$DST")"; cp -r "$SRC" "$DST"
[ -f "$DST/tests/support/player.gd" ] || cp "$R/engine/packs/arsenal_hockey/tests/support/player.gd" "$DST/tests/support/player.gd"
for f in "$R"/engine/packs/arsenal_hockey/tests/bot_ladder_*.gd; do [ -f "$DST/tests/$(basename "$f")" ] || cp "$f" "$DST/tests/"; done
node -e '
const f = process.argv[1], j = require(f);
j.tests = ["tests/bot_skin.gd"].filter((t) => j.tests.includes(t));
for (const l of ["rookie", "pro", "all_star"]) for (const h of ["idle", "newcomer", "regular", "sharp", "perfect"]) j.tests.push(`tests/bot_ladder_${l}_${h}.gd`);
require("fs").writeFileSync(f, JSON.stringify(j, null, 2));' "$(cygpath -m "$DST/pack.json" 2>/dev/null || echo "$DST/pack.json")"
cd "$R" && node devx/bin/tl.mjs ladder --pack "$DST" --seeds "$SEEDS" --par "$PAR"
