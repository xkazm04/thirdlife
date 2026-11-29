#!/bin/bash
# slot.sh: the machine-wide Godot budget for the night of 29 Nov (the owner, 23:10: keep CPU under 70 %; ~20 Godots froze the PC).
#   bash slot.sh <k> <lane> -- <command...>   waits for k free slots of SLOTS (default 8, one Godot each) AND machine CPU
#                                             under 60 %, runs the command, frees the slots when it ends (even on error).
#   bash slot.sh status                       who holds which slot
# A command that starts n Godots at once (tl ladder --par n, a gate step) asks for k = n. Never more than 3 per lane.
# Slots are directories under .tl/slots (mkdir is atomic); a slot whose holder process is gone is taken back.
SLOTS=${SLOTS:-5}; CPU_MAX=${SLOT_CPU_MAX:-50}; ROOT=C:/Users/kazda/kiro/third-life/.tl/slots; mkdir -p $ROOT
cpu() { powershell -NoProfile -c "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average" | tr -dc 0-9; }
alive() { local o; o=$(tasklist //FI "PID eq $1" 2>/dev/null); [ -z "$o" ] && return 0; ! echo "$o" | grep -q "^INFO: No tasks"; }   # dead only when tasklist says so (a slow or failed tasklist under load once reaped live claims)
reap() { for s in $ROOT/s*; do [ -d "$s" ] || continue; p=$(cat $s/pid 2>/dev/null); [ -n "$p" ] && ! alive "$p" && rm -rf "$s"; done; }
if [ "$1" = status ]; then reap; for s in $ROOT/s*; do [ -d "$s" ] && echo "$(basename $s) $(cat $s/who 2>/dev/null)"; done; echo "cpu $(cpu)%"; exit 0; fi
K=$1; LANE=$2; shift 2; [ "$1" = "--" ] && shift
[ "$K" -ge 1 ] && [ "$K" -le 3 ] || { echo "slot.sh: k must be 1-3"; exit 2; }
WINPID=$(cat /proc/$$/winpid); HELD=()
release() { for s in "${HELD[@]}"; do rm -rf "$s"; done; }
trap release EXIT INT TERM
while :; do
  reap; HELD=()
  for i in $(seq 1 $SLOTS); do [ ${#HELD[@]} -ge $K ] && break; if mkdir $ROOT/s$i 2>/dev/null; then echo $WINPID > $ROOT/s$i/pid; echo "$LANE $(date +%H:%M) $*" | cut -c1-120 > $ROOT/s$i/who; HELD+=($ROOT/s$i); fi; done
  if [ ${#HELD[@]} -ge $K ] && [ "$(cpu)" -lt "$CPU_MAX" ]; then break; fi
  release; HELD=(); sleep $((20 + RANDOM % 20))
done
"$@"
