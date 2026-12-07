# Kernel 1.41, the broadcast HUD kit (lane hudkit, 7 Dec): event banners: priority preempt, queue order, expiry, repeat restarts, cap 4, side accent, one on screen.
# One headless run of kernel/feel/hudkit_case.gd -- banner; every case needs its PASS line, exit 0 and no error but the
# "ERROR: TLHud." lines the cases provoke on purpose.
hk972_ids=(hud.kit.banner.preempt hud.kit.banner.latest_wins hud.kit.banner.queue_order hud.kit.banner.expiry hud.kit.banner.repeat hud.kit.banner.cap hud.kit.banner.side_accent hud.kit.banner.hold hud.kit.banner.centre_fit hud.kit.banner.top_sub hud.kit.banner.one)
hk972_sel=()
for hk972_id in "${hk972_ids[@]}"; do [ -z "$FILTER" ] || [[ "$hk972_id" == *"$FILTER"* ]] && hk972_sel+=("$hk972_id"); done
if [ "${#hk972_sel[@]}" -gt 0 ]; then
  hk972_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && hk972_engine="$(cygpath -m "$hk972_engine")"
  hk972_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  hk972_log="$OUT/hudkit-banner.log"
  MSYS_NO_PATHCONV=1 timeout 120 "$hk972_godot" --headless --fixed-fps 60 --path "$hk972_engine"     --script res://kernel/feel/hudkit_case.gd -- banner > "$hk972_log" 2>&1
  hk972_rc=$?
  hk972_stray="$(grep -E '^(ERROR:|SCRIPT ERROR:)' "$hk972_log" | grep -vc '^ERROR: TLHud\.')"
  for hk972_id in "${hk972_sel[@]}"; do
    why=""
    grep -q "^HUDKIT $hk972_id PASS" "$hk972_log" || why="$(grep "^HUDKIT $hk972_id " "$hk972_log" | head -1) see $hk972_log"
    [ "$hk972_rc" -eq 0 ] || why="${why:-exit $hk972_rc, see $hk972_log}"
    [ "$hk972_stray" = 0 ] || why="${why:-$hk972_stray unexpected error lines, see $hk972_log}"
    verdict "$hk972_id" "$why"
  done
fi
