# Verdict: night of 5 Dec 2026 (the chapters a person sees and hears)

Page: https://claude.ai/artifact/HTUpfyEoBfhBRjVV5ZG7zc

**Main:** code at `ac77248c` plus this report's commit, pushed at about 09:40 (`origin/main` = `main`), **100 minutes after the 08:00 you set**: the Director was stopped until 07:00 and the full tier found a red that had to be fixed and re-run first. The exe in `dist/ThirdLife` is exported from main's head after the last commit (`export.sh check`; the result is on the page and in the final message).
**The night stopped early.** Five Opus lanes ran from 22:14; at about 01:05 every lane was stopped by the Opus weekly
usage limit (it reset at 07:00). Seven landings were on main by then; four packages were unfinished and are held on
branches. The Director (Fable) was stopped by the same limit until 07:00 and wrote no standup between 01:04 and 07:01.
For the first three hours the machine sat at 75-100 % CPU from outside the lanes (Path of Exile, the gtai project), so
every Godot run waited at the governor, up to 40 minutes.

## The gate on main (07:01-09:24, a quiet machine: CPU 17 %, no other Godot)

| Step | Result |
|---|---|
| arch | PASS 15/15 |
| assets | PASS 4/4 |
| cards | PASS 3/3 |
| devx.test | PASS 347/347 |
| foreman.typecheck | PASS |
| foreman.test | PASS 600/600 (595 pass, 5 skipped) |
| kernel.selftest | **FAIL at 08:31: 13 of 963.** Fixed (`ac77248c`), re-run whole through the gate: **PASS 963/963** at 09:24 |
| kit.selftest | PASS 122/122 |
| lineage | PASS 4/4 |
| packs | PASS 261/261, hashes 261 of 261 as recorded (10 ledgers) |
| perf | PASS 2/2 (machine quiet: use 20 %) |
| seeds | PASS 39/39 |
| item.selftest | PASS 91/91 |
| ui.selftest | PASS 234/234 |
| world | PASS 16/16, world = alone |

**The red was the night's own.** 12 of the 13 were the look audit's cases (block 880, landed with WP-02-01): the gate runs
the suite with `TL_QUIET=1`, which hid the line the block reads, so they failed in every full tier while passing alone
(lane 13/0, Director 13/0). Two lines fixed it (`env -u TL_QUIET`); 13/0 under the quiet flag, then the whole step green.
The 13th, `diverge.frame_zero`, is not the night's (its files are untouched): it passed 4 of 4 alone and in the re-run,
so it is a flake seen once under the full tier's own load. The other steps were not re-run after the two-line fix
(it touches only `engine/tools/lookaudit.sh` and block 880). **No full tier ran during the night**, against the plan's
"first merged tree gets the full tier": the loaded machine held it back, and this is why the red surfaced at 08:31.

Earlier, under load, the Director re-ran the parts each landing touched in a separate tree at main: the sound bank's
block 10/0, the controls and levels blocks, the look audit 13/0, the hockey pack check 59/59, world = alone 16/16, and
the whole packs step 261/261 with **261 of 261 state hashes equal to the new ledger** (01:37, main `8124a334`). So no
landing of the night moved a state hash.

## Lanes

### easy (plans 10 and 01): a person can start every game at an easy level. Two landed, one held.
- **Landed WP-10-04** (`83f91c60`, kernel API 1.33): Esc opens one card in every dungeon with Resume, Restart, the
  level and the game's keys. A person's first play starts at the stored pick, otherwise the easiest level.
- **Landed WP-10-05** (`a92c8e15`): seven dungeons declare their controls; kart, half-court, shield wall and biplane
  offer their levels. Kart, half-court and biplane now open a newcomer at ROOKIE, shield wall at its first level.
- **Held WP-01-10** (branch `n1205-easy`, `a0bbe724`): half-court's first match (a level 0 drill). Its own bot is
  green and the fast tier passed, but the pack check never ran and its match hashes move. Not landed.
- Not started: WP-01-11 (the kart's first match).
- Evidence: `dungeon.` 12/0, `hokej.pause` 2/0, `menu.` 8/0, `ui.census` 5/0, `dungeon.controls` and
  `dungeon.levels_take` PASS (Director's runs); stills `lanes/easy/wp10-05-pause-kart.jpg`, `-shield-wall.jpg`.
- Known: each game's own key line still shows under the card (WP-10-11 removes it). The dim behind the card is weak
  on bright scenes (older than tonight).

### sound (plan 04): a real sound behind every TLAudio call. Two landed, one held.
- **Landed WP-04-01** (`bc2fe503`, API 1.34): `TLFeel`, a ledger row for every feedback call, headless too.
- **Landed WP-04-03 + 04** (`17692ac2`, API 1.37): the sound bank. Every existing `TLAudio` call in every pack plays
  a bank sound instead of a test tone: 54 cues, 49 files (1.09 MB, thirdjam's renders and kernel synthesis), takes
  picked by hash, a limiter at -1 dBFS. The sound board is a game of its own in the Dungeons menu.
- **Held WP-04-02** (branch `n1205-sound`, `e13c3845`): the ear instrument is two scripts, nothing recorded yet.
- Not started: WP-04-05 (shield wall), WP-04-06 (half-court).
- Evidence: block 722 10/0 and world 16/16 (Director), 24 of 24 state hashes equal (lane), 261 of 261 against the
  ledger (Director).
- **Nobody has heard any of the 54 cues.** Every row says `"heard": false`. This lane is not accepted until you
  listen.

### look (plan 02): the house look. One landed, one held.
- **Landed WP-02-01 + 02** (`22df648d`): the look audit (what each game's picture is made of) and the BEFORE sheet
  of all house games (`lanes/look/stills/house-before-sheet.jpg`). Findings by figure: the kart has 15 sky walls and
  15 far colors outside the palette; robot soccer uses no kit part and has no crowd; half-court is dark (0.60 of
  the board's brightness); biplane is under-saturated.
- **Held WP-02-03** (branch `n1205-look`, `c79aba00`): `TLStyleMood` (noon, dusk, night, cleared). Its block passed
  5/5 and the dusk and night stills read well, but world, packs and the kit step were still running. Not landed.
- Not started: palette (02-04), the venue kit (02-05), robot soccer's stadium (02-07), the kart's sky (02-06).
  **So no game looks different this morning.**

### gate (plan 06): every bot's hash is compared. One landed.
- **Landed WP-06-07** (`8124a334`): `devx/hashes/<pack>.json`, 261 rows over ten games, each recorded twice with no
  unstable row. `tl pack check` and the packs step fail on a moved hash until `tl hashes accept --pack <name> --why
  "<reason>"`. Shown red on a seeded wrong row, green on the true ledger.
- Not started: WP-06-14, 06-02, 06-13.

### hockey (your "Fix it, time-boxed"): landed, with a caveat.
- **Landed** (`ca0da1db`, API 1.35) inside the 2-hour box. `TLBiped.pose_rig`: a headless run with no bot does not
  pose the skater rigs. The budget check reads 0.78-0.97 ms in 7 of 8 alternating runs (main 1.06-1.36 ms in the same
  windows; the miss, 1.089, ran at 80 % CPU). All 59 units hash as before.
- **The caveat: the game in a window costs what it did.** The gate's check measures a headless idle run, and that is
  what got cheaper. Plan 07 allows this and half-court does the same. The real cost from its profile: posing the rigs
  about 300 of 1400 µs a frame, the hockey AI about 220.

### rivals (plan 05): half-court rivals you can read. Held.
- **Held WP-05-07** (branch `n1205-rivals`, `3670b2ad`), stopped mid-round. Read on 3 seeds, busy machine: a steal's
  tell goes from 3-4 frames to 24-57 (bound 20); rookies bite a fake 78-100 % of the time, pros 20-32 %, all-stars
  0-11 %; a cut brings idle guards from about 400 frames to 63-98. One idea rejected on its figures. No pack check,
  no ladder read. A 20 s clip and a sheet are on the branch.

## For your eye, hand and ear (`dist/PLAY-LATEST.cmd`)

1. **Dungeons, bumper-kart football, press Esc.** The card should list the keys and say `Level: ROOKIE`. Left and
   Right change the level, Enter restarts at it. Same in half-court, shield wall, biplane.
2. **Dungeons, Sound board (last row).** A-Z play a page, Tab turns it (3 pages), 1 / 2 / 3 = soft / mid / hard,
   Space stops loops. Then play any non-rink game for a minute and listen for what replaced the tones.
3. **`lanes/look/stills/house-before-sheet.jpg`**: is this the right list of what is wrong with each game's look?

## Asks (answer in chat)

1. **The usage limit.** Resume the four held lanes today (each needs about an hour to finish and prove its package),
   or leave them for the next night?
2. **Hockey's budget.** Accept the headless-only fix as closing the gate's red, or do you want the real cut (rig
   posing, the AI's allocations) as a package?
3. **The sound bank's sources.** Thirdjam's renders are now every game's bank (plan 04's default). Cues you dislike:
   name them after the board; CC0 imports or generated sounds only on your word.
4. **Bands for white-ice games.** The old hockey and the paddle court fail the brightness band because ice fills the
   frame. A band of their own, or leave them as findings?
5. **Contracts (yours):** `tl.hashes/1` (the ledger), `TLFeel`, the pause card's `set_controls` / `offer_levels`,
   and the audio files' place in `contracts/ASSETS.md` (49 new files under `engine/kernel/audio/`, no manifest row).
6. **Ladder baselines (WP-05-05)** still wait for a machine you confirm quiet.
The six asks of 2 Dec stay open (the knockdown bar first).

## Route and cost
Six Opus builders (five at once), one Fable Director. No Codex, no paid Foreman job. Seven landings in under three
hours of lane time; the Opus weekly limit ended the night at 01:05. Lanes that drafted while waiting for a slot
(sound, look) lost the least to the loaded machine.

## Next shift
In order: finish and land the four held packages (WP-02-03 first: the venue kit and robot soccer's stadium wait on
it; then WP-01-10 and WP-05-07, which both edit half-court and must be merged with care; then WP-04-02); then
WP-02-04/05/07, WP-04-05/06, WP-01-11, WP-06-14.
