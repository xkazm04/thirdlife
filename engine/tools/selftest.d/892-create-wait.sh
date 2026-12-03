# WP-10-06 (2 Dec 2026): Create's waits say what is happening (ui/create/create_wait.gd), headless, a fixed clock, the
# fixture logs; nothing is started.
#   create.wait.design   the design room's step in words as its runs finish (c13 cut at 2..7 events), and LeaveLine
#   create.wait.build    c5: ProgressLine "1 of 5 parts built", EtaLine (the designer's guess, the time so far), LeaveLine
#   create.wait.pause    a budget pause in a person's words, no digit run of the log on screen
#   create.wait.launch   while the game Play started runs, Play is disabled and says so; a poll after it ends gives it back
#   create.wait.door     no Foreman on this computer: DoorLine, GO disabled, pressing it starts nothing
# Each is a PASS line of ui/create/create_wait_case.gd; a missing line or a stopped run is a FAIL.
cw_names="create.wait.design create.wait.build create.wait.pause create.wait.launch create.wait.door"
cw_wanted=0
for cw_n in $cw_names; do if [ -z "$FILTER" ] || [[ "$cw_n" == *"$FILTER"* ]]; then cw_wanted=1; fi; done
if [ "$cw_wanted" = 1 ]; then
  cw_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  cw_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && cw_engine="$(cygpath -m "$cw_engine")"
  cw_out="$(MSYS_NO_PATHCONV=1 timeout 120 "$cw_godot" --headless --path "$cw_engine" --script res://ui/create/create_wait_case.gd 2>&1 | tr -d '\015')"
  cw_trailer="$(echo "$cw_out" | grep -a '^\[create-wait\] [0-9]* passed, [0-9]* failed' | tail -1)"
  for cw_n in $cw_names; do
    if [ -n "$FILTER" ] && [[ "$cw_n" != *"$FILTER"* ]]; then continue; fi
    cw_pass="$(echo "$cw_out" | grep -ac "^PASS $cw_n")"
    cw_fail="$(echo "$cw_out" | grep -a "^FAIL $cw_n" | head -1)"
    cw_why=""
    if [ -n "$cw_fail" ]; then cw_why="${cw_fail#FAIL }"
    elif [ "$cw_pass" = 0 ]; then cw_why="no PASS $cw_n line (${cw_trailer:-no trailer: the run stopped}; $(echo "$cw_out" | grep -a -m1 'SCRIPT ERROR' | cut -c1-200))"
    elif echo "$cw_out" | grep -aq 'SCRIPT ERROR'; then cw_why="script error: $(echo "$cw_out" | grep -a 'SCRIPT ERROR' | head -1)"
    elif [ -z "$cw_trailer" ]; then cw_why="no trailer line: the run stopped"
    fi
    verdict "$cw_n" "$cw_why" "$cw_pass checks"
  done
fi
