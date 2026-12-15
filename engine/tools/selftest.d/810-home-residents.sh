# Toybox A6 (14 Dec 2026): neighbours use your build (kernel/world/build/residents.gd, resident.gd): when the Home's rules
# make a run, residents try it through a person's hand (newcomer, regular, sharp, twice each) and a sign at the start reads
# their tally; the same tally twice; build mode sends them home (kernel/world/build/residents_case.gd). Frames, not wall
# clock; the final marker is required.
home_residents_cases=(home.residents.course home.residents.try home.residents.home home.residents.same)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_residents_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_residents_cases[*]}" == *"$FILTER"* ]]; then
  home_residents_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_residents_engine="$(cygpath -am "$home_residents_engine")"
  home_residents_log="$OUT/home-residents.log"
  home_residents_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 30000 --path "$home_residents_engine" \
    --script res://kernel/world/build/residents_case.gd >"$home_residents_log" 2>&1 || home_residents_rc=$?
  for home_residents_case in "${home_residents_cases[@]}"; do
    home_residents_name="${home_residents_case#home.}"
    home_residents_line="$(tr -d '\r' <"$home_residents_log" | grep -F "HOME $home_residents_name " | head -1)"
    why=""
    if [ "$home_residents_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_residents_log"; then
      why="stopped run (Godot exit $home_residents_rc), ${home_residents_line:-missing $home_residents_case}; see $home_residents_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_residents_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_residents_log")"
    elif [[ "$home_residents_line" != "HOME $home_residents_name ok "* ]]; then
      why="${home_residents_line:-missing HOME $home_residents_name verdict}"
    fi
    verdict "$home_residents_case" "$why" "${home_residents_line#HOME "$home_residents_name" ok }"
  done
  if [ -n "${home_residents_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_residents_cases[@]}" ] && tr -d '\r' <"$home_residents_log" | grep -qx 'HOME residents ok'; then
      echo "HOME residents ok"
    else
      echo "HOME residents fail ($pass passed, $fail failed; see $home_residents_log)"
    fi
  fi
fi
