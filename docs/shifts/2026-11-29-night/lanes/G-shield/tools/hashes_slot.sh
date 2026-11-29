#!/bin/bash
# G-shield: hashes.sh with every Godot run through the night's governor (slot.sh 1 per bot).
#   hashes_slot.sh <pack dir> <out file>
W="C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-shield"; S="C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh"
P="$1"; OUT="$2"; : > "$OUT"
for t in $(node -e "for (const t of require('$(cygpath -am "$P")/pack.json').tests) console.log(t)"); do
  line="$(TL_QUIET=1 bash "$S" 1 shield -- bash "$W/engine/tools/tl.sh" bot --pack="$P" --test="$t" 2>/dev/null | tail -n 1 | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{try{const r=JSON.parse(s);console.log(r.ok+' '+(r.metrics&&r.metrics.state_hash))}catch(e){console.log('noreport -')}})")"
  echo "$t $line" >> "$OUT"
done
echo "done $(wc -l < "$OUT") tests"
