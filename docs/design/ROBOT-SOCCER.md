# Robot soccer: the design (WP-01-03, night of 2 Dec 2026)

**Status: unplayed.** Rules kept so far: R1 (section 7). No person has played `robot_soccer`. Every figure here is from a scripted or a planning hand,
named each time with its seeds and the file it came from, never from a person. Nothing on this page can tell whether the
game is fun; only the owner's hand can. This page passes the paper stages of `docs/design/METHOD.md` section 3 (evidence
[P]) and nothing more. What it promises: every rule change from the game the night of 29 Nov shipped is deliberate, has
a written reason, is measured before and after on the same seeds, and comes with one line saying what a player will feel.

What it is: the design the pack `engine/packs/robot_soccer` is changed toward, in the shape of
`docs/design/HOCKEY-BALANCE.md` (lane K8's page for hokej). Sources: the night's lane report
(`docs/shifts/2026-11-29-night/lanes/G-robot/REPORT.md`, "lane REPORT"), the week plan
(`docs/plans/week-2026-12-01/01-game-design.md`, F4 and F5), the rink core's rule switches
(`engine/cores/rink/CARTRIDGE.md`) and K8's experiment ledger (`engine/cores/rink/lab/experiments/LEDGER.md`). The
lab's tables behind every status: `docs/plans/week-2026-12-01/evidence/lab/`. Frames are at 60 a second.

How the hands are named on this page. **thirdjam's playtester** (novice, regular, good) is the rink core's scripted hand
(`engine/cores/rink/native/thirdjam/AI/JamPlaytester.cpp`) with sprint; **the planning hand** (plan-novice,
plan-regular, plan-good) is K8's human-limited hand that re-plans (`engine/cores/rink/lab/lab_plan.h`); **the idle hand**
gives no input at all. These three play in the native lab (`engine/cores/rink/lab/pack_cells.mjs`), no Godot. **TLHand**
(idle, newcomer, regular, sharp, perfect) is the kernel's hand through Godot (`tests/support/ladder_hand.gd`), the one
the night's lane read at 8 seeds a cell.

## 1. The method lines

```
FANTASY: I'm the striker bot: I ram through traffic, line up the big goal and hammer the ball in before their robots bash me off it. Sensation, challenge.
WORLD: robots 0.81 m tall; the pitch 64 x 46 m, 79 robot heights long; top drive 8.8 m/s, 11 heights a second; the goal 9 m, 11 heights wide; the rink core's follow camera.
TEARDOWN: Rocket League: the ball is hit, never carried; boost is a tank you spend (ours 3 s).
TEARDOWN: hokej, the Third Life cut: a carried puck stops on the goal line; a tap of the shot sends it in.
30 SECONDS: 0-5 s kickoff, you boost to the ball and touch it first; 5-15 s you carry past a slow rookie robot; 15-30 s at the big goal the screen says KICK, you press, it flies in, the horn sounds.
KILL IF: a newcomer drives the ball at the goal three times and never learns that it must be kicked.
KILL IF: the hammer flattens you and you cannot say which robot swung.
KILL IF: robots bunch in one knot round the ball so nobody drives into open grass.
KILL IF: at 0:2 after a minute nobody believes the match can turn.
```

Sources of the numbers: robots 0.81 m tall `engine/packs/robot_soccer/README.md` (the robots row); the pitch 64 x 46 m
and the goal 9 m `engine/packs/robot_soccer/data/robot.soccer.cartridge.json` (`game.rink`); top drive 8.79 m/s from the
gym (`tests/bot_gym.gd`, lane REPORT, parity table T1). 79 and 11 heights are those numbers divided by 0.81 m. The 3 s
boost tank: lane REPORT, T4 (180 frames).

## 2. The pillars

Each is a feeling, and names what it rules out.

**P1. The ball goes in by a kick.** At the big goal I have to choose to strike; the ball does not roll in because I
drove into the net with it.
- Rules out: walking the ball over the line; goals nobody chose.
- Measured fault: the night's 8-seed ablation (TLHand regular, pro) lost nothing without the kick: 4 of 8 without it, 3
  of 8 with it (lane REPORT, ablation table). The lab's reading of the same question is in section 5.
- The rule that closed the same hole in hockey: `net_carry_wall` (K8's E01b, `LEDGER.md`).

**P2. A hit is a choice with a price.** A bump, a shove or a tackle takes the ball from a robot that let you reach it; it
costs the hitter a cooldown or his speed when it misses; and I am not knocked over as a rhythm.
- Rules out: knockdowns as a rhythm (at most 3 a match on the human at pro: plan target T4); a hit with no cooldown; the
  ball taken by a body that only drove into the carrier.
- The rule that does it in hockey: `carry_holds_body` (K8's E03, `LEDGER.md`).

**P3. Three minutes, always alive.** Until the horn a goal can still turn it; a tie never ends without one more goal.
- Rules out: a match decided in its first minute; an end without a golden goal (the golden goal exists: lane REPORT,
  `tests/bot_round.gd`).

## 3. The loop

| Time | The decision |
|---|---|
| 3 s | carry one more length or kick now; bump, shove or tackle the carrier (or keep your line) |
| 30 s | a rush to the big goal: a kick or a strip; then the rush back |
| 3 min | the clock, the lead, the golden goal |

## 4. The verbs

The core's verb behind each key is the rink core's hockey verb under a robot name (`scripts/human_input.gd`, the pack
README's keys table, `data/skin.json`). Status today is the lab matrix at pro, the planning hand (plan-regular), 100
seeds a cell, paired by seed against the full hand (section 5); thirdjam's is its regular playtester at pro, 100 seeds.

| Verb (key) | Core verb | Cost | Reward | Window | Answer | Status today | Decision |
|---|---|---|---|---|---|---|---|
| drive (WASD) | skate | none | position | always | a faster or better placed robot | skating only: -99* (the hand cannot play without it) | keep |
| boost (Shift) | sprint | the 3 s tank | top speed | while the tank lasts | a hit; the empty tank | matters: -6.0* pp, -2.27* goals | keep |
| brake (Ctrl) | stop | your speed | a short stop | instant | a robot that holds its gap | matters in goals: -4.0 pp, -1.77* goals | keep |
| kick (left, with the ball; hold: charged) | shoot (tap, charge) | the carry ends | the ball at the goal | the release | a body in the lane | matters for the planning hand (-31.0* pp); dead in wins for thirdjam's (+0.0 pp, -1.12* goals): the ball is walked in | keep, repair (R1) |
| pass (right, with the ball; hold: lob) | pass, saucer | the carry ends | the ball up the pitch | the flight | a foot in the lane | costs the hand that uses it: +2.48* goals without it | keep; the pass's worth is open (as in hockey) |
| bump (right, without the ball) | check | a miss costs speed | a knockdown at speed | the wind-up | a braced or standing robot | dead alone (+1.0 pp, -0.72 goals) | keep, repair (R2) |
| shove (left, without the ball; hold: brace) | lift, brace | its cooldown | the strip, a shove | its reach | the spin, the far-side carry | within noise for the planning hand (-2.0 pp); thirdjam's: -1.98* goals | keep, repair (R2) |
| tackle (Space) | poke | a miss locks the foot | the ball, clean | a few frames | the body between | dead alone in both hands (+0.0 pp; -4.0 pp); with bump and shove the three cost -48.0* pp | **cut for the owner** (R2 rejected; section 7) |
| feint (wheel) | deke | a lockout | the defender commits | its frames | a tackle on the new side | dead (+0.0 pp, -0.01 goals) | cut candidate |
| spin (E) | spin | the tank, a slower drive | the ball behind the body | its frames | a bump on the tail | within noise (-2.0 pp, -0.84 goals) | cut candidate |
| hammer (F) | hip_check (`game.abilities`) | not in the cartridge today | - | - | - | does not exist (WP-01-06) | R3, not tonight |

A verb the matrix cannot make matter is listed here as a cut for the owner, never tuned in silence.

## 5. Today's measured status (the lab, before any rule change)

Read on 2-3 Dec 2026 on main at `5ccd2118`, the pack's pair `data/robot.soccer.cartridge.json` +
`data/robot.soccer.rules.json`, `rinklab-thirdlife.exe`, seeds 1-100 a cell, by
`node engine/cores/rink/lab/pack_cells.mjs` (raw tables and JSON:
`docs/plans/week-2026-12-01/evidence/lab/robot_soccer.main.txt`, `.json`). Every figure is a hand's, not a person's.

**Is the planning hand valid here?** Yes, by its own check: `rink.sh check-cartridge ... --defects` played it skating
only for 16 seeds at pro with its copies of the sim checked: 0 mismatches in 189,854 checks
(`evidence/lab/robot_soccer.check-cartridge.main.txt`).

**The ladder: wins, per cent (± one standard error), 100 seeds a cell.**

| hand | rookie | pro | all_star |
|---|---|---|---|
| idle (no input) | 7.0 ±2.6 | 0.0 ±0.0 | 0.0 ±0.0 |
| thirdjam's novice | 100.0 ±0.0 | 24.0 ±4.3 | 2.0 ±1.4 |
| thirdjam's regular | 100.0 ±0.0 | 92.0 ±2.7 | 68.0 ±4.7 |
| thirdjam's good | 100.0 ±0.0 | 100.0 ±0.0 | 91.0 ±2.9 |
| planning novice | 99.0 ±1.0 | 96.0 ±2.0 | 34.0 ±4.7 |
| planning regular | 100.0 ±0.0 | 99.0 ±1.0 | 75.0 ±4.3 |
| planning good | 100.0 ±0.0 | 99.0 ±1.0 | 90.0 ±3.0 |

The lab's hands are far stronger here than the kernel's TLHand through Godot was (lane REPORT: TLHand regular at pro 3
of 8). Both are scripted; neither is a person. At pro the planning hand wins 96 to 99 %, so a verb's worth at pro shows
in goal difference more than in wins.

**Goals walked in (a carried ball over the line).** On main, through the planning hand (regular) at pro: 1.02 a match
(both sides), 11 % of his side's goals; through thirdjam's regular playtester at pro: 0.72 a match, 10.5 % of his side's
goals. `check-cartridge` counts 108 / 72 / 47 walked goals in 100 playtester matches at rookie / pro / all_star.

**The verb matrix: the planning hand (regular) at pro, paired by seed against the full hand (99 %, goal difference
+6.84 a match). `*` = two standard errors or more.**

| cell | wins % | wins, points (±se) | goal difference a match (±se) |
|---|---|---|---|
| without the kick (`x-shoot`) | 68.0 | -31.0* (±4.9) | -5.64* (±0.44) |
| without the pass | 100.0 | +1.0 (±1.0) | +2.48* (±0.49) |
| without the bump (`x-check`) | 100.0 | +1.0 (±1.0) | -0.72 (±0.46) |
| without the tackle (`x-poke`) | 99.0 | +0.0 (±1.4) | +0.08 (±0.45) |
| without the shove (`x-lift`) | 97.0 | -2.0 (±2.0) | -0.67 (±0.45) |
| without boost (`x-sprint`) | 93.0 | -6.0* (±2.8) | -2.27* (±0.49) |
| without the brake (`x-stop`) | 95.0 | -4.0 (±2.4) | -1.77* (±0.49) |
| without the feint (`x-deke`) | 99.0 | +0.0 (±1.4) | -0.01 (±0.37) |
| without spin | 97.0 | -2.0 (±2.0) | -0.84 (±0.45) |
| without shove, bump and tackle together | 51.0 | -48.0* (±5.0) | -6.73* (±0.40) |
| skating only (`only-none`) | 0.0 | -99.0* | -10.74* |
| only the pass | 0.0 | -99.0* | -11.26* |
| only the bump | 1.0 | -98.0* | -9.78* |
| only the tackle | 6.0 | -93.0* | -9.37* |
| only the shove | 17.0 | -82.0* | -8.68* |
| only boost | 3.0 | -96.0* | -9.80* |
| only the brake | 2.0 | -97.0* | -10.10* |
| only spin | 0.0 | -99.0* | -10.38* |
| only the kick (`only-shoot+tap+charge`) | 2.0 | -97.0* (±1.7) | -9.79* (±0.43) |
| only the feint | not readable (section 8) | | |

**The same question through thirdjam's regular playtester at pro (92 %, 100 seeds), paired.**

| cell | wins % | wins, points (±se) | goal difference a match (±se) |
|---|---|---|---|
| without the kick | 92.0 | +0.0 (±4.0) | -1.12* (±0.38) |
| without the tackle | 88.0 | -4.0 (±3.7) | -0.84* (±0.38) |
| without the shove | 83.0 | -9.0 (±4.5) | -1.98* (±0.38) |
| without the bump | 95.0 | +3.0 (±2.2) | +0.08 (±0.28) |
| without shove, bump and tackle | 74.0 | -18.0* (±5.0) | -3.10* (±0.39) |

Without the kick this hand walks the ball in 4.5 times a match (both sides) instead of 0.72.

**What this says about F4 (the plan's reading of the night's 8-seed ablation).**
- The walked-in goal reproduces: about one goal in ten is carried over the line on main, by both hands, and taking the
  kick away turns the hand into a walker (planning hand 2.99 walked a match, thirdjam's 4.5).
- The dead kick reproduces through thirdjam's playtester (no cost in wins, -1.1 goals a match) but **not** through the
  planning hand: without the kick it already loses 31 points of wins at pro. Target T2's matrix bar (-30 points,
  starred) is met on main by the planning hand before any rule change.
- The dead tackle reproduces through both hands alone (planning +0.0 ±1.4; thirdjam -4 ±3.7 in wins); the three ways to
  take a ball hide each other: together they cost 48 points (planning) and 18 (thirdjam).
- Dead in wins and in goal difference for the planning hand at pro: the tackle, the feint, the bump; within noise: the
  shove, spin. The pass costs this hand (it scores 2.5 goals a match more without it), as it did in hockey (K8's T3).
- No verb wins alone: the best single verb is the shove at 17 % against the full hand's 99 % (T3's 60 % bar is met).

**T4 on main.** thirdjam's novice wins 100 % at rookie (bar: 85 %): met. The idle hand wins 7 / 0 / 0 % (bar: at most
25 % at every level): met. The human is knocked down 3.22 times a match at pro through the planning hand (regular),
4.67 through thirdjam's regular, 2.99 through its novice (bar: at most 3): **not met** on main by the regular hands.

## 6. The targets

From the week plan's section 3 (`docs/plans/week-2026-12-01/01-game-design.md`), the rows this game answers to.

| # | Target | Instrument | Today |
|---|---|---|---|
| T2 | No goal without a kick; taking the kick away costs the planning hand at least 30 points of wins at pro | `rink.sh check-cartridge` ("goals walked in"), the lab matrix, 100 seeds | walked goals at every level (72 in 100 playtester matches at pro); the planning hand without the kick -31.0* pp (met), thirdjam's +0.0 pp (dead) |
| T3 | Every kept verb costs its user when taken away (two standard errors at one level) and none wins alone (no single verb above 60 % of the full hand) | the lab matrix, planning hand, 100 seeds | costs: kick, boost, brake; dead or within noise: tackle, bump, shove, feint, spin; the pass costs its user; none wins alone (best 17 %) |
| T4 | Still a newcomer's game: thirdjam's novice wins at least 85 % at rookie, the idle hand at most 25 % at every level, the human knocked down at most 3 times a match at pro | the lab ladder, 100 seeds | 100 %; 7 / 0 / 0 %; 3.22 (planning regular), 4.67 (thirdjam regular): the knockdown row is not met on main |

## 7. The experiment ledger

One change at a time, from the pack as it stands (every kept change so far). Same cells before and after, same seeds
(1-100), both kinds of hand; kept only when its target moved and no row of T4 broke; otherwise rejected with its figures
and the file restored. A rejected change is a result.

| id | change | targets | verdict | what a player feels |
|---|---|---|---|---|
| R1 | `net_carry_wall`: a carried ball cannot cross the goal line; the hint KICK IT IN at the line | T2, T4 | **kept** | The ball stops on their goal line when you drive it in; you have to kick it. |
| R2 | `carry_holds_body`: the ball is taken with a key or not at all | T3, T4 | **rejected** | (nothing: the rule is not in the game) |
| R3 | the hammer (`hip_check` as F), bots use it | T3, T4 | **rejected** | (nothing: the hammer is not in the game) |
| R4 | a second wind on a two-goal lead | P3 | not started (WP-01-07) | |

### R1: the kick is the only way to score (3 Dec 2026, kept)

- Hypothesis: with a carried ball stopped on the goal line, taking the kick away costs both hands wins, and no row of T4
  breaks.
- Change: `"rules": {"net_carry_wall": true}` in `data/robot.soccer.rules.json` (the core's rule, K8's E01b); the hint
  KICK IT IN: LEFT BUTTON while the human holds the ball at the rivals' goal line for 20 frames, shown at least 90
  frames, at most 3 times a match (`data/kick_hint.json`, house estimates; `scripts/main.gd` `_kick_hint`). The
  90-frame hold is flagged for the owner's hand.
- Read: the same 23 cells before and after, seeds 1-100, paired
  (`docs/plans/week-2026-12-01/evidence/r1/r1.lab.txt`, `.json`); `rink.sh check-cartridge ... --seeds 100
  --plan-seeds 20 --defects` (`evidence/r1/r1.check-cartridge.txt`).
- The before side is the 2 Dec read of main's pair, reused. Selftest 804 rebuilt `rinklab-thirdlife.exe` after that
  read; the rebuilt exe plays pro.regular hash for hash, 100 of 100 (`evidence/lab/README.txt`). The Director accepted
  this as enough (3 Dec).

| row | before | after | paired (after - before) |
|---|---|---|---|
| goals walked in, check-cartridge (playtester, 100 matches a level) | 108 / 72 / 47 | 0 / 0 / 0 | |
| walked in a match, planning regular, pro | 1.02 | 0.00 | |
| planning regular at pro without the kick: wins against the full hand | -31.0* pp | -80.0* pp | -48.0* (±6.1) pp |
| thirdjam's regular at pro without the kick: wins against the full hand | +0.0 pp | -64.0* pp | -64.0* (±4.8) pp |
| thirdjam's novice, rookie (T4: at least 85 %) | 100 % | 100 % | +0.0 |
| idle hand, rookie / pro / all_star (T4: at most 25 %) | 7 / 0 / 0 % | 6 / 0 / 0 % | |
| the human's knockdowns at pro, planning regular / thirdjam regular (T4: at most 3) | 3.22 / 4.67 | 3.08 / 4.36 | not met before or after |
| full hands, wins | | within one standard error everywhere but: pro novice -6.0 (±4.0), pro plan-novice -6.0 (±3.7), all_star plan-regular -7.0 (±5.6), none starred | |
| goals a match | | 0.3 to 1.3 fewer for the hand's side at most cells (a walk-in is now a kick that can miss) | |

- Verdict: **kept.** T2 moved for both hands (no walked goal at any level; the kick now costs both kinds of hand,
  the scripted playtester for the first time). T4's two newcomer rows hold. The knockdown row was not met on main and
  is not made worse (a finding for the owner, not fixed here).
- The first 30 seconds (Godot, `tests/bot_first30.gd`, newcomer hand at rookie, seeds 1-4): the same on main and with
  R1. First touch at 105-111 frames; a first kick inside 1,800 frames on seeds 1 and 3 only; no goal of his side. The
  newcomer does not reach the goal line in his first 30 s, so the hint does not show there. In two whole rookie matches
  by the newcomer hand with the kick taken away (evidence only), the hint showed twice and once, 90 frames each.
- What a person will meet: a ball driven into their net stops on the line, and the line under the score says KICK IT
  IN: LEFT BUTTON. Whether that teaches or annoys, only a hand can say (the first KILL IF).

### R2: the ball is taken with a key or not at all (3 Dec 2026, rejected)

- Hypothesis (from K8's E03 in hockey): with `carry_holds_body`, a body that only drives into the carrier no longer
  takes the ball, so the take verbs (tackle, bump, shove) start to matter alone.
- Change tried: `"carry_holds_body": true` beside `net_carry_wall` in `data/robot.soccer.rules.json`. Restored after the
  read: the pack carries R1 only.
- Read: 29 cells before (the pack with R1) and after, seeds 1-100, paired, both hands
  (`docs/plans/week-2026-12-01/evidence/r2/r2.lab.txt`, `.json`).

| row | before (R1) | after (R1 + R2) | paired (after - before) |
|---|---|---|---|
| takes off a carrier without a key, a minute: planning regular / thirdjam regular, pro | 4.92 / 0.48 | 4.15 / 0.47 | the rule barely bites here |
| planning regular at pro without the tackle (`x-poke`): wins pp, goal diff | -1.0, -0.32 | +3.0, +0.82* | +1.0 (±1.0), +0.43 (±0.44) |
| ... without the shove (`x-lift`) | -3.0, -1.29* | +2.0, -0.44 | +2.0 (±2.0), +0.14 (±0.42) |
| ... without the bump (`x-check`) | -3.0, -2.07* | -4.0, -1.02* | -4.0 (±3.2), +0.34 (±0.45) |
| ... without all three | -56.0*, -7.08* | -62.0*, -6.76* | -9.0 (±6.8), -0.39 (±0.34) |
| thirdjam's regular at pro without the tackle | +1.0, -0.32 | -4.0, -0.09 | -2.0 (±4.0), +0.40 (±0.41) |
| ... without the shove | -15.0*, -1.95* | -16.0*, -2.11* | +2.0 (±6.4), +0.01 (±0.42) |
| ... without the bump | +5.0*, +0.36 | +0.0, +0.40 | -2.0 (±2.5), +0.21 (±0.38) |
| ... without all three | -22.0*, -2.81* | -22.0*, -2.92* | +3.0 (±6.4), +0.06 (±0.34) |
| thirdjam's novice, rookie (T4: at least 85 %) | 100 % | 99 % | -1.0 (±1.0) |
| idle hand, rookie / pro / all_star (T4: at most 25 %) | 6 / 0 / 0 % | 10 / 0 / 0 % | rookie +4.0 (±3.7) |
| the human's knockdowns at pro, planning regular / thirdjam regular | 3.08 / 4.36 | 3.00 / 4.65 | |
| full hands, wins | | all_star novice -6.0* (±2.4); all_star plan-novice -10.0 (±6.4), plan-regular -9.0 (±6.7), pro plan-novice -7.0 (±4.6) | |

- Verdict: **rejected.** No take verb's worth moved beyond its standard error in either hand, and takes without a key
  barely fell. The robots here seldom take the ball by body alone: 0.48 a minute for thirdjam's hand, where hockey's
  thirdjam showed 20 of 20 in the gym. The rule costs the weaker hands at all-star (one starred loss). The plan's
  acceptance wording ("the group at two standard errors, one single verb starred in one hand with the same sign in the
  other") is met by the shove, but it was met before R2 too. R2 did not do it, so R2 is not kept for it.
- What the matrix says instead, on the pack with R1 (the before column): the shove matters in both hands; the bump
  costs the planning hand goals and helps thirdjam's (opposite signs: not settled); **the tackle costs neither hand
  alone.** By the decision already made in the plan (WP-01-05), the tackle is written down as **a cut for the owner**,
  not repaired by new rules this week.
- R1 itself moved the take verbs, read across the two tables (main's matrix, section 5, and this before column; the
  same seeds, not one paired run). Planning hand without the shove: -0.67 to -1.29* goals; without the bump: -0.72 to
  -2.07* goals.

### R3: the hammer (3 Dec 2026, rejected, no tuning round)

- Hypothesis: the core's `hip_check` under the game's own name, held by every robot (F for the human; the bots through
  patch 0005, both teams), pays its user and stays a moment, not a removal.
- Change tried: `game.abilities` `[{"kind": "hip_check", "trigger": "mode", "cooldown_frames": 600, "magnitude": 0.5}]`;
  the sidecar's `bot_ability_share` 0.3, `bot_ability_skill` 0.5, `bot_ability_team` 0; the skin's `ability_names`
  `{"hip_check": "hammer"}`, the hip words and an about line. All restored after the read: the pack carries R1 only.
- Read: 23 cells before (the pack with R1) and after, seeds 1-100, paired
  (`docs/plans/week-2026-12-01/evidence/r3/r3.lab.txt`, `.json`); `check-cartridge ... --toys` (thirdjam's regular
  playtester with and without F at pro, 80 seeds; `evidence/r3/r3.check-cartridge-toys.txt`).

| keep criterion (the plan's) | read | met? |
|---|---|---|
| the toy pays its user at two standard errors | toys: 70 against 68 wins of 80 with and without F (+3 points, goal difference +0.76, "not clear yet"; F pressed 4.9 times a match); the matrix: thirdjam's regular at pro without F -3.0 (±4.8) pp, -0.55 (±0.35) goals | no |
| the hand with only the hammer wins under 60 % of the full hand | 0 % against 86 % | yes |
| the human knocked down at most 3 times a match at pro | thirdjam's regular 4.36 -> 9.70, planning regular 3.08 -> 6.88, thirdjam's novice 2.89 -> 7.81; all players: 11.1 -> 23.1 a match (check-cartridge) | no (and more than doubled) |
| thirdjam's novice wins 85 % at rookie | 99 % | yes |

Also moved, paired: the idle hand at rookie 6 -> 17 % (+11.0* ±4.2: the bots' hammers knock his opponents too); the
planning novice at pro -15.0* (±5.4) and at all-star -19.0* (±5.8); thirdjam's good at pro -5.0* (±2.2).

- Verdict: **rejected.** The hammer does not pay the human who holds it, and the bots' hammers more than double how
  often he is knocked down. The plan allows one tuning round on one number (the cooldown first). None was run: the
  knockdown bar (at most 3) was already missed on main (4.36 for thirdjam's regular) before any hammer, so no cooldown or
  share can make this experiment pass by the plan's own criteria. And a longer cooldown, the lever that would lower
  the knockdowns, would also make the toy pay less.
- For the owner (his ask of 27 Nov): as built tonight, the hammer is a knockdown flood whose holder gains nothing
  measurable. Worth one more experiment with a different shape: the bots swing rarely (share about 0.1) or only the
  rivals' strikers, and the T4 knockdown bar is settled first.

## 8. What this page does not know

- Whether any of it is fun: nobody has played it.
- How the lab's hands relate to a person. On this cartridge they win far more than the kernel's TLHand did through
  Godot (lane REPORT); K8 fitted the planning hand to hockey. Its own sim check is clean here (section 5).
- The feint alone: the planning hand's feint is gated by its shot verbs (`lab_plan.cpp` Allowed), so `only-deke+tap`
  plays the skating-only matches match for match. Only the feint taken away (`x-deke`) is read.
- The hammer, the camera in the corners (lane REPORT, question 1) and the look are other packages' and other areas'.
