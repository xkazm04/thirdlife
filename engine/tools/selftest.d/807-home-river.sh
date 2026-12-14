# Toybox B5 (14 Dec 2026): the river carries (kernel/world/build/loose/loose_water.gd on the loose pool): a crate in the
# village river floats part under and drifts downstream, the same twice; a ball in a pond stays put, one in the river goes
# with it; nothing on dry land feels water (kernel/world/build/river_case.gd, in the landscape). Frames, not wall clock; the final marker is
# required.
home_river_cases=(home.river.float home.river.same home.river.pond home.river.dry home.river.ball)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_river_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_river_cases[*]}" == *"$FILTER"* ]]; then
  home_river_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_river_engine="$(cygpath -am "$home_river_engine")"
  home_river_log="$OUT/home-river.log"
  home_river_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 12000 --path "$home_river_engine" \
    --script res://kernel/world/build/river_case.gd >"$home_river_log" 2>&1 || home_river_rc=$?
  for home_river_case in "${home_river_cases[@]}"; do
    home_river_name="${home_river_case#home.}"
    home_river_line="$(tr -d '\r' <"$home_river_log" | grep -F "HOME $home_river_name " | head -1)"
    why=""
    if [ "$home_river_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_river_log"; then
      why="stopped run (Godot exit $home_river_rc), ${home_river_line:-missing $home_river_case}; see $home_river_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_river_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_river_log")"
    elif [[ "$home_river_line" != "HOME $home_river_name ok "* ]]; then
      why="${home_river_line:-missing HOME $home_river_name verdict}"
    fi
    verdict "$home_river_case" "$why" "${home_river_line#HOME "$home_river_name" ok }"
  done
  if [ -n "${home_river_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_river_cases[@]}" ] && tr -d '\r' <"$home_river_log" | grep -qx 'HOME river ok'; then
      echo "HOME river ok"
    else
      echo "HOME river fail ($pass passed, $fail failed; see $home_river_log)"
    fi
  fi
fi
