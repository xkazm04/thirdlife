# Kernel 1.41, the broadcast HUD kit (lane hudkit, 7 Dec): the key strip (WP-10-11): off by default in 1.41, rows from the live bindings, rebind, compact at 1,200 frames, rows_max, a mid-match swap updates in place and never restarts the timer.
# One headless run of kernel/feel/hudkit_case.gd -- strip; every case needs its PASS line, exit 0 and no error but the
# "ERROR: TLHud." lines the cases provoke on purpose.
hk971_ids=(hud.strip.default_off hud.strip.rows hud.strip.fits hud.strip.rebind_text hud.strip.compact hud.strip.rows_max hud.strip.swap_in_place hud.strip.timer_first_call hud.strip.card_full hud.strip.rows_back hud.strip.two_lines hud.strip.dropped_listed hud.strip.none_dropped hud.strip.compact_names hud.strip.word_measure)
hk971_sel=()
for hk971_id in "${hk971_ids[@]}"; do [ -z "$FILTER" ] || [[ "$hk971_id" == *"$FILTER"* ]] && hk971_sel+=("$hk971_id"); done
if [ "${#hk971_sel[@]}" -gt 0 ]; then
  hk971_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && hk971_engine="$(cygpath -m "$hk971_engine")"
  hk971_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  hk971_log="$OUT/hudkit-strip.log"
  MSYS_NO_PATHCONV=1 timeout 120 "$hk971_godot" --headless --fixed-fps 60 --path "$hk971_engine"     --script res://kernel/feel/hudkit_case.gd -- strip > "$hk971_log" 2>&1
  hk971_rc=$?
  hk971_stray="$(grep -E '^(ERROR:|SCRIPT ERROR:)' "$hk971_log" | grep -vc '^ERROR: TLHud\.')"
  for hk971_id in "${hk971_sel[@]}"; do
    why=""
    grep -q "^HUDKIT $hk971_id PASS" "$hk971_log" || why="$(grep "^HUDKIT $hk971_id " "$hk971_log" | head -1) see $hk971_log"
    [ "$hk971_rc" -eq 0 ] || why="${why:-exit $hk971_rc, see $hk971_log}"
    [ "$hk971_stray" = 0 ] || why="${why:-$hk971_stray unexpected error lines, see $hk971_log}"
    verdict "$hk971_id" "$why"
  done
fi
