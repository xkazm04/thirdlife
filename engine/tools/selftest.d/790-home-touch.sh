# Toybox A2 + B8 (14 Dec 2026): every touch in the Home lands (kernel/world/build/touch_answer.gd through the Home's
# voice, kernel/world/home/home_voice.gd): a placed block's copy drops and pops while its cell is masked, first picture
# and first sound <= 2 frames after the press; a drag climbs the major scale; remove, undo, pieces, a big batch answered
# once, a hard landing; build.json byte-equal with the answers on and off; a load answers nothing; played and culled
# voices counted apart (kernel/world/build/touch_case.gd). Frames, not wall clock; the final marker is required.
home_touch_cases=(home.touch.place home.touch.drag home.touch.remove home.touch.pieces home.touch.batch home.touch.land home.touch.voice home.touch.same)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_touch_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_touch_cases[*]}" == *"$FILTER"* ]]; then
  home_touch_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_touch_engine="$(cygpath -am "$home_touch_engine")"
  home_touch_log="$OUT/home-touch.log"
  home_touch_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 3000 --path "$home_touch_engine" \
    --script res://kernel/world/build/touch_case.gd >"$home_touch_log" 2>&1 || home_touch_rc=$?
  for home_touch_case in "${home_touch_cases[@]}"; do
    home_touch_name="${home_touch_case#home.}"
    home_touch_line="$(tr -d '\r' <"$home_touch_log" | grep -F "HOME $home_touch_name " | head -1)"
    why=""
    if [ "$home_touch_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_touch_log"; then
      why="stopped run (Godot exit $home_touch_rc), ${home_touch_line:-missing $home_touch_case}; see $home_touch_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_touch_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_touch_log")"
    elif [[ "$home_touch_line" != "HOME $home_touch_name ok "* ]]; then
      why="${home_touch_line:-missing HOME $home_touch_name verdict}"
    fi
    verdict "$home_touch_case" "$why" "${home_touch_line#HOME "$home_touch_name" ok }"
  done
  if [ -n "${home_touch_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_touch_cases[@]}" ] && tr -d '\r' <"$home_touch_log" | grep -qx 'HOME touch ok'; then
      echo "HOME touch ok"
    else
      echo "HOME touch fail ($pass passed, $fail failed; see $home_touch_log)"
    fi
  fi
fi
