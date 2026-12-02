# Graphics: week plan (2026-12-01)

## 1. Verdict in ten lines

1. The world is at its target. The Home at noon measures like the owner's board 2 (mean luma 148.8 against 146.6,
   mean saturation 55.9 against 56.0, committed stills); crisp cel has been the default look since the 20 Nov ruling.
2. The games do not read as one product. Hokej and Arsenal are drawn in thirdjam's hall (emission, Unreal's film
   curve, felt figures). The other games are cel, and three of them bring their own palette, a hand-built sky, or
   scenery made by a workaround.
3. The bypass counter finds no hand-made material, light or sky in any house pack, and it is blind. 116 pack-local
   colors, a "sky" made of 340 m walls and scenery made by stripping kernel bodies all pass lint, and the Foreman's
   kit gate reads only that counter.
4. The style already holds what the games tried to hand-roll (dusk, lamps, water, drawn planks, glowing keys), but a
   pack has no call to reach it. The kit has no crowd and no paint lines, so four packs wrote their own.
5. The one outcome this week buys: every outdoor house game takes its sky, light, colors and venue from the style and
   the kit, proven by a headless audit in the gate and a contact sheet in `engine/look/`.
6. Three packages carry it: `TLStyleMood` (time of day, lamps, cloud shadows, shadow reach), a venue kit (crowd,
   awning, bunting, paint helpers), and look passes on kart, robot soccer and half-court.
7. Left out on purpose: figures and their sculpt (03), effects (04), frame time (07), HUD (10), any re-skin of hokej
   or Arsenal, any new shader, any new material model.
8. Dead weight is named, not removed without the owner: the diorama model (385 of 965 lines of `toon.gdshader`, five
   more shaders, a style file, a figure build) and the classic look still ride on main.
9. Two things outside this plan change its ground: the branch `d01-challenge` of today (strict style keys, a tools
   driver library, a pack lineage ledger; not on main) and three other areas that each plan a kernel API minor.
10. One owner decision frames everything and blocks nothing: is thirdjam's hall a second house look for rink games,
    or the look every game should grow toward? This plan assumes the first.

## 2. Current state (evidence)

Basis: `main` at `e58344b0` (2026-12-01 15:03), read only. Nothing was run in Godot. Counts come from `git grep` on
that commit. Picture figures were measured for this plan with `ffmpeg -vf scale=640:-1,signalstats` on stills that
are committed in `docs/shifts/`; those stills have the HUD on. Color distances are CIE76 (Lab from sRGB) against the
palette of `engine/style/style_crisp.json`. "Seen" means I opened the image.

Measured stills (ratio = value over board 2's):

| Still | Mean luma | Ratio | Mean saturation | Ratio |
|---|---|---|---|---|
| Board 2, `docs/shifts/2026-11-20-night/target/2-crisp-cel.jpg` | 146.6 | 1.00 | 56.0 | 1.00 |
| Home, noon, `docs/shifts/2026-11-27-day/lanes/DN-night/dn-noon.jpg` | 148.8 | 1.01 | 55.9 | 1.00 |
| Home, dusk, `.../DN-night/dn-dusk-2.jpg` | 98.6 | 0.67 | 45.2 | 0.81 |
| Shield wall, `docs/shifts/2026-11-29-night/lanes/G-shield/stills/s5_keyline_10s.jpg` | 143.8 | 0.98 | 51.2 | 0.92 |
| Robot soccer, `.../G-robot/stills/step2_low_rover_match.jpg` (8 frames) | 133.6 | 0.91 | 50.0 | 0.89 |
| Kart, `.../G-kart/stills/s1_t9s.jpg` | 129.1 | 0.88 | 47.4 | 0.85 |
| Half-court, `.../G-court/stills/match_start_f60.jpg` | 84.6 | 0.58 | 33.2 | 0.59 |
| Hokej, `docs/shifts/2026-11-24-night/lanes/K7-look/media/r3_match_still_ours.jpg` | 142.0 | 0.97 | 12.0 | 0.21 |

### What is good and must not break

**F1. The world's look is the board.** (seen and measured)
- Crisp cel is what an unset `TL_STYLE` loads (`engine/style/tl_style.gd:14-26`). The owner's ruling:
  `docs/shifts/STATE.md:133-137` ("lets pick crisp cel as the baseline"; reasons: readability for minigames, cost,
  "one look to keep right for every new kit part"). Later: the World is "very nice" (`STATE.md:109-113`).
- The Home at noon equals board 2 in the table above; dawn, dusk and night exist as values only
  (`engine/style/day/style_day.gd`, `style_crisp.json:546-573`).
- It is held by tests that this plan keeps green: `celsurf.` (9 cases, `engine/tools/selftest.d/610-celsurf.sh`),
  `home.look`, `home.look2`, `home.daynight` (blocks 764, 768, 776), `style.cel.*` (600 to 603), and by the crawl
  figures in `engine/style/STYLE.md:295-304`.
- Shield wall, the duel and parkour build their venue from one kit layout and palette keys
  (`engine/packs/shield_wall/scripts/main.gd:67`, `data/venue.json`). They already read as the house look.

**F2. The hall is a careful port and the owner accepted the game it belongs to.** (seen)
- `engine/cores/rink/arena/rink_arena.gd:61-110` dresses 980 baked instances in `TLStyleArena` materials;
  `:116-135` hands the rig's light to the style. The owner on 24 Nov: "hockey feel like thirdjam" (`STATE.md:91`).
- Its cost is on record: 0.18 ms GPU for the hall (commit `0e698c43`), 0.80 against 0.58 ms GPU with the four key
  shadows and ten skaters at 1280 x 720 (`engine/style/STYLE.md:383-384`).

### What costs the product

**F3. Two rendering languages ship side by side, and the record holds two art directions.** (seen, read)
- Hall: every surface writes its picture as emission from up to 24 spot lights through Unreal's film curve
  (`engine/style/tl_style_arena.gd:1-20`), figures are felt (`engine/rigs/skater/look/tl_rig_skater_look.gd:3-9`),
  the ink is switched off for them (`rink_arena.gd:123-126`). Cel: one palette material, one sun, flat bands, ink.
  Hokej's still has a fifth of the board's saturation (table).
- Direction A: board 2, crisp cel (F1). Direction B: the concept brief of 25 Nov calls hokej "felt-and-clay
  surfaces, a warm wooden barn" and asks for targets "a clear step above the hokej reference"
  (`docs/shifts/2026-11-24-night/concepts/BRIEF.md:3-14`); the per-game target stills in that folder are themed
  venues in warm light (seen: robot soccer, kart, half-court, shield wall, biplane).
- The hall look carries one admitted fudge: `TONE_GAIN` 6.0, "NOT a thirdjam number and not derived"
  (`rink_arena.gd:20-25`).
- Cost: a new game cannot tell which look it is meant to wear, and no ruling says. Decision 1.

**F4. The kart game builds its own sky out of walls.** (seen, read)
- `engine/packs/bumper_kart_football/gen/pier/scenery.gd:110-146` builds four color bands as vertical quads 110 m
  behind and 170 m beside the pitch, up to 70 m high (`data/look.json:99-104`, `:212-213`), a half sun and sea
  glints. `scripts/view/view.gd:164-168` paints them with `TLStyle.flat_material`.
- They are lit geometry: in `G-kart/stills/s1_t9s.jpg` the same band reads purple on the back wall and pink on the
  side wall, with a hard corner, while the style's own sky, clouds and sun stand above them.
- The pack's time of day is dead data: `look.json:93-98` and steps 1 to 3 (`:108-154`) are never read;
  `view.gd:164` takes `steps[0]` once.
- The verdict's open items for this game are look items: "the boost pads are hard to read, and the teams look alike"
  (`docs/shifts/2026-11-29-night/VERDICT.md:73-74`).

**F5. Robot soccer is a bare field.** (seen, read)
- `engine/packs/robot_soccer/gen/pitch.gd:21-45` builds grass, lines, walls, goals; `:170-174` an apron and a
  120 m slab of `grass_dark`. `scripts/main.gd:65` drops the hall ("robot soccer plays outdoors") and nothing
  replaces it: no stands, no crowd, no backdrop. The stills show a lime field and a strip of horizon.

**F6. Half-court is 42 percent darker than the board and its scenery is made by a workaround.** (seen, measured, read)
- `engine/packs/half_court/scripts/arena.gd:42-52`: `_mesh` calls `TLBodies.make(...)`, takes the visual child
  out and frees the body. Every arch, pier, crown, leaf pile and onlooker is made this way.
- `arena.gd:58-69` stacks 2 mm plates at 3, 8, 9.5 and 10.5 mm (`data/arena.json` `paint`): apron, court, key and
  seven "worn" patches. In the stills the patches read as dark rectangles, not wear.
- The apron is `#4a4140` over 27 x 26 m (`data/arena.json` `colors.apron`); the lower third of the play frame is one
  dark field. Luma ratio 0.58, saturation ratio 0.59 (table).
- The "dusk lamps" are boxes whose visibility flips at 150 s (`arena.gd:177-189`, `:214-220`); they light nothing.

**F7. Three packs carry palettes of their own.** (read, computed)
- Kart `data/look.json`: 60 distinct hex colors, 27 farther than a distance of 12 from every palette key (19 of
  those are the dead sky steps). Half-court `data/arena.json`: 23 distinct, 4 farther. Biplane scripts and
  generators: 33 distinct `Color(r, g, b)` literals, 4 farther. Total 116; 81 sit within 12 of an existing key.
- 8 `TLStyle.flat_material` call sites in two packs (`biplane_duel`: `gen/harvest.gd`, `gen/planes.gd`,
  `scripts/main.gd`, `scripts/scenery.gd`; `bumper_kart_football`: `gen/kart_flat.gd`, `gen/pads.gd`,
  `gen/pier/batch.gd`, `scripts/view/view.gd`). The biplane paints kit parts over with it
  (`scripts/scenery.gd:52-58`, `:77-179`).
- `flat_material` is one material and one texture per color (`engine/style/tl_style.gd:272-290`), carries no
  material class (no drawn planks, plates or courses) and writes emission 0 (`:282`): a pack-colored lamp cannot
  glow. The palette has glowing keys (`style_crisp.json:282-290`, `:457-459`).
- The kart draws about 257 separate box nodes for boards, goal frames and lines (`view.gd:39-113`, counted from
  the loops) and lays plank quads over a kit `ground_patch` whose `wood` class already draws planks
  (`scenery.gd:22-32`, `data/venue.json`).
- The kernel does the same on a small scale: a body made without a `color` gets a hard-coded RGB per material id,
  not the palette's (`engine/kernel/standin/tl_standin.gd:119-129`).

**F8. The bypass counter cannot see any of it.** (read)
- Lint counts `StandardMaterial3D.new()`, lights and environments (`engine/kernel/runner/lint.gd:169-172`) and
  primitive meshes only in `scripts/` and `tests/` (`:173-176`, `:436-437`); a generator under `gen/` counts once
  as `kit_parts_added` (`:453-454`). By those two rules (primitives `style` and `kit`) the ten house packs hold
  two entries, both in `biplane_duel/scripts/main.gd:67-69`. `tl arch` rule `module-walls` repeats the material
  and light rule for tracked packs.
- The Foreman's kit gate fails a round only when `composability.bypasses.length` rises or kit use falls
  (`foreman/src/foreman.ts:1400-1427`). The editor copies the house games (`STATE.md:16-17`), so the house games
  now teach every pattern of F4, F6 and F7 with a clean lint report.

**F9. The style has no call for mood, so three packs hand-rolled time of day and all three attempts are dead.** (read)
- Kart: F4. Half-court: F6. Biplane: `scripts/scenery.gd:14`, `:52-57` keeps a `tinted` list "for the evening
  tint" that nothing reads.
- The style can already move sun, shade, fog, sky, water, grade and lamps through dawn, dusk and night
  (`engine/style/day/style_day.gd:41-52`, `:254-302`), but only the Home's clock may call it (`:5-7`).
  `TLStyleHall.apply` is the one light entry a pack has (`engine/style/tl_style_hall.gd:21`).
- A user's "dusk" wish on Arsenal could not be built on 25 Nov and is an open ask
  (`docs/shifts/2026-11-25-day/VERDICT.md:79-80`, `:162-163`).

**F10. The kit has no crowd and no paint, so packs copy each other.** (read)
- Four line painters: `robot_soccer/gen/pitch.gd:75-91`, `hockey/gen/neon_hook.gd:19-31`,
  `bumper_kart_football/scripts/view/view.gd:98-113`, `half_court/scripts/arena.gd:58-69`. Three hand-built goals
  (`pitch.gd:131-163`, `view.gd:66-96`) beside the kit's `goal` (`engine/kits/tl_kit.gd:90-91`).
- `stands` are empty seats (`tl_kit.gd:38-41`); the hall has 664 fans (`engine/tools/selftest.d/840-rink-arena.sh`
  head). No cel game has a crowd except half-court's 12 box onlookers.
- The owner was asked for a kit lane on 25 Nov and has not answered (`2026-11-25-day/VERDICT.md:164`).

**F11. Cloud shadows drift through arenas and, by the code, through the hall.** (read; not seen)
- Crisp sets `cel_cloud` 0.6 in 200 m cells at 3 m/s (`style_crisp.json:48-51`); every toon surface takes them
  (`engine/style/shaders/toon_cel.gdshader:969-988`, `:1011`). Over a 60 m pitch a shape of 80 to 130 m puts the
  whole field into the shade band for tens of seconds.
- `TLStyleHall.apply` sets the sun, its direction and the shade (`tl_style_hall.gd:38-51`) and leaves `g_cel6`
  alone (its only writer is `engine/style/cel/cel_surfaces.gd:48`), so toon surfaces under the hall roof (pucks,
  toys, markers, the cel skater variant) still take cloud shadows.
- `TLStyleHall.clear` calls `TLStyle.install` only (`tl_style_hall.gd:54-63`); install does not write the globals
  (`tl_style.gd:441-514`; `_register_globals` runs from `load_style`, `:122`). The hall's sun color and direction
  stay in the shader globals after `clear`. No caller today; a trap for the next one.

**F12. The default grade turns neutral surfaces plum.** (read; consistent with the stills)
- `engine/style/shaders/grade.gdshader:44-47` multiplies low-chroma half tones by (0.92, 0.71, 1.17) at
  `plum_density` 0.88 (`style_crisp.json:139`). It is the board's plum road shadow. On a venue it also tints every
  dark neutral: the court apron, the robot pitch's steel wall and the kart boards read purple in the stills.

**F13. The style file is not strict, against the contract, and the default file holds dead keys.** (read)
- `TLStyle.check` validates section names, `mat` keys, a required list and ranges (`tl_style.gd:135-185`); any
  other key in `sun`, `toon`, `env`, `fog`, `sky`, `ink`, `grade`, `detail`, `lights` is accepted, and `push` sets
  every key as a shader parameter whether the shader has it or not (`:354-366`). `contracts/README.md:41`:
  "Unknown keys are errors in every schema (manifest, layout, style, job events). A silently ignored key is a
  defect."
- Dead in `style_crisp.json`: `fog.height_falloff` (`:78`, no reader), `sky.cloud_cover`, `cloud_high`,
  `cloud_puff` (`:95`, `:97`, `:100`; `sky_cel.gdshader:6-25` has no such uniform). Changing them does nothing.
- In flight, not on main: `ch-style-A` `778496a2` on `d01-challenge` adds one strict key table and block 615.
  This plan does not repeat it. After it lands one gap remains for a later week: a key that only another model's
  shader reads is still accepted for the active model.

**F14. Dead and doubled models ride on main.** (read, counted)
- Diorama, "not pursued" by the ruling of 20 Nov (`STATE.md:135`): `style_diorama.json` (597 lines), 385 of the 965
  lines of `toon.gdshader` inside `TL_DIORAMA`, `sky_cotton`, `water_resin`, `ink_post_contact`, `dof_tilt`,
  `body_clay` (658 shader lines), `TabletopPost` and `MiniatureLens` (`tl_style_fx.gd:9-77`), a clay figure
  (`engine/rigs/tl_rigs.gd:100`, `:160`), the rows of one of the three looks in
  `engine/rigs/review/fight_golden.txt` (`fight_case.gd:18`), selftest blocks 571, 572, 580, 590. Reachable only
  through `TL_STYLE=diorama`.
- The default look pays for it: five globals `g_dio..g_dio5` are registered on every load and no cel shader
  declares them (`tl_style.gd:409-411`, `engine/style/dio/style_dio.gd:57-71`); the ink node of every style is a
  `TabletopPost` (`tl_style.gd:491-497`); `dio/style_dio.gd` also holds the shader variant loader, the far blur and
  the shadow filter that crisp needs.
- Classic is pinned byte for byte (`610-celsurf.sh:20-22`) and must keep the same 105 palette keys in the same
  order as crisp, overcast and diorama (`celsurf.palette`): one new key is four file edits and a pin update.
- Two toon shaders of about 1,000 lines (`toon.gdshader` 965, `toon_cel.gdshader` 1,044) each carry the kernel
  hooks (`tl_plot`, `tl_clip`, `tl_body`, `TL_VILLAGE`, `TL_WING_CAST`); a new hook is written twice.

**F15. The pack-facing geometry class is outside the API guard.** (read)
- `devx/lib/arch/apiindex.mjs:6` indexes `engine/kits/tl_kit*.gd` only. `TLMesh` (`engine/kits/tl_mesh.gd`) is
  called by house packs (`robot_soccer/gen/pitch.gd:31`, `hokej/gen/tj_rink.gd`, `hockey/gen/neon_hook.gd`) and by
  `engine/templates/rink_game`, and `tl arch` rule `api-v1` (51 classes) would not notice a changed signature.

**F16. There is no instrument for the look of the games.** (read)
- `engine/tools/look.sh:38-41` captures the three seeds. `engine/look/after/` is the classic look of 11 Nov (seen:
  hatching and paper, not today's default). Each lane of 29 Nov wrote its own film script
  (`docs/shifts/2026-11-29-night/lanes/*/tools/`). Nothing puts the ten dungeons on one sheet or says what a pack's
  picture is made of.

**F17. Known costs of the look (for area 07; not measured here).** (read)
- The ink pass reads about 25 depth and 10 normal texels per pixel with crisp's `thin_rings` 1
  (`engine/style/shaders/ink_post.gdshader:98-133`, `style_crisp.json:133`); in the hall with felt figures its
  result is faded to nothing and the pass still runs (`rink_arena.gd:125-126`).
- Crisp asks for shadow filter quality 5 over a 235 m reach in four splits on an 8192 map
  (`style_crisp.json:8-13`, `engine/project.godot:39-40`) and cuts the result to a line (`toon_cel.gdshader:1011`).
  A venue is 60 to 120 m across.
- Cel measured about 1.1 times classic on the GPU on a busy machine (`docs/shifts/2026-11-20-day/VERDICT.md:27`).

## 3. Targets and how they are measured

Every figure below is a property of a picture or of a scene tree. None is a difficulty figure and none claims fun.
Where a bot is named it only moves the game to a frame; frames are physics frames at 60 Hz.

| # | Target | Instrument | Baseline | End of week |
|---|---|---|---|---|
| T1 | No house game builds its own sky | `look.audit` figure `sky_walls` (WP-02-01, built day 1) | kart: four band meshes and a sun, read from `scenery.gd:127-141`; the first audit run records the count | 0 in all eleven audited packs |
| T2 | Colors come from the palette | `look.audit` figure `flat_colors.far` (distance 12 or more from every palette key) | static count: kart 27 of 60, half-court 4 of 23, biplane 4 of 33 | 0 in kart scenery, half-court and biplane; the vehicles' own paint is counted and listed, not gated |
| T3 | Outdoor cel games sit in the board's light | `looksheet.sh` bands (WP-02-02): play camera, HUD off, two frames per game; mean luma within 0.85 to 1.15 of board 2 and mean saturation at least 0.80 of it, both through the tool's own conversion | with HUD on: half-court 0.58 and 0.59 (fails); kart 0.88 and 0.85; robot 0.91 and 0.89; shield 0.98 and 0.92 | every game of kind `cel` in its band; a game with another mood carries its own band and the reason in `house.json` |
| T4 | Team venues are dressed | `look.audit` figures `kit_parts` and `crowd` | robot soccer: no dressing part, no crowd (F5); no cel game has a kit crowd | robot soccer: 16 or more dressing parts and 400 or more crowd instances; shield wall and duel: a crowd on all 7 stands |
| T5 | Scenery is kit or `TLMesh`, not a workaround | `look.audit` figure `pack_meshes`; `lint` figure `look.body_strips` (WP-02-12) | kart: about 257 box nodes for boards, goals and lines, plus the pier bins, karts and pads (day 1 records the total); half-court: every scenery mesh through `_mesh` | kart `pack_meshes` at least 160 below the day-1 figure (110 goal boxes and 55 line boxes become three meshes; the 92 board segments stay single parts); half-court `body_strips` 0 |
| T6 | The look never changes the game | `tl.sh bot --pack=<p> --test=<file> --seed=1`, field `state_hash` before and after each look package | recorded by each package before it edits | equal for every package without new bodies; for robot soccer (new kit parts with bodies) the core's own hash inside the pack state is equal and the moved hash is named |

Thresholds 12, 0.85, 1.15, 0.80, 60 m, 200 m are choices of this plan, not repo figures. They were picked so that
the committed stills sort the way the eye sorts them (the one failing game is the one that looks wrong).

## 4. Work packages

Conventions for every package:
- Godot comes from `TL_GODOT` or `.tl/local.json` (`node devx/bin/tl.mjs doctor`). Headless unless a picture is
  needed. Windowed captures go through `bash engine/tools/tl.sh capture`, which places and locks the window.
- A new engine `.gd` file needs its `.gd.uid` committed (`tl arch` rule `uid-orphans`; `bash engine/tools/tl.sh
  import` writes it). Pack scripts and kernel examples have none.
- No tracked `.gd` may pass 600 lines (`tl arch` rule `size-ratchet`). At the limit today:
  `engine/kernel/runner/lint.gd` (600), `engine/style/tl_style_fx.gd` (600); near it: `engine/style/tl_style.gd`
  (588), `engine/kits/tl_kit_parts.gd` (552). `engine/kits/tl_mesh.gd` (642) is held and may not grow.
- Selftest blocks 880 to 889 are this plan's (free on main at `e58344b0`; 615 is taken by `d01-challenge`, 721 to
  723 by area 04, 940 to 945 by area 03).
- A kernel API addition takes the next free minor at landing (`engine/kernel/runner/manifest.gd:7` is 1.31; areas
  03, 04 and 10 also plan one). After the bump: `engine/kernel/API.md`, then `node devx/bin/tl.mjs arch --index`.
- Raw captures stay under `.tl/`. Only JPG stills and sheets are committed.
- Before every commit `node devx/bin/tl.mjs check --tier fast`. Before `landable`, the acceptance commands of the
  package and `node devx/bin/tl.mjs check --tier full --only packs,kit.selftest` when a pack or the kit changed.
- Precondition for day 2 and later: the Director says whether `d01-challenge` is on main. If it is, cut worktrees
  after it. If it is not, do not edit `engine/tools/look.sh`, and keep edits to `engine/style/tl_style.gd`,
  `engine/style/day/style_day.gd` and `engine/style/tl_style_arena.gd` to the lines each package names.
- Each package names its context of `context-map.json`. The change rules, from `docs/OWNERSHIP.md`:

  | Context | Change rule |
  |---|---|
  | kernel | `engine/tools/selftest.sh` stays green; API additions update `engine/kernel/API.md`; `engine/JOURNAL.md` is the engine's history |
  | kit | references nothing outside itself; `tl arch` module-walls; `engine/kits_lab` is the kit's layout lab |
  | rigs | references nothing outside itself; `tl arch` module-walls |
  | style | references nothing outside itself; `tl arch` module-walls |
  | packs | every house game passes all verbs (`tl check --tier full --only packs`); `engine/packs/README.md` |
  | look | stills and journal only |
  | engine-tools | usage headers agree with verbs.json (`tl arch` verbs-contract); `tl check --tier full` |
  | devx (`assets/**`) | `tl check --tier fast` |
  | docs | docs in the same commit; `docs/generated/**` only from its generator |
  | contracts | Director only; builders propose in reports |

### WP-02-01: the look audit (headless) (M)

- **Goal.** One command prints, for each house game, what its picture is made of. A ratchet in the kernel selftest
  keeps each figure from rising.
- **Why.** F7, F8, F16. Targets T1, T2, T4, T5.
- **Files.**
  - new `engine/kernel/runner/look_audit.gd` (no `class_name`; `static func of(root: Node3D) -> Dictionary`);
  - `engine/kernel/runner/worker.gd` `_end_run()` (`:450-463`): inside `if loaded:` and before `life.teardown()`,
    when `OS.get_environment("TL_LOOK_AUDIT") != ""`, print one line `[look] audit <json>` (the pattern of
    `TL_LOOK_PX`, `engine/kernel/api/tl_cameras.gd:45`). Note that `worker.gd:241` already has a `_census`: that is
    the entity count; do not reuse the word;
  - `engine/style/tl_style.gd` `flat_material()` (`:264-269`): before the lock, count the asked color in a private
    `static var _asked: Dictionary` (key `c.to_html(false)`); add `static func _asked_colors() -> Dictionary`.
    Names that start with `_` are outside the API contract. It must record headless too;
  - new `engine/kernel/examples/bad_sky/` (`pack.json`, `scripts/main.gd`, `gen/sky.gd`, `tests/bot_idle.gd`):
    a kit `ground_patch`, one quad 300 m wide and 40 m tall at z = -120 in `TLStyle.flat_material(Color("#ff8aa6"))`
    and one box in `Color("#00ff66")` (both far from every palette key). The pack declares the capabilities `kit`
    and `style`. Lint passes it with `"bypasses":[]`: the fixture is also the proof of F8;
  - new `engine/tools/lookaudit.sh`, new `engine/tools/look/audit_baseline.json`;
  - new `engine/tools/selftest.d/880-look-audit.sh`;
  - `engine/kernel/API.md` section 16, one paragraph on `TL_LOOK_AUDIT`; one entry in `engine/JOURNAL.md`.
- **Decisions made.**
  - Figures: `mesh_nodes` (MeshInstance3D and MultiMeshInstance3D under the pack root); `kit_parts` (nodes with
    meta `tl_kind`) and `kit_kinds` (count by kind); `pack_meshes` (MeshInstance3D with a mesh that is not under a
    node with meta `tl_kind`, not under a node named `Layout_*`, not under a rig, a rig being a node that answers
    `family`); `far_meshes` (pack meshes whose every vertex is 60 m or more from the pack origin in the ground
    plane and whose box is 3 m or more tall); `sky_walls` (far meshes 200 m or more across); `flat_colors`
    `{asked, exact, near, far}` from `TLStyle._asked_colors()` against the loaded palette, `near` below a distance
    of 12; `crowd` (sum of `multimesh.instance_count` under nodes of kind `crowd`); `triangles`
    (`TLKit.triangles(root)`); `mood` (`TLStyleMood.asked()` when that class exists, else "").
  - Vertices: `surface_get_arrays(i)[Mesh.ARRAY_VERTEX]` for an `ArrayMesh`, the corners of `get_aabb()` for a
    primitive mesh, both through the node's transform relative to the pack root. It works headless.
  - The four constants live at the top of `look_audit.gd`: `FAR_M 60.0`, `TALL_M 3.0`, `WALL_M 200.0`,
    `NEAR_DE 12.0`. The distance is CIE76 in Lab from sRGB.
  - `lookaudit.sh audit [--targets] [pack folder ...]`: default packs are every folder of `engine/packs/` with a
    `pack.json` (ten today) and the other `pack` entries of `engine/boot/dungeons.json` (`seeds/seed_paddle`):
    eleven. For each it runs `TL_LOOK_AUDIT=1 bash engine/tools/tl.sh smoke --pack=<dir>
    --frames=120`, takes the `[look] audit` line and prints `PASS audit <pack> <figures>` or `FAIL audit <pack>
    <figure> <value> over <max>`. Exit 0 pass, 1 a figure over its limit, 2 no audit line or no Godot (a run that
    printed nothing is never a pass).
  - `audit_baseline.json`: `{"packs": {"<folder>": {"max": {"sky_walls": n, "flat_colors.far": n,
    "pack_meshes": n}, "target": {...}, "note": "..."}}}`; a key of `max` or `target` is a figure's name, with a
    dot for a member. No `schema` key (a `tl.<name>/<n>` string would need a contract line). Unknown keys are
    errors when the tool reads it. `max` is what day 1 measures; `target` is section 3.
  - Block 880: `look.audit.fixture` (`bad_sky`: `sky_walls` 1 or more, `flat_colors.far` 1 or more),
    `look.audit.blind` (lint of `bad_sky` exits 0 with `"bypasses":[]`), `look.audit.<folder>` for each of the
    eleven packs against `max`.
- **Do not.** Add a verb or a key to the `tl.verify/1` report (`contracts/RUNNER.md` is the Director's). Make lint
  fail on any of this. Count a kit part's meshes as pack meshes. Gate on `flat_colors.near`.
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh look.audit
    PASS look.audit.fixture
    PASS look.audit.blind
    PASS look.audit.hokej            (and ten more, one per pack, figures in the note)
    last line: 13 passed, 0 failed
  bash engine/tools/lookaudit.sh audit --targets; echo "exit $?"
    FAIL audit bumper_kart_football sky_walls ...     (and the other unmet targets)
    exit 1
  bash engine/tools/selftest.sh bad.                 unchanged count, 0 failed
  bash engine/tools/selftest.sh ex.                  unchanged count, 0 failed
  node devx/bin/tl.mjs check --tier fast             PASS
  ```
- **Red first.** Write block 880 and `bad_sky` first: `look.audit.fixture` fails with "no [look] audit line", then
  passes once `worker.gd` prints it.
- **Size** M. **Depends on** nothing. **Risk.** `worker.gd` is on every run's path: the environment is read once
  at the end of the run and nothing else changes; rollback is three lines. **Context** kernel ("`engine/tools/
  selftest.sh` stays green; API additions update `engine/kernel/API.md`; `engine/JOURNAL.md` is the engine's
  history"), engine-tools ("usage headers agree with verbs.json; `tl check --tier full`"), style ("references
  nothing outside itself; `tl arch` module-walls").

### WP-02-02: the house look sheet (windowed) (M)

- **Goal.** One command captures every dungeon at its play camera and writes a contact sheet, a stats file and a
  band verdict per game. The first run is the "before" of the week.
- **Why.** F16, F6. Target T3.
- **Files.** new `engine/tools/looksheet.sh`; new `engine/tools/look/house.json`; first reference set
  `engine/look/house/2026-12-<day>/` (`sheet.jpg`, `stats.json`, `sheet.txt`); one entry in `engine/look/JOURNAL.md`.
- **Decisions made.**
  - `house.json` rows `{pack, cam, test, frames: [a, b], seed: 1, kind: "cel"|"hall", band?, why?}`. Start from:
    hokej, robot_soccer, arsenal_hockey: `follow`, `tests/bot_match_hand.gd`; half_court: `play`,
    `tests/bot_match_auto.gd`; bumper_kart_football: `play`, `tests/bot_smoke_match.gd`; shield_wall: `duel`,
    `tests/bot_gym.gd`; biplane_duel: `chase`, `tests/bot_verbs.gd`; hockey: `chase`, `tests/bot_hockey.gd`;
    parkour: `orbit`, `tests/bot_course.gd`; seed_paddle: `court`, `tests/bot_win.gd`. Frames 600 and 1500 unless
    the bot ends earlier (read `frames` of a headless `tl.sh bot` run first and pick two frames inside it).
  - Each shot: `bash engine/tools/tl.sh capture --pack=<dir> --cam=<cam> --test=<test> --seed=1 --frame=<f>
    --res=1280x720 --hud=off --out=<dir>/shot_<nn>.png`.
  - Stats: `ffmpeg -hide_banner -nostats -i <img> -vf "scale=640:-2:flags=area,format=yuvj444p,signalstats,
    metadata=print:file=-" -frames:v 1 -f null -`, fields `YAVG`, `YLOW`, `YHIGH`, `SATAVG`, `HUEMED`. The board
    `docs/shifts/2026-11-20-night/target/2-crisp-cel.jpg` goes through the same line and is the reference (run on
    this machine for this plan, the line gives the board 146.7 and 56.0). Do not hard-code the figures of
    section 2: they came from a slightly different conversion and from stills with the HUD on.
  - Bands: kind `cel` without a `band`: luma ratio 0.85 to 1.15, saturation ratio 0.80 or more, on the mean of the
    game's two shots. Kind `hall`: no band. A row may carry `band: [lo, hi]` with a `why`.
  - Sheet: `ffmpeg -y -framerate 1 -i shot_%02d.png -vf "scale=640:360,tile=4x<rows>" -frames:v 1 -q:v 3 sheet.jpg`;
    `sheet.txt` lists which tile is which. Label tiles with `drawtext` only if `engine/style/hud/Archivo.ttf` works
    as `fontfile` on this machine; otherwise the text file is enough.
  - Lines: `PASS shot <pack> f<frame>`, `PASS sheet <path>`, `PASS band <pack> luma 0.xx sat 0.xx` or `FAIL band`.
    Exit 0 all shots and all bands, 1 a band failed, 2 a capture failed or ffmpeg or Godot is missing.
  - `looksheet.sh stats <image ...>` prints the same figures for any image (used by the look packages).
- **Do not.** Edit `engine/tools/look.sh` (it is being refactored on `ch-engine-tools-A`). Commit PNG captures.
  Tune a band to make a game pass: a game that is meant to differ gets a row band and a reason.
- **Acceptance.**
  ```
  bash engine/tools/looksheet.sh sheet .tl/look/house-before; echo "exit $?"
    PASS shot ...            (20 lines)
    PASS sheet .tl/look/house-before/sheet.jpg
    FAIL band half_court ... (expected at the baseline: 0.58 and 0.59 with the HUD on)
    exit 1
  bash engine/tools/looksheet.sh stats docs/shifts/2026-11-20-night/target/2-crisp-cel.jpg
    one line of figures, exit 0
  ```
  The builder opens `sheet.jpg` and writes in the journal, per game, the two worst things the eye sees.
- **Red first.** The half-court band fails on the baseline run. If it passes with the HUD off, stop and report the
  figures: the band is then wrong, not the game.
- **Size** M. **Depends on** nothing (parallel with WP-02-01; no shared file). **Risk.** Twenty windowed captures
  under the shared window lock; the N1 pass took 1 min 44 s for 13 (`engine/look/JOURNAL.md:7`). **Context**
  engine-tools; look ("stills and journal only").

### WP-02-03: `TLStyleMood`, the light a game is played in (M)

- **Goal.** One call a pack makes at its frame 0 to choose time of day, lamp strength, cloud shadows and shadow
  reach from the loaded style. No new shader, no new global, no change to a style file.
- **Why.** F9, F11, F12, F17. It is what F4 and F6 tried to build by hand.
- **Files.** new `engine/style/tl_style_mood.gd` (`class_name TLStyleMood`); new `engine/style/mood_case.gd`
  (headless case, style only); new `engine/tools/selftest.d/881-style-mood.sh`; `engine/style/STYLE.md` (new
  section); `engine/kernel/API.md` section 14 (one paragraph) and the version line; `engine/kernel/runner/
  manifest.gd:7`; `docs/generated/API-INDEX.md` and `API-V1.json` through `node devx/bin/tl.mjs arch --index`.
- **Design, decided.**
  ```gdscript
  TLStyleMood.names() -> PackedStringArray            # ["noon", "dawn", "dusk", "night", "hall"]
  TLStyleMood.apply(anchor: Node, mood: String, opt: Dictionary = {}) -> bool
  TLStyleMood.clock(anchor: Node, t: float, opt: Dictionary = {}) -> bool   # 0..1 of a day; 0.5 = the style's own
  TLStyleMood.clear(anchor: Node) -> void
  TLStyleMood.asked() -> String                        # the last mood or "clock:<t>" asked in this process, "" = none
  TLStyleMood.plan(mood_or_t: Variant, opt: Dictionary) -> Dictionary        # pure: {t, clouds, lamps_k, reach, plum, errors}
  ```
  - Phases map to the clock of `style_day.gd:13`: night 0.0, dawn 0.25, noon 0.5, dusk 0.75. `apply` and `clock`
    call `Day.apply_day(anchor, Day.day_look(t))` (`engine/style/day/style_day.gd:41-52`), then the options.
  - Options (unknown keys are errors, the call returns false): `clouds` 0..1 (writes `g_cel6.x`; take the other
    three components from `preload("res://style/cel/cel_surfaces.gd").globals(TLStyle.data)["g_cel6"]`); `lamps`
    0..3 (overrides the factor below); `reach` 40..500 m (`sun.directional_shadow_max_distance`); `plum` 0..1
    (`plum_density` on the grade rect's material, as `style_day.gd:299-301` writes grade keys); `hall` (a
    dictionary handed to `TLStyleHall.apply` when the mood is `hall`; that mood also sets `clouds` 0).
  - Lamps: every `Light3D` under `anchor` keeps its first energy in meta `tl_mood_e0`; energy = e0 x k with
    k = 1.0 + the look's `lamps` value (noon 1.0, dawn 1.25, dusk 1.7, night 2.4 with today's file). This formula
    is a house estimate: judge it on a dusk still and write the final rule into `STYLE.md`.
  - `clear` restores lamp energies, calls `TLStyle._register_globals()` and then `TLStyle.install(rig.get_parent())`
    (see F11: install alone leaves the globals).
  - Headless or no rig: record the name for `asked()` and return false. A style without a `day` section: `noon`
    and `hall` work, the others return false with one warning.
  - A rig whose node has meta `tl_style_shared` (a world sets it; cross-area) refuses the call, returns false and
    leaves `anchor.set_meta(&"tl_mood_asked", name)`.
  - Whole-process, like `TLStyleHall`: meant for a game alone (a dungeon, `tl play`, a capture). Say so in the
    file's header and in `STYLE.md`.
- **Cases (block 881, headless through `mood_case.gd`).** `style.mood.names`; `style.mood.plan` (dusk gives t 0.75
  and k 1.7; `clock` 0.68 gives t 0.68; `clouds` passes through); `style.mood.refuse` (an unknown mood and an
  unknown option give errors); `style.mood.headless` (apply returns false and `asked()` names it);
  `style.mood.noon` (`plan("noon")` has t 0.5 and `Day.day_look(0.5)` equals `Day.noon(TLStyle.data)` key for key).
  One windowed proof, run once and quoted in the report: `mood_case.gd --mode=window` applies dusk, clears, and
  finds `RenderingServer.global_shader_parameter_get` of `g_sun`, `g_shade`, `g_sun_dir`, `g_haze`, `g_cel6` equal
  to the values before.
- **Do not.** Edit `style_day.gd`, any shader or any style JSON. Call it from the kernel. Change `TLStyleHall`'s
  signature. Add a pack call here (the look packages do).
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh style.mood          5 PASS, 0 failed
  bash engine/tools/selftest.sh home.daynight       same count as before the change, 0 failed
  bash engine/tools/selftest.sh celsurf.            9 PASS
  node devx/bin/tl.mjs arch                         PASS api-v1 (one class more than before), PASS api-index-fresh
  ```
- **Red first.** Block 881 first: it fails on "TLStyleMood is not declared".
- **Size** M. **Depends on** nothing; lands before WP-02-05 (API minor). **Risk.** Two writers of the same globals
  (the Home's clock and a pack): the shared-rig refusal covers it once area 08 sets the meta; until then no pack
  that calls a mood is mounted in `engine/boot/village.json`. Rollback: delete the two new files and the API lines.
  **Context** style; kernel (API.md, manifest); docs ("`docs/generated/**` only from its generator").

### WP-02-04: palette additions for the venues (S)

- **Goal.** The few colors the look packages need that no key is near, added once, by one builder.
- **Why.** F7, F14 (four files and a pin: do it once).
- **Files.** `engine/style/style.json`, `style_crisp.json`, `style_overcast.json`, `style_diorama.json` (`palette`
  and `mat`); `engine/tools/selftest.d/610-celsurf.sh` (`cel_style` and its note, line 22); `engine/style/STYLE.md`.
- **Decisions made.** Append at the END of `palette`, in this order, the same value in all four files:
  `mint` `#8fd9b6`, `mint_deep` `#3fae86`, `teal` `#2f7f86`, `leaf_rust` `#b4521f`, `brick_dark` `#4a2a26`,
  `royal_blue` `#1f4cd9`. Add `mat.brick_dark` `{"class": "masonry"}`. Everything else the packs use is within a
  distance of 12 of an existing key (tables in WP-02-06, -09, -11).
- **Steps.** Edit the four files; run `celsurf.`: `celsurf.classic_files` fails and prints the new sha256 of
  `style.json`; put it into `cel_style` with a dated note like the two already on that line; run again.
  If `d01-challenge` is on main, also run `node --test devx/test/style-keys.test.mjs`.
- **Do not.** Insert in the middle, rename or reorder (kit hashes carry the palette column,
  `docs/shifts/2026-11-20-day/COMMON.md:49-51`). Change any other value.
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh celsurf.     9 PASS (celsurf.palette and celsurf.classic_files among them)
  bash engine/tools/k.sh validate            0 failed
  bash engine/tools/k.sh selftest            same count as before, 0 failed
  node devx/bin/tl.mjs assets check          PASS (kit hashes equal the manifest)
  ```
- **Red first.** The pin fails between the edit and its update; quote that FAIL line in the report.
- **Size** S. **Depends on** nothing. **Risk.** A missed file breaks `celsurf.palette`; the test says which.
  **Context** style; engine-tools.

### WP-02-05: the venue kit: crowd, awning, bunting, paint (L)

- **Goal.** The parts every team venue needs exist once, in the house look, so no pack paints lines or seats a
  crowd by hand again.
- **Why.** F10, F5. Target T4. It answers the open kit-lane ask of 25 Nov for venue parts only (decision 4).
- **Files.** new `engine/kits/tl_kit_venue.gd` (`class_name TLKitVenue`); `engine/kits/tl_kit.gd` `PARTS` (three
  rows); `engine/kits/tl_kit_parts.gd` `make` (three short branches that call `TLKitVenue`; the file has 48 lines
  of room); `engine/kits_lab/tools/selftest.gd` (four cases); new `engine/kits_lab/layouts/venue.json`;
  `engine/kits/KIT.md` (a hand-written "Venue" section, then `bash engine/tools/k.sh docs`); `assets/manifest.json`
  through `node devx/bin/tl.mjs assets scan`; API minor, `engine/kernel/API.md` section 14, `tl arch --index`.
- **Design, decided.**
  - Paint helpers, static, into a `TLMesh` the caller owns, palette keys only:
    `line(mk, a: Vector2, b: Vector2, width: float, key: String)`, `arc(mk, c: Vector2, r: float, width: float,
    from: float, to: float, key: String)`, `disc(mk, c: Vector2, r: float, key: String)`,
    `rect(mk, lo: Vector2, hi: Vector2, key: String)`, `stripes(mk, lo: Vector2, hi: Vector2, step: float,
    key: String)`. Two fixed layers and no other: zones (`rect`, `stripes`, `disc`) at `ZONE_Y` 0.003, lines
    (`line`, `arc`) at `LINE_Y` 0.006. Arc segments: one per 0.35 m of arc, at least 8.
  - Part `crowd`: params `length` (4..120, 52), `rows` (1..20, 10), `row_depth` (0.6..1.6, 0.95), `rise`
    (0.2..0.9, 0.46), `fill` (0..1, 0.7), `seed` (32): the same names and defaults as `stands`
    (`tl_kit.gd:38-41`), so a crowd placed at its stands' `p` and `yaw` sits on the seats. Seat places come from
    the arithmetic of `TLKitArena.stands` (`engine/kits/tl_kit_arena.gd:82-116`). Six `MultiMeshInstance3D`
    children `Coat0..Coat5`, one per coat key (`jacket`, `cabin_trim`, `bot_body`, `pine`, `roof_slate`,
    `plaster`), each with the one palette material and a meta `tl_hash` (SHA-1 of the figure mesh hash and the
    transform buffer; `TLKit.hash` reads that meta, `tl_kit.gd:348-351`). One seated figure of 40 triangles or
    fewer built with `TLMesh` (torso in the coat key, head `skin`, cap `hair`). No body.
  - `TLKitVenue.cheer(crowd: Node3D, amount: float, frame: int) -> void`: coat group i gets
    `position.y = amount * 0.22 * abs(sin(TAU * (frame + 7 * i) / 36.0))`. Drawing only; the caller gives the
    frame; amount 0 seats everyone.
  - Part `awning`: `length` (2..60, 8), `depth` (1..8, 3), `height` (2..8, 3), `stripes` (2..40, 8), `color_a`
    (key, `curb_red`), `color_b` (key, `curb_white`), `posts` (bool, true). Bodies: the posts (steel).
  - Part `bunting`: `length` (2..80, 20), `sag` (0..3, 0.8), `step` (0.4..3, 1.6), `flag_h` (0.2..1.5, 0.9),
    `color_a` (key, `flag_a`), `color_b` (key, `flag_b`); along +X from the origin. No body.
  - Budget: a default crowd is at most 40,000 triangles and six draw calls.
- **Cases (in `k.sh selftest`).** `venue.paint.layers` (a `rect` vertex is at 0.003, a `line` vertex at 0.006);
  `venue.crowd.on_seats` (every instance origin lies within 0.05 m above a seat top of `stands` built with the
  same params); `venue.crowd.no_body` (no `PhysicsBody3D` below the part); `venue.cheer` (amount 0 gives y 0;
  amount 1 at frame 9 gives y above 0 for group 0). The kit's own part loop (defaults, random valid params twice,
  equal hashes) picks the three parts up by itself.
- **Do not.** Edit a shader. Change `stands`. Give `crowd` or `bunting` a body. Grow `tl_mesh.gd`. Use instance
  colors (the palette material would tint the faces too). Touch a pack. Edit `engine/cards/*.json` (Director).
- **Acceptance.**
  ```
  bash engine/tools/k.sh selftest             last line: N passed, 0 failed, with the four venue lines PASS
  node devx/bin/tl.mjs assets check           PASS
  node devx/bin/tl.mjs arch                   PASS (api-v1 one class more, size-ratchet, uid-orphans)
  bash engine/tools/k.sh cap venue hero       a still the builder opens: seats filled, awning stripes, no z-fight
  ```
- **Red first.** Add the four cases first: they fail on "unknown part kind 'crowd'".
- **Size** L. **Depends on** WP-02-03 landed (API minor order). **Risk.** MultiMesh parts inside the world's far
  pictures were not read; the kit layout already scatters nature with MultiMeshes (`engine/kits/
  tl_kit_layout_build.gd:437`), so the draw layer meets them today. Rollback: three rows, three branches, one
  file. **Context** kit ("references nothing outside itself; `tl arch` module-walls; `engine/kits_lab` is the
  kit's layout lab"); devx (`assets/**`); kernel (API.md, manifest).

### WP-02-06: kart look, part A: sky, sea, mood, palette (L)

- **Goal.** The pier under the style's own late-afternoon sky, with the style's water and glowing lamps, and no
  wall in the sky.
- **Why.** F4, F7, F9. Targets T1, T2, T3.
- **Files (all under `engine/packs/bumper_kart_football/`).** `gen/pier/scenery.gd` (`build` `:15-108`,
  `build_lit` `:110-164`); `gen/pier/batch.gd` (`commit` `:90-105`); `gen/pier/pavilion.gd` (lamp and far-pier
  colors); `data/look.json` (`sky` block `:92-154` removed; `colors` become palette keys);
  `scripts/view/view.gd` `dress()` `:143-172` and `_paint` `:175-177`; `scripts/main.gd` `_pack_tick` (`:254`),
  three lines at frame 0; `README.md`.
- **Steps.**
  1. Record before: the audit line, the two shots through `looksheet.sh`, and `state_hash` of
     `tests/bot_smoke_match.gd` and `tests/bot_gym.gd` at seed 1.
  2. Delete the bands, the sun, the glints and the foam boxes from `build_lit`; delete `sky` from `look.json`
     and the paint loop `view.gd:164-168`. Keep the roles `mast`, `lantern`, `hang`, `pierlight`.
  3. Sea: one `TLMesh` quad with key `water` at `pier.sea_y`, 2 x `horizon_side` wide. A `TLMesh` surface with a
     special key takes the style's water material. If the cel water misreads a sea with no bed under it (it reads
     the depth of its bed, `engine/style/STYLE.md:290`), fall back to key `pants` and say so.
  4. Mood at frame 0: `TLStyleMood.clock(ctx.root, 0.68, {"clouds": 0.0, "reach": 140.0})`. Pick t between 0.64
     and 0.72 by eye; the row for this game in `house.json` gets `band: [0.75, 1.15]`, `why: late afternoon`.
  5. `batch.gd`: bins keyed by palette key; `commit()` builds one `TLMesh` (one `tri` per triangle, key = bin) and
     returns one `MeshInstance3D` per call. The lit roles become small `TLMesh` instances in glowing keys; nothing
     is repainted at run time, so `view.gd:169-172` and `_paint` (`:175-177`) go too.
  6. Colors to keys in `look.json`: red `curb_red`; cream, leather `plaster`; dark, skid `tire`; steel
     `rim_metal`; skin `skin`; brass `yellow_dark`; lamp `beacon`; lamp_core `head_light`; hot `tail_light`;
     leather_dark `cabin_trim`; stitch `car_white`; mint `mint`; mint_deep `mint_deep`; iron `pine`; iron_dark
     `pine` with a `TLMesh` tint of 0.7; warm `window`; silhouette `roof_slate`; planks `wood`, `plank`,
     `wood_light`; gap, walk `wood_dark`; wood_dark, shadow `rebar`; panels `curb_red`, `plaster`, `teal`,
     `plaster`; flags `curb_red`, `plaster`, `beacon`, `teal`; flash `white`; glow `nitro_core`; lamp_off `trunk`;
     pad_lamp_off `pack`; lantern_off `roof`; lantern_on `sign`.
  7. Planks: delete the plank and gap overlay (`scenery.gd:22-32`); the kit `ground_patch` with `surface: wood`
     (`data/venue.json`) is the deck and its `wood` class draws the boards. If the boards read too small at the
     play camera, keep one overlay layer at `ZONE_Y` in three wood keys and report it; do not edit a style file.
- **Do not.** Touch boards, goal frames, lines, pads, karts or the ball (WP-02-08 and area 03). Touch
  `scripts/sim/**`, `scripts/bot/**`, `tests/**`, or any number in `data/tuning.json`. Merge the boards (area 04's
  occluder fade needs single parts, its WP-04-10).
- **Acceptance.**
  ```
  bash engine/tools/lookaudit.sh audit bumper_kart_football
    PASS audit bumper_kart_football sky_walls 0 ...         (the baseline max is lowered in the same commit)
  bash engine/tools/tl.sh bot --pack=engine/packs/bumper_kart_football --test=tests/bot_smoke_match.gd --seed=1
    "state_hash" equal to the one recorded in step 1 (same for tests/bot_gym.gd)
  bash engine/tools/tl.sh lint --pack=engine/packs/bumper_kart_football     exit 0
  bash engine/tools/selftest.sh kart.                                      2 PASS (kart.gym, kart.contact)
  bash engine/tools/looksheet.sh sheet .tl/look/kart-a                     PASS band bumper_kart_football
  ```
  The builder opens the two shots beside `docs/shifts/2026-11-24-night/concepts/
  bumper_kart_football_screenshot.jpg` and lists what the eye still rejects.
- **Red first.** `lookaudit.sh audit bumper_kart_football --targets` fails on `sky_walls` before step 2.
- **Size** L. **Depends on** WP-02-01, -02, -03, -04. **Risk.** The pier may read flatter without the overlay and
  the sea may need the fallback; both are named above. Rollback: `git checkout` of the pack folder. **Context**
  packs ("every house game passes all verbs (`tl check --tier full --only packs`)").

### WP-02-07: robot soccer gets a stadium (M)

- **Goal.** The pitch stands in a venue: stands with a crowd on four sides, masts, scoreboards, flags, a tree
  line, and a crowd that rises on a goal.
- **Why.** F5. Target T4.
- **Files (under `engine/packs/robot_soccer/`).** `gen/pitch.gd` (`build` `:21-45`, `_apron` `:170-174`, a new
  `_stadium` and a new `react`); `scripts/main.gd:72` (the build call), the frame-0 block `:151-155` and the line
  beside `react.frame(snap)` (`:208`): six lines in all (the file is 370 of 600); `README.md`.
- **Decisions made.**
  - Built in code from the cartridge's `length_m` and `width_m` with `TLKit.build(kind, params)`, not from a
    layout file: a Create change of the rink size then moves the stadium with it.
  - Long sides: `stands` plus `crowd`, 9 m outside the wall, length L - 8. Behind each goal: `stands` plus
    `crowd`, length W - 10, 12 m behind the goal line. Corners: four `light_mast` (height 16). Two `scoreboard`
    on the long sides. Four `flag` in `bot_body` and `car_blue`. One `entrance`. Twelve `tree` (pine) beyond the
    corners. One `bunting` over the entrance.
  - Mood at frame 0, in the branch that today has no light call: `TLStyleMood.apply(ctx.root, "noon",
    {"clouds": 0.0, "reach": 110.0})`.
  - Cheer: `react(node, snap, frame)` in `gen/pitch.gd` reads the goal rows of `snap.get("Events", [])` the way
    `engine/cores/rink/arena/rink_react.gd:278` does and calls `TLKitVenue.cheer` on all four crowds for 90 frames
    after a goal.
  - The state hash moves: the new parts carry static bodies and the hash covers every `PhysicsBody3D` under the
    pack (`engine/kernel/host/statehash.gd:21-29`). The core's own hash inside the pack state (`rink`,
    `scripts/main.gd:341`) must not move.
- **Do not.** Add a terrain (load time and hash effects were not measured). Use the hall. Touch `gen/tj_rink.gd`,
  `scripts/match_view.gd`, `scripts/hud/**` or a cartridge (area 01's WP-01-06 works there).
- **Acceptance.**
  ```
  bash engine/tools/lookaudit.sh audit robot_soccer
    PASS audit robot_soccer kit_parts 16+ crowd 400+ ...
  bash engine/tools/tl.sh bot --pack=engine/packs/robot_soccer --test=tests/bot_match_hand.gd --seed=1
    "bot.ok" true; "pack_state.rink" (the core's own hash, main.gd:341) equal to the one recorded before; the
    moved "state_hash" quoted
  node devx/bin/tl.mjs check --tier full --only packs        robot_soccer: lint, smoke, bots, invariants PASS
  bash engine/tools/looksheet.sh sheet .tl/look/robot        PASS band robot_soccer
  ```
- **Red first.** `lookaudit.sh audit robot_soccer --targets` fails on `crowd 0`.
- **Size** M. **Depends on** WP-02-01, -02, -03, -05. **Risk.** The pack has `base: rink_game`; its own lines grow
  by about 70 against the 6,000 cap. If the lineage ledger of `d01-challenge` is on main, run its gate step.
  Rollback: the pack folder. **Context** packs.

### WP-02-08: kart look, part B: lines, goals, pads, team paint (M)

- **Goal.** One mesh for the lines, two for the goals, pads that glow, and two teams that differ at the far goal.
- **Why.** F7, F10; the verdict's two open look items (F4). Target T5.
- **Files.** `scripts/view/view.gd` `_boards` `:39-63`, `_goal_frame` `:66-96`, `_marks` `:98-113`; new
  `gen/pier/court.gd`; `gen/pads.gd`; `gen/kart_flat.gd` `build(team)` `:66-111` and `gen/pier/toys.gd`
  `dress_kart` `:8-66`, colors only; `data/tuning.json` `look` (values become palette keys).
- **Decisions made.**
  - Lines: `TLKitVenue.line` and `arc` into one `TLMesh`, key `plaster`.
  - Goal frames and nets: `TLMesh` bars, one mesh per goal, the frame in the team key, the net `goal_net`. No kit
    `goal` (its bodies would move the hash for nothing).
  - Boards: still one node per segment, built with `TLMesh` in `rebar` with a `plaster` cap. Not merged.
  - Pads: the top in a glowing key (big `beacon`, small `sign`), and under each a `TLKitVenue.disc` in
    `tail_light` on the deck.
  - Team paint: tub and helmet base in the team key (`curb_red`, `mint_deep`); cream only as the helmet's crest
    stripe and the bumper. No shape changes.
- **Do not.** Change a shape, a size or a pose (area 03). Change `contact`, `touch`, `goal`, `tick` in `view.gd`
  (area 04). Give the boards bodies (area 04 decides, its WP-04-10).
- **Acceptance.** `lookaudit.sh audit bumper_kart_football` with `pack_meshes` at least 160 below the day-1
  figure; both hashes of WP-02-06 still equal; `selftest.sh kart.` 2 PASS; on the sheet the builder can name each
  kart's team in the far half of both shots and says so.
- **Red first.** The `pack_meshes` target fails before.
- **Size** M. **Depends on** WP-02-05, -06 (same pack, serial). **Risk.** Low. **Context** packs.

### WP-02-09: half-court look pass (L)

- **Goal.** The viaduct court in the board's light: a lighter apron, one painted floor, scenery made of `TLMesh`
  in palette keys, lamps that glow, an afternoon that turns toward dusk.
- **Why.** F6, F7, F9. Targets T2, T3, T5.
- **Files (under `engine/packs/half_court/`).** `scripts/arena.gd`: `_mesh` `:42-52`, `_box`, `_plate`, `_paint`
  `:61-69`, `_arches` to `_lamps` `:71-189`, `_light` `:214-220`, `setup` `:21-37`; `data/arena.json` (`colors`
  to keys, `paint` heights removed); `README.md`. `arena.gd` is 291 lines; if it would pass 500, move the
  builders into a new `gen/court_art.gd`.
- **Steps.**
  1. Record before: audit, two shots, `state_hash` of `tests/bot_match_auto.gd` at seed 1.
  2. `_mesh(shape, dims, at, key, parent)` on `TLMesh`: box `mk.box`, cylinder `mk.cyl`, sphere `mk.blob`, then
     `mk.instance()`. It takes a palette key, not a color. No `TLBodies.make`, no `remove_child`.
  3. Floor: one `TLMesh`. Apron: a quad in `concrete`, 27 x 26 m, at y 0 (no body). Court `TLKitVenue.rect` in
     `cabin_trim`, key in `orange`, lines in `line_white` with `line` and `arc`. The seven worn patches go.
  4. Keys: brick `rebar`; brick_dark `brick_dark`; voussoir `hair`; coping `stone_dark`; leaf_yellow `bot_body`;
     leaf_gold `yellow_dark`; leaf_rust `leaf_rust`; trunk `trunk`; skin `skin`; legs, lamp_off `tire`; lamp_on
     `window` (it glows); coats `pine`, `concrete_dark`, `brick`, `tarmac`, `seat_alt`, `roof_slate`.
  5. Trees: stop overriding the kit trees' material (`arena.gd:128-132`); keep the extra crowns as `TLMesh` blobs
     in the three leaf keys.
  6. Mood: keep `ctx.root` in `setup`; at the first `tick` call `TLStyleMood.clock(anchor, 0.64, {"clouds": 0.0,
     "reach": 60.0})`; in `_light(true)` (150 s) call the same with 0.70. `lamps_on` and `state()` stay as they are.
- **Do not.** Touch `sim*.gd`, `brain.gd`, `main.gd`, or `view.gd` at all (areas 03 and 10 edit it). Change
  `_squeaks`, `_react`, `on_event` or any `TLAudio` line (area 04 edits `arena.gd:278-283`): leave those functions
  byte for byte.
- **Acceptance.**
  ```
  bash engine/tools/lookaudit.sh audit half_court            PASS, flat_colors far 0
  git grep -n "remove_child" -- engine/packs/half_court/scripts/arena.gd       no output
  bash engine/tools/tl.sh bot --pack=engine/packs/half_court --test=tests/bot_match_auto.gd --seed=1
    "state_hash" equal to step 1
  bash engine/tools/looksheet.sh sheet .tl/look/court        PASS band half_court (from 0.58 and 0.59 with HUD)
  ```
  The builder opens the shots beside `docs/shifts/2026-11-24-night/concepts/half_court_screenshot.jpg`.
- **Red first.** The band fails on the baseline sheet of WP-02-02; the `git grep` line prints `arena.gd:49` before.
- **Size** L. **Depends on** WP-02-01 to -05. **Risk.** Area 03 expects half-court's hash to move from its own
  work: compare on the same base. Rollback: the pack folder. **Context** packs.

### WP-02-10: shield wall and duel: a crowd and a steady light (S)

- **Goal.** Filled stands and no cloud sweeping the ring.
- **Why.** F10, F11. Target T4.
- **Files.** `engine/packs/shield_wall/data/venue.json` and `engine/packs/duel/data/venue.json` (seven `crowd`
  props each, at each `stands` prop's `p`, `yaw` and `length`, `rows`, `rise`); `scripts/main.gd` of both, two
  lines at frame 0: `TLStyleMood.apply(ctx.root, "noon", {"clouds": 0.0, "reach": 60.0})`.
- **Do not.** Add a cheer call here: `show.gd` of both packs is area 04's this week; hand them
  `TLKitVenue.cheer` in the report. Edit the two files differently (shield wall's venue is a copy of the duel's).
- **Acceptance.** `lookaudit.sh audit shield_wall duel` with `crowd` above 0 seven times over; `state_hash` of
  `shield_wall/tests/bot_gym.gd` and `duel/tests/bot_contact_light_hit.gd` at seed 1 equal before and after (a
  crowd has no body); `bash engine/tools/selftest.sh duel.` and `shield.` 0 failed.
- **Red first.** `--targets` fails on `crowd 0`.
- **Size** S. **Depends on** WP-02-03, -05. **Risk.** Triangles: seven default-size crowds are far more seats
  than these 7 m stands hold; pass the stands' own `length` and `rows`. **Context** packs.

### WP-02-11: biplane palette pass (S)

- **Goal.** The valley's colors come from the palette, and the two counted bypasses go.
- **Why.** F7, F8, F9.
- **Files (under `engine/packs/biplane_duel/`).** `scripts/scenery.gd` (`FIELDS` `:5`, the `_paint` calls
  `:77-179`, the dead `tinted` and `gold` `:14`, `:17`, `:57`); `scripts/main.gd:67-69`; `gen/harvest.gd`;
  `gen/planes.gd`.
- **Decisions made.** Every `Color(r, g, b)` literal within 12 of a key becomes `TLStyle.color("<key>")` (29 of
  33; the nearest key per literal comes from the same distance the audit uses). The other four: `#1f4cd9`
  `royal_blue`, `#dbe033` `sign`, `#291c14` `tire`, `#8c668c` `rock_dark`. `main.gd:67-69` builds its box with
  `TLMesh`. No mood: an open valley keeps its clouds.
- **Do not.** Change a shape, the flight law, the camera or the HUD.
- **Acceptance.** `lookaudit.sh audit biplane_duel`: `flat_colors` far 0 and near 0; `tl.sh lint` reports
  `"bypasses":[]` for the `kit` primitive rows; `state_hash` of `tests/bot_verbs.gd` at seed 1 equal.
- **Size** S. **Depends on** WP-02-01, -04. **Risk.** Low. **Context** packs.

### WP-02-12: lint says what a pack's look is made of (M)

- **Goal.** `tl.sh lint` reports the look figures next to `bypasses`, so the pipeline can see what F8 hides.
- **Why.** F8.
- **Files.** new `engine/kernel/runner/lint_look.gd`; `engine/kernel/runner/lint.gd` (at 600 lines: move
  `_count_kinds`, `_sum`, `_sorted_keys`, `:477-499`, into the new file to make room; the file must end at 600 or
  fewer); `engine/kernel/API.md` section 16, the bypass paragraph (`:940-947`), one sentence;
  new `engine/tools/selftest.d/883-lint-look.sh`.
- **Decisions made.** `composability.look` = `{flat_material_calls, color_literals, data_colors, gen_mesh_news,
  body_strips}`: calls of `TLStyle.flat_material`; `Color(` with numeric arguments in `scripts/` and `gen/` (read
  from the stripped code); distinct `#rrggbb` strings in `data/*.json` (read from the text); primitive mesh and
  `MeshInstance3D` `.new()` under `gen/`; files that hold both `TLBodies.make` and `remove_child`. Figures only.
  `bypasses[]` does not change, so the Foreman's kit gate (`foreman/src/foreman.ts:1421-1427`) does not move.
- **Cases (block 883).** `lint.look.fixture` (`bad_sky`: `flat_material_calls` 2, `gen_mesh_news` 1 or more);
  `lint.look.min` (`pack_min`: all five figures 0 and `"bypasses":[]` as before); `lint.look.court`
  (`half_court`: `body_strips` 1 before WP-02-09, 0 after; write the expected value for the tree the block runs on).
- **Do not.** Add entries to `bypasses[]` or a failing check (decision 6). Edit `contracts/*`.
- **Acceptance.** `bash engine/tools/selftest.sh lint.look` 3 PASS; `bash engine/tools/selftest.sh bad.` and
  `ex.` unchanged counts; `node devx/bin/tl.mjs arch` PASS `size-ratchet`; `node devx/bin/tl.mjs check --tier fast`.
- **Red first.** Block 883 fails on "no look key".
- **Size** M. **Depends on** WP-02-01 (the fixture pack). **Risk.** `lint.gd` is read by every verb and by the
  Foreman; the report only gains a key. **Context** kernel; engine-tools.

### WP-02-13: hall hygiene (S)

- **Goal.** No cloud shadow under a roof, and `TLStyleHall.clear` gives the style back in full.
- **Why.** F11.
- **Files.** `engine/style/tl_style_hall.gd`: `apply` `:21-51` (after the sun lines, write `g_cel6` with x 0 and
  the style's other three components); `clear` `:54-63` (`TLStyle._register_globals()` before the install);
  `engine/style/STYLE.md` (hall section); the windowed case of `engine/style/mood_case.gd` gains a `HALL` line.
- **Do not.** Change the signature or `DEFAULTS` (both are in the API contract). Touch
  `engine/cores/rink/arena/rink_arena.gd`.
- **Acceptance.** `bash engine/tools/selftest.sh core.rink.arena` 5 PASS; `look.skater.` 2 PASS; `style.mood` 5
  PASS; the windowed line `HALL clear ok` (globals after `clear` equal the ones before `apply`) quoted once.
- **Size** S. **Depends on** WP-02-03. **Risk.** Low; one more global write per hall. **Context** style.

### WP-02-14: kernel-made bodies take palette colors (S)

- **Goal.** A body made with a material id and no color wears the palette's color for that material.
- **Why.** F7 (last bullet).
- **Files.** `engine/kernel/standin/tl_standin.gd` `material_for` `:128-129` and a new `MATERIAL_KEYS` table;
  `engine/kernel/API.md` section 14, one sentence; `engine/JOURNAL.md`.
- **Decisions made.** ice `ice`, concrete `concrete`, steel `steel`, wood `wood`, rubber `tire`, asphalt
  `tarmac`, grass `grass`, dirt `dirt`, glass `glass`, plastic `orange`, snow `white`, water `water`, stone
  `stone`, fabric `jacket`. With the style installed and the key present: `style.call("color", key)`; otherwise
  today's `MATERIAL_COLORS`.
- **Acceptance.** `bash engine/tools/selftest.sh ex.` unchanged; the windowed blocks `512`, `513`, `571`
  unchanged or their moved pixels named with the reason; no state hash moves (colors only): `bash
  engine/tools/tl.sh seeds` ends with 0 failed and the three seeds' hashes are quoted before and after.
- **Size** S. **Depends on** nothing. **Risk.** A windowed pixel case may sit on a kernel-made body; if one
  moves, report it and leave the pin to the Director. Rollback: one function. **Context** kernel.

### WP-02-15: retire the diorama model (L; runs only on decision 2)

- **Goal.** Main carries the looks the product ships and no others.
- **Why.** F14.
- **Scope, in order.** (1) Delete `engine/style/style_diorama.json`. (2) Remove every `TL_DIORAMA` branch from
  `engine/style/shaders/toon.gdshader`: the file must then hash to the constant `surf.classic_source` holds for
  the stripped text (`engine/kernel/world/draw/surf_case.gd:29-62`); set `cel_toon` in `610-celsurf.sh:20` to
  that value. That equality is the proof classic did not move. (3) Delete `sky_cotton`, `water_resin`,
  `ink_post_contact`, `dof_tilt`; in `tl_style.gd` `install` drop the cotton, lens and contact branches
  (`:470-511`) and make the ink node a plain `MeshInstance3D`; delete `TabletopPost` and `MiniatureLens`
  (`tl_style_fx.gd:9-77`; inner classes are not in `API-V1.json`). (4) In `dio/style_dio.gd` keep `variant`,
  `toon`, `water`, `far_dof`, `shadow_filter`; drop the diorama globals. Keep the constant NAMES `CLASSES`,
  `MAT_KEYS`, `RANGES` (API contract). (5) Rigs: `clay_rig.gd`, `clay_biped.gd`, `clay_form.gd`,
  `body_clay.gdshader`, `rigs/review/clay_case.gd`, `tl_rigs.gd:100` and `:160`, the third look in
  `fight_case.gd:18` and its rows in `fight_golden.txt`. (6) Selftest blocks 571, 572, 580, 590, the diorama
  halves of 570, and `surf_case.gd`. (7) `STYLE.md` sections.
- **Acceptance.** `node devx/bin/tl.mjs arch` PASS `api-v1` with no removed member; `celsurf.` 9 PASS with the new
  pin; `bash engine/tools/k.sh selftest` 0 failed; the uncapped `bash engine/tools/selftest.sh` with no red that
  main does not have at the same base commit; `node devx/bin/tl.mjs check --tier full --only world,packs`.
- **Size** L. **Depends on** decision 2, and on area 03 having landed its own changes to `fight_golden.txt`.
  **Risk.** Wide: three contexts (style, rigs, engine-tools) and a pin. If the week is behind on day 6, skip it
  whole; nothing else depends on it. **Context** style, rigs, engine-tools, kernel.

### WP-02-16: the house look, written down (S, day 7)

- **Goal.** A builder, human or model, reads half a page and knows how a game gets its look.
- **Files.** `engine/style/STYLE.md` (a new first section: the two house looks, and "what a game does for its
  look": venue from the kit; scenery from `TLMesh` in palette keys; sky, sun and lamps from `TLStyleMood`; no sky
  geometry; glow by key); `engine/kits/KIT.md` venue section checked; `engine/look/JOURNAL.md` (the week: before
  and after sheet paths, band figures); `engine/look/house/<date>/` the final reference set.
- **In the report, for the Director.** Proposed text for `contracts/KIT-RIG-STYLE.md` (`TLStyleMood`,
  `TLKitVenue`, the three parts) and for `engine/kernel/API.md` section 0 items 3 and 4 (scenery is `TLMesh`;
  never strip a kernel body; never build a sky); the `kit_parts` lines the cards could gain.
- **Acceptance.** `node devx/bin/tl.mjs check --tier fast`; the final `looksheet.sh sheet` exits 0;
  `lookaudit.sh audit --targets` exits 0 or lists each unmet target with its owner.
- **Size** S. **Context** style, kit, look, docs.

## 5. Day-by-day schedule

Every Godot run goes through the shift's slot governor when the Director runs one (the owner's rule of 29 Nov: CPU
under 70 percent). Windowed work waits for the window lock; do headless work meanwhile.

| Day | Packages | Parallel | End-of-day check |
|---|---|---|---|
| 0 (before the week) | Director: `d01-challenge` on main or parked; API minor order across areas 02, 03, 04, 10 | | `node devx/bin/tl.mjs arch` PASS on the base the worktrees are cut from |
| 1 | WP-02-01, WP-02-02 | two worktrees, no shared file | `bash engine/tools/selftest.sh look.audit` 13 PASS; the baseline sheet and `stats.json` committed under `engine/look/house/`; fast tier |
| 2 | WP-02-03, WP-02-04, WP-02-05 starts | three worktrees; WP-02-03 lands first, WP-02-04 any time, WP-02-05 on day 3 | `style.mood` 5 PASS; `celsurf.` 9 PASS; `tl arch` PASS on main |
| 3 | WP-02-05 lands in the morning; then WP-02-06 and WP-02-07 | two worktrees (two packs) | audit targets met for kart `sky_walls` and robot `crowd`; both hash proofs; the day's sheet opened |
| **cut line** | | | **If only three days happen, this ships: the audit and the sheet in the repo, `TLStyleMood`, the venue kit, the kart without its sky walls, robot soccer in a stadium.** |
| 4 | WP-02-08 (after WP-02-06, same pack), WP-02-09, WP-02-12 | three worktrees | half-court band PASS; `lint.look` 3 PASS; kart `pack_meshes` target |
| 5 | WP-02-10, WP-02-11, WP-02-13, WP-02-14 | four small packages, two builders | `lookaudit.sh audit --targets` exit 0 except named leftovers |
| 6 | Slack for by-eye rounds on the sheet (each look package gets one second round); the ink on faded bodies if area 04 reports it; the review of area 08's stills; WP-02-15 only on decision 2 and only if days 1 to 5 are done | | the sheet opened by the Director; the list of what the eye still rejects, per game |
| 7 | Integration, WP-02-16 | serial | below |

Serial order that must hold (package numbers): WP-02-01 before every look package; WP-02-03 before WP-02-05 at
landing; WP-02-04 before WP-02-06, -09, -11; WP-02-05 before WP-02-07, -08, -09, -10; WP-02-06 before WP-02-08.

Day 7, on the merged tree, on a quiet machine:
```
node devx/bin/tl.mjs check --tier fast
node devx/bin/tl.mjs check --tier full                      (perf alone if it says NOT RUN)
bash engine/tools/selftest.sh                               uncapped; any red is compared with main at the base commit
bash engine/tools/k.sh selftest
bash engine/tools/lookaudit.sh audit --targets
bash engine/tools/looksheet.sh sheet engine/look/house/<date>
bash engine/tools/export.sh check                           the exe carries the same looks
```
Handoff, written into `engine/look/JOURNAL.md` and the Director's verdict: the before and after sheets side by
side; the audit table before and after; every moved state hash with its reason; each target met or not, with the
figure; what the eye still rejects per game; the asks that came up.

## 6. Cross-area dependencies and collisions

| Area | Files or symbols both plans touch | What this plan needs or offers |
|---|---|---|
| Director | `engine/kernel/runner/manifest.gd:7`, `engine/kernel/API.md`, `docs/generated/API-*`; branch `d01-challenge` | One API minor per landing, in landing order (02 has two: mood, venue). `d01-challenge` decided before day 2: its `778496a2` rewrites parts of `tl_style.gd`, `day/style_day.gd`, `tl_style_arena.gd`; its `f96c419d` rewrites `look.sh`; its `ec0925ed` adds a lineage gate over copied packs |
| 01 game-design | `engine/packs/robot_soccer/**` (its WP-01-06), kart pads and team colors (it names them as not its own) | This plan takes kart team paint and pad glow (WP-02-08). It edits no tuning number, no cartridge, no bot. Robot soccer: 01 works in `match_view.gd` and the cartridge, this plan in `gen/pitch.gd` and six lines of `main.gd` |
| 03 animation-rigs | `engine/rigs/**`, `fight_golden.txt`; kart, plane and robot builders in `gen/`; `half_court/scripts/view.gd` | This plan changes colors only in `gen/kart_flat.gd` and `gen/pier/toys.gd`, never a shape or a pose. 03's plan says it does not touch the sculpt or the figure materials; the clay figure is removed only by WP-02-15, after 03's golden changes. 03 expects half-court and shield wall hashes to move from its work: hash proofs must be read on one base |
| 04 feel-audio | `half_court/scripts/arena.gd:278-283`; kart `view.gd` `contact`, `touch`, `goal`; `shield_wall` and `duel` `show.gd`; `engine/style/tl_style_fx.gd` | This plan leaves those functions byte for byte and does not edit `tl_style_fx.gd` (except WP-02-15). It keeps the kart boards as single parts for 04's occluder fade. It offers `TLKitVenue.cheer` for 04's crowd moments. If 04's stills show an ink line around a faded body, day 6 has the slot |
| 05 bot-ai | none | none |
| 06 code-quality | `engine/kernel/runner/lint.gd`, `worker.gd`; selftest numbers; `devx/lib/arch/apiindex.mjs:6` | Blocks 880 to 889 are taken here. Ask: index `engine/kits/tl_mesh.gd` in the API contract (F15); it is one pattern and one minor. This plan does not edit `devx/**` |
| 07 performance | `engine/project.godot:38-40`, shadow and AA settings, per-dungeon `gpu_ms` and `draw_calls` | This plan changes no project setting. It lowers draw calls in kart (T5) and gives arenas a shorter shadow reach through the mood. Asks: read the ink pass in the hall with felt figures (F17; hiding the `InkPost` node in `rink_arena.gd:125-126` would save the pass), and shadow filter quality 5 against 3 in a venue |
| 08 world-sandbox | `engine/style/day/style_day.gd` (shared with the Home's clock), `toon_cel.gdshader` Home branches, `engine/kernel/world/**` | This plan edits neither. Ask: where the world installs the style, set meta `tl_style_shared` on the rig so a pack's mood call is refused inside a world. 08 asks 02 to look at the `entrance` still and the trophy stamps sheet: day 6 |
| 09 foreman-pipeline | `engine/cards/*.json` (Director), builder prompts, the kit gate | Offer: the look figures of WP-02-12 and the fixture `bad_sky`. Ask: once `crowd`, `awning`, `bunting` exist, name them in the cards' `kit_parts` and add the five look rules of WP-02-16 to what a builder is told |
| 10 designer-ux | `engine/style/hud/**`, `engine/kernel/dungeon/look_ui.gd` (reads the crisp palette), HUD layers | This plan appends palette keys and changes no existing value. Unverified seam for 10 to check with a still: `TLHud` is a `CanvasLayer` at the default layer 1 and the grade is a `CanvasLayer` at layer 1 that reads the screen (`engine/style/cel/style_cel.gd:95`); if the HUD is drawn first it is graded too |

## 7. Owner decisions needed

1. **Which look do games wear?** The record holds two: board 2, crisp cel (your ruling of 20 Nov, which named
   minigame readability), and hokej's felt-and-clay hall (accepted with the game on 24 Nov, and the quality
   reference of the 25 Nov concept images). Recommendation: two house looks. The hall stays for hokej and Arsenal;
   every other game is crisp cel; no felt or clay material system for other games now. Without an answer: the
   whole plan proceeds, because every package is needed under either answer. If you want felt and clay everywhere,
   say so before WP-02-15: the diorama model it would delete is the nearest thing to that system.
2. **Retire the diorama model from main?** Its branches stay on origin as the archive, as you ruled.
   Recommendation: yes, as WP-02-15, on day 6 or a later week. Without an answer: it does not run.
3. **Classic and overcast.** Still pinned byte for byte and still selectable as a dungeon's `look`.
   Recommendation: keep them this week; decide after the diorama is gone, when the pins are in one place.
4. **The kit lane you were asked about on 25 Nov** (a warehouse, a boat, a pier). Recommendation: yes for venue
   parts that every team game needs (crowd, awning, bunting, paint: WP-02-05), not now for themed buildings.
   Without an answer: WP-02-05 proceeds; it adds parts and removes none.
5. **Dusk in the hall** (open since 25 Nov: export thirdjam's night rig). Recommendation: not this week. Cel
   games get dusk through `TLStyleMood`; the hall keeps its one rig.
6. **Should the look figures bite?** After a week of figures: count a sky wall, a stripped body and an
   off-palette color as bypasses, so the Foreman's kit gate fails a round that adds one. Recommendation: yes, next
   week, once the house games themselves are clean. Without an answer: figures only.
7. **Contract text.** `contracts/KIT-RIG-STYLE.md` should name `TLStyleMood`, `TLKitVenue` and the three parts.
   The builders propose the wording in WP-02-16; the Director writes it. Nothing waits on it.
8. **A game's mood inside the Home.** Today the Home eases to noon when a game is on stage
   (`engine/kernel/world/home/day_cycle.gd:16-19`). Should it ease to the game's own mood instead? Recommendation:
   later, with area 08. Without an answer: a mood is honored only when a game runs alone.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was rendered for this plan.** Every judgment by eye comes from stills dated 20 to 30 Nov. The figures
  of section 2 include the HUD; the sheet of WP-02-02 measures without it and may move the baselines. If the
  half-court band passes with the HUD off, the band is wrong and day 1 says so.
- **Inferred from code, not seen:** cloud shadows under the hall roof and over arenas (F11); the plum wash as the
  cause of purple neutrals (F12); whether the HUD passes through the grade (section 6, area 10).
- **House estimates:** the lamp factor of `TLStyleMood`, the six thresholds of section 3, the mood clock values
  0.64 to 0.72, the venue sizes in WP-02-07. Each is to be judged on a still and corrected in the same package.
- **Not verified without the engine:** that the cel water behaves on a sea with no bed (WP-02-06 has a fallback);
  that the kit's part selftest accepts `MultiMeshInstance3D` children; that the world's far pictures draw a
  MultiMesh crowd; that `tl.sh capture --test` reaches frame 1500 for every bot named in WP-02-02; that
  `Light3D` energy scaled by the mood reads right against the cel pools.
- **Moved hashes.** Robot soccer's state hash moves with its stadium (new static bodies). No test pins a house
  pack's hash, and world against alone compares like with like, but any outside record of it goes stale. Every
  other package must show an equal hash.
- **Races with other work.** Three areas bump the kernel API; two branches of today rewrite files this plan
  touches; area 04 and area 03 edit the same packs. The schedule orders what it can; the Director orders the rest.
- **Long gates.** The packs step runs every bot of ten packs (hockey 56, shield wall 48, duel 46 test files);
  plan one full run per landing day, not per package.
- **The hall's own fidelity** (the tone gain of F3, thirdjam's night rig) is left as it is.
- **Not read:** `engine/style/shaders/toon_cel.gdshader` in full (read: the light function, the cloud block, the
  uniform and vertex-color lines); `tl_style_felt.gd`, `tl_style_hall_keys.gd`, most of `tl_style_fx.gd`, the
  `hud/` scripts; the hall shaders; `engine/kernel/world/draw/*.gd`; the kit generators beyond their signatures;
  the K6 and K7 round reports beyond their briefs; `docs/PERF.md`; the content of branch `d01-challenge` beyond
  its commit messages and file lists; the other areas' plans beyond a search for the lines that name this area
  (01, 03, 04, 07, 08, 10; the plans of 05, 06 and 09 were not written yet).
- **Not evaluated:** any frame time, load time or memory figure; the exported exe; the Home's look beyond its
  stills (area 08); motion in the venues (no boil figure exists for a game with moving players; the clips of the
  29 Nov lanes were not opened); the seeds and the old `hockey` pack beyond counts.
