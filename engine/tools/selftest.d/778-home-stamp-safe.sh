# WP-08-05 (night of 2-3 Dec 2026): stamps you can trust (kernel/world/build/stamp_file.gd OPS_MAX and the newer-build
# sentence, tools/stamp_tool.gd's op-list cache, stamp_card.gd "What this course does"). A held stamp builds its op list
# once per cell; a stamp over 32,768 blocks, pieces, zones and rules is refused at every door with the count; a stamp
# or an item from a newer build says so; a course's rules are read out before it is placed; hostile codes and items
# that 788 does not hold; the figures for planner 07 (kernel/world/build/stamp_safe_case.gd). Headless, no landscape.
# The final marker is required; the one ERROR line expected is the engine's "Decompression failed." for the hostile
# stream that inflates past 8 MiB. Runs on its own too: prints `HOME stamp-safe ok` when it passes.
home_stamp_safe_cases=(home.stamp-safe.once home.stamp-safe.cap home.stamp-safe.newer home.stamp-safe.read home.stamp-safe.hostile home.stamp-safe.figures)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_stamp_safe_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_stamp_safe_cases[*]}" == *"$FILTER"* ]]; then
  home_stamp_safe_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_stamp_safe_engine="$(cygpath -am "$home_stamp_safe_engine")"
  mkdir -p "$OUT"
  home_stamp_safe_log="$OUT/home-stamp-safe.log"
  home_stamp_safe_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 6000 --path "$home_stamp_safe_engine" \
    --script res://kernel/world/build/stamp_safe_case.gd >"$home_stamp_safe_log" 2>&1 || home_stamp_safe_rc=$?
  for home_stamp_safe_case in "${home_stamp_safe_cases[@]}"; do
    home_stamp_safe_name="${home_stamp_safe_case#home.}"
    home_stamp_safe_line="$(tr -d '\r' <"$home_stamp_safe_log" | grep -F "HOME $home_stamp_safe_name " | head -1)"
    why=""
    if [ "$home_stamp_safe_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_stamp_safe_log"; then
      why="stopped run (Godot exit $home_stamp_safe_rc), ${home_stamp_safe_line:-missing $home_stamp_safe_case}; see $home_stamp_safe_log"
    elif tr -d '\r' <"$home_stamp_safe_log" | grep -E '^SCRIPT ERROR|^ERROR:' | grep -qvx 'ERROR: Decompression failed.'; then
      why="$(tr -d '\r' <"$home_stamp_safe_log" | grep -E '^SCRIPT ERROR|^ERROR:' | grep -vx 'ERROR: Decompression failed.' | head -1)"
    elif [[ "$home_stamp_safe_line" != "HOME $home_stamp_safe_name ok "* ]]; then
      why="${home_stamp_safe_line:-missing HOME $home_stamp_safe_name verdict}"
    fi
    verdict "$home_stamp_safe_case" "$why" "${home_stamp_safe_line#HOME "$home_stamp_safe_name" ok }"
  done
  if [ -n "${home_stamp_safe_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_stamp_safe_cases[@]}" ] && tr -d '\r' <"$home_stamp_safe_log" | grep -qx 'HOME stamp-safe ok'; then
      echo "HOME stamp-safe ok"
    else
      echo "HOME stamp-safe fail ($pass passed, $fail failed; see $home_stamp_safe_log)"
    fi
  fi
fi
