#!/bin/bash
# land.sh <lane> "<subject>": commit a lane's round in its own tree (every changed path of that tree: lane trees hold
# only the lane's work), save REPORT.txt as REPORT.md, then merge the branch into main in the primary checkout.
set -e
L=$1; MSG=$2; R=C:/Users/kazda/kiro/third-life; T=$R/.claude/worktrees/n1205-$L; D=docs/shifts/2026-12-05-night/lanes/$L
[ -n "$L" ] && [ -n "$MSG" ] || { echo "usage: land.sh <lane> <subject>"; exit 2; }
[ "$(git -C "$R" branch --show-current)" = main ] || { echo "primary checkout is not on main"; exit 1; }
[ -f "$T/$D/REPORT.txt" ] && cp "$T/$D/REPORT.txt" "$T/$D/REPORT.md"
git -C "$T" status --porcelain=v1 -z | while IFS= read -r -d '' e; do p=${e:3}; git -C "$T" add -- "$p"; done
git -C "$T" diff --cached --quiet && { echo "nothing to commit in $L"; } || git -C "$T" commit -q -m "$MSG

Night of 5 Dec, lane $L (docs/shifts/2026-12-05-night/lanes/$L/REPORT.md).

Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>"
git -C "$R" merge --no-ff -q -m "Merge n1205-$L: $MSG

Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>" "n1205-$L"
echo "landed $L: $(git -C "$R" log --oneline -1)"
