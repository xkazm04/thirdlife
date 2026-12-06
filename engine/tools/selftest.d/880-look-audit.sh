# Look audit (WP-02-01, night of 5 Dec 2026): what a pack's picture is made of (engine/kernel/runner/look_audit.gd,
# engine/tools/lookaudit.sh). A ratchet: no figure of a house game rises over `max` of engine/tools/look/audit_baseline.json.
#   look.audit.fixture   bad_sky (a 300 m quad in the sky, two off-palette colours) counts sky_walls >= 1, flat_colors.far >= 1
#   look.audit.blind     lint passes bad_sky with "bypasses":[] (what the bypass counter cannot see, plan 02 F8)
#   look.audit.<pack>    each of the eleven audited packs within its `max` (one smoke run of 120 frames each)
la_packs="arsenal_hockey biplane_duel bumper_kart_football duel half_court hockey hokej parkour robot_soccer shield_wall seed_paddle"
if [ -z "$FILTER" ] || [[ "look.audit.fixture" == *"$FILTER"* ]]; then
  la_line="$(env -u TL_QUIET TL_LOOK_AUDIT=1 bash "$TL" smoke "--pack=$EX/bad_sky" --frames=120 2>/dev/null | tr -d '\015' | grep -a -o '\[look\] audit .*' | tail -1)"
  la_why=""
  if [ -z "$la_line" ]; then la_why="no [look] audit line"
  else
    la_sky="$(echo "$la_line" | grep -o '"sky_walls":[0-9]*' | cut -d: -f2)"
    la_far="$(echo "$la_line" | grep -o '"far":[0-9]*' | cut -d: -f2)"
    { [ "${la_sky:-0}" -ge 1 ] && [ "${la_far:-0}" -ge 1 ]; } || la_why="sky_walls ${la_sky:-?} far ${la_far:-?} (both must be 1 or more)"
  fi
  verdict look.audit.fixture "$la_why" "sky_walls $la_sky, flat_colors.far $la_far"
fi
check look.audit.blind 0 lint "--pack=$EX/bad_sky" -- '"bypasses":\[\]'
la_want=0
for la_p in $la_packs; do if [ -z "$FILTER" ] || [[ "look.audit.$la_p" == *"$FILTER"* ]]; then la_want=1; fi; done
if [ "$la_want" = 1 ]; then
  la_out="$(bash "$HERE/lookaudit.sh" audit $la_packs 2>&1)"
  for la_p in $la_packs; do
    la_r="$(echo "$la_out" | grep -a "^\(PASS\|FAIL\) audit $la_p " | head -3)"
    if [ -z "$la_r" ]; then verdict "look.audit.$la_p" "no audit verdict (${la_out:0:160})"
    elif echo "$la_r" | grep -q '^FAIL'; then verdict "look.audit.$la_p" "$(echo "$la_r" | tr '\n' ';')"
    else verdict "look.audit.$la_p" "" "${la_r#PASS audit $la_p }"; fi
  done
fi
