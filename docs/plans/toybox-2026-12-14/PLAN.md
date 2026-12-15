# The Toybox, built: plan of 14 Dec 2026

Branch `toybox`, cut from `main` at 4a9dce0d, worktree `.claude/worktrees/toybox`. The owner's verdict picked A/1 items 1, 2,
3, 5, 6, 8, 9 ("The Toybox") and B/1 items 1, 4, 5, 8 ("After these ten, everything you build pushes back"); this file is
how they are built. Brief: `C:/t/tl3-build/BRIEF.md`. A fresh session resumes from the progress table.

## Progress

| # | Item | Status | Commits | Evidence |
|---|---|---|---|---|
| A2 + B8 | Every touch lands + Building has weight (fused: the touch answer) | done | e6c71868 | block 790: 8/8 (first picture 0 f, first sound 2 f; drag steps 0-2-4-5-7-9-11-12-0; build.json equal on/off); 752 753 754 756 773 774 803 green; media/a2-place-before.jpg, a2-place-after.jpg |
| A8 | The ghost builds itself | done | 690521f1 | block 792: 5/5 (first course on the ghost's frame, crate hidden until 76, 180 tris = the whole ghost by 90; Enter on reveal frames 1, 10 (key), 100 give one content hash; a 4,000-op answer all shown by frame 70; Esc on frame 30 leaves build.json and edits.jsonl byte-equal); 756 757 759 765 785 786 787 788 790 green; media/a8-reveal-before.jpg, a8-reveal-after.jpg (the windowed Home, a fake-adapter answer of 180 blocks) |
| A5 | The Home has a voice | done | e6c71868 (the voice's door), 8af390c1 | block 793: 7/7 (dusk walk to the village river: 6 distinct cues, longest silence 74 f; a step every 24.0 f at a walk (23.8 expected), 16.0 at a run (15.8); water bed never falls on the way in, -8 dB at the edge; birds and crickets at dusk, only birds at noon, only crickets at midnight; build mode ducks 8 dB, a game on stage silences every bed and the steps); 722 750 751 753 772 773 774 776 790 792 803 green; media/a5-dusk-walk-to-river.mp4 (windowed Home, movie writer, sound: mean -17.5 dB) |
| A1 + B1 | Toys that roll + Loose things (fused: loose things) | done | 55a9f528 (contract), 0d3c5173 | block 805: 8/8 (a ball kicked 12.3 m on, 3 knocks heard; a ball rolled into a goal zone fires `enter by: toy kind: ball` on frame 150 in two fresh worlds, the ball's transform equal to the bit; a `kind: cone` rule does not fire; R and build mode put every thing home within 0.0000 m, asleep; 80 balls woken: 64 awake, the 16 stillest slept; `rules_check` refuses 9 bad `by`/`kind`/`reset` forms); 752-756 773-775 785 788 790-794 799 803: 123/123; media/a1-kick-into-goal.mp4 (the windowed Home: the walker kicks a ball into a goal zone, "Goal!", every thing back) |
| A9 | Pick it up | done | a9d2645f | block 806: 6/6 (walking up to a sign the prompt reads "pick up sign", E takes it, his pace x0.80; E two cells on sets it down as ONE batch [lift, put], one undo puts it back; a block in the cell ahead: the ghost says "occupied (a block at 0, 0, 10)", E keeps it and says why, no batch; E in a use zone fires the rule, nothing picked up; a ball thrown with Q lands 16.7 m off, one let go with E 0.8 m; the throw the same to the bit twice); 751 753 756 774 775 790 791 799 803 805: 73/73; media/a9-carry-a-sign.mp4 (pick up a sign, the ghost red over a crate then blue, set it down) |
| B5 | The river carries | done | 4cc9a662, ca2bb4c0 | block 807: 4/4 (a 1 m crate (473 kg) dropped in the village river splashes once, floats 44 % under and drifts 2.5 m downstream in 300 frames; the same drop again lands on the same transform to the bit; a 0.45 kg ball dropped in a village pond rides 0.4 % under, its centre 0.30 m over the level, 0.17 m from where it fell; a ball on the bank feels no force); 805 806 803 793 green. The water force first hopped a light ball off the pond (damping 1.5 per 60 Hz step): the vertical damping is now implicit and the lift capped at 3 g; a thing in water may not sleep until 120 frames dry. Filming it (ca2bb4c0): a beach ball let go mid-river stayed put (the drag acted by its 0.4 % share alone): the drag now acts by at least 0.35 of it while wet, and a pond is still where the river runs into it; 807 is 5/5 with `ball` (a ball in the river carried 2.6 m downstream in 300 frames; the pond ball 0.00 m); media/b5-ball-goes-with-the-river.mp4 |
| B4 | Knock it down, put it back | done | 0d3c5173 (loose/rubble.gd with the pool), cefc7b3c (contract), d3d88fb5, ca2bb4c0 | block 808: 4/4 (`rules_check` takes `loosen` with a zone and refuses it without; a ball kicked into a 3 x 3 x 5 stone tower's zone (`enter by: toy` -> `loosen`) brings it down 156 frames after he set off: 45 bodies, 16 off their cells, all asleep at the end, 46 awake at most (the cap shared with the ball), 10 stone knocks; R puts every block back: no rubble body, no mask, the content hash and both section meshes' hashes as before the fall; the fall again in a fresh world: loosened as many frames after he set off, every block at the same place to the bit); 773-775 785 790 791 803 805-807 809: 75/75. Filming it (ca2bb4c0): the tower leaned and stood (1.6 m/s on the top only, 2 t a block); now 3.2 m/s at the top and a fifth at the bottom, tipping outward: 42 of 45 off their cells, 24 knocks; media/b4-strike-and-back.mp4 (a ball kicked into the tower, "Strike!", R puts it back). The Skittles preset is not built (cut: see the report) |
| A3 | Builds that move | done | bf791945 (contract), 72db7d70 | block 809: 6/6 (`rules_check` takes move, turn, home and refuses 7 bad forms; the walker steps on a 3 x 3 slab flush with the floor, `enter: move by [0, 6, 0]` carries him 6.00 m up in 91 ridden frames and he walks off onto the ledge at 6.00 m; the same lift in a fresh world reaches the top 49 frames after he stood on it both times, his feet equal to the bit; build mode on: no mover, no mask, the content hash as before; a press set off as he walks under it holds 131 frames with its bottom at 1.87 m over his 1.80 m head, and comes down once he walks off; a drawbridge turns -90 degrees round its hinge, its top block at (10.5, 0.5, -3.5), drawn and collided there, a second E sends it home); 772-775 777 785 788-791 794 799 803 805 806: 100/100; media/a3-lift-ride.mp4 (step on the pad, ride 6 m up, walk off onto the ledge). Built before B4 (B4's rules wiring sits on A3's) |
| A6 | Neighbours use your build | done | 803f0690 | block 810: 4/4 (a Start pad, a one-block wall, a Checkpoint, a second wall, a Finish flag: the rules' run read as a route of three waypoints; six residents set off 150 frames apart, at most 3 at once, newcomer, regular, sharp in turn, each through its TLHand profile (reaction, overshoot, lapses, aim error), and all 6 finish on this short course: best 319 frames newcomer, 289 regular, 269 sharp; the sign reads "tried 6 · newcomer 2 of 2 · regular 2 of 2 · sharp 2 of 2 · best 4.5 s"; the visitor's own run never started; the same tally and times in a fresh world; build mode on: no resident walking, no figure left); 751 753 774 776 790 791 793 799 803 805-809: 92/92; media/a6-residents-try-the-run.mp4, a6-residents-sign.jpg ("tried 6 · newcomer 2 of 2 · regular 2 of 2 · sharp 1 of 2 · best 1.9 s" in the windowed Home). The tally lives for the visit (no residents.json, no finish-card line: cut, see the report) |

Full tier runs: after third 1 (A2, B8, A8, A5), after third 2 (A1, B1, A9, B5), at the end (B4, A3, A6).

Full tier, third 1 (14 Dec 14:42-16:35, head 8af390c1): **FAIL**, recorded as such. kernel.selftest 1064 of 1064 run, 3 failed:
`home.slope.door` (798) was a regression of the touch answer (a placed block's mask hid it from the collider for 9 frames, so
the cursor's ray went through a new wall): fixed in 2b0d0a1d, 798 797 790 753 and 14 more Home blocks green after it.
`rink.recipe.one_tree` (804) and `rink.playtester_seat` (800): the worktree lacked the rink build inputs and the t5 core
(gitignored, built in the main checkout); copied into the worktree's `.tl` and `engine/cores/rink/bin` for the next run.
`item.selftest` and `ui.selftest` could not run (they need the marble job in `site/`, main checkout only). Every other step
passed: packs 270 of 270 verb runs, every hash as recorded; world 16 of 16 games hash as alone; foreman.test 604/604.

Full tier, third 2 (14 Dec 16:50-18:44, head 4cc9a662): **FAIL**, recorded as such. kernel.selftest 1082 of 1082 run, 2
failed: `feel.pushbox_invariants` (713, the pushbox example's invariants verb: exit 1 with no detail in the shard log; 4 of 4
green run alone right after, and nothing on this branch is in its path: the branch's only runner change is visit.gd's R action
and pace factor, which a pack's verbs do not load) and `rink.playtester_seat` (800: it needs `rinkcli-thirdjam.exe`, which is
built nowhere on this machine, the main checkout included; not built here: a native build is outside this scope and the
machine's CPU limit). `item.selftest` and `ui.selftest` could not run (marble job, main checkout only). Every other step
passed: packs 270 of 270 verb runs, every hash as recorded; world 16 of 16 games hash as alone; foreman.test 604/604; kit
129/129; seeds 39/39; perf 2/2; devx 356/356.

Full tier, third 3, at the end (14 Dec 19:16-21:04, head c785cb19, after A3, B4, A6, the filming fixes and the media):
**FAIL**, recorded as such. Started by the build session 23 s after c785cb19 landed and read by the resume session; the tree
stayed clean at c785cb19 throughout, one Godot process at a time. kernel.selftest 1097 of 1097 run (1082 + 808's 4, 809's 6,
810-home-residents' 4, 807's `ball`; shards 779 s, 1254 s, 729 s, 639 s), 1 failed: `rink.playtester_seat` (800: it needs
`rinkcli-thirdjam.exe`, built nowhere on this machine, as in third 2). `perf` could not run: the machine was busy with other
sessions' work (use 63 %, probe 0.989: measured, not judged, not recorded); run alone at 21:10 (`tl check --tier full --only
perf`) it was busy again (use 75 %; several `rustc` and `node` processes not ours): not run, never a pass. `item.selftest`
and `ui.selftest` could not run (marble job, main checkout only). Every other step passed: arch 15/15, assets 4/4, cards 3/3,
devx 356/356, foreman.typecheck, foreman.test 604/604, kit 129/129, lineage 4/4, packs 270 of 270 verb runs with every hash
as recorded, seeds 39/39, world 16 of 16 games hash as alone. No failure was caused by this branch and none was a flake:
nothing fixed, nothing loosened. Noise, not a failure: in shard 1, block 801's focus-thief window (a throwaway Godot project
the case opens over the rink window) printed a segfault on stderr; its case `window.scripted_focus` passed (5179 of 5179
samples equal). The final report is `REPORT.md` beside this file.

## What the Home already has (read on 14 Dec, this worktree)

- Build mode (`engine/kernel/world/build/build_mode.gd`) ticks once per physics frame at priority 150000: tools, `build.step()`,
  then the rules (`rules_play.gd`, which reads E from the visit's TLInput). The visitor steps at 100000 (`visitor.gd`,
  599 lines: at the size cap, so new behaviour goes into new files).
- The visitor's space (`terrain/world_space.gd`) is a PhysicsServer3D space (Jolt), active, holding static bodies on layer 1;
  the walker is a kinematic capsule on layer 2 (mask 1) moved by `world_body.gd` with test_motion.
- Pieces (`pieces_layer.gd`, `piece_draw.gd`, `piece_catalog.gd`): 17 kit parts, static, drawn as MultiMeshes; `crate` is a
  node whose own bodies are freed. Kit parts `ball` and `cone` exist (`engine/kits/tl_kit.gd`) but are not in the catalogue.
- Sound: `TLAudio` plays only inside a pack (no context: nothing plays), so the Home is silent. The bank
  (`kernel/feel/sound_bank.gd`, `kernel/data/sounds.json`) has material hits, `break`, `step`, `wind` (a synth loop), `ui_ok`,
  `sting_win`, `score`; `TLSound.TLSoundNode` is the player a pack gets.
- Rules (M6): `rules_check.gd` (shapes), `rules_run.gd` (pure runtime, `step(frame, feet_cell, use_down)`), facade
  `play_facade.gd`, doors `play_doors.gd` (the blocks layer's mask + a sliding copy meshed by `block_mesh.gd`).
- The command bar's answer is shown by `tools/command_tool.gd` `_show` (one `preview_mesh.gd` for the blocks, a node per other
  layer), accepted by `accept()` as one batch.
- The fast tier runs no Godot; the Home's cases are selftest blocks (`engine/tools/selftest.d/7xx-home-*.sh`) that run in the
  full tier's `kernel.selftest`, and alone with `bash engine/tools/selftest.sh --block=<file>`.

## How the overlaps fuse (one system, one owner each)

1. **Loose things** = A/1 #1 *Toys that roll* + B/1 #1 *Loose things*, and it is also the body pool of B/1 #4 *Knock it down*
   (rubble), the force field of B/1 #5 *The river carries* (buoyancy and flow act on loose bodies) and the held thing of A/1 #9
   *Pick it up*. Owner: `engine/kernel/world/build/loose/loose.gd` (one pool of bodies in the visitor's space, one awake cap,
   one reset law). Data model from A/1 (cheaper, no contract break): **a toy is a piece of a loose kind**, placed with the
   existing `put` op; no new op, no new layer, no new save version (B/1's `thing`/`unthing` layer and `tl.build/5` are not
   built). B/1's kinds list and its laws are kept: saved pose at every visit start, at most 64 awake, the longest-still slept
   first past the cap, out of bounds goes home, R puts everything back.
2. **The touch answer** = A/1 #2 *Every touch lands* + B/1 #8 *Building has weight*. Owner:
   `engine/kernel/world/build/touch_answer.gd`, one table of answers (place, remove, put, lift, accept, land, hit). From A/1:
   the drop of the last 25 cm, the Home ledger (`first_answer` <= 2 frames). From B/1: the pop curve 0.6 -> 1.12 -> 1.0 over 9
   frames, the dust at the foot, a drag climbing a major scale. Sound for every answer goes through the Home's one voice (3).
3. **The Home's voice** = A/1 #5, and the "door from the Home to the sound bank" B/1 #8 asks for. Owner:
   `engine/kernel/world/home/home_voice.gd`: the one sound node of the Home; touch answers, loose things' hits, steps, beds and
   run events all call it.
4. **The ghost builds itself** (A/1 #8) and B/1 #8's "an accepted ghost assembles bottom-up": one reveal, before accept, when the
   answer arrives (A/1's timing: no fake latency; Enter works on frame 1). Owner: `engine/kernel/world/build/ghost_reveal.gd`.
   Accept is answered by the touch answer's `accept` row (ink flash and thunk).
5. **Pick it up** (A/1 #9) and B/1's unpicked #2 *Hands*: one carry, owner `engine/kernel/world/build/loose/carry.gd`. A piece is
   moved as one batch of `lift` + `put` (A/1); a toy is held as a loose body (live, not journaled) and can be thrown (Q, from
   B/1 #2). One E order for the whole Home (below).

## What is taken from the unpicked points (B/1 2, 3, 6, 7, 9, 10 and C/1)

- B/1 #2 *Hands*: Q throws a held toy (9.6 m/s forward, 5.4 up, plus half the walker's speed), the E order, carry at 0.8 of
  walking speed, a heavy thing is pushed, not lifted. Into A9.
- B/1 #3 *Rules that see things*: the trigger key that names who entered (A/1 #1 already proposes it as `by`) and the effect
  `reset` (a zone's things back to their saved pose). Into A1/B1 and B4. B/1's `push` effect is not built.
- B/1 #10 *Villagers who try it*: the per-hand tally on a sign at the run's start ("newcomer 0 of 6, regular 1 of 5") and the
  fall marks. Into A6.
- B/1 #9 *One wind*: only the wind bed's level follows the style's wind value. Into A5.
- C/1 *Race the switch*: E consumed as one edge per press, use zones win over everything, a held key never acts twice. Into A9.
- C/1 *Ghost rehearsal*: Esc on a revealing ghost leaves every byte untouched. Into A8's case.
- C/1 *Musical joints*: the voice logs played and culled voices apart; <= 2 frames to the first answer. Into A5 and A2.
- C/1 *Gravity tracks*: conservation: every toy ends asleep, held, moving or home, never lost. Into A1/B1's case.

Not built as features: B/1 #6 *Ride what you won*, #7 *The ground remembers*, #9 *One wind*'s shaders and rain, #10 as its own
system (it is A6), C/1's machines (tracks, wheels, chutes, orders, puzzle boxes).

## The E order (one place: `loose/carry.gd` asks `rules_play.gd`)

1. the feet cell is in a zone a rule triggers `on: use` -> the rule (M6 as built);
2. hands full -> set down (a piece: the snapped ghost's cell, refused with the blocks' reason in red; a toy: released ahead);
3. a piece or toy within 2.5 m in front -> pick it up (the prompt says "E pick up <kind>");
4. a game plot -> enter the game (as built).
An E that 1-3 take is taken back from the scheduler as `claim_enter` does today. Q throws a held toy; R puts every loose thing
back (a new visit action `reset`, so a recorded visit replays it); Esc while carrying a piece puts it back where it was.

## The items: MVP as a player sees it, where it lands, its gate

### A2 + B8 Every touch lands / Building has weight (third 1)

Player: a placed block drops the last 25 cm and pops (0.6 -> 1.12 -> 1.0 over 9 frames) with a puff of dust tinted by its
material and a knock by material (stone, wood, glass) on the click's frame; in a drag each block is one step higher on a major
scale, 8 steps then back. A removed block shrinks away in 8 frames with debris and `break`. A piece put or lifted puffs and
knocks. Undo and redo answer as the ops they apply. A hard landing of the walker puffs dust and thuds by the ground under him.
A batch over 24 cells in one frame (stamps, assemblies, an accepted answer) is answered once, not per block.
Code: `build/touch_answer.gd` (new: the table and the overlays; drawing and sound only, never read by a rule or a hash);
`home_build.gd` emits what an edit applied (a signal from `edit_log.gd` after a live apply, undo or redo; never on load or a
journal replay); the overlay masks its cell out of the section for its 9 frames (`blocks_layer.gd` `set_mask`, as doors do);
`home/home_voice.gd` plays the cue. Kit, style, contracts: unchanged.
Gate: new block `selftest.d/8xx-home-touch.sh`: for place, remove, put, lift, undo, accept and land the ledger's first answer
is <= 2 frames after the press (sound and picture rows), the drag's pitch steps, `build.json` bytes equal with answers on and
off after the same clicks, no answer on load or replay. Fast tier before commit; before/after frames of a placement.

### A8 The ghost builds itself (third 1)

Player: when the model's answer arrives, its ghost assembles in at most 90 frames: ground and water first, then the blocks
course by course from the lowest, then pieces, then zones and plants, a soft tick per course. Enter at any frame applies the
whole batch at once and inks it (a white flash and a thunk); Esc at any frame leaves everything as it was.
Code: `build/ghost_reveal.gd` (new: the pure order, `order(ops, cursor)` and the course split, at most 12 courses);
`tools/command_tool.gd` `_show` draws one `preview_mesh.gd` store per course and hands visibility to the reveal; `accept`
unchanged but for the ink answer.
Gate: in the new touch block or its own: Enter at reveal frame 1, 10 and after the end give the same `content_hash`; the reveal
of a 4,000-op answer ends by frame 90; Esc mid-reveal leaves `build.json` and the journal byte-equal. Frames of the reveal.

### A5 The Home has a voice (third 1)

Player: footsteps by what is underfoot (grass, dirt, stone, planks and blocks by their material), the river rising as you walk
toward water (the river and your own ponds), wind in the trees scaled by the style's wind, birds by day and crickets from dusk,
a faint hum near lit lamps; build mode ducks the beds; a game on stage fades them out; a new best stings, a finish scores.
Code: `home/home_voice.gd` (new; mounted by `home/hook.gd` beside the day cycle; one `TLSound.TLSoundNode`; a const sound map
in the file instead of A/1's `home_sound.json`, so no new schema); four synth cues in `kernel/data/sounds.json`
(`amb_river`, `amb_day`, `amb_night`, `amb_lamp`: source "kernel synthesis", `heard: false`, so the owner's ear decides and a
recorded bed can replace a synth later under the 6 Dec registration rule); `sound_bank.gd` gains only what the beds' recipes
need. Steps by stride on the ground (no foot-plant frame exists yet).
Gate: new block: a scripted 60 s walk from road to river at dusk logs >= 6 distinct cues, no gap over 4 s, steps within 2
frames of their stride point, the beds' levels follow distance; played and culled voices logged apart. Assets gate green.

### A1 + B1 Toys that roll / Loose things (third 2)

Player: four toys in the pieces tool: a ball (rubber), a crate (wood; placed crates become toys), a cone (plastic) and a
barrel (wood, a new kit part, if the kit gate takes it; else three). Run into a ball and it leaves your boot and rolls down
the ramp you built; a crate topples; things bounce by their material, knock, and fall asleep. A rule can watch them:
`{"on":"enter","zone":4,"by":"toy","kind":"ball"}` (a goal). Every toy is back at its saved place when a visit or a run starts,
when build mode comes on, on R, or by the effect `{"do":"reset","zone":4}` (or no zone: all).
Code: `build/loose/loose.gd` (new: bodies via PhysicsServer3D in the visitor's space, layer 8, mask 1|8: the walker never
stands on a toy, the cursor and camera ignore them; one MeshInstance3D per toy built by TLKit; awake cap 64; contact kick
from the walker's capsule; hit answers), `build/loose/loose_kinds.gd` (new: kinds, shapes, laws); `piece_catalog.gd` (ball,
cone, barrel join the catalogue), `piece_draw.gd` (loose kinds are not drawn or collided as statics); `rules_check.gd` +
`rules_run.gd` (`by`, `kind`, `reset`); `build_mode.gd` ticks `loose` between `build.step()` and the rules;
`runner/visit.gd` gains the action `reset` (R). Kit: `barrel` in `engine/kits/` with KIT.md. Contract: `contract: BUILD`
(loose kinds, the trigger keys, the effect).
Gate: new block: a ball kicked up a ramp into a zone fires the `by: toy` rule on the same frame in two fresh worlds;
conservation (every toy asleep, moving, held or home after 600 frames); reset puts each at its saved transform; at most 64
awake; `rules_check` refuses an unknown `by`/`kind`; 773/774/756 still pass; the world gate unchanged.

### A9 Pick it up (third 2)

Player: walk to a bench or a crate, "E pick up bench", carry it (carry clip, 0.8 of walking speed), a snapped ghost on the grid
ahead shows where it goes (red with the reason when refused), E sets it down: one batch, one Ctrl+Z. A toy is held in the
arms, E sets it down ahead, Q throws it. Blocks stay a build-mode verb.
Code: `build/loose/carry.gd` (new: near query, carry state, the ghost via `piece_ghost.gd`, the E order with `rules_play.gd`
`claim_enter`); `pieces_layer.gd` read only; the walker's speed through `visitor.gd` `wish` (a one-line factor).
Gate: new block: pick up a bench, carry, set down: one batch of `lift` + `put`, one undo restores; a protected cell refuses
with the blocks' reason; E in a use zone still fires the rule; a thrown ball lands further than a dropped one; replay equal.

### B5 The river carries (third 2)

Player: a crate or barrel dropped in the river floats, part under, and drifts downstream; a ball bobs; a stone-heavy thing
sinks; dropping in splashes. The same in your own ponds (still water: float, no drift).
Code: `build/loose/loose_water.gd` (new: a pure force from the body's pose, the water layer's levels and the valley's river:
4 float points, buoyancy by depth, drag, the river's flow along its course); splash through the touch answer.
Gate: a 1 m crate in the river is 30-70 % under and has drifted downstream after N frames, the same twice; a ball in a pond
stays within 1 m; nothing in dry land feels a force.

### B4 Knock it down, put it back (third 3)

Player: a zone can be loosened by a rule (`{"do":"loosen","zone":N}`): its blocks leave the chunk and fall as bodies (cel
dust, knocks); R, `reset`, a new run, build mode or a new visit puts every block back in its cell. The saved build never
changes. A preset "Skittles" (a toy enters the tower's zone: loosen).
Code: `build/loose/rubble.gd` (new: cells of the zone, sorted, up to 256, one box body each in the loose pool, drawn with the
block's own mesh; the mask as doors use it); `rules_check.gd`/`rules_run.gd`/`play_facade.gd` (`loosen`);
`rules_tool_presets.gd` (Skittles). Contract: `contract: BUILD` (`loosen`).
Gate: a ball rolled into a 3x3x5 tower zone loosens it, bodies fall and sleep; after reset `build.json` bytes and the section
hashes equal the start; the same rubble twice; the awake pool shared (<= 96 total, things included).

### A3 Builds that move (third 3)

Player: "make this a lift": a zone's blocks rise 6 m in 90 frames and carry you; a drawbridge turns down on its hinge on E; a
platform shuttles. A mover stops rather than crush you. Everything is home when a visit or a run starts.
Code: `build/play_movers.gd` (new, beside `play_doors.gd`: the zone masked, a copy meshed by `block_mesh.gd`, a kinematic body
with the copy's faces in the visitor's space, `pose_at(frame)` pure, at most 16 movers, at most 4 m/s; the ride adds the
floor's delta to the walker's feet); effects `move` (`by` cells, `frames`, `ease`), `turn` (`hinge`, `axis`, `deg`, `frames`),
`home` (`frames`) in `rules_check.gd`/`rules_run.gd`/`play_facade.gd`; presets lift, drawbridge, shuttle. Contract:
`contract: BUILD` (three effects).
Gate: a rules case: the walker rides a lift 6 m up and steps off, the same frames twice; a crushing mover holds; home at
`begin`; 774 still passes.

### A6 Neighbours use your build (third 3)

Player: a few residents (the walker's own figure, other coats) walk your paths and, when a run has a start and a finish, try
it with a person's hand (newcomer, regular, sharp); a sign at the start reads "tried 6 · newcomer 0 of 2 · regular 1 of 2 ·
sharp 1 of 2", and the finish card lists their best beside yours.
Code: `home/residents.gd` (new: roster on the day clock, at most 4 near), `home/resident.gd` (a capsule of its own in the
visitor's space through `walker_space.gd`, the biped rig, a route over standable cells from `command_space.gd`'s estimate,
presses through a seeded TLHand profile); `user://home/residents.json` (`tl.residents/1`, beside records.json so an older exe
reads records.json as before). Contract: `contract: BUILD` (the file). Residents never enter a pack's space.
Gate: on the three starters, finishes order newcomer <= regular <= sharp over a small number of tries (no ladder batch),
the same table twice; the world gate unchanged.

## Build order

1. Home voice door + touch answer (A5's door, A2 + B8): everything after it answers through them.
2. A8 ghost reveal (uses the `accept` answer).
3. A5 the rest (steps, beds). **Full tier.**
4. A1 + B1 loose things (the pool the next three need).
5. A9 pick it up (needs loose bodies for toys).
6. B5 the river carries (forces on loose bodies). **Full tier.**
7. B4 knock it down (rubble in the loose pool, `reset`).
8. A3 builds that move.
9. A6 neighbours (needs runs; better with everything above). **Full tier.**

## Gates every item passes

- `node devx/bin/tl.mjs check --tier fast` before every commit (arch: size cap 600 lines a file, no global RNG, no case loaded
  by production code; devx, assets, cards, lineage).
- Its own selftest block, run alone (`bash engine/tools/selftest.sh --block=<file>`), with `--write-manifest` for new cases,
  and the Home blocks it touches (752-799, 803).
- At each third: `node devx/bin/tl.mjs check --tier full` (one Godot process at a time; kernel.selftest in sequential shards).
- Determinism: nothing here enters a pack's space or `state_hash`; no `tl hashes accept` is planned. If a hash moves, it is a
  bug unless the reason is written in the commit.
- Look and feel: before/after frames or a short clip per visible item under `media/`, small, counted in the report.

## Limits kept

One Godot at a time, `--headless` unless a capture needs a window; no ladder, bench or balance batches, no parallel shards; no
merge, no push, `main` untouched; stage files one by one.
