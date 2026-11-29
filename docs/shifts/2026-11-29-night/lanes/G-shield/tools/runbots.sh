#!/bin/bash
# G-shield: run bot tests of the shield_wall pack headless, one line each: PASS/FAIL <test> <summary>.
#   runbots.sh <glob under tests/, e.g. 'bot_contact_*'> [seed]
W="$(cd "$(dirname "$0")/../../../../../.." && pwd)"
P="$W/engine/packs/shield_wall"; SEED="${2:-1}"
n=0; ok=0
for t in "$P"/tests/$1.gd; do
  b="$(basename "$t")"; n=$((n+1))
  out="$(TL_QUIET=1 bash "$W/engine/tools/tl.sh" bot --pack="$P" --test="tests/$b" --seed="$SEED" 2>/dev/null | tail -n 1)"
  line="$(printf '%s' "$out" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{try{const r=JSON.parse(s);const res=(r.bot&&r.bot.result)||r.result||{};console.log((r.ok?'PASS':'FAIL')+' '+process.argv[1]+' '+(res.summary||'')+(r.ok?'':' '+JSON.stringify(r.errors||[]).slice(0,300)))}catch(e){console.log('FAIL '+process.argv[1]+' no report')}})" "$b")"
  echo "$line"; case "$line" in PASS*) ok=$((ok+1));; esac
done
echo "found $n completed-pass $ok"
