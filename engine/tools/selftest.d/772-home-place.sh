# WP-08-04 (night of 2 Dec 2026): arrive where you left, on your feet (kernel/world/home/home_place.gd, boot/arrive.gd,
# kernel/world/build/block_mesh.gd `step_near`). In the village's landscape with a real visitor body: a second visit
# starts where the first ended and faces the same way; on a floor under a roof he comes back on the floor; at the road
# start inside a lump of blocks he is lifted free and walks; a recorded or replayed walk, and TL_EXE_START, start as
# before (kernel/world/home/place_case.gd). Headless. Frames, not wall clock; the final marker is required. Runs on its
# own too: prints `HOME place ok` when it passes.
home_place_cases=(home.place.keeps home.place.floor home.place.lump home.place.replay)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_place_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_place_cases[*]}" == *"$FILTER"* ]]; then
  home_place_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_place_engine="$(cygpath -am "$home_place_engine")"
  mkdir -p "$OUT"
  home_place_log="$OUT/home-place.log"
  home_place_rc=0
  TL_HOME= TL_HOME_BUILD_DIR= TL_EXE_START= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 6000 --path "$home_place_engine" \
    --script res://kernel/world/home/place_case.gd >"$home_place_log" 2>&1 || home_place_rc=$?
  for home_place_case in "${home_place_cases[@]}"; do
    home_place_name="${home_place_case#home.}"
    home_place_line="$(tr -d '\r' <"$home_place_log" | grep -F "HOME $home_place_name " | head -1)"
    why=""
    if [ "$home_place_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_place_log"; then
      why="stopped run (Godot exit $home_place_rc), ${home_place_line:-missing $home_place_case}; see $home_place_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_place_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_place_log")"
    elif [[ "$home_place_line" != "HOME $home_place_name ok "* ]]; then
      why="${home_place_line:-missing HOME $home_place_name verdict}"
    fi
    verdict "$home_place_case" "$why" "${home_place_line#HOME "$home_place_name" ok }"
  done
  if [ -n "${home_place_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_place_cases[@]}" ] && tr -d '\r' <"$home_place_log" | grep -qx 'HOME place ok'; then
      echo "HOME place ok"
    else
      echo "HOME place fail ($pass passed, $fail failed; see $home_place_log)"
    fi
  fi
fi
