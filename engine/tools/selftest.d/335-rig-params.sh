# Typed rig params (challenge-2026-12-01 rigs-A): one table per rig family, set_param refuses what it does not know
# (engine/rigs/review/param_case.gd, headless). rig.params.callers is the GUARD: every name the tree passes to set_param
# today (the literal names grepped here, shield_wall's tuning.json rig.params, the kernel, packs and review callers) is
# accepted with zero refusals. A missing RIGPARAMS line is a FAIL; a stopped Godot run fails every case.
rp_names="rig.params.spec rig.params.unknown rig.params.build_only rig.params.values rig.params.at_build rig.params.callers"
rp_wanted=0
for rp_n in $rp_names; do if [ -z "$FILTER" ] || [[ "$rp_n" == *"$FILTER"* ]]; then rp_wanted=1; fi; done
if [ "$rp_wanted" = 1 ]; then
  rp_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  rp_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && rp_engine="$(cygpath -m "$rp_engine")"
  # every literal name a set_param call passes in engine/ (the case itself excluded)
  rp_tree="$(grep -rhoE 'set_param\(&?"[a-z_]+"|set_param", &"[a-z_]+"|_rig_param\(&"[a-z_]+"' "$HERE/.." --include=*.gd --exclude=param_case.gd \
    | grep -oE '"[a-z_]+"$' | tr -d '"' | sort -u | paste -sd, -)"
  rp_out="$(MSYS_NO_PATHCONV=1 timeout 200 "$rp_godot" --headless --path "$rp_engine" --script res://rigs/review/param_case.gd -- \
    "--tuning=$rp_engine/packs/shield_wall/data/tuning.json" "--names=$rp_tree" 2>&1 | tr -d '\015' | grep -a '^RIGPARAMS \|SCRIPT ERROR\|Parse Error'; echo "RPRC ${PIPESTATUS[0]}")"
  rp_rc="$(echo "$rp_out" | sed -n 's/^RPRC //p' | tail -1)"
  for rp_n in $rp_names; do
    rp_w="${rp_n#rig.params.}"
    rp_line="$(echo "$rp_out" | grep -a "^RIGPARAMS $rp_w " | head -1)"
    rp_why=""
    if [ "$rp_rc" != 0 ]; then rp_why="the case run stopped (Godot exit ${rp_rc:-unknown}) ${rp_line:+after: ${rp_line#RIGPARAMS }}"
    elif [ -z "$rp_line" ]; then rp_why="no RIGPARAMS $rp_w line (${rp_out:0:200})"
    elif [[ "$rp_line" != "RIGPARAMS $rp_w ok"* ]]; then rp_why="${rp_line#RIGPARAMS $rp_w failed }"
    elif echo "$rp_out" | grep -aq 'SCRIPT ERROR\|Parse Error'; then rp_why="script error: $(echo "$rp_out" | grep -a 'SCRIPT ERROR\|Parse Error' | head -1)"; fi
    verdict "$rp_n" "$rp_why" "${rp_line#RIGPARAMS $rp_w ok }"
  done
fi
