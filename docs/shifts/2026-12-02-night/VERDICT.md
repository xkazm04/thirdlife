# Verdict: night of 2 Dec 2026 (the week plans, first chapters)

**Main:** `3fbec62f` (the exe in `dist/ThirdLife` is this build: `export.sh check` PASS, 10 dungeons hash as in the editor); nothing pushed (`main` is about 145 commits ahead of `origin`).
**Lanes:** six Opus lanes from `docs/plans/week-2026-12-01/` (gate, ladder, foreman, robot, home; polish from 03:00).
36 lane merges, about 42 work packages. Every merge was followed by the fast tier on `main` (green every time).

## The gate on the merged tree (quiet machine, 04:33-05:48)

`node devx/bin/tl.mjs check --tier full` (kernel shards 2 at a time, through the governor):

| Step | Result |
|---|---|
| arch | PASS 15/15 (+3 rules tonight) |
| devx.test | PASS 337/337 |
| foreman.test | PASS 600/600 (595 pass, 5 skipped) |
| kernel.selftest | PASS 931/931 in 4 shards (it could not finish inside the gate since 20 Nov) |
| kit, seeds, item, ui | PASS 122, 39, 91, 234 |
| world | PASS 15/15 (a game in the world hashes as it does alone) |
| perf | PASS 2/2 (quiet: use 15 %) |
| packs | FAIL 260/261: hockey `invariants.many_budget` 1.100 ms (first run 1.129) against 1.0, on a quiet machine |

**The one red is inherited.** A/B on the same quiet machine, same command (`tl.sh invariants --pack=engine/packs/hockey`):
the pre-shift tree `5ccd2118` reads p50 **1.050 ms**, `main` reads **1.069 ms**. Both are over budget; the gap is run
noise. This is the old three-on-three hockey, your open question 3 (plan 07, decision 3; plan 06, decision 3).

## Lanes

### gate (plan 06): the full gate reaches a verdict. Landed.
WP-06-01 (sharded kernel suite, committed case list of every case), 06-04 (clock-only means only clock checks failed),
06-05 (the gate runs the shards and rereads clock cases alone), 06-06 (packs counts 261 verb runs; `tl pack check
<game>`), 06-08 (the fence catches `.randomize()` and unseeded generators; block 804's lab runs capped at 2 workers),
06-11 (two static rules: determinism sources, test cases never loaded by production code).
- Its sharded suite caught a red that another lane had put on `main` (block 870, from WP-05-01); fixed in 30 minutes.
- New law for every lane: a new selftest block adds its rows with `selftest.sh --blocks=<file> --write-manifest`.

### foreman (plan 09): numbers and verdicts you can trust. Landed, 12 packages.
09-01 ledger truthful (47 min where it said 546), 09-06 a stale build refuses to start a job, 09-03 the builder cannot
edit the tests that judge it, 09-05 fake engine held to the live verbs, 09-09 a dead Foreman's lock is recognized,
09-04 prompt sections checked, house standings as data (`foreman/data/houses.json`), 09-02 `foreman.ts` 2005 -> 1272
lines and `cli.ts` 851 -> 403 by moves only (same event logs), 09-07 a Foreman error pauses the job with its reason,
09-08 a busy machine is never a builder's failure, 09-10 spend cap (off by default), 09-11 the critic's gate is a data
file, 09-13 the HUD screen read at each promotion.
- All proven on the fake adapter and runner: no real job, no paid call tonight. The paid proof jobs (day 6) remain.
- Main's Foreman is rebuilt and stamped (probe says `fresh`).

### ladder (plan 05): one honest ladder on every pack. Landed, 11 rounds.
05-01/02 (`tl ladder` with Wilson intervals, ladder files), 05-03 (`TLHand.tap_at` / `release_at`, KERNEL_API 1.32),
06-03 half (a test nothing runs is an error; `tl ladder --list` finds 183 cells), 05-14 (`tl new ladder`, packs README),
05-04 a/b/c (half-court, shield wall, kart, biplane pilots on the timed press; perfect cells unchanged frame for frame),
05-06 (the bot sheet for the kart and half-court).
- Half-court findings (reported, not judged): rivals stand still 151 to 408 frames (target 120); at pro and all-star a
  steal starts 3-4 frames after a rival is in range (target 20 to read it); no rival ever fakes or dunks; all-star shoots
  at 1.05 times its odds. Fixes are WP-05-07/08.
- Watch: 5 runs stopped on the per-tick watchdog (3 half-court, 2 shield wall); all reran clean, one before any change.

### robot (plan 01): robot soccer, the game of the week. Landed.
WP-01-03 design page (`docs/design/ROBOT-SOCCER.md`), 01-02 the lab reads the cartridge (100 seeds a cell; it matches
the game hash for hash, 600 of 600), then three rule experiments, each kept or rejected by a paired read through two hands:
| Rule | Verdict | Why |
|---|---|---|
| R1 a goal needs a kick | **kept** | walked-in goals 108/72/47 -> 0 per 100 matches; the kick is now worth 80 points (planning hand) and 64 (thirdjam's) |
| R2 take the ball only with a key | rejected | a take by body alone barely happens; the only clear effect is a cost to weak hands |
| R3 the hammer | rejected | your knockdowns more than double (4.36 -> 9.70 a match at pro); its holder gains nothing measurable |
- WP-01-12: the playtest card (`docs/design/PLAYTEST-CARDS.md`) and the debt register (`docs/design/HOUSE-GAMES-DEBT.md`).

### home (plan 08): a Home you can come back to. Landed; the lane went silent at 01:21.
08-01 the command bar works on every visit (one settings file), 08-02 the results card says no win count for games
that cannot record one, 08-08 the roadmap is true (M1-M6 built), 08-04 you arrive where you left, on your feet, 08-05
stamps you can trust (one size cap at every door), 08-09 each house game unlocks a trophy stamp (landed by the Director
after two unanswered status asks; its tree was green: 783 6/6, `home.` 247/0).
- Findings: a big build cannot travel as a share code (a solid 32x32x32 stamp is 90,064 characters, over 65,536); a
  placement check costs 24.9 ms in a Home of 50,000 blocks (plan 07); a scripted walk left the player standing on the
  road's fence rail (walker). The lane woke after the verdict and landed a corrected stamp sheet (`lanes/home/wp0809-sheet.jpg`): by eye, "Goal and boards" is small and "Kart ramp" reads as a slab; judge both before they ship. `tools/stamp_tool.gd` is at 599 of 600 lines.

### polish (from 03:00): robot soccer says only true things, and the UX instruments. Landed.
WP-04-08 (a reworded commentary line is shown, not spoken in the hockey voice; robot soccer has no skate sound), 10-02
(room under Create's size budget), 10-01 (`ui.census` and its baseline: 131 of 140 buttons reachable by focus, 3 of 19
screens without a default focus, all in Create), 10-03 (the hockey family's cards: no gamepad labels, no dead rows, HOME
starts on a click and opens at ROOKIE), 10-06 (Create's waits say what is happening).

## For your eye and hand (play the exe: `dist/PLAY-LATEST.cmd`, built after this verdict)

1. **Robot soccer** with the card in `docs/design/PLAYTEST-CARDS.md`. Two asks: does the "KICK IT IN" hint (held 90
   frames, at most 3 a match) teach or nag; keep or cut the tackle. Listen: no hockey voice on reworded lines, no skates.
2. **Hokej's HOME screen**: opens at ROOKIE, a click starts the match, the pause card has three rows.
3. **Create**: start a design and read the designing and building screens.
4. **The Home**: leave and come back; you should stand where you left.

## Asks (answer in chat)

1. **The knockdown bar** for robot soccer (3 a match at pro). The game misses it at 4.4 before any change; any contact
   change (a rarer hammer) waits on it.
2. **Hockey's budget** (question 3): raise the old hockey's 1.0 ms, take it off the gate, or fix it (1.05-1.13 ms now).
3. **`foreman/data/houses.json`**: are the standings of the house games in your words?
4. **The critic's gate** (plan 09 decision 3): now a one-line edit, e.g. `"notes_only": ["slop"]`.
5. **Contracts (yours)**: `contracts/PACK.md` (the ladder-cell sentence; the new fence line), `contracts/JOB.md` (build
   stamp, `foreman error:` and `spend:` pauses), `contracts/BUILD.md` (the Home's side files), a home for `tl.ladder/1`.
6. **WP-09-13 costs** one small model call and up to 3 HUD stills per promotion in real Create jobs. Keep, or switch off.

## Route and cost
Six Opus lanes, about 42 packages. Machine: CPU over 75 % for 30 s seven times, all before 03:00 and each traced to one
cause (lab runs that start more processes than their slot claim; block 804's balance at 6 workers): capped each time.
No paid model call, no real Foreman job, nothing pushed.

## Next shift
WP-06-07 (the hash ledger, two 35-minute recordings), WP-05-05 (ladder baselines, needs a quiet machine), WP-09-12
(a job starts from a house game), WP-10-04 then 10-05 (the pause card's keys and levels for every game), the plans'
graphics (02), animation (03) and the rest of feel and audio (04), none started tonight.
