Lane ladder, round 4: WP-05-04a, half_court's pilot (night of 2-3 Dec, tree at 47caefbe plus the edits below).

What changed:
- tests/support/pilot.gd:
  - LATE and the early let-go of `18 - LATE` are gone. The first time the pilot sees its own gather or air_shot, it computes
    the top of the jump once: gather `f + 12 + 18 - af`, or air_shot `f + 18 - af`. It then calls
    hand.release_at(&"shoot", top). The two safety releases stay (the 60-frame clock; the act ending without a top).
  - The pilot's rng seed is `seed*7919 + level*31 + 7` for every hand. The plan said +5, but 7 is the stream that regular
    and perfect already had (both names have 7 letters), so the perfect cells keep their hashes.
- scripts/brain.gd: `choices` {bite, fake_seen, beaten, help} all at 0, and _note(). scripts/main.gd shows it as
  pack_state()["mind"].
- pack.json: version 0.2.1, kernelApi 1.32. README: one line on the pilot's rule.
- No selftest cases added or changed, so there are no case-list rows.

Proofs (2-seed and 1-seed files saved BEFORE any edit, .tl/lane/hc_before_*.json):
1. Pilot only: tl ladder --compare on rookie/pro/allstar_perfect, seeds 1-2: "unchanged frame for frame". Each cell had
   2 seeds in both, same hash 2, same result 2.
2. Plus the mind key: the same compare gives "same results, state differs". Every cell had same result 2 and same hash 0.
3. All 15 cells, seed 1, after both steps, against the before file:
   - Idle and perfect cells: same results, state differs (as expected).
   - Non-perfect cells: results moved, as expected for a timing change.
   - These are single seeds and prove nothing about difficulty. The re-read is WP-05-05.
   - Every non-idle cell's hand stats show timed > 0, with timed_late 0 (seed 1). For example: rookie_regular 3, pro_sharp 9,
     allstar_regular 9, rookie_newcomer 5, allstar_newcomer 5, pro_regular 5.
   - Determinism: each cell's hash through tl ladder's staged copy equals the hash from a direct tl.sh run of the same
     seed (15 of 15 where both completed).
4. One-pack gate: TL_GATE_PACKS_DIR=<copy> tl check --tier full --only packs gives
   "PASS packs [1/1] found 1, completed 1; verb runs 9 of 9", exit 0.
5. node devx/bin/tl.mjs check --tier fast (through slot.sh k=1): exit 0. arch 13/13, assets 4/4, cards 3/3, devx.test
   302/302 (301 pass, 1 skipped by the environment), foreman.typecheck, lineage 4/4.

Look at this: 3 of 33 runs in the 1-seed pass ended in the watchdog (tick_timeout: about 253 ms of processor time in one
_pack_tick or _bot_tick, frames 4340 and 4615, exit 3). They were rookie_idle (in the ladder run), allstar_newcomer and
pro_regular (in direct runs). All three re-ran clean on the same seed: allstar_newcomer ee1eec53 and rookie_idle b25941ef
matched their other run, and pro_regular 98437309 matched its ladder run. rookie_idle has no hand and does not reach the
changed code paths except the seed. So I read these as one-off trips under machine load, not a fault in the change. But
the 21 runs before the change had none. Unexplained, not ruled out. Watch the packs step and the WP-05-05 runs for
tick_timeout in half_court.

Chords the hand breaks (report only, as the plan asks). Pilot intents against the game's counts, seed 1: shoves
pro_sharp 10 intents against 5 shoves, rookie_regular 3 against 1. Dunks rookie_regular 2 against 1. Shots match.
Shift+Q and Shift+Space are chords that the hand's separate key timing splits.

Changed: engine/packs/half_court/{pack.json, README.md, scripts/brain.gd, scripts/main.gd, tests/support/pilot.gd}.
Behaviour change: every half_court hash moves once (the mind key), and the non-perfect cells play differently (the
let-go timing). The game itself plays as before: the bots' decisions are unchanged and the new counters are all zero.
Next: WP-05-04b shield_wall pilot (tap_at for roll and block), then c (the kart flip, the biplane seed), then WP-05-05.
