#!/bin/bash
# run.sh <test name> <seed> <frames> [pack dir]: one bot run, a short summary
W=/c/Users/kazda/kiro/third-life/.claude/worktrees/d29-court; P=${4:-$W/engine/packs/half_court}
out=$W/.tl/court/runs/$1_s$2.json
# a ladder cell is not in the house manifest: run it on a copy whose manifest names every cell
case "$1" in bot_ladder_*) if [ -z "$4" ]; then O=$W/.tl/court/one_$$; rm -rf $O; mkdir -p $O; cp -r $P/{pack.json,scripts,data,tests} $O/
  (cd $O && python -c "
import json,glob,os
p=json.load(open('pack.json')); p['tests']=sorted('tests/'+os.path.basename(f) for f in glob.glob('tests/bot_ladder_*.gd')); json.dump(p,open('pack.json','w'),indent=2)"); P=$O; fi;; esac
cd $W; TL_QUIET=1 bash engine/tools/tl.sh bot --pack=$P --test=tests/$1.gd --seed=$2 --frames=$3 > $out 2>&1
python - "$out" <<'PY'
import json,sys
txt=open(sys.argv[1]).read().strip().split('\n')[-1]
r=json.loads(txt)
print(r['outcome'], r.get('frames'), (r.get('metrics') or {}).get('state_hash','')[:16])
for c in r['checks']:
    if not c['ok']: print(' ', c['id'], c.get('detail','')[:200])
for e in r['errors'][:8]: print('  E', e.get('file'), e.get('line'), e['message'][:300])
res=(r.get('bot') or {}).get('result') or {}
print(res.get('summary'))
PY
