# TLStyleMood (WP-02-03, night of 5 Dec 2026): the light a game is played in (engine/style/day/mood_case.gd, headless, style only).
#   style.mood.names     names() is noon, dawn, dusk, night, hall
#   style.mood.plan      dusk gives t 0.75 and lamp factor 1.7; a clock of 0.68 gives t 0.68; clouds pass through
#   style.mood.refuse    an unknown mood, an unknown option and an option out of range give errors; apply returns false
#   style.mood.headless  apply returns false headless and asked() names the mood
#   style.mood.noon      plan("noon") has t 0.5 and Day.day_look(0.5) equals Day.noon(style) key for key
mood_cases="style.mood.names style.mood.plan style.mood.refuse style.mood.headless style.mood.noon"
mood_want=0
for mood_n in $mood_cases; do if [ -z "$FILTER" ] || [[ "$mood_n" == *"$FILTER"* ]]; then mood_want=1; fi; done
if [ "$mood_want" = 1 ]; then
  mood_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && mood_engine="$(cygpath -m "$mood_engine")"
  mood_out="$(TL_STYLE=crisp MSYS_NO_PATHCONV=1 timeout 120 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" --headless --path "$mood_engine" --script res://style/day/mood_case.gd -- --mode=headless 2>&1 | tr -d '\015')"
  for mood_n in $mood_cases; do
    mood_c="${mood_n#style.mood.}"
    mood_line="$(echo "$mood_out" | grep -a "^MOOD $mood_c " | head -1)"
    mood_why=""
    if echo "$mood_out" | grep -aq 'SCRIPT ERROR\|Parse Error'; then mood_why="$(echo "$mood_out" | grep -a -m1 -A1 'SCRIPT ERROR\|Parse Error' | tr '
' ' ')"
    elif ! echo "$mood_out" | grep -aq '^MOOD DONE'; then mood_why="stopped run: no MOOD DONE (${mood_out:0:200})"
    elif [ -z "$mood_line" ]; then mood_why="no MOOD $mood_c line"
    elif [[ "$mood_line" != "MOOD $mood_c ok "* ]]; then mood_why="${mood_line#MOOD $mood_c }"; fi
    verdict "$mood_n" "$mood_why" "${mood_line#MOOD $mood_c ok }"
  done
fi
