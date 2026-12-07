# Kernel 1.41, the broadcast HUD kit (lane hudkit, 7 Dec): layout: no overlap, inside the safe area, nothing over the middle box at five window sizes; the 11 px cap floor; tabular digits; bar width; a lower banner clear of strip and status; reserved rects.
# One headless run of kernel/feel/hudkit_case.gd -- layout; every case needs its PASS line, exit 0 and no error but the
# "ERROR: TLHud." lines the cases provoke on purpose.
hk970_ids=(hud.kit.layout.lower_1280x720 hud.kit.layout.lower_1920x1080 hud.kit.layout.lower_2560x1440 hud.kit.layout.lower_1024x768 hud.kit.layout.lower_2560x1080 hud.kit.layout.top_1280x720 hud.kit.layout.top_1920x1080 hud.kit.layout.top_2560x1440 hud.kit.layout.top_1024x768 hud.kit.layout.top_2560x1080 hud.kit.layout.centre_1280x720 hud.kit.layout.centre_1920x1080 hud.kit.layout.centre_2560x1440 hud.kit.layout.centre_1024x768 hud.kit.layout.centre_2560x1080 hud.kit.layout.floor hud.kit.digits hud.kit.layout.bar_width hud.kit.layout.lower_clear hud.kit.layout.reserved)
hk970_sel=()
for hk970_id in "${hk970_ids[@]}"; do [ -z "$FILTER" ] || [[ "$hk970_id" == *"$FILTER"* ]] && hk970_sel+=("$hk970_id"); done
if [ "${#hk970_sel[@]}" -gt 0 ]; then
  hk970_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && hk970_engine="$(cygpath -m "$hk970_engine")"
  hk970_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  hk970_log="$OUT/hudkit-layout.log"
  MSYS_NO_PATHCONV=1 timeout 120 "$hk970_godot" --headless --fixed-fps 60 --path "$hk970_engine"     --script res://kernel/feel/hudkit_case.gd -- layout > "$hk970_log" 2>&1
  hk970_rc=$?
  hk970_stray="$(grep -E '^(ERROR:|SCRIPT ERROR:)' "$hk970_log" | grep -vc '^ERROR: TLHud\.')"
  for hk970_id in "${hk970_sel[@]}"; do
    why=""
    grep -q "^HUDKIT $hk970_id PASS" "$hk970_log" || why="$(grep "^HUDKIT $hk970_id " "$hk970_log" | head -1) see $hk970_log"
    [ "$hk970_rc" -eq 0 ] || why="${why:-exit $hk970_rc, see $hk970_log}"
    [ "$hk970_stray" = 0 ] || why="${why:-$hk970_stray unexpected error lines, see $hk970_log}"
    verdict "$hk970_id" "$why"
  done
fi
