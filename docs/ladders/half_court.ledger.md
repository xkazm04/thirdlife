# half_court: the experiment ledger (plan 05, WP-05-07 and WP-05-08)

One row per behaviour change, kept or rejected, written before the run (hypothesis, the sheet figure it should move,
the guard cells) and closed with its figures. The rule is plan 05's "experiment rule"
(`docs/plans/week-2026-12-01/05-bot-ai.md`, section 4). The sheet is `tests/bot_sheet_<level>.gd` (one autopilot match a
level); ladder figures are `tl ladder` cells, quoted with hand, seeds and Wilson 95 % interval.

**Machine.** The night of 5-6 Dec had no baseline file (`docs/ladders/half_court.json`, WP-05-05, is held by the
owner's ruling 4 of 1 Dec: big ladders only on a machine he confirms quiet). The guard screen of this night is small:
four band cells before and after at 8 seeds (the plan asks 12), the same seeds, one cell job at a time through the
governor, on a busy machine (CPU 60-100 % from other projects). Busy-machine figures are wins, not times; a later quiet
read at 20 seeds replaces them. Before = main at `97fbb214` (pack 0.2.1); after = the lane tree (pack 0.2.2).

## WP-05-07: a reach you can see coming, rookies who bite

| # | Change | Hypothesis (written before the run) | Sheet figure, before -> after | Verdict |
|---|---|---|---|---|
| E1 | `brain.tell_f` 20: a reach or shove only once the carrier has been inside `steal.reach` for 20 frames; a man who means to shove (decided on frame 0 of that count, `shove_rate`) runs at the carrier on turbo for the whole count | `tell_min_f` rises from 3-4 (PRO, ALL-STAR) and 27 (ROOKIE) to 20 or more at every level | `tell_min_f`, seed 1: ROOKIE 27 -> 52, PRO 4 -> 53, ALL-STAR 3 -> 27; seeds 2 and 3: 57 / 53 / 24 and 33 / 48 / 47 | **kept**; the sheet's bound (20) is on |
| E2 | level key `bite` 0.7 / 0.35 / 0.1: a defender who sees a pump fake `react_f` to `react_f`+3 frames late within 1.9 m jumps at it with that chance, once per fake; the same rule for the person's mates | bites per fake seen at least 0.5 at ROOKIE, at most 0.25 at ALL-STAR (0 at every level before: nothing answered a fake) | a match is the wrong place to read it: 0 to 2 fakes at a rival in each of nine sheets (bots fake only into a hand within 1.4 m). Read instead in the new `tests/bot_bite.gd` (you walk at your guard and fake): before 0 bites at every level (20 / 15 / 24 fakes pressed; main's brain sees no fake); after, seeds 1 / 2 / 3: ROOKIE 10 of 10, 15 of 19, 15 of 18; PRO 7 of 22, 7 of 24, 7 of 24; ALL-STAR 0 of 23, 3 of 17, 1 of 19 | **kept**; bounds on in bot_bite |
| P1 | the pilot fakes | not run: `shoot.fake_before_f` is still 3 (area 01's number, owner decision 2 unanswered), so no hand but `perfect` can press a fake on a cleared ball (plan F7) | - | not run |
| E3 | the level's stats (`aim`, `speed`) | not run: owner decision 2 unanswered; ALL-STAR `aim` stays 1.05 and the sheet reports it | `aim_max` 1.05 | not run |
| E0 | off-ball men pick a spot every 90 frames, not 120 (the plan's form) | `idle_max_f` (151 / 325 / 408 on main) falls under 120 | after E1+E2: 204 / 411 / 385; with E0: 412 / 368 / 385. The pick is deterministic: it chose the same spot again, and the guards of still men stood with them | **rejected** |
| E0b | E0 plus a cut: the spot a man stands on is never picked again at once | the same | seed 1: 63 / 318 / 88; seed 2: 69 / 73 / 90; seed 3: 64 / 98 / 92. The one long stretch left (PRO seed 1, 318 f) is a guard on a carrier cornered at the baseline: his gap (1.4) is outside his reach (1.25), so he neither reaches nor moves | **kept**; no idle bound (seed 1 PRO fails it); reported |

| F1 | (found, not an experiment) a bot whose ball is taken drops its queued presses | on the merged tree of 6 Dec `bot_match_auto` failed on a hand pop: the autopilot faked, the ball was stolen during the fake, and the bot's queued shot (pressed 17 frames after a fake, `_shoot`) went off as a jump straight out of `hc_fake`. The queue predates this package; the new steals and bites made the case appear on seed 1 | - | **kept**: the bot drops its planned presses when the ball is stolen or knocked loose; `bot_match_auto` passes, and only it and `bot_sheet_pro` changed hash with it |

Guard cells: see "Guard screen" below.

## Guard screen

Night of 5 Dec, busy machine, 8 seeds, before = main `97fbb214`, after = the lane tree (E1, E2, E0b):
rookie_newcomer 6 of 8 -> 6 of 8 (Wilson 41..93 both); pro_regular 3 of 8 (14..69) -> 5 of 8 (31..86); allstar_sharp 0 of 8
(0..32) -> 3 of 8 (14..69); rookie_idle 0 of 8 -> 0 of 8. No band cell moved by 4 wins or more; the intervals overlap.

Night of 6 Dec, against the baseline `docs/ladders/half_court.json` (6 Dec, `63c87f95`, pack 0.2.1, 40 seeds on the band
cells), 20 seeds of the lane tree merged with main (pack 0.2.3: E1, E2, E0b, F1 and lane easy's WP-01-10):

| Band cell | Working band (plan 05, section 3) | Baseline 6 Dec, 40 seeds | Lane tree, seeds 1-20 | In band |
|---|---|---|---|---|
| rookie newcomer | at least 10 of 20, aim 14 to 18 | 30 of 40, 75 % (60..86) | 17 of 20, 85 % (64..95) | yes (was yes) |
| pro regular | 8 to 12 of 20 | 20 of 40, 50 % (35..65) | 11 of 20, 55 % (34..74) | yes (was yes) |
| allstar sharp | 3 to 7 of 20 | 2 of 40, 5 % (1..17) | 5 of 20, 25 % (11..47) | yes (was under) |
| rookie idle | at most 5 of 20 | 0 of 40 | 0 of 20 | yes |

`tl ladder --compare docs/ladders/half_court.json`: no cell moved (every pair of intervals overlaps); 0 of 20 hashes equal
on every cell (the rivals' rules changed, as intended). The one change of note is ALL-STAR through the sharp hand, 5 % to
25 %: the reach now waits 20 frames, so a sharp hand that moves the ball is reached less often. Not quiet-machine
figures: the night of 6 Dec ran other lanes beside it (CPU 26-74 %); wins do not depend on it.

## WP-05-08: harder rivals help each other, and the pass answers it

| # | Change | Hypothesis (written before the run) | Figure | Verdict |
|---|---|---|---|---|
| S | `scripts/brain.gd` split: the defence and the state move to `scripts/brain_def.gd` (brain.gd extends it) | none: a move, so the help fits under the size rule (brain.gd would be 579 lines) | - | kept |
| E4 | level key `help` 0.0 / 0.5 / 0.9 and `brain.help_d` 7: on a beaten drive the nearest free defender to the carrier's line, not his own man, steps 1.6 m in front of him for twice his `think_f`, once an episode | help per beaten drive at most 0.1 at ROOKIE, at least 0.7 at ALL-STAR (0 before: no help code) | sheets, seeds 1-10 (one autopilot match each), the rivals: ROOKIE 0 of 13, PRO 18 of 26 (0.69), ALL-STAR 12 of 12; the person's PRO mates 1 of 2, 13 of 22, 21 of 36 | **kept** |
| E5 | the man whose guard left to help goes to the nearest spot inside the arc on his own side | the carrier's own pass and catch-and-shoot rules find him | the band cells below (no `pronopass` cell exists on disk to read the plan's pass ablation) | kept, unproven by an ablation |

How E4 differs from the plan, and why (the code wins): (1) a "beaten drive" is the carrier past his own guard (the guard
no longer 0.3 m ahead on his line to the rim, or 1.2 m off it, or down), not `_beaten()`'s "nobody of theirs within 2.6 m
nearer the rim": with that rule a drive at PRO and ALL-STAR was almost never beaten (the off-ball guards sag into the
paint) and at all levels it flickered for a frame or two. (2) An episode counts once it has lasted the defenders'
`react_f`, and the helper answers on that frame if he is free, not at his next plan: at the plan tick 4 of 8 drives got
help at ALL-STAR, as the tick often fell after the drive had ended. (3) One match has 0 to 3 beaten drives a side, so the
sheet judges help only from 8 in a match (seed 1 ALL-STAR read 2 of 3, a sample, not a verdict); the read is the
ten-seed table above. A staged "drive past your guard" test was tried and dropped: a scripted drive almost never beats
a PRO or ALL-STAR guard (0 to 2 beaten in 5 to 20 drives a level).

Guard screen of WP-05-08 against `docs/ladders/half_court.json` (`tl ladder --compare`, pack 0.2.4, the lane tree):

| Band cell | Working band | Baseline 6 Dec | After WP-05-07 (seeds 1-20) | After WP-05-08 | In band |
|---|---|---|---|---|---|
| rookie newcomer | at least 10 of 20, aim 14 to 18 | 30 of 40 (60..86) | 17 of 20 (64..95) | seeds 1-20: 11 of 20 (34..74); seeds 21-40: 19 of 20 (76..99); together 30 of 40, as the baseline | yes |
| pro regular | 8 to 12 of 20 | 20 of 40 (35..65) | 11 of 20 (34..74) | 9 of 20 (26..66) | yes |
| allstar sharp | 3 to 7 of 20 | 2 of 40 (1..17) | 5 of 20 (11..47) | 3 of 20 (5..36) | yes |
| rookie idle | at most 5 of 20 | 0 of 40 | 0 of 20 | 0 of 20 | yes |

No interval apart from the baseline. The fall of rookie newcomer on seeds 1-20 (17 to 11) is the reshuffled stream, not
the help: the rookies never help (`help` 0) and the person's mates helped once in ten ROOKIE sheets; seeds 21-40 read 19
of 20 and the forty seeds equal the baseline. 0 hashes equal (the stream moved).

## Day of 7 Dec: the owner's yes to the pump fake (lane fake)

The owner (7 Dec): "Yes to both": widen the fake window to 9 frames, and ALL-STAR's hidden shooting bonus to 1.0.

| # | Change | Hypothesis | Figure | Verdict |
|---|---|---|---|---|
| P1' | `shoot.fake_before_f` 3 -> 9: Space let go within 9 frames of the press is a pump fake, held longer a shot | a person's tap (4 to 9 frames) fakes; a hold shoots; before, no finger could fake on a cleared ball | `tests/bot_fake_window.gd` (selftest `half_court.fake_window`, block 985): on main 4, 6, 9, 10, 12, 20 frames all shoot; now 4, 6, 9 fake and 10, 12, 20 shoot | **kept** (the owner's ruling) |
| E3 | ALL-STAR `aim` 1.05 -> 1.0 | no level shoots better than the shot is worth (`docs/GAME-QUALITY.md`: never hidden help); the sheets now fail any `aim` over 1.0 | `aim_max` 1.05 -> 1.0 | **kept** (the owner's ruling) |

`bot_bite.gd` now fakes with a person's 6-frame tap (it pressed for 1 frame before) and shares its 34000 frames across the
levels, so a level where you seldom hold the ball (ROOKIE) reads enough fakes. `bot_ball_scenes`' early release is now
held 11 frames (8 is a fake).

Guard screen (pack 0.2.5, `tl ladder --compare docs/ladders/half_court.json`):

| Band cell | Working band | Baseline 6 Dec | 7 Dec | In band |
|---|---|---|---|---|
| rookie newcomer | at least 10 of 20, aim 14 to 18 | 30 of 40 (60..86) | seeds 1-20: 12 of 20; 21-40: 17 of 20; together 29 of 40 (57..84) | yes |
| pro regular | 8 to 12 of 20 | 20 of 40 (35..65) | seeds 1-20: 8 of 20; 21-40: 7 of 20; together 15 of 40 (24..53) | at its lower edge (7.5 of 20) |
| allstar sharp | 3 to 7 of 20 | 2 of 40 (1..17) | 5 of 20 (11..47) | yes |
| rookie idle | at most 5 of 20 | 0 of 40 | 0 of 20 | yes |

The fake window does not move pro regular: six seeds of that cell played with `fake_before_f` 3 and 9 hash the same
(the pilot never taps Space short with the ball at PRO). Its fall from the baseline came with the rivals of WP-05-07/08
(11 of 20, then 9 of 20, seeds 1-20); the intervals overlap. A finding for the next rivals package, not this one.
