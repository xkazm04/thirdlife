#!/bin/bash
# land.sh <lane> "<subject>": commit a lane's round in its own tree (every changed path of that tree: lane trees hold
# only the lane's work), save REPORT.txt as REPORT.md, then merge the branch into main in the primary checkout.
# Lanes carried over from the night of 5 Dec (look, easy, sound, rivals) keep their n1205-<lane> trees and branches.
set -e
L=$1; MSG=$2; R=C:/Users/kazda/kiro/third-life; D=docs/shifts/2026-12-06-night/lanes/$L
case "$L" in look|easy|sound|rivals) B=n1205-$L;; *) B=n1206-$L;; esac
T=$R/.claude/worktrees/$B
[ -n "$L" ] && [ -n "$MSG" ] || { echo "usage: land.sh <lane> <subject>"; exit 2; }
[ "$(git -C "$R" branch --show-current)" = main ] || { echo "primary checkout is not on main"; exit 1; }
[ "$(git -C "$T" branch --show-current)" = "$B" ] || { echo "$T is not on $B"; exit 1; }
[ -f "$T/$D/REPORT.txt" ] && cp "$T/$D/REPORT.txt" "$T/$D/REPORT.md"
git -C "$T" status --porcelain=v1 -z | while IFS= read -r -d '' e; do p=${e:3}; git -C "$T" add -- "$p"; done
git -C "$T" diff --cached --quiet && { echo "nothing to commit in $L"; } || git -C "$T" commit -q -m "$MSG

Night of 6 Dec, lane $L (docs/shifts/2026-12-06-night/lanes/$L/REPORT.md).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
git -C "$R" merge --no-ff -q -m "Merge $B: $MSG

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" "$B"
echo "landed $L: $(git -C "$R" log --oneline -1)"
