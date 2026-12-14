# Toybox A5 (14 Dec 2026): the Home has a voice (kernel/world/home/home_voice.gd and home_sound_map.gd): a scripted walk
# at dusk in res://boot/village.json's landscape, 80 m to the village river and into it, then back at a run: at least
# 6 distinct cues, never 4 s without a one-shot, a footfall a stride by the ground (grass, water), the water bed rising
# as the river nears, birds and crickets by the clock, build mode ducking the beds and a game on stage fading them;
# played and culled counted apart (kernel/world/home/home_voice_case.gd). Frames, not wall clock; the final marker is
# required.
home_voice_cases=(home.voice.walk home.voice.steps home.voice.beds home.voice.life home.voice.duck home.voice.clock home.voice.counts)
if ! declare -F verdict >/dev/null; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUT="${TL_SELFTEST_DIR:-$(mktemp -d)}"
  pass=0; fail=0; FILTER=""
  verdict() { if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi; }
  home_voice_alone=1
fi
if [ -z "$FILTER" ] || [[ "${home_voice_cases[*]}" == *"$FILTER"* ]]; then
  home_voice_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && home_voice_engine="$(cygpath -am "$home_voice_engine")"
  home_voice_log="$OUT/home-voice.log"
  home_voice_rc=0
  TL_HOME= TL_STYLE=crisp MSYS_NO_PATHCONV=1 "${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}" \
    --headless --fixed-fps 60 --quit-after 12000 --path "$home_voice_engine" \
    --script res://kernel/world/home/home_voice_case.gd >"$home_voice_log" 2>&1 || home_voice_rc=$?
  for home_voice_case in "${home_voice_cases[@]}"; do
    home_voice_name="${home_voice_case#home.}"
    home_voice_line="$(tr -d '\r' <"$home_voice_log" | grep -F "HOME $home_voice_name " | head -1)"
    why=""
    if [ "$home_voice_rc" != 0 ] || ! grep -q '^HOME DONE' "$home_voice_log"; then
      why="stopped run (Godot exit $home_voice_rc), ${home_voice_line:-missing $home_voice_case}; see $home_voice_log"
    elif grep -qE '^SCRIPT ERROR|^ERROR:' "$home_voice_log"; then
      why="$(grep -m1 -E '^SCRIPT ERROR|^ERROR:' "$home_voice_log")"
    elif [[ "$home_voice_line" != "HOME $home_voice_name ok "* ]]; then
      why="${home_voice_line:-missing HOME $home_voice_name verdict}"
    fi
    verdict "$home_voice_case" "$why" "${home_voice_line#HOME "$home_voice_name" ok }"
  done
  if [ -n "${home_voice_alone:-}" ]; then
    if [ "$fail" = 0 ] && [ "$pass" = "${#home_voice_cases[@]}" ] && tr -d '\r' <"$home_voice_log" | grep -qx 'HOME voice ok'; then
      echo "HOME voice ok"
    else
      echo "HOME voice fail ($pass passed, $fail failed; see $home_voice_log)"
    fi
  fi
fi
