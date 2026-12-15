# Toybox B4 (14 Dec 2026): knock it down, put it back (kernel/world/build/loose/rubble.gd): the effect `loosen` drops a
# zone's blocks as bodies of the loose pool, R puts every block back with the section meshes as before, the same fall
# twice (kernel/world/build/rubble_case.gd). Frames, not wall clock; the final marker is required.
home_rubble_cases=(home.rubble.check home.rubble.fall home.rubble.back home.rubble.same)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_rubble_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_rubble_cases[*]}" == *"$FILTER"* ]]; then
  home_rubble_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_rubble_engine="$(cygpath -am "$home_rubble_engine")"
  home_rubble_log="$OUT/home-rubble.log"
  home_rubble_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 12000 --path "$home_rubble_engine" \
    --script res://kernel/world/build/rubble_case.gd >"$home_rubble_log" 2>&1 || home_rubble_rc=$?
  for home_rubble_case in "${home_rubble_cases[@]}"; do
    home_rubble_name="${home_rubble_case#home.}"
    home_rubble_line="$(tr -d '\r' <"$home_rubble_log" | grep -F "HOME $home_rubble_name " | head -1)"
    why=""
    if [ "$home_rubble_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_rubble_log"; then
      why="stopped run (Godot exit $home_rubble_rc), ${home_rubble_line:-missing $home_rubble_case}; see $home_rubble_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_rubble_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_rubble_log")"
    elif [[ "$home_rubble_line" != "HOME $home_rubble_name ok "* ]]; then
      why="${home_rubble_line:-missing HOME $home_rubble_name verdict}"
    fi
    verdict "$home_rubble_case" "$why" "${home_rubble_line#HOME "$home_rubble_name" ok }"
  done
  if [ -n "${home_rubble_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_rubble_cases[@]}" ] && tr -d '\r' <"$home_rubble_log" | grep -qx 'HOME rubble ok'; then
      echo "HOME rubble ok"
    else
      echo "HOME rubble fail ($pass passed, $fail failed; see $home_rubble_log)"
    fi
  fi
fi
