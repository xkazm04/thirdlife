# Bot AI: week plan (2026-12-01)

Area 05: bots, opponents, teammates, the hand model (`TLHand`), the difficulty ladder and its tests. Read against main
at `e58344b0`. Nothing was run in Godot for this plan. Every figure is quoted from the repository with its hand, its
seeds and its source, or is marked as a house estimate. Frames are physics frames at 60 Hz.

Path shorthand, used only where a line would otherwise not fit: under a heading or in a table row that names one pack,
`scripts/...`, `data/...` and `tests/...` mean `engine/packs/<that pack>/...`; a path that starts with a pack's folder
name (`half_court/tests/...`) is under `engine/packs/`; `PROOF-G-<lane>.md` and `G-<lane>/REPORT.md` are under
`docs/shifts/2026-11-29-night/lanes/G-<lane>/`; `01-game-design.md` is in this folder. Every other path is from the
repository root.

## 1. Verdict in ten lines

1. The ten house packs hold seven bot brains, none shared between packs except by copying: six in GDScript (2,961
   lines), thirdjam's native one under three packs, none in parkour. The kernel shares two blocks, `TLHand` and
   `TLSteer`. Every test pilot uses the first; one pack uses the second.
2. Levels differ mostly by numbers (reaction, error, rates). Only the duel family (archetypes, reads, gank), the kart
   (rotation) and thirdjam's switches change what a rival does. Two tables give rivals what the player cannot have:
   half_court ALL-STAR shoots with its odds times 1.05, and on the cartridge hokej ships with, all-star opponents
   average 1.08 of the human's speed.
3. The ladder is not usable as an instrument today. `tl ladder` finds 0 cells in six of ten packs, the six new games are
   quoted at 6 to 10 seeds from lane notes, some figures predate the last code change, and the interval is the normal
   approximation.
4. The test pilot is the largest uncontrolled variable: eleven hand-written pilot files, a known timing defect (duel), a
   second one of the same kind found here (the kart's flip), plans that change with the hand (arsenal), a mind stronger
   than the top level (biplane).
5. The week buys one outcome: in half_court, bumper_kart_football and shield_wall the rivals are fair by data, readable
   by a 20-frame rule and different by level in what they do, and their ladders are read on main through the newcomer,
   regular and sharp hands at 20 to 40 seeds with Wilson intervals, from a committed baseline file.
6. Days 1 to 3 build the instrument and honest pilots. Days 4 to 6 change behaviour in two games and re-read the third.
   Day 7 integrates.
7. Left out on purpose: the rink core's native bots (hokej, arsenal_hockey, robot_soccer; area 01 works those through
   the lab), the old hockey pack, the duel's game (its pilot only, on the owner's word), parkour (no opponents), and new
   shared kernel AI blocks beyond a timed press.
8. No figure here claims fun. A bot figure can fail a game and can guard a regression; only a person's hand passes it
   (`docs/design/METHOD.md:24-35`).
9. Nothing in days 1 to 3 waits for the owner. Days 4 to 6 want five answers (section 7, items 1 to 5): the house bands
   and the idle rule, half_court's level stats and its pump fake, the duel pilot, the kart's yield rule, the biplane's
   bait.
10. Machine time is the limit, not builder time: about 4,500 Godot runs (house estimate), at most 3 at once under the
    CPU rule of 29 Nov.

## 2. Current state (evidence)

### F1. `tl ladder` cannot read six of the ten house packs

- `findCells` takes cells from the manifest's `tests` only (`devx/lib/commands/ladder.mjs:35-41`). The runner refuses a
  test that the manifest does not list (`engine/kernel/runner/pack_life.gd:170-172`).
- On the night of 29 Nov the Director took the ladder cells out of the six new packs' manifests so the gate would not
  play them (`docs/shifts/2026-11-29-night/VERDICT.md:134`;
  `docs/shifts/2026-11-29-night/lanes/G-court/PROOF-G-court.md:371-372`).
- Calling `findCells` on every pack today (a file read, no Godot): hockey 15 cells, duel 16, parkour 6. arsenal_hockey 0
  of 15 on disk, half_court 0 of 15, shield_wall 0 of 30, robot_soccer 0 of 28, biplane_duel 0 of 35,
  bumper_kart_football 0 of 23. hokej has no cell on disk. 146 of 183 cells on disk are invisible to the tool.
- Each lane wrote its own wrapper that copies the pack and rewrites the manifest
  (`docs/shifts/2026-11-29-night/lanes/G-court/tools/ladder.sh`, and the same file under `G-kart`, `G-plane`,
  `G-robot`, `G-arsenal`). Four of them hard-code `.claude/worktrees/d29-*`, which no longer exist.
- Three READMEs still give the command that finds nothing (`engine/packs/half_court/README.md:61`,
  `engine/packs/shield_wall/README.md:54`, `engine/packs/arsenal_hockey/README.md:47`). Three point at the dead lane
  tools (`engine/packs/biplane_duel/README.md:55`, `engine/packs/bumper_kart_football/README.md:39`,
  `engine/packs/robot_soccer/README.md:41`).
- The contract still says every cell is "also listed in `tests`" and "the gate runs one seed of each"
  (`contracts/PACK.md:205`).

Cost: nobody can re-read a difficulty figure of six shipped games on main with the house command. Sure: read; the cell
counts were reproduced.

### F2. The figures in the READMEs are too thin and partly stale

- Seeds a cell: hockey 20 (`engine/packs/hockey/README.md:238-249`), duel 8 (`engine/packs/duel/README.md:202-214`),
  robot_soccer 8 (`docs/shifts/2026-11-29-night/VERDICT.md:47`), half_court, bumper_kart_football, shield_wall,
  biplane_duel and arsenal_hockey 6 (`PROOF-G-court.md:442-448`, `PROOF-G-kart.md:400-406`,
  `PROOF-G-shield.md:269-276`, `engine/packs/biplane_duel/README.md:42-44`, `PROOF-G-arsenal.md:413`).
- The lanes say so themselves: "Not monotone in two places, both inside the noise of 6 seeds"
  (`PROOF-G-court.md:452-454`); "With 6 seeds a cell the 95 % intervals are wide (3 of 6 = 10..90 %)"
  (`PROOF-G-shield.md:281-282`). A landing was refused on one win of six (`G-court/REPORT.md:156-159`).
- Stale: half_court was last read at 6 seeds before round 6 (`b5855495`) and its fix (`0cf0bc62`) landed, so main's
  half_court has no ladder. shield_wall's 20-cell ladder was read through the pilot that pressed late; after the pilot
  fix only three rows were re-run (`PROOF-G-shield.md:355-357`).
- The interval is the normal approximation (`devx/lib/commands/ladder.mjs:56-60`): 20 of 20 prints 100 (100..100) and 0
  of 20 prints 0 (0..0). The cards' judge already uses Wilson (`devx/lib/cards/hands.mjs:10-15`: 20 of 20 is 84..100).
- No figure has a file behind it. The tables are prose; the raw output lived in `.tl/`, which is gitignored.
- History shows the size of the noise: on hockey the same cell read 40 % at 20 seeds and 53 % at 40
  (`engine/packs/hockey/README.md:230`).

Cost: a week of tuning toward noise, or no tuning at all. Sure: read.

### F3. What the tool itself gets wrong

- A result without a boolean `won` counts as a loss with no warning (`ladder.mjs:52`: `won: b.won === true`). The
  cards' judge fails such a run as unread (`devx/lib/cards/hands.mjs:30`).
- Draws are counted as "goals for equals goals against" (`ladder.mjs:78`), so a pack that reports no goals shows every
  run as a draw.
- The table prints hockey's columns for every game: period 2, passes reached, down %, his shots (`ladder.mjs:109-111`).
- The default is 6 Godot at once (`ladder.mjs:17`). The owner's rule of 29 Nov is CPU under 70 %
  (`docs/shifts/2026-11-29-night/VERDICT.md:120-124`); the night's governor allows 3 a command and 5 in all
  (`docs/shifts/2026-11-29-night/tools/slot.sh`).
- A cell's time is printed as 0 ms (`ladder.mjs:112`), so nobody can budget a run.

Sure: read.

### F4. The pilot is the variable nobody controls

A ladder cell is (the level's bots) x (the pack's pilot script) x (the hand). The hand is shared kernel code. The pilot
is written again in every pack: `tests/bot_hockey.gd`, `tests/support/pilot.gd` in duel, shield_wall, half_court and
bumper_kart_football, `hand_pilot.gd` in biplane_duel, `ladder_hand.gd` in robot_soccer, `player.gd` and
`player_s3.gd` in arsenal_hockey, `run_hand.gd` in parkour, `bot_match_hand.gd` in hokej: eleven files, 2,880 lines.

- **Two reactions on one timed press (duel).** The duel's pilot schedules its parry for the blade's arrival and its
  roll before it (`engine/packs/duel/tests/support/pilot.gd:102`, `:105`); `TLHand.tap` then adds the hand's reaction
  (`engine/kernel/api/tl_hand.gd:126-127`), so a regular hand's guard rises after the blade is live. The shield_wall
  lane found it and fixed its own copy by sending the press early by the mean reaction
  (`engine/packs/shield_wall/tests/support/pilot.gd:22`, `:46`, `:119`, `:122`; `PROOF-G-shield.md:320-327`). The
  duel's was "left alone, the Director's ruling" (`PROOF-G-shield.md:327`); fixing it is an open ask
  (`docs/shifts/2026-11-29-night/VERDICT.md:93`). The Foreman hands the duel's pilot to builders as the model
  (`foreman/src/templates.ts:213`).
- **The same kind of defect in the kart's flip (found by this plan).** The flip is two jump taps 8 frames apart; the
  pilot sends them as two independent `hand.tap` calls
  (`engine/packs/bumper_kart_football/tests/support/pilot.gd:156-165`), each with its own reaction draw
  (`engine/kernel/api/tl_hand.gd:126-131`). The gap between the two presses is then 8 plus the difference of two
  reactions, and never under the first tap's own length plus one: 6 to 13 frames for the regular hand and 7 to 17 for
  the newcomer, where the plan means 8. The lane measured "the flip shows no effect" (`PROOF-G-kart.md:350`). Whether
  the pilot explains any of that is inferred, not measured.
- **A third workaround of the same kind.** half_court's pilot lets go of a shot early by a table of its own
  (`engine/packs/half_court/tests/support/pilot.gd:36`, `:158`).
- **Pilot draws that change with the hand's name.** half_court and biplane seed the pilot's own generator with
  `hand_profile.length()` (`half_court/tests/support/pilot.gd:44`, `biplane_duel/tests/support/hand_pilot.gd:31`):
  regular and perfect (7 letters) share one stream, sharp and newcomer get others. Hands are then compared on
  different pilot decisions. duel and shield_wall do not do this (`duel/tests/support/pilot.gd:37`).
- **A plan per hand.** arsenal_hockey's player changes its shot range, sprint, shot length, pass rule and press
  distance with the hand (`engine/packs/arsenal_hockey/tests/support/player.gd:20`, `:237`, `:262`, `:270`, `:278`,
  `:294`). The kart's pilot is the opposite, "one plan for every hand" (`bumper_kart_football/tests/support/pilot.gd:112`).
- **A pilot stronger than the top level.** The biplane's pilot flies the game's own rival mind with settings above the
  ACE: a look every 8 frames against 10, 1.5 degrees of aim error against 3.4, a tail noticed after 10 frames against
  14 (`biplane_duel/tests/support/hand_pilot.gd:23-24`; `biplane_duel/data/tune.json:18`). Its "newcomer" is that mind
  with slow fingers.
- **Exact eyes.** Every pilot reads the true state on the frame; the hand delays only the keys. The rulings page says
  it: "`TLHand` is a person-like hand, but it drives a bot that reads the true puck position"
  (`docs/research/hockey-teardown/RULINGS.md:26`).
- **`ok` means "won" in one pack.** `robot_soccer/tests/support/ladder_hand.gd:218` returns `"ok": won`; the contract
  says a hand test passes "when it played to the end and the hand acted, not when it won" (`contracts/PACK.md:205`).

Cost: a ladder row can be the pilot's defect. Two lanes lost hours to exactly that (`PROOF-G-kart.md:177-183`,
`PROOF-G-shield.md:320-332`). Sure: read; the flip's effect is inferred.

### F5. How each pack's bots decide, and what a level changes

| Pack | Decision code | Shape | A level changes what rivals do | A level changes numbers |
|---|---|---|---|---|
| hockey | `scripts/ai/brain.gd` (301 lines), `carrier.gd`, `roles.gd`, `sense.gd`, `keeper.gd` | roles from a delayed view, a decision every 15 frames staggered by skater, a utility choice for the carrier, steering through `TLSteer` | nothing | reaction 18 / 12 / 7, thrust scale `red_skill` 0.55 / 0.795 / 0.83, aim spread, check thresholds; the goalie's reaction, speed, glove and poke (`data/levels/*.json`) |
| half_court | `scripts/brain.gd` (419) | one brain for five bots: a plan every `think_f` frames, a late answer to a shot, steering to fixed spots and fixed marks | rates of steal, shove, fake and drive; the guard's gap | `react_f` 26 / 14 / 8, `think_f`, jump and release error, `aim` 0.9 / 0.95 / 1.05, `speed` 0.85 / 1 / 1 (`data/tuning.json:24-26`) |
| bumper_kart_football | `scripts/bot/brain.gd` (327) | roles by rank to the ball, an intercept on the predicted path, macros for the jump and the flip, lapses | `rotate` 0 / 0.7 / 1.0 (all chase, two roles, three roles), demolition hunts, kickoff boost and flip, pad use | reaction 20 / 11 / 6, aim error, wobble, `throttle` 0.9 / 1 / 1 (`data/bots.json`) |
| biplane_duel | `scripts/pilot.gd` (137) | four plans (chase, defend, reverse, home), a look every `think_f` frames, bursts and rests | boost from PRO, brake at ACE, roll and loop chances | look 22 / 14 / 10, aim error, lead, `stick` 0.75 / 0.8 / 1.0 (`data/tune.json:16-18`) |
| duel | `scripts/brain.gd` (580) | sees the player `react` frames late, one defence decision per attack, punishes openings, strings with the ender swapped by a read, push and breath | three archetypes by defence, read share, strings, a second phase | react 30 / 22 / 18 / 15, defend share, return window, pace; hp 110 / 100 / 85, walk 2.0 / 2.6 / 3.0 (`data/rivals.json`) |
| shield_wall | `scripts/brain.gd` (598: the duel's file with 24 lines added), `locks.gd`, `clumsy.gd` | the duel's mind for three fighters; who faces whom | `gank` 0 / 0.25 / 0.5 / 0.7 (join the partner on a turned back), level 0 fumbles and swings early, the pair of raiders | as the duel |
| hokej, arsenal_hockey, robot_soccer | native `engine/cores/rink/native/thirdjam/AI/JamAICore.cpp` (2,728 lines, not read), levels in `DifficultyProfile.cpp` and in a pack's `*.rules.json` | thirdjam's brain | switches by level: intercept, lift, pass out, read lanes, one-timer, deke, hunt radius, sprint share, check threshold | `SpeedScale` 0.85 at rookie and 1.15 at all_star, `RedSkill` 0.80 and 0.9; reaction 0 frames at both (`DifficultyProfile.cpp:38`, `:80`, `:91`, `:136`) |
| parkour | none | a course | | |

So the answer to "behaviour or numbers" is: numbers in hockey; mostly numbers with a few rates in half_court and
biplane; behaviour and numbers in the kart, the duel family and thirdjam. Only the duel family has rivals that differ
from each other as characters. half_court's Crane, Pip and Moss are one brain with a fixed mark each
(`half_court/scripts/brain.gd:12`); checklist item 10 asks for two archetypes with distinct rules
(`docs/GAME-QUALITY.md:289`). Sure: read, except the native brain.

### F6. Stats a player cannot have, and help he cannot see

The handbook's rule: "Never faster stats, never hidden help" (`docs/GAME-QUALITY.md:35-36`); checklist item 14: "AI
within player limits" (`:293`).

- **half_court ALL-STAR shoots better than the same shot is worth.** `shot_odds` multiplies a bot's odds by its
  level's `aim` (`engine/packs/half_court/scripts/sim_ball.gd:117-118`); ALL-STAR's is 1.05
  (`data/tuning.json:26`). The person's two mates always play at PRO (`scripts/sim_base.gd:110-114`), so they shoot
  at 0.95.
- **A pass is tipped more often by level, inside the rules.** `sim_ball.gd:277` scales the tip chance by 0.6 when the
  defender's level has `steal_rate` at most 0.3: a rule number read off a behaviour key.
- **thirdjam's ladder leans on legs.** On the cartridge hokej plays by default
  (`engine/packs/hokej/data/match.json`: `hockey.regular.cartridge.json`), the opponents' mean speed against the
  human's is 0.90 / 1.01 / 1.08 at rookie / pro / all-star (`docs/design/HOCKEY-BALANCE.md:323`), and "thirdjam's bots
  react in 0 frames at every level" (`:62`). The Third Life cut that fixes both exists and is not the default
  (`engine/packs/hokej/data/hockey.thirdlife.rules.json`). That choice is area 01's and the owner's.
- **The old hockey still carries a rule the method tells us to delete.** A mate shoots only within 240 frames of the
  human's own pass or shot (`engine/packs/hockey/data/ai.json:25`, `scripts/ai/brain.gd:70-71`, `:192-197`). The
  method names it: "Teammates who shoot only within 4 s of your own pass, so that an idle hand loses the ladder"
  (`docs/design/METHOD.md:89-91`), and "Rules that exist to move a bot metric are named and deleted" (`:274`).
- Not a cheat, for the record: hockey's `red_skill` scales thrust, never top speed
  (`engine/kernel/api/tl_biped.gd:521-522`); the kart's `boost_top` 36 is where a bot stops pressing boost, the car law
  is one for all (`bumper_kart_football/scripts/bot/brain.gd:308-310`).

Cost: a player who loses at ALL-STAR loses partly to a number. Sure: read.

### F7. half_court: four things a person would exploit or resent

- **No rival can ever leave the floor for a pump fake.** A fake is a shot let go within 3 frames
  (`scripts/sim.gd:206-208`; `data/tuning.json:7` `fake_before_f` 3). A defender answers a shot only when its age is
  at least his `react_f` (`scripts/brain.gd:300-311`; 26, 14 or 8 frames), and `_age` knows no "fake"
  (`:286-297`). So the rivals' own fakes (10 / 25 / 40 % by level, `:198-205`) can fool the person, the person's fake
  fools nobody, and the comment "the shot once the defender has left the floor" (`:198`) describes something that
  cannot happen against a bot.
- **The pump fake is a verb only the bots can press.** A bot fakes with a 2-frame tap (`scripts/brain.gd:201`). By the
  house's own hand model a person's shortest tap is 4 to 6 frames for the sharp hand, 5 to 8 for the regular and 6 to
  9 for the newcomer (`engine/kernel/api/tl_hand.gd:24-32`; `engine/kernel/API.md`, section 15: "A finger's quickest
  deliberate tap on a keyboard is 60 to 150 ms, so 4 to 9 frames"). With the window at 3 frames a regular or newcomer
  finger cannot fake on a cleared ball; its tap becomes a shot let go at the take-off and rated "poor"
  (`scripts/sim.gd:209-213`, `:220-224`; `scripts/sim_ball.gd:136-137`). A person fakes only before the clear, where
  Space is always a fake (`scripts/sim.gd:327-330`). The window is a rule number, so area 01's; the 2-frame tap is the
  brain's.
- **Marks never change.** `MARK` is a constant (`scripts/brain.gd:12`) and a guard's spot depends only on his own man
  (`:390-402`). There is no switch and no rotation code.
- **A reach and a shove come without a tell.** `_defend` rolls a steal or a shove on the think tick the rival is in
  reach (`scripts/brain.gd:226-236`). The wind-ups are 4 and 6 frames (`data/tuning.json:18-19`); a shove puts you
  down for 42 frames and up for 24. The handbook asks for 20 frames of tell before a dangerous action
  (`docs/GAME-QUALITY.md:290`).
- Open from the lane: the pass and the call cost the regular hand (`PROOF-G-court.md:458-482`; after round 6 "Passing
  still does not help him", `G-court/REPORT.md:130-131`); ALL-STAR rivals take 12 to 17 offensive rebounds a match
  (`G-court/REPORT.md:111-112`).
- Already tried and rejected there, not to be proposed again: a guard who follows with a lag, a hard block line, three
  pilot variants (`PROOF-G-court.md:416-427`).

Sure: read.

### F8. bumper_kart_football: the match is decided without the player

- **Doing nothing wins 3 of 6 at rookie and at pro** (`PROOF-G-kart.md:402-411`, 6 seeds). The regular hand at rookie
  also wins 3 of 6; at pro the newcomer wins 2. The lane left it open; the owner has been asked
  (`docs/shifts/2026-11-29-night/VERDICT.md:79`).
- Both sides are the same three bots (`data/bots.json:84` `"mates": "level"`; `scripts/main.gd:178-184`). Every touch is
  aimed along the line from the rival goal through the ball (`scripts/bot/brain.gd:222-223`) and the second man waits
  behind the ball (`:156-158`). Nothing in the brain uses a man advantage. That this is why two beat three half the
  time is a hypothesis, not a measurement.
- A newcomer at pro first touches the ball after 49.8 s, median of 6 (`PROOF-G-kart.md:408`). Mates never leave him a
  ball: the human's car is ranked like any other (`scripts/bot/brain.gd:98-123`).
- **Dead level keys.** `shadow` and `aerial` are set in every level (`data/bots.json:14`, `:23`, `:42`, `:51`, `:69`,
  `:78`) and no script reads them (searched `scripts/`). The law: "Unknown keys are errors".
- Good and to keep: levels already part by behaviour, measured in the gate (`tests/bot_bots.gd`): three rivals chase
  the ball 59.6 % of the time at rookie, 6.2 % at pro, 1.3 % at allstar; flips per touch 0.03 / 0.14 / 0.48
  (`PROOF-G-kart.md:255-257`).

Sure: read; the cause of the idle result is inferred.

### F9. shield_wall and the duel: one brain, two files, and a ladder read through the old pilot

- `engine/packs/shield_wall/scripts/brain.gd` is the duel's file with 24 lines added and 6 removed (diffed). It stands
  at 598 lines; the ratchet is 600 (`devx/arch.rules.json`, rule `size-ratchet`). Any new behaviour needs a split first.
- The shipped ladder (6 seeds, old pilot): level 2 plays easier than level 1 for the newcomer and regular hands, and
  sharp is below regular at levels 1 to 3 (`PROOF-G-shield.md:271-282`). With the fixed pilot the regular hand won 6
  of 6 at level 1 (`:329-330`); the rest was not re-run.
- The duel is parked by the owner ("Keep duel as is, we will return there later", `docs/shifts/STATE.md:114`) and is
  neither in the menu nor in the world (`engine/boot/dungeons.json`, `engine/boot/games.json`). Its
  checklist test still accepts a 12-frame tell (`engine/packs/duel/tests/support/pilot.gd:176`); the handbook raised
  that to 20 on 23 Nov (`docs/GAME-QUALITY.md:290`).
- Good and to keep: the duel's mind is the house model of a readable rival. It sees `react` frames late, decides once
  per attack, never plays a string three times, swaps an ender for the counter to the player's commonest answer,
  pushes and breathes, and counts its own idle frames and shortest tell (`duel/scripts/brain.gd:1-13`, `:47-61`,
  `:229-277`, `:464-515`). shield_wall adds teamwork as a level axis (`scripts/locks.gd:96-103`) and a level that is
  easy by clumsiness with its own test (`scripts/clumsy.gd`, `tests/bot_clumsy.gd`).

Sure: read.

### F10. biplane_duel: the key promises an overshoot the rival never gives

The README says of the brake: "a chaser overshoots" (`engine/packs/biplane_duel/README.md:15`). The rival's mind
pulls up and away whenever she is inside 15 m and closing (`scripts/pilot.gd:96-98`) and has no state in which she
flies past. The lane: "the ACE never takes bait", "there is no reversal move that turns a chase around"
(`docs/shifts/2026-11-29-night/VERDICT.md:27`, `:112-113`). Its ladder is the cleanest of the six (6 seeds: ROOKIE
0/6/6/6/6, PRO 0/3/6/6/5, ACE 0/0/1/2/4). Sure: read.

### F11. Shared building blocks: two exist, the rest is rebuilt per pack

| Block | In the kernel | Rebuilt in |
|---|---|---|
| a view that is `n` frames old | none | hockey `scripts/ai/sense.gd:44-51`, duel `scripts/brain.gd:107-121`, kart `scripts/main.gd:462-475`, half_court `scripts/brain.gd:286-311` |
| a decision every `n` frames | none | hockey `scripts/ai/brain.gd:101-103`, half_court `scripts/brain.gd:36-38`, biplane `scripts/pilot.gd:59-60` |
| a weighted pick | `ctx.pick` is uniform only (`engine/kernel/api/tl_context.gd:249-252`) | duel `scripts/brain.gd:565-576` and its copy |
| how open a lane is | none | half_court `scripts/brain.gd:185-193`, `:251-260`, `:263-282` and its pilot `:313-320`; hockey `scripts/ai/sense.gd:67-79` and `tests/bot_hockey.gd:165-179` |
| meeting a moving ball | `TLSteer.intercept_point` | kart `scripts/bot/brain.gd:79-95` and its pilot `:178-192`; hockey `scripts/ai/brain.gd:246-248` |
| roles by rank to the ball | none | hockey `scripts/ai/roles.gd`, kart `scripts/bot/brain.gd:98-123`, half_court `scripts/brain.gd:405-419` |
| lapses of attention | `TLHand` (the player's side only) | kart `scripts/bot/brain.gd:54-56` |
| idle, tell and wave counters | none | duel `scripts/brain.gd:47-61` and its pilot `:197-242`; hockey `tests/metrics.gd` (355 lines); kart `tests/bot_bots.gd`; half_court's pilot diary |
| a press timed to a moment | none | shield_wall's pilot (`lead`), half_court's pilot (`LATE`); missing in the duel and the kart |
| a ladder pilot | `devx/templates/bot/bot_hand.gd`, a skeleton | eleven files (F4) |

`TLSteer` is used by one house pack (`engine/packs/hockey/scripts/ai/brain.gd:253`, `:260`). Packs cannot share code
with each other (`contracts/PACK.md:73-74`), so anything shared is kernel API. Cost: every lane rewrites the same 100
lines and every LLM builder will too. Sure: read.

### F12. Randomness is seeded everywhere, and every brain shares the game's one generator

All bot draws come from `ctx.rng` or from a generator seeded from `ctx.seed` (searched every `scripts/` folder). That
is the law and it holds. But the duel, shield_wall, the kart, the biplane and hockey draw their decisions from the
game's own generator (`duel/scripts/brain.gd:102-103`, `bumper_kart_football/scripts/bot/brain.gd:39-40`,
`biplane_duel/scripts/main.gd:119`, `hockey/scripts/ai/brain.gd:27`), so "any change reshuffles every later frame;
differences under 3 wins of 8 are within what a re-shuffle moves" (`PROOF-G-kart.md:356-357`). The same seed before
and after a change is not a paired sample. The remedy this plan takes is more seeds and intervals, not a new kernel
block. Sure: read.

### F13. What is good and must not be broken

- `TLHand`: its own generator, never `ctx.rng`, so two hands compare on the same game; `perfect` draws nothing, so a
  ported bot keeps its hash (`engine/kernel/api/tl_hand.gd:12-18`, `:80-82`). Its numbers and their weak spots are
  written down (`engine/kernel/API.md`, section 15).
- `tl ladder`'s honesty: found and completed, a run the verifier rejected is not a sample, exit 2 is not a pass
  (`devx/lib/commands/ladder.mjs:1-6`, `:43-54`; `devx/test/ladder.test.mjs`).
- One judge for hand checks in `tl cards hands` and in the Foreman (`devx/lib/cards/hands.mjs`,
  `foreman/src/handcheck.ts:10`); the Foreman puts a builder's edit of its measure back
  (`foreman/src/handcheck.ts:217-232`).
- "A level is easy by clumsiness, never by absence" (R-0067, `docs/research/hockey-teardown/RULINGS.md:83`, `:114`) is
  written into the easy levels of half_court, the kart, biplane_duel, shield_wall and robot_soccer; the idle hand wins
  nothing in half_court, shield_wall and biplane_duel.
- The kart's event-rate test (`tests/bot_bots.gd`) is the method's instrument for bots ("The bots, by event rates per
  level", `docs/design/METHOD.md:271-273`) and already runs in the gate.

### F14. What this area may and may not claim

Bot figures pass "regressions: no crash, no idle rival, determinism" and nothing about fun
(`docs/design/METHOD.md:30`). "No rule exists only to pass a bot figure; when a rule answers a figure, say so in
`rules` so a person judges it" (`:412`). The owner's complaint about AI was disengaged mates and opponents (R-0067).
So this plan never makes mates passive to make an idle hand lose, and every rule it adds is one a player can see and
name in the README.

## 3. Targets and how they are measured

Law for every figure below: the hand, the seeds, the interval and the commit are quoted with it; a figure from a bot
never claims fun.

| # | Target | Instrument | Baseline in the repo |
|---|---|---|---|
| T1 | `tl ladder --pack engine/packs/<name>` finds and completes every cell on disk in all nine packs that have cells: 183 of 183 | `tl ladder` after WP-05-01; `devx/test/ladder.test.mjs` | 37 of 183 found (F1) |
| T2 | Every quoted figure has a file: `docs/ladders/<pack>.json` for half_court, bumper_kart_football and shield_wall, every cell at 20 seeds or more, the band cells at 40, Wilson intervals, the commit recorded | `tl ladder --save`, `--compare` (WP-05-02, WP-05-05) | no file; 6 to 10 seeds in prose (F2) |
| T3 | The bands on the band cells of the three games (table below) | `tl ladder` at 40 seeds | table below |
| T4 | Fair and readable by test in half_court and the kart: no level multiplier above the player's; 20 frames or more from a rival arriving in reach to his reach or shove; no rival still for more than 120 frames while the ball is live; every verb a level is given used at least twice a live minute by the rivals together | the bot sheet tests (WP-05-06); the verb bound is the Foreman's own for bots (`foreman/src/botsdefault.ts:90`) | ALL-STAR `aim` 1.05; a reach can start on the tick of arrival (F7); stillness in half_court not measured; kart `still_share` 0.043 / 0.013 / 0.015 (`PROOF-G-kart.md:255-257`) |
| T5 | Levels differ in what rivals do, as a measured rate: half_court bites per fake at a rival within 1.9 m at least 0.5 at ROOKIE and at most 0.25 at ALL-STAR; help per beaten drive at most 0.1 at ROOKIE and at least 0.7 at ALL-STAR; the kart keeps its chase and flip rows | the bot sheet tests | half_court 0 bites at every level by code and no help code (F7); kart rows exist (F8) |
| T6 | Honest pilots: a timed press goes through the hand once; one plan and one stream of pilot draws for every hand | selftest block `950-hand-timed.sh`; the `hand` stats `timed` and `timed_late` in each cell's result | two pilots with the defect, two with name-length seeds (F4) |

The band cells and the working bands. The floor of the first row is area 01's first-match bar
(`docs/plans/week-2026-12-01/01-game-design.md`, T5); the aims come from R-0029 ("novice 85 % at rookie", "regular
about 50 % at pro", "good about 25 % at all-star", `docs/research/hockey-teardown/RULINGS.md:26`) and from K8's idle
target (`docs/design/HOCKEY-BALANCE.md:162`). Whether they are the house bands is owner decision 1.

| Band cell | Working band | half_court | bumper_kart_football | shield_wall (old pilot) |
|---|---|---|---|---|
| easy level x newcomer | at least 10 of 20; aim 14 to 18 of 20 | 6 of 10 (`PROOF-G-court.md:349`); 4 of 6 (`:446`) | 6 of 6 | 3 of 6 |
| middle level x regular | 8 to 12 of 20 | 4 of 10; 1 of 6; 2 of 6 after round 6 (`G-court/REPORT.md:154`) | 4 of 6 | 4 of 6; 6 of 6 with the fixed pilot (`PROOF-G-shield.md:329`) |
| top level x sharp | 3 to 7 of 20 | 3 of 10; 2 of 6; 1 of 6 after round 6 | 3 of 6 | 1 of 6 |
| idle, easy level | at most 5 of 20 | 0 | 3 of 6 | 0 |
| idle, levels above | at most 2 of 20 | 0 | 3 and 1 of 6 | 0 |
| order within a level | no fall of 4 wins of 20 or more from one hand to the next (idle, newcomer, regular, sharp, perfect) | two falls at 6 seeds (`PROOF-G-court.md:452-454`) | regular under newcomer at rookie, newcomer under idle at pro (`PROOF-G-kart.md:402-406`) | sharp under regular at levels 1 to 3 (`PROOF-G-shield.md:279-281`) |

Easy, middle and top are ROOKIE, PRO, ALL-STAR in half_court; rookie, pro, allstar in the kart; levels 0, 1 and 3 in
shield_wall. The newcomer figure is an upper bound on a real newcomer: the pilot knows the game and the hand only
slows its fingers (F4).

## 4. Work packages

Rules for every package:

- **The governor.** Every command that starts Godot runs through
  `bash docs/shifts/2026-11-29-night/tools/slot.sh <k> w05 -- <command>`, with `k` equal to the command's `--par`
  (1 to 3). Never start Godot outside it. Never kill a process you did not start.
- **The area's trunk.** One integration branch `w05` in `.claude/worktrees/w05`, cut from main on day 1. A package
  works in `.claude/worktrees/w05-<name>` on a branch `w05-<name>` cut from `w05` and merges back into `w05` when its
  acceptance holds. Ladders and baselines run in the `w05` worktree at a clean commit. Main is merged into `w05` every
  morning. `w05` lands on main once, on day 7 (or at the cut line), after `tl check --tier full`.
- **Claims.** Add a claim to `.claude/sessions.json` for the files of your package; stage per file; remove a worktree
  only with `tl trees remove`.
- **A new key in a pack's state changes every hash of that pack.** Add state keys only in the packages that say so
  (WP-05-04), before the baselines are read.
- **Figures.** A figure is written with its hand, seeds, Wilson interval and commit, or it is not written.
- **Versions and docs.** A pack whose play changes gets a patch bump of `version` in `pack.json` and its README lines
  in the same commit. No file passes 600 lines (rule `size-ratchet`).
- **Never** edit `contracts/*`, `docs/generated/**` by hand, `spike/`, `kitlab/`, or another session's worktree.
- **The one-pack gate.** `rm -rf .tl/w05/gate && mkdir -p .tl/w05/gate && cp -r engine/packs/<name> .tl/w05/gate/`,
  then `TL_GATE_PACKS_DIR="$PWD/.tl/w05/gate" bash docs/shifts/2026-11-29-night/tools/slot.sh 1 w05 -- node devx/bin/tl.mjs check --tier full --only packs`.
  Expected: `PASS  packs ... [1/1] found 1, completed 1; verb runs N of N`. When area 06's `tl pack check <name>`
  exists (its WP-06-06, planned for day 2), use that instead.

The experiment rule for every behaviour change (the method of `docs/design/HOCKEY-BALANCE.md:229-241`, made to fit
our seed counts):

1. One change at a time, from the tree as it stands. Before the run, a row in `docs/ladders/<pack>.ledger.md`: the
   hypothesis, the sheet figure or cell it should move, the guard cells.
2. Read the sheet first (one deterministic run a level). The behaviour figure must move as the hypothesis says. If it
   does not, the change is rejected without a ladder run.
3. Then the guard screen: the pack's band cells at 12 seeds, before and after on the same seeds, read with
   `tl ladder --compare`. Rejected when a band cell moves away from its band by 4 wins of 12 or more.
4. Kept changes are confirmed in batches of at most three at 20 seeds on the band cells before the branch lands. A
   batch is taken back when a band cell that was inside its band at the baseline is outside it, or one that was
   outside is 3 wins of 20 or more further out.
5. Rejected changes stay in the ledger with their figures.
6. The pilot is never tuned to make a row pass ("Change the game, never the test that measures it",
   `foreman/src/handcheck.ts:230`). A pilot change is its own ledger row and re-reads every band cell.

### WP-05-01: `tl ladder` runs every pack and counts honestly (M)

- **Goal.** One command reads the ladder of any house pack on main.
- **Why.** F1, F3. Target T1.
- **Files.** `devx/lib/commands/ladder.mjs` (120 lines), `devx/test/ladder.test.mjs`. Read only:
  `devx/lib/cards/hands.mjs` (`wilson`), `devx/lib/cards/handrun.mjs:37-50` (`overlayPack`, the same idea for hand
  checks), `devx/lib/verdict.mjs`.
- **Approach, decided.**
  1. `findCells(packDir, only)`: the union of `tests/bot_ladder_*.gd` on disk (sorted by name) and the manifest's
     entries; each cell gets `listed: true|false`. Keep the name rule (the hand is what follows the last `_`). Area
     06's WP-06-03 plans this same step and a `--list` option, first thing on day 1: take its `findCells` as it lands
     and start at step 2. Finding a cell does not make it runnable (the runner refuses an unlisted test,
     `engine/kernel/runner/pack_life.gd:170-172`); step 2 does.
  2. `stagePack(packDir, cells, repo)`: when every selected cell is listed, run in place (hockey, duel and parkour stay
     hash for hash). Otherwise copy the pack to `<repo>/.tl/ladder/<folder>-<pid>/` with `fs.cpSync` (skip `.godot`),
     write the copy's `pack.json` with `tests` = the original list plus the unlisted cells, run there, and remove the
     copy in a `finally`. Print `ladder: N cells are not in the manifest; running on a copy at <dir>`. `.tl/` is where
     the lanes ran theirs and is gitignored. A copy hashes as its source (`PROOF-G-shield.md:250-251`).
  3. `interval(w, n)` returns Wilson bounds through `wilson` of `../cards/hands.mjs`; same shape `{pct, lo, hi}`.
  4. `readRun`: `won` must be a boolean. A finished run without it is unread; a cell with an unread run fails with the
     cards' sentence (`hands.mjs:30`).
  5. A draw is a finished run with `won` false and either `draw: true` or equal goals with at least one goal.
  6. The table: level, hand, wins, win % (lo..hi), draws, for : against, frames, taps lost, seconds a cell (wall time
     of its runs, a tool's own clock, never a check). Hockey's four columns are printed only when a cell reports a
     non-zero value. The JSON line carries each cell's runs (`seed`, `won`, `frames`, `hash`); today the hash is read
     and dropped (`ladder.mjs:53`, `:77-80`).
  7. Order notes, never a FAIL: for each level, each adjacent pair in the order idle, newcomer, regular, sharp, perfect
     whose wins fall, with "intervals overlap" or "intervals apart". Also in the JSON as `order_breaks`.
  8. `--par` defaults to 2 and may not pass 3; `TL_LADDER_PAR` sets the default. `--from N` sets the first seed
     (default 1) so a later batch extends a cell.
- **Not.** Do not change `pack_life.gd` (the manifest rule is the contract's). Do not add a manifest key. Do not edit
  `devx/lib/cards/hands.mjs` (the Foreman imports it). Do not write into a pack folder.
- **Acceptance.**
  - `node --test devx/test/ladder.test.mjs`: all pass. New cases: cells found on disk; the staged manifest lists
    them; a listed-only run makes no copy; unread `won`; `interval(10, 20)` is 30..70, `interval(20, 20)` is 84..100,
    `interval(0, 20)` is 0..16; par capped at 3; the copy is gone after a run and after a thrown error.
  - `node devx/bin/tl.mjs check --tier fast`: five PASS lines.
  - One Godot run: `... slot.sh 1 w05 -- node devx/bin/tl.mjs ladder --pack engine/packs/half_court --seeds 1 --cells rookie_idle --par 1`
    prints `PASS  ladder:rookie_idle ... [1/1] ... of 1 won ...` and a last line with
    `"cells_found":1,"cells_completed":1`.
  - Parity: the run hash in the JSON line of `tl ladder --pack engine/packs/duel --seeds 1 --cells wall_perfect`
    equals the first 16 characters of `state_hash` printed by
    `bash engine/tools/tl.sh bot --pack=engine/packs/duel --test=tests/bot_ladder_wall_perfect.gd --seed=1`.
- **Red first.** On main, `node devx/bin/tl.mjs ladder --pack engine/packs/half_court --seeds 1` prints
  `FAIL  ladder ... found 0 cells` and exits 1 without starting Godot. Keep the line in the report.
- **Size** M. **Depends on** nothing. **Risk and rollback.** A copy that fails to start on Windows shows as exit 2 on
  the first run; revert the commit, nothing else changes.
- **Context.** devx; change rule: `tl check --tier fast`.

### WP-05-02: a ladder file: save, merge, compare, print (M)

- **Goal.** A baseline is a file in the repo; a change is read against it by one command.
- **Why.** F2. Target T2.
- **Files.** New `devx/lib/ladderfile.mjs`, new `devx/test/ladderfile.test.mjs`; `devx/lib/commands/ladder.mjs`
  (options only).
- **Approach, decided.**
  1. Schema `tl.ladder/1`: `{schema, pack (the manifest id), folder, version, head, pack_tree, dirty, par,
     cells: [{cell, level, hand, found, completed, wins, pct, lo, hi, draws, gf, ga, frames, seconds,
     runs: [{seed, won, gf, ga, frames, hash}]}]}`. Unknown keys are errors; an absent value is an absent key. `head`
     is `git rev-parse --short HEAD` (information); `pack_tree` is `git rev-parse HEAD:<pack folder>`, which stays the
     same across commits that do not touch the pack; `dirty` is whether `git status --porcelain` names a file under
     the pack.
  2. `--save <file>`: refuse when a cell is incomplete (a stopped run is never a pass).
  3. `--merge <file>`: add this run's seeds to the cells of an existing file. Refuse when pack id, version or
     `pack_tree` differ or the pack is dirty. Before adding, re-run one stored seed of each cell: another hash refuses
     the merge (something outside the pack changed: the kernel, a kit, a rig).
  4. `--compare <file>`: for each cell in both: before and now with intervals, the difference in wins, how many seeds
     have the same hash, how many have the same result (`won`, goals, frames), and `moved: yes` only when the two
     intervals are apart. All hashes equal prints `unchanged frame for frame`; all results equal with other hashes
     prints `same results, state differs` (a new state key, no change of play).
  5. `--print <file>`: the markdown table of a saved file (levels down, hands across, `wins of n (lo..hi)`), with its
     commit and seeds in the first line. READMEs paste this, nothing hand-typed.
- **Not.** No ladder result under `docs/generated/` (that folder is for `tl arch --index`). No baseline inside a pack
  (`contracts/PACK.md:97`: the root holds `pack.json` and `README.md` only).
- **Acceptance.** `node --test devx/test/ladderfile.test.mjs` passes: round trip, merge refusals, compare on equal and
  different hashes, an unknown key refused. `node devx/bin/tl.mjs check --tier fast` PASS. With one Godot run:
  save a 1-seed cell, run it again with `--compare`, read `unchanged frame for frame`.
- **Red first.** Not applicable (new). **Size** M. **Depends on** WP-05-01. **Rollback.** Remove the two files and the
  options. **Context.** devx; `tl check --tier fast`.

### WP-05-03: `TLHand`: a press and a release timed to a moment (M)

- **Goal.** One kernel answer to "a parry as the blade lands, a shot let go at the top, the second tap of a flip",
  replacing three pilot workarounds and fixing two pilots that have none.
- **Why.** F4, F11. Target T6.
- **Files.** `engine/kernel/api/tl_hand.gd` (372 lines); `engine/kernel/API.md` section 15 (two table rows and a
  paragraph); `engine/kernel/runner/manifest.gd:7` (`KERNEL_API` to the next free minor); new example
  `engine/kernel/examples/ex_timed/` (`pack.json`, `scripts/main.gd`, `tests/bot_timed.gd`,
  `bot_timed_sharp.gd`, `bot_timed_regular.gd`, `bot_timed_newcomer.gd`, `bot_timed_late.gd`); new
  `engine/tools/selftest.d/950-hand-timed.sh`; `engine/JOURNAL.md`; then `node devx/bin/tl.mjs arch --index`.
- **Design, decided.**
  - `func tap_at(action: StringName, at_frame: int, frames: int = 1) -> int` and
    `func release_at(action: StringName, at_frame: int) -> int`. Both return the frame the key will change, or -1 when
    a lapse swallowed it. Call once, when the bot decides.
  - `perfect`: the key changes exactly at `at_frame` (now, when that is past). Keep a small list flushed at the top of
    `tick()`, before the early return at `tl_hand.gd:215-216`. A bot that never calls the new members draws nothing and
    queues nothing: every existing hash holds.
  - A person's profile. Let `mid` be the rounded middle of the profile's `reaction` range and `warning` be
    `at_frame - ctx.frame`.
    - `warning >= mid`: the hand had time to prepare. The key changes at `at_frame + draw(reaction) - mid`: sharp
      within about 2 frames, regular 3, newcomer 5. No new profile number: the spread is the reaction's own range.
    - `warning < mid`: the cue came too late to time. The key changes at `ctx.frame + draw(reaction)`, a plain
      reaction, counted as `timed_late`.
    - In a lapse: a `tap_at` is lost and `taps_lost` goes up, as `tap` does (`tl_hand.gd:123-125`); a `release_at`
      falls back to an ordinary `release`, seen when the hand looks again. Both return -1.
    - `tap_at` queues the press and its end as `tap` does (`:126-131`), with the tap length never under the profile's
      `tap`. `release_at` sets the key's `want` and `seen` to false and queues one release, so `_perceive` adds no
      second one. Document: after `release_at`, do not press the action again until it is up.
    - A timed press cannot be taken back. A feint makes it whiff, as it does for a person. Say so in `API.md`.
  - `stats()` gains `timed`, `timed_late`, `mean_timed_error_frames`.
  - `ex_timed`: a marker crosses a line every 90 frames; the state gives the next crossing 60 frames ahead and scores
    each press by its distance in frames. `bot_timed*.gd` call `tap_at` when a new crossing appears;
    `bot_timed_late.gd` calls it 3 frames ahead.
  - Block `950-hand-timed.sh`: `hand_timed.perfect` (every press at distance 0); `hand_timed.spread` (the largest
    distance is within half the reaction range plus 1 for each profile, and does not shrink from sharp to newcomer);
    `hand_timed.late` (3 frames of warning: the regular hand's press is at least 5 frames late);
    `hand_timed.old_hashes` (the hashes of `ex_pointer_hand` `bot_aim_regular` and of `seed_paddle`
    `bot_win_regular` equal the values read on main before the change, written into the block with the commit).
- **Not.** No change to what `tap`, `press`, `release`, `steer`, `set_axis`, `set_aim` draw or do. No new profile
  numbers. No change to a `tap`'s signature (rule `api-v1`).
- **Acceptance.** `bash engine/tools/selftest.sh hand_timed`: four PASS lines, exit 0.
  `bash engine/tools/selftest.sh k4.hand_aim` and `bash engine/tools/selftest.sh hunt2.hand_double_tap` (the hand's
  existing cases, `engine/tools/selftest.d/230-k4.sh`, `360-hunt2-fixes.sh`): PASS as before.
  `node devx/bin/tl.mjs arch`: PASS (rules `api-v1`, `api-index-fresh`). `node devx/bin/tl.mjs check --tier fast`: PASS.
- **Red first.** `bot_timed_regular.gd` written first with a plain `hand.tap` on the crossing frame: its presses land a
  whole reaction late (8 to 13 frames by the profile, `tl_hand.gd:27`). With `tap_at` the same test is inside 3 frames.
  Both figures go in the journal.
- **Size** M. **Depends on** nothing. **Risk.** Two other plans also raise `KERNEL_API` this week (section 6); take
  the next free number at landing and run `tl arch --index` again. **Rollback.** Revert; no pack depends on it until
  WP-05-04.
- **Context.** kernel; change rule: `engine/tools/selftest.sh` stays green, API additions update
  `engine/kernel/API.md`, `engine/JOURNAL.md` is the engine's history.

### WP-05-04: pilots: timed presses through the hand, one stream of draws for every hand (M, three parts)

- **Goal.** No pilot reacts twice; no pilot's own decisions depend on the hand's name.
- **Why.** F4. Target T6.
- **Part a, half_court** (`engine/packs/half_court/tests/support/pilot.gd`): delete `LATE` (`:36`) and the
  `18 - LATE.get(...)` test (`:158`). When the pilot first sees its own act `gather` or `air_shot`, compute the top of
  the jump from the act's frame and the tuning file's `shoot.gather_f` and `shoot.apex_f` (12 and 18) and call
  `hand.release_at(&"shoot", top)` once per shot. Keep the two safety releases at `:158` (the clock and the act
  ending). Seed: `int(ctx.seed) * 7919 + level * 31 + 5` (`:44`). Also here, because it changes every hash of the
  pack once and the baseline must come after it: `engine/packs/half_court/scripts/brain.gd` gets a `choices` counter
  (the duel's `_note`, `engine/packs/duel/scripts/brain.gd:579-580`) with every key the week needs at zero (`bite`,
  `fake_seen`, `beaten`, `help`), and `scripts/main.gd` shows it as `pack_state()["mind"]`.
- **Part b, shield_wall** (`engine/packs/shield_wall/tests/support/pilot.gd`): delete `lead` (`:22`, `:46`) and call
  `hand.tap_at(&"roll", f + maxi(1, left - 10), 4)` and `hand.tap_at(&"block", f + maxi(1, left - 7), 6)` at the
  decision (`:119`, `:122`); use the returned frames for the windows at `:130`, `:140`, `:143`. Hold the roll's steer
  from the decision until 2 frames after the returned frame. **The duel's copy**
  (`engine/packs/duel/tests/support/pilot.gd:102`, `:105`) gets the same change only if owner decision 3 says yes.
- **Part c, the kart and the biplane.** `engine/packs/bumper_kart_football/tests/support/pilot.gd:156-165`: the
  flip's first tap is `var d := hand.tap_at(&"jump", frame, 3)` (a reaction: it returns when the key goes down) and the
  second is `hand.tap_at(&"jump", d + 8, 3)`, with `forward` pressed on frame `d + 8`. Also here, for the same
  reason as in part a: each bot's `role` joins its car's row in the state (`scripts/main.gd`, where `cars` is built for
  `_pack_state`), for WP-05-09's test.
  `engine/packs/biplane_duel/tests/support/hand_pilot.gd:31`: the seed loses `hand_profile.length()`.
- **Also.** `kernelApi` of each touched pack to the new minor, `version` patch bump, one README line on the pilot's
  rule. Compare the pilot's intent counts with the game's counts in each result (half_court: `intents.dunks` against
  `you.dunk`): a wide gap is a chord the hand breaks, to be reported, not fixed here.
- **Not.** No change to what a pilot decides, only to how it times and seeds. No change to
  `arsenal_hockey/tests/support/player.gd` this week (F4 names it; the pack is on the rink core and out of scope).
- **Two commits a part, each with its own proof.** First the pilot: the `perfect` cells are hash for hash as before in
  half_court, shield_wall and the kart (`tl ladder --compare` on a 2-seed file saved before the change prints
  `unchanged frame for frame` for `rookie_perfect`, `l1_perfect` and `allstar_perfect`); if a perfect cell moves, find
  the frame that differs before going on. Then the state keys of parts a and c: the same compare prints
  `same results, state differs`.
- **Acceptance.** For each pack the one-pack gate PASS (half_court 9 of 9 today, shield_wall 51 of 51, the kart 11 of
  11, the biplane 7 of 7; counts are lint, smoke, the manifest's bots and invariants), and the two proofs above. Every
  non-perfect cell's result shows `timed` above 0 in the three packs. In the biplane only the non-perfect cells may
  move (the seed line).
- **Red first.** The kart: a throwaway copy of the cell `ablfull_regular` that logs the frames on which `jump` goes
  down shows, before the change, a flip's two presses 6 to 13 frames apart over seeds 1 to 3 (F4). After the change: 6
  to 10. The copy is not committed.
- **Size** M in all (three sessions of S, one per worktree). **Depends on** WP-05-03 merged.
  **Rollback.** Revert per pack.
- **Context.** packs; change rule: every house game passes all verbs (`tl check --tier full --only packs`).

### WP-05-05: the baselines (M of builder time, L of machine time)

- **Goal.** `docs/ladders/half_court.json`, `docs/ladders/bumper_kart_football.json`,
  `docs/ladders/shield_wall.json` and `docs/ladders/README.md` (what the files are, how to read and extend them), read
  in the trunk worktree at a clean commit.
- **Why.** F2. Targets T2, T3.
- **Order.** half_court after part a of WP-05-04, the kart after part c, shield_wall after part b, each merged into
  the trunk first. A baseline read through an old pilot is not kept.
- **Runs.** Every cell at 20 seeds: half_court 15 cells, the kart's 15 level cells (its 8 ablation cells at 12 seeds),
  shield_wall levels 0 and 1 (10 cells) at 20 seeds and levels 2 and 3 at 12. Then each pack's six band cells (section
  3) up to 40 seeds with `--from 21 --merge`. About 1,400 runs. Seconds a run are not in the repo; the first cell's
  `seconds` column sets the schedule (house estimate: 20 s a half_court run, 45 s a kart run, 60 s or more a
  shield_wall run). Day runs at par 2, night runs at par 3.
- **Deliverable.** The three README ladder tables replaced by `tl ladder --print` output.
- **Not.** No tuning in this package. No figure typed by hand. No fourth Godot.
- **Acceptance.** Each file: `cells_completed` equals `cells_found`, `dirty` false, 20 seeds or more a cell.
  `tl ladder --pack engine/packs/half_court --seeds 2 --cells rookie_idle --compare docs/ladders/half_court.json`
  prints `unchanged frame for frame`.
- **Size** M. **Depends on** WP-05-01, 02, 04. **Risk.** Another area lands a rule change in one of the three packs
  mid-week (section 6): the file's `head` says what it measured; re-read the band cells with `--compare`.
- **Context.** docs (the files) and packs (the READMEs); docs in the same commit.

### WP-05-06: the bot sheet: a test that says whether the rivals are fair, present and readable (M)

- **Goal.** half_court gets the instrument the kart already has; the kart's gets the handbook's names and a data check.
- **Why.** F6, F7, F8. Targets T4, T5.
- **half_court files.** New `tests/support/sheet.gd` and `tests/bot_sheet_rookie.gd`, `bot_sheet_pro.gd`,
  `bot_sheet_allstar.gd` (each sets the level and extends the support file); `pack.json` (three tests). It reads the
  `mind` counters that WP-05-04a put in the state; it adds no state key.
- **half_court approach.** One autopilot match a level (`tests/bot_match_auto.gd:13-16` shows the two taps). Read
  `pack_state()` every frame. Report for the three rivals: the fastest speed without and with turbo against
  `move.run` and `move.turbo` of the tuning file; the level row's `aim` and `speed`; the longest stretch a rival is
  in act `free` under 0.3 m/s while the ball is held or in flight (`idle_max_f`); verbs a live minute (shot, pass,
  steal, shove, jump, dunk, fake) from the events; for every rival act that turns to `steal` or `shove`, the frames
  since he came inside `steal.reach` of the carrier (`tell_min_f`); `bites` and `fakes_at_rival`; `beaten` and `help`
  (zero until WP-05-07 and 08 emit them). Result keys: `levels` is not needed (one level a file); `metrics` carries
  `idle_max_f`, `tell_min_f`, `tells`, `speed_ratio_max`, `aim_max`, `verbs_min_per_min`.
  `ok` on day 3: the match ended, every verb the level is given is used twice a live minute by the rivals together
  (shove is not given at ROOKIE: `shove_rate` 0), `speed_ratio_max` at most 1.02. The other figures are reported and
  become bounds in the package that fixes them.
- **Kart files.** `tests/bot_bots.gd` (add the longest still stretch per rival and a `metrics` block with
  `idle_max_f` and `verbs_min_per_min`); `data/bots.json` (delete `shadow` and `aerial` in the three levels);
  `scripts/main.gd` near `:54` (after reading `bots.json`, `push_error` on a key the brain does not read; the known
  list is the keys `scripts/bot/brain.gd` reads plus `mates`).
- **Not.** No bound that fails on main without a package that fixes it (a red gate nobody owns). No change to play in
  this package except the two dead keys, which nothing reads.
- **Acceptance.** `... slot.sh 1 w05 -- bash engine/tools/tl.sh bot --pack=engine/packs/half_court --test=tests/bot_sheet_allstar.gd --seed=1`:
  `"id":"bot.ok","ok":true` and `"aim_max":1.05` in the result (the finding, reported). One-pack gates PASS (half_court
  3 more runs than before; the kart 11 of 11). The kart's `bot_smoke_match` and `bot_bots` hashes equal the trunk's
  before the change (the removed keys were never read), and half_court's baseline cells read `unchanged frame for
  frame` on 2 seeds (tests were added, nothing else).
- **Red first.** The kart: with the unknown-key check in place and the keys not yet deleted, `tl.sh smoke` reports a
  script error naming `shadow`. Then delete the keys.
- **Size** M. **Depends on** nothing for the kart; half_court after WP-05-04a. **Rollback.** Revert; the tests are
  additive.
- **Context.** packs; every house game passes all verbs.

### WP-05-07: half_court, part 1: a reach you can see coming, rookies who bite (L)

- **Goal.** ROOKIE is easy by what its rivals do, and no rival takes the ball or the floor from you without 20 frames
  of warning.
- **Why.** F7. Targets T3, T4, T5.
- **Files.** `engine/packs/half_court/scripts/brain.gd` (419 lines; keep it under 560, else move the defence into
  `scripts/brain_def.gd`); `data/tuning.json` (the three `levels` rows and a new top-level block `"brain"`; no other
  key); `tests/support/pilot.gd` (one new verb); `tests/support/sheet.gd` (bounds on); the README's level table;
  `docs/ladders/half_court.ledger.md`.
- **Experiments, in this order, by the experiment rule.**
  - **E1, the tell floor.** New `"brain": {"tell_f": 20}`. Every bot keeps `in_reach_since` for the carrier, updated
    every frame in `decide()` before `_think`. `_defend` (`brain.gd:226-236`) rolls a steal or a shove only when the
    rival has been inside `steal.reach` for `tell_f` frames; for a shove he holds turbo from frame 0 of that count, so
    the charge shows. Sheet: `tell_min_f` at least 20 becomes a bound. Guard: the band cells.
  - **E2, the bite.** New level key `bite` (ROOKIE 0.7, PRO 0.35, ALL-STAR 0.1: house starting values). In `_react`
    (`:300-323`): for an opponent whose newest `fake` event in `sim.events` is `react_f` to `react_f + 3` frames old,
    within 1.9 m, not yet answered: with chance `bite`, tap the jump as for a shot and count `bite`; count
    `fake_seen` either way. Sheet: bites per fake at least 0.5 at ROOKIE and at most 0.25 at ALL-STAR become bounds.
    Known side effect to watch: the person's PRO mates bite on rival fakes too, and ALL-STAR fakes 40 % of its
    contested shots (`:199`); the guard cells are `allstar_sharp` and `pro_regular`.
  - **P1, the pilot fakes** (only if area 01 widens `shoot.fake_before_f` to 9, the newcomer's longest tap: section 6;
    with the window at 3 no hand but `perfect` can fake, F7). A pilot change, so its own row: with a rival inside 1.4 m
    and more than 300 frames on the shot clock, the pilot taps shoot and shoots 16 frames after the fake ends, half
    the time (the bots' own rule, `:199-205`), behind `verbs["fake"]`. New cell file
    `tests/bot_ladder_pronofake_regular.gd`. Without P1 the newcomer gains from E2 only through his mates' fakes, and
    the report says so.
  - **E3, the level's stats** (only on owner decision 2): ALL-STAR `aim` 1.05 to 1.0; then ROOKIE `speed` 0.85 to
    1.0 and `aim` 0.9 to 0.95 if `rookie_newcomer` stays at 10 of 20 or more. Sheet: `aim_max` at most 1.0 becomes a
    bound.
  - **E0, only if the sheet of WP-05-06 reads `idle_max_f` over 120:** an off-ball attacker picks a new spot every 90
    frames instead of 120 (`brain.gd:374`).
- **Not.** No guard lag, no block line, no pilot shot-selection variants (rejected on 30 Nov,
  `PROOF-G-court.md:416-427`). No edit to `scripts/sim.gd` or `sim_ball.gd`. No rule that makes a mate stand by.
- **Acceptance.** The three sheet tests PASS with the new bounds. The one-pack gate PASS, and `invariants.many_budget`
  holds (p50 0.63 ms before, `PROOF-G-court.md:389`). `docs/ladders/half_court.json` re-read: band cells at 20 seeds,
  merged. The ledger has a row for every experiment, kept or rejected.
- **Red first.** The sheet's `tell_min_f` and bite bounds, switched on before the brain changes, fail on the tree of
  WP-05-06 (expected `tell_min_f` under 20 and 0 bites: F7). Keep the two lines.
- **Size** L. **Depends on** WP-05-05 (half_court), WP-05-06. **Risk.** E2 makes ALL-STAR harder through the mates;
  the rule rejects it then, and a narrower form (rivals bite, mates do not) is not allowed: one brain, one rule.
  **Rollback.** Each experiment is one commit.
- **Context.** packs; every house game passes all verbs; `engine/packs/README.md`.

### WP-05-08: half_court, part 2: harder rivals help each other, and the pass answers it (L)

- **Goal.** PRO and ALL-STAR are harder by teamwork, and the answer to their teamwork is a verb the player has.
- **Why.** F5, F7. Targets T3, T5.
- **Files.** As WP-05-07.
- **Experiments.**
  - **E4, help by level.** New level key `help` (ROOKIE 0.0, PRO 0.5, ALL-STAR 0.9). In `_think`, before a defender
    takes plan `guard`: if the carrier is not his own man, the carrier is inside 7 m of the rim and `_beaten(carrier)`
    holds (`brain.gd:176-181`), and he is the nearest other defender to the line from the carrier to the rim, then
    once per such episode, with chance `help`, his plan is `help` for twice his `think_f`: he stands on that line 1.6
    m in front of the carrier and faces him. Count `beaten` episodes and `help`. At ROOKIE a beaten man is an open
    lane; at ALL-STAR the help comes and the helper's man is open.
  - **E5, the open man.** The crew mate whose defender left to help goes to the nearest of `SPOTS` inside the arc on
    his own side. The carrier's existing pass rule (`:142-164`) and the catch-and-shoot rule (`:113-116`) do the
    rest. Read `pronopass_regular` against `pro_regular` at 20 seeds: taking the pass away must cost wins or change
    nothing; it cost minus 17 points after round 6 at 6 seeds (`G-court/REPORT.md:130-131`).
  - **E6, measure only:** offensive rebounds by side at ALL-STAR from the pilot's diary (`pilot.gd:95-96`), 20 seeds.
    If the rivals still take 12 or more a match, one change: on a shot, the two crew mates nearest the rim stand on the
    rim side of their men (`_ball_chase`, `:405-419`). Kept by the rule.
- **Not.** The same list as WP-05-07. No new stat in a level row: `help` is a share of situations, as `fake` and
  `drive` already are. No help that reads the score or the clock.
- **Acceptance.** The three sheet tests PASS with the help bounds on (`"id":"bot.ok","ok":true` from each). The
  one-pack gate PASS. Final read: all 15 cells at 20 seeds, the band cells at 40. T3's row for half_court written with
  intervals, met or not. Ledger complete.
- **Red first.** The help bound fails before E4 (no help code).
- **Size** L. **Depends on** WP-05-07. **Risk.** `brain.gd` nears 600 lines: split first. **Rollback.** Per commit.
- **Context.** packs.

### WP-05-09: the kart: your mates leave you the ball you are going for (M)

- **Goal.** A person who drives at the ball gets it; his skill shows in the result.
- **Why.** F8. The same rule ships in the game the owner accepted (thirdjam's `YieldMarginM`,
  `engine/cores/rink/native/thirdjam/AI/DifficultyProfile.h:25`) and in the old hockey
  (`engine/packs/hockey/scripts/ai/brain.gd:153`).
- **Files.** `engine/packs/bumper_kart_football/scripts/bot/brain.gd` (`_roles`, `:98-123`, and the top of
  `_decide`); `data/bots.json` (a top-level `"yield_m": 8`, level-independent); `tests/bot_bots.gd` or a new
  `tests/bot_yield.gd`; README; ledger `docs/ladders/bumper_kart_football.ledger.md`.
- **Approach, decided.** "Going for the ball" is the human's car `p1` (`scripts/main.gd:74-77`) alive, faster than 6
  m/s, its velocity within 40 degrees of the ball as the bot sees it. While that holds, a mate whose distance to the
  ball is not at least `yield_m` shorter than `p1`'s takes `support` instead of `go`, at every level, also at rookie
  where `rotate` is 0 (`:99-101`). A parked or wandering `p1` gets nothing: the mates play as today.
- **Measured by.** The pilot's `p1_first_touch_after_go_f` and `p1_touches` (already in its result,
  `tests/support/pilot.gd:207`); new figure in the ladder file: lift, a hand's wins minus the idle hand's at the same
  level. Baseline at 6 seeds: regular minus idle is 0 at rookie, plus 1 at pro (`PROOF-G-kart.md:402-406`).
- **Kept when.** Touches of the regular hand at rookie and pro rise; the idle cells are `unchanged frame for frame`
  (an idle `p1` never triggers the rule: the hash is the proof); no band cell breaks the guard.
- **Not.** No rule that keys on the score or on who is idle. No change to the rivals in this package.
- **Acceptance.** A staged test: `p1` driving at a ball 20 m ahead with a mate 6 m nearer: the mate's role reads
  `support` within 30 frames; the same scene with `p1` parked: `go`. One-pack gate PASS. Band cells at 20 seeds merged
  into the file.
- **Red first.** The staged test fails on the trunk before the change (the mate goes).
- **Size** M. **Depends on** WP-05-04c (the `role` in the state), WP-05-05 (kart), WP-05-06. **Rollback.** Remove the
  key: absent means off.
- **Context.** packs.

### WP-05-10: the kart: three rivals play as three, or the idle result goes to the owner with figures (L)

- **Goal.** Know why doing nothing wins half the matches, and remove the cause if it is the rivals.
- **Why.** F8; VERDICT ask (a) for the kart.
- **Step 1, measure (no code).** The idle cells at 40 seeds, all three levels. If idle is at most 5 of 20 at rookie
  and 2 of 20 above on the larger sample, the 6-seed figure was noise: write it down and stop.
- **Step 2, find the cause by event rates** with `p1` idle, two minutes a level (`tests/bot_bots.gd` already runs this
  scene): goals by side, shots on the frame of the goal mouth by side, touches by the second man of each side, share
  of touches from outside 60 % of the half-width. Write the table in the ledger.
- **Step 3, at most two experiments, by the rule.**
  - **E1, centring.** New level key `center` (rookie 0, pro 0.5, allstar 0.9). In `_attack` (`brain.gd:215-252`): when
    the ball is in the attacking third and outside 60 % of the half-width, with chance `center` the line aims at the
    slot 18 m in front of the goal instead of the goal (`:222`). The supporter of a side whose first man has the ball
    in the attacking half waits at the far-post side of that slot instead of behind the ball (`:156-158`).
  - **E2, rookie.** `rotate` 0.0 to 0.35 at rookie, so one of three holds back (`:99-101`, `:121-123`).
- **Ends one of three ways.** Idle inside the band and no band cell broken: landed. A cause found that is the rules'
  (the kickoff, the car law): handed to area 01 with the table. No cause moved it: owner decision 1 with the 40-seed
  figures, and nothing lands.
- **Not.** No passive mates, no rule that reads whether the human is idle (F14). No aimed kickoff (thrown back on 30
  Nov: "a goal machine", `PROOF-G-kart.md:385-398`). No mates fixed at pro (tried: `:267-269`).
- **Acceptance.** The ledger holds step 1's table with intervals and one of the three endings. If something landed:
  `tests/bot_bots.gd` asserts the new rate parts by level, the one-pack gate PASS, the file re-read.
- **Size** L. **Depends on** WP-05-09. **Risk.** High: the cause is a hypothesis (F8).
- **Context.** packs.

### WP-05-11: shield_wall: read the ladder through the fixed pilot, then order the levels with data only (M)

- **Goal.** A table the README can keep, and levels that get harder in order.
- **Why.** F9. Target T3.
- **Files.** `docs/ladders/shield_wall.json`, `docs/ladders/shield_wall.ledger.md`,
  `engine/packs/shield_wall/README.md`; at most `engine/packs/shield_wall/data/rivals.json` (`levels` and
  `tiers.*.gank` only).
- **Approach.** Read the baseline of WP-05-05. Two questions: is level 2 still easier than level 1 for the newcomer
  and regular hands; is sharp still under regular. Then:
  - Level 2 easier by 4 wins of 20 or more in both hands: one experiment, `tiers.rung3.gank` 0.5 to 0.7 (teamwork is
    the pack's own level axis, `scripts/locks.gd:96-103`); if that does not order them, swap the raider pairs of levels
    2 and 3 in `levels` and re-read both.
  - Sharp under regular by 4 of 20 or more at a level: no tuning. The pilot is one plan for every hand, so this is a
    finding about the parry's cost for a faster hand: write it up for area 01 with the cells' `you_counts`.
  - Neither: the 6-seed inversions were noise or the old pilot. Say so in the README.
- **Not.** No edit to `scripts/brain.gd` (598 lines), `fighter.gd`, `contact.gd`, `moves.json`, `contacts.json`. No
  stat change (hp, walk, wind-ups).
- **Acceptance.** The file and the README table agree (`tl ladder --print`). If data changed: `tests/bot_clumsy.gd`
  and `tests/bot_verbs.gd` PASS, the one-pack gate PASS (51 of 51), levels 1 to 3 re-read at 20 seeds on the middle
  three hands.
- **Size** M, mostly machine time. **Depends on** WP-05-04b, WP-05-05. **Context.** packs and docs.

### WP-05-12: biplane_duel: the chaser overshoots a brake, by level (M; only on owner decision 5)

- **Goal.** The brake does what its key says, most often against ROOKIE and seldom against ACE: a weakness a player
  can learn and the top level mostly lacks.
- **Why.** F10.
- **Files.** `engine/packs/biplane_duel/scripts/pilot.gd` (137 lines), `data/tune.json` (the three `levels` rows),
  `tests/bot_verbs.gd`, README.
- **Not.** No change to the flight law or the guns (`data/tune.json` outside `levels`). The test pilot flies the same
  mind code with its own row (`tests/support/hand_pilot.gd:23-24`): the new key is read as `lv.get("overshoot", 0.0)`,
  so that row needs no edit and the player's side stays as measured.
- **Approach, decided.** New level key `overshoot` (ROOKIE 0.7, PRO 0.4, ACE 0.15). While chasing inside 40 m, when the
  foe's speed falls by more than 6 m/s within 30 frames (a brake, the top of a loop), the mind draws once for that
  event; under `overshoot` it holds its heading and throttle for `react_tail_f` frames and skips the pull-up at
  `pilot.gd:96-98`, so she flies past.
- **Acceptance.** `tests/bot_verbs.gd` gains a scene: the rival 25 m on your tail, you brake; over seeds 1 to 10 she is
  in front of you inside 180 frames in at least 5 at ROOKIE and at most 3 at ACE. The ladder's `ace_sharp` at 20 seeds
  stays at 7 of 20 or under.
- **Red first.** The scene's ROOKIE count before the change, expected 0 (she always pulls up, F10); write down what it
  reads. **Size** M. **Depends on** owner decision 5; a 12-seed read of the 15 cells into `docs/ladders/biplane_duel.json`
  first. **Context.** packs.

### WP-05-13: level rows asked for by area 01 (S, reactive)

Area 01 changes rules in robot_soccer and arsenal_hockey and writes: "the row goes to planner 05 as a level-table
request", and that 05 "owns any level row that T4 forces" (`01-game-design.md`, WP-01-04 and section 6). Half a day is held on
day 6 for it. A request is a `levels` string in `engine/packs/<pack>/data/*.rules.json` (keys of
`engine/cores/rink/native/thirdjam/AI/DifficultyProfile.h:52-55`), measured with area 01's lab tool at 100 seeds, by
the experiment rule with the lab's cells as guards. Prefer a behaviour switch (`opp.lift`, `opp.read_lanes`,
`opp.pass_out`, `opp.hunt_radius_m`) over `speed_scale` and `red_skill`. Context: packs.

### WP-05-14: `tl new ladder`, the pilot's contract, the READMEs that point at dead tools (S)

- **Goal.** The next ladder, a builder's or the Foreman's, starts from the house pilot's rules instead of a twelfth
  hand-written one; no README names a tool that is gone.
- **Why.** F1, F4, F11.
- **Not.** No change to `tl new bot`. No cell listed in a manifest by the scaffold. No rewrite of an existing pilot.
- **Files.** `devx/lib/commands/new.mjs`, new `devx/templates/bot/pilot.gd` and `devx/templates/bot/ladder_cell.gd`,
  `devx/test/loop.test.mjs` (where `scaffoldBot` is tested, `:105-107`); `engine/packs/README.md` (a section
  "Ladders"); the six README lines of F1;
  `engine/packs/robot_soccer/tests/support/ladder_hand.gd:218` (`ok` is "played to the end and the hand acted").
- **Approach.** `tl new ladder --pack <dir> --levels a,b,c [--hands idle,newcomer,regular,sharp,perfect]` writes
  `tests/support/pilot.gd` when absent (the level tap, the idle hand, `tap_at` in a comment, the result keys `won`,
  `goals`, `against`, `frames`, `taps_lost`, `hand`, `metrics`, the seed without the hand's name) and one cell file a
  pair; it does not list them in the manifest and prints the `tl ladder` line. The README section says: where cells
  live, the one command, the baseline files, "one plan for every hand", "quote hand, seeds, interval, commit", and
  that a hokej figure is read in the rink lab with thirdjam's hands, not with `TLHand`.
- **Acceptance.** `node --test devx/test/loop.test.mjs` passes with a new case (the scaffold writes the pilot and one
  cell a pair, lists none, refuses to overwrite); `node devx/bin/tl.mjs check --tier fast` PASS;
  `git grep -n "lanes/G-" -- engine/packs` prints nothing.
- **Size** S. **Depends on** WP-05-01, 03. **Context.** devx, packs, docs. Coordinate `engine/packs/README.md` with
  area 01's WP-01-12, which rewrites that page last.

### WP-05-15: integration, the full gate, the final tables, the handoff (M)

- **Goal.** The trunk is on main with a green full gate, the three baseline files read at the landed commit, and a
  written state of the week.
- **Steps and acceptance.** The four steps of day 7 in section 5. Expected lines: every step of
  `node devx/bin/tl.mjs check --tier full` PASS with found equal to completed (the known red named there aside);
  `tl ladder --print` of each file equals the table in that pack's README.
- **Not.** No tuning on day 7. A figure that misses its band is written as missed.
- **Size** M. **Depends on** everything kept. **Context.** docs, packs, devx, kernel as merged; `tl check --tier full`
  before the merge to main (`CLAUDE.md`).

### WP-05-16: take 36 of the 37 listed cells out of three manifests (S; only on owner decision 6)

hockey 15, duel 16 and parkour 6 cells run in every full gate today. Keep `bot_ladder_rookie_perfect` in hockey (the
gate's one verdict about that game, `engine/packs/hockey/tests/bot_ladder_rookie_perfect.gd`) and every
`bot_hand_*.gd` (the cards' checks). Acceptance: the three one-pack gates PASS with 14, 16 and 6 fewer runs;
`tl ladder` still finds 15, 16 and 6 cells. Context: packs.

## 5. Day-by-day schedule

Godot slots for this area: 2 by day, 3 by night, always through `slot.sh`. Area 01 plans up to 3 of its own; the two
areas agree a split on day 1 (section 6).

| Day | Packages | Parallel or serial | End-of-day check |
|---|---|---|---|
| 1 | WP-05-01 then WP-05-02 (worktree `w05-ladder`); WP-05-03 (worktree `w05-hand`) | the two worktrees in parallel; 01 before 02; both merge into the trunk `w05` at the end of the day | `node --test devx/test/ladder.test.mjs` and `ladderfile.test.mjs` pass; `selftest.sh hand_timed` PASS; a 1-seed half_court cell runs on the pack as it is on main; fast tier PASS |
| 2 | WP-05-04 a, b, c (worktrees `w05-court`, `w05-shield`, `w05-kart`); WP-05-05 starts as each part merges into the trunk | the three parts in parallel; baselines serial on the machine: half_court by day, the kart overnight | the three one-pack gates PASS; `docs/ladders/half_court.json` at 20 seeds; the seconds a run are known and this table is corrected from them |
| 3 | WP-05-06 (`w05-court` and `w05-kart`); WP-05-14 (`w05-ladder`); shield_wall's baseline overnight | parallel | sheet tests in both manifests and green; the kart's dead keys gone with equal hashes; three baseline files in the trunk |
| **cut line** | **If only three days happen, the trunk is landed then, after the full gate, and this ships: the ladder on every pack with Wilson intervals and files; the timed press in the kernel and three pilots on it (four with the duel); baselines of three games; the bot sheets; the kart's dead keys removed; the READMEs corrected. No behaviour has changed yet, and every later change can now be measured.** | | fast tier PASS; one-pack gates of the three games PASS; `tl check --tier full` before the landing |
| 4 | WP-05-07 (`w05-court`); WP-05-09 (`w05-kart`) | parallel (two packs) | ledger rows for E1, E2, P1 and the yield rule, each kept or rejected with figures |
| 5 | WP-05-08 (`w05-court`); WP-05-10 (`w05-kart`) | parallel; each serial after the day-4 package of its pack | half_court's band cells at 20 seeds; the kart's idle cells at 40 seeds and the cause table |
| 6 | WP-05-11 (`w05-shield`); WP-05-13; WP-05-12 if decided (`w05-plane`); confirmations of days 4 and 5 at 20 seeds | parallel | shield_wall's table and verdict on its level order; every kept batch confirmed or taken back |
| 7 | WP-05-15 | serial | below |

Day 7, in this order:

1. Every package branch is in the trunk already (order of the week: `w05-ladder`, `w05-hand`, then the packs). Merge
   main into `w05` one last time. If another area raised `KERNEL_API` meanwhile, take the next number and run
   `node devx/bin/tl.mjs arch --index`. Compute the overlap before landing: `git diff --name-only main...w05` against
   `git status --short` of the landing checkout (`docs/OWNERSHIP.md`, "Landing").
2. `node devx/bin/tl.mjs check --tier full` on the merged tree through `slot.sh 3`, on a quiet machine. Expected:
   every step PASS with found equal to completed. The old hockey's `invariants.many_budget` was red before this week
   (`docs/shifts/2026-11-29-night/VERDICT.md:34-36`): report it with that figure, do not call it a pass.
3. Final read on the merged commit: the band cells of the three games at 40 seeds, `dirty` false, merged into the
   files; READMEs from `--print`.
4. The handoff, a section "State on day 7" in `docs/ladders/README.md` (if the harness refuses the write, the same
   text is the final message): per package landed, rejected or not run; T1 to T6 with their figures; every ledger; what
   no person has played (everything); the next three experiments.

## 6. Cross-area dependencies and collisions

- **01 game-design.** It edits no `brain.gd`, no pilot and no `levels` row, and hands this area four open questions
  (the kart's idle result, half_court's mates and rebounds, the biplane's bait, the duel's pilot):
  `01-game-design.md`, section 6. Collisions are mechanical:
  - `engine/packs/half_court/data/tuning.json`: 01 changes `level` and adds `drill_level`; this plan touches the three
    `levels` rows and adds `brain`. `engine/packs/half_court/pack.json`: both add tests and bump `version`.
    `engine/packs/bumper_kart_football/scripts/main.gd`: 01 adds keys near `:58-65` and in `_screen`; this plan adds
    the unknown-key check near `:54` and a `role` in the car rows of the state. 01 plans its first-match packages for
    days 2 and 3; this area's trunk takes main every morning, and a morning that brings a change to one of the three
    packs re-reads that pack's band cells with `--compare` before the day's work.
  - **One ladder tool, three plans.** 01's WP-01-01 writes a shell wrapper,
    `docs/plans/week-2026-12-01/tools/ladder_main.sh`, that copies a pack and lists its cells. 06's WP-06-03 makes
    `findCells` read the disk and adds `--list`, and says "if 05 edits the same file, 06 goes first on Day 1". Neither
    makes an unlisted cell runnable inside `tl ladder`; WP-05-01's staging does. Order: WP-06-03 first, WP-05-01 on top
    of it the same day, and 01's wrapper is deleted when WP-05-01 is in main (01's own words: "then `ladder_main.sh`
    goes away").
  - **One baseline.** 01 reads half_court and kart cells at 20 seeds on day 1, before the pilots change on day 2.
    Those figures are not comparable with `docs/ladders/*.json`. Ask: 01 reads the files instead of running its own
    after day 2; its day-1 numbers are a smoke test only.
  - **A rule change voids a baseline.** If 01 (or 03, which lets 01 retime wind-ups) lands a change to
    `scripts/sim*.gd`, a non-`levels` key of `tuning.json`, `scripts/sim/law.gd` or shield_wall's `moves.json` after
    day 2, the band cells of that pack are re-read with `--compare` by whoever lands second.
  - **Different bars.** 01's T5 asks the newcomer for at least half at the easy level; this plan aims at 14 to 18 of
    20. Both are in owner decision 1.
  - 01 parks half_court's ALL-STAR `aim` 1.05 "for a hand to judge first" (its WP-01-10). This plan recommends
    changing it. That is owner decision 2; until then the value stays.
  - **Asked of 01: one rule number.** `engine/packs/half_court/data/tuning.json` `shoot.fake_before_f` 3 to 9, so a
    person's finger can press the pump fake (F7). It changes what a short tap of Space does on a cleared ball: today a
    poor shot, then a fake. Without it WP-05-07 skips P1 and the bite is driven by the bots' own fakes only. It is part
    of owner decision 2.
- **03 animation-rigs and 04 feel-audio.** The tell floor of WP-05-07 is positional (a rival sits on you for 20
  frames, a shover runs at you with turbo). A pose for "about to reach" and a sound would make it readable; asked, not
  blocking. 04's `bot_feel.gd` reuses the pilots read-only: it should start from the pilots after WP-05-04 (day 2).
  03 takes selftest blocks 940 to 945; this plan takes 950 to 959.
- **06 code-quality.**
  - `devx/lib/commands/ladder.mjs`: see "One ladder tool" above. 06 leaves the table's columns and the pilot defect to
    this area (`docs/plans/week-2026-12-01/06-code-quality.md`, section 6).
  - **Its hash ledger** (WP-06-07, `devx/hashes/<pack folder>.json`, first recorded on its day 3) fails a hash that
    moved until it is accepted. This plan moves hashes on purpose in half_court, shield_wall, the kart and the
    biplane (pilots and state keys on day 2, behaviour on days 4 to 6), and must move none anywhere else:
    WP-05-03 is proven by a clean ledger diff for every other pack, and each landing of this area accepts its own
    packs' rows with 06's command and says why in the commit.
  - `engine/kernel/runner/manifest.gd:7`: areas 03 and 04 also raise `KERNEL_API` from 1.31. One step per landing;
    each later landing takes the next number and runs `tl arch --index`. 06's `api-use` rule (WP-06-12) wants a user
    for a new member: `tap_at` and `release_at` have `ex_timed` and three pilots.
  - `contracts/PACK.md:205`: 06 asks the owner the same question (its decision 2) and recommends two liveness cells a
    game in the gate. Either wording works for this plan; it is owner decision 6 here.
  - If 06 de-duplicates the duel and shield_wall (F9) in a later week, WP-05-04b's two pilot edits become one.
- **The machine, every area.** The governor has five Godot slots for the whole machine
  (`docs/shifts/2026-11-29-night/tools/slot.sh`). 01 plans up to three builders with Godot at once, 06 records hashes
  for an hour, 07 measures on a quiet machine. Ask: this area takes 2 slots by day and 3 by night; ladders never run
  while 07's quiet-machine reads or anyone's day-7 full gate are running.
- **07 performance.** Three sheet tests add three matches to half_court's gate; the help and bite scans add work to
  `brain.gd` each think tick: `invariants.many_budget` is in the acceptance of WP-05-07. WP-05-16 would take 36
  matches out of the full gate. A machine-wide governor in `tl` would replace `slot.sh`; not planned here.
- **09 foreman-pipeline.** `devx/lib/cards/hands.mjs` is not edited. `foreman/src/templates.ts:213` names the duel's
  pilot as the model and `foreman/src/house.ts:65` and `foreman/src/playsame.ts:27` read hockey's
  `bot_ladder_pro_regular`: this plan changes the first only on owner decision 3 and never the second. After the week
  the templates could name `TLHand.tap_at` and `tl new ladder`; that is 09's text.
- **10 designer-ux.** Level names and labels are theirs and 01's; this plan renames no level.
- **Cards (Director).** No card is edited. After the week the baselines could become `hands` bounds for a card that
  shows half_court; a proposal, not a task.

## 7. Owner decisions needed

1. **The house bands, and the idle rule.** Are R-0029's bands the bar for every game: the newcomer about 85 % at the
   easy level (area 01 asks at least half), the regular hand about half in the middle, the sharp hand about a quarter
   at the top; and may a player who does nothing win (the kart: 3 of 6 at rookie and pro; Arsenal's rookie was
   accepted at 4 of 6 by the Director)? Recommendation: yes to the bands as aims; idle at most a quarter at the easy
   level and almost never above it; reached by rivals who use their numbers, never by mates who stand by. Without an
   answer: the bands are used to report and to guard, and no change is kept or thrown out on the idle figure alone.
2. **half_court's level stats, and its pump fake.** ALL-STAR rivals shoot with their odds times 1.05, ROOKIE with 0.9
   and at 0.85 of the running speed. Replace the stats by what rivals do (the bite, the help)? And: today only a bot
   can press the pump fake on a cleared ball (a 3-frame window; a person's tap is 4 to 9 frames). Widen it to 9 frames,
   so that a short tap of Space is a fake and a hold is a shot? Recommendation: ALL-STAR to 1.0 now (the handbook
   already says "never hidden help"); ROOKIE's two numbers to 1.0 and 0.95 only if the newcomer still wins at least
   half; the window to 9, judged by your hand. Without an answer: the numbers and the window stay, the sheet reports
   them, and the rookies' bite is built and measured on the bots' fakes alone.
3. **The duel's test pilot.** Fix its late parry and roll, as shield_wall's was fixed (the ask of 30 Nov)? The game
   stays as landed; its README table is re-read. Recommendation: yes, because the Foreman hands that pilot to builders
   as the model. Without an answer: the duel is not touched.
4. **The kart: your mates leave you the ball you are going for.** A stated rule, as in hokej. Recommendation: yes.
   Without an answer: it lands if the experiment rule keeps it, because the accepted game already plays this way.
5. **The biplane: should a chaser fly past when you brake, more often at ROOKIE than at ACE** (ask (b) of 30 Nov)?
   Recommendation: yes; the key's own text promises it. Without an answer: not built.
6. **The contract's sentence on ladder cells** (`contracts/PACK.md:205`) no longer matches six packs. Proposed
   wording: "A pack may carry a difficulty ladder: tests named `tests/bot_ladder_<level>_<hand>.gd`, one per level and
   hand profile (`TLHand`). They are found by this name on disk and need not be listed in `tests`; `tl ladder --pack
   <dir>` runs every such cell over N seeds on a copy whose manifest lists them and prints wins per cell with a 95 %
   interval. A cell that is also listed in `tests` is run by the gate on one seed. A test read through a person's hand
   passes when it played to the end and the hand acted, not when it won." And: take 36 of the 37 listed cells of
   hockey, duel and parkour out of the gate (WP-05-16)? Area 06 asks the same question (its decision 2) and would keep
   two liveness cells a game in the gate; one answer serves both plans. Recommendation: yes to both. Without an
   answer: nothing in the contract or those manifests changes; the tool works either way.
7. **Machine time.** About 4,500 Godot runs this week for this area, roughly 50 hours of single Godot time (house
   estimates: 1,400 runs of baselines, 1,800 of screens and confirmations, 1,300 of final reads; 40 s a run on
   average). May ladders run at 3 slots between 22:00 and 07:00? Recommendation: yes. Without an answer: 2 slots by day
   only, the 40-seed reads shrink to 20, and the handoff says which figures are thinner for it.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was run.** No Godot, no ladder, no selftest. The cell counts of F1 come from calling `findCells` (a file
  read). Every win figure is a lane's, quoted.
- **Run times are estimates.** The repo records no seconds per ladder run. The first baseline cell corrects the
  schedule; if a kart or shield_wall run is much slower than estimated, cut cells before seeds, and say so.
- **The kart's idle result has no known cause** (F8). WP-05-10 may end with figures and a question, not a fix.
- **E2 (the bite) can push ALL-STAR the wrong way** through the person's mates. The rule rejects it then; half_court
  would keep E1 and the help.
- **Behaviour figures are read on one deterministic run a level.** A sheet bound that sits near its limit can flip on
  another seed; read seeds 1 to 3 before making a figure a bound, and set the bound with room.
- **The timed press adds no new human number,** but its spread (half the reaction range) is reasoning, like the rest
  of `TLHand` (`engine/kernel/API.md`, "Why these numbers"). Nobody has compared it with a recorded session.
- **The newcomer row is an upper bound.** Every pilot knows the game; a person on day one does not. A cell with the
  newcomer hand and only the verbs of the first 30 seconds would be stricter; not planned this week.
- **A copy of a pack hashing as its source** is taken from one lane's check (`PROOF-G-shield.md:250-251`) and from the
  lanes' practice; WP-05-01's parity check is on a listed cell only. A pack that reads its own folder name would
  differ in a copy. Check once per pack during WP-05-05: on a throwaway branch that lists one cell in the manifest,
  the in-place run of that cell and the staged run give one hash.
- **Other sessions.** `.claude/worktrees/ch-packs-A` and `d01-challenge` exist; they may be changing packs. Check
  `.claude/sessions.json` before touching a pack.
- **Not read:** `engine/cores/rink/native/thirdjam/AI/JamAICore.cpp` and `JamPlaytester.cpp`;
  `DifficultyProfile.cpp` past line 140; `engine/packs/hockey/scripts/ai/carrier.gd`, `roles.gd` and
  `scripts/keeper.gd`; `engine/packs/shield_wall/scripts/brain.gd` except as a diff against the duel's;
  `engine/packs/half_court/scripts/sim.gd` beyond the fake and the function list; `bumper_kart_football/scripts/sim/law.gd`;
  the pack scripts of hokej, arsenal_hockey and robot_soccer beyond their test pilots' heads; `parkour`'s `run_hand.gd`;
  `engine/JOURNAL.md` and `foreman/JOURNAL.md` beyond searches. Of the other nine plans, 01 was read in part and 06 in
  its ladder and cross-area parts; the rest were searched for this area's files only, late, and section 6 may miss a
  collision they name.
- **Not verified:** what the owner made of the six games; `docs/shifts/STATE.md` still lists the asks of 30 Nov as
  open.
