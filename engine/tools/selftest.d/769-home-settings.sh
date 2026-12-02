# WP-08-01 (night of 2 Dec 2026): one settings file for the Home (kernel/world/home/home_settings.gd). The day cycle
# (home/day_cycle.gd) and the command bar's calls log (build/command_calls.gd) read and write the same
# `<home>/settings.json`; each accepts the other's key, a cap survives the clock's saves, the 26 Nov cap-only form is read
# and gains the schema, and a file with a key neither knows is refused by both and never written over
# (kernel/world/home/settings_case.gd). Headless, no landscape. The final marker is required. Runs on its own too:
# prints `HOME settings ok` when it passes. The one ERROR line expected is the clock's refusal of the `bad` file.
home_settings_cases=(home.settings.both home.settings.cap home.settings.legacy home.settings.bad)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_settings_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_settings_cases[*]}" == *"$FILTER"* ]]; then
  home_settings_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_settings_engine="$(cygpath -am "$home_settings_engine")"
  mkdir -p "$OUT"
  home_settings_log="$OUT/home-settings.log"
  home_settings_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 600 --path "$home_settings_engine" \
    --script res://kernel/world/home/settings_case.gd >"$home_settings_log" 2>&1 || home_settings_rc=$?
  for home_settings_case in "${home_settings_cases[@]}"; do
    home_settings_name="${home_settings_case#home.}"
    home_settings_line="$(tr -d '\r' <"$home_settings_log" | grep -F "HOME $home_settings_name " | head -1)"
    why=""
    if [ "$home_settings_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_settings_log"; then
      why="stopped run (Godot exit $home_settings_rc), ${home_settings_line:-missing $home_settings_case}; see $home_settings_log"
    elif tr -d '\r' <"$home_settings_log" | grep -E '^SCRIPT ERROR|^ERROR:' | grep -qv "^ERROR: \[day\] the Home's settings could not be read"; then
      why="$(tr -d '\r' <"$home_settings_log" | grep -E '^SCRIPT ERROR|^ERROR:' | grep -v "^ERROR: \[day\] the Home's settings could not be read" | head -1)"
    elif [[ "$home_settings_line" != "HOME $home_settings_name ok "* ]]; then
      why="${home_settings_line:-missing HOME $home_settings_name verdict}"
    fi
    verdict "$home_settings_case" "$why" "${home_settings_line#HOME "$home_settings_name" ok }"
  done
  if [ -n "${home_settings_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_settings_cases[@]}" ] && tr -d '\r' <"$home_settings_log" | grep -qx 'HOME settings ok'; then
      echo "HOME settings ok"
    else
      echo "HOME settings fail ($pass passed, $fail failed; see $home_settings_log)"
    fi
  fi
fi
