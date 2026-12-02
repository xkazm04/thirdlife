# Performance: week plan (2026-12-01)

Area 07: frame time, load time, memory, world scale, export size. Written without launching Godot. Every statement
carries its kind: **[recorded]** a figure kept in the repo or in this checkout's run state (`.tl/`, `dist/`),
**[read]** static reading of code opened for this plan, **[inferred]** follows from the two, **[estimate]** a house
estimate that no instrument has confirmed. Cost is in milliseconds on the named machine; run lengths are physics frames
at 60 Hz. Workload bots are named by file; no difficulty figure is quoted from them and no fun is claimed.

## 1. Verdict in ten lines

1. On the one machine the repo names (Ryzen 7 7800X3D, RTX 4090, `docs/PERF.md:52`, `docs/EXE.md:5`) nothing recorded
   says a house game is slow: the heaviest, hokej, costs 3.1 to 3.5 ms of a 16.7 ms frame in its headless idle run.
2. But every recorded figure of a house game is that headless idle run, in which packs skip HUD, poses and effects by
   design. The frame a person sees, the time a dungeon takes to open and its memory are recorded for none of the ten.
3. The perf ledger's last line is 21 Nov (923 commits back) and its six scenarios load no house game; a change under
   `engine/packs` does not even select the perf gate step.
4. `tl check --tier full` cannot be green: hockey's `invariants.many_budget` reads 1.06 ms against 1.0 on a quiet
   machine and 0.99 to 1.42 across readings, and the check takes its extra runs for a different budget.
5. Static reading shows where simulation time goes: rig poses in GDScript (0.22 to 0.28 ms per skater per tick, 0.1 ms
   per biped), a snapshot of about 1,600 keys the rink core builds every tick, an immediate-mode HUD the gate never sees.
6. The build is 190 MB (124 MB on 11 Nov). 39.6 MB is an uncompressed cache that compresses to 11 %; 4.2 MB is review
   data no shipped code reads.
7. **The one outcome this week buys:** all ten dungeons, the village and the Home have a quiet baseline for drawn frame,
   load, memory and size in a ledger the gate judges, and the packs gate is green on budgets by an honest procedure.
8. On top: half a second off every dungeon open, a build over 30 MB smaller, and cuts in skater and HUD cost wherever
   an A/B shows at least 5 %.
9. Left out on purpose: any change to the look (02) or to rig behaviour (03), a native port of the pose math, a custom
   export template, any claim about a slower machine the owner has not named.
10. Needs the owner only for: a budget for the drawn frame, a second reference machine, and the fallback if hockey
    stays over 1.0 ms. Everything else proceeds without an answer.

## 2. Current state (evidence)

### F1. The frame budgets judge a run nobody plays; the drawn frame of a house game is judged by nothing

- `invariants` judges the idle run (nobody plays), headless: "scripts + physics step, headless, each frame's best of N
  runs" (`engine/kernel/host/invariants.gd:135-154`, constants `:15-28`; taken in `engine/kernel/host/host.gd:177-193`).
  [read]
- The kernel API tells packs to skip visual work there: "`ctx.headless: bool` | true in verify runs: skip purely visual
  work" (`engine/kernel/API.md:102`, `engine/kernel/api/tl_context.gd:21`). House packs do: the rink HUD draws nothing
  (`engine/packs/hokej/scripts/hud/screen.gd:47-48`, same line in `arsenal_hockey` and `robot_soccer`), hockey skips
  effects, look and stick posing (`engine/packs/hockey/scripts/fx/fx.gd:78`, `engine/packs/hockey/scripts/look.gd:126`, `:139`,
  `engine/packs/hockey/scripts/rink_api.gd:219`, `:486`), half-court skips pose, foot lift and visual checks unless a bot runs
  (`engine/packs/half_court/scripts/view.gd:51`, `:234`, `:250`). [read]
- Half-court's own lane measured what that hides: idle p50 1.20 ms with rig ticks, 0.61 ms without, and its fix made the
  idle run skip them: "After: p50 0.630 ms" (`docs/shifts/2026-11-29-night/lanes/G-court/PROOF-G-court.md:383-389`).
  The game a person plays in a window still pays the 1.2 ms. [recorded]
- The only windowed instruments are the village tour (`engine/kernel/world/draw/view.gd:472-508`) and the exe's frame
  recorder, which returns at once in a dungeon because there is no world viewer (`engine/boot/frames.gd:71`). [read]
- Cost to the product: the ten games the owner plays to decide the project's future
  (`docs/shifts/STATE.md:7`) can lose frame time to HUD, pose, effect or shader work without any check moving.
  Sure: read.

### F2. The perf ledger is stale, blind to house games, and "perf 6/6 PASS" compares nothing

- `perf/ledger.jsonl` has 11 lines; the last is `2026-11-21T02:11:36Z` at `7a9357a`. `git rev-list --count 7a9357a..HEAD`
  = 923; since then `engine/kernel` +46,918 lines in 430 files, `engine/packs` +88,623 in 645 files, and all of
  `engine/cores` (1,162 files) arrived. [recorded]
- The scenarios load only seeds, kernel examples and `w_pile`: `tour6`, `walk30`, `mix30`, `pile600`, `hero1440`,
  `load6` (`devx/lib/perf/scenarios.mjs:127-183`; `engine/kernel/world/walks/bench_mix_30.json` holds 8 `seed_paddle`,
  8 `seed_drive`, 7 `seed_wall`, 7 `w_pile`). No house game, no dungeon, no Home. [read]
- The gate step runs `mix30,pile600` (`devx/lib/gate/steps/perf.mjs:20`) and claims
  `engine/kernel/**`, kits, rigs, style, seeds (`:16`): a change under `engine/packs/**` selects `packs` and `world`
  but not `perf`; `engine/cores/**` is claimed by no step at all. The step measures first and only then finds the
  machine busy (`:25-35`), so a busy full gate pays the whole run to learn "not judged". [read]
- `tl perf run` marks a scenario PASS when it produced numbers (`devx/lib/commands/perf.mjs:79-90`); it never
  compares with a baseline. The shift verdicts' "perf 6/6 PASS" (`docs/shifts/STATE.md:343`, `:565`, `:572`) therefore
  means "six scenarios ran". The quiet runs of 22, 23 and 28 Nov left no ledger line on `main`. [read, recorded]
- In this checkout the `perf` step last ran on `2026-11-21T16:33:54Z` (`.tl/gate-history.jsonl`, local). [recorded]
- Sure: read.

### F3. Hockey's budget is red on main and the procedure that reads it is noisy by construction

- "packs 9/10: the only red is hockey `invariants.many_budget` (frame p50 1.059 ms against a 1.0 ms budget). The
  pre-shift tree reads 0.989 and 1.046 on the same quiet machine" (`docs/shifts/2026-11-29-night/VERDICT.md:34-36`).
  On 27 Nov main read 1.124 then 1.422, the pre-shift tree 1.348 (`docs/shifts/STATE.md:565-566`). On 21 Nov the same
  pack read 0.948 (`.tl/gate-packs/hockey.invariants.log`, local). Nobody bisected; the verdicts of 28 and 30 Nov call it
  "inherited". [recorded]
- The contract says "Two runs are taken; if the budget is not met, up to two more" (`contracts/RUNNER.md:124`). The code
  takes the extra runs only while the stage p99 is over 4 ms (`engine/kernel/host/host.gd:191`). A missed p50 gets no
  extra run, so the one-of-many p50 is judged on the best of two; and a solo pack whose p99 lies between 4 and 8 ms
  (hokej: 3.78 to 4.17) takes two more 3,600-frame runs for a budget that does not apply to it. [read]
- A budget-only failure fails the whole `packs` step with no retry (`devx/lib/gate/steps/packs.mjs:87-91` returns no
  `clockOnly`), though the contract tells callers to re-run a clock-only failure once (`contracts/RUNNER.md:103-104`).
  The step is 257 verb runs today (10 packs: 227 manifest bots plus lint, smoke, invariants each). Lanes lost rounds to
  it: "G2/G4 lose rounds to many_budget on the loaded CPU", "G4 lost ~4 rounds" (`docs/shifts/STATE.md:434`, `:443`).
  [read, recorded]
- Cost: a gate that is red for a known reason teaches everyone to read past red. Sure: read.

### F4. What is recorded per game today, and how old it is

Idle run, headless, as `invariants` reads it. Nothing else exists per game.

| Game (folder) | Budget class | p50 / p99 ms | Nodes / bodies | Read on | Source |
|---|---|---|---|---|---|
| hokej | solo (8 / 8 ms) | 3.08 / 3.78; 3.49 / 4.17 | not kept | 24-25 Nov | `docs/shifts/2026-11-24-night/lanes/K3-shell/REPORT-r12.md:100`, `docs/shifts/2026-11-24-night/lanes/K6-arena/REPORT-r3.md:73` |
| arsenal_hockey | solo | none kept (the run passed) | none | 30 Nov | `docs/shifts/2026-11-29-night/VERDICT.md:35` |
| robot_soccer | solo | 1.039 once, CPU at 100 % | none | 29 Nov | `docs/shifts/STATE.md:586` |
| half_court | solo | 0.630 / 2.14 (after its headless skip) | none | 29 Nov | `docs/shifts/2026-11-29-night/lanes/G-court/PROOF-G-court.md:383-389` |
| bumper_kart_football | solo | none kept | none | | |
| shield_wall | solo | 1.582 / 2.620 | 443 / 39 | 30 Nov | `docs/shifts/2026-11-29-night/lanes/G-shield/PROOF-G-shield.md:238-241` |
| biplane_duel | solo | none for the house game | none | | |
| hockey | many (1.0 / 4 ms) | 1.059 / not kept; 0.948 / 1.389 | 400 / 33 | 30 Nov; 21 Nov | `docs/shifts/2026-11-29-night/VERDICT.md:34`; `.tl/gate-packs/hockey.invariants.log` |
| parkour | many | 0.434 / 0.896 | 576 / 116 | 21 Nov, kernel API 1.12 | `.tl/gate-packs/parkour.invariants.log` |
| seed_paddle | many | 0.171 / 0.530 | 359 / 24 | 11 Nov | `docs/PERF.md:57` |

Drawn frame, any dungeon: none. The nearest facts: ten striding skaters at 1280 x 720 cost GPU 0.80 ms against 0.58 and
render CPU 0.43 to 0.47 against 0.35 (`engine/style/STYLE.md:383`); the hall adds 0.18 ms GPU and 0.08 ms CPU
(`docs/shifts/2026-11-24-night/lanes/K6-arena/ROUND-1.md:56-57`). [recorded]

Village (ledger line 11, 21 Nov, quiet, 1920 x 1080 window): `tour6` frame p50 2.44, p99 9.29, worst 76.4 ms, GPU 1.38,
render CPU 0.30, 346 draw calls, 1.40 M primitives, first frame 817 ms; `walk30` p50 2.36, p99 7.28, worst 148.9 ms,
446 draw calls; `mix30` tick p50 3.67, p99 13.85 ms, load 12.5 s; `pile600` tick p50 2.74 ms. [recorded]

Home (26 Nov, exe, busy machine): walking p50 1.36 / p99 5.26 ms; near 5,000 blocks 1.41 / 6.55; a click at most
18.7 ms; a leave-save of 5,000 blocks 16.7 ms (`engine/kernel/world/build/BUILD.md:342-352`). [recorded]

Memory (21 Nov, editor binary, window): in the world 2,869 nodes, 249 MB static, 897 MB video; back at the menu 172.5 /
629 MB (`docs/EXE.md:121-122`). The exe's first menu on 30 Nov reads 253 MB video
(`dist/ThirdLife/ThirdLife-last-run.log`, local). [recorded]

Many games in one world: recorded only with light packs (`mix30`). With house games: none. The sum of the idle figures
above for the fifteen games of `engine/boot/games.json` is about one whole 60 Hz frame. [estimate]

### F5. Rig poses, computed in GDScript every physics tick, are the largest known simulation cost

- hokej's idle p50 was 0.508 ms with stand-in figures and 2.70 ms once ten skater figures ticked
  (`docs/shifts/2026-11-24-night/lanes/K3-shell/REPORT-r3.md:71-72`, `docs/shifts/2026-11-24-night/lanes/K3-shell/REPORT-r6.md:62-63`): about 0.22 ms per skater
  per tick. Half-court: 0.59 ms for six bipeds, about 0.1 ms each (F1). [recorded, inferred]
- The skater is an Unreal animation blueprint ported node by node and evaluated per figure per tick
  (`engine/rigs/skater/tl_rig_skater.gd:576-589` calls `anim.update` then `_show(anim.evaluate())`). Per tick it
  allocates and repeats work: `sample_clip` makes a new pose object and walks a plan of `[track, bone, type]` arrays,
  one engine call per track (`engine/rigs/skater/tl_rig_skater_body.gd:289-309`); `layered` copies a pose and builds two arrays of 24
  component rotations (`engine/rigs/skater/tl_rig_skater_anim.gd:371-396`); `modify_bone` rebuilds the parent chain as an array on every
  call (`:401-417`); `_rules` allocates nested arrays up to three times a tick (`:120-130`); bone indices are looked
  up by name inside `evaluate` (`:475-478`); `_show` allocates 24 transforms (`engine/rigs/skater/tl_rig_skater_body.gd:312-322`,
  `engine/rigs/skater/tl_rig_skater_pose.gd:114-120`); the blend space allocates rows and both sample arrays per call
  (`engine/rigs/skater/tl_rig_skater_blendspace.gd:116-164`). One hot spot was already removed and noted in place (`:32`). [read]
- The generic rig carries poses as dictionaries keyed by bone name: `to_q` looks every key up in the skeleton and
  `_apply` recomputes the rest quaternion of every unnamed bone each tick (`engine/rigs/tl_rig_node.gd:223-235`,
  `:254-262`). [read]
- Poses are not in the state hash: it covers physics bodies, `_pack_state()`, the generator and the input
  (`engine/kernel/host/statehash.gd:21-70`). The skater's pawns are plain nodes. For bipeds the fight rigs feed hit
  contacts, and the duel's 46 hashes are the lanes' gate for a rig change (`docs/shifts/2026-11-29-night/lanes/G-shield/PROOF-G-shield.md:233-236`), so a biped
  pose change can move a hash. [read, recorded]
- Cost: on the named machine none today (3.3 ms of 16.7). It is the headroom a slower processor would need first.
  Sure: recorded for the totals, read for the causes; the share of each cause is not measured.

### F6. The rink core marshals about 1,600 dictionary entries a tick, most of them unread

- `snapshot()` writes every skater field with `E[#N] = GV(K.N)` from a C string
  (`engine/cores/rink/native/src/rink_core.cpp:476`, `:534-552`): 154 fields plus 6 computed per skater
  (`engine/cores/rink/native/tools/fields.gen.md:22`), ten skaters, plus controls, puck and events. Each write builds a
  new key string. The packs call it once per tick (`engine/packs/hokej/scripts/main.gd:187`). [read]
- Bound: step plus snapshot plus stand-ins cost 0.508 ms in total (F5), so this is at most a few tenths of a
  millisecond. [inferred]

### F7. The HUD of the rink games is rebuilt every drawn frame, and the gate cannot see it

- `TLHudLayer` is immediate mode: the pack clears and re-queues every shape each frame (one array per shape, one
  redraw request per shape: `engine/kernel/api/tl_hud_layer.gd:49-58`, `:64-70`); a ring is three bands of 72 segments
  rebuilt point by point with a temporary array per segment (`:319-336`, `:339-348`); text is measured at eight times
  its size on every call (`:74-79`). [read]
- Headless nothing is drawn (F1), so neither the budgets nor the ledger have ever seen this cost. Its size is unknown.
  Sure: read; cost not verified.

### F8. Opening a dungeon: a fixed half second before the load starts, and no figure for the rest

- The load screen is held for 30 drawn frames before anything loads (`engine/kernel/dungeon/dungeon.gd:48`, `:119-123`),
  then the whole pack is linted (`:124`), then the load runs in steps. With the exe's vsync that is 500 ms spent
  waiting. [read]
- Lint costs about 13 microseconds a line: 103 ms for hockey's 7,871 lines on 21 Nov
  (`.tl/gate-packs/hockey.lint.log`, local). [recorded]
- No load time is recorded for any dungeon. The village's first start was 2.7 s cold and 1.6 s warm on 11 Nov
  (`docs/EXE.md:265-270`), and "about 1 s more" on a first start is the shader cache (`docs/EXE.md:277`). [recorded]
- `shader_baker/enabled=false` (`engine/export_presets.cfg:29`) while the exe draws through Direct3D 12
  (`engine/project.godot:37`): shaders are converted on a machine's first run of each new build. The owner's first
  open of every dungeon after each export pays it; `engine/tools/export.sh` warms only the village in a window and runs the
  dungeons headless. [read, inferred]
- Sounds are loaded from the pack file on the main thread at first play (`engine/kernel/api/tl_audio_sound.gd:177-195`).
  Area 04 asks for a hitch probe for exactly this. [read]

### F9. The build grew from 124 MB to 190 MB, and over half of the growth is free to take back

| Part | 11 Nov (`docs/EXE.md:69-72`) | 30 Nov (`dist/ThirdLife/BUILD.txt`, build 20147ee) |
|---|---|---|
| total | 124 MB | 190 MB |
| `ThirdLife.exe` (stock release template) | 104 MB | 104 MB |
| `ThirdLife.pck` | 1.5 MB | 34.4 MB, 2,269 files |
| `games/` | 217 KB | 11.4 MB |
| `cache/` | 19 MB, 20 files | 39.6 MB, 30 files |
| rink core libraries | none | 3.0 MB |

- The pack file by kind, read from its directory with a scratch parser: 736 sounds 12.93 MB, 21 textures 7.13 MB, 521
  scripts 5.69 MB, 139 JSON files 5.15 MB, clips 1.68 MB, scenes 1.11 MB, fonts 0.74 MB. [recorded, local build]
- The cache is 18 far-picture meshes saved without compression (`engine/kernel/world/draw/draw_pictures.gd:226`).
  Compressed with zstd in a scratch run they are 4.4 MB of 40.5 MB (ratio 0.109). The same files are copied into the
  user's folder on a first start (`engine/kernel/world/plotfile.gd:94-108`). [recorded, read]
- The preset exports everything plus every JSON with no exclusion (`engine/export_presets.cfg:9-11`). 4.24 MB of the
  pack file is review and lab data no shipped script reads: the four skater oracles (2.34 MB), three recorded streams
  (0.92 MB), `cores/rink/lab` (0.73 MB), `proof` (0.15 MB), `schema` (0.11 MB). [recorded, read]
- `games/` holds the same HUD pictures three times: `T_UI_MenuBackdrop.png` is 1.82 MB in each of hokej,
  arsenal_hockey and robot_soccer, loaded uncompressed at run time (`engine/kernel/api/tl_hud_layer.gd:98-112`); the
  rink HUD set is about 16.8 MB of video memory per game. [recorded, estimate for the memory]
- 104 MB is the engine template itself; shrinking it means building Godot. Not this week.

### F10. Which tracked media ship, and what no budget covers

- 736 `.ogg`: all ship, inside the pack file. 1,901 `.jpg`: two ship (`engine/ui/editor/hud/timber-run.jpg`,
  `engine/ui/editor/hud/timber-finish.jpg`, 1.7 MB as textures); six lie in an ignored engine folder; 1,893 are shift evidence under
  `docs/`. 313 `.mp4`: none ship. [recorded]
- The asset manifest holds 40 entries: 38 generated kit parts and two meshes (`assets/manifest.json`). The roughly 21 MB
  of imported sounds, textures, scenes, clips and fonts that ship live under `engine/cores/rink`, `engine/rigs/skater`,
  `engine/style` and `engine/packs/*/assets`, outside `assets/<owner>/`, so `tl assets check` and
  `assets/budgets.json` never see them. `contracts/ASSETS.md:3` still says "no imported asset exists". [read]
- Sure: read.

### F11. Memory has an instrument and one leak check, on one dungeon of ten

- The hub prints a census (nodes, objects, resources, video and static memory) at every menu, in the world and in a
  dungeon (`engine/boot/hub.gd:148-161`). Nothing records or compares it. [read]
- The round-trip check `dungeon.trips` runs only the first dungeon of the list
  (`engine/tools/selftest.d/640-dungeon.sh:147-153`), though the instrument takes `--dungeon-index`
  (`engine/boot/hub.gd:450`). Nine dungeons, among them every game on the rink core with its native library, static
  stream cache (`engine/kernel/api/tl_audio_sound.gd:31`) and clip caches, have never been through it. [read]

### F12. World scale: caps far above anything measured

- The Home allows 400,000 blocks and 32,768 per chunk (`engine/kernel/world/build/blocks.gd:12-13`). Measured: 20,000
  placements, 5,000 per chunk; one edit rebuilds a section in 2.5 ms and a chunk body in 1.05 ms
  (`engine/kernel/world/build/BUILD.md:199-205`). The cap is 80 times the measured scale. No scenario covers the Home.
  [recorded, read]
- The village's cost model has no entry for a house game (`engine/kernel/world/tiers.json:22`, default 0.5 ms; hockey
  costs about 1.0). The front budget is 6 ms (`:13`): by the idle figures of F4 at most two rink-core games fit on
  it. Area 08 lists "the six house games as live village plots" as an open owner question and names its cost as this
  area's. [read, inferred]

### F13. The checkout weighs 1.84 GB, 92 % of it shift media

- Tracked files total 1,841 MB; `docs/shifts` is 1,693 MB (313 `.mp4` 1,182 MB, 1,901 `.jpg` 527 MB). Every worktree
  checks all of it out; a shift adds 23 to 271 MB. `.git` is 2.4 GB. Free disk fell to 29 GB on 25 Nov and to 18 GB
  on 27 Nov, under the 20 GB floor (`docs/shifts/STATE.md:407`, `:559`; `devx/lib/disk.mjs`). [recorded]

### F14. What is good and must not be broken

- Measurement that holds under load: processor-time watchdogs, each frame's best over runs, a measured "quiet", busy
  runs never a baseline (`docs/PERF.md` sections 1 and 4). Keep every one of these rules.
- The tracker pass of P2 (one pass per pack, sleeping-body fast path: `engine/kernel/api/tl_contact.gd:168-215`) and
  the arrival work of P12 (`engine/kernel/world/PATCHES-P12.md`). Do not re-open them without a new measurement.
- "A game in a world plays as it does alone" (15 of 15 on 30 Nov), the exe = editor hash check, the one window lock,
  the Godot slot governor of 29 Nov (`docs/shifts/2026-11-29-night/tools/slot.sh`), the solo and many budget classes
  with their Director rulings (`engine/kernel/host/invariants.gd:18-25`).
- The skater's parity with thirdjam, which the owner accepted on 24 Nov (`docs/shifts/STATE.md:91-94`): blocks 811
  and 812 hold it within 6 cm of the Unreal oracle.

## 3. Targets and how they are measured

The named machine is the only reference: Ryzen 7 7800X3D (16 threads), RTX 4090, Windows 11, Direct3D 12, a 1920 x 1080
window. The repo names no slower machine (the owner's decision of 20 Nov mentions low-end PCs without one). Budgets
below marked [proposal] are house numbers with a factor of two for the processor (a p99 of half a frame); they become
law only by owner decision 1. Until then the gate judges change against a quiet baseline with the tolerances of
`devx/lib/perf/ledger.mjs`.

| # | Target | Instrument | Baseline in the repo |
|---|---|---|---|
| T1 | A quiet ledger line holds, for each of the 10 dungeons, the idle run (`idle.<game>`) and the drawn frame under a bot (`win.<game>`: frame p50, p99, worst, load, first frame, draw calls, video memory); plus `house15` and `home.build`. The perf gate step judges `idle.hokej`, `idle.hockey`, `idle.shield_wall` beside `mix30` and `pile600` | `tl perf run --quiet-only --judge` (WP-07-01, -03, -16); gate step `perf` | 0 of 10 dungeons, no Home scenario; last line 21 Nov at `7a9357a` |
| T2 | `tl check --tier full --only packs` passes its budget checks on a quiet machine, 257 of 257 verb runs, with no pack exempted; under load a budget-only failure is read again alone and labelled, never silently passed | gate step `packs`; selftest `budget.class`, `budget.runs` | hockey p50 1.059 ms against 1.0 (30 Nov); packs 9 of 10 |
| T3 | No drawn frame over 33.4 ms after frame 120 in any `win.<game>` run; every frame over it is listed with its physics frame and a cause. [proposal] frame p99 at most 8.0 ms, p50 at most 4.0 ms | `worst_frame_ms`, `slow_frames` of the probe | unknown for dungeons; village worst frame 76.4 ms (`tour6`), 148.9 ms (`walk30`) |
| T4 | From the pick to frame 0 of a dungeon the load screen shows no frame before the load starts beyond 2, and still at least 30 in all; `load_ms` of every dungeon is on record | probe fields `screen_frames_before_load`, `screen_frames`, `load_ms` | 30 frames before the load (`engine/kernel/dungeon/dungeon.gd:120`); no `load_ms` on record |
| T5 | `dist/ThirdLife` at most 158 MB: cache at most 8 MB, pack file at most 30.5 MB | `tl perf run --scenario size`; `BUILD.txt` | 190 MB; cache 39.6 MB; pack file 34.4 MB |
| T6 | The skater figure tick costs at least 15 % less with a pose stream identical bit for bit; hokej idle p50 at most 2.9 ms | `pose_bench` (WP-07-12), `idle.hokej` | about 0.22 ms per figure-tick; hokej 3.08 to 3.49 ms |

Guard read for area 03 on Day 7: `idle.half_court` and `idle.shield_wall` p50 against 0.630 and 1.582 ms; a rise over
15 % is a finding for that plan.

## 4. Work packages

Rules for every package (they are not repeated below):

- **One Godot at a time, through the governor.** Prefix every command that starts Godot with
  `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 perf -- `. Never kill a process you did not start. Windows open
  only through tools that hold the window lock: `tl perf run` does, and `node perf/lock.mjs -- <command>` (WP-07-03)
  does for a windowed run that is not a scenario.
- **Measure by alternation.** A builder's machine is never quiet. Every before and after is an A/B in one sitting with
  `node perf/ab.mjs` (WP-07-02): base tree and new tree in turn, at least 4 runs each, both arms and their spread in
  the report. A difference inside the spread is "same". The quiet ledger line is the Director's, at the day's end.
- **Hash rule.** A package that changes engine or pack code runs `node perf/hashes.mjs` (WP-07-02) on base and new for
  every pack it can reach and shows `diff` empty. A changed `state_hash` ends the package: revert, report.
- **Repo law.** New `.gd` under `engine/` (outside packs) needs its `.gd.uid` (`bash engine/tools/tl.sh import`, commit
  it); no file over 600 lines and no growth of a file held at its baseline (`tl arch` `size-ratchet`); no
  `tl.<name>/<n>` schema string in engine code that a contract does not declare (`schema-versions`); no new public
  kernel API (none is needed below; if `api-v1` goes red, stop and report). Claim your globs in
  `.claude/sessions.json` first; work in `.claude/worktrees/p07-<name>`; `node devx/bin/tl.mjs check --tier fast`
  before every commit. A report is your final message, not a file named like one.
- **Never** edit `contracts/*`, `docs/generated/**` by hand, `spike/`, `kitlab/`, or `engine/cores/rink/native/thirdjam*`.

### WP-07-01. The ledger sees the house games: idle runs, all games in one world, a step that judges

- **Goal.** `tl perf` has a headless scenario per dungeon and one for all fifteen games in one world; `tl perf run`
  can judge; the gate step covers house games and stops early on a busy machine.
- **Why.** F2, F4, F12.
- **Files.** New `perf/dungeons.json`. `devx/lib/perf/scenarios.mjs` (`SCENARIOS`, new `parseVerify`),
  `devx/lib/perf/ledger.mjs` (`METRICS`, `TOLERANCE`), `devx/lib/commands/perf.mjs` (`parseRunArgs`, `run`),
  `devx/lib/gate/steps/perf.mjs` (`paths`, `run`), `devx/test/perf.test.mjs`, `docs/PERF.md` section 4.
- **Approach.**
  1. `perf/dungeons.json`: one row per entry of `engine/boot/dungeons.json`, `{id, pack, bot, cam, frames}`, `pack`
     relative to `engine/` as that file writes it (`packs/hokej`, `seeds/seed_paddle`):
     hokej `tests/bot_match_hand.gd` `follow`; robot_soccer `tests/bot_first_match.gd` `follow`; arsenal_hockey
     `tests/bot_match_hand.gd` `follow`; half_court `tests/bot_match_auto.gd` `play`; bumper_kart_football
     `tests/bot_first_match.gd` `play`; shield_wall `tests/bot_first30.gd` `duel`; biplane_duel `tests/bot_verbs.gd`
     `chase`; hockey `tests/bot_match.gd` `arena`; parkour `tests/bot_course.gd` `orbit`; seed_paddle
     `tests/bot_win.gd` `court`. `frames` 1800. Check each bot against the pack's manifest; a name that is missing
     falls back to the manifest's first test and the scenario's detail says so. A test of the file fails when a row
     names a pack that `engine/boot/dungeons.json` no longer lists, or the reverse. Bot paths are relative to the
     pack, as in its manifest.
  2. Scenario `idle.<id>` (headless): `bash engine/tools/tl.sh smoke --pack=<pack> --frames=1800 --seed=1` with
     `TL_QUIET=1`; `parseVerify(text)` takes the last `tl.verify/1` line, throws unless `ok` is true, and maps
     `frame_ms_p50` to `sim_tick_ms_p50`, `frame_ms_p99` to `sim_tick_ms_p99`, `tick_ms_max` to `worst_tick_ms`,
     `entities_max` to `nodes_max`, `bodies_max` to `bodies_max`. This is the same run `invariants` judges, so the
     ledger now keeps the contract's own number on a quiet machine. `TL_PERF_PACK=<folder>` replaces the row's pack
     (for ablations on a copy).
  3. Scenario `house15` (headless): `world.sh run --packs=<every `from` of engine/boot/games.json> --mode=bot
     --frames=1800 --state=1`, parsed by the existing `parseWorld`.
  4. `METRICS` gains `nodes_max`, `bodies_max` (information only, no tolerance), `video_mb` (rel 0.10, abs 16) and
     `build_mb`, `pck_mb`, `cache_mb`, `games_mb` (rel 0.05, abs 1) for the packages below.
  5. `tl perf run --judge`: after the run, for each scenario with a last quiet baseline on this machine, print the
     `compareScenario` rows; when the run was quiet a `REGRESSED` row makes that scenario's step fail; when busy the
     line says "measured, not judged". Without `--judge` nothing changes.
  6. Gate step: default list `mix30,pile600,idle.hokej,idle.hockey,idle.shield_wall`; `paths` gains
     `engine/packs/**`, `engine/cores/**`, `engine/boot/**`, `engine/tools/world.sh`, `engine/tools/tl.sh`; judge the
     first sample before running anything and return `notRun` at once when it is busy.
- **Not to do.** Do not add the windowed scenarios to the gate step. Do not change a tolerance that exists. Do not
  make a busy run a pass.
- **Acceptance.** `node devx/bin/tl.mjs check --tier fast` prints `PASS  devx.test` with a higher found count;
  `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 perf -- node devx/bin/tl.mjs perf run --scenario idle.hokej,house15 --no-record`
  prints `PASS  perf.idle.hokej` and `PASS  perf.house15` with `sim_tick_ms_p50` in each detail.
- **Red first.** New tests in `devx/test/perf.test.mjs` fail before the change: `parseVerify` on a captured report;
  `--judge` on a fake ledger (quiet and regressed fails, busy does not); the step returns `notRun` without calling a
  scenario when the first sample is busy; every row of `perf/dungeons.json` names a dungeon of
  `engine/boot/dungeons.json`.
- **Size** M. **Depends on** nothing. **Risk.** The gate's perf step grows by about 75 s on a quiet machine [estimate];
  rollback is the default list. **Context** devx: `tl check --tier fast`; `perf/` measures under load and starts only
  processes it ends.

### WP-07-02. Two tools every later package uses: A/B in one sitting, and a pack's hash table

- **Goal.** `node perf/ab.mjs` and `node perf/hashes.mjs`.
- **Why.** F3 (noise), the hash rule.
- **Files.** New `perf/ab.mjs`, `perf/hashes.mjs`, `devx/test/ab.test.mjs`.
- **Approach.**
  1. `perf/ab.mjs --a <repo root> --b <repo root> --scenario <id> [--runs 4]`: imports `SCENARIOS` from its own
     tree, runs the scenario against each root in the order A B B A A B B A with a context copy whose `REPO` and
     `ENGINE` point at that root, prints per metric: best, median and spread (max minus min) of each arm, the change
     of the medians in percent and a verdict: `better` or `worse` only when the medians differ by more than the larger
     spread, else `same`. Last line `tl.devx/1` JSON. Exit 0 always (it reports, the reader decides). `--env-a K=V`
     and `--env-b K=V` (repeatable) set environment variables for one arm's runs only (set before the run, restored
     after), so one tree can be compared with itself under two settings.
  2. `perf/hashes.mjs <repo root> <pack dir> [--out <file>]`: `tl.sh smoke`, then `tl.sh bot --test=<t>` for every
     manifest test, serially, `TL_QUIET=1`; one line each `<verb> <ok> <state_hash> <frames>`; exit 1 when any run
     printed no report. Two files compare with `diff`.
  3. The base arm is a second worktree at the base commit: `git worktree add .claude/worktrees/p07-base <sha>`, then
     `bash engine/tools/tl.sh import` there once. Remove it only with `node devx/bin/tl.mjs trees remove p07-base --apply`.
- **Not to do.** Never run the two arms at the same time (that is `perf/accept.mjs`, a different question).
- **Acceptance.** `node --test devx/test/ab.test.mjs`: the verdict function on fixed numbers (inside the spread is
  `same`; outside is `better` or `worse`); the order string for 4 runs. Then, through the governor,
  `node perf/ab.mjs --a . --b . --scenario pile600 --runs 2` prints `same` for `sim_tick_ms_p50` (a tree against
  itself).
- **Red first.** The test file fails before the tool exists.
- **Size** S. **Depends on** nothing (it reads `SCENARIOS` as they are). **Risk** none to the product. **Context**
  devx.

### WP-07-03. The drawn-frame probe

- **Goal.** One instrument, switched on by an environment variable, that records what a window costs: load by step,
  first frame, every drawn frame, the pack tick, render time, draw calls, memory. Scenarios `win.<id>` and
  `open.<id>` use it. Two halves for two builders: the engine half (steps 1 to 5 and block 870) and the devx half
  (steps 6 and 7, `perf/lock.mjs`), which edits the file WP-07-01 edits and so follows it.
- **Why.** F1, F7, F8, F11; area 04's request for a hitch probe.
- **Files.** New `engine/kernel/runner/perf_probe.gd` (no `class_name`, under 200 lines).
  `engine/kernel/runner/worker.gd` (at most 8 lines; 506 today), `engine/kernel/dungeon/dungeon.gd` (at most 10 lines;
  574 today). New `engine/tools/selftest.d/870-perf-probe.sh`. `devx/lib/perf/scenarios.mjs` (`win.<id>`, `open.<id>`, parser),
  new `perf/lock.mjs` (runs one command inside `withWindowLock`), `devx/test/perf.test.mjs`, `docs/PERF.md`.
- **Approach.**
  1. `engine/kernel/runner/perf_probe.gd` extends `RefCounted`: `start(tree, out_path)`, `mark(key)`, `tick(frame, usec)`, `hold(on)`,
     `finish(extra)`. `start` notes the time, switches `RenderingServer.viewport_set_measure_render_time` on for the
     root viewport and connects `RenderingServer.frame_post_draw`. Use the calls
     `engine/kernel/world/draw/view.gd:245`, `:507-508` and `:569-571` already make.
  2. It keeps: `load_ms` and `load_steps_ms` from the marks `PackLife` gives (`assets`, `script`, `enter_tree`,
     `setup`, `laws`, `bot`: set `life.on_mark`, which the worker leaves unset); `first_frame_ms`; the time between
     drawn frames after the first 120 (`frame_ms_p50`, `frame_ms_p99`, `worst_frame_ms`, `frames`,
     `frames_over_16_7_ms`, `slow_frames` as at most 40 `[physics frame, ms]`); `warmup_worst_ms` for the first 120;
     the pack tick's own time (`tick_ms_p50`, `tick_ms_p99`, `tick_ms_max`: the worker already brackets it for the
     watchdog at `engine/kernel/runner/worker.gd:338-358`); `render_cpu_ms_p50`, `gpu_ms_p50`; every 60th frame `draw_calls`,
     `primitives`, `objects` (largest seen), `video_mb`, `nodes`, and `static_mb` where the binary counts it. In the
     dungeon also `screen_frames_before_load` and `screen_frames` (drawn frames of the load screen).
  3. `finish` writes one JSON object to `TL_PERF_OUT` with `"schema": "thirdlife.perf/1"` (the exe side's naming, as
     `thirdlife.exe/1`; not a `tl.` schema) and `state_hash`, `frames`, `pack`. A run that trips or is killed writes
     nothing, and the scenario then throws.
  4. Worker: when `TL_PERF_OUT` is set, make the probe before `_load_pack`, mark, tick, call `hold` around `_grab`,
     finish before the result is stored. Dungeon: the same, and switch vsync off only after `loaded`, as
     `engine/boot/frames.gd:28-29` does, so the load screen is timed as shipped.
  5. Headless it records only load and tick values and says `"headless": true`.
  6. `win.<id>`: under `withWindowLock`, `tl.sh capture --pack=<pack> --cam=<cam> --test=<bot> --frame=<frames>
     --hud=on --out=<temp png>` with `TL_PERF_OUT=<temp file>`; map the file to `frame_ms_p50`, `frame_ms_p99`,
     `worst_frame_ms`, `sim_tick_ms_p50` (from `tick_ms_p50`), `gpu_ms`, `render_cpu_ms`, `draw_calls`, `primitives`,
     `load_ms`, `first_frame_ms`, `video_mb`, `nodes_max`. The worker already runs a capture with a bot in a
     1920 x 1080 window at one physics step per drawn frame (`engine/kernel/host/host.gd:436-441`), so no new verb is
     needed. The scenario honours `TL_PERF_PACK` (as `idle.<id>`), `TL_PERF_RES` (the capture's `--res`) and passes
     `TL_PERF_ABLATE` on to the probe.
  7. `open.<id>`: under `withWindowLock`, `<godot> --path engine res://boot/boot.tscn -- --dungeon=res://<pack>
     --frames=600` with `TL_PERF_OUT`: the dungeon's own door, as the exe runs it (`Manifest.resolve_dir` takes a
     `res://` or an absolute folder, `engine/kernel/runner/manifest.gd:44`). Metrics `load_ms`, `first_frame_ms`;
     `screen_frames_before_load` and `screen_frames` as information (add both to `METRICS` in
     `devx/lib/perf/ledger.mjs` without a tolerance, so `tl perf trend` shows them).
- **Not to do.** No new runner verb or report key (that is the contract). Nothing in the probe may be read by a pack
  or reach `_pack_state`. No clock assertion in the selftest.
- **Acceptance.** `bash engine/tools/selftest.sh perf.probe` prints `PASS perf.probe.writes` (a smoke of
  `kernel/examples/ex_bounce` with `TL_PERF_OUT` set leaves a file that parses and names the run's `state_hash`) and
  `PASS perf.probe.same_hash` (the same smoke with and without the variable reports the same `state_hash`). Then
  `node devx/bin/tl.mjs perf run --scenario win.hokej --no-record` prints `PASS  perf.win.hokej` with `frame_ms_p99`,
  `load_ms` and `video_mb` in its detail. `bash engine/tools/selftest.sh dungeon.` stays 6 of 6.
- **Red first.** Block 870 fails before the change (no file is written).
- **Size** M (the largest of the plan's M: if the dungeon hook slips, land the worker half first). **Depends on**
  WP-07-01 for the devx half. **Risk.** The capture window opens at 0,1440; if frames there read throttled
  (about 270 ms, the sign P12 met), set `TL_PERF_WINDOW_POS` and say so. Rollback: the hooks are inert without the
  variable. **Context** kernel: `engine/tools/selftest.sh` stays green; `engine/JOURNAL.md` gets the entry.
  engine-tools for the block; devx for the scenarios.

### WP-07-04. The budget takes its extra runs for the budget that was missed

- **Goal.** `invariants` does what `contracts/RUNNER.md:124` says, for each class.
- **Why.** F3.
- **Files.** `engine/kernel/host/invariants.gd` (new `func more_runs_wanted(idle: Array) -> bool`),
  `engine/kernel/host/host.gd:191` (one line replaced by one line; the file is held at 605),
  `engine/kernel/host/budget_class_test.gd`, `engine/tools/selftest.d/845-budget-class.sh`.
- **Approach.** `more_runs_wanted` returns false at `2 + BUDGET_EXTRA_RUNS` runs; else it reads
  `robust_frame_p99(idle)` and the pack's `budget_class` (as `_invariant_checks` does at `engine/kernel/host/invariants.gd:137`) and
  returns true when the p99 is over the class's p99 budget or the p50 over the class's p50 budget. Line 191 of `engine/kernel/host/host.gd`
  becomes `while bool(_inv.call("more_runs_wanted", idle)):`. Nothing else moves: runs `a` and `b` still decide
  determinism.
- **Not to do.** Do not touch a budget constant. Do not add a run when both budgets are met.
- **Acceptance.** `bash engine/tools/selftest.sh budget.` prints `PASS budget.class` and a new `PASS budget.runs`:
  with synthetic `frame_us` series a many-class pack at p50 1.2 ms and p99 2 ms wants a third run; a solo pack at
  p99 5 ms wants none; any pack with four runs wants none. Then `bash engine/tools/tl.sh invariants
  --pack=engine/packs/hokej` passes and its `invariants.solo_frame_budget` detail reads "each frame's best of 2
  runs" whenever its p99 is under 8 ms (before: 3 or 4 runs whenever the p99 was over 4 ms).
- **Red first.** `budget.runs` fails before the function exists.
- **Size** S. **Depends on** nothing. **Risk.** A pack over its p50 budget costs two more idle runs (hockey: about 11 s
  [estimate]); a rink-core pack saves about 40 s per `invariants` [estimate]. Rollback: the one line. **Context**
  kernel.

### WP-07-05. A budget-only failure in the packs step is read again alone, and says so

- **Goal.** The 257-run `packs` step no longer fails on one clock reading, and never hides one.
- **Why.** F3.
- **Files.** `devx/lib/gate/steps/packs.mjs` (`gatePacks`, `run`), `devx/test/packs.test.mjs`,
  `docs/GATE-HONESTY.md` (one paragraph).
- **Approach.** In `gatePacks`, after every unit has run: for each failure whose verb is `invariants`, whose exit code
  is 1 and whose failed checks all match `invariants.(frame_budget|many_budget|solo_budget|solo_frame_budget)`, call
  `runVerb` once more. It is then alone in the step. If it passes, the unit counts as done and the step's detail
  carries `budget-reread-passed: <pack> first <ms>, alone <ms>`; if not, it stays failed and the detail carries both
  readings. Any other failed check (determinism, entity budget, a bot) is never read again.
- **Not to do.** No second re-read. No re-read of the whole step. No change to what `invariants` itself prints.
- **Acceptance.** `node devx/bin/tl.mjs check --tier fast --only devx.test` prints `PASS  devx.test`; new tests: a fake
  `runVerb` that fails `invariants.many_budget` once then passes gives `ok` with the label; one that fails twice
  stays failed with two figures; one that fails `invariants.determinism` is run once.
- **Red first.** The three tests fail before the change.
- **Size** S. **Depends on** nothing. **Risk** none. **Context** devx; docs in the same commit.

### WP-07-06. The first baseline of the ten dungeons, and what a frame is made of

- **Goal.** A table in `docs/PERF.md` (new section 8, "House games") of every `idle.` and `win.` scenario, the three
  ablations below, and a ranked list of the worst frame and the longest load step of each game.
- **Why.** F1, F4, F7, F8: none of the later cuts may be chosen by guess.
- **Files.** `docs/PERF.md`. No code.
- **Approach.**
  1. `node devx/bin/tl.mjs perf run --scenario idle.<all>,win.<all>,house15 --repeat 2` (about 40 minutes of machine
     time through the governor [estimate]). The line is recorded as it comes, quiet or busy; the Director's quiet
     line replaces it as baseline.
  2. Ablations on hokej, shield_wall and half_court, each `node perf/ab.mjs --a . --b . --scenario win.<id>` with one
     setting on arm B: (a) HUD hidden, `--env-b TL_PERF_ABLATE=hud` (a probe option that calls
     `TLHud.hide_all(ctx)` after the load: add it to the probe, 3 lines); (b) for hokej, figures off:
     `--env-b TL_PERF_PACK=<copy>` where the copy of the pack has `"figures": false` in its `data/view.json`
     (the tracked file is `engine/packs/hokej/data/view.json`; do not edit it); (c) `--env-b TL_PERF_RES=1280x720`.
  3. Per game write: frame p50, p99, worst; tick p50; render CPU; GPU; "other" = frame minus tick minus render CPU
     (scripts that only run when drawn); draw calls; primitives; video MB; nodes; `load_ms` with its largest step;
     the three worst frames with their physics frame.
  4. Close the section with the two findings WP-07-18 will take: the worst repeating frame over 33.4 ms and the
     longest load step, each with the evidence that it repeats (same frame within 2 in both runs).
- **Not to do.** Do not fix anything here. Do not quote a busy figure without the word busy.
- **Acceptance.** `node devx/bin/tl.mjs perf trend` lists `win.hokej/frame_ms_p99` and nine siblings;
  `docs/PERF.md` section 8 has ten rows and no empty cell that the probe can fill; `node devx/bin/tl.mjs arch` passes.
- **Red first.** Does not apply (measurement).
- **Size** M. **Depends on** WP-07-01, -02, -03. **Risk.** A bot that ends before frame 1,800 leaves the game idling:
  note the bot's own length and set `frames` in `perf/dungeons.json` to it. **Context** docs: docs in the same commit;
  kernel for the probe's ablation option.

### WP-07-07. Hockey under its budget, by measurement, in four hours or not at all

- **Goal.** `invariants.many_budget` of `engine/packs/hockey` reads at most 1.0 ms on a quiet machine, or the package
  ends with figures for owner decision 3.
- **Why.** F3.
- **Files.** `engine/packs/hockey/scripts/*.gd` only where step 3 points.
- **Approach.**
  1. After WP-07-04, read `tl.sh invariants --pack=engine/packs/hockey` three times at the day's quiet window. All
     three at or under 1.0: done, no code change; write the three figures.
  2. Else rank by ablation in a scratch copy of the pack, runs interleaved (`node perf/ab.mjs --a . --b . --scenario
     idle.hockey --env-b TL_PERF_PACK=<copy>`): no rig ticks; bots idle (no step of `engine/packs/hockey/scripts/ai/brain.gd`); no `fun`, `abilities`, `boosts`; no keeper.
     Half-court found half its frame this way (F1).
  3. Cut the largest share by changes that keep the idle hash and all 56 manifest bot hashes
     (`node perf/hashes.mjs . engine/packs/hockey`). Allowed: skipping drawing-only work in a headless run with no bot
     (the precedent on main is `engine/packs/half_court/scripts/view.gd:51`), hoisting per-tick lookups and
     allocations. Not allowed: any change to the order or value of a simulation step.
  4. Stop at four hours of work. Report the ablation table whatever the end.
- **Not to do.** Do not move hockey off its village plot, do not touch `engine/boot/*.json`, do not raise a constant:
  those are decision 3. Say plainly in the report that step 3's first kind of change makes the idle number smaller
  without making the windowed game cheaper; `win.hockey` in the ledger is what keeps that visible.
- **Acceptance.** Through the governor, `node devx/bin/tl.mjs check --tier full --only packs`: `PASS  packs` with
  `found 10, completed 10; verb runs 257 of 257`; `diff` of the two hash tables empty;
  `bash engine/tools/world.sh alone --packs=engine/packs/hockey --mode=bot --frames=20000` prints
  `PASS world.alone`.
- **Red first.** The quiet reading of step 1 is the red (1.059 ms on 30 Nov).
- **Size** M, capped. **Depends on** WP-07-02, -04. **Risk.** Area 01 and 04 edit house packs this week and 04 adds
  per-call work to `TLAudio`: take the reading on the merged tree. Rollback: the pack's commit. **Context** packs:
  every house game passes all verbs.

### WP-07-08. The load screen's half second runs during the load, not before it

- **Goal.** A dungeon starts loading after 2 drawn frames of its load screen; the screen still stays at least 30
  frames in all, as the owner picked ("a load screen with its title for half a second", `docs/EXE.md:99-100`).
- **Why.** F8, T4.
- **Files.** `engine/kernel/dungeon/dungeon.gd` (`open`, `_hide_loading`, `LOAD_SCREEN_FRAMES`; stay under 600 lines).
- **Approach.** Replace the loop at `:119-123` by a wait of 2 drawn frames. Count the drawn frames of the load steps
  (the loop at `:171-173` already awaits one per step). After the last step, while fewer than `LOAD_SCREEN_FRAMES`
  frames were drawn since `_show_loading()`, await more, with the physics server still off and `run` still disabled;
  only then set `PhysicsServer3D.set_active(true)`, the process mode, `loaded`, and hide the screen. The order of every
  call into the pack is unchanged, and headless nothing changes at all (the wait is inside `if not _headless`).
- **Not to do.** Do not cache or skip lint (hashing a pack costs as much as linting it: 60 to 100 ms against 103 ms,
  `engine/kernel/world/draw/draw_pictures.gd:190`; a key by file time would weaken the fence). Do not start physics before the screen hides.
- **Acceptance.** `bash engine/tools/selftest.sh dungeon.` prints 6 PASS lines (`dungeon.hash_alone` and
  `dungeon.trips` hold the hashes). Through the governor,
  `node devx/bin/tl.mjs perf run --scenario open.hokej --no-record` prints `PASS  perf.open.hokej` with
  `screen_frames_before_load 2` (30 before) and `screen_frames` at least 30. `bash engine/tools/export.sh check`
  passes on the next export.
- **Red first.** `open.hokej` before the change shows `screen_frames_before_load 30`.
- **Size** S. **Depends on** WP-07-03 (same file: land after it). **Risk.** Area 08 (trophies, `:322-326`) and area 10
  may edit this file: rebase, the hunks are apart. Rollback: the commit. **Context** kernel.

### WP-07-09. The far pictures are saved compressed

- **Goal.** The picture cache a build ships and a user's folder holds shrinks by about nine tenths.
- **Why.** F9, T5.
- **Files.** `engine/kernel/world/draw/draw_pictures.gd:226` (add `ResourceSaver.FLAG_COMPRESS` to the save call).
- **Approach.** One argument. The key is unchanged, so files already in a user's cache stay valid and are read as
  before; the loader reads both forms. A/B the cost of reading with `perf/ab.mjs --scenario tour6`, each arm with its own
  `TL_CACHE_DIR` (`--env-a`, `--env-b`): first into empty temporary folders, then again with the folders filled; compare `first_frame_ms`, `six_built_ms`
  and the tour line's `pic_main_ms_max`.
- **Not to do.** Do not change `PIC_VERSION` or the key. Do not compress on the main thread (the save is a worker
  task already).
- **Acceptance.** After the filled run, `du -sk <temp>/pictures` of arm B is under 20 % of arm A's;
  `bash engine/tools/selftest.sh world.` passes (the picture cases among them); the A/B verdict for `first_frame_ms`
  is `same` or `better`. The next `BUILD.txt` reads `cache: ... KB` under 8,000 (39,621 on 30 Nov).
- **Red first.** The size of arm A.
- **Size** S. **Depends on** WP-07-02. **Risk** low: if reading turns out slower by more than the spread, revert and
  record the figures. **Context** kernel.

### WP-07-10. The weight of a build is measured, and review data leaves the pack file

- **Goal.** `tl perf run --scenario size` records the build by part; the pack file loses the 4.2 MB nothing shipped
  reads.
- **Why.** F9, F10, T5.
- **Files.** New `perf/pck_list.mjs`. `devx/lib/perf/scenarios.mjs` (`size`), `devx/test/perf.test.mjs`,
  `engine/export_presets.cfg:11`, `docs/EXE.md` (the size paragraph), `docs/PERF.md`.
- **Approach.**
  1. `perf/pck_list.mjs <file.pck>`: read the directory of a Godot 4.7 pack file. Layout as found in
     `dist/ThirdLife/ThirdLife.pck`: `u32` magic `0x43504447`, `u32` format (4), three `u32` engine version, `u32`
     flags, `u64` file base, `u64` directory offset, 16 reserved `u32`; at the directory offset a `u32` count, then
     per file `u32` path length, the path (padded with zero bytes), `u64` offset, `u64` size, 16 bytes of MD5, `u32`
     flags. Refuse any other format number by name. Export `list(file)` returning `[{path, size}]`.
  2. `size`: throws "no build at dist/ThirdLife" without one; else `build_mb` (the folder), `exe_mb`, `pck_mb`,
     `games_mb`, `cache_mb`, and from the pack file `pck_files`, `pck_audio_mb`, `pck_tex_mb`, `pck_script_mb`,
     `pck_json_mb`. Not windowed, not in the gate step.
  3. `exclude_filter="rigs/skater/review/*.json,cores/rink/view/*.stream.json,cores/rink/lab/*,cores/rink/proof/*,cores/rink/schema/*"`.
     How the engine matches a pattern (with or without `res://` in front) was not verified: the lister is the judge,
     and none of those paths may be in the new pack file. Before setting it, confirm with `git grep` that no script
     outside those folders, the gyms and `tests/` reads any of them (the planner found none;
     `rigs/skater/review/*.gd` must stay: gyms and two pack tests preload
     `engine/rigs/skater/review/skater_defects.gd`).
  4. Export to a side folder and check it: `bash engine/tools/export.sh --commit <text> --out dist/p07-size`, then
     `bash engine/tools/export.sh check --out dist/p07-size`, then search the check's logs for `not found`, `Failed`,
     `ERROR`.
- **Not to do.** Do not exclude any `.gd` (a preload of a missing script fails only when it is met). Do not touch
  `dist/ThirdLife` (the owner's build). Do not dedupe the HUD pictures here (it needs a kernel API and the template:
  left out, section 6).
- **Acceptance.** `node devx/bin/tl.mjs perf run --scenario size --no-record` prints `PASS  perf.size` with
  `pck_mb`; on the side build `pck_mb` at most 30.5 (34.4 before) and `export.sh check` ends
  `PASS export.check`. `node --test devx/test/perf.test.mjs` passes a new case that lists a small fixture pack file
  made in the test.
- **Red first.** The lister test fails before the tool exists; `pck_mb` before is 34.4.
- **Size** M. **Depends on** WP-07-01. **Risk.** An export opens a window for about 80 s and takes about 110 s: run it
  through the governor, once per arm. Rollback: the preset line. **Context** boot: `tl check --tier full --only
  world`, the exe exports; devx.

### WP-07-11. Every dungeon goes through the round-trip leak check

- **Goal.** A scenario `leaks` runs menu, world, menu, dungeon, menu three times for each of the ten dungeons and fails
  on growth.
- **Why.** F11.
- **Files.** `devx/lib/perf/scenarios.mjs` (`leaks`), `devx/test/perf.test.mjs`.
- **Approach.** For index 0 to 9: `<godot> --headless --fixed-fps 60 --path engine res://boot/boot.tscn -- trips
  --out=<abs file> --trips=3 --ticks=300 --frames=600 --dungeon-index=<i>`. Read the census lines as
  `engine/tools/selftest.d/640-dungeon.sh:156-176` does: between the menu after the first round trip and the last
  menu, nodes and resources equal, objects within 16, `static_mb` within 1.0. The scenario throws with the dungeon's
  title and the four deltas on the first that grows; its metrics are the largest deltas seen.
- **Not to do.** Do not put it in the gate (ten Godot runs); it belongs to the day's end list and to Day 7.
- **Acceptance.** `node devx/bin/tl.mjs perf run --scenario leaks --no-record` prints `PASS  perf.leaks` naming ten
  dungeons, or FAIL with one name: a finding for WP-07-18, not a reason to weaken the limits.
- **Red first.** A parser test on a captured `trips.jsonl` with one grown census fails the scenario.
- **Size** S. **Depends on** WP-07-01. **Risk** none. **Context** devx.

### WP-07-12. The skater figure tick: a bench first, then the allocations

- **Goal.** A figure tick at least 15 % cheaper with every pose identical bit for bit.
- **Why.** F5, T6.
- **Files.** New `engine/cores/rink/view/pose_bench.gd` (cores may use rigs; rigs may not use cores).
  `engine/rigs/skater/tl_rig_skater_body.gd`, `engine/rigs/skater/tl_rig_skater_anim.gd`,
  `engine/rigs/skater/tl_rig_skater_pose.gd`, `engine/rigs/skater/tl_rig_skater_blendspace.gd`. Not
  `engine/rigs/skater/tl_rig_skater.gd` (589 lines).
- **Approach.**
  1. Bench. Model it on `engine/cores/rink/view/verb_gym.gd` (five a side on the real core, the human from the
     recorded hand `engine/cores/rink/view/verbs.stream.json`, every skater a pawn and a figure, headless). For
     1,800 frames, after each tick feed every figure's 24 local rotations (`local_rotations()`,
     `engine/rigs/skater/tl_rig_skater_body.gd:344`) and its pelvis and stick translations into one SHA-256 through
     `var_to_bytes`; time only the span in which the pawns and figures are ticked. Print one JSON line: `pose_sha`, `fig_tick_us_p50` per
     figure, `frames`, the core's `state_hash`. Run: `<godot> --headless --fixed-fps 60 --path engine --script
     res://cores/rink/view/pose_bench.gd`.
  2. Record `pose_sha` on the base. It is the guard for every step below.
  3. Three changes first, then measure with `perf/ab.mjs` (add a scenario `bench.skater` that runs the bench):
     the clip plan as three `PackedInt32Array` per clip instead of rows (`_plan`, `sample_clip`); the parent chain of
     every bone built once in `TLRigSkaterPose.bind` and used by `modify_bone`; the bone indices of `evaluate`
     (`spine_02`, `neck_01`, `upperarm_r`) resolved once after `bind`.
  4. **Kill rule.** If the three together give less than 5 % of `fig_tick_us_p50`, stop, keep them if `same` or
     `better`, report, close.
  5. Else continue one at a time, measuring each: `globals` and `global_rotations` writing into arrays the caller
     owns (`_show` keeps `_g`; `layered` uses two static scratch arrays; it is not re-entrant); `_rules` evaluated in
     place in the same order without building arrays; the blend space's `weigh` filling its two packed arrays in
     place.
- **Not to do.** Do not change the order of any arithmetic, the type of a stored number, or what a tick computes. Do
  not cache poses across figures. Do not skip a figure that is off screen (the driver learns from its own last pose).
  No native code (section 7, decision 6).
- **Acceptance.** `pose_sha` equal to the base's after every step; `bash engine/tools/selftest.sh rig.skater` prints
  7 PASS lines (`rig.skater.driver`, `.oracle`, `.red`, `.verbs`, `.verbs.oracle`, `.verbs.throw`, `.verbs.toys`);
  hash tables of hokej, arsenal_hockey and robot_soccer unchanged (`perf/hashes.mjs`, 44 runs); the A/B table shows
  `fig_tick_us_p50` `better` by at least 15 %, or the kill rule's report. `node devx/bin/tl.mjs arch` passes
  (module walls).
- **Red first.** The guard is written first and passes on the base; the base's `fig_tick_us_p50` is the "before".
- **Size** L. **Depends on** WP-07-02. **Risk.** Area 03 plans no change under `engine/rigs/skater/` (its plan, section
  on guards); if that changes, 03 goes first and this rebases. Rollback per step. **Context** rigs: references nothing
  outside itself, `tl arch` module-walls; cores for the bench: `engine/tools/selftest.sh rink` stays green.

### WP-07-13. The HUD layer draws a ring from tables

- **Goal.** A ring costs three triangle arrays built from cached unit-circle and index tables, with the same vertices
  as today.
- **Why.** F7.
- **Files.** `engine/kernel/api/tl_hud_layer.gd` (`_ellipse_band`, `_draw_ring`; 384 lines), new
  `engine/kernel/api/hud_ring_case.gd`, new `engine/tools/selftest.d/873-hud-ring.sh`.
- **Approach.** A static `PackedVector2Array` of the 72 unit directions and a static `PackedInt32Array` of the 432
  indices, made once. `_ellipse_band` fills points and colours with the same expressions (`c + d * rad * f1`, then
  `f0`) and hands the cached indices to `canvas_item_add_triangle_array`. Before the change, add
  `_ring_points(c, rad, f0, f1)` returning the points `_ellipse_band` computes (a test seam; the leading underscore
  keeps it out of the API index and the API contract, `devx/lib/arch/apiindex.mjs:85`). The case calls it by name and
  compares its output for three fixed rectangles with a SHA-256 recorded from the old loop.
- **Not to do.** Do not skip a redraw when the shapes look unchanged (the pack owns that decision). Do not change `n`.
- **Acceptance.** `bash engine/tools/selftest.sh hud.ring` prints `PASS hud.ring.same`; `perf/ab.mjs --scenario
  win.hokej` shows "other" (frame minus tick minus render CPU) `same` or `better`. If `same`, keep the change only if
  the code is not longer, and say so.
- **Red first.** The case is written first with the old loop's digest and must pass before and after.
- **Size** S. **Depends on** WP-07-03, -06 (the ablation says whether the HUD matters at all: if hiding it moved the
  frame by less than 0.1 ms, drop this package and write that down). **Risk.** Areas 04 and 10 may touch HUD files:
  the hunk is one function. **Context** kernel.

### WP-07-14. Baked shaders in the build: measured on a cold folder, kept only if they pay

- **Goal.** Know what `shader_baker/enabled=true` buys on a first run, and adopt it only on evidence.
- **Why.** F8.
- **Files.** `engine/export_presets.cfg:29`, `docs/EXE.md` ("The first start").
- **Approach.**
  1. Two side builds from one commit with `--no-warm`: `dist/p07-bake-a` (off), `dist/p07-bake-b` (on). If the
     export prints an error with the flag on, stop: report the lines, leave it off.
  2. A cold user folder without touching anybody's: start each exe with `APPDATA` and `LOCALAPPDATA` set to fresh
     temporary folders. The boot line's `user_dir` must show the temporary path; if it does not, stop and report (do
     not delete the real `%APPDATA%\ThirdLife`).
  3. Alternate A and B three times each, a fresh folder every time: `node perf/lock.mjs -- <build>/ThirdLife.exe --
     --dungeon=<build>/games/hokej --frames=600` and the same for `shield_wall`, with `TL_PERF_OUT`. Read `load_ms`, `first_frame_ms`,
     `warmup_worst_ms`, `slow_frames`. Then once each warm (the same folder again).
  4. **Decision rule.** Adopt when the cold median of `first_frame_ms` plus `warmup_worst_ms` falls by at least 20 %
     for either game, the warm figures are `same`, `export.sh check` passes on B, and the pack file grows by at most
     20 MB. Else leave it off and write the table into `docs/EXE.md`.
- **Not to do.** Do not judge on the developer's warm caches. The graphics driver keeps its own cache outside these
  folders: say that the test is "cold for the engine, warm for the driver".
- **Acceptance.** The table of 12 cold and 4 warm runs in `docs/EXE.md`; when adopted, `bash engine/tools/export.sh
  check --out dist/p07-bake-b` ends `PASS export.check` and `tl perf run --scenario size` records the new `pck_mb`.
- **Red first.** Arm A is the "before".
- **Size** M. **Depends on** WP-07-03, -10 (same file, serial). **Risk.** Not verified that Godot 4.7.2 bakes shaders
  whose materials are made in code; step 1 finds out. Area 02 owns shaders: tell it the result either way.
  **Context** boot.

### WP-07-15. The rink snapshot builds its keys once (stretch)

- **Goal.** `snapshot()` no longer allocates a key string per field per skater per tick; the dictionary it returns is
  equal in every key and value.
- **Why.** F6.
- **Files.** `engine/cores/rink/native/src/rink_core.cpp` (`snapshot`, `:476-628`), the four libraries under
  `engine/cores/rink/bin/` (rebuilt), new `engine/cores/rink/view/snapshot_case.gd` and a selftest block.
- **Approach.** A struct of `Variant` keys holding `String` values, generated by the same include
  (`#define JAM_SKATER_FIELD(T, N) Variant N = String(#N);` and so on for puck and event fields), one static instance;
  the loops write `E[Keys.N] = GV(K.N)`. Keys stay `String`, so GDScript and `canon` of `engine/kernel/host/statehash.gd` see the same
  dictionary. First, on the base: a case that steps the regular cartridge 600 frames and hashes `var_to_str(snapshot())`
  every frame; record the digest. Build with `bash engine/tools/rink.sh build all` (about 6 minutes of compiling:
  through the governor, never beside a measurement).
- **Not to do.** Do not reuse dictionaries between ticks (packs keep references to the last snapshot). Do not touch
  anything under `native/thirdjam*`. Do not start this before Day 5 or if the toolchain is not found: say so and stop.
- **Acceptance.** The snapshot digest equal before and after; `bash engine/tools/selftest.sh rink` all PASS; hash
  tables of hokej, arsenal_hockey, robot_soccer unchanged; `perf/ab.mjs --scenario idle.hokej` `same` or `better`,
  with the measured saving per call from a 10,000-call loop in the case's log.
- **Red first.** The digest guard on the base.
- **Size** M. **Depends on** WP-07-02. **Risk.** A binary cannot be reviewed: the Director rebuilds and compares the
  digest. Rollback: the four files. **Context** cores: thirdjam's source byte for byte; `selftest.sh rink` green.

### WP-07-16. The Home on a ladder of block counts

- **Goal.** A scenario `home.build` records what the block layer costs at 5,000, 20,000 and 100,000 blocks.
- **Why.** F12; area 08 hands this area its dry-run figures at 1,000 and 50,000 blocks.
- **Files.** New `engine/kernel/world/build/build_ladder_probe.gd` (model: `engine/kernel/world/build/land_probe.gd`, and `engine/kernel/world/build/build_case.gd:240-310`
  for the calls and counters). `devx/lib/perf/scenarios.mjs`, `devx/test/perf.test.mjs`, `docs/PERF.md`.
- **Approach.** For each size place house batches as that case does, then print one JSON line: apply
  milliseconds, first build milliseconds and sections, the median and largest section rebuild, one edit's section and
  chunk-body time, a save's and a load's milliseconds and the file's bytes, static memory before and after. The
  scenario maps the 20,000 row to `load_ms` and keeps the rest as detail in `docs/PERF.md` section 9. Headless.
- **Not to do.** Do not edit `engine/kernel/world/build/build_case.gd` (600 lines) or any layer file. No pass or fail on a clock.
- **Acceptance.** `node devx/bin/tl.mjs perf run --scenario home.build --no-record` prints `PASS  perf.home.build`;
  the 20,000 row is within 30 % of `engine/kernel/world/build/BUILD.md:199-205` (357 ms apply, 281 ms build) or the difference is explained;
  `bash engine/tools/selftest.sh home.build` stays 8 of 8.
- **Red first.** A parser test on a captured line.
- **Size** M. **Depends on** WP-07-01. **Risk.** 100,000 blocks may take minutes or exhaust memory: cap the run at
  3,000 frames and report the size it reached. **Context** kernel; devx. Tell area 08 before landing a file in
  `engine/kernel/world/build/`.

### WP-07-17. Worktrees without the shift media (optional)

- **Goal.** `tl trees add <name> [--lean]` makes a worktree; `--lean` leaves `.mp4`, `.jpg` and `.png` under
  `docs/shifts` out of the checkout.
- **Why.** F13.
- **Files.** `devx/lib/commands/trees.mjs`, `devx/lib/trees/core.mjs`, `devx/test/trees.test.mjs`, `CLAUDE.md` (one
  line).
- **Approach.** `git worktree add --no-checkout .claude/worktrees/<name> -b <branch> main`; in it
  `git sparse-checkout init --no-cone` and `git sparse-checkout set '/*' '!/docs/shifts/**/*.mp4'
  '!/docs/shifts/**/*.jpg' '!/docs/shifts/**/*.png'`; `git checkout`. `tl trees list` shows `lean` for such a tree.
- **Not to do.** Do not rewrite history or untrack anything (decision 5). Do not make lean the default.
- **Acceptance.** `node --test devx/test/trees.test.mjs` passes a case on a temporary repository: the lean tree holds
  no `.mp4`, `git status` there is clean, `node devx/bin/tl.mjs arch` passes inside it.
- **Red first.** The case fails before the verb exists.
- **Size** S. **Depends on** nothing. **Risk.** A lane that commits media from a lean tree still can. **Context** devx.

### WP-07-18. Reserve: the two worst findings of the baseline

- **Goal.** Fix the worst repeating frame and the longest load step that WP-07-06 named.
- **Why.** T3, T4; the causes are not known today.
- **Approach, decided now.** A finding qualifies when it repeats (same physics frame within 2 in two runs, or the same
  load step over 300 ms in two runs). Locate it by halving: the probe's `slow_frames`, then timing lines around the
  parts of that tick in a scratch copy of the pack. Allowed fixes: build once at setup what the frame built (nodes,
  meshes, materials, curves); load at the load step what the frame loaded (for a sound, a request to
  `ResourceLoader.load_threaded_request` during `_pack_setup` for the files an event table names, so `TLSound._stream`
  finds them loaded); share between the ten figures what each built for itself. Not allowed: changing when a physics
  body enters the tree or the order of a simulation step.
- **Acceptance.** `perf/ab.mjs --scenario win.<game>`: `worst_frame_ms` or `load_ms` `better`; the frame is gone from
  `slow_frames` in both runs; hash table of the game unchanged.
- **Red first.** The finding's own two runs.
- **Size** M for both. **Depends on** WP-07-06. **Risk.** The finding may sit in a file another area holds that day:
  then hand it over with the evidence. **Context** by the file.

## 5. Day-by-day schedule

Three builders (A devx, B engine, C budgets and packs), each in its own worktree. Quiet windows: the Director asks all
lanes to hold Godot for 20 minutes at the day's end and runs
`node devx/bin/tl.mjs perf run --quiet-only --wait 900 --judge` in the main checkout, so the line lands on `main`.

| Day | A | B | C | End-of-day check |
|---|---|---|---|---|
| 1 | WP-07-01, then the devx half of WP-07-03 | the engine half of WP-07-03 | WP-07-04, WP-07-05, WP-07-02 | fast tier green on each branch; `selftest.sh perf.probe` and `budget.` PASS; merge 04, 05, 02, 01, then 03 (engine half, devx half); Director: first quiet line with `idle.*` and `house15` |
| 2 | WP-07-09, WP-07-11 | WP-07-06 (serial: it holds the window lock) | WP-07-07 | `docs/PERF.md` section 8 complete; `perf run --scenario leaks`; quiet line with `win.*` |
| 3 | WP-07-10 | WP-07-08 | WP-07-07 ends by its cap; buffer | `selftest.sh dungeon.` 6 of 6; side build checked; `--only packs` 257 of 257 or decision 3 raised. **Cut line.** |
| 4 | WP-07-14 | WP-07-12 (bench, guard, first three changes, kill rule) | WP-07-13 | `rig.skater` 7 of 7; `hud.ring.same`; bake table started |
| 5 | WP-07-16 | WP-07-12 (rest) | WP-07-15 if the toolchain is there, else WP-07-17 | A/B tables for 12 and 13; `home.build` on record |
| 6 | WP-07-17, docs | WP-07-18 (frame) | WP-07-18 (load step) | every branch rebased on `main`, fast tier green |
| 7 | integration | integration | integration | see below |

Parallel and serial. Day 1's three lanes touch disjoint files (A `devx/lib/perf`, `devx/lib/commands/perf.mjs`,
`devx/lib/gate/steps/perf.mjs`, `devx/test/perf.test.mjs`; B `engine/kernel/runner`, `engine/kernel/dungeon`,
`engine/tools/selftest.d/870-perf-probe.sh`; C `engine/kernel/host`, `devx/lib/gate/steps/packs.mjs`,
`devx/test/packs.test.mjs` and the new `perf/ab.mjs`, `perf/hashes.mjs`, `devx/test/ab.test.mjs`). Serial: 03 before 08 (`engine/kernel/dungeon/dungeon.gd`); 10 before 14 (`engine/export_presets.cfg`); 06 before
13 and 18; 04 before 07. Windowed runs are one at a time by the window lock; exports one at a time.

**What ships if only three days happen:** WP-07-01 to WP-07-11: the ledger sees every house game, headless and in
a window; the gate judges three of them; budgets are read by the contract's own rule and a clock-only failure is
re-read and labelled; hockey is green or in front of the owner with figures; the leak check covers ten dungeons; a
dungeon opens half a second sooner; the build is over 30 MB smaller. That is the plan's value; days 4 to 6 are
headroom and reserve.

**Day 7.** Merge in schedule order. Then, through the governor: `node devx/bin/tl.mjs check --tier full` (every step
PASS; `perf` PASS or "could not run: machine BUSY" and then re-read alone at the quiet window);
`bash engine/tools/export.sh --commit <sha>` and `export.sh check` (the Director's build);
`tl perf run --quiet-only --wait 900 --judge` with every scenario, `leaks` and `size` included; area 03's guard read
(`idle.half_court`, `idle.shield_wall`). `docs/PERF.md` gets sections 8 (house games), 9 (the Home), 10 (how to read
`--judge`, the probe's fields, the re-read label); `docs/EXE.md` gets the new size and first-start tables. Handoff as
the last message: the quiet line's number, each target met or missed with its figure, every open finding.

## 6. Cross-area dependencies and collisions

| Area | Files or symbols both may touch | Ordering this plan needs |
|---|---|---|
| 01 game design | `engine/packs/hockey/**` (WP-07-07), the data files and entry scripts of the six games | 01's pack changes move `idle.*` and `win.*` figures: take quiet baselines after each day's merge; WP-07-07 reads hockey on the merged tree |
| 02 graphics | `engine/export_presets.cfg` (WP-07-10, -14), `engine/project.godot` rendering block, `engine/style/shaders/**` | this plan edits no shader and no look setting. It gives 02 `gpu_ms`, `draw_calls`, `video_mb` per dungeon and the 1280 x 720 against 1920 x 1080 ablation. The 8192 shadow map and MSAA (`engine/project.godot:38-40`) and the exe's TAA are 02's levers; their cost will be on record |
| 03 animation and rigs | `engine/rigs/tl_rig_node.gd`, `engine/rigs/tl_rig_biped.gd` (03 edits both heavily); `engine/rigs/skater/**` (03 touches none) | this plan edits only `engine/rigs/skater/`. Request to 03, to ride in its own edits: keep each bone's rest quaternion once instead of `get_bone_rest(bi).basis.get_rotation_quaternion()` per tick (`engine/rigs/tl_rig_node.gd:260`) and the name-to-index lookups of `to_q` (`:230`) once per rig. Day 7: this plan reads 03's guard |
| 04 feel and audio | `engine/kernel/api/tl_audio_sound.gd`, `engine/kernel/api/tl_audio.gd`; HUD and effects | not edited here. 04's hitch question (first play of a sound) is answered by `slow_frames` in WP-07-06 and fixed, if it shows, in WP-07-18 with 04's agreement |
| 05 bots | the bots named in `perf/dungeons.json` | if 05 renames or removes one, the scenario falls back to the manifest's first test and says so; 05 should tell this plan which bot is "a normal match" per game |
| 06 code quality | `devx/lib/gate/steps/packs.mjs`, `devx/lib/gate/engine.mjs`, `engine/kernel/host/host.gd`, `engine/kernel/host/invariants.gd`, selftest block numbers | WP-07-04 and -05 are small and land on Day 1; block numbers taken here: 870, 873 and one for WP-07-15. The length of the `packs` step (257 runs) is 06's |
| 08 world and sandbox | `engine/kernel/dungeon/dungeon.gd:322-326`, `engine/kernel/world/build/**`, `engine/kernel/world/draw/**` | WP-07-08 and 08's trophies hunk are apart: rebase. WP-07-16 adds one new file under `build/`: 08 agrees first. 08's figures (a dry run at 1,000 and 50,000 blocks; the world's rebuild after a dungeon) go into `docs/PERF.md` section 9. `house15` gives 08 the cost of "house games as village plots" |
| 09 Foreman | `invariants --home` budgets, the stall classifier, `engine/templates/rink_game/**` | WP-07-04 shortens `invariants` on rink-core games; tell 09. The HUD pictures copied into every Create game (2.3 MB each) are left to 09 and a kernel API decision |
| 10 designer UX | `engine/kernel/dungeon/dungeon.gd` (load screen), `engine/boot/menu.gd` | WP-07-08 keeps the half second the owner picked; if 10 redesigns the load screen, 10 goes first |

Not planned and needed from nobody this week: a settings screen (resolution scale, vsync), which would be the first
lever on a slower graphics card.

## 7. Owner decisions needed

1. **Should the drawn frame of a dungeon have a budget in the contract?** Recommendation: not yet. Record this week,
   then adopt from the quiet baseline: frame p99 at most 8 ms and no frame over 33.4 ms after frame 120 on the named
   machine, as an amendment to `contracts/RUNNER.md` and `contracts/PACK.md:140`. Without an answer: the gate judges
   change against the baseline; nothing is blocked.
2. **Is there a second, slower reference machine?** The repo names none. Recommendation: name one real machine or keep
   the factor of two on the processor and make no claim about graphics cards. Without an answer: all budgets stay on
   the named machine.
3. **If hockey still reads over 1.0 ms after WP-07-04 and WP-07-07:** (a) leave the check red, (b) take hockey off its
   village plot so it is judged alone like the other dungeons, or (c) raise `BUDGET_MANY_MS_P50` and the contract's
   line to 1.25 ms. Recommendation: (b). A 5,800-line match is a stage game, hokej already took its place as the
   reference, and (c) would let six such games overrun the 6 ms front budget. (b) costs an edit of
   `engine/boot/village.json` and of the exe check's tour, which enter hockey today; area 08 holds the village.
   Without an answer: the check stays red and is reported as such; nothing is weakened.
4. **Baked shaders (WP-07-14).** Recommendation: adopt only under the package's rule. Without an answer: measured,
   left off.
5. **Shift media in git (1.69 GB of 1.84 GB).** Recommendation: from this week shift videos and stills live outside
   the tree, with a tracked list of their hashes; decide later whether to purge history. Without an answer: only the
   optional lean worktree.
6. **A smaller engine template or native pose math.** Both are builds of their own (a custom Godot template for the
   104 MB exe; the skater's pose arithmetic in the rink library, against the rule that rigs reference nothing outside
   themselves). Recommendation: neither until decision 2 names a machine that needs them.
7. **The asset contract.** `contracts/ASSETS.md:3` says no imported asset exists; about 21 MB ship outside the
   manifest. Recommendation: let the `size` scenario watch the weight now, and amend the contract to cover binary
   files under `engine/` when the Director next edits it. Without an answer: the scenario only.
8. **Two quiet windows a day** (20 minutes, all lanes hold Godot). Recommendation: yes; without them every figure of
   the week is a busy figure and no baseline exists.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing here was run in the engine.** Every cost of a drawn frame, of a dungeon's load and of memory in a dungeon is
  unknown until WP-07-06. The order of days 4 to 6 rests on static reading and may be wrong; the kill rules and
  WP-07-13's drop rule exist for that.
- **Shares, not totals, are estimates.** The rig totals are recorded; how much each allocation costs is not. The 15 %
  of T6 is an estimate. The HUD's cost is entirely unmeasured.
- **Godot 4.7.2 details not verified:** that the shader baker handles shaders whose materials are made in code; that
  `APPDATA` redirects the exe's user folder (WP-07-14 checks the boot line first); that a capture window at 0,1440 is
  not throttled; the size of the engine's own text cache behind `TLHudLayer.measure`.
- **The pack file layout** was read from one build with a scratch parser; `perf/pck_list.mjs` must refuse another
  format number by name.
- **A quiet machine** may not exist in a week when nine other areas run Godot. Then the ledger gets busy lines only,
  the A/B tables carry the week, and T1 is missed in its "quiet" part. Decision 8 is the remedy.
- **Hockey** may not come under 1.0 ms by hash-keeping changes. The package is capped and decision 3 is ready.
- **Not read:** the scripts of the six new games beyond their headless switches; `engine/cores/rink/view/skater_show.gd` and
  `engine/cores/rink/view/skater_pawn.gd` line by line; `engine/cores/rink/arena/rink_react.gd` and
  `engine/cores/rink/arena/rink_arena.gd` beyond their load calls; the Home's layers beyond
  the block store; the terrain and draw folders beyond the picture cache; `engine/ui`; Foreman. The shaders and
  `engine/style/hall_post.json` were not read: their cost is left to the probe's `gpu_ms` and to area 02.
- **Not evaluated:** sound latency, input latency, the exe's start-up beyond the figures of 11 Nov, a second monitor
  or resolution, any machine but this one, and the length of the full gate (over an hour; area 06).
- **Local evidence.** Figures cited from `.tl/` and `dist/` are this checkout's run state of 21 and 30 Nov, not tracked
  files; a builder in a fresh worktree will not find them and should rely on the tracked sources beside them.
