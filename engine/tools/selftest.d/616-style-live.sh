# Live style (challenge-2026-12-01 style-B): with TL_STYLE_LIVE=1 a saved style file is re-applied in the running
# window or refused with its reason, and an applied hall overlay stays (engine/style/live/live_case.gd, headless with
# the look forced on). Run with TL_STYLE_LIVE unset: the off case sets it itself. A missing STYLELIVE line is a FAIL.
sl_names="style.live.apply style.live.refuse style.live.clamp style.live.palette style.live.poll style.live.off style.live.hall"
sl_wanted=0
for sl_n in $sl_names; do if [ -z "$FILTER" ] || [[ "$sl_n" == *"$FILTER"* ]]; then sl_wanted=1; fi; done
if [ "$sl_wanted" = 1 ]; then
  sl_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  sl_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && sl_engine="$(cygpath -m "$sl_engine")"
  sl_out="$(env -u TL_STYLE_LIVE -u TL_STYLE MSYS_NO_PATHCONV=1 timeout 120 "$sl_godot" --headless --path "$sl_engine" --script res://style/live/live_case.gd 2>&1 | tr -d '\015' | grep -a '^STYLELIVE \|SCRIPT ERROR\|Parse Error')"
  for sl_n in $sl_names; do
    sl_w="${sl_n#style.live.}"
    sl_line="$(echo "$sl_out" | grep -a "^STYLELIVE $sl_w " | head -1)"
    sl_why=""
    if [ -z "$sl_line" ]; then sl_why="no STYLELIVE $sl_w line (${sl_out:0:200})"
    elif [[ "$sl_line" != "STYLELIVE $sl_w ok"* ]]; then sl_why="${sl_line#STYLELIVE $sl_w failed }"
    elif echo "$sl_out" | grep -aq 'SCRIPT ERROR\|Parse Error'; then sl_why="script error: $(echo "$sl_out" | grep -a 'SCRIPT ERROR\|Parse Error' | head -1)"; fi
    verdict "$sl_n" "$sl_why" "${sl_line#STYLELIVE $sl_w ok }"
  done
fi
