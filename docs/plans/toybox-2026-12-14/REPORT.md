# The Toybox, built: report of 14 Dec 2026

Branch `toybox` (worktree `.claude/worktrees/toybox`), cut from `main` at 4a9dce0d. Not merged, not pushed; `main` untouched.
Before this report the branch held 16 commits (89 files, +6,094 / -25 lines); 5280d4e9 records the third full tier in
PLAN.md, and this report is the 18th. Plan and progress table: `docs/plans/toybox-2026-12-14/PLAN.md`. The owner's
verdict: "A/1: 1, 2, 3, 5, 6, 8, 9; B/1: 1, 4, 5, 8", competitor A to build all of it, free to take from B/1's unpicked
points and C/1 where that strengthens a picked item.

## The eleven items (nine rows: two pairs were fused into one system each)

| Item | Status | Commits | Selftest (run alone) | Media |
|---|---|---|---|---|
| A/1 #2 Every touch lands + B/1 #8 Building has weight (one system) | done | e6c71868, 2b0d0a1d | 790: 8/8 | a2-place-before.jpg, a2-place-after.jpg |
| A/1 #8 The ghost builds itself | done | 690521f1 | 792: 5/5 | a8-reveal-before.jpg, a8-reveal-after.jpg |
| A/1 #5 The Home has a voice | done | e6c71868 (its door), 8af390c1 | 793: 7/7 | a5-dusk-walk-to-river.mp4 |
| A/1 #1 Toys that roll + B/1 #1 Loose things (one system) | done | 55a9f528 (contract), 0d3c5173 | 805: 8/8 | a1-kick-into-goal.mp4 |
| A/1 #9 Pick it up | done | a9d2645f | 806: 6/6 | a9-carry-a-sign.mp4 |
| B/1 #5 The river carries | done | 4cc9a662, ca2bb4c0 | 807: 5/5 | b5-ball-goes-with-the-river.mp4 |
| A/1 #3 Builds that move | done | bf791945 (contract), 72db7d70 | 809: 6/6 | a3-lift-ride.mp4 |
| B/1 #4 Knock it down, put it back | done | 0d3c5173 (rubble.gd with the pool), cefc7b3c (contract), d3d88fb5, ca2bb4c0 | 808: 4/4 | b4-strike-and-back.mp4 |
| A/1 #6 Neighbours use your build | done | 803f0690 | 810-home-residents: 4/4 | a6-residents-try-the-run.mp4, a6-residents-sign.jpg |

Also on the branch: c1d7be19 (the plan and the scope claim), c785cb19 (the media and `build/toybox_course.gd`, the fixture
Home they were filmed in), 5280d4e9 (the third full tier's record in PLAN.md).

"Done" means: the player-facing core of the item ships, its own selftest block passes run alone, and the Home blocks it
touches pass with it. All figures in this report come from scripted inputs and the residents' own scripted hands; no person
has played any of it yet.

**One cut runs through three rows (A1 + B1, A3, B4).** The Rules tool's preset keys (1-8: Start, Checkpoint, Finish,
Coin, Door, Jump pad, Hazard, Message) are all taken, and this branch did not add a second row. So the new rule parts (the effects `move`,
`turn`, `home`, `loosen`, `reset` and the trigger key `by: "toy"`) cannot yet be made by hand in the Rules tool: a Home gets
them through ops (a build.json, the fixture Home below, or a command-bar answer that writes them). The command bar's prompt
(`foreman/prompts/world_edit.md`, outside this branch's claim) was not taught them either, so "make this a lift" does not
work yet as a sentence. This is follow-up 1 and 2.

## How the overlaps were fused (one system, one owner each)

1. **Loose things** (A/1 #1 + B/1 #1, and the body pool of B/1 #4, B/1 #5 and A/1 #9):
   `engine/kernel/world/build/loose/loose.gd`, the Home's one pool of rigid bodies in the visitor's space, with one awake cap (64) and one law for going home. A toy is a
   piece of a loose kind (ball, cone, crate), put with the existing `put` op. A/1's data model won over B/1's `thing` layer:
   no new op, no new layer, no new `tl.build` version. B/1's laws were kept: home at a visit's start, when build mode comes
   on, at a run's start, on R and on `reset`; past the cap the longest-still are slept first. The water force
   (`loose_water.gd`, B5) and the rubble (`rubble.gd`, B4) are helpers of this one pool, so they share its cap, knocks and
   reset.
2. **The touch answer** (A/1 #2 + B/1 #8): `build/touch_answer.gd`, one table of answers (place, remove, put, lift, batch,
   land, knock). A/1 brought the drop of the last 25 cm and the two-frame ledger; B/1 brought the 0.6 -> 1.12 -> 1.0 pop,
   the dust and the drag climbing a major scale.
3. **The Home's voice** (A/1 #5 and B/1 #8's "door from the Home to the sound bank"): `home/home_voice.gd`, one TLSound
   player. Touch answers, knocks, splashes, steps, beds and run events all go through it.
4. **The reveal** (A/1 #8 and B/1 #8's bottom-up assembly): `build/ghost_reveal.gd`, drawing only, one reveal when the
   answer arrives (no fake latency). Enter and Esc work on any frame.
5. **The hands** (A/1 #9 and B/1's unpicked #2 *Hands*): `build/loose/carry.gd`, with one E order for the whole Home: a use
   zone's rule, else set down, else pick up, else the visit's E (enter a game).

Taken from the unpicked points and C/1, each only inside a picked item:
- B/1 #2 *Hands*: Q throws a held toy, the 0.8 carry pace, a thing too big for two arms is pushed, not lifted (into A9).
- B/1 #3 *Rules that see things*: the `by`/`kind` trigger keys and the `reset` effect (into A1+B1 and B4). Its `push` effect
  was not built.
- B/1 #10 *Villagers who try it*: the per-hand tally on a sign at the run's start (into A6).
- B/1 #9 *One wind*: only the wind bed's level follows the style's wind (into A5). Its shaders and rain were not built.
- C/1 *Race the switch*: E is one edge per press, use zones win, a held key never acts twice (into A9).
- C/1 *Ghost rehearsal*: Esc on any reveal frame leaves every byte untouched (into A8's case).
- C/1 *Musical joints*: played and culled voices logged apart; at most 2 frames to the first answer (into A2 and A5).
- C/1 *Gravity tracks*: conservation: every toy ends asleep, held, moving or home, never lost (into 805).

Not built as features: B/1 #6 *Ride what you won*, #7 *The ground remembers*, C/1's machines (tracks, wheels, chutes,
orders, puzzle boxes).

## Per item

### A/1 #2 + B/1 #8: Every touch lands, Building has weight

**Shipped** (`build/touch_answer.gd`, `edit_log.gd` `watch`, `block_mesh.gd` draw-only masks):
- A placed block drops the last 25 cm and pops 0.6 -> 1.12 -> 1.0 over 9 frames, with dust in its material's tone and a
  knock by material (stone, wood, glass) on the contact frame. Its cell is hidden from the drawing only while it pops; it is
  solid on the click's frame.
- In a drag each block is one step higher on a major scale, 8 steps, then back to the root.
- A removed block shrinks away over 8 frames with debris and `break`.
- A piece put or lifted puffs and knocks by its material. Undo and redo answer as the ops they apply.
- A batch of more than 24 ops in one frame (a stamp, an assembly, an accepted answer) is answered once: a few puffs, one
  thunk, `ui_ok`.
- A hard landing of the walker (over 8 m/s, about a 1.3 m fall) puffs and thuds by what is under him.
- Never on a load or a journal replay; `build.json` is byte-equal with the answers on and off.

**Commits:** e6c71868; 2b0d0a1d (the fix the third-1 full tier found: the pop's mask hid a new block from the collider for 9
frames, so the cursor picked through a new wall; it now hides the drawing only).

**Selftest:** 790 8/8: first picture on frame 0, first sound on frame 2 after the press; drag pitch steps 0-2-4-5-7-9-11-12-0;
build.json equal on and off. 752 753 754 756 773 774 803 green with it; after the fix 753 790 797 798 green, and 752 754 756
772-775 791 792 794-796 799 803 (96/96).

**Media:** `a2-place-before.jpg` and `a2-place-after.jpg`: strips of frames 239-251 around one click on frame 240 in the
windowed Home, before (`TL_TOYBOX_OFF=1`: the block simply appears) and after (it drops, pops and settles).

**Cut:** nothing of the plan's MVP. Limits by design: no pop within 1.2 m of the walker (the cell must be solid under him on
frame 0), at most 8 cells popping in one frame (each costs a section redraw).

### A/1 #8: The ghost builds itself

**Shipped** (`build/ghost_reveal.gd`, `tools/command_tool.gd`, `preview_mesh.gd`):
- When the command bar's answer arrives, its ghost assembles: ground at once, then blocks course by course from the lowest
  (at most 12 courses, the first on the ghost's own frame, the last by frame 70), pieces at 76, zones and plants at 84,
  everything by frame 90 however large the answer. No fake latency.
- A soft tick per course, one step up the scale, through the Home's voice.
- Drawing only: Enter keeps the whole batch on any frame of the reveal; Esc on any frame applies nothing.

**Commits:** 690521f1.

**Selftest:** 792 5/5: Enter on reveal frames 1, 10 and 100 gives one content hash; a 4,000-op answer is all shown by frame
70; Esc on frame 30 leaves `build.json` and `edits.jsonl` byte-equal. 756 757 759 765 785-788 790 green with it.

**Media:** `a8-reveal-before.jpg` (`TL_TOYBOX_OFF=1`: the whole ghost at once) and `a8-reveal-after.jpg` (six frames, +0 to
+90 f: the ghost of a 180-block, 9-row answer assembling course by course), both in the windowed Home from a fake-adapter
answer.

**Cut:** A/1's white "ink" flash over the accepted blocks. Why: accept is answered by the touch answer's one `batch` row
(puffs, a thunk, `ui_ok`), so every touch has one answer table; a flash of its own is a follow-up.

### A/1 #5: The Home has a voice

**Shipped** (`home/home_voice.gd`, `home/home_sound_map.gd`, mounted by `home/hook.gd`; four cues in
`kernel/data/sounds.json`):
- A footfall a stride (0.9 m walking, 1.6 m running) by what is underfoot: grass, dirt and roads, stone, wood, glass (a
  block by its material), water when wading.
- Three beds: water (the village or valley river and the player's ponds; -8 dB at the edge, silent past 45 m), wind (by the
  style's `cel_wind` and the height), and the hum of a lit lamp within 7 m.
- Birds by day and crickets from dusk, in trains of three, their times and places from the frame's hash (no generator).
- Build mode ducks the beds 8 dB; a game on stage fades them out and stops the steps.
- A run's finish scores, a new best stings, a coin taken is heard.
- A windowed run prints a `home_voice` line every 300 frames (played and culled counts, the beds' levels, the ground).

**Commits:** e6c71868 (the voice's door, with the touch answer), 8af390c1.

**Selftest:** 793 7/7: a dusk walk to the village river gives 6 distinct cues with the longest silence 74 frames; a step
every 24.0 frames at a walk (23.8 expected) and 16.0 at a run (15.8); the water bed never falls on the way in and is -8 dB
at the edge; birds and crickets at dusk, only birds at noon, only crickets at midnight; build mode ducks 8 dB; a game on
stage silences every bed and the steps. 722 750 751 753 772-774 776 790 792 803 green with it; the assets gate green.

**Media:** `a5-dusk-walk-to-river.mp4` (the windowed Home through the movie writer, the only clip with sound, mean -17.5 dB).

**Cut:**
- Steps land on the stride, not on a foot-plant frame. Why: the walker's rig has no foot-plant event yet.
- A/1's `home_sound.json` is a const map in `home_sound_map.gd`. Why: no new schema for a table only the code reads.
- The four beds (`amb_river`, `amb_lamp`, `amb_day`, `amb_night`) are kernel synthesis, registered `heard: false`: no
  person has listened to them. A recorded bed can replace a synth later under the 6 Dec registration rule.

### A/1 #1 + B/1 #1: Toys that roll, Loose things

**Shipped** (`build/loose/loose.gd`, `loose_kinds.gd`, `piece_catalog.gd`, `pieces_layer.gd` `loose_skip`, `rules_check.gd`,
`rules_run.gd`, `play_facade.gd`, `kernel/runner/visit.gd` action `reset` on R):
- A ball (radius and colour knobs), a cone and a crate from the pieces tool are, in a visit, rigid bodies of the visitor's
  space (layer 8: never the walker's floor, the cursor or the camera), drawn from their kit part's meshes.
- The walker's capsule kicks them along his push (each kind's kick and lift); they bounce by material, knock through the
  Home's voice, and fall asleep.
- At most 64 awake; past that the longest-still are slept first.
- Every one goes home at a visit's start, when build mode comes on, at a run's start, on R, on the effect
  `{"do":"reset"}` (an optional zone) and past 40 m down or 300 m out.
- Rules see them: `{"on":"enter","zone":N,"by":"toy","kind":"ball"}` (a goal), and `leave` likewise.
- In build mode, and in a build alone, a loose piece is drawn as before.

**Commits:** 55a9f528 (contract), 0d3c5173.

**Selftest:** 805 8/8: a ball kicked 12.3 m on, 3 knocks heard; a ball rolled into a goal zone fires `enter by: toy kind:
ball` on frame 150 in two fresh worlds, the ball's transform equal to the bit; a `kind: cone` rule does not fire; R and
build mode put every thing home within 0.0000 m, asleep; 80 balls woken: 64 awake, the 16 stillest slept; `rules_check`
refuses 9 bad `by`/`kind`/`reset` forms; conservation (every toy asleep, held, moving or home). 752-756 773-775 785 788
790-794 799 803: 123/123.

**Media:** `a1-kick-into-goal.mp4`: the windowed Home, the walker kicks a ball into a goal zone, "Goal!", every thing back.

**Cut:**
- The barrel, a new kit part. Why: this branch leaves the kit untouched (no new part, no KIT.md entry, no kit cases); the
  plan allowed three kinds without it.
- A toy-goal preset in the Rules tool. Why: its preset keys 1-8 are all taken (see the cut above the per-item list).

### A/1 #9: Pick it up

**Shipped** (`build/loose/carry.gd`, `rules_play.gd` `claim_enter`, `visit.gd` pace factor):
- One E for the Home, in one order: a use zone's rule first, then set down what he holds, then pick up a piece or a loose
  thing within 2.5 m in front, else the visit's E (enter a game). E is one edge per press.
- A piece is carried (hidden where it stood) and set down two cells ahead as ONE batch of `lift` + `put`: one Ctrl+Z puts
  it back. Its ghost is red with the blocks' reason where it may not go; he keeps it and the prompt says why.
- A loose thing is held in his arms, let go in front with E, thrown with Q (9.6 m/s on, 5.4 up, plus half his speed).
  Q with a piece puts it back where it was.
- His pace is x0.8 while his hands are full. A thing too big for two arms (over 3.2 m or 4 m^3) is pushed, not lifted.
- Build mode, a game on stage, a reset or a run's start empty his hands.
- The prompt reads "pick up sign", "set down sign   Q put it back", "set down ball   Q throw".

**Commits:** a9d2645f.

**Selftest:** 806 6/6: walking up to a sign the prompt reads "pick up sign", E takes it, his pace x0.80; E two cells on sets
it down as ONE batch [lift, put], one undo puts it back; a block in the cell ahead: the ghost says "occupied (a block at 0,
0, 10)", E keeps it and says why, no batch; E in a use zone fires the rule and picks nothing up; a ball thrown with Q lands
16.7 m off, one let go with E 0.8 m; the throw the same to the bit twice. 751 753 756 774 775 790 791 799 803 805: 73/73.

**Media:** `a9-carry-a-sign.mp4`: pick up a sign, its ghost red over a crate, then blue, set it down.

**Cut:**
- A carry pose or clip for the figure: he walks as usual with the thing in front of him. Why: the rigs have no carry clip
  and this branch did not add one (rigs untouched).
- The plan's "Esc puts a carried piece back" became Q. Why: Esc in the Home already ends the walk.

### B/1 #5: The river carries

**Shipped** (`build/loose/loose_water.gd`, a pure force from the body's pose, once a physics frame on every loose thing not
held):
- The level at (x, z) from the village river and ponds, the valley river and the player's own ponds (the water layer).
- Buoyancy by the share under (lift at most 3 g); sideways drag toward the water's flow by the share under, but at least
  0.35 of it while wet. The village river runs 0.9 m/s along its course; the valley's river downhill; a pond is still, even
  where the river runs into it.
- Vertical damping 0.8 of critical, taken implicitly over the 60 Hz step.
- A thing going in faster than 1.5 m/s splashes (`hit_water` through the voice). A thing in water may not sleep until it has
  been dry 120 frames.

**Commits:** 4cc9a662; ca2bb4c0 (found filming: a beach ball let go mid-river sat still, because the drag acted by its 0.4 %
share under alone).

**Selftest:** 807 5/5: a 1 m crate (473 kg) dropped in the village river splashes once, floats 44 % under and drifts 2.5 m
downstream in 300 frames, the same to the bit twice; a 0.45 kg ball in a village pond rides 0.4 % under and moves 0.00 m; a
ball dropped in the river is carried 2.6 m downstream in 300 frames; a ball on the bank feels no force. 793 803 805 806 808
810 green with it.

**Media:** `b5-ball-goes-with-the-river.mp4`: a ball carried into the village river, let go, floats off downstream.

**Cut:** "a stone-heavy thing sinks" is not shown with a toy: the three kinds are all lighter than water. A loosened stone
block (B4) is heavier and sinks by the same force. No barrel (see A1).

### A/1 #3: Builds that move

**Shipped** (`build/play_movers.gd`, beside `play_doors.gd` and built the same way; `rules_check.gd`, `rules_run.gd`,
`rules_facade.gd`, `play_facade.gd` `move_zone`):
- Three rule effects: `move` (`by` cells, over `frames`, eased in and out), `turn` (round a grid-corner `hinge` along x, y
  or z by `deg`), `home`.
- The zone's cells are masked out of the sections and the chunk bodies; a copy meshed from the zone's blocks is drawn at the
  mover's pose with a static body of its own faces placed every frame. The saved blocks never change.
- A second `move`/`turn` naming the motion the zone is on sends it home (a lever); another waits until it is home.
- At most 4 m/s at the farthest cell (frames raised to fit), at most 16 movers.
- The walker standing on a top is carried. A mover that would close on him holds that frame: it stops rather than crushes.
- Build mode and a visit's start put every mover home.

**Commits:** bf791945 (contract), 72db7d70. Built before B4, whose rules wiring sits on A3's.

**Selftest:** 809 6/6: `rules_check` takes move, turn, home and refuses 7 bad forms; on a 3 x 3 slab, `enter: move by [0, 6,
0]` carries him 6.00 m up in 91 ridden frames and he walks off onto the ledge; the same lift in a fresh world reaches the top
49 frames after he stood on it both times, his feet equal to the bit; build mode on: no mover, no mask, the content hash as
before; a press holds 131 frames with its bottom 1.87 m up over his 1.80 m head and comes down once he walks off; a drawbridge
turns -90 degrees round its hinge, drawn and collided there, and a second E sends it home. 772-775 777 785 788-791 794 799
803 805 806: 100/100.

**Media:** `a3-lift-ride.mp4`: step on the pad, ride 6 m up, walk off onto the ledge.

**Cut:**
- The `ease` key: eased in and out is the only curve.
- The lift, drawbridge and shuttle presets (the Rules tool's keys are taken), and "make this a lift" as a command-bar
  sentence (the Foreman's prompt was not taught the effects).
- Loose things on a moving floor meet it as a moved wall; they do not ride its velocity.

### B/1 #4: Knock it down, put it back

**Shipped** (`build/loose/rubble.gd` in the loose pool; `rules_check.gd`, `rules_run.gd`, `rules_facade.gd`,
`play_facade.gd` `loosen`; the describe line "knock <zone> down"):
- The effect `{"do":"loosen","zone":N}`: the zone's blocks (at most 256; a zone holding more stays standing) are masked out of
  the sections and chunk bodies and fall as bodies of the loose pool, with the mass of their material, their own block mesh
  and the knock of their family.
- They are pushed out from the zone's middle: 3.2 m/s at the top, a fifth of that at the bottom, tipping outward; a zone
  falls the same way every time.
- Every block is back in its cell, drawn and solid, whenever the loose things go home: R, `reset`, a run's start, build mode
  and a visit's start. The saved blocks never change.

**Commits:** 0d3c5173 (rubble.gd landed with the pool), cefc7b3c (contract), d3d88fb5; ca2bb4c0 (found filming: the first
push, 1.6 m/s on the top blocks only, left a tower of 2 t blocks leaning and standing).

**Selftest:** 808 4/4: `rules_check` takes `loosen` with a zone and refuses it without; a ball kicked into a 3 x 3 x 5 stone
tower's zone (`enter by: toy` -> `loosen`) brings down 45 bodies, 42 off their cells, all asleep at the end, 46 awake at most
(the cap shared with the ball), 24 stone knocks; R puts every block back: no rubble body, no mask, the content hash and both
section meshes' hashes as before the fall; the fall again in a fresh world puts every block at the same place to the bit.
773-775 785 790 791 803 805-807 809: 75/75.

**Media:** `b4-strike-and-back.mp4`: a kicked ball, "Strike!", the tower comes down, R puts it back.

**Cut:** the "Skittles" preset (a toy enters the tower's zone: loosen). Why: the Rules tool's preset keys 1-8 are all taken.
The fixture Home has the same rule, written as ops.

### A/1 #6: Neighbours use your build

**Shipped** (`build/residents.gd`, `build/resident.gd`, ticked by `build/toybox.gd`):
- When the Home's rules make a run (a zone whose `enter` starts it, checkpoints in rule order, a zone whose `enter` finishes
  it), residents try it while build mode is off and no game is on stage: one every 150 frames, at most 3 at once,
  newcomer, regular and sharp in turn, twice each.
- A resident is the walker's own biped rig in a coat of its hand, with a capsule of its own (layer 16: never the walker, a
  toy or another resident), moved by the walker's own `world_body.gd` (risers, one-block hops).
- It steers through its TLHand profile: reaction after each waypoint, overshoot, lapses, an aim error a hand wide, a jump a
  reaction after it is blocked. Back at the last waypoint after a fall; out after 3 falls or 3,600 frames. Every draw is a
  hash of its seed, hand and frame, so the same course walks the same way.
- A sign over the start reads the tally: "tried 6 · newcomer 2 of 2 · regular 2 of 2 · sharp 2 of 2 · best 4.5 s".
- Residents never fire the rules, never enter a pack's space and never touch the saved Home. Build mode or a game on stage
  sends them home; a changed course starts a new tally.

**Commits:** 803f0690.

**Selftest:** 810-home-residents 4/4: the case's course (Start, a one-block wall, Checkpoint, a second wall, Finish) is read
as three waypoints; six residents set off 150 frames apart, at most 3 at once, and all 6 finish: best 319 frames newcomer,
289 regular, 269 sharp; the sign reads as above; the visitor's own run never started; the same tally and times in a fresh
world; build mode on: no resident walking, no figure left. 751 753 774 776 790 791 793 799 803 805-809: 92/92.

**Media:** `a6-residents-try-the-run.mp4`, `a6-residents-sign.jpg` (the windowed fixture Home, frame 860: "tried 6 · newcomer
2 of 2 · regular 2 of 2 · sharp 1 of 2 · best 1.9 s").

**Honest note:** on these short courses every hand nearly always finishes, so the hands separate by time more than by
finishes. These are the residents' own scripted hands, not a person's.

**Cut:**
- The tally is kept for the visit only: no `user://home/residents.json` (`tl.residents/1`) and no line on the finish card
  beside the player's best. Why: keeping it needs a new saved file with its own schema and a contract change; the build kept
  A6 to what needs neither.
- Residents who walk the Home's paths on the day clock when there is no run, and the plan's "at most 4 near" (built: 3 at
  once, only while a run exists).

## Contract changes (each its own `contract:` commit, all in `contracts/BUILD.md`, for the owner to review)

- **55a9f528** `contract: BUILD loose things` (A1 + B1): pieces of the kinds ball, cone, crate are rigid bodies of the
  visitor's space in a visit (layer 8, kicked by the walker, at most 64 awake, the longest-still slept first); home at a
  visit's start, build mode, a run's start, R (the visit's action `reset`), the effect `reset` and past 40 m down or 300 m
  out; the triggers `enter`/`leave` may carry `by: "toy"` and `kind`; the effect `{"do":"reset"}` with an optional zone. No
  new op, layer or `tl.build` version.
- **bf791945** `contract: BUILD builds that move` (A3): the effects `move` (`by` cells -32..32, not all 0, over `frames`
  10..600, eased), `turn` (round the grid corner `hinge` along `axis` x|y|z by `deg` -180..180, not 0) and `home`; the lever
  rule; at most 4 m/s at the farthest cell, at most 16 movers; the visitor on a top is carried, a mover that would close on
  him holds; every mover home at a visit's start and when build mode comes on; saved key order do, zone, by | hinge, axis,
  deg, frames.
- **cefc7b3c** `contract: BUILD knock it down` (B4): the effect `{"do":"loosen","zone":<id>}`: at most 256 blocks (a bigger
  zone stays standing), falling as loose things counted in the 64 awake; back whenever the loose things go home (`reset`
  with a zone brings back the loosened zones its box meets); the saved blocks never change (`loosen` is a mask, as `open`
  is).

## Hash acceptances

None. No `tl hashes accept` was run. Nothing here enters a pack's space or a `state_hash`: in all three full tiers `packs`
found 270 of 270 verb runs with every hash as recorded, and `world` found all 16 games hashing as they do alone.

## The full tier, all three thirds

`node devx/bin/tl.mjs check --tier full`, one Godot process at a time, kernel.selftest in four sequential shards.

| Run | Head | Result | kernel.selftest | Other steps |
|---|---|---|---|---|
| Third 1 (after A2+B8, A8, A5), 14 Dec 14:42-16:35 | 8af390c1 | **FAIL** | 1064 of 1064 run, 3 failed | all passed; item, ui could not run |
| Third 2 (after A1+B1, A9, B5), 16:50-18:44 | 4cc9a662 | **FAIL** | 1082 of 1082 run, 2 failed | all passed; item, ui could not run |
| Third 3 (at the end), 19:16-21:04 | c785cb19 | **FAIL** | 1097 of 1097 run, 1 failed | all passed but perf (could not run: machine busy); item, ui could not run |

**Third 1.**
- `home.slope.door` (798) was this branch's regression: the touch answer's mask hid a new block from the collider, so the
  cursor's ray went through a new wall. Fixed in 2b0d0a1d; 798 and 17 more Home blocks green after it.
- `rink.recipe.one_tree` (804) and `rink.playtester_seat` (800) failed for the worktree's environment: it lacked the rink
  build inputs and the t5 core (gitignored, built in the main checkout). Those were copied into the worktree's `.tl` and
  `engine/cores/rink/bin` for the next run.
- Every other step passed: packs 270/270 with every hash as recorded, world 16/16, foreman.test 604/604.

**Third 2.**
- `feel.pushbox_invariants` (713): exit 1 with no detail in the shard log. It was green 4 of 4 run alone right after, and
  nothing on this branch is in its path: a flake, recorded, nothing loosened.
- `rink.playtester_seat` (800): needs `rinkcli-thirdjam.exe`, built nowhere on this machine (the main checkout included).
- Every other step passed: packs 270/270 with every hash as recorded, world 16/16, foreman 604/604, kit 129/129, seeds
  39/39, perf 2/2, devx 356/356, arch 15/15.

**Third 3.**
- Head c785cb19, after A3, B4, A6, the filming fixes and the media. Started by the build session 23 s after c785cb19
  landed and read by the resume session; the tree stayed clean at c785cb19 throughout.
- kernel.selftest: 1097 of 1097 run (1082 + 808's 4, 809's 6, 810-home-residents' 4, 807's `ball`), 1 failed:
  `rink.playtester_seat` (800), the environment failure of third 2 (`rinkcli-thirdjam.exe` is built nowhere on this machine).
  Every Toybox block passed inside the full run.
- `perf` could not run: the machine was busy with other sessions' work (use 63 %, probe 0.989: measured, not judged, not
  recorded). Run alone at 21:10 it was busy again (use 75 %; several `rustc` and `node` processes not ours). Not run, never
  a pass: follow-up 9.
- Every other step passed: arch 15/15, assets 4/4, cards 3/3, devx 356/356, foreman.typecheck, foreman.test 604/604, kit
  129/129, lineage 4/4, packs 270 of 270 verb runs with every hash as recorded, seeds 39/39, world 16 of 16 games hash as
  alone.
- No failure was caused by this branch and none was a flake: nothing was fixed and nothing loosened.
- Noise, not a failure: in shard 1, block 801's focus-thief window (a throwaway Godot project the case opens over the rink
  window) printed a segfault on stderr; its case `window.scripted_focus` passed.

**In every run:** `item.selftest` and `ui.selftest` could not run (exit 2 for the step, never counted as a pass): they need
the marble job `site/marble-run-three-marbles-20261110-2`, which exists in the main checkout only. `rink.playtester_seat`
fails until `rinkcli-thirdjam.exe` is built; building it natively was outside this scope and the machine's CPU limit.

Before every commit: `node devx/bin/tl.mjs check --tier fast`, all PASS (arch 15/15, assets, cards, devx.test 356/356,
foreman.typecheck, lineage).

## Media

All under `docs/plans/toybox-2026-12-14/media/`: 12 files, **1,340,053 bytes** in all. Filmed in the windowed exe with its
own instruments (`TL_EXE_KEYS` presses, `TL_EXE_FRAMES` raw frames), encoded H.264 by ffmpeg, 640 wide, no sound except A5's
movie-writer clip.

| File | Item | Bytes |
|---|---|---|
| a1-kick-into-goal.mp4 | A1 + B1 | 108,183 |
| a2-place-before.jpg | A2 + B8 | 47,536 |
| a2-place-after.jpg | A2 + B8 | 46,467 |
| a3-lift-ride.mp4 | A3 | 184,339 |
| a5-dusk-walk-to-river.mp4 | A5 | 409,236 |
| a6-residents-try-the-run.mp4 | A6 | 156,281 |
| a6-residents-sign.jpg | A6 | 24,472 |
| a8-reveal-before.jpg | A8 | 51,292 |
| a8-reveal-after.jpg | A8 | 52,856 |
| a9-carry-a-sign.mp4 | A9 | 99,993 |
| b4-strike-and-back.mp4 | B4 | 79,728 |
| b5-ball-goes-with-the-river.mp4 | B5 | 79,670 |

The six Toybox clips of c785cb19 went through the menu path (`TL_EXE_MENU=1`, Enter on World) with a `place.json`.
`TL_EXE_START` puts the walker on the bare terrain before the Home's blocks load, so in a Home built over him he stands
inside the blocks; that is a test-instrument limit, not something a person meets (a person's start is lifted out of blocks).
Filming found two faults, both fixed in ca2bb4c0 (B4's tower stood, B5's ball did not drift).

## How to try it (the windowed Home)

This branch is not in the exported exe (that is built from `main`), so it runs from the worktree with the Godot console
exe. The fixture Home `build/toybox_course.gd` holds one of every new toy on a stone slab in the village landscape, in a
folder of its own: your own Home (`%APPDATA%\Godot\app_userdata\Third Life Engine\home`) is not touched.

In Git Bash:

```
cd C:/Users/kazda/kiro/third-life/.claude/worktrees/toybox/engine
G=C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe

# 1. write the fixture Home (headless, a few seconds); it prints "FIXTURE ok ... site=780,31,-60 ..." (and, as every
#    run on this machine, a few "Unicode parsing error" warnings: harmless)
"$G" --headless --path . --script res://kernel/world/build/toybox_course.gd -- --out=C:/t/toybox_home

# 2. start on the slab, facing the toys
printf '{"schema":"tl.home-place/1","at":[78050,3200,-4650],"yaw_cdeg":0}\n' > C:/t/toybox_home/place.json

# 3. the windowed game with that Home: the menu opens; choose World
TL_HOME_BUILD_DIR=C:/t/toybox_home "$G" --path . res://boot/boot.tscn
```

If step 1 prints a different `site=x,y,z`, the place is `[(x + 0.5) * 100, (y + 1) * 100, (z + 13.5) * 100]`. Leaving the
walk writes `place.json` where you stood; run step 2 again to start on the slab again.

Keys outside build mode: W A S D walk, Shift run, Space jump, E use / pick up / set down, Q throw (or put a carried piece
back), R put every loose thing back, B build mode, Esc back to the menu. In build mode: LMB place, RMB remove, Tab material,
T next tool, Enter the command bar, Ctrl+Z / Ctrl+Y undo / redo, N the next of dawn, noon, dusk, night, B or Esc leave.

You arrive on the slab's near edge facing along it (-z). In order:

1. **A1 + B1, loose things (straight ahead, about 5 m).** A ball, with a cone to its right and a crate to its left. Walk
   into each: the ball rolls, the cone and the crate topple and knock. Walk the ball on into the goal frame of planks about
   7 m beyond it: "Goal!", and every thing goes back. Press R at any time: everything loose goes home.
2. **A9, pick it up.** Stand facing the cone, crate or ball and press E: "pick up ...", he carries it and walks slower. E
   sets it down ahead; with a ball, Q throws it. The sign on your left at the start is a piece: E picks it up, a ghost
   shows where it will go (red with the reason over a blocked cell, blue where it fits), E sets it down. Then B, Ctrl+Z:
   the sign is back where it was in one step. B again to walk.
3. **B4, knock it down.** The second ball, right of the first, is in line with the stone tower 8 m beyond it. Kick it into
   the tower: "Strike!", the tower falls block by block. R puts every block back.
4. **A3, builds that move.** Past the goal on the left, a pad set into the slab: stand on it and the floor lifts you 6 m
   to a plank ledge; walk off onto it. Press B twice (build mode on and off) to bring the lift home. On the right, a lever
   pad before a wooden wall: stand on it and press E, the wall turns down as a drawbridge; E again raises it.
5. **A6, neighbours.** At the far end of the slab, a short run: Start pad, a one-block plank wall to hop, Checkpoint,
   Finish flag. Within
   a few seconds residents come, try it one after another, and the sign over it counts their tries by hand. Run it
   yourself too; a finish scores.
6. **A2 + B8, every touch lands.** Press B, place a few blocks (LMB), drag a line, remove some (RMB): each drops and pops
   with dust and a knock, a drag climbs a scale, a removed block shrinks away with debris. Ctrl+Z and Ctrl+Y answer too.
   Drop off the lift's ledge: the landing puffs and thuds.
7. **A8, the ghost builds itself.** In build mode press Enter, type a sentence ("a small stone tower here"), Enter. When
   the model's answer arrives its ghost assembles from the ground up, course by course; Enter keeps it (one batch, one
   thunk), Esc drops it. This needs the Foreman and its model connected, as on `main` (`tl doctor`).
8. **A5, the voice (on the slab).** Steps by what is underfoot (stone on the slab, grass off it), the wind, birds. In
   build mode press N until dusk for crickets, and hear the beds duck while you build; leave build mode and they come
   back.
9. **B5, the river carries, and the river's voice.** The village river is about 1 km west of the slab, so start beside
   it instead: Esc to the menu, Quit, then

   ```
   printf '{"schema":"tl.home-place/1","at":[-25855,-190,-2650],"yaw_cdeg":27070}\n' > C:/t/toybox_home/place.json
   TL_HOME_BUILD_DIR=C:/t/toybox_home "$G" --path . res://boot/boot.tscn
   ```

   You stand on the bank facing the water, the river's bed loud (A5). Press B, T until the pieces tool, the wheel until
   the hotbar shows `ball` (`]` makes it bigger), LMB on the bank in front of you, B. Walk to the ball, E picks it up,
   wade in until the steps splash and press E: it floats off downstream. Q throws it in from the bank instead. Then walk
   east into the village (the nearest game plot is about 140 m away) and enter a game with E: the Home's beds and steps
   fall silent while it plays.

Each item's selftest alone: `bash engine/tools/selftest.sh --block=<file>` with 790-home-touch.sh, 792-home-reveal.sh,
793-home-voice.sh, 805-home-loose.sh, 806-home-carry.sh, 807-home-river.sh, 808-home-rubble.sh, 809-home-movers.sh,
810-home-residents.sh.

## Follow-ups (what to build next)

1. **Make the new rule parts by hand.** A second preset row (or a page) in the Rules tool for lift, drawbridge, shuttle,
   goal (a toy enters: count, reset) and skittles (a toy enters: loosen). Until then builds that move and knock-downs reach
   a person only through ops.
2. **Teach the command bar** (`foreman/prompts/world_edit.md` and its examples) `move`, `turn`, `home`, `loosen`, `reset`
   and `by: "toy"`, so "make this a lift" works as A/1 #3 promised.
3. **Riding for things:** loose things on a mover take its velocity (a kinematic body stepped while it moves) rather than
   meeting a moved wall.
4. **Residents' tally kept** (`residents.json`, a contract change) with a finish-card line beside the player's best; and
   residents who walk the paths when there is no run. A longer course where the hands separate by finishes, read with
   `tl ladder`-style figures by hand.
5. **A barrel kit part and a carry clip** for the figure; steps on a foot-plant frame once the rig has one.
6. **The owner's ear** on the four synth beds and the touch answer's knocks; recorded beds may replace synths under the
   6 Dec registration rule.
7. **The accept flash** of A/1 #8 (a white ink over the kept blocks), if the batch row's thunk is not enough by hand.
8. **Main-only steps:** run `item.selftest` and `ui.selftest` on a merge candidate in the main checkout, and build
   `rinkcli-thirdjam.exe`, so the full tier can be green there.
9. **Perf on a quiet machine:** the third tier's `perf` could not run (other sessions' work kept the machine busy); run
   `tl check --tier full --only perf` on this branch when the machine is clear, before a merge.
