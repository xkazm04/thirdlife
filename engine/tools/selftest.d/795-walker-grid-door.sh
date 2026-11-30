# Lane F1 (27 Nov, landed 30 Nov): the visitor's body fits the Home's grid, doors. Headless, frames only, in world spaces of
# their own (kernel/world/terrain/walker_grid_case.gd -- door): the visitor (world_space.gd `drive`, `fits_grid` on) walks
# and runs through doorways 2 blocks high (1 and 2 wide, a 4-deep tunnel, 0/10/20 degrees) and one at the top of four risers;
# never through 1 cell, 1.5 m or 1.78 m of clearance; a plain wall walks byte-identical with `fits_grid` off; a pack's walker
# (world_body.gd defaults) walks the feet SHA-1 measured on main before the lane. The final marker is required. Runs on its own:
# `bash engine/tools/selftest.d/795-walker-grid-door.sh` prints `HOME walker-grid-door ok`.
home_walker_grid_door_cases=(home.walker-grid.doors home.walker-grid.stairdoor home.walker-grid.low home.walker-grid.wall home.walker-grid.packs)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_walker_grid_door_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_walker_grid_door_cases[*]}" == *"$FILTER"* ]]; then
  home_walker_grid_door_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_walker_grid_door_engine="$(cygpath -am "$home_walker_grid_door_engine")"
  home_walker_grid_door_log="$OUT/home-walker-grid-door.log"
  home_walker_grid_door_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 600 --path "$home_walker_grid_door_engine" \
    --script res://kernel/world/terrain/walker_grid_case.gd -- door >"$home_walker_grid_door_log" 2>&1 || home_walker_grid_door_rc=$?
  for home_walker_grid_door_case in "${home_walker_grid_door_cases[@]}"; do
    home_walker_grid_door_name="${home_walker_grid_door_case#home.walker-grid.}"
    home_walker_grid_door_line="$(tr -d '\r' <"$home_walker_grid_door_log" | grep -F "BODYGRID $home_walker_grid_door_name " | head -1)"
    why=""
    if [ "$home_walker_grid_door_rc" != 0 ] && ! grep -q '^BODYGRID DONE' "$home_walker_grid_door_log"; then
      why="stopped run (Godot exit $home_walker_grid_door_rc), ${home_walker_grid_door_line:-missing $home_walker_grid_door_case}; see $home_walker_grid_door_log"
    elif ! grep -q '^BODYGRID DONE' "$home_walker_grid_door_log"; then
      why="stopped run (no BODYGRID DONE); see $home_walker_grid_door_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_walker_grid_door_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_walker_grid_door_log")"
    elif [[ "$home_walker_grid_door_line" != "BODYGRID $home_walker_grid_door_name ok "* ]]; then
      why="${home_walker_grid_door_line:-missing BODYGRID $home_walker_grid_door_name verdict}"
    fi
    verdict "$home_walker_grid_door_case" "$why" "${home_walker_grid_door_line#BODYGRID "$home_walker_grid_door_name" ok }"
  done
  if [ -n "${home_walker_grid_door_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_walker_grid_door_cases[@]}" ] && tr -d '\r' <"$home_walker_grid_door_log" | grep -qx 'BODYGRID ok'; then
      echo "HOME walker-grid-door ok"
    else
      echo "HOME walker-grid-door fail ($pass passed, $fail failed; see $home_walker_grid_door_log)"
    fi
  fi
fi
