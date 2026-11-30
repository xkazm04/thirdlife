# Lane F1 (27 Nov, landed 30 Nov): the visitor's body fits the Home's grid, hops. Headless, frames only, in world spaces of
# their own (kernel/world/terrain/walker_grid_case.gd -- hop): a jump pressed 0.2..2.0 m before one Home block (a 3-wide row,
# a 1x1 pillar) stands on it 10 of 10 at a walk (4.5 m/s) and at a run, and from standing against it; two blocks and a slab on
# a block are never climbed; the largest one-frame rise of the feet stays under 0.45 m; a 1 m rock that is not a Home block
# walks byte-identical with `fits_grid` off. The final marker is required. Runs on its own:
# `bash engine/tools/selftest.d/796-walker-grid-hop.sh` prints `HOME walker-grid-hop ok`.
home_walker_grid_hop_cases=(home.walker-grid.row home.walker-grid.pillar home.walker-grid.two home.walker-grid.slab home.walker-grid.pop home.walker-grid.other)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_walker_grid_hop_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_walker_grid_hop_cases[*]}" == *"$FILTER"* ]]; then
  home_walker_grid_hop_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_walker_grid_hop_engine="$(cygpath -am "$home_walker_grid_hop_engine")"
  home_walker_grid_hop_log="$OUT/home-walker-grid-hop.log"
  home_walker_grid_hop_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 600 --path "$home_walker_grid_hop_engine" \
    --script res://kernel/world/terrain/walker_grid_case.gd -- hop >"$home_walker_grid_hop_log" 2>&1 || home_walker_grid_hop_rc=$?
  for home_walker_grid_hop_case in "${home_walker_grid_hop_cases[@]}"; do
    home_walker_grid_hop_name="${home_walker_grid_hop_case#home.walker-grid.}"
    home_walker_grid_hop_line="$(tr -d '\r' <"$home_walker_grid_hop_log" | grep -F "BODYGRID $home_walker_grid_hop_name " | head -1)"
    why=""
    if [ "$home_walker_grid_hop_rc" != 0 ] && ! grep -q '^BODYGRID DONE' "$home_walker_grid_hop_log"; then
      why="stopped run (Godot exit $home_walker_grid_hop_rc), ${home_walker_grid_hop_line:-missing $home_walker_grid_hop_case}; see $home_walker_grid_hop_log"
    elif ! grep -q '^BODYGRID DONE' "$home_walker_grid_hop_log"; then
      why="stopped run (no BODYGRID DONE); see $home_walker_grid_hop_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_walker_grid_hop_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_walker_grid_hop_log")"
    elif [[ "$home_walker_grid_hop_line" != "BODYGRID $home_walker_grid_hop_name ok "* ]]; then
      why="${home_walker_grid_hop_line:-missing BODYGRID $home_walker_grid_hop_name verdict}"
    fi
    verdict "$home_walker_grid_hop_case" "$why" "${home_walker_grid_hop_line#BODYGRID "$home_walker_grid_hop_name" ok }"
  done
  if [ -n "${home_walker_grid_hop_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_walker_grid_hop_cases[@]}" ] && tr -d '\r' <"$home_walker_grid_hop_log" | grep -qx 'BODYGRID ok'; then
      echo "HOME walker-grid-hop ok"
    else
      echo "HOME walker-grid-hop fail ($pass passed, $fail failed; see $home_walker_grid_hop_log)"
    fi
  fi
fi
