# Game design: week plan (2026-12-01)

Area 01: fun, core loops, balance and content of the ten house packs in `engine/packs/`. Planner 01 of 10.
Evidence marks follow `docs/design/METHOD.md` section 1: [H] a person's hand, [C] film, [B] a bot figure quoted with its
hand, [P] paper. Time is physics frames at 60 Hz. Nothing in this plan claims fun: only a person's hand can.

## 1. Verdict in ten lines

1. Ten house packs, nine in the Dungeons menu. Exactly one has a positive word from a person's hand: `hokej` ("hockey feel
   like thirdjam", the owner, 24 Nov, `docs/shifts/STATE.md:91`). The six games of 29 Nov are still "unplayed by a person"
   (`docs/shifts/STATE.md:7`); the old `hockey` and the `duel` were called garbage and slop by the owner.
2. Judged by `docs/design/METHOD.md` and the plays-twice checklist, the two games closest to "a person plays it twice" are
   the two on the rink core: **Hokej** (accepted feel, but one match and then nothing) and **Robot soccer** (the same feel,
   the cleanest ladder, but its kick and its tackle are dead keys and it has no verb of its own).
3. The measured design gaps are specific: carrying the ball over the line scores as well as a kick in Robot soccer; the
   balanced Hokej cut of lane K8 (eight kept rule changes) is not what the dungeon plays and nobody has played it; four
   games start a newcomer at PRO, one of them with no way to change the level at all.
4. Content that would give a second match a reason exists in the repo and is not reachable: thirdjam's twelve modes and
   its season ladder, and the Third Life cut. Winning five of the nine shipped games can never be recorded as a win.
5. **The one outcome this week buys:** on day 7 the owner sits down to two rink-core games with a designed reason to play
   again. Robot soccer: a goal must be kicked, the ball is taken with a key, the robots have a hammer, every change kept or
   rejected by a paired measurement. Hokej: thirdjam's cut, the Third Life cut and thirdjam's modes side by side in one
   menu row, with K8's three open questions on a playtest card.
6. Second, cheap and broad: every shipped game starts a newcomer at its easy level and says how to change it
   (half-court and kart changed in code; Hokej and Arsenal wait for an owner decision).
7. Day 1 builds the instruments first: today no command on main reads the hand ladder of any of the six night games, and
   every balance claim about them rests on 6 to 8 seeds a cell.
8. Deliberately left out: new mechanics for half-court, kart, shield wall and biplane (each has a design debt list in
   section 2, none is scheduled); the duel (parked by the owner's ruling of 22 Nov); the pass in hockey (three experiments
   rejected, the next idea needs an owner decision); bots, feel, look and menus (planners 05, 04, 02, 10).
9. Blocked on the owner: nothing in the first three days. Decisions 2 to 7 in section 7 change what ships, not what is
   built.
10. If only three days happen: the instruments, Robot soccer's first two rule changes, the first-match fixes of
    half-court and kart, and the Hokej variations kit.

## 2. Current state (evidence)

### 2.1 The ten games against the method (one row each)

"Hand" is the newest word of a person about the game. Ladder rows are wins by hand in the order idle / newcomer /
regular / sharp / perfect unless said; every one is [B] and names its seeds.

| Pack | Hand [H] | Verbs with frames, a defensive verb | Risk and reward | Skill floor and ceiling [B] | First 30 s | Match, progression, variety |
|---|---|---|---|---|---|---|
| `hokej` | "feel like thirdjam" (24 Nov) | yes (cartridge; matrix in `docs/design/HOCKEY-BALANCE.md:122-147`); poke, lift, check, brace | on the shipped cut the walk-in goal is a safe best move (27 % of thirdjam's hand's goals, `HOCKEY-BALANCE.md:155`) | thirdjam's hands at pro 24.5 / 75.5 / 76 % (novice / regular / good, 200 seeds); idle wins rookie 60.5 % (`HOCKEY-BALANCE.md:392-402`) | faceoff, panel stays; HOME lights PRO first | first to 3, about 2 min; REMATCH only; 12 modes and a season in the repo, not ported |
| `arsenal_hockey` | unplayed | hokej plus four tricks on F from pickups | tricks are worth 15 points of wins to thirdjam's regular hand at pro (73 against 58 %, 100 seeds, lane `REPORT.md:31-32`) | 6 seeds: rookie 4/4/6/6/6, pro 2/0/4/2/4 of 6: newcomer under idle, unresolved at 6 seeds | HOME lights PRO first | as hokej; only the human gets tricks |
| `robot_soccer` | unplayed | yes (cartridge, `data/contact_rows.json`); tackle, shove, bump | carrying the ball in is the safe best move: kick removed costs nothing | 8 seeds: rookie 0/5/6/8/8, pro 0/0/3/6/8, all-star 0/0/0/2/6: spreads at every level | HOME lights ROOKIE; no first-30 test | 3:00 and a golden goal; no progression; no hook of its own |
| `half_court` | unplayed (round 6 landed "on the owner's word of 30 Nov", commit b5855495) | yes (`data/tuning.json`); block, steal, shove | timing window yes; the open long shot is the best jump shot at every contest level | 6 seeds before round 6: ROOKIE 0/67/33/100/100 %, PRO 0/17/17/67/100 % | first touch 0 s, first shot 6-10 s (lane `REPORT.md:15`); starts at PRO | to 11 or 4:00; keys 1 2 3, no ladder; none |
| `bumper_kart_football` | unplayed | Rocket League's numbers in data; no dedicated defensive verb | boost tank; the flip shows no measured effect | 6 seeds: rookie 3/6/3/6/6, pro 3/2/4/4/6 of 6: idle wins half | at rookie first touch 2.6 s; at pro, the only level a person can get, 49.8 s | 5:00 and overtime; none; none |
| `shield_wall` | unplayed | yes (`data/moves.json`, `data/timelines.json`); block, parry, roll, dodge | by table: a parry whiff is open 20 frames, a parried light gives a heavy | 6 seeds, old pilot: level 0 0/3/4/5/6; level 2 easier than 1, sharp under regular | `tests/bot_first30.gd` seeds 1-4 pass | first to 3 rounds of 90 s; four levels, ENTER goes up; three rival archetypes; rally; loss card |
| `biplane_duel` | unplayed | yes (`data/tune.json`); roll with i-frames, loop, brake | guns cost nothing; no reversal exists | 6 seeds: ROOKIE 0/6/6/6/6 (saturated), ACE 0/0/1/2/4 | round 1 opens with the rival in front of the guns | best of 3, 90 s rounds; three levels by key; one rival |
| `duel` | "does not mean we delivered fun fighting game" (22 Nov) | full table; block, parry, roll | by table | 8 seeds: Wall 5/8/8/8 of 8 | lesson round hits while it teaches (`docs/design/CASES.md:353-354`) | best of 3; ladder of rivals; parked, not in the menu |
| `hockey` (old 3 v 3) | "unplayable garbage" (22 Nov, twice) | not audited | not audited | not audited | not audited | still row 8 of the menu |
| `parkour` | "looks great" (19 Nov) | the kernel walker's moves; no opponent | fall costs time | mean finish 2,604 / 1,260 / 1,079 frames (newcomer / regular / sharp, 20 seeds, README) | not measured | 60 s course of four stages; session bests only; one course |

### 2.2 Findings

**F1. Only one game has passed a person's hand, and the six night games rest on scripted hands at 6 to 8 seeds.**
The night verdict says so itself: "None of this has been played by a person yet"
(`docs/shifts/2026-11-29-night/VERDICT.md:14-16`). Their ladders are 6 seeds a cell (8 for robot soccer); the duel's README
states the width of such cells: "8 seeds give intervals of about +-30 points" (`engine/packs/duel/README.md:214`). So
"newcomer under idle" (Arsenal), "sharp under regular" (shield wall), "idle wins 3 of 6" (kart) and "regular under
newcomer" (half-court) are open questions, not findings. `tl ladder` defaults to 20 seeds
(`devx/lib/commands/ladder.mjs:17`). Cost: a week of tuning toward noise. Sure: read.

**F2. No command on main reads the ladder or the ablation matrix of any of the six night games.** `tl ladder` finds cells
by the manifest's `tests` (`devx/lib/commands/ladder.mjs:36-42`); the night's rule took every `bot_ladder_*` cell out of
the six manifests (`docs/shifts/STATE.md:589`), and each lane's own tool points at its worktree
(`docs/shifts/2026-11-29-night/lanes/G-court/tools/ladder.sh:4`). Three READMEs still give `tl ladder --pack
engine/packs/<pack>` as the command (`engine/packs/half_court/README.md:61`, `engine/packs/shield_wall/README.md:54`,
`engine/packs/arsenal_hockey/README.md:47`), which finds no cell there (inferred from `findCells`; not run). The
half-court ladder was last read before round 6 and before the fix 0cf0bc62 landed, so main's half-court is unmeasured;
shield wall's ladder was never re-run with its fixed pilot (lane `REPORT.md:44-45`). The rink games have a far better
instrument that the night did not use: the native lab plays any cartridge at 100 or more seeds without Godot
(`engine/cores/rink/lab/check_cartridge.mjs:2-11`). Sure: read.

**F3. Four games start a newcomer at the wrong level, and in one the level cannot be changed.**
- `bumper_kart_football`: the level is `"pro"` in `data/match.json:1` and in `scripts/main.gd:33`; the only ways to
  change it are key-less test hooks (`scripts/main.gd:62-65`, `:127`, `:143-145`); `pack.json:36-45` exposes `team_size`
  only. The lane's headline "newcomer 6/6 at rookie, first touch 2.6 s" describes a game no person can start; at pro its
  newcomer wins 2 of 6 and first touches the ball after 49.8 s (lane `REPORT.md:29-31`, newcomer hand, 6 seeds).
- `half_court`: `"level": 1` in `data/tuning.json:28`; keys 1 2 3 work only in the first 120 frames or after the end
  (`scripts/main.gd:52-55`), and the screen names them only after the end (`scripts/view.gd:385-386`). The pack's own
  playtester plays PRO (`tests/bot_playtest_newcomer.gd:22-24`), where the newcomer hand wins 17 % (6 seeds).
- `hokej` and `arsenal_hockey`: HOME lights the level of `data/match.json:3`, which is `"pro"` in both
  (`engine/packs/hokej/scripts/hud/front.gd:39`), and shows only the lit level's line (`front.gd:135`), so "New to hockey
  games? Start here" is not on screen. thirdjam's novice hand wins 24.5 % at pro and 97.5 % at rookie on the shipped cut
  (`docs/design/HOCKEY-BALANCE.md:395-397`, 200 seeds).
Cost: the first minute is the acceptance of a game (METHOD section 7) and checklist items 5 and 7; by these hands a
newcomer's first match in half-court or kart is one he loses about five times in six. Robot soccer, biplane and shield
wall start at their easy level. Sure: read.

**F4. Robot soccer: two dead keys and a safe best move, with the cure already built and switched off.** The lane's 8-seed
ablation at pro through the regular hand: the kick taken away 4/8 (+0.25 goals a match, "DEAD"), the tackle taken away
3/8 (the same as the full hand, "DEAD") (`docs/shifts/2026-11-29-night/lanes/G-robot/REPORT.md:36-45`). The cause is
named there: "carrying the ball over the line scores as well as a shot" into a 9 m goal with no keeper
(`engine/packs/robot_soccer/data/robot.soccer.cartridge.json`, `game.rink.goal_width_m` 9, no `skater.goalie`). The rink
core already has the rule that closed the same hole in hockey: `net_carry_wall` (`engine/cores/rink/CARTRIDGE.md:25`),
kept as E01b with "taking every shot away now costs thirdjam's regular hand 35 points of wins at pro ... and the planning
hand 58" (`engine/cores/rink/lab/experiments/LEDGER.md:55`). Robot soccer's sidecar holds only a level table
(`engine/packs/robot_soccer/data/robot.soccer.rules.json:1-7`), and because that sidecar exists the pack already runs on
the patched core. The same is true of `carry_holds_body` (E03, `LEDGER.md:112`: "The stick lift became a verb that
matters"). Cost: a game whose core verb is not worth pressing is a toy (METHOD section 6). Sure: read; that the lab
reproduces the walk-in on this cartridge is not verified (WP-01-02 checks it first).

**F5. Robot soccer has no verb or hook of its own.** It is hockey's verbs renamed (KICK, BUMP, TACKLE) on a pitch. The
owner asked for "Robots with doublesledged hammer allowed to bash oponents" (27 Nov, `docs/shifts/STATE.md:468-469`); the
night removed the Create versions' hammer and magnet ("subtract before adding") and listed bringing them back as its own
next step (lane `REPORT.md:100`). The cartridge schema has the mechanic as data: `hip_check` ("the next check lands from a
standstill, knocks down magnitude x as long and pushes 3 m", `CARTRIDGE.md:496`) with `trigger: "mode"` (held from the
drop, `:497`), and patch 0005 lets the bots use and answer an ability (`CARTRIDGE.md:38-55`), which is the owner's pick of
30 Nov (commit 834800d0: "Ask 1 arm A (bots use a new move by default)"). Cost: checklist item 27 (a hook absent from the
genre baseline). Sure: read.

**F6. The balanced Hokej is built, measured and unreachable.** `engine/packs/hokej/data/match.json:4` plays
`hockey.regular.cartridge.json`. Lane K8's `hockey.thirdlife` (eight kept experiments: no walked goal, no take without a
key, knockdowns of 0.7 to 1.5 s, the sprint bar as a real cost, rookie that needs the player: idle 23.5 % against 60.5 %,
`docs/design/HOCKEY-BALANCE.md:340-345`, `:392`) sits beside it with "**Status: unplayed**" (`:3`) and three questions for
the owner that nobody has put in front of him (`:243-250`). Its open targets are design, not tuning: the pass costs the
hand that makes it (T3), a carry lasts 0.79 s (T4), six verbs show no worth alone and the deke costs (T7)
(`:471-482`). Three cures for the pass were measured and rejected (E02, E06, E08: `LEDGER.md:85`, `:199`, `:250`); the
lane's own reading is that a fixed skater hands the puck to a worse mate, where NHL 94 moves the player with the puck
(`HOCKEY-BALANCE.md:292-295`). Cost: the one accepted game cannot get better until a person plays the cut. Sure: read.

**F7. A second match has no reason, and the reasons that exist are data nobody can reach.** Hokej's end card offers
REMATCH and MENU (`engine/packs/hokej/scripts/hud/flow.gd:254`). thirdjam shipped twelve modes and a season of eight
matches with twists; both are in the repo as cartridges (`engine/cores/rink/native/content/Cartridges/modes/`,
`.../ladder/season.ladder.json`) and "SEASON, MODES ... are not ported" (`engine/templates/rink_game/README.md:382`,
`:96`). The owner ruled on modes twice: they are third in his value order after collisions and mechanics (R-0036,
`docs/research/hockey-teardown/RULINGS.md:94`) and their list is "titles on left side ... sorted asc, and preview on right
half" (R-0069, `:97`). The season's wording is the "director's cut" theme he retired (R-0013, R-0064, `:92`, `:96`), so the
season is not proposed as written. Porting either into the pack is fenced: the shared scripts must equal the template
byte for byte (`engine/tools/selftest.d/851-rink-template.sh:2`), the template must stay between 5,500 and 5,700 lines
and is at 5,693 (`foreman/src/test/e3g_growth.test.ts:75`), and a pack may hold 6,000 lines
(`engine/kernel/runner/lint.gd:9`). The owner's own menu rule of 28 Nov gives the cheap way: one row a game, "if
modes/variations, then possibility to switch inside" (`engine/kernel/dungeon/dungeons.gd:30-34`, user rows with
`variant`). Sure: read.

**F8. Arsenal's tricks are the human's alone.** `engine/packs/arsenal_hockey/data/` has no `arsenal.rules.json`, so
`bot_ability_share` is 0 ("0 = thirdjam", `CARTRIDGE.md:44-45`) although the core carries patch 0005 since commit
4490f92a and the owner picked that arm. A toy only one side holds has no answer (METHOD direction 3: "Every skill mechanic
must matter, and must have an answer", `docs/design/DIRECTIONS.md:29`). Sure: read.

**F9. Winning five of the nine shipped games is never recorded, and the only team-game unlock points at the old hockey.**
The Home's trophies count a win only from a pack's `TLRules`
(`engine/kernel/world/build/trophies.gd:39-42`); `hokej`, `arsenal_hockey`, `robot_soccer`, `half_court` and
`biplane_duel` have no `TLRules` at all (0 matches in their `scripts/`). The own-simulation packs cannot simply add one:
a pack that declares `rules` and keeps a `score` or `clock` variable is charged a bypass
(`engine/kernel/runner/lint.gd:177-178`, `:390-391`). The unlock rules name three games, one of them
`game.ice_hockey_three_against`, the pack the owner called garbage (`engine/kernel/world/build/unlocks.json:6`). The
M3 lane already proposed the cure and left it for the Director: a manifest key `dungeon.results`
(`engine/kernel/world/build/PATCHES-M3.md:25-29`). Cost: checklist item 22 ("failure gives something") and the two-worlds
premise. Sure: read. Not this area's code: decision 6 and section 6.

**F10. Half-court: what the rules reward.** From `data/tuning.json:7-13` and `scripts/sim_ball.gd:102-119`, `:139`, the
value of an open, perfectly timed shot is: beyond the arc 0.38 x 1.25 x 2 points = 0.95; just inside the arc 0.55; mid
0.625; close 0.775; a layup 0.78; a dunk 0.97. Good timing instead of perfect: 0.76 beyond the arc against 0.62 close.
Contest multiplies every jump shot alike (x0.8 near, x0.55 tight, x0.7 a hand in the air), so the long shot stays the
best jump shot at every contest level. The lane's ablation agrees: the hand with only the shot wins as often as the full
hand (17 and 17 %, regular hand at PRO, 6 seeds, lane `REPORT.md:48-51`), "Shooting is the game". Also read: ALL-STAR
rivals shoot at 1.05 of the human's odds (`data/tuning.json:26`, `scripts/sim_ball.gd:117-118`), above the player's own
limit (checklist item 14); a tie at 4:00 plays on with no word on screen (the event is emitted at `scripts/sim.gd:545-550`,
`scripts/view.gd:335-365` has no case for it, the clock reads 0:00); R works only after the end
(`scripts/main.gd:56-57`). Whether 0.95 against 0.775 is wrong is a call for a hand; what is certain is that nobody chose
it. Sure: read (the values are computed from the table, not measured in play).

**F11. Kart, shield wall and biplane: design debt, named and not scheduled.**
- Kart: besides F3, a match cannot be restarted before its final whistle (`scripts/main.gd:284-287`); the flip has no
  measured effect and the idle hand wins 3 of 6 at rookie and pro, both at 6 seeds (lane `REPORT.md:9`, `:26-31`, `:78`);
  the playtester's worst three (camera behind the boards, unreadable pads, teams alike) are other areas'
  (`REPORT.md:42-45`).
- Shield wall: the most complete design sheet of the ten (For Honor's wind-ups 30 / 24 / 46 in `data/moves.json`, twelve
  held timelines, a loss card `scripts/main.gd:421-431`, rally `data/tuning.json:51-54`, a ladder of four levels
  `scripts/main.gd:258-260`). Open: the ladder with the fixed pilot, level 2 easier than level 1, a raider between the
  camera and the player, a range cue for a whiff (lane `REPORT.md:44-45`, `:61-62`).
- Biplane: the guns have no cost (`data/tune.json:6` prices boost, roll and loop only; `scripts/main.gd:229-230`), so
  holding fire is never a decision; no move turns a chase around ("she never flies into a braking or looping plane, so
  places never swap", lane `REPORT.md:37-38`); a round drawn on equal hull scores nobody and repeats
  (`scripts/main.gd:436-443`).
Sure: read.

**F12. The duel and the old hockey.** The duel is parked by ruling ("Keep duel as is, we will return there later",
`docs/shifts/STATE.md:114-117`) and is not in `engine/boot/dungeons.json`. Its fastest threats are still 18 and 12 frames
(`engine/packs/duel/README.md:115`) against the method's 20-frame floor; shield wall carries the slower table. The old
`hockey` is still `engine/boot/dungeons.json:11`, is the only red of the packs gate (`many_budget` 1.059 ms against 1.0,
`docs/shifts/2026-11-29-night/VERDICT.md:34`) and owns the unlock rule of F9. Sure: read.

**F13. The six night games have no design page.** `docs/design/` holds METHOD, CASES, DIRECTIONS and HOCKEY-BALANCE; the
six have keys, files and lane proofs but no fantasy, pillars, loop with decisions or kill lines, the eight paper stages
of METHOD section 3. `engine/packs/README.md:10-18` lists four of the ten house games. The card for an arcade sport still
shows the old hockey and says "difficulty is their speed and reaction" (`engine/cards/team_possession.json`, `fun.rivals`),
the slop id `speed_stat_difficulty`. Sure: read.

**What is good and must not be broken.**
- G1. Hokej's parity with thirdjam, the owner's accepted feel: the shared scripts equal the template
  (`selftest rink.template`), `engine/cores/rink/native/thirdjam*` is never edited, the patched core with every switch off
  plays thirdjam hash for hash (`rink.sh balance-thirdlife --parity`).
- G2. Keys answer in 1 to 3 frames and no dead key in the six night games (each pack's `tests/bot_gym*.gd`); the
  per-frame visual checks (half-court `scripts/view.gd`, shield wall `scripts/probe.gd`).
- G3. Difficulty by clumsiness in data: every level table differs in reaction, aim and rates, the mates stay
  (`engine/packs/half_court/data/tuning.json:23-27`, `engine/packs/bumper_kart_football/data/bots.json`,
  `engine/packs/biplane_duel/data/tune.json:15-19`).
- G4. Every feel number in a data file a person can change between two plays (METHOD section 8).
- G5. K8's discipline: one change at a time, a hypothesis and a target before the run, the same seeds before and after,
  two kinds of hand, kept or rejected with figures (`docs/design/HOCKEY-BALANCE.md:229-241`). This plan uses it unchanged.
- G6. Determinism and "a game in a world plays as it does alone" (15 of 15 on 30 Nov).

## 3. Targets and how they are measured

Law for every row: a figure names its hand and its seeds; a figure never passes fun or feel; a cell is read at 20 seeds
or more through Godot and 100 or more through the lab; a cell that did not complete every seed is not a result.

| # | Target | Instrument | Baseline in the repo |
|---|---|---|---|
| T1 | Instruments on main: the hand ladder and the verb matrix of any house game by one command | `docs/plans/week-2026-12-01/tools/ladder_main.sh` (WP-01-01) and `engine/cores/rink/lab/pack_cells.mjs` (WP-01-02) | 0 of the 6 night games (F2) |
| T2 | Robot soccer: no goal without a kick; taking the kick away costs the planning hand at least 30 points of wins at pro | `rink.sh check-cartridge` (its "goals walked in" line) and the lab matrix, 100 seeds | kick removed: 4/8 against 3/8, no cost (regular hand through `TLHand`, pro, 8 seeds, F4) |
| T3 | Robot soccer: every kept verb costs its user when taken away (two standard errors at one level, both arms agreeing in sign) and none wins alone (no single verb above 60 % of the full hand): K8's T7 wording | the lab matrix, planning hand, 100 to 200 seeds | tackle dead, kick dead (F4) |
| T4 | Robot soccer stays a newcomer's game after every change: thirdjam's novice wins at least 85 % at rookie (thirdjam's own bar, R-0029 in `LEDGER.md:275`), the idle hand at most 25 % at every level (K8's T8), the human is knocked down at most 3 times a match at pro (K8's T6) | lab ladder 100 seeds; one Godot cell `rookie_newcomer` at 20 seeds | newcomer 5/8 at rookie, idle 0/8 (`TLHand`, 8 seeds) |
| T5 | First match: every shipped game opens at its easy level, says on screen how to change it, and the newcomer hand wins at least half its matches there (house bar: above the checklist's 10 to 20 % floor, below thirdjam's 85 %) | `ladder_main.sh` at 20 seeds; a new `tests/bot_first_level.gd` in two packs | half-court opens at PRO (newcomer 17 %, 6 seeds); kart at pro with no selector (newcomer 2/6); hokej and Arsenal light PRO |
| T6 | The owner can reach thirdjam's cut, the Third Life cut and thirdjam's modes from one menu row, each one linted, smoke-run and measured | the kit's check script (WP-01-09) | 1 cut reachable |

Not a target, said plainly: checklist item 30 (voluntary replay) and the [H] items 2, 4, 13, 21, 26, 28. The week ends
with playtest cards for them (WP-01-12), not with a claim.

## 4. Work packages

Conventions for every package:
- A worktree and a branch each: `git worktree add .claude/worktrees/w1201-gd-<nn> -b w1201-gd-<nn> main`; a claim in
  `.claude/sessions.json` for the files listed; `tl trees remove`, never `git worktree remove`.
- Every Godot run goes through the machine governor of 29 Nov (the owner's rule: CPU under 70 %):
  `bash docs/shifts/2026-11-29-night/tools/slot.sh <k> wk01 -- <command>` with k = the number of Godots the command starts,
  at most 3. Lab runs are native: at most 4 jobs.
- **The one-pack gate** (used in acceptance below):
  `R="$(git rev-parse --show-toplevel)/.tl/gateroot_<pack>"; rm -rf "$R"; mkdir -p "$R/<pack>"; cp -r engine/packs/<pack>/. "$R/<pack>/"; TL_GATE_PACKS_DIR="$(cygpath -w "$R")" bash docs/shifts/2026-11-29-night/tools/slot.sh 1 wk01 -- node devx/bin/tl.mjs check --tier full --only packs`
  Expected: `PASS  packs [1/1] found 1, completed 1` (the seam is `devx/lib/gate/steps/packs.mjs:6`).
- `node devx/bin/tl.mjs check --tier fast` before every commit (expected: 5 of 5 PASS). The full tier before the merge
  is day 7's.
- A content change bumps the pack's `version`. A changed rule is named in the pack's README in one line a player would
  say. Evidence (tables, the lab's JSON lines) goes to `docs/plans/week-2026-12-01/evidence/<package>/`.
- This area does not edit `brain.gd` files, test pilots, level tables (`levels` rows), cameras, clips or sounds. Where a
  target needs one, it is a note for planners 05, 04, 03 or 02 (section 6).

### WP-01-01: house ladders on main, and the baselines (M)

- **Goal.** One command reads the hand ladder or the ablation matrix of any own-simulation house game on main, and the
  cells this plan moves are read at 20 seeds before anything changes.
- **Why.** F1, F2. Target T1.
- **Files.** New `docs/plans/week-2026-12-01/tools/ladder_main.sh`; new
  `docs/plans/week-2026-12-01/evidence/baseline/*.txt`. No pack file.
- **Approach.**
  1. Write `ladder_main.sh <pack> [seeds=20] [cells=all] [par=2]`: copy `engine/packs/<pack>/` to `.tl/ladder/<pack>`
     in the tree it runs in; rewrite the copy's `pack.json` `tests` to every `tests/bot_ladder_*.gd` found on disk (or to
     the named cells; a named cell with no file is "NOT RUN", exit 2); run
     `node devx/bin/tl.mjs ladder --pack .tl/ladder/<pack> --seeds <n> --par <par>` through `slot.sh <par>`. This is the
     lanes' own tool (`docs/shifts/2026-11-29-night/lanes/G-court/tools/ladder.sh`) with the worktree path taken out. Use
     `python -I` for the manifest edit, written to a file first (long heredocs have truncated on this machine).
  2. Prove it: `half_court` cell `rookie_idle` at 2 seeds prints a table with 2 of 2 completed.
  3. Baselines at 20 seeds, in the background, one pack at a time: `half_court` cells `rookie_idle`, `rookie_newcomer`,
     `rookie_regular`, `pro_newcomer`, `pro_regular`; `bumper_kart_football` cells `rookie_idle`, `rookie_newcomer`,
     `pro_newcomer`; `robot_soccer` cell `rookie_newcomer`. Save each table with the commit sha it was read on.
     House estimate of machine time: a 20-seed cell of a 4 to 5 minute match is about an hour at par 1 (the kart lane
     measured about one run every 3 minutes, lane `REPORT.md:32`).
- **Not.** Do not put ladder cells back into a house manifest (the gate would play them). Do not edit `devx/`
  (section 6 hands `tl ladder` to planner 06). Do not block a session on a ladder: start it, record the log path, go on.
- **Acceptance.** `bash docs/plans/week-2026-12-01/tools/ladder_main.sh half_court 2 rookie_idle 1` exits 0 and its last
  line is a `tl.devx/1` JSON line with `"ok":true`; the nine baseline tables exist, each with every seed completed.
- **Red first.** `node devx/bin/tl.mjs ladder --pack engine/packs/half_court --seeds 1` on main finds no cell (record
  what it prints in the evidence folder).
- **Size** M (the script is small; the baselines are machine time). **Depends on** nothing.
- **Risk and rollback.** A pack copied outside `engine/packs` must still load (the lanes did exactly this, a
  base-declared pack included: `engine/packs/robot_soccer/README.md:41`). Rollback: delete the tool.
- **Context.** docs: "docs in the same commit; `docs/generated/**` only from its generator".

### WP-01-02: the lab reads a pack's cartridge: ladder and verb matrix at 100 seeds (M)

- **Goal.** For `robot_soccer` and `arsenal_hockey`: a ladder (idle, novice, regular, good, and the planning hand's
  three settings, at rookie, pro, all-star) and a verb matrix (the planning hand at pro without one verb, and with one
  verb only) from the native lab, paired by seed, with standard errors.
- **Why.** F1, F2, F4. Targets T1 to T4.
- **Files.** New `engine/cores/rink/lab/pack_cells.mjs`; read `engine/cores/rink/lab/cells.mjs` (exports `cfg`,
  `runAll`, `readCell`, `summarize`, `paired`, `plan`), `engine/cores/rink/lab/experiments/run.mjs` (how K8 runs an arm
  from a scratch content folder) and `engine/cores/rink/lab/check_cartridge.mjs:84-100` (the cartridge as
  `Cartridges/<name>.cartridge.json` with its `<name>.rules.json` beside it).
- **Approach.**
  1. `node engine/cores/rink/lab/pack_cells.mjs <cartridge.json> [--rules <file>] --set ladder|matrix|<cell ids> [--seeds 1-100] [--jobs 4] [--out .tl/packcells/<name>] [--json <file>]`.
     It validates the cartridge with `engine/cores/rink/schema/validate.mjs`, copies
     `engine/cores/rink/native/content` to the scratch folder, writes the pair in as `tlpack`, sets `cfg.exe`
     (`rinklab-thirdlife.exe` when a rules file is given), `cfg.content`, `cfg.cartridge`, runs the cells and prints one
     row a cell: wins % with one standard error, goals for and against a match, goals walked in, the human's knockdowns a
     match, a carry's seconds; for a matrix cell the paired difference against the full hand, `*` at two standard errors.
     Cell ids are K8's (`pro.plan-regular.x-shoot`, `rookie.regular.x-idle`, `pro.plan-regular.only-none`).
  2. First run, before any table is believed: `bash engine/tools/rink.sh check-cartridge
     engine/packs/robot_soccer/data/robot.soccer.cartridge.json --rules
     engine/packs/robot_soccer/data/robot.soccer.rules.json --defects --seeds 10`. If the `skate_only` cell reports
     `clone_mismatch` above 0, the planning hand "is NOT VALID here" (`check_cartridge.mjs:66-67`): then the matrix uses
     thirdjam's playtester only (`-remove=<verb>`), and the report says so in its first line.
  3. Baselines: `robot.soccer` ladder and matrix (verbs `shoot`, `pass`, `check`, `poke`, `lift`, `sprint`, `stop`,
     `deke`, `spin`, and the group `lift,check,poke` that K8 named as the first missing cell,
     `docs/design/HOCKEY-BALANCE.md:456-458`); `arsenal` ladder with `check-cartridge ... --toys`. 100 seeds a cell.
  4. Write both tables into `docs/plans/week-2026-12-01/evidence/lab/` with the commit sha, and one paragraph: does the
     lab reproduce the lane's two dead keys and the walked goals of F4? If it does not, say so first: WP-01-04 is then
     re-decided by the Director before it runs.
- **Not.** Do not change `check_cartridge.mjs`'s arguments or its `tl.rink.check/1` line (the Foreman parses it and
  caches by argument). Do not touch `LEDGER.md` or `experiments/E*.json` (generated from each other). Do not edit
  anything under `engine/cores/rink/native/`.
- **Acceptance.**
  `node engine/cores/rink/lab/pack_cells.mjs engine/packs/hokej/data/hockey.regular.cartridge.json --set rookie.regular.x-idle --seeds 1-200`
  exits 0 and reproduces K8's 60.5 % for the hand that never moves (`HOCKEY-BALANCE.md:392`) to within one match in a
  hundred: lab matches are decided by their seed, so a larger difference is reported with its cause, never averaged away;
  `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 wk01 -- bash engine/tools/selftest.sh rink` stays green (every
  `rink.*` case PASS);
  `bash engine/tools/rink.sh balance-thirdlife --parity` PASS.
- **Red first.** Not applicable (a new instrument); the reproduction of K8's idle figure is its proof.
- **Size** M. **Depends on** the lab executables: `engine/cores/rink/lab/bin/` is not tracked, so a fresh worktree runs
  `bash engine/tools/rink.sh lab-build` and `lab-build-thirdlife` first (scons and a compiler; "NOT RUN", exit 2,
  without them).
- **Risk and rollback.** The lab built in the main checkout may predate patch 0005; a rules file with
  `bot_ability_share` that the lab refuses means rebuild. Rollback: delete the new file.
- **Context.** cores: "may use the kernel API, kits, rigs and style; ... `engine/cores/rink/native/thirdjam*` is
  thirdjam's source byte for byte ...; `engine/tools/selftest.sh rink` stays green".

### WP-01-03: Robot soccer's design page (S, paper)

- **Goal.** `docs/design/ROBOT-SOCCER.md`: the paper stages of METHOD section 3, the verb matrix with today's measured
  status, the targets, and an experiment ledger that WP-01-04 to 07 fill. Evidence [P]: it passes paper stages only.
- **Why.** F13, F4, F5. It is what a builder and the owner read instead of the lane proof.
- **Files.** New `docs/design/ROBOT-SOCCER.md`. Model: `docs/design/HOCKEY-BALANCE.md` sections 1, 3, 5, 6, 9, 11.
- **Content already decided (write these, then the tables).**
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
  Numbers: 0.81 m `engine/packs/robot_soccer/README.md:31`; 64 x 46 m and 9 m the cartridge; 8.79 m/s lane
  `REPORT.md:23`.
  Pillars: (1) **The ball goes in by a kick.** Rules out walking it in and goals nobody chose. (2) **A hit is a choice
  with a price.** Rules out knockdowns as a rhythm (at most 3 a match on the human at pro) and a hit with no cooldown.
  (3) **Three minutes, always alive.** Rules out a match decided in its first minute and an end without a golden goal.
  Loop: 3 s: carry one more length or kick now; bump, shove or tackle the carrier. 30 s: a rush to the big goal, a kick
  or a strip, the rush back. 3 min: the clock, the lead, the golden goal.
  The verb table has one row for each of: drive, boost, brake, kick (tap, charged), pass (lob), bump, shove (brace),
  tackle, feint, spin, hammer; columns cost / reward / window / answer / status today / decision (keep, repair, cut),
  filled from WP-01-02's matrix and lane `REPORT.md:36-45`. A verb the matrix cannot make matter by day 6 is listed as a
  cut for the owner, never tuned in silence.
- **Not.** No contract keys (the owner, 23 Nov: design lines stay labelled lines, `docs/shifts/STATE.md:107`). No claim of
  fun. No number without its source or the words "house estimate".
- **Acceptance.** The file exists; every figure in it carries a hand, seeds and a path;
  `git grep --no-index -n "KILL IF" -- docs/design/ROBOT-SOCCER.md` prints 4 lines (`--no-index` also reads a file that is
  not committed yet); `node devx/bin/tl.mjs check --tier fast` PASS.
- **Size** S. **Depends on** WP-01-02 for the status column (write the frame first, fill it when the tables land).
- **Risk.** None to the game. **Context.** docs (rule as above).

### WP-01-04: R1, the kick is the only way to score (S)

- **Goal.** A carried ball cannot cross the goal line; a kick or a pass can. The screen teaches it once.
- **Why.** F4. Targets T2, T4.
- **Files.** `engine/packs/robot_soccer/data/robot.soccer.rules.json` (add `"rules": {"net_carry_wall": true}`; the level
  table stays); `engine/packs/robot_soccer/scripts/main.gd` (the hint, own lines: the pack declares
  `"base": "rink_game"`, so its changed lines count as its own); new `engine/packs/robot_soccer/tests/bot_first30.gd`;
  `engine/packs/robot_soccer/pack.json` (the test, `version` 0.1.0 to 0.2.0);
  `engine/packs/robot_soccer/README.md`; the ledger row in `docs/design/ROBOT-SOCCER.md`.
- **Approach.**
  1. The rule: one key, nothing else in this package.
  2. The hint: while the human is the carrier (`snap["Carrier"] == snap["HumanIndex"]`) and stands within 1.5 m of the
     rivals' goal line between the posts for 20 frames, the hint line reads `KICK IT IN: LEFT BUTTON` until he kicks or
     leaves; at most three times a match. 1.5 m and 20 frames are house estimates in the pack's data, to tune by hand.
     The way to the hint line is the one Arsenal's `_shot_answer` uses (`engine/packs/arsenal_hockey/scripts/main.gd`,
     README line 45).
  3. `tests/bot_first30.gd`, modelled on `engine/packs/arsenal_hockey/tests/bot_first30.gd`: PLAY NOW at ROOKIE, the
     newcomer hand of `tests/support/ladder_hand.gd`; it reports first touch, first kick released and first goal in
     frames and fails when no kick leaves in 1,800 frames or a press gets no answer. Run it on main first and record
     its numbers as the baseline; hold the thresholds it met there.
  4. Measure, paired, 100 seeds: the ladder and the cells `pro.plan-regular`, `pro.plan-regular.x-shoot`,
     `pro.regular`, `pro.regular.x-shoot`, `rookie.novice`, `rookie.regular.x-idle` before and after.
  5. Verdict by K8's rule: kept when T2 moved and T4 holds; else rejected with its figures and the file restored. If
     only T4's rookie row breaks, the rule is kept and the row goes to planner 05 as a level-table request.
- **Not.** Do not touch `robot.gym.rules.json` (the gym has no goal to defend). Do not change the goal's size or add a
  keeper in this package (one change between two reads). Do not edit shared base files beyond `scripts/main.gd`.
- **Acceptance.**
  `bash engine/tools/rink.sh check-cartridge engine/packs/robot_soccer/data/robot.soccer.cartridge.json --rules engine/packs/robot_soccer/data/robot.soccer.rules.json --seeds 100 --plan-seeds 20 --defects`:
  last line `"tool":"tl.rink.check/1","ok":true`; no level line contains "goals walked in" (the phrase is printed only
  above 0, `check_cartridge.mjs:382`);
  `node engine/cores/rink/lab/pack_cells.mjs <the pair> --set pro.plan-regular,pro.plan-regular.x-shoot --seeds 1-100`:
  the paired difference is -30 points or lower, starred;
  `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 wk01 -- bash engine/tools/tl.sh bot --pack=engine/packs/robot_soccer --test=tests/bot_first30.gd --seed=1`
  (seeds 1 to 4): `"id":"bot.ok","ok":true`; the one-pack gate PASS.
- **Red first.** The same `check-cartridge` command on main prints "goals walked in" at one level or more, and the
  matrix pair differs by less than 10 points. If main shows neither, stop: F4 did not reproduce (see WP-01-02 step 4).
- **Size** S. **Depends on** WP-01-02; WP-01-03 for the ledger.
- **Risk and rollback.** A scripted hand that still drives at the line loses wins (K8 saw thirdjam's hand lose 11.7
  points, `LEDGER.md:55`): that is the hand's cost, read both hands. A newcomer may read the stopped ball as a bug: the
  hint is the cure and a person judges it (card in WP-01-12). Rollback: remove the `rules` block.
- **Context.** packs: "every house game passes all verbs (`tl check --tier full --only packs`);
  `engine/packs/README.md`".

### WP-01-05: R2, the ball is taken with a key or not at all (S)

- **Goal.** A body that only drives into the carrier no longer takes the ball; a tackle, a shove or a bump that knocks
  him over does.
- **Why.** F4 (the dead tackle), pillar 2. Target T3.
- **Files.** `engine/packs/robot_soccer/data/robot.soccer.rules.json` (`"carry_holds_body": true` in the `rules` block);
  README; ledger; `pack.json` version.
- **Approach.** One key. Measure, paired, 100 seeds: carry seconds, takes with and without a key (the lab prints both),
  the matrix cells for `poke`, `lift`, `check` and the group `lift,check,poke`, and the ladder. Expected from E03: the
  shove (the core's lift) starts to matter, the mates keep the passes they are given; the tackle (the core's poke) may
  still show nothing alone.
  Decision already made for that case: the three ways to take a ball hide each other
  (`HOCKEY-BALANCE.md:456-458`); if the group cell costs two standard errors and a single verb costs nothing in both
  arms, that verb is written into the design page as a **cut for the owner** (the tackle first), not repaired by new
  rules this week.
- **Not.** No change to `stick.*` cartridge numbers in the same package. No bot or level row.
- **Acceptance.** The `check-cartridge` command of WP-01-04 still ends `"ok":true`; the matrix shows the group cell at
  two standard errors or more and at least one of the three single cells starred in one arm with the same sign in the
  other; T4's three rows hold; the one-pack gate PASS.
- **Red first.** Main's matrix (WP-01-02 baseline) shows `x-poke` inside one standard error of zero.
- **Size** S. **Depends on** WP-01-04 landed or rejected (same files, serial).
- **Risk and rollback.** The cheap take was a newcomer's friend (K8: the planning novice at pro fell 21.7 points,
  `LEDGER.md:112`): T4's rookie row decides. Rollback: remove the key.
- **Context.** packs.

### WP-01-06: R3, the hammer (M)

- **Goal.** Robot soccer's own verb: F swings the hammer, a bash from a standstill that sends a robot 3 m and puts it
  down for about a second and a half. Every robot has it, the rivals use it, and the human can see it coming.
- **Why.** F5; the owner's ask of 27 Nov and his pick of 30 Nov. Targets T3, T4.
- **Files.** `engine/packs/robot_soccer/data/robot.soccer.cartridge.json` (`game.abilities`);
  `engine/packs/robot_soccer/data/robot.soccer.rules.json` (`bot_ability_share`, `bot_ability_skill`,
  `bot_ability_team`); `engine/packs/robot_soccer/data/skin.json` (`ability_names`: `{"hip_check": "hammer"}`, the key
  exists: `engine/packs/robot_soccer/scripts/hud/skin.gd:15`); HOME's `about` line; README; ledger; `pack.json` version.
- **Decisions already made.**
  - The hammer is the core's `hip_check` under the game's own name. No new C++ verb this week
    (`CARTRIDGE.md:240-242`).
  - `{"kind": "hip_check", "trigger": "mode", "cooldown_frames": 600, "magnitude": 0.5}`: held from the drop, unlimited
    uses, 10 s apart (`CARTRIDGE.md:497-501`). The core multiplies the knockdown a full-strength hit gives by the
    magnitude (`engine/cores/rink/native/thirdjam/Private/JamSim.cpp:2400-2404`); with this cartridge's
    `knockdown_frames` 180 that should be about 90 frames, and the first lab run reads the real figure. The aim is 60 to
    100 frames down: "big hits with a fast get-up, so a hit is a moment, not a removal"
    (`docs/GAME-QUALITY.md:101-102`), K8's E04 range. 600 and 0.5 are house estimates.
  - Bots: `bot_ability_share` 0.3, `bot_ability_skill` 0.5, `bot_ability_team` 0 (both teams: the human's mates swing
    too, so the toy is nobody's privilege). `dive_share` and `dive_shot_share` stay 0.
- **Approach.** Apply; read `check-cartridge ... --toys` (the hand with and without F, paired, up to 80 seeds); read the
  matrix cells `pro.regular.x-ability` and `pro.regular.only-ability`; read T4's rows, above all knockdowns of the human
  a match at pro. One tuning round is allowed, on one number (the cooldown first, then the share), each re-read.
  Kept when: the toy's paired difference is two standard errors or more; the hand with only the hammer wins under 60 %
  of the full hand; knockdowns of the human at pro at most 3; thirdjam's novice still wins 85 % at rookie.
- **Not.** Do not draw a hammer, add a clip, a word in the middle of the screen or a sound here (planners 02, 03, 04:
  section 6). Until they do, the hammer is a plate and a body flying 3 m: the playtest card says so, and slop id
  `hud_only_twist` is the risk named on it. Do not give it to the rivals only.
- **Acceptance.**
  `bash engine/tools/rink.sh check-cartridge <the pair> --seeds 100 --plan-seeds 20 --defects --toys`: `"ok":true`, the
  `toys` entry for the F ability present with its paired figures;
  `node engine/cores/rink/lab/pack_cells.mjs <the pair> --set ladder --seeds 1-100`: T4's rows met;
  `tests/bot_toys.gd`, `tests/bot_skin.gd`, `tests/bot_words.gd` and the one-pack gate PASS (the plate must read HAMMER,
  never a hockey word).
- **Red first.** On main `check-cartridge ... --toys` reports no toy (the cartridge has no `game.abilities`).
- **Size** M. **Depends on** WP-01-05; planner 05 is told the three sidecar numbers before the run.
- **Risk and rollback.** thirdjam's playtester presses a held hip check when an opposing carrier is within 1.2 m
  (`engine/cores/rink/native/thirdjam/AI/JamPlaytester.cpp:838-843`); whether the planning hand has it in its menu is not
  verified. If one hand shows no presses, its figure is the hand's, said so, and the other hand and the owner decide.
  Rollback: remove `game.abilities` and the three keys.
- **Context.** packs.

### WP-01-07: R4, a second wind (S, stretch)

- **Goal.** A visible comeback rule in data: a side that falls two goals behind is told so and given something, on the
  scoreboard, for both sides alike.
- **Why.** Pillar 3; checklist item 15 (R6: "a comeback in the rules"). No baseline: the first step measures one.
- **Files.** `engine/packs/robot_soccer/data/robot.soccer.cartridge.json` (`game.rules.hooks`,
  `CARTRIDGE.md:452-466`); README; ledger.
- **Approach.** First read from WP-01-02's raw matches the share of matches in which the lead changed hands and the
  share decided by one goal or in the golden goal; write both into the design page as the baseline. Then one hook:
  `when: on_goal`, the hook's `team: scoring` with `score.lead_at_least: 2`, and two actions that each name
  `team: conceding`: `announce` "SECOND WIND" and `apply_modifier` or `spawn_pickup` `speed` for 480 frames (the exact
  action is the one thirdjam's "Comeback Cut" uses: read it in
  `engine/cores/rink/native/content/Designer/cached-cuts.json`, `CARTRIDGE.md:231`). Kept when the lead-change share
  rises and no ladder row of T4 breaks.
- **Not.** No hidden help: the rule fires for either side and is said on screen (checklist item 14).
- **Acceptance.** The cartridge validates (`node engine/cores/rink/schema/validate.mjs <file>`); the lab table shows the
  two shares before and after at 100 seeds; the one-pack gate PASS.
- **Size** S. **Depends on** WP-01-06 landed or rejected. **Rollback.** Remove the hook. **Context.** packs.

### WP-01-08: Arsenal, the rivals light their own tricks (M)

- **Goal.** The owner's pick of 30 Nov applied to the house game: rival bots use the tricks they pick up and throw
  themselves in front of a shotgun shot. And the "newcomer under idle" question answered at 100 seeds.
- **Why.** F8, F1. Target T4's idle and novice rows, read for Arsenal.
- **Files.** New `engine/packs/arsenal_hockey/data/arsenal.rules.json` (the name must be the cartridge's:
  `engine/packs/hokej/scripts/main.gd:41` builds `<cut>.rules.json`); README; `pack.json` version. No script.
- **Approach.**
  1. Before: `check-cartridge engine/packs/arsenal_hockey/data/arsenal.cartridge.json --seeds 100 --defects --toys`
     and the lab ladder of WP-01-02. Write down, with both kinds of hand, where the idle hand and the novice stand at
     pro and all-star. This replaces the 6-seed cells of lane `REPORT.md:84-87`.
  2. The sidecar: `{"schema": "tl.rink.rules/1", "title": "...", "rules": {"bot_ability_share": 0.5,
     "bot_ability_skill": 0.5, "bot_ability_team": 1, "dive_share": 0.5}}` (the words of `CARTRIDGE.md:54-55`). Its
     presence opens the patched core; with these four keys and nothing else the rest is thirdjam.
  3. After: the same reads. Kept when the tricks still pay the human (the toy's paired difference stays two standard
     errors or more), thirdjam's novice still wins 85 % at rookie and the human's knockdowns at pro do not rise above
     K8's figure for thirdjam (5.6 a match for thirdjam's hand, `HOCKEY-BALANCE.md:36`). One retune of the share allowed.
- **Not.** No change to `arsenal.cartridge.json`: it is thirdjam's mode verbatim (README line 9-10). No scene cartridge
  under `data/scenes/` gets a sidecar (the trick tests stay as they are).
- **Acceptance.** `check-cartridge ... --rules engine/packs/arsenal_hockey/data/arsenal.rules.json --seeds 100 --defects --toys`:
  `"ok":true`; the 17 manifest tests and the one-pack gate PASS; the before and after tables in the evidence folder.
- **Red first.** `rules_applied()` is empty on main (no sidecar); after, the core reports the four switches
  (`engine/cores/rink/SNAPSHOT.md:168`).
- **Size** M. **Depends on** WP-01-02. Parallel with the robot packages (another pack).
- **Risk and rollback.** `tests/bot_contact.gd` and `tests/bot_first30.gd` hold counts measured with quiet bots; a
  threshold that moves is reported with both figures and decided by the Director, never loosened in the package.
  Rollback: delete the sidecar.
- **Context.** packs.

### WP-01-09: the Hokej variations kit (S)

- **Goal.** Playable folders for thirdjam's cut, the Third Life cut and each of thirdjam's modes, checked, with the rows
  that put them in one menu game for the owner. No tracked pack changes.
- **Why.** F6, F7. Target T6.
- **Files.** New `docs/plans/week-2026-12-01/tools/make_rink_variants.sh`; output under `.tl/owner-kit/week-1201/`
  (not tracked); new `docs/plans/week-2026-12-01/evidence/kit/rows.json` and `checks.txt`.
- **Approach.**
  1. For each cut (`hockey.regular`, `hockey.thirdlife` with its rules file, and the twelve
     `engine/cores/rink/native/content/Cartridges/modes/hockey.mode.*.cartridge.json` except `arsenal`, which is a house
     game): copy `engine/packs/hokej` (scripts, gen, assets, data, `pack.json`, `tests/bot_first_match.gd`,
     `tests/bot_skin.gd`) to `.tl/owner-kit/week-1201/hokej_<cut>/`; put the cartridge in `data/`; write `data/match.json`
     `{"difficulty": "rookie", "cartridge": "<file>"}`; set `pack.json` `id` `game.hokej_<cut>` (a hyphen in a mode's
     name becomes an underscore), `title`, and `tests` to
     the two carried tests; set `data/skin.json` `about` to the cut's own words (a mode: its `game.meta.pitch`,
     `CARTRIDGE.md:173-189`; the Third Life cut: "Thirdjam's match with eight rule changes." and "A breakaway ends with a
     press: glide it in and it stops on the line.").
  2. Check each folder: `bash engine/tools/tl.sh lint --pack=<dir>`; through `slot.sh 1`,
     `bash engine/tools/tl.sh bot --pack=<dir> --test=tests/bot_first_match.gd --seed=1`;
     `bash engine/tools/rink.sh check-cartridge <cartridge> [--rules <file>]`. A cut that fails a check, or that the
     check calls unwinnable at rookie, is left out and named with its reason. Nothing is loosened to let a mode in.
  3. Write `rows.json` in the user list's format (`tl.dungeons.user/1`, `engine/kernel/dungeon/dungeons.gd:22`):
     one row `{"pack": "<absolute folder>", "title": "Hokej variations", "look": "crisp"}` for thirdjam's cut and one row
     a variation with the same title and `"variant": "<name>"` (at most 40 characters), sorted by name (R-0069). Check
     the rows against the reader's own rules (`engine/kernel/dungeon/dungeons.gd:193-216`: an absolute folder, a title of
     at most 80 characters, a non-empty variant), then read the list once through the game's `Dungeons.read_menu` with
     `TL_USER_DUNGEONS=<file>` (`dungeons.gd:21`), as the Director read the owner's list on 30 Nov
     (`docs/shifts/2026-11-29-night/VERDICT.md:41-42`): 0 errors, one game, N variants.
- **Not.** Do not write to `%APPDATA%/ThirdLife/dungeons.user.json`: merging the rows into the owner's list is the
  Director's act at the handoff. Do not edit `engine/boot/dungeons.json`, `engine/packs/hokej` or the template. Do not
  reword thirdjam's cartridges.
- **Acceptance.** `bash docs/plans/week-2026-12-01/tools/make_rink_variants.sh .tl/owner-kit/week-1201` ends with one
  line a cut, `PASS` or `LEFT OUT: <why>`, and `PASS  kit: N variations, rows.json valid` with N of at least 2
  (thirdjam's cut and the Third Life cut).
- **Red first.** Not applicable.
- **Size** S. **Depends on** nothing; parallel with everything.
- **Risk and rollback.** A timer mode longer than the carried test's frame cap fails `bot_first_match`: such a cut is
  checked by smoke and `check-cartridge` only and marked so. Rollback: delete `.tl/owner-kit`.
- **Context.** docs.

### WP-01-10: half-court, the first match (M)

- **Goal.** A fresh start is ROOKIE; the screen says how to change the level; a win offers the next level; a tie at the
  horn says what happens; a match can be restarted.
- **Why.** F3, F10. Target T5.
- **Files.** `engine/packs/half_court/data/tuning.json` (`"level": 0`, new `"drill_level": 1`);
  `engine/packs/half_court/scripts/sim.gd` (`set_drill`, line 73: the drill pins `level` to `drill_level`; a `sudden`
  flag of its own instead of `flight["sudden"]`, lines 545-550); `engine/packs/half_court/scripts/main.gd` (keys);
  `engine/packs/half_court/scripts/view.gd` (`legend()`, the level label, a banner); new
  `engine/packs/half_court/tests/bot_first_level.gd`; `pack.json` (the test, `version` 0.2.0 to 0.2.1); README.
- **Decisions already made.**
  - Default level 0. Drills stage their rivals at PRO whatever the match level (`drill_level`), so the three drill
    tests (`bot_gym_moves`, `bot_ball_scenes`, `bot_contact_timelines`) keep their rows; the match tests already choose
    their own level (`tests/support/pilot.gd:51`, `tests/bot_match_auto.gd:16`, `tests/bot_match_rules.gd:98`).
  - Keys 1 2 3 work while the score is 0:0 and `sim.clock < 600`, and after the end. While they work the level label
    reads `ROOKIE   FIRST TO 11   1 2 3: LEVEL`.
  - After a win below ALL-STAR: `ENTER: NEXT LEVEL (PRO)   R: PLAY AGAIN   1 2 3: LEVEL`; a new action `next` on Enter.
    After a loss: `R: PLAY AGAIN   1 2 3: LEVEL`.
  - R held 45 frames during play restarts the match; a tap does nothing (an accident must not wipe a match).
  - At 4:00 on a tie a banner for 120 frames: `NEXT BASKET WINS`.
- **Not.** Do not change any odds, the levels table, the brain or the pilot. F10's shot values and the ALL-STAR aim of
  1.05 are for a hand to judge first (register in WP-01-12). Do not re-add the Create game's on-fire or sky dunk:
  nothing is added before a person passes the plain game (METHOD section 10).
- **Acceptance.**
  `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 wk01 -- bash engine/tools/tl.sh bot --pack=engine/packs/half_court --test=tests/bot_first_level.gd --seed=1`:
  `"id":"bot.ok","ok":true`. The test holds: with no key the level is 0 and the label names ROOKIE and `1 2 3`; `level_2`
  at frame 300 starts PRO; `level_2` at frame 700 with the score 0:0 changes nothing; after a staged crew win (a key-less
  test action, declared as the drills are, that ends the match for the crew) `next` starts PRO; a held `rematch` of
  45 frames in play restarts.
  The one-pack gate PASS (lint, smoke, the 7 manifest bots, invariants).
  `bash docs/plans/week-2026-12-01/tools/ladder_main.sh half_court 20 rookie_newcomer,rookie_idle 2`: newcomer at least
  10 of 20, idle at most 5 of 20.
- **Red first.** `tests/bot_first_level.gd` fails on main at its first check (level 1).
- **Size** M. **Depends on** WP-01-01. Parallel with the robot and kart packages.
- **Risk and rollback.** A drill test that moves although `drill_level` pins it means the drill reads something else of
  the level: report it, do not re-baseline. `view.gd` is also planner 04's and 10's ground (section 6). Rollback: revert
  the commit; the data key alone restores PRO.
- **Context.** packs.

### WP-01-11: bumper-kart football, the first match (M)

- **Goal.** The game a person starts is the one the lane measured: rookie first, the level on keys, a win offers the
  next, a match can be restarted.
- **Why.** F3, F11. Target T5.
- **Files.** `engine/packs/bumper_kart_football/data/match.json` (`"level": "rookie"`);
  `engine/packs/bumper_kart_football/scripts/main.gd` (declare `level_1..3` on KEY_1..3 and `next` on Enter beside the
  hooks at lines 58-65; `_pack_tick` lines 254-292; `_screen` lines 485-517); new
  `engine/packs/bumper_kart_football/tests/bot_first_level.gd`; the manifest tests that were measured at pro and choose
  no level; `pack.json`; README.
- **Decisions already made.**
  - Keys 1 2 3 during the countdown of a match's first kickoff (nothing has happened yet, so `set_level` at line 171 is
    enough, no restart) and on the final card. While they work the level label reads `BOTS ROOKIE   1 2 3: LEVEL`.
  - The final card adds `ENTER  next level` after a red win below allstar, and `1 2 3  level`.
  - R held 45 frames while live restarts the match.
  - A test that held figures at pro and chose no level taps `t_level_pro` on frame 0, so its rows stay: find them by
    running each manifest test before and after (`bot_smoke_match`, `bot_camera`, `bot_round_film`, `bot_contact` are the
    candidates; `bot_first_match` and `bot_bots` choose their own).
- **Not.** No change to `data/tuning.json`, `data/bots.json`, the brain, the match length or the camera. The idle
  result and the flip are read at 20 seeds by WP-01-01 and handed on, not tuned here.
- **Acceptance.** `tests/bot_first_level.gd` (through `slot.sh 1`): `"id":"bot.ok","ok":true`; it holds: level rookie
  with no key, the label names the keys during the first countdown, `level_2` there gives pro with `match_index`
  unchanged, `level_3` while live changes nothing, a held `restart` of 45 frames while live raises `match_index`.
  The one-pack gate PASS (lint, smoke, the 9 manifest bots, invariants).
  `bash docs/plans/week-2026-12-01/tools/ladder_main.sh bumper_kart_football 20 rookie_newcomer,rookie_idle 2`: newcomer
  at least 10 of 20; the idle figure reported with its interval (no bar this week: it is planner 05's lever).
- **Red first.** The new test fails on main (level pro).
- **Size** M. **Depends on** WP-01-01. **Rollback.** Revert; `match.json` alone restores pro. **Context.** packs.

### WP-01-12: playtest cards, the packs README, the design debt register (S)

- **Goal.** What the owner holds in his hand on day 7, and what the next planner reads instead of ten lane proofs.
- **Why.** F1, F6, F13; METHOD section 12 ("the playtest card").
- **Files.** New `docs/design/PLAYTEST-CARDS.md`; `engine/packs/README.md`; new `docs/design/HOUSE-GAMES-DEBT.md`.
- **Content.**
  - A card a game, one screen each. **Hokej, two cuts:** play thirdjam's cut, then the Third Life cut, at the same
    level; the eight first-minute lines of `docs/design/HOCKEY-BALANCE.md:258-265` word for word; K8's three questions
    word for word (`:245-250`); then "stop or play again". **Robot soccer:** the FANTASY, 30 SECONDS and KILL IF lines,
    each kept rule in one line a player feels, the three questions of METHOD section 12. **Half-court, kart:** start at
    rookie, the still-open asks of `docs/shifts/2026-11-29-night/VERDICT.md` for that game. Each card ends with the [H]
    items no machine judged (2, 4, 13, 21, 26, 28, 30) and the build's sha.
  - `engine/packs/README.md`: all ten, one row each: reference game, core or own simulation, the level a fresh start
    plays, how to read its ladder, and its newest word from a person with the date, or "unplayed".
  - The register: per game the debt of F10, F11 and F12 as rows (what, anchor, the first experiment, whose area), plus:
    half-court's shot table and ALL-STAR aim; biplane's free guns and missing reversal; kart's flip; shield wall's
    level order; the duel's wind-ups (port shield wall's table when the owner reopens it); robot soccer's feint and
    spin (cut candidates, as the deke is in hockey, `HOCKEY-BALANCE.md:461-463`).
- **Not.** No verdict words ("fun", "done", "fixed") about an unplayed build (METHOD section 1: "Say who played").
- **Acceptance.** The three files exist; `git grep -n "unplayed" -- engine/packs/README.md` prints a line for every game
  without a hand; `node devx/bin/tl.mjs check --tier fast` PASS.
- **Size** S. **Depends on** the final figures of day 6. **Context.** docs; `engine/packs/README.md` is the packs
  context's own page.

### WP-01-13: Timber Run, a time to beat (S, stretch)

- **Goal.** The finish board names a medal and the time of the next one, so the one game whose look the owner praised
  has a score to beat that does not need a saved file.
- **Why.** Checklist items 23 and 29; the owner's P1 ("more sophisticated challenges", `docs/shifts/STATE.md:144`) is
  bigger and stays in the backlog.
- **Files.** New `engine/packs/parkour/data/medals.json`; `engine/packs/parkour/scripts/main.gd` (the finish readout
  near lines 341-349); one test; README; `pack.json` version.
- **Decisions already made.** Full-run thresholds in frames: gold 1,140, silver 1,500, bronze 2,700: house estimates set
  between the README's hand means (perfect 986, sharp 1,079, regular 1,260, newcomer 2,604;
  `engine/packs/parkour/README.md:33`, `:71-78`). The board shows `SILVER   gold: 19.00`. No stage medals, no new HUD
  widget (the HUD workshop's files stay as they are).
- **Acceptance.** `tests/bot_course.gd` (the perfect run) reports gold in its state; the new test holds silver for a
  run of 1,300 frames; the one-pack gate PASS.
- **Size** S. **Depends on** nothing. **Rollback.** Remove the file and the readout row. **Context.** packs.

## 5. Day-by-day schedule

Three builders at most run Godot at once (the governor); lab work and paper do not count against that.

| Day | Packages | Parallel or serial | End-of-day check |
|---|---|---|---|
| 1 | WP-01-01, WP-01-02, WP-01-03 | parallel, three worktrees | the ladder tool runs a 2-seed cell; the lab reproduces K8's idle figure; baselines started; fast tier PASS |
| 2 | WP-01-04; WP-01-10; WP-01-11 | parallel (three packs); WP-01-04 only after WP-01-02's step 4 says F4 reproduced | R1 kept or rejected with its table; both new first-level tests red on main and green in their trees |
| 3 | WP-01-05; WP-01-09; WP-01-12 (frame) | WP-01-05 serial after 04; the others parallel | R2's verdict; the kit prints its PASS line; half-court and kart read at 20 seeds |
| **cut line** | **what ships if only three days happen: the two instruments and their baselines, R1 and R2 in Robot soccer, the first-match fixes of half-court and kart, the Hokej variations kit, the card frames** | | one-pack gates of `robot_soccer`, `half_court`, `bumper_kart_football` PASS |
| 4 | WP-01-06; WP-01-08 | parallel (two packs) | the hammer's first read; Arsenal's before table at 100 seeds |
| 5 | WP-01-06 tuning round or WP-01-07; WP-01-08 after; WP-01-13 | WP-01-07 serial after 06 | R3's verdict; Arsenal's verdict |
| 6 | Re-read at the final state: Robot soccer ladder and matrix at 200 seeds, `rookie_newcomer` at 20 seeds through Godot, the first-level cells of half-court and kart; WP-01-12 with the final figures | serial on the merged candidate | every figure on the cards names its hand, seeds and sha |
| 7 | Integration | serial | below |

Day 7, in this order:
1. Merge order: WP-01-02, 01, 10, 11, 04, 05, 06, 07, 08, 13, 03, 12, 09's tool. Before each merge compute the overlap
   (`git diff --name-only main...<branch>` against `git status --short`, `docs/OWNERSHIP.md` "Landing").
2. `node devx/bin/tl.mjs check --tier full` on the merged tree through `slot.sh 3`, on a quiet machine. Expected: every
   step PASS with found equal to completed; the known red is the old hockey's `many_budget` (inherited, F12): report it
   with the pre-week figure beside it, do not call it a pass. `bash engine/tools/selftest.sh rink` green.
3. The Director's acts, not a builder's: merge `rows.json` into the owner's list; export and `export.sh check`.
4. The written handoff, `docs/plans/week-2026-12-01/01-HANDOFF.md`: per package kept, rejected or not run, with figures;
   the cards; what no person has played (everything); the next three experiments from the register.

## 6. Cross-area dependencies and collisions

- **05 bot-ai.** WP-01-06 and 08 set three sidecar numbers that are bot behavior (`bot_ability_share`, `_skill`,
  `_team`, `dive_share`); 05 is told the values before the run and owns any level row that T4 forces. Open bot questions
  this plan measures and does not fix: kart's idle result, half-court's mates and ALL-STAR rebounds, biplane's ACE that
  never takes the bait, the duel pilot's double reaction. This plan edits no `brain.gd`, no `tests/support/*.gd`.
- **04 feel-audio, 03 animation-rigs, 02 graphics.** The hammer needs a drawn hammer, a swing and an impact
  (`match_view.gd`'s `boost_look` is where held equipment is drawn). Kart's team colors and pads, the camera rule for a
  body between the lens and the player (shield wall, kart, robot soccer corners) are theirs. Order: their work lands
  after WP-01-06's verdict, not before.
- **10 designer-ux.** Likely to touch the same lines: `engine/packs/half_court/scripts/view.gd` `legend()`,
  `engine/packs/bumper_kart_football/scripts/main.gd` `_screen()`, `engine/packs/hokej/scripts/hud/front.gd`. This plan
  lands its first-match packages on days 2 and 3; later work rebases on them. A menu that sets a pack's declared choices
  (level, cut, team size) would replace both in-game key hacks and the kit: theirs and the kernel's.
- **08 world-sandbox, and the kernel.** F9: `engine/kernel/world/build/trophies.gd` and `unlocks.json` are the Home's.
  This plan changes neither. It asks: read a win from a pack that keeps its own score (decision 6), add unlock rules for
  the rink games, retire `hockey_win`.
- **09 foreman-pipeline.** `foreman/src/test/e3g_growth.test.ts:75` caps the rink base at 5,700 lines: no package here
  grows the base. `engine/cards/team_possession.json` shows the old hockey and names speed as difficulty: a card
  matter (Director). The design page of WP-01-03 is the raw material of a card for a rink cartridge game.
- **06 code-quality, devx.** `tl ladder` should find cells by file name (then `ladder_main.sh` goes away).
  `engine/packs/half_court/scripts/sim.gd:548-550` keeps a rule flag in the ball's flight dictionary (fixed inside
  WP-01-10). Shield wall and the duel hold two `TLRules` nodes; `trophies.gd:53-59` takes the first it finds.
- **07 performance.** The old hockey's `many_budget` red; each kept pack change moves `world` hashes on both sides of
  the comparison, as intended.
- **Shared files, exact:** `engine/packs/robot_soccer/data/*.json` and `scripts/main.gd` (04 to 07, serial inside this
  area); `engine/cores/rink/lab/` (WP-01-02 only adds a file); `engine/packs/README.md` (WP-01-12, last).

## 7. Owner decisions needed

1. **The two games of the week are Hokej and Robot soccer; the other four night games get first-match fixes only.**
   Recommendation: yes. They share the one feel a hand has accepted, and "robot soccer is the test: the second cartridge
   on hockey's core" (`docs/design/DIRECTIONS.md:54-55`). Without an answer: the plan runs as written.
2. **Which level is lit the first time a person opens Hokej and Arsenal?** Today PRO. Recommendation: ROOKIE, as Robot
   soccer does. Without an answer: both stay; the kit's variations open at rookie.
3. **Play the two cuts of Hokej and answer K8's three questions** (`docs/design/HOCKEY-BALANCE.md:245-250`): massacre or
   event; should a breakaway end with a press; is pro the level you judged. Then: which cut does the Hokej row play?
   Recommendation: the Third Life cut, if you would play it again. Without an answer: the row stays thirdjam's.
4. **Modes in the shipped menu.** Your rulings ask for them (R-0036, R-0069); the shipped list has no `variant` and no
   way to hand a cut to a pack (`contracts/README.md`, `tl.dungeons/1`). Recommendation: the Director adds both to the
   contract after you have tried the kit. Without an answer: the variations live in your own list only.
5. **The pass in hockey.** Three cures on the mates' side were measured and rejected. The one proven answer of the genre
   is that control follows your completed pass (NHL 94; our own worked case writes it into the first 30 seconds,
   `docs/design/CASES.md:88-89`). It moves the camera to another skater, a tension with R-0038 ("the camera stays bound to
   the human"). Recommendation: allow one spike on the Third Life cut next week, judged by your hand against the fixed
   skater. Without an answer: no work on the pass.
6. **Wins that count.** Recommendation: accept the M3 lane's proposal, a `pack.json` key `dungeon.results`
   (`engine/kernel/world/build/PATCHES-M3.md:25-29`), so the Home counts a win in a game that keeps its own score; add
   unlock rules for Hokej and Robot soccer; retire `hockey_win`. Without an answer: plays count, wins do not.
7. **Take the old three-against-three hockey out of the Dungeons menu** (`engine/boot/dungeons.json:11`). Recommendation:
   yes; you called it unplayable twice, two better hockeys are listed above it, and it is the gate's standing red.
   Without an answer: it stays.
8. **The hammer is the core's hip check under a new name.** No new move in C++, no flight of 4 to 5 m as the Create
   versions had. Recommendation: accept that for this week and judge it by hand. Without an answer: it is built as an
   experiment and shipped only if its targets keep it.
9. No decision asked: the duel stays parked under your ruling of 22 Nov.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was run.** No Godot, no lab, no ladder. Every figure above is quoted from the repo with its hand and seeds.
  F4's walk-in is the lane's reading of an 8-seed ablation; WP-01-02 must reproduce it before WP-01-04 is allowed to run.
- **The lab on a foreign cartridge.** Whether K8's planning hand is valid on Robot soccer's cartridge
  (`clone_mismatch`) and whether it has the hammer in its menu are unknown; both have a named fallback in their
  package. thirdjam's scripted playtester has a rule for a held hip check (read), not yet seen pressing one here.
- **The lab executables are not tracked** and the copy in the main checkout may be older than patch 0005.
- **Machine time.** The Godot cells of T5 are hours under the governor. If they starve, the acceptance cells are cut to
  12 seeds and the report says so with the wider interval; a cell is never dropped in silence.
- **The base's line budget** (7 lines of room) forbids any change to the shared rink scripts this week. That is why
  Hokej gets no ladder, no mode row and no end-card change, and why the kit is generated folders.
- **A rule change can only be passed by a hand.** The week can end with every target met and both games still not fun.
  The cards exist so that one sitting answers it; a bot figure out of band is a place to look, nothing more.
- **Not read:** the rink core's C++ beyond the hip check's lines;
  `engine/packs/bumper_kart_football/scripts/sim/law.gd` and every `brain.gd` (the biplane's `pilot.gd` was read);
  shield wall's and the duel's fighter and contact code (data and `main.gd` only); the old `hockey` pack;
  `engine/packs/parkour/scripts/main.gd` beyond a search (WP-01-13's line numbers are from that search); the six lane
  PROOF files (the REPORTs were read in full); thirdjam's `MODES.md`; `docs/generated/REPORTS.md`, `engine/JOURNAL.md`,
  `foreman/JOURNAL.md`; lines 300 to 440 of `docs/shifts/STATE.md`.
- **Not verified:** what the owner thought of the six games on 30 Nov. The repository records two picks and one landing
  "on the owner's word" (commits 834800d0, b5855495) and no verdict on any game.
