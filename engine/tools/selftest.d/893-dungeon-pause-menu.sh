# WP-10-04 (night of 5 Dec 2026, kernel 1.33): the dungeon frame's pause card holds the keys, the level and Restart
# (kernel/dungeon/pause_case.gd, headless; two throwaway packs it writes itself). The cases:
#   dungeon.pause_menu.card        rows Resume, Restart, Level, Controls, Leave; the cap reads "Space" (TLHud.set_controls,
#                                  TLInput.caps_of); a pack with neither call has no Level row and no Controls block
#   dungeon.pause_menu.bindings    the action declared again on Enter: the card says "Enter" (live bindings, never fixed text)
#   dungeon.pause_menu.level       Down, Down, Right, Enter: left("restart") with result.start_tap, the pick in the prefs
#                                  file (kernel/dungeon/prefs.gd); a reopen with that start tap plays it within 3 frames
#   dungeon.pause_menu.first_play  a person's first play starts at the easiest level (ctx.offer_levels), else the stored pick
#   dungeon.pause_menu.counted     a counted run gets no tap and reads no prefs (dungeon.hash_alone stays as it is); its
#                                  result line names the controls, the levels and the level
#   dungeon.pause_menu.hud_hidden  WP-10-11: the pack's HUD (its own key lines) is hidden under the frame's card, back at Resume
# A missing line, a missing trailer or a script error is a FAIL.
pm_names="dungeon.pause_menu.card dungeon.pause_menu.bindings dungeon.pause_menu.level dungeon.pause_menu.first_play dungeon.pause_menu.counted dungeon.pause_menu.hud_hidden"
pm_wanted=0
for pm_n in $pm_names; do if [ -z "$FILTER" ] || [[ "$pm_n" == *"$FILTER"* ]]; then pm_wanted=1; fi; done
if [ "$pm_wanted" = 1 ]; then
  pm_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  pm_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && pm_engine="$(cygpath -m "$pm_engine")"
  pm_out="$(MSYS_NO_PATHCONV=1 timeout 300 "$pm_godot" --headless --fixed-fps 60 --path "$pm_engine" --script res://kernel/dungeon/pause_case.gd 2>&1 | tr -d '\015')"
  echo "$pm_out" > "$OUT/dungeon_pause_menu.log"
  pm_trailer="$(echo "$pm_out" | grep -a '^\[pause_case\] [0-9]* passed, [0-9]* failed' | tail -1)"
  pm_err="$(echo "$pm_out" | grep -a 'SCRIPT ERROR' | head -1)"
  for pm_n in $pm_names; do
    if [ -n "$FILTER" ] && [[ "$pm_n" != *"$FILTER"* ]]; then continue; fi
    pm_pass="$(echo "$pm_out" | grep -a "^PASS $pm_n " | head -1)"
    pm_fail="$(echo "$pm_out" | grep -a "^FAIL $pm_n:" | head -1)"
    pm_why=""; pm_note=""
    if [ -n "$pm_fail" ]; then pm_why="${pm_fail#FAIL $pm_n: }"
    elif [ -z "$pm_pass" ]; then pm_why="no PASS line (${pm_trailer:-no trailer: the run stopped}; log $OUT/dungeon_pause_menu.log)"
    elif [ -n "$pm_err" ]; then pm_why="script error: $pm_err"
    elif [ -z "$pm_trailer" ]; then pm_why="no trailer: the run stopped"
    else pm_note="$(echo "$pm_pass" | sed 's/^PASS [^ ]*  (//; s/)$//')"
    fi
    verdict "$pm_n" "$pm_why" "$pm_note"
  done
fi
