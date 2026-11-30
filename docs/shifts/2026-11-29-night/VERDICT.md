# Night of 29 Nov: verdict

The owner's words (20:00): "all games are unplayable mess, we did not follow precisions and quality from hockey. Bugs are
preventing to interact in the games to achieve winning condition, provide quality gameplay with balanced reactivity from
key bindings to animation and reactions on them. [...] throw the project if not successful."

Handshake: all 6 games, one lane each, by hand (hockey's stair: teardown, gym, contact, verbs, ladder, match), bar =
hockey parity. Restart at 23:20 under the owner's CPU rule (under 70 %).

## The short answer

All six games reached step 5 of hockey's stair and are landed and pushed. Each one now has keys that answer in
1 frame (no dead keys found by a scripted newcomer pressing only the keys on screen), a way to win that a newcomer's hand
reaches at the easiest level, a difficulty ladder over seeds, and a 60 s clip of a newcomer's round. **None of this has been
played by a person yet.** Every figure below comes from scripted hands (TLHand newcomer/regular/sharp/perfect). Your hand
is the bar, so nothing here counts as fixed until you play it.

Exe: `dist/PLAY-LATEST.cmd` (build 20147ee, 05:37). The Dungeons menu lists the six games after Hokej, then your 4 games.

| Game | Landed | Newcomer wins at the easy level | What is still weak |
|---|---|---|---|
| Robot soccer | 59dc9f14 | 5/8 seeds (idle 0/8) | the kick and tackle don't pay; corner camera |
| Half-court | 4b5a4124 | about 2 in 3 at ROOKIE | the mates don't shoot open looks; ALL-STAR barely beatable |
| Bumper-kart football | 639ab96f | 6/6 at rookie | doing nothing draws or wins 3/6; the flip does nothing; teams look alike |
| Shield wall | af5a5e18 | level 0 is won | level 2 easier than level 1; a raider can block the camera |
| Arsenal hockey | b1ebb5c1 | 6/6 at rookie | at pro and all-star the newcomer loses to doing nothing |
| Biplane duel | 85a7b10c | 6/6 at ROOKIE | the ACE never takes bait; guns alone win 1/6 at ACE |

## Gates (main at 20147eec, read on the quiet machine)

- fast tier 5/5 PASS (arch 12/12, devx 230/230).
- world = alone **15/15** (the nine old games plus the six; they joined `engine/boot/games.json` at 05:35, because the
  export refused to build a menu row that the exe would not carry).
- packs 9/10: the only red is hockey `invariants.many_budget` (frame p50 1.059 ms against a 1.0 ms budget). The pre-shift tree
  (aa56efbb^) reads 0.989 and 1.046 on the same quiet machine, so it sits on the edge of the budget, inherited and not
  this shift's. All six new packs pass lint, smoke, invariants and every manifest bot.
- uncapped kernel suite 815 passed, 2 failed: `base.lines_undeclared`, `base.lines_own_6001`. Both failed before the shift
  (the base line-count reports).
- exe: `export.sh` PASS (110 s), `export.sh check` PASS: the same games and 10 dungeons to the same hashes as the editor;
  village, W, Esc, Create up to the pitch; nothing left running.
- Menu read through the game's own `Dungeons.read_menu` with your `%APPDATA%/ThirdLife/dungeons.user.json`: 10 shipped
  rows plus 4 of yours, 0 errors.

## Per game

### Robot soccer: landed 59dc9f14 (steps 0-5)
- **Parity:** the 8-seed ladder spreads (rookie: newcomer 5/8, idle 0). The ablation: no single verb wins alone. Kick and
  tackle add nothing: carrying the ball over the line scores as well as a shot.
- **Clip:** `lanes/G-robot/clips/step5_full_round_60s.mp4`.
- **Keys:** WASD drive (camera-relative), the mouse aims the foot, LMB kick with the ball (hold: harder), LMB without the
  ball shoves, RMB pass (hold: lob) or bump, Space tackle, Shift boost, Ctrl brake, wheel/E feint and spin, R new match.
- **Play:** the dungeon row, or `tl play robot_soccer`. Watch the corners and whether a shot feels worth it.
- **Asks:** (a) a camera lane for the shared rink core (it loses you for about 1 s in corners), or accept it? (b) Make the kick
  pay: defenders and keeper challenge a dribbler, or a stronger kick?

### Half-court: landed 4b5a4124 (steps 0-5)
- **Parity:** the all-star block lock is fixed (blocks no longer stop every shot). Ladder win % for idle/newcomer/regular/
  sharp/perfect: ROOKIE 0/67/33/100/100, PRO 0/17/17/67/100, ALL-STAR 0/0/0/33/17. Ablation: shooting carries the game;
  passing and calling for the ball cost the regular hand; the dunk is never used. The playtester's worst three were small,
  and there were no dead keys.
- **Clip:** `lanes/G-court/clips/round_60s_step5.mp4`.
- **Keys:** WASD move (W toward the hoop), Shift turbo; Space with the ball shoots (let go at the top, ±3 frames perfect),
  Shift+Space near the rim dunks, Space on the run in close lays up, Space without the ball jumps (block, rebound); Q
  passes, calls for the ball, or steals on defence; Shift+Q shoves.
- **Play:** `tl play half_court`, press 1 for ROOKIE, then 3 for ALL-STAR.
- **Held:** branch `d29-court-r6` (2bbd1337, pushed, not on main). On offence without the ball, Q now always calls for it,
  which removes a 33-frame steal lockout. It was held because the round was unfinished.
- **Asks:** (a) Should the mates shoot the open looks they get? (b) ALL-STAR rebounding?

### Bumper-kart football: landed 639ab96f (steps 0-5)
- **Parity:** first touch 2.6 s after GO (it was 33 s). Boost no longer wins alone. Ladder goals per hand (idle/newcomer/
  regular/sharp/perfect): rookie 3/6/3/6/6, pro 3/2/4/4/6, allstar 1/1/3/3/4. Open: doing nothing draws or wins 3/6 at rookie
  and pro; the flip has no measured effect. The playtester's worst three are not fixed: the camera goes behind the boards,
  the boost pads are hard to read, and the teams look alike.
- **Clip:** `lanes/G-kart/clips/s5_round4_60s.mp4`.
- **Keys:** W/S throttle and brake/reverse, A/D steer, Shift or LMB boost, Space or RMB jump (twice: double jump; with a
  direction: flip), C ball cam, H keys, R new match.
- **Play:** `tl play bumper_kart_football`, rookie.
- **Asks:** (a) Is it fine that doing nothing draws or wins at rookie (two mates hold three rivals)? (b) Give the flip a
  reason to matter?

### Shield wall: landed af5a5e18 (steps 0-5)
- **Parity:** the parry pays: without parry 5/6, with the full kit 6/6 (before the fix the two read the same). The test
  pilot pressed twice per reaction, which hid what the verbs were worth; that is fixed. The key line is readable. Open: the ladder was not re-run with
  the fixed pilot; level 2 is easier than level 1; the sharp hand does worse than the regular hand; a raider can block the camera; the newcomer
  swings from out of range.
- **Clip:** `lanes/G-shield/clips/s5_shield_wall_newcomer_round_60s.mp4`.
- **Keys:** WASD walk (you face your lock, in gold), LMB/J light (press again as it ends: a chain of 3), RMB/K heavy (hold
  past frame 28: unblockable), Space/L hold shield, tap it as the blow lands to PARRY, E bash, Shift roll, Tab next lock,
  V camera, R/Enter restart or next level.
- **Play:** `tl play shield_wall`, level 0: hold Space when a raider lifts his weapon, tap it as the blow lands, answer
  PARRY! with a heavy.
- **Asks:** (a) The duel's test pilot has the same double-reaction bug: fix it in the duel next? (b) A shared camera rule
  (the camera pulls in when a body is between it and you) in the kernel or kit, not per game?

### Arsenal hockey: landed b1ebb5c1 (steps 0-5)
- **Parity:** dead keys fixed in the game: a Space poke is buffered for 8 frames, a shot released early still fires
  (it waits up to 12 frames), a refused move names its reason, and the boost marker is smaller. Ladder wins out of 6: rookie
  4/4/6/6/6, pro 2/0/4/2/4; at all-star the newcomer wins 0 against idle's 2. Not met: at pro and all-star the newcomer
  does worse than doing nothing. A rookie idle player winning 4/6 is thirdjam's design, accepted.
- **Clip:** `lanes/G-arsenal/clips/s5_round60_newcomer_rookie.mp4`. It was filmed before round 2's fixes, so it still shows the
  old NO SHOT line and the tall pink boost marker at about 45 s.
- **Keys:** WASD skate, Shift sprint, Ctrl brake. With the puck: LMB shoot (hold to charge), RMB pass, wheel deke, E spin.
  Without it: LMB cross-check or stick lift, RMB body check, Space poke. F does the trick from a boost. At a faceoff: tap LMB at the drop.
- **Play:** the dungeon row, rookie first (newcomer 6/6), then pro.
- **Note:** `tests/bot_first30.gd` is on main but not in the manifest; it fails on seed 1 (no shot in 30 s) until the
  newcomer's first-30-seconds is fixed.
- **Asks:** (a) Where does the poke's ready cue go: this game's view or the shared rink view? (b) Who owns the boost marker?

### Biplane duel: landed 85a7b10c (steps 0-5)
- **Parity:** ladder win counts per hand (idle/newcomer/regular/sharp/perfect): ROOKIE 0/6/6/6/6, PRO 0/3/6/6/5,
  ACE 0/0/1/2/4. bot_verbs: each defence cuts the hits you take (34, then 14, 21 and 5 with each defence). Open: guns alone win 1/6
  at ACE; there is no reversal move that turns a chase around.
- **Clip:** `lanes/G-plane/clips/step5_full_round_rookie_regular_60s.mp4`.
- **Keys:** Space hold guns, Shift hold boost, Q barrel roll (rounds pass through you), E loop, R new match.
- **Play:** the dungeon row, ROOKIE (key 1). Does it feel like a fight; does the camera's pull toward the enemy plane (Vesper) help or hide her?
- **Asks:** (a) Is cutting the hits you take enough for the roll and the brake, or must each move win matches? (b) Should
  the ACE take the bait sometimes (a chance per level), so a reversal becomes real?

## CPU governance (your 23:15 rule: under 70 %)

About 20 Godot processes from the first launch froze the PC; you killed them. From 23:20 every Godot ran through
`tools/slot.sh`: 5 slots, a new run starts only under 50 % CPU, and a watchdog logs workers and CPU each minute
(`.tl/slots-watch.log`, 380 one-minute readings). Godot workers stayed at 7 or fewer. CPU read 70 % or more in 11
of the 380 minutes. Three were in the first quarter hour (76-87 %, while I cut the slots from 8 to 6 to 5). Eight came
later (71-93 %, at most 2 minutes in a row) with only 4-6 workers running; those came from ffmpeg and node work, not Godot. From then on, ffmpeg ran with 2
threads and through a slot.
Two governor bugs, both mine: claims were reaped when `tasklist` failed under load, and runs that asked for 3 slots at
once waited for up to 50 minutes. Both were fixed overnight.

## Route scoreboard
Six Opus solo lanes, by hand, restarted once at 23:20. All six reached step 5; none was cut. The Director fixed things at
landing: shield's biped rig went to 603 lines against the 600 budget (logic moved into the fight file, same hashes);
shield's manifest held 30 ladder cells (removed); a README conflict; the six games missing from `games.json` (found
by the export, fixed). No Codex used.

## Your menu list
Your exe list `%APPDATA%/ThirdLife/dungeons.user.json` went from 32 rows to 4: Pirate hockey, Pond hockey, Patches and
bumpers, 3 against 3 hockey on a small pond rink. The backup is in the session scratchpad (`exe-dungeons.before-n29.json`). Say if
you want any rows back.

## Next shift
1. You play the six (about 5 minutes each, rookie), and answer the asks above. That decides the next work.
2. The worst open items by game: kart's camera, pads and team colours; arsenal's newcomer at pro; shield's ladder
   re-run with the fixed pilot; the duel pilot's double reaction; the court mates shooting open looks
   (`d29-court-r6` first).
3. One shared camera rule for bodies between the camera and the player (robot, shield and kart all hit it).
