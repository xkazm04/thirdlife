# WP-10-01 (2 Dec 2026): the screen census (ui/census/census_case.gd, headless). Every 2D screen a player of the exe can
# reach (ui/census/screens.gd: the menu, the Dungeons list, the results card, 16 Create screens from the fixture logs) is
# built at 1280x720 and at 1920x1080 and judged (ui/census/census.gd). Each verdict covers both sizes and passes when the
# count is at or under ui/census/baseline.json's (the counts of day 1; they may only go down):
#   ui.census.small          texts drawn under 16 px at 720 lines (24 at 1080)
#   ui.census.focus          buttons a mouse can press that cannot take keyboard focus
#   ui.census.outside        texts not inside the window
#   ui.census.overlap        two texts (neither inside the other) sharing more than a quarter of the smaller
#   ui.census.default_focus  screens that open with nothing a person acts on holding the focus
# The full lists are in $OUT/ui_census/<size>.json. A missing line, a missing trailer or a script error is a FAIL.
uc_names="ui.census.small ui.census.focus ui.census.outside ui.census.overlap ui.census.default_focus"
uc_wanted=0
for uc_n in $uc_names; do if [ -z "$FILTER" ] || [[ "$uc_n" == *"$FILTER"* ]]; then uc_wanted=1; fi; done
if [ "$uc_wanted" = 1 ]; then
  uc_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  uc_engine="$(cd "$HERE/.." && pwd)"
  mkdir -p "$OUT/ui_census"; uc_dir="$OUT/ui_census"
  command -v cygpath >/dev/null 2>&1 && { uc_engine="$(cygpath -m "$uc_engine")"; uc_dir="$(cygpath -m "$uc_dir")"; }
  declare -A uc_out=()
  for uc_v in 1280x720 1920x1080; do
    uc_out[$uc_v]="$(MSYS_NO_PATHCONV=1 timeout 300 "$uc_godot" --headless --path "$uc_engine" --script res://ui/census/census_case.gd -- "--view=$uc_v" "--out=$uc_dir/$uc_v.json" 2>&1 | tr -d '\015')"
  done
  for uc_n in $uc_names; do
    if [ -n "$FILTER" ] && [[ "$uc_n" != *"$FILTER"* ]]; then continue; fi
    uc_why=""; uc_note=""
    for uc_v in 1280x720 1920x1080; do
      uc_o="${uc_out[$uc_v]}"
      uc_pass="$(echo "$uc_o" | grep -a "^PASS $uc_n " | head -1)"
      uc_fail="$(echo "$uc_o" | grep -a "^FAIL $uc_n\|^FAIL ui.census.baseline\|^FAIL ui.census.screens" | head -1)"
      uc_trailer="$(echo "$uc_o" | grep -a '^\[census\] [0-9]* passed, [0-9]* failed' | tail -1)"
      if [ -n "$uc_fail" ]; then uc_why="${uc_why:+$uc_why; }${uc_fail#FAIL }"
      elif [ -z "$uc_pass" ]; then uc_why="${uc_why:+$uc_why; }no PASS $uc_n line at $uc_v (${uc_trailer:-no trailer: the run stopped})"
      elif echo "$uc_o" | grep -aq 'SCRIPT ERROR'; then uc_why="${uc_why:+$uc_why; }script error at $uc_v: $(echo "$uc_o" | grep -a 'SCRIPT ERROR' | head -1)"
      elif [ -z "$uc_trailer" ]; then uc_why="${uc_why:+$uc_why; }no trailer at $uc_v: the run stopped"
      else uc_note="${uc_note:+$uc_note; }$(echo "$uc_pass" | sed 's/^PASS [^ ]*  (//; s/)$//')"
      fi
    done
    verdict "$uc_n" "$uc_why" "$uc_note"
  done
fi
