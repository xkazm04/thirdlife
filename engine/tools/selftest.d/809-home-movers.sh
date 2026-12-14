# Toybox A3 (14 Dec 2026): builds that move (kernel/world/build/play_movers.gd): the effects `move`, `turn` and `home`
# glide a zone's blocks as a copy with a body; the walker rides a lift 6 m up and steps off, a press holds over his
# head, a drawbridge turns on its hinge, build mode puts every mover home (kernel/world/build/movers_case.gd). Frames,
# not wall clock; the final marker is required.
home_movers_cases=(home.movers.check home.movers.lift home.movers.home home.movers.same home.movers.crush home.movers.turn)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_movers_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_movers_cases[*]}" == *"$FILTER"* ]]; then
  home_movers_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_movers_engine="$(cygpath -am "$home_movers_engine")"
  home_movers_log="$OUT/home-movers.log"
  home_movers_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 12000 --path "$home_movers_engine" \
    --script res://kernel/world/build/movers_case.gd >"$home_movers_log" 2>&1 || home_movers_rc=$?
  for home_movers_case in "${home_movers_cases[@]}"; do
    home_movers_name="${home_movers_case#home.}"
    home_movers_line="$(tr -d '\r' <"$home_movers_log" | grep -F "HOME $home_movers_name " | head -1)"
    why=""
    if [ "$home_movers_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_movers_log"; then
      why="stopped run (Godot exit $home_movers_rc), ${home_movers_line:-missing $home_movers_case}; see $home_movers_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_movers_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_movers_log")"
    elif [[ "$home_movers_line" != "HOME $home_movers_name ok "* ]]; then
      why="${home_movers_line:-missing HOME $home_movers_name verdict}"
    fi
    verdict "$home_movers_case" "$why" "${home_movers_line#HOME "$home_movers_name" ok }"
  done
  if [ -n "${home_movers_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_movers_cases[@]}" ] && tr -d '\r' <"$home_movers_log" | grep -qx 'HOME movers ok'; then
      echo "HOME movers ok"
    else
      echo "HOME movers fail ($pass passed, $fail failed; see $home_movers_log)"
    fi
  fi
fi
