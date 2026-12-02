# WP-08-02 (night of 2 Dec 2026): the results card tells the truth (kernel/world/build/trophies.gd `judges`,
# kernel/dungeon/results_card.gd, kernel/dungeon/dungeon.gd `close`). A pack whose rules can name a winner (a TLRules)
# records a win and its card counts it; a pack without one records plays only and its card says "played N times" and
# never "won 0"; a census of boot/dungeons.json names which games report a winner (kernel/world/build/trophies_case.gd).
# Headless, no landscape, no dungeon load; the Home's trophies go to a scratch TL_HOME_BUILD_DIR. The final marker is
# required. Runs on its own too: prints `HOME trophies ok` when it passes.
home_trophies_cases=(home.trophies.judged home.trophies.unjudged home.trophies.census)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_trophies_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_trophies_cases[*]}" == *"$FILTER"* ]]; then
  home_trophies_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_trophies_engine="$(cygpath -am "$home_trophies_engine")"
  mkdir -p "$OUT"
  home_trophies_log="$OUT/home-trophies.log"
  home_trophies_rc=0
  home_trophies_home="$OUT/home-trophies-home"; rm -rf "$home_trophies_home"; mkdir -p "$home_trophies_home"
  command -v cygpath >/dev/null 2>&1 && home_trophies_home="$(cygpath -am "$home_trophies_home")"
  TL_HOME= TL_HOME_BUILD_DIR="$home_trophies_home" TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 600 --path "$home_trophies_engine" \
    --script res://kernel/world/build/trophies_case.gd >"$home_trophies_log" 2>&1 || home_trophies_rc=$?
  for home_trophies_case in "${home_trophies_cases[@]}"; do
    home_trophies_name="${home_trophies_case#home.}"
    home_trophies_line="$(tr -d '\r' <"$home_trophies_log" | grep -F "HOME $home_trophies_name " | head -1)"
    why=""
    if [ "$home_trophies_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_trophies_log"; then
      why="stopped run (Godot exit $home_trophies_rc), ${home_trophies_line:-missing $home_trophies_case}; see $home_trophies_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_trophies_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_trophies_log")"
    elif [[ "$home_trophies_line" != "HOME $home_trophies_name ok "* ]]; then
      why="${home_trophies_line:-missing HOME $home_trophies_name verdict}"
    fi
    verdict "$home_trophies_case" "$why" "${home_trophies_line#HOME "$home_trophies_name" ok }"
  done
  if [ -n "${home_trophies_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_trophies_cases[@]}" ] && tr -d '\r' <"$home_trophies_log" | grep -qx 'HOME trophies ok'; then
      echo "HOME trophies ok"
    else
      echo "HOME trophies fail ($pass passed, $fail failed; see $home_trophies_log)"
    fi
  fi
fi
