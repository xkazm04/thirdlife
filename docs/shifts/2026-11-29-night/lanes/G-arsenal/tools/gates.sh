#!/bin/bash
# G-arsenal's pack gates, one Godot per governor slot (slot.sh 1), three at a time: lint, smoke, invariants and every
# manifest bot of the house pack, seed 1, through tl.sh on the absolute path. Logs: .tl/gates/<step>.log; prints PASS/FAIL.
R="$(cd "$(dirname "$0")/../../../../../.." && pwd)"; P="$R/engine/packs/arsenal_hockey"; O="$R/.tl/gates"
SLOT=C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh
rm -rf "$O"; mkdir -p "$O"
JOBS=("lint" "smoke" "invariants"); for t in $(node -e 'console.log(require(process.argv[1]).tests.join(" "))' "$(cygpath -m "$P/pack.json")"); do JOBS+=("bot:$t"); done
run() { local j="$1" n; if [[ $j == bot:* ]]; then n=$(basename "${j#bot:}" .gd); bash $SLOT 1 arsenal -- bash "$R/engine/tools/tl.sh" bot --pack="$P" --test="${j#bot:}" --seed=1 > "$O/$n.log" 2>&1
  elif [ "$j" = lint ]; then n=$j; bash $SLOT 1 arsenal -- bash "$R/engine/tools/tl.sh" lint --pack="$P" > "$O/$n.log" 2>&1
  else n=$j; bash $SLOT 1 arsenal -- bash "$R/engine/tools/tl.sh" "$j" --pack="$P" --seed=1 > "$O/$n.log" 2>&1; fi; echo "$? $n" >> "$O/exit.txt"; }
work() { for ((i=$1; i<${#JOBS[@]}; i+=3)); do run "${JOBS[$i]}"; done; }
work 0 & work 1 & work 2 & wait
node "$(dirname "$0")/gates_read.mjs" "$(cygpath -m "$O")"
echo "found ${#JOBS[@]} completed $(wc -l < "$O/exit.txt")"
