# Animation and rigs: week plan (2026-12-01)

Planner 03 of 10. Read-only analysis of `main` at `e58344b0`. Nothing was run in the engine: every figure below is
either quoted from the repo (with its file), computed from committed data (said so), or a house estimate (said so).

## 1. Verdict in ten lines

1. The biped's base is sound and stays: a planted IK gait, 45 frame-driven clips, authored falls; the skater is thirdjam's.
2. The seam between rules and bodies fails: packs stretch short clips over long moves with hand-made frame maps (F3).
3. In Shield wall the drawn blow reaches its hit pose 6 to 8.5 frames after the rule's hit; its stance is a frozen `strike`.
4. Hits do not read: the freeze holds the pre-hit pose, a flinch is 24 frames whatever the stun, a break is a held flinch.
5. Transitions pop by construction; two packs hid it in two ways, and Shield wall paid by slowing every swing (F7).
6. Half-court: six clones in satchels at 16 % of screen height; the call plays no clip, the fake and the dunk borrow clips.
7. This week buys one thing: an opt-in second motion generation of the biped (`motion: 2`), measured by one shared probe:
8. moves timed by their own frame data, a living guard, inertial transitions, contact poses, solved legs, keyed clips,
9. adopted by Shield wall and Half-court by Day 5 (cut line after Day 3: Shield wall only; stretch: feet on slopes).
10. Left out: the skater, robots, karts, planes, ragdoll, imported animation, new meshes, cameras, the duel unless asked.

## 2. Current state (evidence)

Confidence words: **read** = I opened the code or data at the anchor; **computed** = arithmetic on committed data, not
run; **inferred** = follows from code I read but needs the engine to confirm; **seen** = a committed still I opened.

### F1. What exists (read)

- `TLRigs.build(family, params)` builds `biped`, `vehicle`, `bot` (`engine/rigs/tl_rigs.gd:12-35`, `:64-74`). The
  biped has three figure models on one skeleton, chosen by the style: `cel` (the crisp baseline), `clay`, `classic`
  (`engine/rigs/tl_rigs.gd:96-100`, `:156-161`; `engine/rigs/biped/cel_rig.gd:1`, `clay_rig.gd:1`).
- A clip is a pose function of time returning euler degrees per bone plus a hips offset
  (`engine/rigs/tl_rig_node.gd:8-11`, `:74-76`). The biped registers 45 clips: 20 base
  (`engine/rigs/tl_rig_biped.gd:55-74`), 8 fight (`engine/rigs/biped/tl_rig_biped_fight.gd:18-27`), 12 directional
  hit, fall and get-up (`engine/rigs/biped/authored_hits.gd:107-112`), 5 reactions
  (`engine/rigs/biped/reaction_poses.gd:4`, `:44-48`).
- Locomotion is one gait from standing to a sprint: foot paths, anchors that move by minus the velocity, two-bone
  legs solved exactly (`engine/rigs/biped/tl_rig_biped_gait.gd:1-11`, `:104-197`, `:224-234`).
- The kernel drives a rig through duck-typed calls: `set_locomotion`, `tick`, `play`, `set_param`
  (`engine/kernel/api/tl_biped.gd:581-591`), a clip clock for frame timelines
  (`engine/kernel/feel/clip_clock.gd:80-91`, API `play_clip`: `engine/kernel/API.md:425`), and `TLHit` for
  reactions (`engine/kernel/api/tl_hit.gd:311-326`).
- The skater (`engine/rigs/skater/`, 14 scripts, about 3,750 lines) is a second animation runtime: 202 baked clips
  and a port of thirdjam's animation graph, not a member of `TLRigs` (`engine/rigs/RIGS.md:235-250`).

### F2. Who uses which figure (read)

| Pack (in the exe: `engine/boot/dungeons.json`) | Figure | Driven by |
|---|---|---|
| `shield_wall` | biped through `TLBiped` (`engine/packs/shield_wall/scripts/main.gd:114-122`) | the duel's adapter copied (`scripts/feel.gd`), kernel `TLHit` |
| `half_court` | biped built directly (`engine/packs/half_court/scripts/view.gd:60`) | the pack's own driver (`view.gd:213-260`) |
| `parkour`, the Home visitor | biped, walker feel (`engine/packs/parkour/scripts/main.gd:50-51`, `engine/kernel/world/visitor.gd:132`) | kernel walker events |
| `hokej`, `arsenal_hockey` | `TLRigSkater` (`scripts/match_view.gd:47`) | thirdjam's pawn port |
| `robot_soccer` | a pack-made rover (`gen/robot_build.gd`, 114 lines) | pack pose code (`scripts/robot_view.gd`, 303 lines) |
| `bumper_kart_football`, `biplane_duel` | pack-made kart and planes (`gen/kart_flat.gd`, `gen/planes.gd`) | pack code |
| `hockey` (old) | biped in skate mode (`engine/packs/hockey/scripts/main.gd:252-254`) | `TLBiped` |
| `duel` (not in the exe: absent from `engine/boot/games.json` and `dungeons.json`) | biped through `TLBiped` (`engine/packs/duel/scripts/main.gd:112-113`) | `scripts/feel.gd` |

Only two of the six games the owner is about to judge show the kernel biped: Shield wall and Half-court. That is where
this week's work goes.

### F3. The blow is drawn after the rule's hit, because packs time clips by hand (read, computed)

- A move's wind-up is longer than the clip (`strike` 16 frames with 3 of anticipation, `strike_heavy` 30 with 10:
  `engine/rigs/biped/tl_rig_biped_fight.gd:19-20`), so each pack writes a `[move frame, clip frame]` map per move and
  plays it with `TLBiped.play_clip` (`engine/packs/duel/scripts/feel.gd:148-172`, copied at
  `engine/packs/shield_wall/scripts/feel.gd:148-172`).
- A contact is decided on the first frame the attacker is `ACTIVE` and in reach
  (`engine/packs/shield_wall/scripts/contact.gd:59-66`). The maps put the clip's hit frame later than that. Computed
  from the knots and `TIMING.hit` (5, 13, 12):

  | Move | wind-up ends (first active frame) | move frame at which the clip shows its hit pose | late by |
  |---|---|---|---|
  | Shield wall light (`engine/packs/shield_wall/data/moves.json:24`, knots `[26,4],[36,5]`) | 30 | 36 | 6 |
  | Shield wall heavy (same file, key `heavy.anim`, knots `[47,12],[52,13]`) | 46 | 52 | 6 |
  | Shield wall bash (key `bash.anim`, knots `[21,11],[24,13]`) | 14 | 22.5 | 8.5 |
  | duel light (`engine/packs/duel/data/moves.json:7`, knots `[18,3.6],[20,5.0]`) | 18 | 20 | 2 |

  At Shield wall's first active frame the light is at clip frame 4.4, which is 16 % of the way from the step key to
  the hit key (the segment eases as k squared: `tl_rig_biped_fight.gd:97-98`, `:177`). The hit-stop then holds that
  picture: a hit with the arm barely started forward.
- Why the swing is so slow: the lane fitted every timeline to its pop meter ("no socket moves more than 0.3 m a
  frame: the strike's swing (clip frames 4-5, 2.7 m of hand path) spread over 10 frames",
  `engine/packs/shield_wall/data/moves.json:2`). The meter punished the snap that makes a strike read.
- A knot map that starts at clip frame 0 gives dead frames after the press: the rig shows at least clip frame 1
  (`engine/kernel/feel/clip_clock.gd:90`, `engine/kernel/API.md:431`), and the duel's light crawls from 0 to 2.6 over
  14 frames, so ticks 1 to 5 show the same frame as the stance. The Shield wall lane measured it: "the first light
  took 6-7 frames" (`docs/shifts/2026-11-29-night/lanes/G-shield/PROOF-G-shield.md:136`) and fixed its own map
  (`[0,1],[3,1.5]`); the duel still has it.
- Cost: `docs/GAME-QUALITY.md:68-70` asks for visible feedback within 3 frames and `:38-40` says a rule and the
  figure's reaction are designed as one line. Today they are two tables kept in step by hand, per pack, and an LLM
  builder has to author knot maps it cannot see.

### F4. The fight stance is `strike` frozen at clip frame 1 (read)

- `stance()` plays `strike` on the timeline `[[0, 0.0], [1000000, 0.0]]` (`engine/packs/duel/scripts/feel.gd:176-177`,
  same lines in Shield wall's copy; called every idle frame at `engine/packs/shield_wall/scripts/fighter.gd:545`).
  With the clock's clamp that is clip frame 1, which is 56 % of the way into the wind-up (first segment, decelerating
  ease: `tl_rig_biped_fight.gd:99`, `:177`). The designed guard (`tl_rig_biped_fight.gd:123-132`: both fists in front
  of the chin) is never shown. Seen: the sword arm is half cocked back at rest in
  `docs/shifts/2026-11-29-night/lanes/G-shield/stills/s5_shield_wall_playtest_sheet.jpg`.
- `guard()` is a static pose with no time argument, so between moves a fighter is a statue above the knees. The rig
  has no fight idle.
- Cost: the tell of a light starts from a pose that is already half the tell, and the stance has no life. This is
  the slop id `borrowed_clips` (`docs/GAME-QUALITY.md:145`) inside a house game, caused by a missing clip.

### F5. Verbs without a clip of their own (read)

Shield wall (`engine/packs/shield_wall/data/moves.json`, `data/contacts.json`):

| Verb or state | Clip played today | Finding |
|---|---|---|
| light, and chain hits 2 and 3 | `strike` three times (`chain_anim`) | the same right-hand swing every time |
| heavy | `strike_heavy` | own clip |
| charged heavy (unblockable) | `strike_heavy` held at its coil (key `charged.anim`) | no pose of its own; the weapon colour and a tag say it |
| shield bash | `body_check` (`moves.json:204`) | a shoulder drive; acceptable, the cue names the shoulder dip |
| block (held) | `block` | own clip |
| parry (tap) | the first frames of `block` | none; the success is the text PARRY! |
| the Duelist's tell | `strike_heavy` frames 0 to 5 (key `tell`) | "a half-raised heavy, not a tap" (`docs/research/duel-teardown/TEARDOWN.md:145-146`) |
| stance | `strike` at clip frame 1 | F4 |
| stagger (heavy hit, 40 f) | `hit_<side>` 24 f, then idle | F6 |
| BROKEN (posture break, the free hit) | `hit_front` at strength 1.4, held (`data/contacts.json`, `poses.BROKEN`; `scripts/contact.gd:361`) | a flinch frozen for about 73 frames |

Half-court (`engine/packs/half_court/scripts/view.gd:275-322`, `data/clips.json`):

| Verb | Clip played today | Finding |
|---|---|---|
| call for the ball (Q on offence) | none: `hc_call` is registered (`view.gd:157`) and never played (the `call` event of `sim.gd:190` has no case in `view.gd:275-365`) | a key on the legend with no body answer |
| pump fake (a short Space tap, `sim.gd:203-208`) | `shoulder_dip` (`view.gd:158`) | wrong clip; `jump_shot` carries an unused `fake_peak` marker |
| dunk | two slices of `jump_shot` (`view.gd:152`) | borrowed |
| defending, catching, rebounding, a made basket | the plain gait | none |
| shove, stagger, fall, get-up | `body_check`, `hit_front`, `fall_*`, `get_up_*` | the rig's own, fine |
| four clips in `data/clips.json` (`screen_set`, `deep_gather`, `thigh_slap`, `slump`) and its `_builds` block | not referenced by any script | dead data |

The duel teardown of 23 Nov already said it: "The bodies do not tell; text does"
(`docs/research/duel-teardown/TEARDOWN.md:141-154`), with the recommendation "Animation first: per rival, a light, a
heavy and one signature move with their own anticipation poses" (`:272-273`, none built). The owner's rulings carry
it: R-0064 "Animations of crosscheck and body check are short and not clear", R-0070 "the player animation should
reflect the crosscheck movement and that should be all", both marked ANY game
(`docs/research/hockey-teardown/RULINGS.md:71-74`, `:115`).

### F6. A hit does not show in the struck body when it lands (read; the push part inferred)

- `TLHit.hit` freezes both bodies, then starts the reaction clip (`engine/kernel/api/tl_hit.gd:105-108`). `play`
  applies no pose (`engine/rigs/tl_rig_node.gd:81-89`), and a frozen biped returns before it ticks its rig
  (`engine/kernel/api/tl_biped.gd:491-493`; `engine/kernel/feel/hit_state.gd:30-34`). So for the 5 to 9 frames of
  hit-stop the victim holds his pre-hit pose and only shakes 3.5 cm. The handbook cites the opposite: "the victim on
  the first frame of his flinch" (`docs/GAME-QUALITY.md:46-47`).
- The flinch is always 24 frames (`engine/rigs/biped/authored_hits.gd:109`); `_size_hit` sets only its strength
  (`authored_hits.gd:120-121`) and the kernel passes 0 frames for `hit_*` (`tl_hit.gd:325`). A stagger is 40 frames,
  50 on a counter (`tl_hit.gd:103`): its last 16 to 26 frames show the locomotion idle while the fighter is still
  stunned. The five reaction clips are sized by frames (`engine/rigs/biped/reaction_poses.gd:51-56`); `hit_*`, the
  commonest contact, is not.
- The push-back moves the body with `move_and_collide` while `velocity` is zeroed (`hit_state.gd:120-131`,
  `tl_hit.gd:317-318`), and the rig is told `velocity` (`tl_biped.gd:583`). Inferred: the gait sees no motion, so a
  fighter knocked 0.25 to 1.0 m slides on fixed feet instead of stepping back.
- Cost: `docs/GAME-QUALITY.md:55-58` (a flinch within 4 frames, a stumble for solid hits) and the owner's "Arena
  mutual reaction on attacks and collision is almost non-existing" (`docs/shifts/STATE.md`, Decisions, 21 Nov).

### F7. Transitions pop by construction; the cure in use slows the action (read)

- A `play` blends from the pose that was showing, frozen, to the new clip with a smoothstep
  (`engine/rigs/tl_rig_node.gd:97-100`, `:169-172`). A moving hand stops dead and then eases: a velocity break.
- An `upper` clip swaps legs and hips with the gait in one frame when the body crosses 0.8 m/s
  (`tl_rig_node.gd:160-165`). Measured by the Shield wall lane: hands and feet jump 0.3 to 0.72 m in a frame at every
  walk start, stop and lunge; a clip entered through the 2-frame blend cap jumps the hands 0.42 to 0.59 m; a whole
  2 v 2 match had 404 jumps over 0.3 m (`PROOF-G-shield.md:143-156`, `:220-225`).
- The cure that landed is six opt-in params (`engine/rigs/RIGS.md:111-136`), set only by Shield wall
  (`engine/packs/shield_wall/data/tuning.json:130-137`): a blended handover, longer blends, a floor lift, and
  `pose_rate` 10 degrees with `hips_rate` 0.04 m a tick (`tl_rig_node.gd:206-219`). The rate cap takes "the largest
  step's share" of any pose, so a swing that turns the upper arm by roughly 150 degrees (my estimate from the wind
  and hit keys of `strike`, `tl_rig_biped_fight.gd:157`, `:167`) cannot be drawn in fewer than about 15 ticks.
  Together with F3 the game now has no fast motion at all.
- Half-court met the same handover and worked round it in the view: the speed told to the gait is clamped to one
  side of 0.8 m/s while a pass plays (`engine/packs/half_court/scripts/view.gd:13-18`, `:235-243`), and the gait is
  fed a ramped speed because "the kernel biped's gait snaps the arms when it starts and stops: 0.2-0.43 m a frame"
  (`docs/shifts/2026-11-29-night/lanes/G-court/PROOF-G-court.md:175-180`; `view.gd:23`, `:229-232`). Its lane also
  reported, not fixed: the footstep planner "moves a sole up to 0.5-0.9 m a frame^2 at a stop", about 10 a match
  (`PROOF-G-court.md:184-185`).
- Three meters with three meanings of "pop": any socket over 0.3 m a frame
  (`engine/packs/shield_wall/scripts/probe.gd:1-13`), a second difference over 0.45 m
  (`engine/packs/half_court/scripts/view.gd:466-477`, `:487`), a joint over 40 degrees or 0.20 m
  (`engine/rigs/skater/review/skater_defects.gd:51-59`). None separates a discontinuity (bad) from an authored snap
  (wanted).

### F8. Feet go under the floor because legs are authored forward, not solved (read)

- Fight clips pose legs by angles; three put a sole 0.037 to 0.046 m under the floor, `guard_broken` 0.129 m
  (`engine/rigs/RIGS.md:124-128`). The opt-in `plant_soles` lifts the whole root by the depth
  (`engine/rigs/biped/hit_contacts.gd:12-19`, `:51-55`): the figure rises instead of bending a knee.
- Half-court's keyed clips "drop the hips 0.25-0.32 m while a leg stays nearly straight", a sole 0.17 m under the
  court; the view lifts the figure (`PROOF-G-court.md:171-174`; `view.gd:256-259`). A crouch therefore does not read
  as a crouch.
- The gait already solves legs from foot targets (`tl_rig_biped_gait.gd:239-268`) and two clips already use it under
  a pose (`_carry`, `_land`: `engine/rigs/tl_rig_biped.gd:426-433`, `:580-590`). The cure exists in the rig; it is
  not applied to action clips.

### F9. Duplication and per-pack hacks (read)

1. Five rig drivers repeat `set_locomotion` and `tick`: `engine/kernel/api/tl_biped.gd:581-591`,
   `engine/kernel/world/visitor.gd:297-298` and `:366-404`, `engine/kernel/world/build/play_ghost.gd:202-209`,
   `engine/packs/half_court/scripts/view.gd:245-247`, and the kit's layouts.
2. Clip timing maps and their helpers exist twice: `engine/packs/duel/scripts/feel.gd:148-193` and the same lines in
   `engine/packs/shield_wall/scripts/feel.gd`, plus `held_anim` and `scaled_anim` (`shield_wall/scripts/feel.gd:231-254`).
   Shield wall's `fighter.gd`, `contact.gd`, `brain.gd`, `show.gd` are whole copies of the duel's
   (`PROOF-G-shield.md:102`). That copy is area 06's; the rig-driving part is this plan's.
3. A keyed-clip loader lives in a pack: `engine/packs/half_court/scripts/view.gd:146-204` (`_teach`, `_sample`),
   calling the rig's internal `add_clip`.
4. The same rig defect was worked round twice, differently: `upper_blend` in the rig for Shield wall, `upper_lock`
   in Half-court's view.
5. Floor support twice: `hit_contacts.gd` `support` and Half-court's `lifted`.
6. Three defect meters (F7) plus the slip meter of `engine/rigs/review/review.gd`.
7. Small copies: `TLRigBiped._mixe` and `TLRigBipedMoves._mix` (`engine/rigs/tl_rig_biped.gd:254-265`,
   `engine/rigs/biped/tl_rig_biped_moves.gd:8-19`); `side_of` in the duel's adapter and `TLHit._side`
   (`engine/packs/duel/scripts/feel.gd:218-223`, `engine/kernel/api/tl_hit.gd:352-357`).

### F10. Half-court at gameplay distance (seen, read, computed)

- Six figures with one build and one haircut, told apart by a top colour only
  (`engine/packs/half_court/scripts/view.gd:60`; seen in
  `docs/shifts/2026-11-29-night/lanes/G-court/stills/match_start_f60.jpg`). The slop id is `recoloured_rivals`.
- They wear the default satchel: the view passes no `backpack` key and the default is `true`
  (`engine/rigs/tl_rigs.gd:20`); the duel, Shield wall and parkour all pass `false`.
- Computed from `data/tuning.json` (`camera`: height 6.6, distance 15.0, look 4.6, fov 52; `body.scale` 0.95): a
  1.9 m figure is about 16 % of the screen height at mid court. A pose must move a hand about a third of a body
  height to change the silhouette by 5 % of the screen.
- Every biped idles and blinks on the kernel frame (`engine/rigs/tl_rig_biped.gd:236-237`, `:272-275`) and the
  `seed` param is "reserved for variation (no effect in v0.1)" (`engine/rigs/tl_rigs.gd:14`): figures standing
  together breathe, glance and blink in unison.

### F11. How procedural the motion is, and what that limits (read)

- Biped: all code. A clip is 3 to 7 key poses typed as euler degrees (for example
  `tl_rig_biped_fight.gd:152-178`), interpolated in euler space (`engine/rigs/tl_rig_biped.gd:254-265`, `:339-345`),
  with timing fixed in the function. The gait is the only procedural part in the strict sense.
- Limits: (a) the author cannot see a pose while typing it; the only eye is a windowed stills sheet
  (`engine/rigs/review/move_lab.gd:1-17`); (b) euler interpolation takes odd paths on large turns, which shows once a
  2-frame swing is stretched to 10; (c) there is no follow-through or overlap unless hand-coded per clip (the cel
  figure adds hair and collar lag only: `engine/rigs/biped/clay_motion.gd:30-59`); (d) a pack cannot add a clip
  without code, so Half-court wrote its own loader; (e) every new verb needs a rig change, which is why packs borrow.
- Skater: all authored (202 clips baked from Unreal) and gated to parity (`engine/rigs/RIGS.md:282-290`). It is the
  quality bar the owner accepted ("hockey feels like thirdjam", `docs/shifts/STATE.md`, 24 Nov), and it shows what
  authored data buys. The contract still says of the biped "Everything is generated from GDScript at load time. No
  Blender, no imported asset" (`contracts/KIT-RIG-STYLE.md:9`), so authored biped animation is an owner decision
  (decision 5), not a builder task.

### F12. The walker's feet ignore the slope (inferred)

Every foot height is a constant above the rig's own flat floor (`tl_rig_biped_gait.gd:98`, `:179`, `:195`); `step`
takes velocity, cadence and yaw only (`:104`). The walker body knows the ground normal
(`engine/kernel/world/terrain/world_body.gd:61`). Inferred: on walkable slopes of the Home and of Timber Run the
uphill sole sinks and the downhill sole floats. No lane measured sole-to-terrain fit; the slip meter runs on a flat
floor (`engine/tools/selftest.d/300-rig.sh`).

### F13. Constraints this plan must respect (read)

- Rig changes are opt-in so that packs draw and hash as before: the Director's ruling of 29 Nov
  (`PROOF-G-shield.md:207`; "duel 46/46 hashes ... unchanged", commit `e99224c2`). Every behaviour change below sits
  behind one key that is absent by default.
- Two packs fold pose-derived values into `_pack_state`, which is hashed (`contracts/PACK.md:155`): Half-court's
  hand positions and defect counts (`engine/packs/half_court/scripts/main.gd:75`, `view.gd:519-526`) and Shield
  wall's probe while a bot runs it (`engine/packs/shield_wall/scripts/main.gd:250-265`). Adopting new motion moves
  their hashes; no test pins a hash for either pack; world = alone compares like with like.
- Existing clips are pinned pose by pose under three looks (`rig.fight.golden`,
  `engine/rigs/review/fight_case.gd:8-13`, `engine/rigs/review/fight_golden.txt`). New clips append lines; an old
  clip is not changed.
- Files at the 600-line ratchet (`devx/lib/arch/hygiene.mjs:20-37`, `devx/arch.rules.json`):
  `engine/rigs/tl_rig_biped.gd` 600, `engine/kernel/world/visitor.gd` 599, `engine/kernel/api/tl_biped.gd` 591,
  `engine/packs/shield_wall/scripts/fighter.gd` 582, `engine/packs/half_court/scripts/view.gd` 526.
- Rigs reference nothing outside kits, rigs and style (`devx/lib/arch/walls.mjs:21-40`); classes in `engine/rigs`
  start with `TLRig` (`walls.mjs:64-66`); a new `.gd` there and in the kernel needs its `.uid`
  (`devx/lib/arch/hygiene.mjs:7-17`).
- The rig's pose is "half the frame" of Half-court (1.20 ms with rigs, 0.61 without, six figures;
  `PROOF-G-court.md:383-389`). Motion 2 must not add a second gait evaluation per tick.

### F14. Good, and not to be broken (read)

- The planted gait and its gate `rig.feet_plant` (`engine/tools/selftest.d/300-rig.sh`; figures in
  `engine/rigs/RIGS.md:218-222`).
- Frame-driven determinism: nothing in a rig reads a clock (`engine/rigs/tl_rig_node.gd:3-5`).
- The directional falls and get-ups with contact support, the owner's pick of 21 Nov
  (`engine/rigs/biped/authored_hits.gd`, `hit_contacts.gd`; `docs/shifts/STATE.md`, Decisions).
- The five kernel reactions and the two-sided contacts of `TLHit` (`engine/kernel/api/tl_hit.gd:99-198`).
- The fight timing table held against `RIGS.md` by selftest block 660 (`engine/rigs/RIGS.md:88-91`).
- The skater's parity gates, blocks 810 to 812 and 850. No package below touches `engine/rigs/skater/`.
- The cel figure's grip IK, pocket idle and secondary motion (`engine/rigs/biped/clay_rig.gd:62-128`).

## 3. Targets and how they are measured

All figures are read on scripted gym and match bots (no `TLHand`, a perfect scripted hand, unless a row says
otherwise). None of them claims the figures move well; that is the owner's eye on the Day 7 clips. Thresholds marked
(house) are house estimates that WP-03-02 may move by at most a third after looking at stills, writing the final
value and the reason into `docs/plans/week-2026-12-01/03-animation-rigs-ledger.md` (a builder file, made on Day 1).

| # | Target | Instrument | Baseline |
|---|---|---|---|
| T1 | **The blow lands when the rule says.** For every attack of Shield wall, the frame the rig shows the clip's hit pose is within 1 frame of the first active frame, and the swing from wind-up key to hit key takes at most 3 frames. | `rig.move.sync` (new block 941, WP-03-04); in the pack `tests/bot_scan_clips.gd` extended by WP-03-05 | computed: late by 6 (light), 6 (heavy), 8.5 (bash); swing spread over 10 frames (F3) |
| T2 | **Press to pose.** Every verb of Shield wall and Half-court shows a change of the player's figure within 2 frames of the press, and an attack's wind-up key pose within max(3, 40 % of the wind-up) frames. Half-court's call shows a pose at all. | `TLRigProbe` `answers` through `engine/packs/shield_wall/tests/bot_gym.gd` (selftest `rig.optin.gym`) and `engine/packs/half_court/tests/bot_gym_moves.gd` | Shield wall 1 to 2 frames (`PROOF-G-shield.md:216-218`); the duel's light 6 to 7 (`:136`); Half-court "within 3 frames" (`engine/packs/half_court/README.md`), call: no clip (F5) |
| T3 | **Tells read at the play camera.** Each attack's wind-up moves the weapon hand at least 0.35 body heights in the play camera's image plane from the guard (house) and stays within 20 % of that for at least max(12, 60 % of the wind-up) frames (12 = a person's reaction, `engine/kernel/API.md`, the hands). | `rig.move.tell` (block 941) with the pack's camera direction from `data/tuning.json` | none in the repo; Day 1 measures it (WP-03-02 prints it for the current maps) |
| T4 | **Hits read.** (a) On every hit-stop frame the struck figure's chest is at least 10 degrees (house) from its pre-contact pose. (b) A reaction clip plays on every frame of a stun: 0 frames of locomotion inside `hitstun`. (c) A push of 0.5 m or more lifts a foot at least once. | `rig.contact.freeze`, `rig.contact.length`, `rig.contact.steps` (new block 942, WP-03-07); Shield wall's 25 `tests/bot_contact_*.gd` stay green | (a) 0 degrees by construction (read), (b) 16 of 40 frames of a stagger show locomotion (computed), (c) no step (inferred); all F6 |
| T5 | **No discontinuity, and no slowed action.** 0 transition discontinuities (a hand, the head or a foot changing its per-frame displacement by more than 0.15 m at a transition frame, body frame) (house) in Shield wall's gym and a whole match and in Half-court's match; lowest sole not under -0.03 m; with `pose_rate` and `hips_rate` off and T1's swing speed held. | `TLRigProbe` through `rig.motion.pops` (new block 940), `rig.optin.gym`, `engine/packs/shield_wall/tests/bot_first30.gd`, `engine/packs/half_court/tests/bot_match_auto.gd` | 0 pops by the 0.3 m meter with the swing slowed and the rate cap on; 404 a match without the six params (`PROOF-G-shield.md:216-225`); Half-court 0 by its own meter with view hacks, about 10 `foot_snap` a match (`PROOF-G-court.md:180-185`) |
| T6 | **One driver, no pack hacks.** Half-court's view holds no clip loader, no speed lock, no foot lift, no gait ramp (`view.gd` under 400 lines from 526); Shield wall sets 1 rig key instead of 6 and its `probe.gd` holds only the shield and pushbox tests (under 110 lines from 214); both packs' pop tests are the probe's. | `wc -l`, `git grep -c "upper_lock\|lifted\|GAIT_ACCEL\|_teach" engine/packs/half_court/scripts/view.gd` = 0, `git grep -c "pose_rate\|hips_rate\|upper_blend" engine/packs` = 0 | 526 and 214 lines; 6 keys (`engine/packs/shield_wall/data/tuning.json:130-137`) |

Guard, not a target (area 07 owns budgets): on a quiet machine `invariants.frame_budget` p50 of Half-court and Shield
wall in `node devx/bin/tl.mjs check --tier full --only packs` does not rise by more than 15 % against the lane
figures (0.630 ms after the lane's fix, `PROOF-G-court.md:389`; 1.582 ms, `PROOF-G-shield.md:239-241`). The rig-side
rule that protects it: at most one gait evaluation and one clip evaluation per biped per tick under `motion: 2`
(counted, not timed, by `rig.motion.cost` in block 940).

## 4. Work packages

Shared rules for every package:

- Work in a worktree: `git worktree add .claude/worktrees/w03-<nn> -b w03-<nn> main`. Claim the paths in
  `.claude/sessions.json`. Stage per file. Never touch another session's worktree.
- All behaviour changes of the biped sit behind the build param `motion` (int, 1 or 2, default 1), added by
  WP-03-06. With `motion` absent or 1 every pose is bit for bit what `main` draws: `rig.fight.golden` must print
  the same hashes after every package. A package that needs `motion` before WP-03-06 landed reads
  `int(params.get("motion", 1))` and stays inert.
- Never edit an existing clip's poses, `contracts/*`, `engine/rigs/skater/**`, `docs/generated/**` by hand, or the
  duel pack (until decision 2 is answered).
- Time is physics frames. A new check counts ticks; none reads a clock.
- A new selftest block uses the number given here (940 to 945 are reserved for this plan) and prints one
  `PASS <name>` or `FAIL <name>: why` line per case through `verdict` (`engine/tools/selftest.d/README.md`).
- Red first inside a green gate: where a package cures a defect, its case measures the old path too (`motion` 1, or
  the pack's old knot map kept as a fixture in the case) and fails unless the old path still shows the defect. A
  meter that cannot see the defect is not a meter.
- After adding a `.gd` under `engine/rigs` or `engine/kernel`, run `bash engine/tools/k.sh import` in the worktree
  and commit the new `.uid`. After changing a spec or a clip list run `bash engine/tools/k.sh docs` and commit
  `engine/rigs/RIGS.md`. After a kernel API change run `node devx/bin/tl.mjs arch --index`.
- Godot runs: headless where possible; a windowed run at `--position 0,1440`; if several builders run at once use the
  slot governor of the last shift (`docs/shifts/2026-11-29-night/tools/slot.sh`) and keep the machine under 70 % CPU
  (owner's rule of 29 Nov, `docs/shifts/2026-11-29-night/VERDICT.md:120-129`).
- Before every commit: `node devx/bin/tl.mjs check --tier fast` (expected `PASS` on all 5 steps).

### WP-03-01: headroom in `tl_rig_biped.gd` (S)

- **Goal:** `engine/rigs/tl_rig_biped.gd` at 470 lines or fewer with identical poses, so later packages can add to it.
- **Why:** F13 (the file is at 600 of 600).
- **Files and symbols:** new `engine/rigs/biped/tl_rig_biped_sport.gd` (`class_name TLRigBipedSport`, a `RefCounted`
  owned by the biped like `_fight`); move `_skate`, `_skate_pose`, `_skate_stop`, `_stance`, `_shoot`, `_pass`,
  `_cheer`, `_carry` and `_stick_arms` out of `tl_rig_biped.gd:348-353` and `:448-600`. Callers to keep working:
  `engine/rigs/biped/clay_rig.gd:57` (`_skate_pose`), `engine/rigs/biped/tl_rig_biped_fight.gd:313`, `:344`
  (`rig._stance`), `tl_rig_biped.gd:242`, `:320`, `:371`, `:393`, `:415` (`_skate_pose`, `_stick_arms`).
- **Approach:** copy the eight functions as methods taking `rig: TLRigBiped` first, as
  `TLRigBipedFight.body_check(t, rig)` does. Keep one-line forwarders in `TLRigBiped` for `_skate_pose`, `_stance`
  and `_stick_arms` (other files call them); register the clips from `TLRigBipedSport.add_clips(rig)` in the same
  order as today so `clips()` keeps its order. Delete the duplicate `TLRigBipedMoves._mix` and call
  `TLRigBiped._mixe` (F9.7). No pose value changes.
- **Do not:** reorder `add_clip` calls, rename a clip, touch `cel_rig.gd` overrides, or "tidy" numbers.
- **Acceptance:**
  - `bash engine/tools/selftest.sh rig.fight` prints `PASS rig.fight.clips`, `PASS rig.fight.golden`,
    `PASS rig.fight.yaw`, `PASS rig.fight.cross`.
  - `bash engine/tools/selftest.sh rig.` prints no `FAIL` (32 cases on `main` at the lane's count,
    `PROOF-G-shield.md:237`).
  - `bash engine/tools/k.sh selftest` prints no `FAIL`.
  - `wc -l engine/rigs/tl_rig_biped.gd` is at most 470; `node devx/bin/tl.mjs arch` passes.
- **Red first:** not applicable (a move of code); the golden hashes are the proof.
- **Dependencies:** none. Everything else waits for it.
- **Risk and rollback:** low; revert the commit.
- **Context and rule:** `rigs` ("references nothing outside itself; `tl arch` module-walls").

### WP-03-02: the figure probe and the motion gym (M)

- **Goal:** one instrument for every figure question of this plan, in the rig module, and the Day 1 baseline.
- **Why:** F7 (three meters, none tells a snap from a break), T1 to T5.
- **Files and symbols:** new `engine/rigs/tl_rig_probe.gd` (`class_name TLRigProbe`, `RefCounted`); new
  `engine/rigs/review/motion_case.gd` (a headless `SceneTree` case in the style of
  `engine/rigs/review/fight_case.gd`); new `engine/tools/selftest.d/940-rig-motion.sh`.
- **Approach, decisions made:**
  1. `TLRigProbe.new(rig, {"sockets": [&"hand_r", &"hand_l", &"head", &"foot_r", &"foot_l"], "view": Vector3})`.
     `view` is a unit vector in the rig's space pointing from the figure to the camera; absent, the tell is measured
     in 3D.
  2. `sample()` is called once after each `rig.tick`. It reads joint positions straight from the skeleton, never from
     a `BoneAttachment3D` ("Bone attachments update a frame late in a headless run", `PROOF-G-court.md:181-182`;
     copy the method of `engine/packs/half_court/scripts/view.gd:490-505`).
  3. Measures, all in the rig's own frame and in metres at scale 1:
     - `sole_min`: the lowest sole point (use the contact shapes of `engine/rigs/biped/hit_contacts.gd:31-40`).
     - `limb_dev`: largest relative change of the eight limb bone lengths (as
       `engine/packs/shield_wall/scripts/probe.gd:17-20`).
     - `breaks`: transition discontinuities. A transition frame is a tick where `rig.clip` changed, a one-shot
       ended, or an `upper` clip's speed crossed 0.8 m/s (the probe may read `rig._vel` and `rig._clips`; it lives
       in the module). At a transition frame and at the frame its blend ends, a break is a socket whose displacement
       differs from its displacement on the previous tick by more than `break_m` (default 0.15). Report count, the
       largest, and where (clip, clip frame, socket).
     - `speed_max`: the largest per-tick displacement of any socket, reported and never gated (a snap is allowed).
     - `mark(name)` and `answers`: ticks from a mark to the first tick a socket moved 2 cm or the body 1 cm (the
       rule of `shield_wall/scripts/probe.gd:10-12`).
     - `tell(from_tick, to_tick, socket)`: the largest image-plane distance of the socket from its place at
       `from_tick`, in body heights (`metrics().height`), and the ticks it stayed within 20 % of that.
     - `evals`: gait and clip evaluations per tick, read from two counters the case installs by wrapping the rig's
       `_gait_pose` and `_eval` through a test subclass (no counter in shipped code).
  4. `report() -> Dictionary`, plain numbers, stable key order.
  5. `motion_case.gd` builds bipeds under the crisp and the classic look and prints `MOTION <case> ok=true|false ...`:
     - `baseline`: for `strike`, `strike_heavy`, `body_check` played through Shield wall's three knot maps (copy the
       arrays into the case as fixtures): `hit_sync` (ticks between the first active frame and the tick the rig's
       `clip_t * 60` first reaches `TIMING.hit`), swing ticks, `tell` size and hold with `view` computed from
       Shield wall's camera (`engine/packs/shield_wall/data/tuning.json`, key `camera`). This case always passes and
       prints the numbers; they go into the ledger.
     - `pops`: a transition matrix on the bare rig: guard to each fight clip at entry ticks 0, 3 and 8, each fight
       clip to `&""`, walk start and stop at 2.6 m/s under `block` and under `strike`. With `motion` 1 it must find
       at least one break over 0.3 m (the defect is real: `PROOF-G-shield.md:143-147`); the `motion` 2 half is added
       by WP-03-06 and prints `skipped` until then.
     - `soles`: `sole_min` over every fight and reaction clip at standstill; with `motion` 1 and no opt-in it must
       find a sole under -0.03 m in at least one clip (`engine/rigs/RIGS.md:124-128`).
     - `same`: two runs give the same report (frame counted).
- **Do not:** reference `TLBiped`, `TLHit` or any kernel class (module walls); gate `speed_max`; read a clock.
- **Acceptance:** `bash engine/tools/selftest.sh rig.motion` prints `PASS rig.motion.baseline (...)`,
  `PASS rig.motion.pops (motion 1: N breaks, largest X m; motion 2: skipped)`, `PASS rig.motion.soles (...)`,
  `PASS rig.motion.same`. The ledger file holds the baseline line for T1, T3 and T5.
- **Red first:** the `pops` and `soles` cases fail if `motion` 1 shows no defect.
- **Dependencies:** WP-03-01 (same module; no shared file, may start beside it).
- **Risk and rollback:** low; new files only.
- **Context and rule:** `rigs` (as above); the block is `engine-tools` ("usage headers agree with verbs.json; `tl
  check --tier full`").

### WP-03-03: the clip catalogue (S)

- **Goal:** a machine-readable answer to "which clips exist, how long, what phases", generated into `RIGS.md`.
- **Why:** F5 (packs borrow because nobody can list what exists with frame data), F3 (WP-03-04 needs the phases).
- **Files and symbols:** `engine/rigs/tl_rig_node.gd` (new `func clip_info(cname: StringName) -> Dictionary`);
  `engine/rigs/tl_rig_biped.gd` (override adding phases); `engine/rigs/tl_rigs.gd` (new
  `static func clip_table(family: String) -> Array`); `engine/kits_lab/tools/gen_docs.gd` (splice a table);
  `engine/rigs/RIGS.md` (generated half).
- **Approach:** `clip_info` returns `{"frames": int, "loop": bool, "hold": bool, "upper": bool}` from `_clips`, and
  for the biped adds `"anticipation"`, `"active"`, `"hit"`, `"control"` from `TLRigBipedFight.TIMING` and
  `"key"` (the contact key frame) for the reactions (3, 5, 5, 5, 3 as in `engine/rigs/RIGS.md:155-161`) and 3 for
  `hit_*` (`authored_hits.gd:137`). Absent values are omitted, never 0. `clip_table` builds one rig off the tree and
  returns one row per clip. `gen_docs.gd` writes the table under the family's generated heading. Unknown clip:
  empty dictionary.
- **Do not:** hand-edit below the `<!-- generated below -->` marker of `RIGS.md`; add a JSON file (the table in
  `RIGS.md` is what the Foreman's reference copy already carries: `foreman/src/reference.ts:35`).
- **Acceptance:** `bash engine/tools/k.sh docs` then `git diff --stat engine/rigs/RIGS.md` shows the new table;
  `bash engine/tools/selftest.sh rig.fight.clips` still passes (the hand table and `TIMING` agree); a new case
  `rig.motion.catalogue` in block 940 prints `PASS rig.motion.catalogue (45 clips, 8 with phases, 9 with a key)`
  (45 is `clips().size()` on Day 1; the case compares against that call, not a typed number).
- **Red first:** not applicable.
- **Dependencies:** WP-03-01. Runs beside WP-03-02 (different files except the block: WP-03-03 appends its case
  after WP-03-02 lands, or hands the six lines to that builder).
- **Risk and rollback:** low.
- **Context and rule:** `rigs`; `gen_docs.gd` is `kit` ("references nothing outside itself; `tl arch` module-walls").

### WP-03-04: `guard`, and moves timed by their own frame data (M)

- **Goal:** a pack says `play_move(clip, windup, active, recovery)` and the rig's wind-up is reached early and held,
  the hit pose is on the first active frame, and the swing keeps its authored speed. A living fight stance exists.
- **Why:** F3, F4; T1, T2, T3.
- **Files and symbols:** `engine/rigs/biped/tl_rig_biped_fight.gd` (new clip `guard`);
  `engine/kernel/feel/clip_clock.gd` (new `static func phased(info: Dictionary, windup: int, active: int,
  recovery: int, start: int = 0) -> Array`); `engine/kernel/api/tl_biped.gd` (new `func play_move(clip: StringName,
  windup: int, active: int, recovery: int, blend: float = 0.1, start: int = 0) -> bool`, 3 lines beside `play_clip`
  at `:393-394`); `engine/kernel/runner/manifest.gd:7` (`KERNEL_API` 1.31 to 1.32); `engine/kernel/API.md` (a
  section after `:432`); new `engine/kernel/feel/move_clock_case.gd`; new
  `engine/tools/selftest.d/941-move-clock.sh`; `engine/rigs/RIGS.md` (a `guard` row in the "Biped clips" table and
  a sentence under "Fight clips"; the "Fight clips" table itself is held against `TIMING` by block 660, so no row
  goes there for a clip that is not in `TIMING`); `engine/rigs/review/fight_golden.txt` (append).
- **Approach, decisions made:**
  1. `guard`: loop, `upper` true, 180 frames. At t = 0 it equals `guard()` exactly. Life on top: chest pitch plus or
     minus 1.5 degrees on a 180-frame breath, both upper arms plus or minus 2 degrees in opposite phase, head yaw
     plus or minus 3 degrees on a 360-frame drift. No leg or hips motion in this package (WP-03-09 gives the stance
     its legs). The fists stay within 3 cm of `guard()`, so tells measured from the stance stay stable.
  2. `phased` builds a knot list from `clip_info` (a = `anticipation`, h = `hit`, b = `active`, n = `frames`):
     - `[0, 1.0]` (no dead start: the rig shows at least clip frame 1);
     - `[r, a]` with r = clamp(round(0.4 x windup), 3, 12): the wind-up key pose is reached early;
     - `[windup - s, a + 0.15]` with s = max(2, h - a): the pose keeps drifting slightly while it is held, then the
       swing takes the clip's own s frames;
     - `[windup, h]`: the hit pose on the first active frame;
     - `[windup + active, max(b, h + 0.01)]`; `[windup + active + recovery, n]`.
     Knots whose frames would not rise are dropped (a wind-up shorter than r + s degenerates to `[0,1],[windup,h]`).
     A clip with no phases returns `[]` (its own pace) and `play_move` returns false after playing it plainly.
     `start` over 0 joins the timeline at that move frame (a heavy that becomes the charged heavy mid wind-up): the
     list is shifted by `start` and begins with `[0, clip frame at start]`, the rule of
     `engine/packs/duel/scripts/feel.gd:158-172` moved into the kernel so no pack copies it.
  3. `play_move` asks the rig for `clip_info` when it has the method, builds the knots, and calls the existing
     `_Clock.play`. Hit-stop holds it like any timeline.
  4. The case `move_clock_case.gd` (two bipeds on a floor, ticked by hand as
     `engine/kernel/feel/clip_clock_case.gd:44-58`) checks, for `strike`, `strike_heavy`, `body_check` at
     (windup, active, recovery) = (18,4,16), (30,4,20), (46,5,28), (72,6,36), (14,6,24):
     `first`: a hand socket has moved 2 cm by tick 1; `hold`: the clip frame is within 0.2 of a from tick r to tick
     windup - s; `sync`: `clip_frame()` equals h at tick windup, within 0.01; `end`: back to locomotion one tick
     after windup + active + recovery; `same`: two runs agree; `knots_red`: the same assertions on Shield wall's and
     the duel's committed light maps report `sync` late by 6 and by 2 and `first` at tick 6 for the duel (if they do
     not, the case fails: the meter must see the old defect).
- **Do not:** change `strike` or any existing clip; remove `play_clip`; put pack names into the kernel (the fixtures
  live in the case file only); touch `tl_biped.gd` beyond the three lines (591 lines today).
- **Acceptance:** `bash engine/tools/selftest.sh rig.move` prints `PASS rig.move.first`, `PASS rig.move.hold`,
  `PASS rig.move.sync`, `PASS rig.move.end`, `PASS rig.move.same`, `PASS rig.move.knots_red (shield light late 6,
  duel light late 2, duel first change at tick 6)`; `bash engine/tools/selftest.sh rig.fight` still passes with the
  golden grown by the `guard` lines; `node devx/bin/tl.mjs arch` passes (API index fresh).
- **Red first:** `knots_red`.
- **Dependencies:** WP-03-01, WP-03-03.
- **Risk and rollback:** low to medium (new API, no default change). Rollback: revert; no pack uses it yet.
- **Context and rule:** `kernel` ("`engine/tools/selftest.sh` stays green; API additions update
  `engine/kernel/API.md`; `engine/JOURNAL.md` is the engine's history": add the journal entry) and `rigs`.

### WP-03-05: Shield wall plays its moves through `play_move` (M)

- **Goal:** Shield wall's stance is `guard`; light, chained light, heavy, charged and bash are timed by `play_move`;
  the swing is fast again; the pack's pop test is the probe's.
- **Why:** F3, F4, F7; T1, T2, T3, T5, T6.
- **Files and symbols:** `engine/packs/shield_wall/scripts/feel.gd` (`stance` at `:176-177`; new `move(f, clip,
  windup, active, recovery, blend)`; delete `held_anim`, `scaled_anim` at `:231-254` when unused);
  `scripts/fighter.gd` (`:306`, `:377`); `data/moves.json` (remove `anim` and `chain_anim` of `light`, `heavy`,
  `charged`, `bash`; keep `roll`, `dodge`, `tell`, `block`); `data/tuning.json:130-141` (the `rig` block);
  `scripts/probe.gd` (pop test); `tests/bot_gym.gd`, `tests/bot_scan_clips.gd`; `README.md` of the pack.
- **Approach, decisions made:**
  1. `stance` plays `guard` with a blend of 0.12 s (no timeline).
  2. A delayed blow (`hold_extra`) and a scaled one (`k`) become a longer or scaled `windup` passed to `move`. The
     charged heavy joining mid wind-up (`fighter.gd:306`, `start` = `mf`) passes `mf` as `play_move`'s `start`.
  3. Set `"params": {"motion": 2}` and delete the six old keys once WP-03-06 has landed; if it has not, keep the six
     keys but set `pose_rate` and `hips_rate` to 0 and accept that the gym's old pop test goes (next point).
  4. `probe.gd`: replace `pop_max` and `pops` by `TLRigProbe` `breaks` (transition discontinuities at 0.15 m) and
     report `speed_max`; keep `gap_min`, `shield_min`; move `foot_min`, `limb_dev`, `answers` to the probe.
     `tests/bot_gym.gd:94-99` reads the same keys from the new report.
  5. `tests/bot_scan_clips.gd` gains the T1 check: for each attack, the frame the clip reaches its hit frame minus
     the first `ACTIVE` frame is within 1.
- **Do not:** change `windup`, `active`, `recovery`, damage or any rule number (area 01 owns them; hashes of the
  rules must move only through the probe's fields); touch the duel; remove the HEAVY and OPEN tags (decision 4).
- **Acceptance:**
  - `bash engine/tools/tl.sh bot --pack=engine/packs/shield_wall --test=tests/bot_gym.gd` ends in a report with
    `"outcome":"passed"` and `gym: PASS`; `bash engine/tools/selftest.sh rig.optin.gym` passes.
  - `tests/bot_scan_clips.gd` passes with `hit_sync` 0 or 1 for light, heavy, charged, bash.
  - All 25 `tests/bot_contact_*.gd`, 12 `tests/bot_timeline_*.gd`, 6 `tests/bot_shield_*.gd`, `tests/bot_first30.gd`,
    `tests/bot_verbs.gd` pass (the timelines read states, not poses: `PROOF-G-shield.md:185-186`).
  - `node devx/bin/tl.mjs check --tier full --only packs,world` passes for `shield_wall` and world = alone holds.
    The inherited red `hockey invariants.many_budget` on a loaded machine is not this package's
    (`docs/shifts/2026-11-29-night/VERDICT.md:34-36`).
  - A windowed 30 s film of the newcomer stream as the lane made it (`PROOF-G-shield.md:359-362`) is committed with a
    stills sheet under `docs/plans/week-2026-12-01/media/03/`.
- **Red first:** on `main` the extended `bot_scan_clips.gd` fails with `hit_sync` 6, 6, 8.5 (run it once before the
  data change and paste the line into the ledger).
- **Dependencies:** WP-03-02, WP-03-04; WP-03-06 for point 3 (see the fallback).
- **Risk and rollback:** medium. The swing becomes fast and the pose in the hit-stop changes; the ladder is not
  re-run by this package (it reads rules, which do not change). Rollback: revert the pack commit; the rig keeps the
  old six params.
- **Context and rule:** `packs` ("every house game passes all verbs (`tl check --tier full --only packs`);
  `engine/packs/README.md`").

### WP-03-06: inertial transitions, the first half of `motion: 2` (M)

- **Goal:** a transition keeps the velocity of every bone and lets the new clip play at full weight from its first
  tick, so there is no pop and no hidden wind-up, without capping blends or rates.
- **Why:** F7; T2, T5.
- **Files and symbols:** `engine/rigs/tl_rigs.gd:13-22` (add `"motion": ["int", 1, 1, 2, "motion generation: 1 = as
  shipped; 2 = inertial transitions, hits sized by the stun, legs solved from planted feet (RIGS.md)"]`);
  `engine/rigs/tl_rig_node.gd` (`_start_blend` at `:97-100`, the blend step at `:169-172`, new `_prev` pose and
  offset state); `engine/rigs/tl_rig_biped.gd` (`_blend_of` at `:437-438`: under `motion` 2 return the asked blend
  with a floor of 6 frames and a ceiling of 12, `land` keeps 4); `engine/rigs/review/motion_case.gd` (the `motion` 2
  half of `pops`); `engine/rigs/RIGS.md` (a section "Motion 2").
- **Approach, decisions made:**
  1. Keep `_last` and add `_prev` (the pose before it). On a transition under `motion` 2 do not freeze `_from`.
     Evaluate the new target for this tick, and per bone store the offset rotation `d = last * target^-1` as axis
     and angle x0 (flip the axis so x0 is not negative), and the offset's rate v0 (the angle of
     `(last * prev^-1)` minus the target's own first-tick turn, projected on the axis; clamp v0 to at most 0 so
     the offset never grows). The hips offset is a vector with the same treatment per component.
  2. Each tick apply `target = offset(t) * target` and decay the angle with the inertialization polynomial (Bollo,
     GDC 2018), t in ticks, t1 = blend ticks, shortened to `-5 * x0 / v0` when v0 is below 0 and that is smaller:
     `a0 = max(0, (-8 * v0 * t1 - 20 * x0) / t1^2)`,
     `A = -(a0 * t1^2 + 6 * v0 * t1 + 12 * x0) / (2 * t1^5)`,
     `B = (3 * a0 * t1^2 + 16 * v0 * t1 + 30 * x0) / (2 * t1^4)`,
     `C = -(3 * a0 * t1^2 + 12 * v0 * t1 + 20 * x0) / (2 * t1^3)`,
     `x(t) = A t^5 + B t^4 + C t^3 + (a0 / 2) t^2 + v0 t + x0` for t under t1, else 0.
     These formulas were written from memory. Before using them add a unit check in `motion_case.gd` (`poly`): for
     three (x0, v0, t1) triples x(0) = x0, x'(0) = v0 and x(t1) = x'(t1) = x''(t1) = 0 within 1e-4. If the check
     fails, derive the quintic from those five conditions plus x''(0) = a0 and use that.
  3. The same mechanism covers a one-shot's end and, until WP-03-09, the `upper` handover (treat a crossing of
     0.8 m/s as a transition of 8 ticks).
  4. Under `motion` 2 the six old params are ignored; say so once with `push_warning` when one is set.
  5. The gait's arm swing reads a speed that changes by at most 9 m/s^2 (Half-court's own number,
     `engine/packs/half_court/scripts/view.gd:23`), kept in the rig under `motion` 2, so a start or a stop no longer
     snaps the arms (`PROOF-G-court.md:176-178`). The feet keep the real velocity (they are planted by it).
  6. The cel and clay figures write bones after the pose (`engine/rigs/biped/clay_rig.gd:62-90`, `_save_arm` at
     `:131-134`): take `_last` after `_post_pose`, as today.
- **Do not:** change anything under `motion` 1; add a param per behaviour (one key is the point); use `Time` or a
  delta; let the offset cross a hit-stop wrongly (the rig does not tick in a freeze, so t simply does not advance).
- **Acceptance:** `bash engine/tools/selftest.sh rig.motion` prints `PASS rig.motion.poly` and
  `PASS rig.motion.pops (motion 1: N breaks, largest at least 0.3 m; motion 2: 0 breaks, largest under 0.15 m,
  speed_max reported)`; `bash engine/tools/selftest.sh rig.fight` passes unchanged; `bash engine/tools/k.sh
  selftest` passes (it draws random valid params, so both values of `motion` run).
- **Red first:** the `motion` 1 half of `pops`.
- **Dependencies:** WP-03-01, WP-03-02. Runs beside WP-03-04 (no shared file but `RIGS.md`, different sections).
- **Risk and rollback:** medium (quaternion sign and axis cases; the three looks). Rollback: packs drop the key.
- **Context and rule:** `rigs`.

### WP-03-07: hits that read: the contact pose in the freeze, reactions as long as the stun (M)

- **Goal:** a struck biped shows its reaction's contact pose on the frame the hit-stop begins, keeps a reaction on
  screen for the whole stun, and steps back when it is pushed.
- **Why:** F6; T4.
- **Files and symbols:** `engine/kernel/api/tl_hit.gd` (`_react` at `:311-326`: pass `frames` for `hit_*` too, then
  call the rig's optional `_contact_pose()`; the same after the plays in `react` at `:47-50`);
  `engine/kernel/feel/hit_state.gd` (new `func push_velocity() -> Vector3`: the push's share of this frame times
  60, zero when no push runs); `engine/kernel/api/tl_biped.gd` (`_tick_rig` at `:581-588`: when `_feel` reports a
  push, `rig.set_param(&"push_v", local velocity)`, else leave it; at most 3 lines);
  `engine/rigs/biped/authored_hits.gd` (`size_clip` at `:115-131`, `_flinch` at `:134-154`);
  `engine/rigs/tl_rig_node.gd` (new `func _contact_pose() -> void`); new
  `engine/kernel/feel/contact_pose_case.gd`; new `engine/tools/selftest.d/942-contact-pose.sh`;
  `engine/kernel/API.md` (the hit-stop paragraph near `:395`); `engine/rigs/RIGS.md`.
- **Approach, decisions made (all rig behaviour only under `motion` 2):**
  1. `_contact_pose()`: advance the playing clip to its `key` frame (WP-03-03: 3 for `hit_*` and `block_stun` and
     `wall_splat`, 5 for the others), write that pose now with the inertial offset cleared, and leave `clip_t`
     there. The freeze then holds the contact pose; after it the clip runs on into its recovery.
  2. `hit_*` with `frames` over 0: length = max(18, frames); the snap still peaks at beat 3; the hold and the
     recovery scale with the length (as `reaction_poses.gd:105-110` does for its clips). With `frames` 30 or more
     (a stagger) add: the arms thrown wider by 1.3, a second smaller rock at 55 % of the length, the head lagging
     4 beats.
  3. While `push_v` is set and longer than 0.8 m/s the gait is stepped with velocity plus `push_v` (the legs
     backpedal under the `upper` flinch); clear `push_v` when the kernel stops sending it (the kernel sends a zero
     vector on the tick after the push ends).
  4. Under `motion` 1 the rig ignores `frames` for `hit_*`, `push_v` and `_contact_pose` (the method exists and
     returns at once), so the duel and every other pack draw as before.
  5. The case builds two walker-less bipeds with `rig_params` `{"motion": m}` for m = 1 and 2 and calls
     `TLHit.hit(a, b, true)` (heavy: stop 9, stun 40, push 0.6 m):
     `freeze`: on each of the 9 frozen frames the angle between the victim's Chest bone rotation and its rotation
     on the frame before the contact is at least 10 degrees (m = 2) and is 0 (m = 1);
     `length`: `b.clip_now()` begins with `hit_` on stun frames 1 to 39 (m = 2); it is `&""` from frame 25 (m = 1);
     `steps`: during the push a foot's stance flag goes false at least once (m = 2); never (m = 1);
     `two_sided`: the result dictionary of `TLHit.hit` is the same for m = 1 and m = 2 (no rule changed);
     `same`: two runs agree.
- **Do not:** change stop frames, stun frames, pushes or the shake (area 04 and the contact tables own them); move a
  body from the rig; add a state-hash input (`_down_text` and `hit_state.text` stay as they are).
- **Acceptance:** `bash engine/tools/selftest.sh rig.contact` prints `PASS rig.contact.freeze`,
  `PASS rig.contact.length`, `PASS rig.contact.steps`, `PASS rig.contact.two_sided`, `PASS rig.contact.same`;
  blocks 711 (`rig.react.`), 716 (clip clock), 720 (duel) still pass:
  `bash engine/tools/selftest.sh rig.react` and `bash engine/tools/selftest.sh duel.`; Shield wall's 25 contact
  bots pass (`one_sided_contacts` 0).
- **Red first:** the m = 1 halves of `freeze`, `length` and `steps`.
- **Dependencies:** WP-03-03, WP-03-06.
- **Risk and rollback:** medium (a clip that jumps to its key while another reaction is mid-way; a fall started in
  the same frame must win: call `_contact_pose` only from `_react` and `react`, never from `_fall`). Rollback:
  revert; `motion` 2 packs lose the contact pose only.
- **Context and rule:** `kernel` and `rigs`.

### WP-03-08: the clips Shield wall lacks (M: a rig half and a pack half)

- **Goal:** a parry, a posture break, a return cut for the chain and two rival tells have clips of their own, and
  Shield wall plays them.
- **Why:** F5; T3. The owner's R-0070: the animation is the message.
- **Files and symbols, rig half (a):** `engine/rigs/biped/tl_rig_biped_fight.gd` (`TIMING` rows and pose functions
  `parry`, `strike_back`, `tell_tap`, `tell_brace`; the file is 438 lines, keep it under 580);
  `engine/rigs/biped/reaction_poses.gd` (`FRAMES` gains `"broken": 90`, a pose pair `REEL` and `HANG`);
  `engine/rigs/RIGS.md` tables (the four `TIMING` clips get rows in "Fight clips", `broken` in "Reaction clips");
  `engine/rigs/review/fight_golden.txt` (append); `engine/rigs/review/fight_case.gd` (its header says "the eight
  fight clips": update the count it expects and the `HELD` list where a key pose must hold).
- **Pose briefs (decisions made; angles are the builder's, judged on a stills sheet at Shield wall's camera):**
  - `parry` (14 f, upper, returns; anticipation 0, active 2 to 6, hit 3, control 10): from guard the lead forearm
    whips out and up across the body to shoulder width outside the lead shoulder by f3 (a clear outward beat, the
    opposite direction to `block`, which pulls both forearms in), holds to f6, returns by f14.
  - `strike_back` (16 f, upper, returns; anticipation 3, active 6, hit 5, control 12): the mirror path of `strike`
    for the same hand: starts where `strike` follows through (fist past the left shoulder), cuts back across to the
    right at shoulder height, ends in guard. Chain hit 2 plays it, hit 3 plays `strike` again.
  - `tell_tap` (24 f, upper, returns): the Duelist raises the blade upright in front of the face and tips it
    forward twice (two taps at f8 and f16).
  - `tell_brace` (30 f, not upper, returns): the Wall plants wide, drops the hips 8 cm and rolls the lead shoulder
    forward behind the shield, then rises.
  - `broken` (reaction, sized by frames, returns to guard): from the contact key (arms flung low and apart, chest
    back, as `guard_broken` at its peak) he does not recover; he reels: knees soft, arms hanging, the head rolling
    once side to side over the length, the chest rocking 6 degrees at half the rate; the guard reforms only in the
    last 12 frames. It must read as "open" for the whole length.
- **Pack half (b):** `engine/packs/shield_wall/data/moves.json` (`tell.clip` per rival through
  `data/rivals.json`, a `parry` clip key), `data/contacts.json` (`poses.BROKEN.clip` = `broken`, no `anim`),
  `scripts/fighter.gd` (`_start_block`: a fresh press plays `parry` for the window `parry.from` to `parry.to` and
  settles into `block` when the key is still held; chain hit 2 uses `strike_back`), `scripts/contact.gd:361`.
- **Do not:** change the parry window, the chain rules or BROKEN's 90 frames; add text or a tag to make a pose read;
  reuse `cheer` or `taunt` for any of these.
- **Acceptance:** `bash engine/tools/selftest.sh rig.fight` and `rig.react` pass with the new rows (lengths, ends,
  determinism); `rig.move.tell` (block 941, extended here) prints for `tell_tap`, `tell_brace`, `parry`, `broken` a
  size of at least 0.35 body heights at Shield wall's camera; a stills sheet from
  `engine/rigs/review/move_lab.tscn` (`--mode=sheet --set=fight --only=parry,strike_back,tell_tap,tell_brace
  --cam=close --style=res://style/style_crisp.json`) is committed under `docs/plans/week-2026-12-01/media/03/`;
  Shield wall: `tests/bot_shield_parry.gd`, `tests/bot_contact_tell_puzzle.gd`, `tests/bot_timeline_*.gd` (12),
  `tests/bot_verbs.gd` pass.
- **Red first:** before the pack half, `git grep -c '"hit_front"' engine/packs/shield_wall/data/contacts.json`
  counts the BROKEN row; after it BROKEN names `broken`.
- **Dependencies:** WP-03-04 (phases), WP-03-05 (the pack on `play_move`), WP-03-07 (sized reactions).
- **Risk and rollback:** medium: five poses authored blind is the slowest work of the week; cut `tell_brace` first,
  then `strike_back`. Rollback: the pack half is data.
- **Context and rule:** `rigs`, then `packs`.

### WP-03-09: legs solved from planted feet, the second half of `motion: 2` (L)

- **Goal:** under `motion` 2 no clip puts a sole under the floor and no handover exists: an `upper` clip always
  stands on the gait in its own stance, and a full-body clip's feet are clamped to the floor by IK.
- **Why:** F7 (handover), F8; T5, T6.
- **Files and symbols:** `engine/rigs/biped/tl_rig_biped_gait.gd` (a stance: per-foot anchor offsets, foot yaws and
  a pelvis drop; `_foot_centre` at `:65-67`, `reset` at `:48-56`, `land` at `:202-219`, `legs_pose` at `:239-268`);
  `engine/rigs/tl_rig_node.gd` (the `upper` branch of `tick` at `:157-165`); `engine/rigs/tl_rig_biped.gd`
  (`_gait_pose` gains an optional pelvis delta; a `_floor_feet(pose)` step); `engine/rigs/review/motion_case.gd`
  (case `legs`); `engine/rigs/RIGS.md`.
- **Approach, decisions made:**
  1. A stance is derived, not typed: at clip registration evaluate an `upper` clip at t = 0, run forward kinematics
     on its legs once, and keep the two ankle positions, the two foot yaws and the hips height as that clip's
     stance (`guard` and every fight clip share the guard's; a pack clip with no leg bones has the gait's plain
     stance).
  2. While an `upper` clip plays under `motion` 2: legs and pelvis come from `gait.legs_pose` for the stance of
     that clip, at every speed. The clip gives the upper bones, and its pelvis is applied as a delta against its own
     t = 0 pose: `Hips` rotation delta added to the gait's, `_hips` delta as the `shift` and the `y_style` of
     `legs_pose`. A strike's weight shift therefore moves the pelvis over planted feet.
  3. A change of stance is not a teleport: the anchors move, `_foot_off` (`:60-62`) sees a foot more than 5 cm out
     of place and the gait takes its one or two settling steps.
  4. A clip that is not `upper` and whose controller says grounded keeps its authored legs, then `_floor_feet`:
     forward kinematics of each leg, and when the sole's lowest point is under the floor the ankle is raised to it
     and the leg is solved again with `_leg_ik` (`:224-234`). Never pull a foot down (a roll, a jump and a fall keep
     feet in the air). Falls and get-ups keep `hit_contacts.support` (they lie on hips, back and hands).
  5. `plant_soles` and `upper_blend` have no effect under `motion` 2.
  6. Cost rule: one `legs_pose` per tick. `_flinch` calls `rig._loco_pose()` itself
     (`authored_hits.gd:135`); under `motion` 2 it reuses the tick's gait pose instead of evaluating a second one.
- **Do not:** change the gait's tables or the feel of plain walking (`rig.feet_plant` must print the same means to
  two decimals); solve arms; touch `clay_motion.gd`.
- **Acceptance:** `bash engine/tools/selftest.sh rig.motion` prints `PASS rig.motion.legs (motion 2: sole_min at
  least -0.03 m in every fight and reaction clip, standing and at 2.6 m/s; 0 breaks at walk start and stop under
  block and strike; hips delta of strike within 1 cm of the authored shift)` and `PASS rig.motion.soles` with its
  `motion` 1 half still red-proving; `PASS rig.motion.cost (1 gait and 1 clip evaluation a tick)`;
  `bash engine/tools/selftest.sh rig.feet_plant` passes with unchanged figures; Shield wall's gym, first30 and
  contact bots pass.
- **Red first:** the `motion` 1 halves of `soles` and of the walk start under `block` (0.3 to 0.72 m,
  `PROOF-G-shield.md:144-147`).
- **Dependencies:** WP-03-06, WP-03-07.
- **Risk and rollback:** high for one session: it is the deepest change. If it is not green by the end of its day,
  land point 4 alone (the floor clamp) and keep the inertial handover of WP-03-06 for `upper` clips; record the
  rest as carried over. Rollback: an internal switch `_m2_legs` in the rig set false.
- **Context and rule:** `rigs`.

### WP-03-10: keyed clips as data, and Half-court on the shared driver (M + M + S)

**(a) `TLRigClips` (M, rigs).**
- **Goal:** a pack ships clips as JSON and the rig loads, checks and plays them; no pack carries a loader.
- **Why:** F9.3, F11 (d), F8.
- **Files:** new `engine/rigs/tl_rig_clips.gd` (`class_name TLRigClips`); `engine/rigs/review/move_lab.gd` (a
  `--clips=<json>` set for the stills sheet); new `engine/tools/selftest.d/943-rig-clips.sh` with a case in
  `motion_case.gd`.
- **Decisions:** `TLRigClips.validate(spec: Dictionary) -> PackedStringArray` and `TLRigClips.add(rig, id: String,
  spec: Dictionary) -> bool`. A spec: `{"keys": [[frame, {Bone: [x, y, z], "_hips": [x, y, z]}], ...], "from": f,
  "to": f, "segments": [[f, f], ...], "loop": bool, "upper": bool, "slow": k, "legs": "keys" | "gait"}`. Unknown
  keys, unknown bones and frames that do not rise are errors (house law); absent values are omitted. Interpolation:
  keys become quaternions at load and are slerped with a smoothstep per segment (the timing of
  `engine/packs/half_court/scripts/view.gd:183-204`). `"legs": "gait"` drops the leg bones and marks the clip so
  that under `motion` 2 a hips drop bends the knees over planted feet (WP-03-09 point 2). The loader accepts the
  shape of `engine/packs/half_court/data/clips.json` as it is, ignoring keys that start with `_` (the layout
  schema's comment rule, `contracts/KIT-RIG-STYLE.md:50-52`).
- **Acceptance:** `bash engine/tools/selftest.sh rig.clips` prints `PASS rig.clips.validate (3 bad specs refused
  with a readable error)`, `PASS rig.clips.play (a keyed clip plays its keys within 0.5 degrees at each key
  frame)`, `PASS rig.clips.legs (motion 2, legs gait: a 0.3 m hips drop keeps sole_min at least -0.03 m and bends
  both knees at least 30 degrees)`.
- **Red first:** `rig.clips.legs` runs the same clip with `"legs": "keys"` and straight legs and must find the sole
  under -0.1 m (the defect of `PROOF-G-court.md:172-173`).

**(b) Half-court adopts (M, packs).**
- **Goal:** the view builds `motion: 2` figures without satchels, loads its clips through `TLRigClips`, plays a clip
  for every verb, and holds no rig workaround.
- **Why:** F5, F7, F8, F9, F10; T2, T5, T6.
- **Files:** `engine/packs/half_court/scripts/view.gd` (`:13-23`, `:60-66`, `:146-204`, `:213-260`, `:275-322`,
  `:439-516`), `data/clips.json`, `tests/bot_gym_moves.gd`, `tests/bot_ball_scenes.gd`, the pack `README.md`.
- **Decisions:**
  1. `TLRigs.build("biped", {"mode": "walk", "motion": 2, "backpack": false, "seed": i, "colors": ...})`.
  2. `_teach` and `_sample` go; `TLRigClips.add` registers the same ten ids from the same rows.
  3. `upper_lock`, `told`, `lifted`, `GAIT_ACCEL`, `gait_v` and the 0.7 / 0.3 m/s gait gate go; the view tells the
     rig the sim's velocity. If WP-03-09 did not land in full, keep `lifted` and say so in the README.
  4. Clip rows (presentation only; the sim is not touched): `call` plays `hc_call` when the `call` event arrives
     (read `sim.events` as `_rim_and_events` does); the pump fake plays `jump_shot` frames 0 to 20 and back
     (`fake_peak`); a `dunk` clip of its own is keyed in `data/clips.json` (gather low, one arm drawn back high by
     frame 10, the slam down through the rim at the sim's dunk frame, a 6-frame hang, the drop); a defender within
     3 m of the carrier plays a new looping upper clip `guard_d` (elbows out, hands wide at chest height) over the
     gait; a made basket plays the rig's `cheer` for 40 frames on the scorer; the jump's touch-down plays the rig's
     `land`. Remove the four dead clips and the dead `_builds` and `_teach` blocks from `data/clips.json`, or use
     `_builds` in (c).
  5. `_checks`: foot, limb and pop tests come from one `TLRigProbe` per figure; `overlap` stays in the view.
- **Do not:** change `sim.gd`, `sim_ball.gd`, `brain.gd` or `data/tuning.json` rules (area 01 and 05); change the
  camera (area 04).
- **Acceptance:** `tests/bot_gym_moves.gd` passes with a new row "call: a pose within 2 frames";
  `tests/bot_ball_scenes.gd`, `tests/bot_contact_timelines.gd`, `tests/bot_match_auto.gd`,
  `tests/bot_match_rules.gd` pass with 0 breaks and `sole_min` at least -0.03 m;
  `git grep -c "upper_lock\|GAIT_ACCEL\|_teach\|_sample" engine/packs/half_court/scripts/view.gd` prints 0;
  `wc -l` of the view is under 400; `node devx/bin/tl.mjs check --tier full --only packs,world` passes for
  `half_court`; a 30 s windowed film and a stills sheet are committed under `docs/plans/week-2026-12-01/media/03/`.
- **Red first:** on `main` the new gym row fails ("call: no pose change in 30 frames").

**(c) Six figures a person can tell apart (S, packs).**
- **Goal:** each of the six players has a build of his own: height, hair colour, one piece of headwear.
- **Why:** F10 (`recoloured_rivals`).
- **Files:** `engine/packs/half_court/scripts/view.gd` (the build loop), `data/clips.json` or a new
  `data/builds.json`.
- **Decisions:** per player: `scale` between 0.88 and 1.06 around the pack's 0.95 (Crane tallest, Pip shortest),
  `colors.hair` from three palette keys, and one kit-primitive part on the `head` socket where the old `_builds`
  named one (a cap, a headband), made with `TLBodies.make` as the duel's `gen/arms.gd` makes gear. The sim's body
  radius and reach do not change (drawing only). Uniform scale only: a non-uniform scale shears a skinned limb and
  trips the pack's own `bone_scale` test (`view.gd:454-455`).
- **Acceptance:** `tests/bot_match_auto.gd` passes (0 `bone_scale`); a still of the six at tip-off is committed
  beside `docs/shifts/2026-11-29-night/lanes/G-court/stills/match_start_f60.jpg` for the owner's eye.
- **Dependencies for (a) to (c):** WP-03-06; WP-03-09 for the full effect of `"legs": "gait"`; (b) needs (a).
- **Risk and rollback:** (a) low; (b) medium (the view is the pack's whole drawing; land it in two commits: loader
  and clips first, deletions second); (c) low. Rollback: revert the pack commits.
- **Context and rule:** (a) `rigs` and `engine-tools`; (b), (c) `packs`.

### WP-03-11: the walker's feet follow the slope (M, stretch)

- **Goal:** on walkable slopes of the Home and of Timber Run both soles sit on the ground.
- **Why:** F12. Opt-in by a runtime param, so packs on flat floors are untouched.
- **Files and symbols:** `engine/rigs/biped/tl_rig_biped_gait.gd` (a ground plane: `_foot_stance` at `:92-98`, the
  swing's landing height at `:179` and `:194-195`, `_ankle_floor`); `engine/rigs/tl_rig_biped.gd` (`_param_changed`:
  `ground_normal`); `engine/kernel/api/tl_biped.gd` (`_walker_tick`: one line sending
  `basis.inverse() * _walker.ground_n` while the mode is `ground`); `engine/kernel/world/visitor.gd:366` (one line;
  the file is at 599 of 600, see section 6); new `engine/tools/selftest.d/944-rig-slope.sh` with a case in
  `motion_case.gd`.
- **Decisions:** the param is a unit normal in the rig's space, `null` or UP = flat (bit for bit as today). A foot's
  floor height is the plane's height at its anchor; the boot pitches and rolls to the plane; the pelvis stays as
  high as both legs reach (the existing rule). Clamp the plane to 35 degrees.
- **Acceptance:** `bash engine/tools/selftest.sh rig.slope` prints `PASS rig.slope.feet (15 and 25 degrees, up, down
  and across: each planted sole within 0.02 m of the plane; flat: the same poses as without the param)`;
  `bash engine/tools/selftest.sh rig.feet_plant` unchanged; `bash engine/tools/selftest.sh walker.` and `home.walk`
  pass; `node devx/bin/tl.mjs check --tier full --only world` passes.
- **Red first:** the case run without the param finds a sole at least 0.08 m off the 25-degree plane.
- **Dependencies:** WP-03-09 (same file). **Risk:** medium (stairs and block edges are not planes; the clamp and the
  `ground` mode guard limit it). **Rollback:** the kernel stops sending the param.
- **Context and rule:** `rigs` and `kernel`.

### WP-03-12: figures stop moving in unison (S)

- **Goal:** two bipeds with different `seed` values breathe, glance and blink out of phase.
- **Why:** F10. `seed` is declared and unused (`engine/rigs/tl_rigs.gd:14`).
- **Files:** `engine/rigs/tl_rig_biped.gd` (`_loco_pose` at `:236-237`, the blink at `:272-275`),
  `engine/rigs/biped/clay_rig.gd:69` (the pocket beat), `engine/rigs/tl_rigs.gd:14` (the doc text).
- **Decisions:** an offset in frames `(seed - 1) * 37 mod 240` added to the idle clock and `(seed - 1) * 53 mod 204`
  to the blink. Seed 1, the default, gives 0: every existing rig is unchanged.
- **Acceptance:** `bash engine/tools/selftest.sh rig.fight.golden` unchanged; a case `rig.motion.seed` in block 940
  prints `PASS rig.motion.seed (seed 1 = main's poses; seeds 2 and 3 differ from it and from each other at frame
  100)`.
- **Dependencies:** WP-03-01. **Risk:** low. **Context and rule:** `rigs`.

### WP-03-13: the duel on `guard` and `play_move` (S, only after decision 2)

- **Goal:** the Foreman's melee house game stops teaching hand-made knot maps.
- **Why:** F3 (the duel's light has 5 dead frames and a hit pose 2 frames late); the Foreman's template describes the
  duel's `moves.json` to builders, map included (`foreman/src/templates.ts:204`).
- **Files:** `engine/packs/duel/scripts/feel.gd`, `scripts/fighter.gd:285`, `:356`, `data/moves.json`.
- **Approach:** the same three steps as WP-03-05 points 1 and 2; `motion` stays 1 (no other change to the duel).
- **Acceptance:** the duel's 46 tests pass (`bash engine/tools/selftest.sh duel.` and the packs gate); state hashes
  are compared with a baseline taken before the change and any that moved are listed with the reason (the duel puts
  no pose in its state, so none should).
- **Do not:** start it without the owner's word (ruling of 22 Nov: "Keep duel as is, we will return there later").
- **Context and rule:** `packs`.

## 5. Day-by-day schedule

Two builders (A and B) in separate worktrees unless a line says serial. A third builder can take the rows marked C.

| Day | Packages | Parallel or serial | End-of-day check |
|---|---|---|---|
| 1 | WP-03-01 first (A, 2 h). Then WP-03-02 (A) and WP-03-03 (B). C: WP-03-12. | 01 is serial before all. 02 and 03 are parallel (03 appends its case to block 940 after 02 lands). | `bash engine/tools/selftest.sh rig.` no FAIL; `bash engine/tools/k.sh selftest` no FAIL; `node devx/bin/tl.mjs check --tier fast`; the ledger holds the T1, T3, T5 baselines |
| 2 | WP-03-04 (A), WP-03-06 (B) | parallel (no shared file but `RIGS.md`, different sections) | `selftest.sh rig.move`, `rig.motion`, `rig.fight` green; fast tier |
| 3 | WP-03-05 (A), WP-03-07 (B) | parallel (pack against kernel and rig) | Shield wall: gym, scan, first30, 25 contact, 12 timeline bots green; `selftest.sh rig.contact`; `node devx/bin/tl.mjs check --tier full --only packs,world` on a quiet machine |
| **cut line** | **If only three days happen, this ships:** the probe, the catalogue, `guard`, `play_move`, inertial transitions, contact poses and sized reactions, all in Shield wall. Half-court is untouched and still runs on `motion` 1. | | |
| 4 | WP-03-09 (A, the whole day), WP-03-10a (B) | parallel (gait and node against a new file) | `selftest.sh rig.motion` (legs, cost), `rig.clips`, `rig.feet_plant` unchanged; Shield wall bots re-run |
| 5 | WP-03-08a then 08b (A), WP-03-10b (B) | parallel (rig fight files and Shield wall against Half-court) | `selftest.sh rig.fight`, `rig.react`; both packs' bots; packs and world gate |
| 6 | WP-03-10c (B), WP-03-11 (A, stretch), WP-03-13 (C or B, only with the owner's word) | parallel | `selftest.sh rig.slope`, `walker.`, `home.walk`; packs and world gate |
| 7 | Integration (serial, one builder): merge order 01, 02, 03, 12, 04, 06, 07, 05, 09, 10a, 08, 10b, 10c, 11; `bash engine/tools/k.sh docs`; `node devx/bin/tl.mjs arch --index`; `node devx/bin/tl.mjs check --tier full`; films; handoff | serial | full gate green (found = completed on every step; an inherited `hockey invariants.many_budget` red is named, not hidden); the handoff below is written |

Day 7 handoff, written to `docs/plans/week-2026-12-01/03-animation-rigs-handoff.md`:

1. The six targets with their final readings beside the baselines, each with the command that printed it.
2. Before and after films of the same newcomer key stream, 30 s each, for Shield wall and Half-court, and stills
   sheets of every new clip at the pack's camera. The "before" is `main` at `e58344b0`.
3. What did not land and why; which packs set `motion: 2`; every state hash that moved, by pack and cause.
4. The asks to the owner (section 7) restated with what was built for each.
5. No sentence saying the figures move well. That is the owner's to say.

## 6. Cross-area dependencies and collisions

| Area | Files or symbols both plans may touch | What this plan needs |
|---|---|---|
| 01 game-design | `engine/packs/shield_wall/data/moves.json`, `data/contacts.json`, `data/tuning.json`; `engine/packs/half_court/data/tuning.json` | 01 may retune `windup`, `active`, `recovery` freely: after WP-03-05 they drive the animation with no map to redo. 01 should not edit the `anim` arrays (they are deleted on Day 3) or the `rig` block of `tuning.json`. If 01 changes verbs (adds, removes), tell this plan which clip each names. |
| 04 feel-audio | `engine/kernel/api/tl_hit.gd` (`_react`, `react`), `engine/kernel/feel/hit_state.gd`, cameras | WP-03-07 adds one call after the clip plays and one accessor. 04 owns stop frames, the shake, sounds and the camera. Ordering: 04's edits to `_react` land before Day 3 or after Day 3, not during. If 04 moves the play cameras, T3's `view` vectors are re-read from the tuning files (no code change). |
| 05 bot-ai | none in code | bots read states, not poses. Shield wall's pilot is not touched. |
| 06 code-quality | `engine/packs/shield_wall/scripts/feel.gd`, `fighter.gd`, `probe.gd`; `engine/packs/half_court/scripts/view.gd`; selftest block numbers | If 06 de-duplicates the duel and Shield wall melee cores or splits `view.gd`, do it before Day 3 or after Day 5. Blocks 940 to 945 are taken here. Two packs hash pose-derived values through `_pack_state` (F13): 06 should decide whether probe output belongs in the hashed state; this plan only moves those hashes and lists them. |
| 07 performance | pack frame budgets; `perf/` | `motion: 2` holds to one gait and one clip evaluation a tick (WP-03-09). 07 reads the p50 of both packs on a quiet machine on Day 7; a rise over 15 % is a finding for this plan. |
| 08 world-sandbox | `engine/kernel/world/visitor.gd` (599 of 600 lines), `engine/kernel/world/terrain/world_body.gd` | WP-03-11 needs exactly one line in `visitor.gd`. If 08 needs lines there too, 08 frees them first or takes the line into its own package. |
| 09 foreman-pipeline | `engine/rigs/RIGS.md` (builders' reference, `foreman/src/reference.ts:35`); `foreman/src/templates.ts:204` | After WP-03-03 the generated clip table is the catalogue a design step can check a verb's clip against (slop id `borrowed_clips`). After WP-03-13 the template's sentence about the frame map is stale. Both are 09's edits. |
| 10 designer-ux | HUD tags over fighters (`TLHud.add_tag`), the key legend | Decision 4. No code collision. |
| 02 graphics | `engine/rigs/biped/cel_biped.gd`, `clay_biped.gd`, `clay_form.gd` (the sculpt), `engine/rigs/tl_rigs.gd` `_mark_body` | This plan does not touch the sculpt or materials. If 02 changes figure proportions, the stance derived in WP-03-09 follows by itself; the golden hashes of block 660 are 02's to regenerate. |

## 7. Owner decisions needed

1. **When does `motion: 2` become the default for every biped (the Home visitor, Timber Run, Create-built games)?**
   Recommendation: after you have looked at Shield wall and Half-court on it and said yes; until then it is opt-in,
   as the Director ruled for the six fight params on 29 Nov. Without an answer: opt-in only, two packs.
2. **May the duel take `guard` and `play_move` this week (WP-03-13)?** You said on 22 Nov to keep the duel and return
   later. Recommendation: yes, as a mechanical port with no rule change, because the Foreman's melee template reads
   the duel and will otherwise keep teaching hand-made frame maps. Without an answer: the duel is not touched.
3. **Do you play the six games on build 20147ee before these changes reach an exe?** Recommendation: yes; judge the
   night's work as it landed, and judge the new motion separately on the Day 7 films. Without an answer: pack
   changes merge to `main` as they pass; nobody re-exports the exe from this plan.
4. **Tags over fighters' heads (HEAVY, OPEN, BASH).** Your ruling R-0070 says the animation is the whole message.
   Recommendation: keep the tags this week, film Shield wall with and without them on Day 7, and you pick. Without an
   answer: the tags stay.
5. **Authored animation for the biped (Blender or captured clips, as the skater has).** The contract says code only
   (`contracts/KIT-RIG-STYLE.md:9`). Recommendation: not this week; decide after seeing what code-keyed poses reach
   with the new timing and transitions. Without an answer: code and keyed JSON only.
6. **A contract line for the new seam** (`motion`, `clip_info`, `play_move`, keyed clips). `contracts/KIT-RIG-STYLE.md`
   was last amended on 11 Nov and names none of the params added since. Recommendation: the Director amends it once
   after Day 7 from the generated table. Without an answer: `RIGS.md` and `API.md` carry it, as for every param since.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was run.** No Godot, no gate, no bot. Every defect figure is quoted from a lane's proof, computed from
  committed data, or read from code. The three "late by" figures of F3 assume the first `ACTIVE` frame is frame
  `windup`; WP-03-05's red-first run confirms or corrects them.
- **I looked at stills, not at motion.** The committed `.mp4` clips were not opened (the tools read images only).
  Judgements about how motion looks rest on stills sheets, pose code and the lanes' measurements.
- **Inferred, not verified:** the feet sliding during a push-back (F6), the walker's feet on slopes (F12), the
  16-frame idle tail of a stagger (F6; it follows from two constants and `fighter.gd:545`).
- **The inertialization formulas are from memory.** WP-03-06 carries a check that fails if they are wrong and says
  what to derive instead.
- **Posing blind.** WP-03-08 and the dunk of WP-03-10b ask a builder to type key poses and judge them on a stills
  sheet. That loop is slow; those packages are the likeliest to slip, and they sit below the cut line.
- **Three looks, one skeleton.** The cel and clay figures write bones after the pose (grip IK, pocket idle, collar
  lag). Their interplay with inertial offsets and solved legs was read, not tried.
- **Cost.** The GDScript cost of `motion: 2` is unknown. The rule of one gait and one clip evaluation a tick bounds
  it; only a quiet-machine read on Day 7 measures it.
- **Hashes will move** for Shield wall and Half-court (they hash pose-derived values). No test pins them, world =
  alone compares like with like, but any external record of their hashes goes stale.
- **Not evaluated:** the old `hockey` pack's skating biped; the motion of the robot, the karts and the planes beyond
  reading their headers; the skater beyond its documentation and gates; hand and ball sync in Half-court's dribble
  and shot; the `bot` and `vehicle` rigs; the kit's crowd figures; what other planners will propose for the same
  files beyond section 6; `tl ledger` and `tl cards` output (not needed for this area).
- **One judgement call to flag.** This plan replaces a meter that the last shift met (0 pops at 0.3 m a frame) with
  one that allows fast authored motion and forbids breaks. A reader who holds the old meter will see Shield wall's
  `speed_max` rise. That is intended: T1 asks for a 3-frame swing.
