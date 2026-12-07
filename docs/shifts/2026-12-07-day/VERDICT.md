# Verdict: day of 7 Dec 2026 (your two answers, and a professional HUD)

Page: https://claude.ai/artifact/5NRnN6hUGG9rhHLzUh4dbR

**Main:** code at `91848115` plus this report's commit, pushed before 18:00. The exe in `dist/ThirdLife` is exported
from main's head after this commit (`export.sh check`, result in the final message).
**Your two answers were built in the first hour, and every sports game now wears one broadcast HUD.** 20 packages
landed between 09:15 and 15:20 from four Opus lanes, plus two fixes of mine after the final gate. I re-ran each game's check myself before landing it, and the fast
tier was green after every landing. No game's state hash moved all day: the HUD is drawing, not play.

## The gate on main (final full tier, quiet machine)

Run 15:30-16:33 in a fresh tree at `abb1039e` (every landing of the day), nothing else running (perf: machine use 13 %).

| Step | Result |
|---|---|
| arch | PASS 15/15 |
| assets | PASS 4/4 |
| cards | PASS 3/3 |
| devx.test | PASS 356/356 (355 pass, 1 skipped) |
| foreman.typecheck | PASS |
| foreman.test | **FAIL: 2 of 604.** Fixed (`8eb61b67`, `91848115`); 599 pass, 0 fail on main at 16:55 |
| kernel.selftest | **FAIL: 2 of 1044**, block 853. Fixed (`8eb61b67`, `91848115`); block 853 6/6 |
| kit.selftest | PASS 129/129 |
| lineage | PASS 4/4 |
| packs | PASS 270/270, hashes 270 of 270 as recorded (10 ledgers) |
| perf | PASS 2/2 |
| seeds | PASS 39/39 |
| item.selftest | PASS 91/91 |
| ui.selftest | PASS 234/234 |
| world | PASS 16/16, world = alone |

**Both reds were the day's own, and both were text the checks hold, not play.**
- **The duel card's text pass reworded a sentence Foreman's tests require word for word:** every card must tell builders
  that a word drawn over a body is kept whole inside the screen's safe area. The sentence is back (`8eb61b67`).
- **The rink base grew past the room it keeps for builders.** The rink pause card's level row and key list took the
  base from 5,700 to 5,754 lines, against a standing rule of at most 5,700, which leaves 300 lines under the 6,000 limit
  for a game built on it. I removed doubled blank lines in two base files and in the games that hold exact copies of
  them, which brought it to 5,690 (`91848115`). No code line changed: the three rink games' checks held every hash
  (Arsenal 20/20, hokej 17/17, robot soccer 14/14), and the ten rink test blocks and lineage pass.
- After both fixes, Foreman's whole suite (599/0) and the fast tier passed on main. The kernel suite was not re-run
  whole; the fixes touch only block 853's numbers and blank lines, and every block that reads the rink base passed.

## Your two answers (morning)
- **Half-court's pump fake (`8ffb9a49`):** a tap of Space within 9 frames fakes, a hold shoots; ALL-STAR's hidden
  shooting bonus is gone (1.0). Read through a person's hand: rookies bite your fake 77 % of the time, all-stars 12 %.
- **The kart's deck (`1191bc40`):** the plank overlay is gone; the deck is one wood surface and the pitch lines are white
  and 0.8 m wide again.

## The broadcast HUD
**What it is:** one kernel kit every game calls (kernel API 1.41, polished to 1.42): a compact score bar at the top
centre (teams, score, clock, level), a key strip at the bottom left that fades after 20 seconds, at most two status rows
at the bottom right (health, stamina, boost), one banner at a time for goals and rounds. Everything else is hidden
until it matters.

**Where it is:** all six sports games (half-court, bumper-kart football, robot soccer, shield wall, Arsenal hockey,
biplane duel) and the duel. The hockey family (hokej) keeps its own HUD, as decided.

**The same look outside the games:** the pause, load and message cards, the main menu, the Dungeons list, the results
card, Create's 16 pages and the Home's play HUD all use the kit's colours, faces and key caps (lane look).

**New games start on it:** five house recipe cards, the `tl new` scaffold and Foreman's builder instructions teach the
kit, so a game built tomorrow gets the same bar and strip.

**Polish after a windowed QA of six games at four window sizes (148 shots):**
- The strip never drops a key silently: Esc is always first; it tightens, then wraps to two or three lines; the Esc
  card lists every key, the strip only the keys of the moment.
- Health and stamina bars go green, yellow under 30 %, red under 10 %.
- Labels show whole; long banner titles shrink before they are cut.
- The rink games hide the kit under their own title and pause cards. Their pause card now picks the level and lists
  every key.
- The duel's strip used to cut bash and taunt; the kart's and duel's keys read W A S D (they read W S A D).

Before and after, shield wall (the worst at the start of the day): `lanes/huda/BEFORE-shield_wall_mid_f840_720p.jpg`
and `lanes/huda/K142-shield_play_1280.jpg`; half-court: `lanes/fake/before-1280-mid.jpg` and
`lanes/fake/adopt-half_court-1280-play.jpg` (all on the page).

## For your eye and hand (`dist/PLAY-LATEST.cmd`)
1. **Dungeons, shield wall:** compare with this morning: one bar at the top, two rows at the bottom right, the strip at
   the bottom left. Fight until your health falls under 30 %: the bar turns yellow.
2. **Dungeons, half-court:** tap Space quickly next to a rookie guard: he should jump. Hold Space: you shoot. Press Esc:
   every key is on the card.
3. **Dungeons, bumper-kart football:** look at the deck and the white lines; boost until the boost row turns yellow.
4. **Dungeons, robot soccer or Arsenal hockey:** press Esc: the card shows the level (left/right changes it) and every
   key, and the score bar is gone behind it.
5. **Any game, at a small window:** the strip should wrap to two lines rather than lose a key.

## Asks (answer in chat)
1. **What the key strip shows during play.** Today it shows only the keys that apply right now (with the ball: shoot,
   pass, dunk; without it: steal, shove), and the Esc card lists every key. Keep it so (recommended: fewer words on
   screen), or always show every key on the strip (two or three lines in every game)?
2. **The rink games' pause card.** Robot soccer and Arsenal hockey (and hokej) keep their own orange pause card; every
   other game uses the kit's dark card with a yellow rule. Move the rink games onto the kit's card next shift
   (recommended: one look everywhere), or keep their own card as part of the hockey family's look?

## Route and cost
Four Opus lanes (two resumed from last night with their context, two new), one Opus Director; no Codex, no paid Foreman
job. Kit-first sequencing worked: the kit landed at 10:09 and all six games were on it by 10:55. One lane hung for two
hours waiting on background work that had already finished; it was stopped and resumed with its context.

## Next shift
1. Half-court's and the kart's sound (WP-04-06, 04-07, drafted last night).
2. Small HUD follow-ups: the ball can pass behind the score bar at the far goal; robot soccer's HOME card body text
   overflows; remove the rink games' stopgap now that the kit hides itself while paused.
3. Half-court pro regular sits at the lower edge of its band (15 of 40): a finding, unchanged by the fake window.
4. Then your answers to the two asks.
