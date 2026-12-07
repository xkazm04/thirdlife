JUICE PASS (the Foreman adds this to the change request; the person did not write it word for word, but it is part of
what they get). The change adds a move. Build the move exactly as asked first. Then make it read on screen the way a
person meets it: they see it coming, feel it land and see the world answer it. Last night's hand-made versions of a
robot hammer, a shield charge, a slapshot and a dunk beat the editor's on exactly these parts.

1. SIZE THE MOVE FIRST, then give it only its size of juice (juice on everything is slop; a small move gets a small pass):
   - SMALL: a quick move used many times a minute that floors nobody (a tap, a hop, a poke, a feint): a 4-8 frame pose
     or squash as its tell, 2-3 frames of hit-stop on contact, a tap of shake (`ctx.cameras.shake_share(0.005, 8)`), one
     small burst, one sound. No word, no
     slow beat, no camera move.
   - BIG: a move that floors, launches or steals, used a few times a minute (a charge, a slam, a hammer blow): all of
     2 to 7 below.
   - The SIGNATURE moment: the move at its biggest (a full charge, a dunk, a hit that scores or floors two): BIG plus 6.
     Every BIG move has one, so a BIG move gets the launch, the camera follow and the slow beat too.

2. A TELL THAT GROWS: the wind-up shows from its first frame and grows until the release, so a rival (bot or person)
   can read it from across the field: a glow on the weapon or body that heats in 3-4 steps, and a ring or lane on the
   ground that marks the real reach or landing spot, swelling or throbbing faster as the charge fills. A wind-up
   sound that rises. The tell never shortens the wind-up the person asked for.

3. EXAGGERATION, IN NUMBERS: say the numbers under DEVIATIONS. A launched or thrown body goes at least two body heights
   up with at least 40 frames in the air and 1.5-3 turns of spin, keeping its speed in the air; a jump or leap hangs at
   its top. Scale every number with the charge or force when the move has one. Exaggerate the arc, the spin and the
   hang, not the rules: the time a victim is out of play (hit to standing again) stays within +25 % of what the move
   gives without the pass, damage and cooldowns stay as asked, and a match must not get longer by more than 10 %.

4. IMPACT: on contact, hit-stop on both bodies (`TLHit.impact`, 5-9 frames by force for a BIG move), a camera kick
   (`ctx.cameras.shake_share`, 0.025-0.045 of the frame height by force: the same look in every game) plus a lens kick
   (the active camera's fov narrowed 5-9 degrees and sprung back over about 12 frames; `TLFeel.note(&"lens", "kick", degrees)`), full when it is the player's own fight and at least 40 % across the field. When the
   player himself is the one launched, the camera follows him up so he never leaves the frame.

5. AN IMPACT WORD: a short comic word where the blow landed (`hud.add_tag` on the victim or a node at the contact
   point) or a low banner (`hud.banner(text, {"place": &"lower", "frames": 40})`), 30-45 frames, a bigger word at full
   force ("BONK!" / "KA-BONK!!", "BOWLED!", "SLAM!"; `TLFeel.note(&"word", text)` so a bot can count it). Never in
   the score bar, never over the clock, never a centre banner while play runs (the centre is for a stop: a goal, a
   round's end), at most one word at a time per fight.

6. PARTICLES AND SOUND, and THE SLOW BEAT:
   - a burst thrown along the blow (`TLVfx.burst`: sparks for metal, dust and debris for stone and wood), a second
     burst at full force, a trail on a fast weapon or body (`TLHit.swing_trail`, `TLVfx.trail`); a sound for the
     wind-up, the release and the impact (`TLAudio.play(cue, position, db, {"strength": k})` with a cue of the kernel's
     sound bank, `TLAudio.cues()`: `whoosh_light` / `whoosh_heavy` for a release, `impact_body` / `impact_big` /
     `impact_block` / `impact_parry` for contacts, `TLAudio.loop` for an engine or a crowd; or the pack's `TLSound`), the
     impact louder or lower by force, each outcome its own cue;
     a miss gets its own small cue (dust where the head hits the ground), never the hit's;
   - the SIGNATURE moment only: a slow beat of 18-30 frames where the pack's own simulation advances at half or a third
     rate (the pack skips its own step on the other frames: frame-counted and deterministic, never `Engine.time_scale`,
     never a wall clock), with the camera closing in on it and snapping back on release (`TLFeel.note(&"hold", "slow",
     frames)`). At most once every 5 seconds.

7. THE WORLD ANSWERS: a body that is hit tumbles and drops what it carries; a body that lands among others bowls them
   over or bounces off a wall with a spark; a net, rim, board or wall that is struck bulges or shakes; the crowd or
   HUD reacts to the biggest moment.

Rules for the pass:
- Use the TL* API only (no hand-made materials, lights or environments). Camera, words, particles and sound are drawing
  only: they never change the state hash. Hit-stop and the slow beat are in the simulation and count frames.
- Put the pass's numbers in the pack's tuning data beside the move's, so a person can change them.
- Do what is in your scope. For a part outside it, write `JUICE: <part> not done: <whose files>` under DEVIATIONS.
- End the DEVIATIONS of your LAST answer with one checklist line, each part yes / no / small. Write it there again even
  if an earlier message had it: the Foreman reads only the last answer, and sends a big move back for what it skipped:
  `JUICE: size <small|big|signature> | tell <..> | exaggeration <..> | hit-stop <..> | camera <..> | word <..> |
  particles+sound <..> | slow beat <..> | world answers <..>`.
