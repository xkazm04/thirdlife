#!/bin/bash
# G-kart: runs.py under the night governor: each Godot run is its own `slot.sh 1 kart` claim, at most <par> (<= 2) at once.
# run.sh <out dir> <seeds> <par> [cell filter]
exec env KART_SLOTS="$3" python C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-kart/docs/shifts/2026-11-29-night/lanes/G-kart/tools/runs.py "$@"
