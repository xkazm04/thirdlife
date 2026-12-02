# Every rig clip on one review sheet (challenge-2026-12-01 rigs-B): the clip plan (engine/rigs/review/clip_plan.gd) is
# derived from rig.clips() and the clips' own marks. rig.sheet.{all,marks,hold,setup,fight_kept} come from
# engine/rigs/review/clip_plan_case.gd (headless; fight_kept is a GUARD: the move lab's fight set keeps its tiles).
# rig.sheet.look: `LOOK_DRY=1 look.sh clip rig:<any clip>` prints the review.tscn arguments with --auto-clip (no Godot),
# review.gd refuses an unknown --auto-clip (exit 1) and plays get_up_left after fall_left (headless).
# rig.sheet.look_kept (GUARD): rig:walk, rig:skate, rig:jump print the arguments of the hand branches of 1 Dec.
# rig.sheet.lab: the kit lab's --sheet=biped_clips rows are rig.clips() (--list prints them headless and quits).
# A missing CLIPSHEET line or a stopped Godot run is a FAIL.
cs_names="rig.sheet.all rig.sheet.marks rig.sheet.hold rig.sheet.setup rig.sheet.fight_kept rig.sheet.look rig.sheet.look_kept rig.sheet.lab"
cs_wanted=0
for cs_n in $cs_names; do if [ -z "$FILTER" ] || [[ "$cs_n" == *"$FILTER"* ]]; then cs_wanted=1; fi; done
if [ "$cs_wanted" = 1 ]; then
  cs_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  cs_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && cs_engine="$(cygpath -m "$cs_engine")"
  cs_out="$(MSYS_NO_PATHCONV=1 timeout 200 "$cs_godot" --headless --fixed-fps 60 --path "$cs_engine" --script res://rigs/review/clip_plan_case.gd 2>&1 \
    | tr -d '\015' | grep -a '^CLIPSHEET \|SCRIPT ERROR\|Parse Error'; echo "CSRC ${PIPESTATUS[0]}")"
  cs_rc="$(echo "$cs_out" | sed -n 's/^CSRC //p' | tail -1)"
  for cs_c in all marks hold setup fight_kept; do
    cs_line="$(echo "$cs_out" | grep -a "^CLIPSHEET $cs_c " | head -1)"
    cs_why=""
    if [ -z "$cs_line" ]; then cs_why="no CLIPSHEET $cs_c line (Godot exit ${cs_rc:-unknown}; ${cs_out:0:200})"
    elif [[ "$cs_line" != "CLIPSHEET $cs_c ok"* ]]; then cs_why="${cs_line#CLIPSHEET $cs_c failed }"
    elif echo "$cs_out" | grep -aq 'SCRIPT ERROR\|Parse Error'; then cs_why="script error: $(echo "$cs_out" | grep -a 'SCRIPT ERROR\|Parse Error' | head -1)"
    elif [ "$cs_rc" != 0 ] && ! echo "$cs_out" | grep -aq '^CLIPSHEET .* failed '; then cs_why="the case run stopped (Godot exit $cs_rc)"; fi
    verdict "rig.sheet.$cs_c" "$cs_why" "${cs_line#CLIPSHEET $cs_c ok }"
  done

  # rig.sheet.look: look.sh reaches any clip by name; review.gd validates the name and applies the plan's setup
  if [ -z "$FILTER" ] || [[ "rig.sheet.look" == *"$FILTER"* ]]; then
    cs_why=""
    cs_dry="$(LOOK_DRY=1 bash "$HERE/look.sh" clip rig:hit_left "$OUT/cs_hit_left.mp4" 2>&1)"; cs_st=$?
    [ "$cs_st" = 0 ] || cs_why="look.sh clip rig:hit_left exit $cs_st: ${cs_dry:0:160}"
    [[ "$cs_dry" == *"res://rigs/review/review.tscn -- "*"--auto-clip=hit_left"* ]] || cs_why="${cs_why:+$cs_why; }no --auto-clip=hit_left in: ${cs_dry:0:200}"
    cs_rv="$(MSYS_NO_PATHCONV=1 timeout 120 "$cs_godot" --headless --fixed-fps 60 --path "$cs_engine" res://rigs/review/review.tscn --quit-after 30 -- --auto-clip=nope 2>&1; echo "CSRC $?")"
    cs_st="$(echo "$cs_rv" | tr -d '\015' | sed -n 's/^CSRC //p' | tail -1)"
    [ "$cs_st" = 1 ] || cs_why="${cs_why:+$cs_why; }review.gd --auto-clip=nope exit $cs_st, want 1"
    echo "$cs_rv" | grep -aq 'no clip nope (clips: idle, walk' || cs_why="${cs_why:+$cs_why; }no 'no clip nope (clips: ...)' line"
    cs_up="$(MSYS_NO_PATHCONV=1 timeout 120 "$cs_godot" --headless --fixed-fps 60 --path "$cs_engine" res://rigs/review/review.tscn --quit-after 150 -- --auto-clip=get_up_left --clip-at=60 2>&1 | tr -d '\015' | grep -a '^\[review\] ')"
    echo "$cs_up" | grep -aq '^\[review\] play fall_left at frame 60' || cs_why="${cs_why:+$cs_why; }get_up_left: no fall_left lead at 60 (${cs_up:0:200})"
    echo "$cs_up" | grep -aq '^\[review\] play get_up_left at frame 96' || cs_why="${cs_why:+$cs_why; }get_up_left: not played at 96 after the lie"
    verdict "rig.sheet.look" "$cs_why" "rig:hit_left -> --auto-clip=hit_left; nope refused; get_up_left after fall_left"
  fi

  # rig.sheet.look_kept (GUARD): the hand branches print the arguments they built on 1 Dec
  if [ -z "$FILTER" ] || [[ "rig.sheet.look_kept" == *"$FILTER"* ]]; then
    cs_why=""
    for cs_pair in "walk|--what=biped --mode=walk --speed=1.4 --turn=0 --view=side --frames=300" \
                   "skate|--what=biped --mode=skate --speed=5 --turn=0 --view=side --frames=300" \
                   "jump|--what=biped --mode=walk --speed=4.5 --jump-at=90 --jump-v=8.5 --turn=0 --view=side --frames=300"; do
      cs_k="${cs_pair%%|*}"; cs_want="${cs_pair#*|}"
      cs_dry="$(LOOK_DRY=1 RIG_ARGS= bash "$HERE/look.sh" clip "rig:$cs_k" "$OUT/cs_$cs_k.mp4" 2>&1)"; cs_st=$?
      cs_got="${cs_dry#*res://rigs/review/review.tscn -- }"
      [ "$cs_st" = 0 ] && [ "$cs_got" = "$cs_want" ] || cs_why="${cs_why:+$cs_why; }rig:$cs_k exit $cs_st printed '${cs_got:0:160}'"
    done
    verdict "rig.sheet.look_kept" "$cs_why" "walk, skate, jump as their hand branches"
  fi

  # rig.sheet.lab: the kit lab's biped_clips sheet rows are rig.clips()
  if [ -z "$FILTER" ] || [[ "rig.sheet.lab" == *"$FILTER"* ]]; then
    cs_clips="$(echo "$cs_out" | sed -n 's/^CLIPSHEET clips //p' | head -1)"
    cs_lab="$(MSYS_NO_PATHCONV=1 timeout 120 "$cs_godot" --headless --fixed-fps 60 --path "$cs_engine" res://kits_lab/lab.tscn --quit-after 30 -- --sheet=biped_clips --list 2>&1 \
      | tr -d '\015' | sed -n 's/^\[lab\] biped_clips rows //p' | head -1)"
    cs_why=""
    if [ -z "$cs_clips" ]; then cs_why="no CLIPSHEET clips line"
    elif [ "$cs_lab" != "$cs_clips" ]; then cs_why="lab rows '${cs_lab:0:200}' are not rig.clips() '${cs_clips:0:200}'"; fi
    verdict "rig.sheet.lab" "$cs_why" "$(echo "$cs_clips" | tr ',' '\n' | grep -c .) rows = rig.clips()"
  fi
fi
