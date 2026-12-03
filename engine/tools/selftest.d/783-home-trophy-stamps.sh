# WP-08-09 (night of 2-3 Dec 2026): each house game unlocks something to build. Seven shipped stamps
# (kernel/world/build/trophies, made by stamp_trophies_make.gd), each granted by one play of its house game
# (unlocks.json); the stamp tool honours a stamp grant (a shipped stamp is locked, with its condition, until its rule
# is met); the shipped stamps are listed after the starters; placing one is one batch; the results card names the
# stamp a play unlocked (kernel/world/build/trophy_stamps_case.gd). Headless, no landscape. The final marker is
# required. Runs on its own too: prints `HOME trophy-stamps ok` when it passes.
home_trophy_stamps_cases=(home.trophy-stamps.files home.trophy-stamps.rules home.trophy-stamps.locked home.trophy-stamps.listed home.trophy-stamps.batch home.trophy-stamps.card)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_trophy_stamps_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_trophy_stamps_cases[*]}" == *"$FILTER"* ]]; then
  home_trophy_stamps_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_trophy_stamps_engine="$(cygpath -am "$home_trophy_stamps_engine")"
  mkdir -p "$OUT"
  home_trophy_stamps_log="$OUT/home-trophy-stamps.log"
  home_trophy_stamps_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 3000 --path "$home_trophy_stamps_engine" \
    --script res://kernel/world/build/trophy_stamps_case.gd >"$home_trophy_stamps_log" 2>&1 || home_trophy_stamps_rc=$?
  for home_trophy_stamps_case in "${home_trophy_stamps_cases[@]}"; do
    home_trophy_stamps_name="${home_trophy_stamps_case#home.}"
    home_trophy_stamps_line="$(tr -d '\r' <"$home_trophy_stamps_log" | grep -F "HOME $home_trophy_stamps_name " | head -1)"
    why=""
    if [ "$home_trophy_stamps_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_trophy_stamps_log"; then
      why="stopped run (Godot exit $home_trophy_stamps_rc), ${home_trophy_stamps_line:-missing $home_trophy_stamps_case}; see $home_trophy_stamps_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_trophy_stamps_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_trophy_stamps_log")"
    elif [[ "$home_trophy_stamps_line" != "HOME $home_trophy_stamps_name ok "* ]]; then
      why="${home_trophy_stamps_line:-missing HOME $home_trophy_stamps_name verdict}"
    fi
    verdict "$home_trophy_stamps_case" "$why" "${home_trophy_stamps_line#HOME "$home_trophy_stamps_name" ok }"
  done
  if [ -n "${home_trophy_stamps_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_trophy_stamps_cases[@]}" ] && tr -d '\r' <"$home_trophy_stamps_log" | grep -qx 'HOME trophy-stamps ok'; then
      echo "HOME trophy-stamps ok"
    else
      echo "HOME trophy-stamps fail ($pass passed, $fail failed; see $home_trophy_stamps_log)"
    fi
  fi
fi
