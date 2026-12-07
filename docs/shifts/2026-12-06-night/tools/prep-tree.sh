#!/bin/bash
# prep-tree.sh <lane>: cut .claude/worktrees/n1206-<lane> from main and make it able to run the full gate
# (spark config ## Gates: foreman npm ci + build, both marble-run site jobs as plain copies, rink binaries by content,
# the class cache). Godot runs through the night's governor.
set -e
L=$1; R=C:/Users/kazda/kiro/third-life; T=$R/.claude/worktrees/n1206-$L; S=$R/docs/shifts/2026-12-06-night/tools
[ -n "$L" ] || { echo "usage: prep-tree.sh <lane>"; exit 2; }
if [ ! -d "$T" ]; then git -C "$R" worktree add -q "$T" -b "n1206-$L" main; fi
mkdir -p "$T/site" "$T/.tl"
for j in marble-run-three-marbles-20261110-1 marble-run-three-marbles-20261110-2; do
  [ -d "$T/site/$j" ] || cp -r "$R/site/$j" "$T/site/$j"
done
cp -rn "$R/engine/cores/rink/bin/." "$T/engine/cores/rink/bin/"
[ -d "$R/engine/cores/rink/lab/bin" ] && mkdir -p "$T/engine/cores/rink/lab/bin" && cp -rn "$R/engine/cores/rink/lab/bin/." "$T/engine/cores/rink/lab/bin/"
for d in godot-cpp rink-api; do [ -d "$T/.tl/$d" ] || cp -r "$R/.tl/$d" "$T/.tl/$d"; done   # block 804 rink.recipe.one_tree needs both (night of 6 Dec)
( cd "$T/foreman" && npm ci --no-audit --no-fund --loglevel=error && npm run -s build )
G=$(node "$T/devx/bin/tl.mjs" doctor 2>/dev/null | grep -e '^PASS  godot' | awk '{print $NF}')
bash "$S/slot.sh" 1 "prep-$L" -- "$G" --headless --path "$T/engine" --import > "$T/.tl/import.log" 2>&1 || echo "import exit $? (see $T/.tl/import.log)"
echo "prepped $T on $(git -C "$T" rev-parse --short HEAD) godot=$G"
