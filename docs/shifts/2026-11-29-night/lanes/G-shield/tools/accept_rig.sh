#!/bin/bash
# G-shield: the Director's acceptance of the rig opt-ins, in order, one log: the duel's hashes against the baseline taken
# with the rigs as on main, the rig. and kit. selftest blocks, then tl check --tier full --only world,packs.
#   accept_rig.sh <baseline hashes file> <out dir>
W="$(cd "$(dirname "$0")/../../../../../.." && pwd)"; T="$(dirname "$0")"
BASE="$1"; OUT="$2"; mkdir -p "$OUT"
bash "$T/hashes.sh" "$W/engine/packs/duel" "$OUT/duel_after.txt"
if diff "$BASE" "$OUT/duel_after.txt" > "$OUT/duel.diff"; then echo "PASS duel: $(wc -l < "$OUT/duel_after.txt") tests, every hash as before"; else echo "FAIL duel hashes differ (see duel.diff)"; fi
for f in rig. kit. shield.; do TL_SELFTEST_DIR="$(cygpath -m "$OUT/st")" bash "$W/engine/tools/selftest.sh" "$f" > "$OUT/st_$f.log" 2>&1; echo "selftest $f exit $?: $(tail -1 "$OUT/st_$f.log")"; done
cd "$W" && node devx/bin/tl.mjs check --tier full --only world,packs > "$OUT/gate.log" 2>&1; echo "gate world,packs exit $?"
grep -v '^{' "$OUT/gate.log" | tail -15
echo "accept done"
