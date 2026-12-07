# Verdict: night of 6 Dec 2026 (the held packages of 5 Dec, and your two rulings)

Page: https://claude.ai/artifact/8fN5gGucL6HLt8qiimNWPt

**Main:** code at `adc151a5` plus this report's commit, pushed before 08:00 (`origin/main` = `main`). The exe in
`dist/ThirdLife` is exported from main's head after this commit (`export.sh check`; the result is on the page and in the
final message).
**Twenty packages landed between 01:06 and 03:50**, and all five lanes were done by 03:50. Four held packages of 5 Dec
were finished, both of your rulings of 6 Dec were built, and the lanes went on into their plans. The machine was quiet
all night (CPU mostly under 55 %), and the Opus weekly limit was not hit. The fast tier was green after every landing,
and I reran each game's pack check myself before landing it.

## The gate on main (final full tier, quiet machine)

Run 03:52-05:19 in a tree at `9736bbb5` (every landing of the night), nothing else running (no other Godot, CPU load 1.4).

| Step | Result |
|---|---|
| arch | PASS 15/15 |
| assets | PASS 4/4 |
| cards | PASS 3/3 |
| devx.test | PASS 356/356 |
| foreman.typecheck | PASS |
| foreman.test | PASS 604/604 (598 pass, 6 skipped) |
| kernel.selftest | **FAIL: 1 of 981**, `harden.kit_tops`. Fixed (`adc151a5`); the case PASS alone, its block 7/7 |
| kit.selftest | PASS 129/129 |
| lineage | PASS 4/4 |
| packs | PASS 266/266, hashes 266 of 266 as recorded (10 ledgers) |
| perf | PASS 2/2 (machine quiet: use 16 %) |
| seeds | PASS 39/39 |
| item.selftest | PASS 91/91 |
| ui.selftest | PASS 234/234 |
| world | PASS 16/16, world = alone |

**The red was the night's own, and it was a test, not the game.** The venue kit's awning (WP-02-05) has solid posts and
a canopy without a body, 3 m up. The kit check holds every part's body top to its picture's top wherever a foot could
stand, and names the parts whose top is out of reach on purpose (tree, light mast, crane). The awning was not named, so
the check read its canopy as a hole. One line names it with that reason (`adc151a5`): no game changes, no hash moves
(giving the canopy a body would have moved robot soccer's). The case and its whole block passed after it, and the fast
tier is green; the rest of the kernel suite (980 of 981) was not re-run, as the fix touches only the check's list.

During the night: the first full tier (on `8ad71e65`, 01:11-02:23, beside four lanes) was green except one case,
`rink.recipe.one_tree`, which failed only because the test tree lacked two build folders; it passed alone once they were
copied in. World = alone held 16/16 again at 03:10 after robot soccer's stadium. Main's devx test went red once after
the venue kit (the main checkout's class cache was stale) and passed after a re-import.

## What landed, by lane

### Your two rulings (lane rules): done, four packages
- **R1 (`8ad71e65`):** all 785 engine sound files are in the asset registry where they lie, with source and licence
  (thirdjam = your own work). A sound file in an engine audio folder that is not registered now fails the asset check.
- **R2 (`de4b3aba`):** lint fails a new game (`game.*`) that does not declare its keys (`set_controls`) and its levels
  (`offer_levels`), naming the missing call. The 83 games that existed before are on an exempt list that only shrinks.
  The rink-game base, hokej and the new-pack template make both calls; Foreman's builder instructions say the rule.
- **R3 (`69ece86d`):** the three seeds Foreman builds from declare their keys and one level. Their hashes moved only
  because a new action name enters the hash; bodies and game state hash the same.
- **R4 (`3249b896`):** Foreman's offline test runner runs the same check, reading the real exempt list.
- Contract text written by me: ASSETS.md and PACK.md amendments (`9960f141`), the asset schema, RUNNER.md's check id.

### easy: a person starts at the easy level. Three landed
- **Half-court's first match (WP-01-10, `ae9a73fe`):** a fresh start is ROOKIE; the screen says "1 2 3: LEVEL"; a win
  offers the next level; holding R restarts. Rookie newcomer 16 of 20 (band: at least 10).
- **The kart's first match (WP-01-11, `7fee65ac`):** the same: rookie first, 1 2 3 pick, Enter after a win, hold R.
  Rookie newcomer 12 of 20; every bot gives the same result as before.
- **The pause card hides each game's own text while it is up (WP-10-11, pause part, `9f9a7451`).**
- Not done: the rest of WP-10-11 (a key panel drawn during play; needs an API number and the four games' files).

### rivals: half-court rivals you can read. Two landed (squashed, see below)
- **WP-05-07 (`6c716549`):** a reach or shove comes at least 20 frames after you get in reach (was 3-4); rookies bite
  your pump fake (10 of 10), all-stars do not (0 of 23); guards no longer stand still for seconds.
- **WP-05-08 (`65f221aa`):** rivals help when you beat your guard: never at ROOKIE (0 of 13), PRO 18 of 26, ALL-STAR
  12 of 12 (10 seeds). The man left open moves inside the arc.
- **Band cells against the 6 Dec baseline (20 seeds):** rookie newcomer 30 of 40 over seeds 1-40 (baseline 30 of 40),
  pro regular 9 of 20 (band 8-12), all-star sharp 3 of 20 (band 3-7; it was 2 of 40, too hard), idle 0. All in band.
- Both were landed as single squashed commits, so the 12.6 MB clip committed on 5 Dec never entered main's history.

### sound: the ear and the feel. Five landed
- **The ear instrument (WP-04-02, `26c5ea34`):** records a game's sound and reads its mix. Baseline of seven games in
  `docs/reports/FEEL-AUDIO-BASELINE.md`: the rink games meet the plan's mix bar; half-court was silent 48 of 60 seconds.
- **Shield wall (WP-04-05, `13709cf5`):** every hit and miss heard within 2 frames, four different contact sounds, a
  crowd bed; light hits no longer shake. Median -35 to -28 dB, silent seconds 8 to 0.
- **Biplane (WP-04-11, `a6779298`):** every shot and event heard; the engine is a held drone following speed and boost.
- **Shake in screen terms (WP-04-09, `e6a1146b`, kernel API 1.40):** a shake asked as a share of the screen reads the
  same at any camera distance; shield wall uses it.
- **The spec and the prompts (WP-04-12, `296fabcf`)** name all of it.
- Not done: half-court's and the kart's sound (WP-04-06, 04-07): both games were busy with other lanes tonight.
- **Nobody has heard any of it.** Clips: `lanes/sound/shield_wall-sound-20s.mp4`, `biplane_duel-sound-14s.mp4`.

### look: the house look. Five landed
- **TLStyleMood (WP-02-03, `7fd6cf05`, API 1.38):** one call sets a game's light (noon, dawn, dusk, night).
- **Six venue colours (WP-02-04, `0aaf8f73`)** in every style; no picture changed.
- **The venue kit (WP-02-05, `f307a0e2`, API 1.39):** a seated crowd, awnings, bunting, pitch paint.
- **Robot soccer's stadium (WP-02-07, `f591fee3`):** four stands with a crowd, masts, scoreboards, flags; the crowd rises
  after a goal. The match is unchanged (same 11:0, same core hash); 14 hashes moved because the stands are solid.
- **The kart's sky (WP-02-06, `3a7278d5`):** the pink and purple sky walls are gone; the style's sky, sea and a dusk light.
  **My eye flags one thing:** the deck now reads busier and the cream pitch lines fainter (see ask 2).

## For your eye, hand and ear (`dist/PLAY-LATEST.cmd`)
1. **Dungeons, half-court:** you should start at ROOKIE with "1 2 3: LEVEL" on screen. Play a minute: do the rivals'
   reaches give you time to see them coming? Pump-fake a rookie guard (short Space): he should jump.
2. **Dungeons, bumper-kart football:** starts at rookie; look at the new sky, and at the deck (ask 2).
3. **Dungeons, robot soccer:** the stadium; score a goal and watch the crowd rise.
4. **Dungeons, shield wall and biplane:** listen. Every blow and miss should sound, and differently.
5. **Esc in any of these:** the card should show only itself, no game text underneath.

## Asks (answer in chat)
1. **Half-court's pump fake.** Today only a bot can fake: the fake window is 3 frames, and a person's tap is 4-9 frames.
   Widen it to 9 frames, so a short tap of Space fakes and a hold shoots? And set ALL-STAR's hidden shooting bonus
   (1.05) to 1.0, now that all-stars are hard through help instead? (The plan recommends yes to both.)
2. **The kart's deck.** The new style surface draws boards inside the old plank overlay, so the deck is busier and the
   pitch lines fainter. Remove the plank overlay next night (recommended), or go back to the old flat deck?

## Route and cost
Five Opus lanes (four at once, rivals after easy's first package), one Opus Director; no Codex, no paid Foreman job.
The carried lanes resumed with their own context, which made their first packages landable within about an hour. Lanes
measured in, then waited at, the governor; the machine stayed under the 75 % rule all night.

## Next shift
In order: half-court's and the kart's sound (WP-04-06, 04-07, drafted); the kart's lines, goals, pads and team paint with
the deck (WP-02-08); the rest of WP-10-11 (an in-play key panel); half-court's open-man ablation and offensive rebounds;
then ask 1's fake window if you say yes.
