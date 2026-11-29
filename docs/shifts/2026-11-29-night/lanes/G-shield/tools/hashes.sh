#!/bin/bash
# G-shield: every bot of a pack headless, one line each: <test> <ok> <state_hash>. Used to show a rig change leaves a
# pack's hashes as they were (run before and after, diff the two files).
#   hashes.sh <pack dir> <out file>
W="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
P="$1"; OUT="$2"; : > "$OUT"
for t in $(node -e "for (const t of require('$(cygpath -am "$P")/pack.json').tests) console.log(t)"); do
  line="$(TL_QUIET=1 bash "$W/engine/tools/tl.sh" bot --pack="$P" --test="$t" 2>/dev/null | tail -n 1 | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{try{const r=JSON.parse(s);console.log(r.ok+' '+(r.metrics&&r.metrics.state_hash))}catch(e){console.log('noreport -')}})")"
  echo "$t $line" >> "$OUT"
done
echo "done $(wc -l < "$OUT") tests"
