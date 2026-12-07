# Kernel 1.41, the broadcast HUD kit (lane hudkit, 7 Dec): old calls unchanged (no kit made), TLRules binding, pushed values, clock free text, nothing drawn headless, tag bars, strict options.
# One headless run of kernel/feel/hudkit_case.gd -- compat; every case needs its PASS line, exit 0 and no error but the
# "ERROR: TLHud." lines the cases provoke on purpose.
hk973_ids=(hud.kit.compat hud.kit.rules hud.kit.pushed hud.kit.clock_text hud.kit.headless hud.kit.tag_freed hud.kit.tag_bars hud.kit.status_whole hud.kit.visible hud.kit.visible_paused hud.kit.status_clear hud.kit.status_warn hud.kit.strict)
hk973_sel=()
for hk973_id in "${hk973_ids[@]}"; do [ -z "$FILTER" ] || [[ "$hk973_id" == *"$FILTER"* ]] && hk973_sel+=("$hk973_id"); done
if [ "${#hk973_sel[@]}" -gt 0 ]; then
  hk973_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && hk973_engine="$(cygpath -m "$hk973_engine")"
  hk973_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  hk973_log="$OUT/hudkit-compat.log"
  MSYS_NO_PATHCONV=1 timeout 120 "$hk973_godot" --headless --fixed-fps 60 --path "$hk973_engine"     --script res://kernel/feel/hudkit_case.gd -- compat > "$hk973_log" 2>&1
  hk973_rc=$?
  hk973_stray="$(grep -E '^(ERROR:|SCRIPT ERROR:)' "$hk973_log" | grep -vc '^ERROR: TLHud\.')"
  for hk973_id in "${hk973_sel[@]}"; do
    why=""
    grep -q "^HUDKIT $hk973_id PASS" "$hk973_log" || why="$(grep "^HUDKIT $hk973_id " "$hk973_log" | head -1) see $hk973_log"
    [ "$hk973_rc" -eq 0 ] || why="${why:-exit $hk973_rc, see $hk973_log}"
    [ "$hk973_stray" = 0 ] || why="${why:-$hk973_stray unexpected error lines, see $hk973_log}"
    verdict "$hk973_id" "$why"
  done
fi
