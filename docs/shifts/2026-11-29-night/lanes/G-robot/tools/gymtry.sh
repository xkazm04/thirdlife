#!/bin/bash
# G-robot: the gym on a variant of the tuned rows (tools/<rows>.json + key=value overrides), printing the measured rows.
#   gymtry.sh <rows.json> 'game.skater.speed=7.6' ...   (writes the pack's cartridges: re-run make_cart.py to restore)
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot; L=$W/docs/shifts/2026-11-29-night/lanes/G-robot
rows="$1"; shift
python - "$rows" "$@" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for kv in sys.argv[2:]:
    k, v = kv.split("=", 1); d[k] = json.loads(v)
json.dump(d, open("C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot/.tl/robot/try_rows.json", "w"))
PY
cd $W && python -I $L/tools/make_cart.py .tl/robot/try_rows.json engine/packs/robot_soccer/data/robot.soccer.cartridge.json engine/packs/robot_soccer/data/robot.gym.cartridge.json > /dev/null
timeout 300 bash engine/tools/tl.sh bot --pack=engine/packs/robot_soccer --test=tests/bot_gym.gd --frames=6000 2>&1 | tail -1 > .tl/robot/gymtry.json
python -c "
import json;d=json.loads(open('$W/.tl/robot/gymtry.json').read())
r=d['bot']['result']; m=r['metrics']['rows']; print('$*'); print(' ', r['summary'][:200])
print('  run', m['run']); print('  stopS', m.get('stop_S'), 'turn', m.get('turn')); print('  boost', m.get('boost')); print('  coast', m.get('coast'))"
