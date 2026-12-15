# Toybox A8 (14 Dec 2026): the ghost builds itself (kernel/world/build/ghost_reveal.gd in tools/command_tool.gd): when
# the model's answer arrives its ghost assembles course by course from the lowest (pieces, zones, plants after), all of
# it by frame 90 however large; Enter on any frame keeps the same batch (the same content hash), Esc on any frame leaves
# build.json and edits.jsonl byte-equal (kernel/world/build/ghost_reveal_case.gd). Frames, not wall clock; the final
# marker is required.
home_reveal_cases=(home.reveal.order home.reveal.grows home.reveal.enter home.reveal.big home.reveal.esc)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_reveal_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_reveal_cases[*]}" == *"$FILTER"* ]]; then
  home_reveal_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_reveal_engine="$(cygpath -am "$home_reveal_engine")"
  home_reveal_log="$OUT/home-reveal.log"
  home_reveal_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 4000 --path "$home_reveal_engine" \
    --script res://kernel/world/build/ghost_reveal_case.gd >"$home_reveal_log" 2>&1 || home_reveal_rc=$?
  for home_reveal_case in "${home_reveal_cases[@]}"; do
    home_reveal_name="${home_reveal_case#home.}"
    home_reveal_line="$(tr -d '\r' <"$home_reveal_log" | grep -F "HOME $home_reveal_name " | head -1)"
    why=""
    if [ "$home_reveal_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_reveal_log"; then
      why="stopped run (Godot exit $home_reveal_rc), ${home_reveal_line:-missing $home_reveal_case}; see $home_reveal_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_reveal_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_reveal_log")"
    elif [[ "$home_reveal_line" != "HOME $home_reveal_name ok "* ]]; then
      why="${home_reveal_line:-missing HOME $home_reveal_name verdict}"
    fi
    verdict "$home_reveal_case" "$why" "${home_reveal_line#HOME "$home_reveal_name" ok }"
  done
  if [ -n "${home_reveal_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_reveal_cases[@]}" ] && tr -d '\r' <"$home_reveal_log" | grep -qx 'HOME reveal ok'; then
      echo "HOME reveal ok"
    else
      echo "HOME reveal fail ($pass passed, $fail failed; see $home_reveal_log)"
    fi
  fi
fi
