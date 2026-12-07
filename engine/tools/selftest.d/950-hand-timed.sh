# WP-05-03 (lane ladder, night of 2 Dec): TLHand.tap_at / release_at, a press timed to a moment. ex_timed announces a
# crossing 60 frames ahead every 90 frames (20 crossings) and scores each press by its distance in frames to the nearest
# crossing (state: max_abs, max_early = the earliest press, presses).
#   hand_timed.perfect      perfect: 20 presses, every one at distance 0
#   hand_timed.spread       sharp, regular, newcomer: the largest distance is within half the reaction range plus 1
#                           (2, 3, 5 frames) and does not shrink from sharp to newcomer
#   hand_timed.late         a cue 3 frames ahead cannot be timed: the regular hand's every press is at least 5 frames late
#   hand_timed.plain        the red-first figure: a plain tap() on the crossing frame lands a whole reaction (8+) late
#   hand_timed.old_hashes   bots that never call the new members keep their hashes (read at c815eb49, before the change)
if [ -z "$FILTER" ] || [[ "hand_timed.all" == *"$FILTER"* ]] || [[ "$FILTER" == hand_timed* ]]; then
  ht_ex="$EX/ex_timed"
  check hand_timed.run_perfect 0 bot "--pack=$ht_ex" --test=tests/bot_timed.gd --seed=1 -- '"id":"bot.ok","ok":true' '"profile":"perfect"'
  why=""; p="$(number hand_timed.run_perfect presses)"; m="$(number hand_timed.run_perfect max_abs)"
  [ "$p" = "20" ] && [ "$m" = "0" ] || why="presses ${p:-none} of 20, largest distance ${m:-none} (wanted 20 and 0)"
  verdict hand_timed.perfect "$why" "20 presses at distance 0"

  why=""; prev=0; seen=""
  for ht in "sharp 2" "regular 3" "newcomer 5"; do
    read -r ht_p ht_lim <<< "$ht"
    check "hand_timed.run_$ht_p" 0 bot "--pack=$ht_ex" "--test=tests/bot_timed_$ht_p.gd" --seed=1 -- '"id":"bot.ok","ok":true' "\"profile\":\"$ht_p\""
    m="$(number "hand_timed.run_$ht_p" max_abs)"; p="$(number "hand_timed.run_$ht_p" presses)"
    { [ -n "$m" ] && [ -n "$p" ] && [ "$p" -gt 0 ]; } || { why="${why:+$why; }$ht_p: no figure"; continue; }
    [ "$m" -le "$ht_lim" ] || why="${why:+$why; }$ht_p: largest distance $m over $ht_lim"
    [ "$m" -ge "$prev" ] || why="${why:+$why; }$ht_p: largest distance $m shrank under $prev"
    prev="$m"; seen="${seen:+$seen, }$ht_p $m of $p presses"
  done
  verdict hand_timed.spread "$why" "largest distance in frames: $seen"

  check hand_timed.run_late 0 bot "--pack=$ht_ex" --test=tests/bot_timed_late.gd --seed=1 -- '"id":"bot.ok","ok":true' '"mode":"late"'
  why=""; e="$(number hand_timed.run_late max_early)"; t="$(number hand_timed.run_late timed_late)"
  { [ -n "$e" ] && [ "$e" -ge 5 ] && [ -n "$t" ] && [ "$t" -gt 0 ]; } || why="earliest press ${e:-none} frames (wanted 5 or later), late cues ${t:-none}"
  verdict hand_timed.late "$why" "earliest press +$e frames, $t late cues"

  check hand_timed.run_plain 0 bot "--pack=$ht_ex" --test=tests/bot_timed_plain.gd --seed=1 -- '"id":"bot.ok","ok":true' '"mode":"plain"'
  why=""; e="$(number hand_timed.run_plain max_early)"
  { [ -n "$e" ] && [ "$e" -ge 8 ]; } || why="earliest press ${e:-none} frames (a plain tap is a whole reaction late: 8 or later)"
  verdict hand_timed.plain "$why" "earliest press +$e frames"

  check hand_timed.run_old_pointer 0 bot "--pack=$EX/ex_pointer_hand" --test=tests/bot_aim_regular.gd --seed=1 -- '"id":"bot.ok","ok":true'
  check hand_timed.run_old_paddle 0 bot "--pack=$HERE/../seeds/seed_paddle" --test=tests/bot_win_regular.gd --seed=1 -- '"id":"bot.ok","ok":true'
  why=""; h1="$(field hand_timed.run_old_pointer state_hash)"; h2="$(field hand_timed.run_old_paddle state_hash)"
  [ "$h1" = "7e4ff927a1f03d439b067103558e04a76535ecb48064cb9c86ef619dc0349a9d" ] || why="ex_pointer_hand bot_aim_regular seed 1: ${h1:-none}"
  # seed_paddle re-pinned by lane rules R3 (7 Dec): the seed declares a key-less level_normal action (ctx.offer_levels, PACK.md
  # amendment of 2026-12-07) and the state hash covers every declared action by name; bodies and _pack_state() are unchanged
  # (hash part bodies_and_state bc93a9a4c892f2ab before and after, 1800 played frames), and the hand never names it.
  [ "$h2" = "64a0f9da455d111c27c3f189f333523507ee6ed2f0a29aedb827e80c8164286e" ] || why="${why:+$why; }seed_paddle bot_win_regular seed 1: ${h2:-none}"
  verdict hand_timed.old_hashes "$why" "ex_pointer_hand ${h1:0:16} as at c815eb49, seed_paddle ${h2:0:16} as at R3"
fi
