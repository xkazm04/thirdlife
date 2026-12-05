# N1 look journal

Start 2026-11-11 00:03:32 (time-box ends 01:23:32; gates and report from 01:13).

## Step 1: look.sh and the before set (00:06 to 00:09)
- Wrote `engine/tools/look.sh` (shots, sheet, px, one).
- `look.sh shots look/before`: 12 seed frames + lab hero, 1 m 44 s for the set.
- Before stats (k.sh stats main hero, 2560x1440): see below.
- Before stats: main hero draw_calls 245, primitives 1670668, objects 268; two_rinks hero draw_calls 222, primitives 1700366.

## Step 2: lines (00:09 to 00:13)
- `ink_post.gdshader` rewritten around four opposite tap pairs on two rings (same 26 texture reads as before):
  width by distance (`near_px` 4.2 near, `outer_px` from `bold_far`), damped width noise (`even`), soft flank (one wide
  tap = part tone), thin-member rule (both opposite taps see background -> hairline on the lower right only, no crease
  line), crease distance rule (`inner_near`/`inner_far`).
- `TLStyle._apply_view`: SMAA on the host viewport (`env.line_aa`), because the ink quad is not multisampled.
- Looked at `look/wip/crop_hero_a.png` and `crop_wall_a.png` (before | after at 100 %): scaffolds and crane lattices are
  coloured bars again instead of black wire; the hero's contour is bold and smooth. Kept.

## Step 3: colour (00:13 to 00:17)
- style.json: sun #ffd9a0 x1.12 at 21 degrees (was #ffc488 x1.25 at 11.5: orange, and whole seed venues lay in forest shadow),
  shade #5a60c0 k 0.70 (was #34306e k 0.78: crushed greens), bounce 0.3, grade sat 1.24 / contrast 1.14 / split 0.06
  (was 1.34 / 1.22 / 0.09), fog #d9b6a8, tarmac #66666e (was purple grey).
- Looked at `look/wip/quad_b.png`, `quad_c.png`: grass is green, ice is white with a cool shadow, tarmac grey,
  shadows violet against warm light. Kept.

## Step 4: cameras (00:14 to 00:18)
- `tl_cameras.gd`: frame(), subject_px(), shake(), set_subject(), subject_of(); TL_LOOK_PX=1 prints the size every 30 frames.
- `tl_chase_cam.gd`: fov 58, `follow` (place) split from `stiffness` (heading), smoothed aim, snap().
- `tl_orbit_cam.gd`: fov 50, eased focus/yaw/pitch/distance (`smooth`), raw yaw untouched (yaw_basis feeds the walker).
- Seeds: wall frames the walker at 0.26, drive frames the car at 0.2, paddle court view steeper and tighter + set_subject.
- `look.sh px 1500`: paddle 0.087/0.102/0.124, drive 0.169/0.184/0.279, wall 0.259/0.273/0.284 (min/median/max).

## Step 5: ground (00:18 to 00:23)
- `tl_kit_terrain.gd`: near and far ground that is not steep gets one colour and one normal per grid vertex (tri_n) instead of
  one per triangle; steep faces stay faceted. Positions, triangle count, collision unchanged.
- `toon.gdshader` class ground: tufts (three tapered strokes, grass only), pebbles (disc with a dark rim, anywhere), two-tone
  patches with a crisp wobbly edge, one drawn edge where grass meets dirt.
- Looked at `look/wip/wall_d.png` (triangles gone from the yard; first try drew tufts on dirt like bird tracks: fixed, tufts are
  grass only) and `look/wip/hero_g.png` (far hills smooth). Kept.

## Step 6: light (00:20 to 00:23)
- Engine SSAO with light_affect 1, intensity 2: PSNR 57 dB against the frame without it on the cabin crop: nothing visible.
  Removed from data; `ssao_enabled = false` stated in code with the reason.
- Contact shade drawn by the ink pass instead (`ink.ao_k`, 8 more depth taps): `look/wip/crop_wall_f.png` shows the violet
  foot under the barrier blocks. A per-pixel turn of the taps speckled flat grass: fixed pattern now. Kept.

## Hashes after camera + shake lines (00:23): bc93a9a4c892 / b9adbb1967e3 / da4bdc3f65cc (unchanged). Lint bypasses [].
Gates started in the background at 00:23 (scratchpad gates1.log).

## Step 7: second round (00:25 to 00:36)
- Far blur tried at 0.06 and 0.02 (`look/wip/crop_hero_h.png`, `crop_hero_i.png`): it softens far contours the concept
  keeps crisp. Off in data (`env.dof_far` 0); the option stays.
- Dirt got scratches and grit, tufts only on grass (`look/wip/wall_i.png`); tufts stand upright on screen
  (`look/wip/paddle_k.png`; the first version looked like bird tracks from above, `paddle_j.png`).
- Paddle court camera cut the near wall and lost the paddle (subject_px 0.000 at one sample): pulled back, min 0.094.
- Sun painted at 8 degrees while the light stays at 21 (`sky.sun_draw_elev`, `look/wip/pair_l.png`).
- Tarmac under the warm light read brown: palette tarmac moved to a blue grey #5c6478 (`look/wip/pair_m.png`).
- First background gates: selftest 63/0, seeds 24/0, kit 86/0. NOTE: lines in another date format appeared inside
  scratchpad/gates1.log (some other writer used the same file name); the final gates go to a uniquely named file.
- Motion: `TLStyleFx.squash` and `TLStyleFx.trail`, checked by a scratch probe outside the project
  (`look/wip/motion_probe.png`: ball squashed to 1.10 x 0.82, scale back to 1 and helper node gone at the end, trail
  drawn). Shake lines in the three seeds. Hashes unchanged after the shake lines.
- Docs: `look/API-cameras.md`, STYLE.md section "N1 look pass". Overcast style still loads and draws
  (`look/wip/hero_overcast.png`); `k.sh validate`: 7 files, 0 failed.
- `engine/look/.gdignore` added: Godot was importing every capture in this folder as a project resource.

## Step 8: final set (00:36 to 00:38)
- `look.sh shots look/after` (13 frames), `look.sh sheet` -> `look/sheet_before_after.png`, looked at.
- Stats at 2560x1440: main hero 239 draw calls / 1667300 primitives (before 245 / 1670668); two_rinks hero 221 / 1699918
  (before 222 / 1700366).
- `look.sh px 3000`: paddle court 0.094 / 0.109 / 0.128, drive chase 0.166 / 0.184 / 0.279, wall player 0.259 / 0.276 / 0.289.
- Final gates started 00:38 (scratchpad n1look_gates_final_<pid>.log): selftest 63 passed 0 failed (00:41), seeds 24 passed
  0 failed (00:45), kit 86 passed 0 failed (00:46). Hashes bc93a9a4c892f2ab / b9adbb1967e36108 / da4bdc3f65cc07ae.

## Step 9: one more line step (00:46 to 00:50)
- `ink.outer_px` 2.8 -> 3.4, `near_px` 4.2 -> 4.4, `bold_far` 60 -> 80: mid-distance contours a little bolder
  (`look/wip/crop_yard_n.png`, `crop_paddle_n.png`: left before the step, right after). Thin members still keep colour. Kept.
- After set and sheet captured again (00:48) and looked at. `k.sh validate` 7 files 0 failed; smoke hashes unchanged;
  main hero stats 239 draw calls / 1667300 primitives.
- All three gates started again at 00:50 on this final state (scratchpad n1look_gates_last_<pid>.log).
- Result (00:57): selftest 63 passed 0 failed, seeds 24 passed 0 failed, kit selftest 86 passed 0 failed.
  Hashes bc93a9a4c892f2ab / b9adbb1967e36108 / da4bdc3f65cc07ae: unchanged. Nothing edited after this run.
- End 00:57 (54 minutes from 00:03:32). Report written as the final message.

# P3 look journal (second pass, with motion)

Start 2026-11-11 10:25 (time-box ends 12:15; gates and report from 11:55). Worktree core-p3, branch core-p3-look2.

## Step 1: a way to judge motion (10:26 to 10:47)
- Before set taken first, from the untouched tree: `look/p3/before/` (12 seed shots + lab hero, village crane views `village/01..03`, hockey arena `hockey_arena.png`)
  and `look/p3/clips_before/` (walk, run, skate, shoot, car, drive chase, wall orbit, village tour, hockey: mp4 + 8-frame strip each).
- `look.sh clip <what> <out.mp4> [frames]`: Godot's movie writer (`--write-movie`, `--fixed-fps 60`, 1280x720, window at 0,1440) then ffmpeg
  -> mp4 + `_strip.png` (8 frames). `what` = paddle|drive|wall (worker in bot mode, the pack's own camera), tour (world-view --walk=tour),
  hockey (site pack), `rig:<kind>:<speed>:<turn>:<view>` = engine/rigs/review/review.tscn (a rig on a marked floor with a tracking camera).
  `look.sh slip <speed> [mode]` = headless foot-slide numbers (a planted foot's ground speed along travel).
- Seed workers segfault when `--quit-after` ends a run inside the movie writer (exit code 139 AFTER the movie is closed); the clips are complete.
- Written down before fixing (from the strips): the biped has a face already (pass 4 reached rigs: eyes with highlights, smile, blink) but at game
  scale it is 3 pixels; head and hands are small; the hockey pack's skaters hold no stick (`stick` defaults false and the pack never passes it);
  the sky is a magenta wash with jagged cloud shards; mesas are one flat brown; grass is one lime; walking feet slide (see Step 3).

## Step 2: characters (10:48 to 11:00)
- Found: pass 4's face DID reach `engine/rigs/` (eyes with highlights, brows, a half-ellipse smile, a blink every 204 frames). Not a face problem:
  the head was 0.37 m on 2.0 m and the whole face is 3 px at game scale. The hockey pack (`site/ice-hockey-three-against.../scripts/main.gd:53`)
  builds skaters with `mode = skate` and colours only: `stick` defaults to false, so there was never a stick.
- `tl_rig_biped_mesh.gd`: head x1.24 about the base of the head and dropped 9.5 cm onto the collar (top stays at 2.0 m, `HEAD_K`,
  `final_bones()` moves the face bones with it), hands x1.38 about the wrist, bigger eyes/brows. Hockey kit when `headgear` resolves to helmet:
  team-colour helmet shell with a white stripe, brim and ear guards, white hem band and back number patch.
- `tl_rig_biped.gd`: new params `prop` (auto | none | stick | hammer) and `headgear` (auto | none | helmet); auto = stick + helmet in skate mode, so
  existing hockey packs get both without a change. Stick: shaft 0.05 x 0.065 (was 0.035 x 0.05), light wood, blade 0.38 long x 0.13 (was 0.30 x 0.08).
  Hammer prop for the work clip. Metrics height unchanged; triangles +about 350.
- Looked at: `look/p3/wip_skate_close_strip.png`, `look/p3/wip_face70.png`, `look/p3/wip/hockey_a.png` (stick and helmet read from above at 55 px).

## Step 3: motion (11:00 to 11:20)
- Foot slide, measured (`look.sh slip <v> walk`, planted foot ground speed along travel, stance frames only, mean m/s; ideal 0):
  before 0.88 at 1.0 m/s, 1.18 at 1.4, 1.64 at 2.2, signed mean -0.9 .. -1.6 (the planted foot moved BACKWARD: moonwalk, the swing was too large for the cadence).
  The fix is the swing amplitude as a function of speed (`_stride_amp`, 0.62 .. 0.78): after 0.30 / 0.42 / 0.61, signed mean about +0.05 .. +0.08.
- Chase camera: follow 0.3 -> 0.18, aim 0.5 -> 0.3, stiffness 0.12 -> 0.07. Measured with the new `TL_LOOK_CAM=<file>` log (drive seed, 1800 frames):
  position jerk p95 116 -> 89 m/s3, max 239 -> 157; the car stays 0.158 .. 0.254 of the frame height (was 0.166 .. 0.279).
  Orbit camera (wall seed) was already smooth: position jerk p95 116 m/s3, aim steady.
- Vehicle rig: the drawn steering, body roll, throttle pitch, brake pitch and the flame ease toward what the controller asks (steer 0.3 / frame, nitro 0.35 up and 0.12 down).
- Effects (`look.sh clip rig:fx`, `look/p3/wip/fx_before_strip.png`): dust and smoke were nearly invisible on pale ground; sparks, flame and goal flash appeared
  at full size on their first frame. Dust alpha up, dust and smoke bigger, the three flashes grow in (`_hump`).

## Step 4 and 5 and 6 and 7: lines, sky, far cliffs, grass, light (11:00 to 11:16)
- ink: outer_px 3.4 -> 4.0, near_px 4.4 -> 4.8, bold_far 80 -> 140, thin_near 25 -> 60, thin_far 110 -> 220, outer_far 0.5 -> 0.7 (mid distance keeps its width).
- sky.gdshader: the clouds are drawn clumps on the dome (azimuth, elevation), three flat tones from the slope towards the sun and an ink contour on the
  shade side; the gradient reaches mauve and blue sooner; new palette (horizon #ffc07c, mid #f2907c, upper #8468b8, zenith #4e56b2); less broad sun glow.
- toon.gdshader class rock: far strata (bands of world height with a tone each, ink seams never thinner than a pixel, vertical streaks) so mesas and cliffs
  keep their drawing at 300 m; palette.cliff #8c7088 (purple grey, was pinkish brown).
- grass: two-scale soft patches from warm olive-yellow to cool blue-green; the crisp patch edge of N1 made soft.
- light: cool rim on the shade side (`toon.rim2`, `rim2_k`, global `g_rim2`), bounce_k 0.3 -> 0.42.
- Hashes after all of this: bc93a9a4c892f2ab / b9adbb1967e36108 / da4bdc3f65cc07ae (unchanged).

## Step 5: second round and the final set (11:16 to 11:50)
- Clouds were pale and ghostly against the peach sky: warmer gold body, mauve underside, stronger contour (`cloud` #ffcc98, `cloud_shade` #9a54a8, `cloud_line` 0.7).
  Looked at `look/p3/wip/02_overview_hill.png`. Kept.
- Grass patches strengthened (scale 0.034, warm 1.18/1.05/0.56, cool 0.70/0.95/0.90) after the first pass read as one lime from the hill (`look/p3/wip/hockey_b.png`,
  `03_overview_high.png`: soft olive and blue-green patches, no hard edges from the shader). The yellow and dark-green HARD polygons in `03_overview_high.png` are the
  world's own landscape patches (`engine/kernel/world/landscape.gd`, not mine): they are the angular mottle seen from above; see PATCHES-P3.md item 4.
- Rig helmet rebuild guarded (`_helmet_built`): a runtime `mode` change rebuilds the mesh only when the headgear actually changes.
- Gate chores: `node devx/bin/tl.mjs arch --index` (docs/generated/API-INDEX.md was stale after the mesh constants and the headgear arguments changed; a generated file),
  `bash engine/tools/k.sh docs` (RIGS.md and KIT.md generated tables: new `prop` / `headgear` rows).
- Final set: `look/p3/after/`, `look/p3/clips_after/`, `look/p3/sheet_before_after.png` (the N1 sheet layout, my before and after), `look/p3/sheet_p3_concept.jpg`
  (concept, hero before, hero after, village before, village after, hockey after), `look/p3/pair_hockey_before_after.png`, `look/p3/crop_crane_before_after.png`.
  Three captures failed once under load (`FAIL` line of look.sh shots) and were retaken alone.

# House look sheet: the BEFORE of the week (WP-02-01 + 02, night of 5 Dec 2026, lane look)

`bash engine/tools/looksheet.sh sheet .tl/look/house-before` (play camera, HUD off, 1280x720, seed 1, frames 600 and 1500)
-> `engine/look/house/2026-12-05-before/` (`sheet.jpg`, `sheet.txt`, `stats.json`). Board 2 through the same line: YAVG
146.7, SATAVG 56.0. Bands (mean of the two shots over the board's):

| Game | Kind | Luma | Sat | Band |
|---|---|---|---|---|
| hokej | hall | 0.92 | 0.17 | none (hall) |
| robot_soccer | cel | 0.93 | 1.04 | PASS |
| arsenal_hockey | hall | 0.95 | 0.18 | none (hall) |
| half_court | cel | 0.60 | 0.75 | FAIL (red first holds with the HUD off) |
| bumper_kart_football | cel | 0.89 | 1.00 | PASS |
| shield_wall | cel | 1.10 | 1.02 | PASS |
| biplane_duel | cel | 0.95 | 0.77 | FAIL (saturation) |
| hockey | cel | 1.38 | 0.47 | FAIL (a white ice sheet fills the frame) |
| parkour | cel | 0.94 | 1.04 | PASS |
| seed_paddle | cel | 1.22 | 0.92 | FAIL (luma: ice and white boards) |

What the eye sees, two worst things per game (sheet opened by the builder):
- hokej: the hall reads warm and whole; the camera at frame 600 frames a fallen skater against an empty middle of ice.
- robot_soccer: a bare field to the horizon, no stands, no crowd, nothing beyond the wall; the steel wall reads plum and
  a cloud shadow puts half the field in the dark band (plan 02 F5, F11, F12).
- arsenal_hockey: as hokej; the far half of the frame is ice with tiny figures at frame 1500.
- half_court: the dark apron is the lower third of the frame; the worn patches read as dark rectangles on the court.
- bumper_kart_football: pink and purple walls stand in the sky with a hard corner in front of the style's own sky and
  clouds; the two teams' karts are the same red and white stripes.
- shield_wall: seven stands of empty seats; the concrete towers behind are blank slabs.
- biplane_duel: the valley washes to a grey-violet haze toward the horizon (low saturation); the fields are pale.
- hockey: the white ice and the low sun's highlights burn the frame; the stands are empty.
- parkour: frame 600 is a tangle of scaffold poles in front of the figure; frame 1500 looks into an empty meadow.
- seed_paddle: the ice court is a white plate filling the frame; one stand of empty seats.

The four FAIL rows are findings, not tuned away: the bands stay as the plan set them (no row band without a decision).
