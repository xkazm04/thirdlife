# World sandbox: week plan (2026-12-01)

Area 08: the Home, many games in one world, build mode, the edit log, items and sharing.
Written from a read of `main` at `e58344b0`. Nothing was run in Godot for this plan (section 8 says what that leaves
unverified). Line numbers are those of `e58344b0`.

## 1. Verdict in ten lines

1. The sandbox is past its own roadmap. M1 to M5 are built (M5 landed 27 Nov; the roadmap table still says "next"), M6
   (rules, runs, share codes, assemblies, day and night) landed the same day, and the walker fits the block grid since 30 Nov.
2. It is wide and well held: 35 Home selftest blocks (`home.` 201/201 on 27 Nov), and a game in a world still hashes as
   alone (15/15 on 30 Nov). Protection keeps builds and games apart by construction.
3. The journey a person walks is broken in four places that no gate sees.
4. (a) The LLM command bar refuses to open from the second visit on: two readers of one `settings.json` each reject the
   other's keys. M4, the product's "say it" way to build, is dead for every returning player.
5. (b) Five of the ten menu games can never record a win, and their results card says "won 0" after a won match.
6. (c) Every visit starts on the village road, 350 m from the nearest ground the land tools accept, and blocks built at
   that spot bury the player on the next visit.
7. (d) A save that cannot be read ends in "nothing is saved" with the previous save unused; a torn journal line swallows
   the next edit; an unfinished batch can come back half applied.
8. This week buys one outcome: **a Home a person can leave and come back to.** It remembers where you stood, keeps what
   you built through a crash, lets the model build again, tells the truth about play, and hands a course to a friend
   with its rules read out first. If the owner says yes, a door in the village leads to the house games and back.
9. Left out on purpose: residents, friends visiting, new op kinds or layers, stamps that carry their ground, the six
   house games as village plots, block streaming and world scale (07), the look (02), the designer panel (10).
10. Nothing before the cut line (day 3) needs an owner decision. Two things after it do: the door (decision 1) and a
    results seam for games without `TLRules` (decision 2).

## 2. Current state (evidence)

### 2.1 The roadmap against the code

`docs/TWO-WORLDS.md:220-226` is the roadmap table. What the code says:

| Milestone | Table says | Code says | Evidence |
|---|---|---|---|
| M1 edit log, autosave, build mode, 1 m blocks | built 26 Nov | built | `engine/kernel/world/build/edit_log.gd`, `build_file.gd`, `blocks.gd`, `block_mesh.gd`, `build_mode.gd`; blocks 752 (8 cases), 753, 754 |
| M2 land sculpt and paint | built 26 Nov | built | `land_layer.gd`, `tools/sculpt_tool.gd`, `tools/paint_tool.gd`; block 755 |
| M3 pieces, stamps as items, unlocks | built 26 Nov | built, half connected | `pieces_layer.gd`, `stamp_file.gd`, `unlocks.gd`, `trophies.gd`; blocks 756, 758; findings F2, F3 |
| M4 LLM command bar | built 26 Nov | built, dead after the first visit | `tools/command_tool.gd`, `command_ask.gd`, `command_link.gd`, `foreman/src/world_edit.ts`; blocks 757, 759; finding F1 |
| M5 water, paths, plants | next | built 27 Nov | `water_layer.gd`, `paths_layer.gd`, `plants_layer.gd`, `tools/water_tool.gd`, `tools/path_tool.gd`, `tools/plant_tool.gd`; blocks 761-763, 765; commits `5bf91b05` to `81468247` |
| M6 rules and runs (not in the table) | absent | built 27 Nov | `rules_layer.gd`, `rules_run.gd`, `rules_play.gd`, `starters/`, `stamp_code.gd`, `assembly.gd`, `engine/kernel/world/home/day_cycle.gd`; blocks 773-776, 785-799, 803; `contracts/BUILD.md` "Milestone 6" |
| The body fits the grid (F1 lane) | "not landed" in the 27 Nov verdict | landed 30 Nov | merge `8fd076fc`; `engine/kernel/world/terrain/walker_grid.gd`; blocks 795, 796 |

No tool is a stub any more: `build_mode.gd:28-33` lists eleven tools and none extends `tools/stub_tool.gd`.

### 2.2 What a person can do in the Home today

| Step | Today | Where it is thin |
|---|---|---|
| Menu, World | Arrives on the village road at (-60, 2), every time (`engine/boot/village.json:26`, `engine/kernel/world/draw/view.gd:304-314`) | F4 |
| Walk, run, jump, fly | Works; doorways two blocks high and a one-block hop since 30 Nov | no fresh person-shaped run since (F12) |
| Enter a game | E inside one of 8 village plots (three seeds, three examples, 3 v 3 hockey, parkour); Q or Esc puts him at the gate (`engine/kernel/runner/visit.gd:183-184`, `:361-367`) | The seven newest house games are menu only (F8) |
| Build | B, eleven tools; blocks anywhere but lots; ground tools refused for 350 m round the village, shown in red with the way since F2 (`build_mode.gd:417-439`) | none new |
| Give it rules, play it | Presets, runs, a finish card, a best-run ghost, three starters | not re-walked by a newcomer since the fixes (F12) |
| Say it | The command bar: a ghost, Enter keeps, one undo | First visit only (F1); needs the repo's Foreman above the exe (`engine/ui/foreman_door.gd:6`, `:31-32`) |
| Keep it | Each finished batch is flushed to `edits.jsonl`; a save on leaving build mode, 1,800 frames after the first change, and on quit (`build_mode.gd:41`, `:245-246`) | F5 |
| Share it | Ctrl+C / Ctrl+V a `TL1-` code; X and I for `.tlitem` files in the Home's `stamps/export` and `stamps/inbox` (`stamp_code.gd:70-112`) | F6, F7, F9 |
| Play a dungeon | Trophies, unlocks, a results card, then the menu | Never back to the Home; half the games record no win (F2, F3, F8) |

### 2.3 Findings

**F1. The command bar refuses to open once the day cycle has saved its settings.** (read in three files; not run)
- Two modules read and write the same file, `<home>/settings.json`, and each treats the other's keys as errors.
  - `engine/kernel/world/build/command_calls.gd:37-46` accepts only `llm_calls_per_day`; any other key sets
    `settings_error = "settings.json: unknown key '<k>'"`.
  - `engine/kernel/world/home/day_cycle.gd:112-119` accepts only `schema` and `day`; anything else blocks its saving.
  - The day cycle opens the same folder as build mode (`day_cycle.gd:201`) and writes `{"schema", "day"}` on N and H
    (`:188`, `:194`), every 3,600 frames (`:208`) and when the Home goes (`:283`).
  - The command tool builds its calls log once per world (`tools/command_tool.gd:467`), and its `refusal()` returns
    `calls.settings_error` (`:174`); `open_bar` and `_send` stop on any refusal (`:183-188`, `:229`).
- So after the first visit ends, every later visit says `settings.json: unknown key 'schema'` and the bar never opens.
  The reverse also holds: a player who writes `{"llm_calls_per_day": 5}` blocks the clock's saving for good
  (`day_cycle.gd:93`). The contract's "a per-day call cap the player sets" (`contracts/BUILD.md:171-172`) cannot be set
  in a Home whose clock has saved.
- `engine/kernel/world/build/PATCHES-M4.md:38-42` (P3) foresaw it: "If the Home's settings get a schema
  (`tl.home-settings/1`), `command_calls.gd` `open` adds the key to its allowed list and checks it." The day lane took
  the file name the next day and the follow-up was never made. Block 757 tests the cap alone and block 776 tests the clock alone, each in
  its own folder, so both are green.
- Cost: M4 is the half of the thesis ("say what it does") that Minecraft and Roblox do not have, and it stops working on
  day two. Every scripted playtest so far used a fresh scratch Home per run, which is why nobody saw it.

**F2. Five of the ten menu games can never record a win.** (read)
- `engine/kernel/world/build/trophies.gd:33` looks for a `TLRules` node under the pack; wins and best are written only
  `if rules != null` (`:39-46`). `plays` is always counted.
- `git grep -l TLRules -- engine/packs engine/seeds engine/cores` finds it in `bumper_kart_football`, `shield_wall`,
  `hockey`, `parkour`, `duel` and the three seeds. It finds none in `hokej`, `robot_soccer`, `arsenal_hockey`,
  `half_court`, `biplane_duel`, and none in `engine/cores`. Those five are rows 1, 2, 3, 4 and 7 of
  `engine/boot/dungeons.json`.
- `engine/kernel/dungeon/results_card.gd:71-72` always prints "won %d". After a won match of Hokej the card's counts
  line is "played N times", then "won 0" (the two joined by the card's dot, `:79`).
- `shield_wall` makes two `TLRules` (`engine/packs/shield_wall/scripts/main.gd:103`, `:202`); `_find_rules`
  (`trophies.gd:53-60`) takes the first in tree order. Which one that is depends on the pack's node order. Not verified.
- The player's side is assumed to be the first of `rules.sides` (`trophies.gd:41`); no pack says otherwise today
  (`trophies.gd:8-9`).
- Cost: "play unlocks building" is the loop that makes the world use what you do. For the games the owner is judging
  right now it is silent, and the one screen that reports it is wrong.

**F3. The unlock rules reward three packs, and one grant kind does nothing.** (read)
- `engine/kernel/world/build/unlocks.json` has five rules: two on any dungeon (`*`), and one each for
  `game.ice_hockey_three_against`, `seed.paddle` and `game.parkour`. The seven house games added since grant nothing of
  their own.
- `contracts/BUILD.md:155-158` lets a rule grant `stamps` by name. `unlocks.gd:17` lists the kind, but no caller asks
  `locked("stamps", ...)`: `tools/stamp_tool.gd:321-334` checks parts and materials only. A stamp grant is accepted and
  has no effect.
- Everything a rule does not name is free, and M1's shapes and materials can never be locked (`unlocks.gd:5-7`). So new
  rewards must be new content: locking something free today would take it away from existing Homes.

**F4. Every visit starts at the same spot, and that spot can bury the player.** (read; the burial was measured on 27 Nov)
- The walk file is rebuilt from `res://boot/village.json` on every start (`engine/boot/boot.gd:209-276`); the visitor is
  set up at its first `player` entry (`view.gd:304-314`). `engine/kernel/world/WORLD.md:426`: "a world file does not yet
  keep `visitor` state".
- The nearest ground the land tools accept is 352 m from that spot, 78 s on foot
  (`docs/shifts/2026-11-27-day/lanes/Q6-playtest/REPORT.txt:84-89`). A person who builds out there walks or flies back
  to it at every start.
- Blocks placed at the spot bury him: feet at y 0.47 inside a 4 x 4 x 4 lump, stopped at its inner faces
  (`REPORT.txt:138-140`; still listed as not done in `docs/shifts/2026-11-27-day/VERDICT.md:58-59`). Cause, by reading:
  he is put on the ground before any block body exists. Bodies follow in `step`, four sections a frame
  (`home_build.gd:36`, `:185-189`), in sorted id order, not nearest first (`block_mesh.gd:48-61`).
- The same order means a floor far down the list is not solid for its first frames. Not measured.

**F5. A damaged save has no good ending.** (read; no case covers any of it)
- Journal lines are written one `store_string` per op and flushed only when the batch ends (`edit_log.gd:195-198`,
  `:106-113`). A process killed inside a long batch can leave a prefix of it on disk. Nothing marks a batch's end, so
  the next load replays the prefix as if it were whole (`build_file.gd:141-153`).
- A torn last line costs the next edit too: the journal is reopened with `seek_end()` and no check that it ends in a
  newline (`home_build.gd:395-401`), so the next record is glued to the fragment and both are dropped as "not JSON" on
  the load after.
- Lines that do not replay are counted and printed, nothing else (`build_file.gd:152`, `build_mode.gd:149-150`). The
  next save compacts and they are gone.
- A `build.json` that does not read sets `blocked` (`build_mode.gd:147`). The player then builds in an empty Home, and
  the reason reaches the hotbar only when a save is tried (`build_mode.gd:160-162`, `hotbar.gd:155-157`).
  `build.json.prev` is written at every save (`build_file.gd:86`) and never read: no `.gd` reads it back.
- `save` renames the new `build.json` in, then truncates the journal (`build_file.gd:60-72`). A stop between the two
  leaves a new file and an old journal, replayed over it.
- `undo()` ignores whether an inverse fitted (`edit_log.gd:224`).
- The only journal case is the happy path: four lines replayed, `bad` empty (`build_case.gd:384-396`).
- Cost: low odds, high price. A Home is hours of a person's work, and the thesis rests on people keeping what they made.

**F6. A received stamp is checked as data but not as cost, and its rules are not shown.** (read; cost inferred, not measured)
- Reading is careful: length, alphabet, the zlib header, an 8 MiB inflate bound, strict keys
  (`stamp_file.gd:503-535`); archives through `engine/kernel/share/tlzip.gd`; block 788 holds eight refusals.
- `validate` has no bound on how many blocks a stamp holds (`stamp_file.gd:132-205`). Sides go to 128 cells (`:36`).
- While a stamp is held, `aim` rebuilds its whole op list every drawn frame (`tools/stamp_tool.gd:372`, through
  `ops_at` `:345-346`). When the cursor rests, `check_at` runs a dry run (`:414-420`) that copies every layer of the
  Home (`home_build.gd:266-278`; the blocks copy duplicates every section, `blocks_layer.gd:205-214`).
- A stamp from a newer build is refused with "schema must be tl.stamp/1 or tl.stamp/2" (`stamp_file.gd:139-140`), which
  does not tell the person why.
- A course's rules run in the receiver's Home (teleport, launch, messages, a trigger every N frames). Before placing,
  the tool shows only the counts (`tools/stamp_tool.gd:171-173`). One undo takes the stamp back, and the Rules tool can
  delete a zone, so a trap is recoverable. It is not visible beforehand.

**F7. A stamp carries blocks, pieces, zones and rules, never the ground.** (read)
- `stamp_file.gd:43-76` reads `blocks`, `pieces` and the course. Land, paint, water, paths and plants stay behind. A
  course built on sculpted land, or a garden with a pond, cannot travel. The `world` item kind of `docs/SHARING.md:23`
  ("which items stand where") is not built for the Home.

**F8. The Home does not hold the product's best games.** (read)
- `engine/boot/village.json` has 8 plots, all from 11 to 18 Nov. `engine/boot/dungeons.json` has 10 rows.
  `engine/boot/games.json` has 15 games, all proven in one world by the `world` gate (15/15 on 30 Nov,
  `docs/shifts/STATE.md:611`), but seven of them stand nowhere in the Home.
- Wren Valley has five greens and two portals (`engine/kernel/world/home/valley.gd:36-42`). All seven are protected as
  "game lot" (`protect.gd:163-165`). The greens are empty and a portal is a mesh
  (`engine/kernel/world/home/landmarks.gd:38`).
- A dungeon's result returns to the menu (`engine/boot/hub.gd:339-387`), never to the Home.
- `docs/TWO-WORLDS.md:64-82` proposes portals and results back to the Home; it is marked [proposal] and waits for the
  owner. Line 19 records the owner's own "Later, also a portal you build in the Home".

**F9. Sharing shipped past a standing owner ruling.** (read)
- `docs/SHARING.md:165-166`, the owner on 11 Nov: "No sharing option is offered to players now ... Sharing stays a
  standard and a strategy until the owner opens it."
- On 27 Nov, with the owner away, the Director shipped share codes and `.tlitem` export and import for stamps
  (`docs/shifts/2026-11-27-day/VERDICT.md:13-14`, `:28`). They are data-tier items, which the owner's two-tier ruling
  lets install freely once sharing is open (`docs/SHARING.md:8-10`). Nobody has asked him to open it. Decision 4.

**F10. What the data model and the edit log can and cannot carry next.** (read)

| Next thing | Today | What it would take |
|---|---|---|
| A new layer or op kind | Supported: the layer seam (`edit_log.gd:43-58`, the interface in `engine/kernel/world/build/BUILD.md` "Layers"), a version per op kind (`build_file.gd:28-37`) | A contract section and a lane |
| Replay without the model | Supported: accepted ops are in the journal | nothing |
| A region as an item | Half: blocks, land, paint, water and plants are saved per chunk; pieces, paths, zones and rules are whole-Home lists | A cutter and a contract kind |
| Undo across sessions | No: the stacks live in memory (`edit_log.gd:13`) | A saved history; not asked for |
| Undo per layer or per author | No: one stack for everything (`edit_log.gd:25-26`) | Needed before a friend builds beside you (`docs/TWO-WORLDS.md:156`) |
| "Which sentence built this" after a save | No: compaction keeps no author (`build_file.gd:41-57`); calls are logged apart by id (`command_calls.gd`) | A contract key |
| Identity beyond hand or llm | No: `author` is `hand` or `llm` (`contracts/BUILD.md:58`) | A contract change; needed for guests |
| A batch that is whole or absent on disk | No marker; `batch` is the last key of a line (`edit_log.gd:181-185`) | WP-08-03 narrows it without a format change; a true marker is a contract change |
| Stamps with ground | No (F7) | `tl.stamp/3`, decision 7 |
| A door or portal as something you place | No op or piece for it | Contract; decision 1 asks for the authored first step only |
| Large Homes | Every block section is meshed and collided at load; a dry run copies every layer | Planner 07 |

**F11. The docs that route people to this area are stale.** (read)
- `docs/TWO-WORLDS.md:3-4`: "Nothing in 'The Home' is built yet". Line 93: "the exe never saves". Line 226: M5 "next".
  `CLAUDE.md:64`: "roadmap M1-M5".

**F12. Nobody has walked the journey since the fixes.** (read)
- `docs/shifts/2026-11-27-day/VERDICT.md:60-61`: "No second playtest on the merged tree". The body fix landed three days
  later. The verdict of that playtest was that a newcomer could not finish most courses. The fixes are held by scripted
  cases (795, 796, 799), not by a newcomer pass.

**F13. The schema rule cannot see the Home's side files.** (read; belongs to area 06)
- `devx/lib/arch/contracts.mjs:73` matches `tl\.([a-z][a-z0-9_]*)\/(\d+)`. A name with a hyphen never matches, so
  `tl.home-settings/1` is declared in no contract and `tl arch` does not notice.

**F14. What is good and must not be broken.**
- Blocks, zones and rules live only in the visitor's space, never in a pack's (`contracts/BUILD.md:381-382`). The
  `world` gate stays 15/15.
- Lots are refused to blocks, ground tools and zones (`protect.gd:145-165`), and a game taking the stage ends build mode
  (`build_mode.gd:334-336`). Builds and games cannot collide.
- The version law: an op names the file version it needs, an older build refuses a newer file and never writes over it
  (`build_file.gd:161-163`, `edit_log.gd:161-177`).
- Save, load, save gives the same bytes (`build_case.gd:371-380`).
- One log for the hand and the model; a ghost first, Enter keeps, one undo.
- Codes and archives are read as hostile input.
- "Where can I build" (F2 of 27 Nov) answers the worst friction of the first playtest.

## 3. Targets and how they are measured

No target is a bot figure and none claims fun. Time is physics frames at 60 Hz. Where a case prints milliseconds they
are measured and never decided on.

| # | Target | Instrument | Baseline |
|---|---|---|---|
| T1 | The command bar is available in a Home the clock has saved, and a player's cap survives the clock | new block `engine/tools/selftest.d/769-home-settings.sh`, 4 cases | none exists; by reading, `settings.both` fails on `main` with `settings.json: unknown key 'schema'` |
| T2 | No finished batch is lost, no load ends in a silent dead end | new block `771-home-durable.sh`, 7 cases | 0 of 7 exist; by reading, 6 fail on `main` (batch, torn, bad_kept, prev, midsave, undo) and `durable.newer` passes |
| T3 | A second visit starts within 0.5 m of where the first ended, standing free | new block `772-home-place.sh`, 4 cases | the lump case is red today: feet y 0.47 inside it (`Q6-playtest/REPORT.txt:138-140`) |
| T4 | The results card never states a win count the game cannot report | new block `777-home-trophies.sh`, 3 cases, with a census line naming the games | 5 of 10 dungeons report a winner (F2) |
| T5 | Holding a stamp builds its op list once per cell, and a stamp over the bound is refused at the door | new block `778-home-stamp-safe.sh`, 6 cases | by reading, one build per drawn frame (`tools/stamp_tool.gd:372`); no bound |
| T6 | Nothing held today moves | `bash engine/tools/selftest.sh home.`; `node devx/bin/tl.mjs check --tier full --only world` | `home.` 201/201 on 27 Nov (commit `fe7eb24e`), re-read on day 1; world 15/15 on 30 Nov (`docs/shifts/STATE.md:611`) |

If decision 1 is yes, a seventh: the round trip Home, door, game, Home returns the visitor within 2 m of the door
(`779-home-door.sh`).

## 4. Work packages

Common rules for every package:
- One worktree per package: `git worktree add .claude/worktrees/d08-<name> -b d08-<name> main`. Claim the files in
  `.claude/sessions.json` first. Remove a worktree only with `tl trees remove`.
- A new `.gd` needs its `.gd.uid` in the same commit (run the block once, Godot writes it). `tl arch` rule `uid-orphans`
  fails without it.
- No tracked `.gd` may pass 600 lines (`devx/arch.rules.json`, `size-ratchet`). At or near the cap today:
  `build_case.gd` 600, `command_space.gd` 600, `engine/kernel/world/draw/view.gd` 600, `engine/kernel/world/visitor.gd`
  599, `engine/boot/boot.gd` 597, `land_layer.gd` 596, `tools/stamp_tool.gd` 569, `stamp_file.gd` 539, `build_mode.gd`
  538. New code goes in new files.
- A case is a `SceneTree` script that prints `HOME <name> ok|fail <detail>` per case and `HOME DONE` last. A block is a
  copy of `engine/tools/selftest.d/788-home-stamp-courses.sh` with its names changed. Every block also runs alone and
  prints `HOME <topic> ok`.
- Red first: write the case and the block, run them on `main`, and put the red lines in the report before any fix.
- Headless, and no landscape where the case does not need one: the kernel suite already runs against the gate's
  30 minute cap (`devx/lib/gate/godot-step.mjs:12`).
- Other sessions load this machine. One Godot at a time per lane, through
  `docs/shifts/2026-11-29-night/tools/slot.sh` when several lanes run. CPU under 70 % (owner, 29 Nov:
  `docs/shifts/STATE.md:591`). Kill only what you started.
- Never edit `contracts/*`. Where a package needs contract words they are in section 7, for the Director.
- A journal line in `engine/JOURNAL.md` after each landed step.

Paths below are under `engine/kernel/world/build/` unless written in full.

### WP-08-01. One settings file for the Home (S)

- **Goal.** The command bar opens in a Home the clock has saved; a cap the player sets survives N, H and the clock.
- **Why.** F1.
- **Files.** New `engine/kernel/world/home/home_settings.gd` (static functions, no `class_name`).
  `engine/kernel/world/home/day_cycle.gd`: `open` (:85), `read_settings` (:102), `settings_error` (:112), `settings`
  (:133), `save` (:138). `command_calls.gd`: `open` (:30-52). New `engine/kernel/world/home/settings_case.gd`, new
  `engine/tools/selftest.d/769-home-settings.sh`. Docs: `COMMAND.md` "The calls log and the cap", `BUILD.md` keys table
  (the N row), `PATCHES-M4.md` P3 marked answered.
- **Approach.**
  1. Red first. Four cases, no landscape, a scratch folder under `user://`:
     - `settings.both`: make the day cycle object (`load(...).new()`, set `dir` and `on`), call `save("case")`, then
       `Calls.new(dir)`. Expect `settings_error == ""` and `cap == 30`. Also expect the file's bytes equal what `main`
       writes for a clock-only file.
     - `settings.cap`: a file with `schema`, `day` and `"llm_calls_per_day": 2`. `day.open(dir)` returns "",
       `blocked == ""`. Call `step_phase()` and `toggle_hold()`. The file still holds the cap; `Calls.new(dir).cap == 2`.
     - `settings.legacy`: the file `{"llm_calls_per_day": 5}` (the 26 Nov form). The cap is 5, the clock opens at noon
       and running, and after a clock save the file holds `schema`, `day`, `llm_calls_per_day` in that order.
     - `settings.bad`: an extra key `volume`. Both readers give the same reason, `unknown key 'volume'`, and the file's
       bytes are unchanged after a clock save.
  2. `home_settings.gd`: `SCHEMA := "tl.home-settings/1"`, `FILE := "settings.json"`,
     `KEYS := ["schema", "day", "llm_calls_per_day"]`.
     `static func read(dir) -> {"ok", "reason", "doc"}` (no file: ok, empty doc).
     `static func error_of(doc) -> String`: the one verdict both readers use.
     `static func write(dir, part: Dictionary) -> String`: reads the file, merges `part`, writes whole (temporary file,
     read back, rename), keys in `KEYS` order, one-space indent as `day_cycle.gd:148` writes today. It refuses when the
     file on disk does not read, so that file is never written over.
  3. Decisions already made: one file, one schema string; `llm_calls_per_day` is an optional whole number of 0 or more
     (absent: 30); `day` is optional on read (absent: noon, running), so a cap can be set before the first walk; a file
     with no `schema` whose only key is `llm_calls_per_day` is valid and gains the schema at the next write; every
     other unknown key is an error for both readers.
  4. `day_cycle.gd`: `settings_error` calls `error_of`; `read_settings` takes `doc.day` when present; `save` calls
     `write(dir, {"day": ...})`. `command_calls.gd` `open`: `read(d)`; on failure
     `settings_error = "settings.json: " + reason`; else the cap from the doc.
- **Do not.** Rename or split the file. Tolerate unknown keys. Change the default cap, `llm_calls.jsonl` or `tl ledger`.
  Edit `contracts/BUILD.md` (the words are in decision 3).
- **Acceptance.** `bash engine/tools/selftest.d/769-home-settings.sh` prints `PASS home.settings.both`,
  `PASS home.settings.cap`, `PASS home.settings.legacy`, `PASS home.settings.bad`, `HOME settings ok`.
  `bash engine/tools/selftest.sh home.daynight` and `bash engine/tools/selftest.sh home.command` end with `0 failed`.
  If `home.daynight.settings` holds a refusal this package makes valid, change that one expectation and say so in the
  commit. `node devx/bin/tl.mjs check --tier fast` exits 0.
- **Red first.** On `main`: `HOME settings.both fail ... unknown key 'schema'` and
  `HOME settings.cap fail ... unknown key 'llm_calls_per_day'`.
- **Size** S. **Depends on** nothing.
- **Risk and rollback.** A build of 27 to 30 Nov that meets a file with a cap stops saving its clock (it never writes
  over it). Revert the commit to roll back.
- **Context.** kernel (`engine/tools/selftest.sh` stays green; API additions update `engine/kernel/API.md`;
  `engine/JOURNAL.md` is the engine's history) and engine-tools (usage headers agree with verbs.json;
  `tl check --tier full`).

### WP-08-02. The results card tells the truth (S)

- **Goal.** No game's card states a win count the game cannot report, and the handoff names which games can.
- **Why.** F2.
- **Files.** `trophies.gd` (`record` :29-50, new `judges`). `engine/kernel/dungeon/results_card.gd` (`of_play` :39-52,
  `text_of` :70-80). `engine/kernel/dungeon/dungeon.gd` (:322-326). New `trophies_case.gd`, new
  `engine/tools/selftest.d/777-home-trophies.sh` (it sets `TL_HOME_BUILD_DIR` to a scratch folder: `trophies.gd:20-24`
  writes nothing headless without it).
- **Approach.**
  1. Red first. Three cases, no landscape, no dungeon load:
     - `trophies.judged`: a holder node with a `TLRules` child whose first side has won. `record` writes wins 1; the
       card data has no `judged` key; the counts line holds "won 1".
     - `trophies.unjudged`: a holder with no `TLRules`. The file entry is `{"plays": 1, "wins": 0}` as today; the card
       data holds `"judged": false`; the counts line is "played 1 time"; the head is "Results".
     - `trophies.census`: for each row of `res://boot/dungeons.json`, whether any script of that pack holds
       `TLRules.create(`. It prints `HOME trophies.census ok <n> of <m> report a winner: <names>; none: <names>`. It
       fails only when a row's folder is missing or m is 0.
  2. `Trophies.judges(holder) -> bool` is `_find_rules(holder) != null`. `dungeon.gd` asks it before `record` and
     passes it on. `Results.of_play(..., judged := true)` adds `"judged": false` only when false (an absent value is an
     omitted key). `text_of` appends "won N" only when judged.
- **Do not.** Add a key to `trophies.json` (`tl.trophies/1` is contract). Guess a winner from scores or a HUD. Edit any
  pack. Change which `TLRules` is picked when a pack has two (note it in the report; decision 2 settles it).
- **Acceptance.** `bash engine/tools/selftest.d/777-home-trophies.sh` prints three PASS lines and `HOME trophies ok`.
  `bash engine/tools/selftest.sh home.results-card` and `bash engine/tools/selftest.sh home.unlocks` end with `0 failed`.
- **Red first.** `trophies.unjudged` fails on `main`: the counts line holds "won 0".
- **Size** S. **Depends on** nothing.
- **Risk and rollback.** Low. Revert.
- **Context.** kernel, engine-tools (rules as in WP-08-01).

### WP-08-03. A Home that survives a bad day (L)

- **Goal.** A batch reaches the disk whole or not at all. A torn tail costs nothing after it. A save that cannot be
  read falls back to the one before it plus the edits since. Whatever the game could not read is kept, and the player is
  told on arrival.
- **Why.** F5.
- **Files.** `edit_log.gd` (`_write` :195, `end_batch` :106, `undo` :208-228, `redo` :232-250). `build_file.gd` (`save`
  :60-72, `_write_whole` :75-90, `mark_v` :96-112, `load_into` :124-153). `home_build.gd` (`save` :358, `load` :377,
  `_open_journal` :395, `_close_journal` :419). `build_mode.gd` (`open` :144-153). `hotbar.gd` (`state_of`, the save
  field :155-161). New `durable_case.gd`, new `engine/tools/selftest.d/771-home-durable.sh`. Docs: `BUILD.md` "How it
  works" (Files) and "Loading and saving".
- **Approach.**
  1. Red first. Seven cases on `HomeBuild.new(null, null, {"seed": 7})`, no landscape, scratch folders:
     - `durable.batch`: open a batch, place 3,000 blocks, copy the folder before `end_batch`, load the copy: no op of
       the open batch is applied. After `end_batch` the journal holds 3,000 more lines and ends in a newline. If `main`
       happens to pass (the engine held the whole batch in its buffer), grow the batch until the copy holds a prefix;
       if no size shows it, say so and keep the case as a guard.
     - `durable.torn`: a journal of three whole lines and the fragment `{"v":1,"op":"pla` with no newline. The load
       applies three ops and reports `torn`. Place one more block, load in a fresh builder: four ops, `bad` empty.
     - `durable.bad_kept`: a line that does not fit between good lines. The load reports it. After the next save the
       journal's original bytes exist as `edits.jsonl.bad-<rev>`.
     - `durable.prev`: save twice, journal one batch, then cut `build.json` short. The load is ok, `recovered` is set,
       the store equals the store before the cut, the cut file exists as `build.json.bad-<rev>`, and a save writes a
       file that reads. Second form: no `.prev` (the first save was the cut one): recovered from an empty Home plus the
       old journal plus the journal.
     - `durable.newer`: a `build.json` of `"v": 9` is refused, not recovered, and nothing is written. Green on `main`;
       it must stay green.
     - `durable.midsave`: the two stops of the new save by hand. (a) `build.json.tmp` present, no `edits.jsonl`,
       `edits.jsonl.old` present: the load renames the old journal back, removes the temporary file, and the state is
       the old save plus its journal. (b) No temporary file, no `edits.jsonl`, the old journal present: the state is
       `build.json` alone and an empty journal is made.
     - `durable.undo`: change the store behind the log so one inverse cannot fit. `undo()` returns 0, `last_error` is
       set, the store is as before the call, the batch is still on the history, and no line was journaled.
  2. Whole batches. `edit_log.gd`: `_write` appends the line to a buffer (`PackedStringArray`). New `flush_pending()`
     writes the buffer as one `store_string` ending in a newline, flushes, clears. Call it where the bare flushes are
     now (`:113`, `:227`, `:249`) and from `home_build._close_journal`. The version mark is unchanged: `_ready_for`
     still runs before each op is applied (`:148`), so the file's version is raised before any such line is buffered.
  3. Undo that cannot half apply. In `undo()`, when an inverse does not fit: set `last_error`, apply the originals of
     the inverses already applied (in order) so the store is back, drop this call's buffered lines, leave the batch on
     the history, return 0.
  4. The save, in `build_file.save`: write the temporary file and read it back; copy `build.json` to `.prev`; rename
     `edits.jsonl` to `edits.jsonl.old` (remove an older one first); rename the temporary file to `build.json`; create
     an empty `edits.jsonl`. If the build rename fails, rename the old journal back and return the reason. The old
     journal and `.prev` are now a pair: the save before the last one, and the edits that led from it to the last one.
  5. `mark_v` must not break the pair: it rewrites `build.json` with a new version number and the same content, so it
     passes a flag to `_write_whole` that skips the `.prev` copy.
  6. The load, in `build_file.load_into`, in this order:
     - repair a stopped save (the two states of `durable.midsave`);
     - read `build.json`. If it fails for a reason other than "newer than this exe" (`:163`) or "seed" (`:174`): read
       `.prev` (none: an empty Home), replay `edits.jsonl.old` if it exists, then `edits.jsonl`, and set
       `out.recovered`. If `.prev` exists and does not read either: refused, as today;
     - the journal: when the file does not end in a newline, its last piece is a torn fragment. It is not counted as
       bad, `out.torn` is set, and before the journal is opened for appending it is rewritten without the fragment (the
       original kept as `edits.jsonl.torn-<rev>`). The whole lines before it are kept: `batch` is the last key of a
       line, so the fragment cannot say which batch it belonged to, and a whole line is never thrown away on a guess.
  7. `home_build.load` passes `recovered` and `torn` on. After a recovery it moves the unreadable file to
     `build.json.bad-<rev>` and marks the Home dirty, so a good file is written within 1,800 frames. When `bad` is not
     empty it keeps the journal's bytes for `edits.jsonl.bad-<rev>` at the next save.
  8. The player is told. `build_mode.open` builds one sentence (`notice`) for recovered, torn or bad lines; it is in the
     `home_build_load` line, in the hotbar's save field until the next save, and said once in play through
     `play.facade.say(notice, 600)`. A Home that could not be recovered sets `save_error = blocked` in `open`, so the
     hotbar says it at once, and it is said in play too.
- **Do not.** Add a key or a marker line to `tl.edit/1`. Change `build.json`'s bytes. Replay a journal over `.prev`
  unless it is the paired old journal. Delete a file the game could not read (move it aside). Loop on flushes or read
  the wall clock. Grow `build_case.gd`. Take `build_mode.gd` past 600 lines (if the notice needs more than about 40
  lines, put it in a new `home_notice.gd`).
- **Acceptance.** `bash engine/tools/selftest.d/771-home-durable.sh` prints seven PASS lines and `HOME durable ok`.
  `bash engine/tools/selftest.sh home.build` (it still prints `PASS home.build.files`, the byte-for-byte case) and
  `bash engine/tools/selftest.sh home.seam` end with `0 failed`. Then the whole filter:
  `bash engine/tools/selftest.sh home.` ends with `0 failed`.
- **Red first.** Expected on `main`: `durable.batch` (a prefix replayed), `durable.torn` (the fourth op lost),
  `durable.bad_kept` (no kept file), `durable.prev` (`ok` false, 0 blocks), `durable.midsave` form (a) (the old journal
  is ignored, so its edits are missing), `durable.undo` (returns the op count). `durable.newer` passes on `main`.
- **Size** L. **Depends on** nothing. No other package this week edits `edit_log.gd`, `build_file.gd` or
  `home_build.gd`.
- **Risk and rollback.** This is the most valuable code path in the area. Land it alone, run the whole `home.` filter,
  and load one copy of a real Home with it (copy `%APPDATA%\ThirdLife\home` to a scratch folder and point
  `TL_HOME_BUILD_DIR` at the copy; never open the original). Rollback: revert. The files the new save leaves
  (`edits.jsonl.old`, `*.bad-*`, `*.torn-*`) are ignored by the old code. An older build that meets a stopped save
  (state (a) above) loses that journal; that needs a crash inside one save and a downgrade.
- **Context.** kernel, engine-tools.

### WP-08-04. Arrive where you left, on your feet (M)

- **Goal.** A person's visit starts where the last one ended, facing the same way, never inside a block.
- **Why.** F4.
- **Files.** New `engine/kernel/world/home/home_place.gd` (a Node, no `class_name`), mounted in
  `engine/kernel/world/home/hook.gd` `grow` right after the day cycle (:97). New `engine/boot/arrive.gd` (static); in
  `engine/boot/boot.gd` `_make_walk`, lines 257-259 (the `TL_EXE_START` block) become one call to it, so `boot.gd` does
  not grow. `block_mesh.gd`: new `step_near` after `step` (:48-61). New `engine/kernel/world/home/place_case.gd`, new
  `engine/tools/selftest.d/772-home-place.sh`. Docs: `BUILD.md` "Loading and saving", one line in `docs/EXE.md`.
- **The file** (kernel level; its contract line is decision 3): `<home>/place.json`:
  `{"schema":"tl.home-place/1","at":[x_cm,y_cm,z_cm],"yaw_cdeg":<0..35999>}`. Integers. Unknown keys are errors. It is
  not precious: a file that does not read is moved to `place.json.bad` once, and the road start is used.
- **Approach.**
  1. Red first. Four cases in the landscape of `res://boot/village.json` with a real visitor body (the setup of
     `play_fixture.gd`), opened with `bm.open(dir)`:
     - `place.keeps`: move him 40 m, free the Home, build it again on the same folder. He stands within 0.5 m of where
       he was and faces within 5 degrees.
     - `place.floor`: a 5 x 5 plank floor three cells up with a roof three cells over it; he stands on the floor. Second
       visit: his feet are on the floor (within 0.1 m), not on the ground under it and not on the roof.
     - `place.lump`: the playtest's lump, a 4 x 4 x 4 stone cube at cells (-62..-59, 0..3, 0..3), and no place file. His
       capsule overlaps no block, and 60 frames of W move him more than 1 m.
     - `place.replay`: `Arrive.apply` leaves the walk untouched when the start is not a person's; with `TL_EXE_START`
       set, the environment wins as today.
  2. `arrive.gd`: `static func apply(walk, person: bool, home_dir) -> String`. First the `TL_EXE_START` behaviour, moved
     verbatim. Else, when `person` and the file reads and the point lies inside the valley's limit (3,264 m,
     `engine/kernel/world/home/valley.gd:3`): set `walk["player"]` in the same three-entry shape, the third entry one
     metre ahead along the yaw (forward is `(-sin yaw, -cos yaw)`, `engine/kernel/runner/visit.gd:194`). `person` is
     `menu_mode and not opts.has("input") and not opts.has("record")`: a recorded or replayed visit starts where the
     walk file says, so a record replays the same. The folder is `TL_HOME_BUILD_DIR` when absolute, else `user://home`
     (as `build_mode.gd:232-233`).
  3. `home_place.gd`, physics priority 150002 (after the day cycle's 150001). It finds build mode through the
     landscape's meta `tl_build_mode`. Once build mode has a folder and it has not arrived yet, it calls `arrive()`.
     Each frame, while a person walks, no game is on stage and his `mode` is `"ground"`, it keeps his feet and yaw.
     Quitting in flight returns you to where you took off. It writes the file (whole: temporary file, read back,
     rename) on `tree_exiting`, on the window's close request, and every 3,600 frames after a move of more than 1 m.
  4. `arrive()`: build what is under him first: `build.flush()` when `build.stats().pending` is at most 256 sections,
     else `mesh.step_near(cell, 1)` (the first build of 144 sections took 281 ms, `BUILD.md:201`). Then find a free
     slot in the store, not the space: over the columns his capsule overlaps (x and z within 0.35 m), the cells from
     his feet to 1.75 m above must hold no block (`build.code_at`). If one does, raise him to the top of the highest
     block there and test again, up to cell y 111. Then `visitor.put(at, yaw, saved)` (`from_sky` false for a saved
     place, true for the road start: `engine/kernel/world/visitor.gd:206`) and set the world's `player_pos` as
     `visit.gd:366-367` does. Print one `tl.view/1` line of kind `home_arrive` (from, feet, lifted metres).
  5. `block_mesh.step_near(cell, ring)`: the dirty sections within `ring` of `store.section_of(cell)` are rebuilt now
     and their chunks' bodies refreshed (the two loops of `step`); returns how many.
- **Do not.** Put the place in `build.json`, `settings.json` or a world file. Move him while a game is on stage. Edit
  `visitor.gd` or `view.gd` (both at the cap). Touch the packs' walker (`engine/kernel/world/terrain/world_body.gd`).
  Flush a large Home whole.
- **Acceptance.** `bash engine/tools/selftest.d/772-home-place.sh` prints four PASS lines and `HOME place ok`.
  `bash engine/tools/selftest.sh home.mode` and `bash engine/tools/selftest.sh walk.` end with `0 failed`. At
  integration: `node devx/bin/tl.mjs check --tier full --only world` passes 15 of 15 (the boot context's rule).
- **Red first.** `place.lump` on `main`: his capsule overlaps the lump. `place.keeps` on `main`: he is at the road start.
- **Size** M. **Depends on** nothing.
- **Risk and rollback.** A place saved on a lot that a game later fills: he arrives standing in the venue. Accepted.
  Rollback: delete `place.json`, or revert.
- **Context.** kernel, boot (`tl check --tier full --only world`; the exe exports, `docs/EXE.md`), engine-tools, docs.

### WP-08-05. Stamps you can trust (M)

- **Goal.** Holding a stamp costs one op list per cell. A stamp over the bound is refused at the door. A stamp from a
  newer build says so. A course's rules are readable before it is placed.
- **Why.** F6.
- **Files.** `tools/stamp_tool.gd` (`ops_at` :345, `aim` :353-385, `check_at` :414). `stamp_file.gd` (`validate`
  :132-205, the constants :33-38, `import_item` :440). A new `stamp_card.gd` (model it on `rules_tool_card.gd`). New
  `stamp_safe_case.gd`, new `engine/tools/selftest.d/778-home-stamp-safe.sh`.
- **Approach.**
  1. Red first. Six cases, no landscape where possible:
     - `stamp-safe.once`: a 300-block stamp current; 60 `aim` calls on one cell give `ops_builds == 1`; one cell on, 2.
     - `stamp-safe.cap`: a stamp one over the bound is refused by `validate`, `from_code`, `import_item` and
       `from_region`, each with "a stamp holds at most 32768 blocks, pieces, zones and rules (this one: 32769)".
     - `stamp-safe.newer`: `"schema":"tl.stamp/3"` gives "this stamp was made by a newer Third Life (tl.stamp/3; this
       build reads tl.stamp/1 and tl.stamp/2)". A `.tlitem` whose card `engine.kernelApi` is above this build's gives
       the same sentence.
     - `stamp-safe.read`: a course of 3 rules: the card's lines are the three `describe` sentences
       (`rules_check.gd`); of 12 rules: 8 lines and "+4 more".
     - `stamp-safe.hostile`: only what block 788 does not hold: a stream that inflates past 8 MiB; an array nested
       10,000 deep; a piece of an unknown part; a size of 128 x 128 x 128 with one block (accepted: size is not cost).
     - `stamp-safe.figures`: prints the code length of a solid 32 x 32 x 32 stamp and of a seeded mixed one, and the
       milliseconds of one `check_at` in Homes of 1,000 and 50,000 blocks. Always ok; the figures go to the handoff
       and to planner 07.
  2. The cache. `ops_at(cell)` returns the kept list when the key (slug, turn, cell: the `k` of `:377`) is unchanged,
     and counts `ops_builds` when it rebuilds. `aim` takes the piece footprints from the same cache.
  3. `StampFile.OPS_MAX := 32768`, the per-chunk cap (`blocks.gd:12`). A house bound: the largest starter places 243
     ops (`Q6-playtest/REPORT.txt:161`) and the largest model answer on record is a 418-block tower (commit
     `a24a83c6`). `validate` already counts blocks, pieces and zones (`n`); add the rules and compare.
  4. The newer-build sentence in `validate` (a `tl.stamp/<n>` above 2) and in `import_item` (the card).
  5. The card: while the current stamp has rules, a side card titled "What this course does" lists them. For every
     stamp with rules, your own or received.
- **Do not.** Change `tl.stamp/1`, `/2` or the code format. Move where stamps are saved (a folder for received stamps
  is left out this week). Weaken a refusal of 788. `tools/stamp_tool.gd` is at 569 lines: if this would take it past
  600, first move `_redden`, `_draw_stamp`, `_show_box`, `_box_mesh`, `_nodes` and `_hide` (:388-484) into a new
  `stamp_ghosts.gd`, in a commit of its own.
- **Acceptance.** `bash engine/tools/selftest.d/778-home-stamp-safe.sh` prints six PASS lines and `HOME stamp-safe ok`.
  `bash engine/tools/selftest.sh home.stamp` (756, 788, 789) ends with `0 failed`.
- **Red first.** `stamp-safe.once` (60 builds), `stamp-safe.cap` (accepted), `stamp-safe.newer` ("schema must be").
- **Size** M. **Depends on** nothing; serial before WP-08-09 (same files).
- **Risk and rollback.** A legitimate stamp over the bound is refused; the sentence says by how much. Revert.
- **Context.** kernel, engine-tools.

### WP-08-06. A door from the Home to the house games, and back (L, needs decision 1)

- **Goal.** A person walks to a door in the village, presses E, picks a house game, plays it, reads its card, and
  stands at the door again.
- **Why.** F8, and the thesis: the world should use what you do, and play should feed building.
- **Files.** New `engine/kernel/world/home/doors.gd`, mounted in `hook.gd` `grow` after WP-08-04's line. New
  `engine/boot/door_flow.gd`. `engine/boot/hub.gd`: `on_menu_world_ended` (:182), `_on_dungeon_left` (:339),
  `_on_results_closed` (:385); about 20 lines (488 of 600 today). `engine/boot/menu.gd`: a public
  `show_list(back_to_world: bool)` over `_show_list` (:277) and the Esc branch of `_unhandled_input` (:287); about 10
  lines; this is planner 10's file. `rules_play.gd`: two lines in `tick` so a door's prompt shows when no use zone has
  one. New `engine/kernel/world/home/door_case.gd`, new `engine/tools/selftest.d/779-home-door.sh`.
- **Decisions already made.**
  - Doors are a list. Version 1 has three: one new door in the village, and the valley's two portals (`valley.gd:41-42`),
    which finally do something.
  - The village door is the kit part `entrance` (`engine/kits/tl_kit.gd:88`), built with `TLKit.build`, on the north
    verge of the road in front of the start, facing the road. The builder finds the spot once with a headless probe: a
    box query of the visitor's space that returns ground tags only, starting at x -46, z 10 and scanning east in 2 m
    steps to x -30, staying 9 m clear of x -20 (the kit court's spur). The spot is then a constant, and the case holds
    it. Its box goes into the visitor's space under the tag `home solid` (as `hook.gd:76`), so blocks cannot be built
    into it.
  - The prompt: within 4 m of a door's front, in play (not building, no game on stage, not flying), the play HUD's key
    prompt says "E  the house games". A use zone's prompt wins over it.
  - E there: `play.claim_enter()` (`rules_play.gd:284`) takes the enter request back, the place is saved (WP-08-04's
    node), the view gets the meta `tl_after = {"go": "dungeons"}`, and the walk ends as Esc ends it
    (`world.set("walk_ticks", tick)`, `visit.gd:181`).
  - The hub reads the meta before `close_world()`. With it: `show_menu()`, `menu.show_list(true)` (Esc on that list
    returns to the World), and a flag. `_menu_dungeon` is unchanged but for `back` = "Back to the Home". After the
    results card, with the flag, `_menu_world()` runs instead of `show_menu()`. The world opens at the door, by
    WP-08-04.
  - Nothing crosses. The world is freed while the dungeon runs, as today (`hub.gd:195-210`).
- **Cases.** `door.stands`: within 30 m of the walk's first `player` point; outside every plot rect and circle
  (`protect.refusal` of its cells is "" before it is added and names an authored structure after); a walk from the
  start reaches its front. `door.claims`: E at the door ends the walk with the meta; E inside a plot or a use zone does
  what it did. `door.flow`: with a stub view carrying the meta, the hub shows the list; after `_on_dungeon_left` it
  opens the world; Esc on the list opens the world. `door.portals`: the two valley portals are doors.
- **Do not.** Add an op, a rule effect, a `tl.build` key or a placeable portal (that is the contract's later step).
  Keep the world alive beside a dungeon. Change what the menu's own World and Dungeons entries do. Edit `boot.gd`.
- **Acceptance.** `bash engine/tools/selftest.d/779-home-door.sh` prints four PASS lines and `HOME door ok`.
  `bash engine/tools/selftest.sh dungeon.` and `bash engine/tools/selftest.sh menu.` end with `0 failed`. At
  integration: world 15 of 15, the export check, and one scripted window run (`TL_EXE_KEYS`: to the door, E, Enter,
  Esc, Leave) kept as a clip in `docs/plans/week-2026-12-01/08-evidence/`, with the frames from the card closing to
  the first world frame written beside it.
- **Size** L. **Depends on** WP-08-04 and decision 1.
- **Risk and rollback.** The world is rebuilt after every dungeon; how long that takes was not measured for this plan.
  If it reads as a hang, the door stays in and planner 07 gets the figure. Rollback: remove the mount line in `hook.gd`.
- **Context.** kernel, boot, engine-tools.

### WP-08-07. Q7: a newcomer walks the whole journey (M, read-only lane, twice)

- **Goal.** Know what a person meets now, in the order they meet it, before and after the week.
- **Why.** F12. Fun is never claimed from a bot or a case; this is the area's only person-shaped instrument.
- **Method.** That of `docs/shifts/2026-11-27-day/lanes/Q6-playtest/REPORT.txt`: the editor binary in a window at
  `--position 0,1440`, scratch Homes through `TL_HOME_BUILD_DIR`, input through `TL_EXE_KEYS`, `TL_BUILD_DEVICES` and
  `TL_COMMAND_DEVICES`. No code edit and no git that writes.
- **Storyboard.** Q6's sixteen steps, then five new ones: a second visit to the same Home (where he arrives; Enter for
  the command bar); a kill in the middle of a drag and a reopen; a dungeon and its card; a code pasted into a fresh
  Home, placed and run; a doorway two blocks high and a one-block hop at a walk.
- **Run 1** on day 1 on `main` as it is: the before. It must show F1 in a window. **Run 2** on day 6 on the
  integration branch: the after.
- **The model.** With decision 5: one real call, Q6's sentence again, so the figures compare (76.5 s, 41,137 tokens
  in, 8,460 out on 27 Nov). Without it: the fake adapter through `TL_COMMAND_FLAGS`.
- **Output.** `docs/plans/week-2026-12-01/08-evidence/Q7-REPORT.txt` (run 1) and `Q7B-REPORT.txt` (run 2): a storyboard
  line per step (works, bug or friction), the ten worst ranked, a repro environment per bug, stills under 200 KB each.
  Raw frames are deleted after the clips are made.
- **Acceptance.** `node devx/bin/tl.mjs doctor` passes at the start; the report holds a line for each of the 21 steps
  or says why a step could not be made.
- **Size** M each run. **Depends on** nothing (run 1); the integration branch (run 2).
- **Context.** docs (docs in the same commit).

### WP-08-08. The roadmap and the docs tell the truth (S)

- **Files.** `docs/TWO-WORLDS.md`: the status lines (:3-5), the Saving bullet (:93), the milestone table (:220-226: M5
  built 27 Nov, a row for M6, a line for the body fix of 30 Nov). `CLAUDE.md:64` ("roadmap M1-M6").
  `engine/kernel/world/build/BUILD.md`: its header names every new file of this week.
- **Do not.** Touch a line marked [owner] or [proposal]. Touch `contracts/*` or `docs/generated/**`.
- **Acceptance.** `node devx/bin/tl.mjs check --tier fast` exits 0.
- **Size** S. **Context.** docs; `CLAUDE.md` is devx (`tl check --tier fast`).

### WP-08-09. Each house game unlocks something to build (M, after the cut line)

- **Goal.** Playing any of the seven newest house games grants one stamp to build with.
- **Why.** F3, and F2: `plays` is the one count every dungeon records.
- **Files.** `tools/stamp_tool.gd` (`locked_in` :321, `slots` :143), `stamp_code.gd` (`starters` :15-21). A new folder
  `engine/kernel/world/build/trophies/` with seven `tl.stamp/1` files. A new `stamp_trophies_make.gd` (on the pattern of
  `stamp_starters_make.gd`, so the files can be made again). `unlocks.json`: seven rules. New `trophy_stamps_case.gd`,
  new `engine/tools/selftest.d/783-home-trophy-stamps.sh`.
- **Approach.**
  1. Honour the contract's stamp grants: a shipped stamp whose name a rule grants is locked until the rule is met
     (`unlocks.locked("stamps", name)`); the slot says "locked" with the condition, as a locked part does.
  2. The stamps are listed after the starters on the Starters page.
  3. Seven stamps, decided here so the builder does not design: "Goal and boards" (hokej: a goal frame of posts and
     fences with a run of plank boards), "Robot pen" (robot soccer: a fenced 7 x 7 pen with a gate), "Trick rail"
     (Arsenal hockey: a slab-topped rail with a ramp at each end), "Hoop wall" (half-court: a 5 x 6 wall with a window
     as the board), "Kart ramp" (karts: ramps up to a 4 x 4 slab deck), "Shield rack" (shield wall: posts and fences
     under a roof), "Hangar arch" (biplane duel: an arch of roof blocks 9 wide and 6 high). Each at most 200 blocks,
     from materials 1 to 9 and free parts only.
  4. Seven rules, each `{"pack": "<id>", "plays": 1}` granting its stamp. The ids are in each `pack.json`
     (`game.hokej`, `game.robot_soccer`, `game.arsenal_hockey`, `game.half_court`, `game.bumper_kart_football`,
     `game.shield_wall`, `game.biplane_duel`).
  5. Cases: every file validates and uses only never-locked content; each is locked with empty trophies and free after
     a fixture `trophies.json`; placing one is one batch; the results card names it (`results_card.gd:64-65` already
     words a stamp).
  6. One sheet of seven stills for the owner and planner 02.
- **Do not.** Lock anything that is free today. Add a material or a part. Write a rule on `wins` for a game that cannot
  report one.
- **Acceptance.** `bash engine/tools/selftest.d/783-home-trophy-stamps.sh` prints its PASS lines and
  `HOME trophy-stamps ok`. `bash engine/tools/selftest.sh home.unlocks` and `home.stamp-starters` end with `0 failed`.
- **Size** M. **Depends on** WP-08-05 (the same files) and WP-08-02.
- **Risk.** Seven builds judged by eye; the sheet is the check, and a weak one is dropped, not shipped.
- **Context.** kernel, engine-tools.

### WP-08-10. Wins from games without TLRules (S, kernel side only, needs decision 2)

- Only if the Director adds the hook of decision 2 to `contracts/PACK.md`. `Trophies.record` then asks the pack's
  optional result first and `TLRules` second; `judges()` is true when either exists. One case with a fixture pack in
  `trophies_case.gd`. Until packs implement the hook (areas 01 and 06) nothing changes for a player.
- **Size** S. **Depends on** WP-08-02 and decision 2. **Context.** kernel.

### WP-08-11. Integration, the full gate, the exe, the handoff (L, day 7)

1. Merge order onto `d08-int`: 01, 02, 03, 04, 08, 05, then 06 or 09, then 10.
2. `node devx/bin/tl.mjs check --tier fast`; `bash engine/tools/selftest.sh home.`; the uncapped kernel suite
   (`bash engine/tools/selftest.sh`) on a quiet machine; `node devx/bin/tl.mjs check --tier full`.
3. A red that is not this week's is shown equal on pre-week `main` in the same hour (the A/B of the 27 Nov verdict).
4. The exe: `bash engine/tools/export.sh`, then `bash engine/tools/export.sh check` (the boot context's rule: WP-08-04
   and WP-08-06 touch `engine/boot/`).
5. The handoff, `docs/plans/week-2026-12-01/08-HANDOFF.md`: what landed with commits; T1 to T6 with their figures; every
   red with its reason; the census line of WP-08-02; the figures of WP-08-05; both Q7 reports' top ten side by side;
   "what to play in 10 minutes"; the asks for the owner.

## 5. Day-by-day schedule

In this section WP-nn is short for WP-08-nn.

| Day | Runs | In parallel | End-of-day check |
|---|---|---|---|
| 1 | WP-01, WP-02 (one builder, in that order); WP-03 red cases and steps 2-3; WP-04 red cases and `arrive.gd`; WP-07 run 1 | four worktrees: `d08-settings`, `d08-durable`, `d08-place`, `d08-q7` | 769 and 777 green and merged to `d08-int`; `tl check --tier fast` green there; the red logs of 771 and 772 kept; `home.` re-counted on `main` as the week's baseline |
| 2 | WP-03 steps 4-8; WP-04 lands; the Director reads Q7 run 1 | `d08-durable`, `d08-place` | 772 green; `bash engine/tools/selftest.sh home.` on `d08-int` |
| 3 | WP-03 lands alone, then the copy of a real Home is loaded with it; WP-08; **the cut line** | serial: nothing else merges while WP-03 lands | `tl check --tier full` on `d08-int`, then `main` |
| 4 | WP-05; WP-06 starts if decision 1 is yes (the probe, `doors.gd`, `door.stands`) | `d08-stamps`, `d08-door` | 778 green |
| 5 | WP-06 continues; or WP-09 after WP-05 has merged; WP-10 if decision 2 came | `d08-door` or `d08-trophy-stamps` | the day's block green on its branch |
| 6 | WP-06 or WP-09 lands; WP-07 run 2 on `d08-int`; fixes from it of size S only; freeze at the end of the day | `d08-q7` beside one fix lane | `bash engine/tools/selftest.sh home.` on the frozen `d08-int` |
| 7 | WP-11 | none | full gate, export check, handoff written |

Serial constraints:
- WP-03 owns `edit_log.gd`, `build_file.gd` and `home_build.gd` for the week.
- WP-04 before WP-06 (the place, and neighbouring lines in `hook.gd`).
- WP-05 before WP-09 (`tools/stamp_tool.gd`, `stamp_code.gd`). WP-02 before WP-09 and WP-10 (`trophies.gd`).
- Each package adds its row to `engine/kernel/world/build/BUILD.md` straight after the file table's last row;
  integration settles the order.

**The cut line: if only three days happen**, what ships is WP-01, WP-02, WP-03, WP-04, WP-08 and the first Q7 report.
The command bar works on day two of a Home; the card stops saying "won 0"; a person arrives where they left, on their
feet; a damaged save recovers and says so; the roadmap is true. All of it without an owner decision.

If decision 1 is no or silent by day 4: days 4 to 6 are WP-05, then WP-09, then the top S frictions of Q7.

## 6. Cross-area dependencies and collisions

| Area | Files or symbols | What this plan needs |
|---|---|---|
| 10 designer-ux | `engine/boot/menu.gd` (`_show_list`, Esc), `engine/boot/hub.gd`, `engine/kernel/dungeon/results_card.gd`, `engine/kernel/world/build/hotbar.gd` (the save field), `engine/boot/boot.gd` `KEYS_WALK` (:51) | WP-06 adds about 10 lines to `menu.gd` and 20 to `hub.gd`; WP-02 changes one line of the card's counts; WP-03 one field of the hotbar. If 10 reworks the menu or the card, 10 goes first and these rebase |
| 07 performance | `block_mesh.gd` `step` (sorted order, no rings for block sections), `home_build.gd` `preview` (copies every layer), `engine/kernel/world/home/hook.gd`, `engine/kernel/world/land/**` | WP-04 adds `step_near` only. WP-05 and WP-06 hand 07 two figures (a dry run at 1,000 and 50,000 blocks; the world's rebuild after a dungeon). Streaming blocks or a cheaper dry run are 07's, not planned here |
| 06 code-quality | `devx/lib/arch/contracts.mjs:73` (F13); the kernel suite's 30 minute step cap; refactors of `edit_log.gd` and `build_file.gd` | Selftest numbers claimed by this plan: 769, 771, 772, 777, 778, 779, 783. No refactor of the two save files this week: WP-03 owns them. If 06 fixes the schema rule first, `tl.home-settings/1` and `tl.home-place/1` go red until decision 3 is written |
| 09 foreman-pipeline | `foreman/src/world_edit*.ts`, `engine/ui/foreman_door.gd`, `tl ledger --home` | Nothing edited. If 09 changes how the cap or `settings.json` is read by `tl ledger`, it reads `home_settings.gd`'s shape |
| 01 game-design, 05 bot-ai | The five packs without `TLRules`; `shield_wall`'s two rule nodes; which side is the player's | After decision 2 the packs report a result; until then WP-02 keeps the card honest |
| 02 graphics | The kit part `entrance` in the village; the seven trophy stamps | A look at the door's still and the stamps' sheet before they ship |
| 04 feel-audio | `rules_play.gd`, `play_doors.gd`, `tools/blocks_tool.gd` (the first playtest found no sound on a coin, a door, a finish or a placed block) | WP-06 adds two lines to `rules_play.gd` `tick`. If 04 adds sound there, merge order is 04 first |
| 03 animation-rigs | none | none |

## 7. Owner decisions needed

1. **A door from the Home to the house games, and back?** It is the smallest form of `docs/TWO-WORLDS.md:78-82`
   (results back, portals), which waits for you: one authored door in the village and the valley's two portals, E opens
   the list of games, and leaving a game returns you to the door. No new op, no contract change, the world and a
   dungeon never alive together. **Recommendation: yes.** Without an answer: WP-08-06 does not start; days 4 to 6 run
   WP-08-05, WP-08-09 and the playtest's small fixes.
2. **How does a game without `TLRules` report its result?** Five menu games cannot record a win (F2).
   `engine/kernel/world/build/PATCHES-M3.md` proposed a manifest key; a manifest cannot carry a live result, so the
   proposal here is one optional hook in the entry script, in the manner of `_pack_save`: "`_pack_results() ->
   Dictionary`: `{"won": bool, "score": int}`, both optional, read once when a dungeon a person played ends; unknown
   keys are errors." The Director writes it into `contracts/PACK.md`; areas 01 and 06 implement it in the packs.
   **Recommendation: yes.** Without an answer: the card says "played N times" for those games and no win is recorded.
3. **Write the Home's side files into `contracts/BUILD.md`?** Proposed words for the Director:
   - "`user://home/settings.json`, `tl.home-settings/1`: `{"schema", "day": {"frame": 0..86399, "cycle":
     "run"|"hold"}, "llm_calls_per_day": <whole number of 0 or more>}`; `day` and `llm_calls_per_day` are optional; a
     file holding only `llm_calls_per_day` and no `schema` (builds of 26 Nov) is read, and rewritten with the schema."
   - "`user://home/place.json`, `tl.home-place/1`: `{"schema", "at": [x_cm, y_cm, z_cm], "yaw_cdeg": 0..35999}`: where
     the visitor last stood on the ground. Never in build.json."
   - "`edits.jsonl.old` is the journal of the save before the last one, the pair of `build.json.prev`; a reader may
     use the pair to recover a build.json it cannot read."
   **Recommendation: yes, at integration.** Without an answer: the code lands with these shapes written in
   `engine/kernel/world/build/BUILD.md` only, and the report says the schema rule does not see them (F13).
4. **Is sharing open?** Your ruling of 11 Nov says no sharing option is offered to players. Share codes and `.tlitem`
   files for stamps shipped on 27 Nov while you were away (F9). They are data only and are read as hostile input.
   **Recommendation: keep them**, as the first use of the data tier your two-tier ruling allows. Without an answer:
   they stay as shipped and WP-08-05 hardens them. If the answer is no, the keys Ctrl+C, Ctrl+V, X and I come out of
   the stamp tool in one small package.
5. **One real model call for the playtest?** About 41,000 tokens in and 8,500 out by the 27 Nov figure, and one more
   if "fix it" is tried. **Recommendation: yes.** Without an answer: the fake adapter.
6. **Still open from the 27 Nov verdict** (`docs/shifts/2026-11-27-day/VERDICT.md:71-78`). This plan assumes each stays
   as shipped and touches none: (2) the street lamp stays free; (3) `layers.ground_refused` stays; (4) a door sunk in
   a slope opens its foundation cell; (6) steppable pieces, "best 0" on the card, a polygonal shore. Ask 1 is done (the
   body fix landed 30 Nov), except that Tower climb still uses 0.5 m steps: say if you want the 1 m steps back. Ask 5
   was built on 27 Nov (`tools/stamp_tool.gd:22-23`).
7. **Should a stamp carry its ground?** A course on sculpted land, or a garden with water and plants, cannot travel
   (F7). It needs a `tl.stamp/3` with land, paint, plants, water and paths inside the box, and rules for laying them
   on other ground. **Recommendation: not this week; say whether it is the next step for sharing**, because it decides
   what "share what you made" means. Without an answer: nothing is built.

`docs/TWO-WORLDS.md:237-246` lists five older open questions (the Home's shape, single-player first, residents' cost,
guest building, small games in the Home). None blocks this plan. Decision 1 is compatible with either answer to the
fifth.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was run.** No Godot, no selftest, no gate. Every "red on `main`" in sections 3 and 4 is by reading. F1 is
  read in three files and is the surest. The reds of `durable.batch` and `stamp-safe.once` are the least sure: one
  depends on the engine's file buffering, the other on a counter this plan adds.
- **Not read**, so not judged: the inside of `land_layer.gd`, `pieces_layer.gd`, `water_layer.gd`, `paths_layer.gd`,
  `plants_layer.gd` and `rules_layer.gd` (in particular what each `fits` checks, which matters to the recovery replay in
  WP-08-03); `command_space.gd`; `foreman/src/world_edit.ts` beyond a search; `engine/kernel/world/tiers.gd`;
  `engine/tools/export.sh`; `engine/kernel/share/item.gd` beyond a search; `hotbar.gd` and the `play_*` files beyond the
  lines cited; most of `engine/JOURNAL.md`.
- **Renames on Windows.** WP-08-03 leans on `DirAccess.rename_absolute` replacing an existing file. `build_file.gd:87`
  already relies on it and `trophies.gd:124-126` removes the target first. `durable.midsave` and `durable.prev` settle
  which is needed on this machine.
- **A flush is not a sync.** A flushed journal survives a killed process, not a power cut. No package claims more.
- **A batch can still tear at a line boundary.** With one write per batch, a cut that lands exactly between two lines
  leaves a short batch that looks whole. Closing that needs a marker in `tl.edit/1`, which is a contract change and is
  not proposed this week.
- **The world's rebuild after a dungeon** (WP-08-06) was not measured. Its cost may make the door feel slow.
- **`shield_wall`'s two rule nodes**: which one trophies read was not verified.
- **The exe outside this checkout.** The command bar finds the Foreman by walking up from the exe
  (`engine/ui/foreman_door.gd:31-32`). A player's install was not looked at.
- **The second playtest can overturn the order of days 4 to 6.** That is its purpose. The first three days do not
  depend on it.
- **Machine.** Other sessions share this box and the kernel suite already meets its 30 minute cap under load. The new
  blocks are headless and mostly without a landscape, but the day 7 gate needs a quiet hour.
- **Not planned, and why.** Residents (the thesis's next step, a design of its own and marked [proposal]). Friends
  visiting ("not now", Director, 27 Nov: `docs/shifts/STATE.md:84-87`). Caves or a voxel world (rejected:
  `docs/FEASIBILITY.md:38`). The six house games as live village plots (the owner's open question 5; planner 07's
  cost). A folder and a page for received stamps. Undo across sessions.
