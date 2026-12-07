Lane huda, day of 7 Dec: package 1 (inventories, specs, BEFORE stills) and package 2 for shield wall and robot soccer
(Arsenal hockey moved to lane hudkit by the Director). Tree d1207-huda on main cbda5e2f (kernel 1.41).

Acceptance
- Shield wall on the kit: met. Score bar CREW | rounds won | round clock | RAIDERS, tab ROUND n + LEVEL n chip, each
  side's health share as its meter; key strip (7 rows max, width-limited to move/light/heavy/shield/roll at 720p);
  banners: round intro and round/match end centre, FIGHT and a fighter down on top, fight words lower with the teaching
  cue as their sub line; status rows HEALTH and STAMINA (EXHAUST/BROKEN in red); over the fighters only the lock's
  health+posture bars (set_tag_bars) and the tell tag (HEAVY/BASH/UNBLOCKABLE/OPEN, kept: the read a person reacts to).
  Cut: both side panels, the round line, the key line, every name plate over a head, the bottom cue plate.
  Stills: AFTER-shield_wall_{start_f40,mid_f840,splat_f1545,round_f1690}_{720p,1080p}.jpg beside the BEFORE ones.
  Nothing overlaps at 1280x720 (the BEFORE overlap of the round line over both panels is gone).
- Robot soccer on the kit: met. Bar BOLTS | 0 | 3:00 | 0 | RIVETS in the team colours, ROOKIE chip (GOLDEN in the
  clock and a GOLDEN GOAL banner at a tie on the horn); banners GOAL centre ("BOLTS SCORE · 1 : 0"), KICKOFF · HOLD n
  then DROP · KICK! on top (the dial's words off the pitch), the kick hint lower; strip with/without the ball swapped with
  the panel's 12-frame hold; BOOST status only while the legs are spent. hud.gd in broadcast mode keeps the rings, the
  chevron, the goal diamond and edge arrows, the end card; cuts scoreboard, MATCH card, dial and hint, YOU tag, distance
  plates, panel, radar, caption, barks, GOAL texture. Stills: AFTER-robot_soccer_{start_f60,mid_f700,goal_f1150}_*.

Gates (all Godot runs through slot.sh)
- tl pack check shield_wall: PASS found 52 completed 52; hashes:shield_wall [52/52] as recorded (no hash moved).
- tl pack check robot_soccer: PASS found 14 completed 14; hashes:robot_soccer [14/14] as recorded.
- Blocks as the gate runs them: 930 shield wall 2/2 + manifest PASS; 894 dungeon.controls 7/7 (shield_wall 10/4),
  dungeon.levels_take 4/4 PASS.
- tl check --tier fast: PASS (arch 15/15, assets 4/4, cards 3/3, devx.test 355 pass 0 fail, foreman.typecheck, lineage 4/4), after the last edit.
- Windowed captures: 0 script errors in every capture report.

Changed files
- engine/packs/shield_wall/scripts/show.gd (the kit HUD), scripts/main.gd (banner places/priorities, the strip opts,
  shorter control words), pack.json (kernelApi 1.41)
- engine/packs/robot_soccer/scripts/hud/broadcast.gd (new), scripts/hud/hud.gd (broadcast mode), scripts/hud/screen.gd
  (builds and calls broadcast.gd), pack.json (kernelApi 1.41)
- engine/packs/lineage.json: robot_soccer fork scripts/hud/screen.gd declared (template sha256 pinned), hud.gd's why
  extended; lineage PASS.

Behaviour changes
- Shield wall's set_controls words shortened (light, heavy, shield, roll, bash, foe; roll before bash) so the strip
  shows roll at 720p; the exe pause card shows the same shorter words ("(hold: red)", "(tap: parry)" now taught by cues).
- _pack_state().screen is unchanged (banner/cue texts and counts written by the same calls): no hash moved.
- Robot soccer draws nothing new headless (screen.gd returns first), so its hashes cannot move.

For the owner to look at: the AFTER stills; in a window `tl play shield_wall` and `tl play robot_soccer`.

Kit notes for hudkit (not blocking)
1. Status row: the 64 px bar runs into a 3-digit value ("STAMINA ——100" touches) at 720p and 1080p.
2. A `top` banner does not draw its `sub` (robot soccer's KICK AT THE DROP); I put the words in the title instead.
3. A centre banner title wider than the band is cut at a word with no sign ("..., AWAKE" vanished): I moved level names
   to the sub. Worth a shrink-to-fit or a warning.
4. The strip's width rule drops rows silently; a pack cannot read which rows were drawn except via broadcast_state.

Questions
- Robot soccer's front card (exe title / HOME) is painted on thirdjam's layer while the kit's bar and strip stay drawn
  behind it; should TLHud hide the kit while a pack paints its own full-screen card, or should the pack hide it?

Next three
1. A person's play of both games in the exe (the owner's eye on banner timing and the strip's fade).
2. Robot soccer's end card on the kit look (a results card part, if hudkit adds one).
3. Shield wall: the lock bars' size and offset tuned on the 4 rivals (the Wall's helmet hides part of them).

==== Round 3 (QA fixes from lane fake's HUD-QA.md, "now" items) ====
Fixed, with stills QA-AFTER-*.jpg (exe dungeon frame, windowed at 0,1440, lane fake's recipe .tl/qashot.sh):
- Shield wall S3: YOU ARE DOWN lower banner held while you lie at 0 health in the fight, sub "BJORN FIGHTS ON · YOU ARE
  BACK NEXT ROUND" (or "THE ROUND GOES TO THE RAIDERS"); cleared when you are up; a bigger banner still takes the screen.
  Kit-only banner: _pack_state().screen keeps what the KO event wrote (no hash moves). QA-AFTER-shield_down_{1280,1920}.
- Shield wall S1/S2: clock M:SS (set_clock_frames: played, or left on a timed round); the level is one number:
  chip LEVEL n, frame card "Level: n · <name>", ROUND banner sub "LEVEL n · <name>". QA-AFTER-shield_pause_1280,
  shield_start_1280.
- Robot soccer R1: the title is sized by width too (template front.gd fix, copied to hokej and Arsenal, robot's fork
  re-pinned in lineage.json). QA-AFTER-robot_title_{1024,1280}.
- Robot soccer + Arsenal R4/A3: wider than 16:9 the follow camera keeps the 16:9 height and widens sideways (per pack in
  main.gd, both already forks: KeepAspect capped at 16:9, the view's horizontal FOV widened); headless aspect is 16:9
  so no hash can move. Thirdjam's layer (rings) moved under the kit's layer. QA-AFTER-*_mid_2560, robot_kickoff_2560.
- R5/A4: the goal diamond and edge arrows are kept below the kit's bar + chip (broadcast_rects -> layer units).
  QA-AFTER-robot_mid_1280, arsenal_mid_1280.
- Arsenal A1: skate first in the strip.
Gates: pack check shield_wall 52/52, robot_soccer 14/14, arsenal_hockey 20/20, hokej 17/17 (template front.gd), all
hashes as recorded; lineage PASS (24 forks); block 891 rink card words 4/4 PASS; fast tier PASS.
Not mine, seen: block 894 dungeon.controls FAILs on half_court (controls 4, wants 5) on this tree = main e7a31968.
Seen, not fixed: robot soccer's HOME card body text runs past its panel's right edge at 1280 and 2560 (thirdjam's
"about" lines, no wrap in TLHudLayer.text). The 3D ball can still pass behind the bar near the far goal (camera tilt,
not done).

==== Round 4 (kit 1.42 adoption) ====
- Kit hidden under the rink games' own title/HOME and pause cards (screen.gd kit_shown, template + 4 copies; only robot
  soccer and Arsenal set kit_on, hokej draws no kit). Workaround: also hides the kit's "_broadcast" layer, because the
  kit redraws in TLHud._process, which a paused tree skips (set_broadcast_visible alone left the last picture under
  the card: K142 stills before the fix). Asked of hudkit.
- Rink pause card (template pausecard.gd, copied to hokej, Arsenal, robot soccer; robot's fork dropped): LEVEL row
  (< ROOKIE >, left/right, enter restarts at it through the key-less level action, recorded); every key in two columns
  from rules.gd's words; R.format_period (ROUND / PERIOD). main.gd (template, hokej, robot, Arsenal): Screen.start_level
  every frame (a level tap later than frame 0 starts a new match at it). hokej gets the card's level row and key list.
- strip_rows: robot (with/without the ball), Arsenal (with/without, trick), shield wall (the fight's 7) with rows_max 8;
  the card keeps every key (shield wall's full words restored). warn: shield wall HEALTH and STAMINA, robot BOOST,
  Arsenal trick.
- kernelApi 1.42 in the three games.
Stills K142-*.jpg: robot/Arsenal title 1280+1024 (no kit), Esc 1280+1024 (kit hidden, level row, every key),
play 1280+1024 (every strip row shown: nothing dropped by eye); shield wall Esc and play 1280+1024.
Gates (after the last edit, through slot.sh): pack check shield_wall 52/52, robot_soccer 14/14, arsenal_hockey 20/20,
hokej 17/17, all hashes as recorded; block 891 4/4 + manifest PASS; block 894 controls 7/7 (shield_wall 10/4) and
levels_take 4/4 PASS; fast tier PASS (arch 15/15, devx.test 355 pass 0 fail, lineage 4/4, 23 declared forks).
