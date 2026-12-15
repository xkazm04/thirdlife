# Toybox A1 + B1 (14 Dec 2026): loose things (kernel/world/build/loose/loose.gd, loose_kinds.gd): a ball, a cone or a
# crate put as a piece is a body of the visitor's space in a visit: kicked by the walker, seen by the rules
# (`enter by: toy`, `kind`), home at R, build mode and the effect `reset`, at most 64 awake
# (kernel/world/build/loose_case.gd). Frames, not wall clock; the final marker is required.
home_loose_cases=(home.loose.check home.loose.static home.loose.kick home.loose.goal home.loose.conserve home.loose.reset home.loose.same home.loose.cap)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_loose_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_loose_cases[*]}" == *"$FILTER"* ]]; then
  home_loose_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_loose_engine="$(cygpath -am "$home_loose_engine")"
  home_loose_log="$OUT/home-loose.log"
  home_loose_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 8000 --path "$home_loose_engine" \
    --script res://kernel/world/build/loose_case.gd >"$home_loose_log" 2>&1 || home_loose_rc=$?
  for home_loose_case in "${home_loose_cases[@]}"; do
    home_loose_name="${home_loose_case#home.}"
    home_loose_line="$(tr -d '\r' <"$home_loose_log" | grep -F "HOME $home_loose_name " | head -1)"
    why=""
    if [ "$home_loose_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_loose_log"; then
      why="stopped run (Godot exit $home_loose_rc), ${home_loose_line:-missing $home_loose_case}; see $home_loose_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_loose_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_loose_log")"
    elif [[ "$home_loose_line" != "HOME $home_loose_name ok "* ]]; then
      why="${home_loose_line:-missing HOME $home_loose_name verdict}"
    fi
    verdict "$home_loose_case" "$why" "${home_loose_line#HOME "$home_loose_name" ok }"
  done
  if [ -n "${home_loose_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_loose_cases[@]}" ] && tr -d '\r' <"$home_loose_log" | grep -qx 'HOME loose ok'; then
      echo "HOME loose ok"
    else
      echo "HOME loose fail ($pass passed, $fail failed; see $home_loose_log)"
    fi
  fi
fi
