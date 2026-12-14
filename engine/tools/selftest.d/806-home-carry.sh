# Toybox A9 (14 Dec 2026): pick it up (kernel/world/build/loose/carry.gd): E picks up a piece and sets it down as one
# batch of lift + put (one undo restores it), a refused cell keeps it in the arms with the blocks' reason, E in a use
# zone still fires the rule, a thrown ball lands further than a dropped one (kernel/world/build/carry_case.gd). Frames,
# not wall clock; the final marker is required.
home_carry_cases=(home.carry.pick home.carry.set home.carry.refuse home.carry.use home.carry.throw home.carry.same)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_carry_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_carry_cases[*]}" == *"$FILTER"* ]]; then
  home_carry_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_carry_engine="$(cygpath -am "$home_carry_engine")"
  home_carry_log="$OUT/home-carry.log"
  home_carry_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 8000 --path "$home_carry_engine" \
    --script res://kernel/world/build/carry_case.gd >"$home_carry_log" 2>&1 || home_carry_rc=$?
  for home_carry_case in "${home_carry_cases[@]}"; do
    home_carry_name="${home_carry_case#home.}"
    home_carry_line="$(tr -d '\r' <"$home_carry_log" | grep -F "HOME $home_carry_name " | head -1)"
    why=""
    if [ "$home_carry_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_carry_log"; then
      why="stopped run (Godot exit $home_carry_rc), ${home_carry_line:-missing $home_carry_case}; see $home_carry_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_carry_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_carry_log")"
    elif [[ "$home_carry_line" != "HOME $home_carry_name ok "* ]]; then
      why="${home_carry_line:-missing HOME $home_carry_name verdict}"
    fi
    verdict "$home_carry_case" "$why" "${home_carry_line#HOME "$home_carry_name" ok }"
  done
  if [ -n "${home_carry_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_carry_cases[@]}" ] && tr -d '\r' <"$home_carry_log" | grep -qx 'HOME carry ok'; then
      echo "HOME carry ok"
    else
      echo "HOME carry fail ($pass passed, $fail failed; see $home_carry_log)"
    fi
  fi
fi
