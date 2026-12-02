# Designer UX: week plan (2026-12-01)

Area 10 of 10: the exe's menus, the Create page (describe, approve, watch, change), the in-game HUD and control
hints, the pause and load cards, newcomer onboarding, and the UI code behind them. Planner's rule of evidence: every
`path:line` below was opened; stills named below were looked at; nothing was run except read-only commands (`git`,
`wc`, `node` one-liners that read JSON files, `tl ledger`). No Godot, no gate, no Foreman job.

## 1. Verdict in ten lines

1. The path from double click to a first match to a game of one's own exists end to end, and its logic is well tested
   from fixtures (`docs/shifts/STATE.md:565`: ui 219 of 219; `:579`: menu. 3, dungeon. 7, create. 29). Nothing tests
   what a person can read, reach or understand, and no person has played the six new games (`STATE.md:7`).
2. In the games there is no common place for the three things a newcomer needs: the keys, the level, start again.
   Ten dungeons use four HUD dialects. Bumper-kart football has no way at all to pick a level (PRO, fixed), yet the
   owner is to play each game "at the easy level" (`docs/shifts/STATE.md:7`; "rookie" in
   `docs/shifts/2026-11-29-night/VERDICT.md:143`).
3. The hockey family's cards (and the template every Create game on the rink core copies) print things that are not
   true: pad buttons the engine cannot read, two dead menu rows, "kept for the next time", "or click".
4. Create looks finished and is mouse only. Its waits (13 minutes to 10 hours of wall time per job, `tl ledger`) show a
   clock and nothing else; a running build cannot be stopped by any means; the first phase pause, the owner's person
   gate, is a button, not a playtest.
5. Standing owner rulings apply here and are half met: hints must come from the live bindings, never from fixed text,
   and keys must be rebindable (R-0064); nothing technical is drawn on a figure (R-0069, R-0070); a list with a whole
   preview beside it (R-0069) (`docs/research/hockey-teardown/RULINGS.md:51`, `:96-97`, `:115`).
6. The UI code is brittle in one specific way: the Create page is one class cut into six files by inheritance to pass
   the 600-line ratchet, and the file that holds the build screens is at exactly 600 lines.
7. **The one outcome this week buys:** in every shipped game Esc opens one card with the keys (read from the live
   bindings), the level and Restart; a first play starts at the easiest level; the hockey family's cards say only
   true things; Create says what it is doing while a person waits and makes the first phase pause a playtest; the
   whole path works by keyboard alone; and a census gate keeps text readable and controls reachable from now on.
8. Proof: six new selftest families (`ui.census`, `dungeon.pause_menu`, `dungeon.controls`, `rink.card_words`,
   `create.wait`, `ui.first10`) plus one scripted walk through the exported exe, looked at by eye.
9. Deliberately left out: gamepad support, key rebinding itself (the seam is laid, R-0064 stays open), UI sound
   (area 04 owns it; one row is planned for their API), a palette merge of menu and Create, a full rewrite of the
   Create page, the workbench / village board / panel of 19 Nov (not in the exe), the Home's own HUD (area 08), the
   default level stored in each pack's data (areas 01 and 05).
10. Cut line after day 3: packages 01 to 06 ship the in-game card, the true hockey cards, Create's waits and the census.

## 2. Current state (evidence)

### F0. The path today, screen by screen (read; stills looked at where named)

| # | Screen or state | Code | What a new person meets | Findings |
|---|---|---|---|---|
| 0 | Double click | `engine/project.godot:19-23`, `docs/EXE.md:339-340` | A 1920 x 1080 window, fixed; no full screen, no settings; on a smaller screen it does not fit | F11 |
| 1 | Main menu | `engine/boot/menu.gd:36-100` | World, Dungeons, Create, Quit; focus on World (`:66`, `:100`); what each does is a mouse tooltip only (`:66-70`, `:121-122`); still `docs/shifts/2026-11-27-day/lanes/Q6-playtest/q6-01-menu.jpg` | F10 |
| 2 | Dungeons list | `menu.gd:138-238` | 5 rows a page; row line 2 says "look: crisp" (`:235`); header says "each game alone: its own camera, HUD and look; the world is unloaded" (`:145`); still `docs/shifts/2026-11-24-night/lanes/E4-iterate/stills/it-11-menu-dungeons.jpg` | F10 |
| 3 | Load card | `engine/kernel/dungeon/dungeon.gd:460-488` | "Entering", the title, "look: default", a moving bar, "building its parts (2 of 5: gen/art_hook.gd)" | F10 |
| 4a | Hockey family: title, HOME, match | `engine/packs/hokej/scripts/hud/front.gd`, `panel.gd` | Two cards before play; level chips; a strong always-on keys panel; still `docs/shifts/2026-11-24-night/lanes/K5-hud/r4_03_home_rookie.jpg`, `r5_07_play_1200.jpg` | F2, F3 |
| 4b | Other games: straight into play | per pack (table in F3) | Each game its own key line, level rule and end card | F1, F3 |
| 5 | Pause | hockey family: `pausecard.gd`; others: `dungeon.gd:510-534` | Family: 5 rows, 2 dead; others: Resume, Leave, "Esc resume" and nothing else; still `K5-hud/r4_08_pause.jpg`, `docs/shifts/2026-11-21-night/lanes/L4-dungeon/second-process-back-to-create.jpg` | F1, F2 |
| 6 | Leaving | `engine/kernel/dungeon/results_card.gd` | A results card when a result was recorded; then the menu | good |
| 7 | Refused, stopped, tripped | `dungeon.gd:416-425`, `:539-565` | "cannot be opened as a dungeon: it does not pass lint (3 finding(s)); first: ..." | F10 |
| 8 | Create: idea | `engine/ui/create/create_design.gd:8-72` | One box, GO, six chips, Standard / Crazy, More; still `docs/shifts/2026-11-21-night/lanes/L3-create/stills/1-idea.jpg` | F7, F9 |
| 9 | Create: designing | `create_design.gd:185-199` | The sentence, bobbing icons, "The designer is thinking", a clock; still `stills/2-designing.jpg` | F5, F6 |
| 10 | Create: pitch | `create_design.gd:216-256` | Pitch, 3 to 7 cards, tiny choice dots, Redesign, Build it, the estimate in hours and tokens; still `stills/3-pitch.jpg` | F7, F9 |
| 11 | Create: building | `engine/ui/create/create_build.gd:12-78` | Clock, phase strip, "Soon: ...", package tiles; still `stills/4-building.jpg` | F5, F6 |
| 12 | Create: paused | `create_pause.gd:82-198`, `create_build.gd:67-72` | Question card and quality card are good; any other pause prints the log's reason | F9 |
| 13 | Create: phase ready | `create_build.gd:210-273` | "Phase 1 is ready!", the try line, Try it, Pass, Hold; still `stills/5-phase-done.jpg` | F8 |
| 14 | Try it / Play | `create_build.gd:309-323`, `engine/kernel/dungeon/dungeons.gd:157-160` | A second process and a second window; the page shows nothing while it starts (the exe needs 1.6 to 2.7 s to its first frame of the village, `docs/EXE.md:244`; a dungeon's start is not measured) | F9 |
| 15 | Create: done | `create_build.gd:328-377` | Play, Add to menu, a change box, Make it juicy; still `E4-iterate/stills/it-08-done-v3.jpg` | F7 |
| 16 | Create: failed, error | `create_fail.gd:9-51`, `create_build.gd:578-583` | Failed: Resume or Try again, in plain words (good); error: a line and no button | F9 |
| 17 | Create: My games | `create_build.gd:498-553` | One row per game, 5 a page | F13 |

### F1. In the games, the keys, the level and "start again" have no common home (read)

- The frame's own pause card holds Resume, Leave and "Esc resume" (`engine/kernel/dungeon/dungeon.gd:510-534`). No
  keys, no level, no restart. Seven of the ten dungeons of `engine/boot/dungeons.json` get this card.
- Bumper-kart football cannot be played below PRO by a person: `level` starts as "pro"
  (`engine/packs/bumper_kart_football/scripts/main.gd:33`, `data/match.json:1`), the only actions that change it are
  key-less test hooks (`main.gd:127`, `:143-145`), the screen prints "BOTS PRO" (`:498`), and R restarts only after
  the whistle (`:284-287`). The verdict's "Play: `tl play bumper_kart_football`, rookie" (`VERDICT.md:78`) has no key.
- Half-court takes 1 2 3 only in the first 120 frames or after the match
  (`engine/packs/half_court/scripts/main.gd:52-55`), names those keys on screen only after the match
  (`scripts/view.gd:385-386`) and opens at PRO (`data/tuning.json:28`). The verdict tells the owner "press 1 for
  ROOKIE" (`VERDICT.md:65`); the screen never does.
- Hokej and Arsenal hockey open HOME with PRO lit (`engine/packs/hokej/data/match.json:3`, `front.gd:17`, `:39`).
- Four of the seven newest games therefore start a newcomer above the easy level, where the 29 Nov ladders say a
  newcomer's hand does worse (`VERDICT.md:57-58`, `:98-100`; bot figures, read through the `newcomer` hand).
- Cost: the first match is the one that decides "would I play this twice". Sure: read.

### F2. The hockey family's cards say things that are not true (read; stills looked at)

Files: `engine/templates/rink_game/scripts/hud/` and its copies in `engine/packs/hokej`, `arsenal_hockey` (byte
equal to the template in all 17 HUD files) and `robot_soccer` (9 of 17 differ). Counted with `git grep` in each of
the four copies: 6 lines with pad labels, 1 line with two disabled rows, 3 lines of the "kept" sentence.

- Pad buttons: "OR A, OR A CLICK", "ENTER / A", "ESC / B" (`front.gd:104`, `:105`, `:126`, `:163`), "ESC / START",
  "ENTER / A", "R / VIEW" (`pausecard.gd:108`), "R / VIEW", "ESC / START" (`flow.gd:254`). No file under `engine/`
  reads a joypad (0 hits for `joypad`, `JOY_BUTTON`, `JOY_AXIS`, `get_joy` in `engine/**/*.gd`); the frame hands a
  paused pack only arrows, Enter, Esc and a click (`engine/kernel/dungeon/dungeon.gd:249`); `TLInput.declare` takes
  keys and mouse buttons (`engine/kernel/api/tl_input.gd:75`).
- Dead rows: `["CHANGE A RULE", false]`, `["CONTROLS", false]` (`pausecard.gd:9`, comment `:8`), and under them
  "EVERY KEY, AND TO REBIND IT: CONTROLS" (`:103`), which points at the dead row.
- "R / VIEW: RESTART" on the pause card: R is not a key the frame passes while paused (`dungeon.gd:249`).
- "UP / DOWN: MOVE" on HOME (`front.gd:163`): HOME answers only left, right, enter, esc (`:51-55`).
- "ENTER / A, OR CLICK." under PLAY NOW (`front.gd:126`): on HOME a click does nothing (`:50-55`).
- "it is kept for the next time" (`front.gd:138`, `:148-151`): nothing stores the level; it is read from
  `data/match.json` at every open (`screen.gd:55`, `:61`).
- The mouse cursor is shown on pause (`dungeon.gd:281`) and the pause card answers no click (`pausecard.gd:28-57`).
- Cost: this is the template (`engine/templates/rink_game`) that every Create game on the rink core starts from, so
  every such game inherits it. Owner ruling R-0064 asks for rebinding and for hints from the live bindings
  (`docs/research/hockey-teardown/RULINGS.md:51`); the row is dead because the rebinding screen was not ported.
- Constraint for any fix: `engine/tools/selftest.d/851-rink-template.sh` holds the template's `scripts/**` byte equal
  to hokej's, and `853-base-lines.sh` pins the template's line count (5,693) in two expected messages.

### F3. Ten dungeons, four HUD dialects (read; stills looked at)

| Dungeon | HUD made with | Where the keys are | How long | Level choice |
|---|---|---|---|---|
| hokej, Arsenal hockey, robot soccer | `TLHudLayer` painter, thirdjam's HUD (17 files, 4,015 lines in hokej's copy) | panel bottom left by possession (`scripts/hud/panel.gd:19-94`); HOME (`front.gd:160-162`) | always | HOME chips, Left / Right (`front.gd:52-53`) |
| half-court | `TLHud` labels, no plates (`scripts/view.gd:83-90`) | one context legend, bottom (`view.gd:382-393`) | always | 1 2 3 in the first 120 frames or after the match |
| bumper-kart football | `TLHud` labels (`scripts/main.gd:92-98`) | three lines (`main.gd:513-517`), over the kart in still `docs/shifts/2026-11-29-night/lanes/G-kart/stills/s1_t4s.jpg` | first 1,200 live frames, H toggles | none |
| shield wall | `TLHud` labels with plates (`scripts/show.gd:34-63`) | one plated line (`show.gd:172`) | while `hint_left > 0` | by winning (Enter: next level, `scripts/main.gd:258-263`) |
| biplane duel | `TLHudLayer` painter (`scripts/hud.gd`) | every key in one line at 12 pt (`hud.gd:68-70`) | always | 1 2 3 any time (`scripts/main.gd:206-210`) |
| parkour | Split Ticket widgets (`scripts/main.gd:389`) | `controls` readout | per layout | none |
| ice hockey 3 v 3 | `TLHud` plus its own intro and menu (`scripts/intro.gd`, `scripts/menu.gd`) | intro lesson | intro | own panel |
| paddle court | one `TLHud` label | one unplated grey line | always | none |

- The kernel HUD API has score, clock, speed, label, tag, layer, bound text and the Split Ticket instruments
  (`engine/kernel/api/tl_hud.gd:93-145`, `:221-335`). It has nothing for controls, so every game invents its own.
- Every key line above is fixed text. R-0064: "the on-screen hints come from the live bindings, never from fixed
  text" (`RULINGS.md:51`, scope ANY).
- The kart's lines sit on the player's kart. Standing rule 6: "Nothing technical is drawn on or in front of a
  figure" (`RULINGS.md:115`).
- Already good: the hockey family's panel is the best control hint in the repo (context rows, lit rows, taught rows:
  `panel.gd:81-93`); half-court's legend says what each key does now (`view.gd:383`). Keep both.

### F4. "The first 30 seconds" has an instrument in 2 of 10 dungeons (read)

- `tests/bot_first30.gd` exists in `engine/packs/arsenal_hockey` (not in the manifest; fails on seed 1:
  `VERDICT.md:106-107`) and in `engine/packs/shield_wall` (it reads `screen.keys` each second). Half-court has
  `tests/bot_playtest_newcomer.gd`, a hand that presses only keys the legend names. The other dungeons have none.
- Lane N-newcomer (27 Nov) found that in every game it checked a newcomer missed or misread the newest move "because
  of the screen", fixed each with one sentence, and proposed a reusable hint-reading hand and mouse buttons for
  `TL_EXE_KEYS` (`docs/shifts/2026-11-27-juice-day/lanes/N-newcomer/REPORT.md:6-7`, `:103-104`, `:109-110`). Those
  versions were replaced by the hand-built house games of 29 Nov; neither proposal was built
  (`engine/boot/boot.gd:350-364` still parses keys and mouse motion only).
- `docs/design/METHOD.md:217-219` asks for the check with a person and a clock. Inferred: no such run is recorded.

### F5. Create's waits are silent (read)

- Designing: the sentence, icons, "The designer is thinking", a clock (`create_design.gd:185-199`). The design room
  behind it has three steps and writes a job-level `builder_run` per call, whose `transcript` file name carries the
  role (`contracts/JOB.md:355-360`, `:411-412`; `concept`, `designer`, `design_review` in fixture
  `engine/ui/fixtures/create/c13-quality-hold/job.jsonl`, events 3 to 7), and a `design_reviewed` per review
  (`:380-383`). `engine/ui/job_v2.gd:89-91` already reads the reviews; nothing draws either.
- Building: a clock, the phase strip, "Soon: ...", package tiles (`create_build.gd:12-78`). The estimate is known
  from `brief_set` on (`engine/ui/job_model.gd:217`) and is shown only on the pitch (`create_design.gd:244-248`).
  The count of finished parts is in the job picture (`job_model.gd:362-371`, keys `done` and `total`) and is not
  drawn.
- Nothing says the person may leave. They may: a build goes on without the page and is found again in My games
  (`engine/ui/create/create.gd:21-24`; inferred from the detached start in `engine/ui/foreman_door.gd:140`).
- How long: 17 jobs of `site/` took 13 min 04 s to 607 min 18 s of wall time (`node devx/bin/tl.mjs ledger`). The one
  estimate that can be checked against its job: 45 minutes guessed, 14:45 taken (`engine/ui/selftest.gd:78`, `:83-84`).

### F6. A running build cannot be stopped (read)

- Create has no stop control. `door.discard` (`engine/ui/foreman_door.gd:249-250`) is called only from the panel and
  the game sheet of 19 Nov (`engine/ui/panel.gd:936`, `engine/ui/editor/game_sheet.gd:511`), which the exe does not mount.
- `foreman cancel` refuses while a Foreman holds the job (`foreman/src/cli.ts:802-803`; `contracts/JOB.md:226-227`).
  The inbox a running Foreman reads has two kinds, `answer` and `change` (`foreman/src/inbox.ts:15-17`).
- "New idea" walks away from a running job without a word (`create_build.gd:586-600`).
- Cost: a wrong sentence spends tokens until the job ends by itself. This needs area 09 and a contract line.

### F7. Create is mouse only; the menu before it is keyboard driven (read)

- Every Create button is built with `focus_mode = Control.FOCUS_NONE` (`engine/ui/create/create_kit.gd:172`; also
  `create_design.gd:111`, `:285`, `:411`). Keys handled: Enter inside a text box, Esc, Page Up / Page Down in My games
  (`create.gd:321-341`).
- The menu takes arrows, W S, A D, Q E, Enter, Space, Esc (`engine/boot/menu.gd:287-321`) with focusable buttons
  (`engine/kernel/dungeon/look_ui.gd:115`). A person who reached Create by keyboard finds the keyboard dead.
- Consequence for proof: the packaged build can be driven by `TL_EXE_KEYS`, which has keys and no mouse buttons, so
  Create cannot be walked in the exe today (standing rule 9: proof through the real input path in the packaged
  build, `RULINGS.md:118`).

### F8. The person gate is a button, not a playtest (read; still looked at)

- The owner made the first phase always wait for a person (23 Nov; `contracts/JOB.md:294-296`). The card shows
  "Phase n is ready!", the try line and Try it, Pass, Hold (`create_build.gd:210-273`). Pass is live at once, without
  Try it; "Pass" and "Hold" are not explained (the failed card got helper words in `create_fail.gd:38-51`).
- `docs/design/METHOD.md:363-369` wants the playtest card: the fantasy, the 30-second script, the phase's promise,
  how to answer. The brief carries `design.first_minute` and `concept.hook` (`contracts/JOB.md:361-379`; fixture
  `engine/ui/fixtures/create/c13-quality-hold/job.jsonl`). No file under `engine/ui` reads either.

### F9. Feedback gaps in Create (read)

- Play and Try it start a second process and keep no handle on it: `var pid` is a local (`create_build.gd:321`).
  While that process starts nothing changes on the page, and a second press starts a second game.
- Pauses other than a question, a quality hold or a phase print the log's reason: "Paused: budget: 3000000 tokens
  used this hour" (`create_build.gd:67-72`; reason shape in `engine/ui/selftest.gd:109-110`). The kinds are
  `question`, `budget`, `other` (`engine/ui/job_model.gd:394-398`) plus `phase` and `quality`.
- GO learns only on the press that the builders cannot start, and says it in developer words: "The builders cannot
  start: Foreman not found (no foreman/dist/cli.js in ...)" (`create_design.gd:168-173`,
  `engine/ui/foreman_door.gd:95-108`). The door knows at setup (`create.gd:41-43` prints it to the log).
- The estimate speaks in tokens: "About 8 hours and 6.5 M tokens to build (9 parts)" (`create_model.gd:548-570`).
- The error screen has a line and no action (`create_build.gd:578-583`). The toast never leaves by itself and is
  placed over the top bar (`create.gd:307-318`).
- A hold note typed at a phase pause has no draft variable; a redraw would lose it (`create_build.gd:234-251`;
  the change box and the answer box do keep drafts: `create_kit.gd:63`, `create_pause.gd:13`). Inferred, not seen.

### F10. The shell speaks developer words (read; stills looked at)

- Dungeon rows: "look: crisp" (`menu.gd:235`); the list header (`menu.gd:145`); "no dungeon is listed
  (engine/boot/dungeons.json)" (`menu.gd:182`); the first title, "Hokej: thirdjam's match, five against five"
  (`engine/boot/dungeons.json:4`), names an internal project.
- What a main menu item does is in `tooltip_text` only (`menu.gd:66-70`, `:121-122`): a keyboard user never sees it.
- The load card names script files (`dungeon.gd:172`, `:486-488`); the refuse card prints lint's first finding
  (`dungeon.gd:110-126`, `:181`).
- R-0069: lists as titles on the left with a whole, unstretched preview on the right half (`RULINGS.md:97`). The
  Dungeons list has a 170 x 96 cropped still per row (`menu.gd:259-269`) and no preview.
- Owner rulings of 26 and 28 Nov that stand and are kept: one row per game, names only, the version as metadata,
  variations inside the row with Q and E (`STATE.md:574-581`; `menu.gd:129-131`, `:225-256`).

### F11. Scale, type and window are three different stories (read; pixel sizes at 720p are computed, not measured)

- The menu and the results card scale down and never up (`menu.gd:107`,
  `engine/kernel/dungeon/results_card.gd:139`); the load, pause and refuse cards do not scale at all
  (`dungeon.gd:446-565`); Create scales both ways (`create_kit.gd:80-86`); `TLHud` labels scale both ways
  (`engine/kernel/api/tl_hud.gd:354`); `TLHudLayer` draws in units of a 1080-high screen
  (`engine/kernel/api/tl_hud_layer.gd:16`, `:21`).
- Three type families in one session: the engine default in menu and cards (`look_ui.gd:84-95` sets no font),
  Archivo in Create and `TLHud` (`engine/style/hud/stock.gd:9`), Roboto in the hockey HUD (`engine/style/hud/faces.gd:7-12`).
- Smallest text by code: build tag 16 px at 1080p (`menu.gd:92`), menu key line 22 (`:85`), list header 20
  (`:145`): at 1280 x 720 these are 10.7, 14.7 and 13.3 px. Create's own floor is 16 px on its 720p stage
  (`create.gd:9-10`) and it draws long change notes at 15 (`create_build.gd:359`). The hockey panel's head is 12 pt
  and biplane's key line 12 pt (`panel.gd:38`, `biplane_duel/scripts/hud.gd:70`): 16 units of 1080, 10.7 px at 720p.
- The window is 1920 x 1080 with no stretch mode, no full screen, no settings (`engine/project.godot:19-23`;
  `docs/EXE.md:339-340`). No file under `engine/boot`, `engine/kernel/dungeon` or `engine/ui/create` sets a window mode.

### F12. No sound and no motion on any menu (read by grep)

No `TLAudio`, `AudioStreamPlayer` or tween in `engine/boot`, `engine/ui/create`, `engine/kernel/dungeon`. Area 04's
plan gives a user gain (`TLAudio.user_db`) and names the menu row as this area's (their section 6).

### F13. UI code: where it is brittle (read)

- The Create page is one class in six files by inheritance, "to stay under the size ratchet"
  (`create_kit.gd:3-4`): `create.gd` 341, `create_fail.gd` 89, `create_pause.gd` 274, `create_build.gd` **600**,
  `create_design.gd` 513, `create_kit.gd` 285 lines; `create_model.gd` is at 589. The budget is 600
  (`devx/arch.rules.json:16`, `devx/lib/arch/hygiene.mjs:20-37`). No line can be added to the build screens before
  something moves out. `dungeon.gd` is at 574, `engine/boot/boot.gd` at 597.
- Every state change frees the whole page body and builds it again at absolute coordinates on a 1280 x 720 stage
  (`create.gd:233-267`). Overflow was fixed case by case (`create_build.gd:350-364`, items "D27 13" and "D27b 32").
- Create reads the Foreman's prose by prefix: "[foreman] measure kept: ", "[foreman] change not finished: ",
  "[foreman] balance moved by your change: ", "[foreman] part of your change was NOT made: "
  (`create_notes.gd:12`, `:35`, `:49`, `:69`), "[foreman] juice pass: " (`create_model.gd:296-297`), "[foreman]
  measured at the phase pause" (`:502`), and job reasons by `begins_with` (`create_fail.gd:76-88`). A reworded note
  makes the page silently show nothing. No test ties the two sides together.
- Three generations live in `engine/ui` (153 tracked files): the panel of 11 Nov (`panel.gd`, 1,325 lines, held by
  the ratchet), the workbench, game sheet, village board and HUD workshop of 19 Nov (`engine/ui/editor`, 5,770
  lines), and Create (3,001 lines of page code, 2,299 of cases and stage). The exe mounts only Create
  (`engine/boot/hub.gd:35`); the first two are reached only through `engine/tools/ui.sh` and share `job_model.gd`.
- `engine/ui/captures/` is an empty untracked folder; the stills of record are in `docs/shifts/*/lanes/`.

### F14. Tests: what exists and what is missing (read)

- Good: fixture job logs (`engine/ui/fixtures/create/c1` to `c14`), a dry door that records command lines
  (`foreman_door.gd:124-127`), pure model files, headless cases per topic (`engine/ui/create/create_*_case.gd`,
  blocks 630, 631, 780 to 782, 812, 860 to 866 of `engine/tools/selftest.d`), menu and dungeon cases (640, 641, 802),
  the results card case, HUD cases (550, 718, 830), word budgets (`create_checks.gd:393`).
- Missing: nothing measures text size, focus, overlap or a way back; nothing walks the path by keys.
- `engine/tools/ui.sh selftest`, the ui context's change rule (`docs/OWNERSHIP.md`), needs the gitignored
  `site/marble-run-three-marbles-20261110-2` and reports "could not run" in a worktree
  (`devx/lib/gate/steps/selftests.mjs:9-22`; `engine/ui/selftest.gd:34`). The Create blocks run from fixtures and do
  work in a worktree; three of them need `foreman/dist` built (780 to 782).

### F15. Keyboard, mouse, gamepad (read)

- Keyboard: menu, frame cards and results card are complete; Create is not (F7).
- Mouse: menu and Create are complete; the hockey family's HOME and pause card are not (F2).
- Gamepad: none in any game. Focusable menu buttons would answer Godot's built-in `ui_*` pad bindings (the project
  defines no input map: `engine/project.godot`); not verified, and every "back" tests a key code
  (`menu.gd:293`, `dungeon.gd:254`, `create.gd:329`).
- Rebinding: none. R-0064 asks for it (`RULINGS.md:51`).

### F16. Good, and not to be broken

- Create's look, its one visual language and its short word counts (`create_checks.gd:393`; lane L3's "10-year-old
  path"); the failed card's plain words and Resume beside Try again (`create_fail.gd`); change notes in a person's
  words (`create_notes.gd`); the question and quality cards (`create_pause.gd`).
- The menu's pages, one row per game and variations (owner, 26 and 28 Nov; `engine/boot/menu_case.gd`).
- The law that a dungeon hashes as its pack alone (block 640 `dungeon.hash_alone`), the watchdog card, the build tag.
- The frame's pause seam of K5 (`ctx.own_pause`, `TLHud.on_paused`, `ctx.input.menu_keys`: `engine/kernel/API.md`
  section 27) and its case `hokej.pause_frame`, which reads `d._pause`, `d.paused`, `d.frame`
  (`engine/tools/selftest.d/830-hokej-hud.sh`).
- The hockey family's panel, HOME's level meaning lines and end card.

## 3. Targets and how they are measured

No target below is a bot figure, and none claims fun. Frames are physics frames at 60 Hz.

| # | Target | Instrument | Baseline | Week's goal |
|---|---|---|---|---|
| T1 | Every control on every screen a player can reach takes keyboard focus, and each screen opens with a focus | `ui.census.focus`, `ui.census.default_focus` (built day 1, WP-10-01) | By code: every Create button (`create_kit.gd:172`); the counts are read on day 1 | 0 and 0 |
| T2 | No text under 16 px on a 1280 x 720 window (24 px at 1920 x 1080), none outside the window, none overlapping | `ui.census.small`, `.outside`, `.overlap`, at both sizes | By code: menu tag, key line and list header at 720p; Create's 15 px note; counts read on day 1 | 0, 0, 0 on menu, cards and Create |
| T3 | No silent wait: designing and building each show the step or progress, the estimate or history, that the person may leave | `create.wait.design`, `create.wait.build` on fixtures c13 (cut) and c5 | 0 of 3 elements on each screen (`create_design.gd:185-199`, `create_build.gd:12-78`) | 3 of 3 on each, within word budgets 40 and 75 |
| T4 | In every dungeon Esc shows the keys from the live bindings; where a game has levels the card offers them; a first play starts at the easiest | `dungeon.pause_menu.*`, `dungeon.controls` (7 non-rink rows), `dungeon.levels_take` (4 games), `rink.card_words` (4 copies) | 0 of 7 and 0 of 4 (no API); 10 pad strings, 2 dead rows, 3 false lines per copy (F2) | 7 of 7; 4 of 4; 0, 0, 0 in all four copies |
| T5 | The first ten minutes work by keyboard alone | `ui.first10.*` (headless guard) and `engine/tools/ui.sh first10 --exe` (packaged, keys through the engine's input) | Cannot pass: Create has no keyboard path | 4 PASS lines; the packaged walk reaches a paused game with its card and Create's idea screen with typed letters, both stills looked at (it never presses GO: that would call a model) |
| T6 | The first phase pause is a playtest | `create.playtest.gate`, `.words` | "Good, go on" is live before Try it (`create_build.gd:264-266`) | Live only after Try it or an explicit "without playing"; the first-minute line is on the card |

## 4. Work packages

Rules for every package (they are not repeated below):

- Work in a worktree (`git worktree add .claude/worktrees/<name> -b <branch> main`), claim your globs in
  `.claude/sessions.json`, stage per file. Never edit `contracts/*`, `spike/`, `kitlab/`, `docs/generated/**` by hand.
- A new `.gd` under `engine/ui`, `engine/boot` or `engine/kernel` needs its `.gd.uid` (rule `uid-orphans`): run
  `"$TL_GODOT" --headless --path engine --import` once and commit the uid file. Packs and templates have none.
- A new selftest block takes the lowest unused number from 870 to 899 at the time you add it (other areas add
  blocks too). The case names below are fixed; filters match names, not numbers
  (`engine/tools/selftest.sh:1-10`). A new case script follows `engine/ui/create/create_estimate_case.gd` and its
  block `engine/tools/selftest.d/860-create-estimate.sh`: PASS / FAIL lines, a trailer, a stopped run is a FAIL.
- No file may pass 600 lines (`tl arch`, rule `size-ratchet`). Every package ends with
  `node devx/bin/tl.mjs check --tier fast` at exit 0.
- Build the Foreman once in the worktree for blocks 780 to 782: `npm --prefix foreman ci && npm --prefix foreman run build`.
- Machine: one Godot at a time per builder, headless where the package allows; a window opens at `--position
  0,1440`; keep CPU under 70 % (owner, 29 Nov: `VERDICT.md:120-129`; the governor of that night is
  `docs/shifts/2026-11-29-night/tools/slot.sh`). Never kill a process you did not start.
- Journal each finished step: `engine/ui/JOURNAL.md` (ui), `engine/boot/JOURNAL.md` (boot), `engine/JOURNAL.md` (kernel).
- Words on screen: a person's words, no ids, no file names, no "Foreman", "pack", "lint", "tokens".

### WP-10-01 (M): `ui.census`, the screen census and its baseline

- **Goal.** One headless instrument that builds every player-reachable 2D screen at two window sizes and reports
  text size, focus, overflow and overlap, with a baseline that may only go down.
- **Why.** F7, F9, F11, F14. Targets T1, T2.
- **Files (all new).** `engine/ui/census/census.gd`, `engine/ui/census/screens.gd`,
  `engine/ui/census/census_case.gd`, `engine/ui/census/baseline.json`, `engine/tools/selftest.d/<n>-ui-census.sh`.
- **Approach.**
  1. `census.gd` (`extends RefCounted`, static, pure). `scan(root: Node) -> Dictionary` walks visible `CanvasItem`s
     the way `Model.screen_words` does (`engine/ui/create/create_model.gd:218-243`). For each `Label`, `Button`,
     `LineEdit`, `RichTextLabel` with text it records `{path, text, px, rect}`: `px` = `get_theme_font_size("font_size")`
     times the y scale of `get_global_transform()`; `rect` = `get_global_transform() * Rect2(Vector2.ZERO,
     max(size, get_minimum_size()))`. For each visible, enabled `BaseButton` whose `mouse_filter` is not IGNORE it
     records `{path, focusable}`. It records the focus owner's path.
  2. `judge(scan, view: Vector2) -> Dictionary` with five lists: `small` (px under `16.0 * view.y / 720.0 - 0.5`),
     `unfocusable`, `outside` (rect not inside the view grown by 1 px), `overlap` (two texts of different owners,
     neither an ancestor of the other, intersecting by more than a quarter of the smaller), `no_focus` (the screen
     opened without a focus owner).
  3. `screens.gd`: a table of `[id, Callable]` that returns each screen's root, already in the tree: `menu.main`,
     `menu.dungeons` (12 rows, one 80-character title, one row with three variations), `card.results` (a result
     with six unlocked names), and Create from the fixtures with a dry door exactly as
     `engine/ui/create/create_checks.gd` `_page` builds it (`create.idea`, `create.drawer`, `create.designing` c1,
     `create.pitch` c2, `create.sheet` c2 with `expand("orca")`, `create.building` c5, `create.phase_done` c6,
     `create.hold` c6 with `holding`, `create.done` c9, `create.done_notes` a temp copy of c9 with a made change and
     four `note` events that begin "[foreman] balance moved by your change: ", `create.failed` c10,
     `create.design_failed` c11, `create.quality` c13, `create.question` a temp copy of c5 with a `question` event
     and `job_state` paused with reason "question", `create.games` twelve temp copies of c9 with different titles,
     `create.error` a folder with an empty `job.jsonl`). The frame's load, pause and refuse cards join in WP-10-04.
  4. `census_case.gd` (`extends SceneTree`): for each screen build, wait two frames, scan, judge, free. It prints one
     line per rule: `PASS ui.census.small  (0 of 412 texts under the floor; 1280x720)` or `FAIL ui.census.focus: 31
     buttons cannot take focus (baseline 0): create.idea Go, ...` and a trailer `[census] n passed, m failed`.
     Arguments: `--out=<abs json>` (the full report), `--baseline=<res path or none>`. A rule passes when its count
     is at or under the baseline for that window size. The window size comes from `--resolution` (as block
     `550-hud-layout.sh` runs `--headless --resolution 1280x720`).
  5. The block runs the case at 1280x720 and 1920x1080 and gives five verdicts, each covering both sizes:
     `ui.census.small`, `ui.census.focus`, `ui.census.outside`, `ui.census.overlap`, `ui.census.default_focus`.
  6. `baseline.json`: `{"schema": "thirdlife.ui-census/1", "1280x720": {"small": n, ...}, "1920x1080": {...}}` with
     the counts of day 1. Later packages lower the numbers in the same commit that fixes the screens.
- **Not to do.** Do not fix any screen here. Do not read pixels or open a window. Do not census the panel, the
  workbench or the village board (not in the exe). Do not use a `tl.` schema name (rule `schema-versions`).
- **Acceptance.** `bash engine/tools/selftest.sh ui.census` prints five PASS lines and exits 0;
  `node devx/bin/tl.mjs check --tier fast` exits 0.
- **Red first.** The same case with `--baseline=none`: `FAIL ui.census.focus` lists Create's buttons (at least
  `create.idea Go`) and `FAIL ui.census.default_focus` lists Create screens. Paste both lines into the journal with
  the day-1 counts; they are the baselines of T1 and T2.
- **Depends on.** Nothing. **Risk.** Text metrics headless may differ by a pixel from a window: the 0.5 px tolerance
  is for that; if a rule flickers, widen it and say so. **Rollback.** Delete the folder and the block.
- **Context.** `ui` (rule: `engine/tools/ui.sh selftest`; reads job directories as `contracts/JOB.md` defines them)
  and `engine-tools` (usage headers agree with `verbs.json`; `tl check --tier full`).

### WP-10-02 (S): room under the size budget in Create

- **Goal.** `engine/ui/create/create_build.gd` at 520 lines or fewer with no change of behavior.
- **Why.** F13. Packages 06, 07, 08, 13 and 14 all add to the build screens.
- **Files.** `create_build.gd` (lines 484-576: `GAMES_PAGE`, `open_games`, `_games`, `games_turn`, `move_to_base`,
  `open_game`), new `engine/ui/create/create_games.gd`.
- **Approach.** Follow `engine/ui/create/create_juice.gd`: a `RefCounted` with static functions that take `page:
  Control` and draw through `page.call("_button", ...)`, `page.call("_label", ...)`, `page.get("_body")`. Keep
  one-line forwarders on the page for every name that code or cases call: `open_games()`, `_games()`
  (`create.gd:264`), `games_turn(by)` (`create.gd:327`), `open_game(dir)`, `move_to_base(dir, title)`. Keep node
  names (`GamesTitle`, `NoGames`, `Game<i>`, `GameName`, `GameState`, `Base<i>`, `GamesPage`, `GamesNewer`,
  `GamesOlder`). First: `git grep -n "open_games\|games_turn\|open_game\|move_to_base\|GAMES_PAGE" -- engine`.
- **Not to do.** No new feature, no renamed node, no change to `create_model.gd`.
- **Acceptance.** Run `bash engine/tools/selftest.sh create.` on main and on the branch and diff the PASS lines: the
  same names, all PASS (create.schema, create.model, create.door, create.page, create.site, create.complete and the
  `create.*` cases of blocks 780 to 782, 812, 860 to 866). `wc -l engine/ui/create/create_build.gd` is 520 or less.
- **Red first.** Does not apply (a move). **Depends on.** Nothing. **Rollback.** Revert the commit.
- **Context.** `ui`.

### WP-10-03 (M): the hockey family's cards say only true things

- **Goal.** No pad label, no dead row, no false sentence on the title, HOME, pause and end cards, in the template
  and its three copies; a click starts the match on HOME; a person's HOME opens with ROOKIE lit.
- **Why.** F2. Target T4 (`rink.card_words`).
- **Files.** `scripts/hud/front.gd`, `pausecard.gd`, `flow.gd`, `screen.gd` in `engine/templates/rink_game`,
  `engine/packs/hokej` and `engine/packs/arsenal_hockey` (identical bytes in all three), and by hand in
  `engine/packs/robot_soccer` (its copies differ; line numbers below are the template's). New
  `engine/tools/selftest.d/<n>-rink-card-words.sh` with its inline case.
- **Approach (every edit replaces a line in place: the template's line count must not change).**
  1. `front.gd:104`: "OR CLICK". `:105`: `[["ENTER", "START"], ["CLICK", "START"], ["ESC", "MENU"]]` (Esc does leave
     here: `:48-49`). `:126`: "ONE MATCH, %s.  ENTER OR CLICK." `:54`: `"enter", "click": return "play"`.
     `:163`: `[["ENTER", "PLAY"], ["LEFT / RIGHT", "LEVEL"], ["ESC", "TITLE"]]`.
  2. `front.gd:138` and `:148-151`: the sentence becomes two true lines, drawn by the same two `lay.text` calls:
     "The level is lit under PLAY NOW: left and right change it." and "New here? ROOKIE is lit for you."
  3. `screen.gd:61`: `Front.new(screen.kit, "rookie" if ctx.can_pause() and not ctx.root.has_meta(&"hokej_level")
     else level, skin)`. Only the lit chip of a person's HOME moves. The match's level is still what PLAY NOW taps
     (`screen.gd:92`); headless runs never build the front card (`screen.gd:47-48`), so no bot, hash or golden moves.
  4. `pausecard.gd:9`: `const ITEMS := [["RESUME", true], ["RESTART", true], ["QUIT TO MENU", true]]`; the `match
     focus` arms become 0 resume, 1 restart, 2 leave (`:51-56`); the two `focus = 4` become `focus = 2` (`:35`,
     `:49`). `:8`: the comment says that the rule dial and the rebinding screen are not ported and that R-0064 asks
     for rebinding. `:103`: "EVERY OTHER KEY IS ON THE PANEL AT THE BOTTOM LEFT WHILE YOU PLAY".
     `:108`: `[["ESC", "RESUME"], ["ENTER", "SELECT"], ["UP / DOWN", "MOVE"]]`.
  5. `flow.gd:254`: `[["R", "REMATCH"], ["ESC", "PAUSE, QUIT"]]`.
  6. The case (inline GDScript in the block, pattern of `830-hokej-hud.sh`): for each of the four folders load
     `front.gd`, `pausecard.gd`, `flow.gd`, `kit.gd`; paint them onto a recording stand-in layer (an object with
     `measure`, `text`, `box`, `image`, `nine` that keeps every string; `kit.gd:16` skips pictures when the layer
     has no `image_of`). Assert: no recorded string matches `/ A\b`, `/ B\b`, `START`, `VIEW`, `OR A,` or "kept for
     the next time"; every row of `PauseCard.ITEMS` is enabled; `Front.keys(["enter"])` then `Front.keys(["click"])`
     returns "play"; `Front.new(kit, "rookie", {})` lights chip 0; and the text of each copy's `screen.gd` holds
     `"rookie" if ctx.can_pause()` (the default itself needs a frame and is looked at in the packaged walk).
- **Not to do.** Do not add a controls or rebinding screen here (no lines to spare: the base is at 5,693 and
  `853-base-lines.sh` pins that number). Do not touch `rules.gd`, `panel.gd`, `hud.gd`, the core, `data/match.json`.
  Do not change what PLAY NOW taps.
- **Acceptance.** `bash engine/tools/selftest.sh rink.card_words` (4 PASS lines, one per copy);
  `bash engine/tools/selftest.sh rink.template` (PASS, "files equal hokej's"); `bash engine/tools/selftest.sh
  base.lines` (as on main); `bash engine/tools/selftest.sh hokej.` (hokej.hud_rules, hokej.hud_layer,
  hokej.pause_own, hokej.pause_frame PASS); `bash engine/tools/tl.sh lint --pack=engine/packs/robot_soccer` exit 0.
- **Red first.** `rink.card_words` on main: FAIL in all four copies (6 pad lines, 2 disabled rows, the "kept" line).
- **Depends on.** Nothing. Area 04's WP-04-08 edits the same template in three places: land one, rebase the other.
  Area 06's WP-06-10 moves the sport's words of the same files into `data/skin.json` (`front.gd:161-162`,
  `pausecard.gd:84,99,101`, `flow.gd:241`: neighbors of these lines, not the same ones) and returns robot soccer's
  copies to the base's bytes with a `tl base sync`. If theirs has landed, edit the template only and run their
  sync instead of editing four copies; if not, they rebase on this.
- **Risk.** A line added by mistake breaks `base.lines` and `rink.template`; both say so. A click anywhere on HOME
  starts the match at the lit level, since the frame passes a click without its place (`dungeon.gd:242-244`): a
  person who clicks a level chip starts at the lit level instead; say so in the handoff. **Rollback.** Revert.
- **Context.** `cores` (templates: `engine/tools/selftest.sh rink` stays green) and `packs` (every house game
  passes all verbs: `tl check --tier full --only packs`).

### WP-10-04 (L): the frame's pause card gets the keys, the level and Restart (kernel API, next minor)

- **Goal.** A pack tells the kernel its controls by action and its levels by action; in a dungeon Esc opens one card
  with Resume, Restart, Level, the controls read from the live bindings, and Leave; the pick is remembered; a first
  play starts at the easiest level.
- **Why.** F1, F3, R-0064 (hints from live bindings). Target T4.
- **Files.** `engine/kernel/api/tl_input.gd` (502 lines), `tl_hud.gd` (418), `tl_context.gd` (265);
  `engine/kernel/dungeon/dungeon.gd` (574: it must shrink); new `engine/kernel/dungeon/cards.gd`,
  `engine/kernel/dungeon/prefs.gd`, `engine/kernel/dungeon/pause_case.gd`; `engine/boot/hub.gd`
  (`open_dungeon` `:284-296`, `_on_dungeon_left` `:339-382`); `engine/kernel/runner/manifest.gd:7`;
  `engine/kernel/API.md` section 27; `engine/ui/census/screens.gd`; a new selftest block.
- **Decisions already made.**
  1. `TLInput.caps_of(action: StringName) -> PackedStringArray`: the names of what is bound now, keys first
     (`OS.get_keycode_string`), then mouse buttons as "LMB", "RMB", "MMB", "Mouse 4". Empty for a key-less action.
     It reads declarations only, like `_declares_key` (`tl_input.gd:328-332`).
  2. `TLHud.set_controls(rows: Array, opts: Dictionary = {}) -> void` and `TLHud.controls() -> Array`. A row is
     `[actions, word]`: `actions` is one action name or a list of them, `word` says what it does ("jump", "move").
     `controls()` returns `[[cap, word]]` resolved at the call: one action gives its bindings joined by " / "; a list
     gives the first binding of each joined by spaces ("W A S D"). `opts` knows no key in this version; an unknown key
     is an error. A row with an undeclared action is an error naming it. The HUD keeps `TLContext.current.input`
     at `create()` (`tl_hud.gd:50-59`). Nothing is drawn by the HUD itself yet (WP-10-11).
  3. `TLContext.offer_levels(rows: Array, current: int = 0) -> void`: rows `[[label, action]]`, easiest first;
     `action` is the pack's own declared action that sets that level (key-less is fine). A pack calls it again when
     its level changes. Kernel side: `_levels`, `_level_now`. It sits beside `own_pause` (`tl_context.gd:66-94`).
  4. Restart is the frame's own and needs nothing from a pack: the frame closes the dungeon with `close("restart")`
     and the hub opens the same folder again with the same options. No trophy is recorded for that close
     (`dungeon.gd:321-326`: guard the `Trophies.record` call with `why != "restart"`).
  5. A level pick is a restart plus one tap: the hub reopens with `{"start_tap": <action>}` and the frame calls
     `ctx.input.tap(action)` just before the first `life.tick` (`dungeon.gd:223-230`). This is the hockey family's
     own way (`screen.gd:10-11`, `:92`) and the four games already honor their level actions on frame 0
     (kart `main.gd:143-145`, biplane `main.gd:206-210`, shield wall `main.gd:261-263`, half-court `main.gd:52-55`
     because `sim.clock < 120`).
  6. `prefs.gd`: `level_of(pack_id) -> String`, `set_level(pack_id, action)`; file `user://dungeon_prefs.json`,
     `{"schema": "thirdlife.prefs/1", "levels": {"<pack id>": "<action>"}}`; `TL_DUNGEON_PREFS=<abs file>` names
     another file (as `TL_USER_DUNGEONS` does: `dungeons.gd:166-168`). A file with an unknown key is refused, said on
     the log, and replaced at the next save.
  7. First play: for a person's run only (`frames_target == 0`, the rule the trophies use: `dungeon.gd:323`), once
     the load is done and the pack has offered levels, the start tap is: the hub's `start_tap`, else the stored
     pick, else `rows[0]` when `const FIRST_PLAY_EASIEST: bool = true`. A counted run (`frames_target > 0`) gets no
     tap and reads no prefs: `dungeon.hash_alone` stays as it is.
  8. `cards.gd` (`extends RefCounted`): the loading card, the message card and the pause card move out of
     `dungeon.gd:445-575`, built with `look_ui.gd` as today. `pause(spec, on: Dictionary) -> Control` with spec
     `{title, back, controls, levels, level, restart}` and callables `resume`, `restart`, `level`, `leave`. Rows, top
     to bottom, all focusable: `Resume`; `Restart`; `Level` (a button "Level: ROOKIE", with `LevelDown` and `LevelUp`
     beside it; Left and Right on the focused row change the pick; Enter applies it and the label reads "Play at
     PRO" while the pick differs from the level in force); a `Controls` block (cap and word per row, in two
     columns when there are more than five rows, not focusable); `Leave` (the caller's label). Under them a hint row. A pack without levels has
     no Level row; a pack without controls has no Controls block.
  9. `dungeon.gd` keeps `_pause`, `paused`, `frame`, `problem`, `result`, `close`, `left`, node names `Pause`,
     `Resume`, `Leave`, `Card_<kind>` and the Esc rules of `_input` (`:239-264`). A pack that owns its pause card
     is untouched (`_pack_owns_pause`, `:268-269`). The load loop of `open()` (`:119-123`, `:171-173`),
     `LOAD_SCREEN_FRAMES` and `_hide_loading` stay in `dungeon.gd` as they are: area 07's WP-07-08 edits exactly
     those lines and rebases on this package.
  10. The result line gains `"controls": <rows>`, `"levels": <rows>`, and `"level": <label>` when levels were
      offered (`dungeon.gd:104`, `:316-337`). The schema `thirdlife.dungeon/1` is the exe's own, not a contract's.
  11. `KERNEL_API` moves to the next free minor at the time of landing (areas 03 and 04 also plan a 1.32);
      `API.md` section 27 gets the four members and the frame's rules; `node devx/bin/tl.mjs arch --index`
      regenerates the index and the API contract file.
- **Steps.** (a) Move the three cards to `cards.gd` unchanged; run `dungeon.` and `hokej.pause`. (b) Add the three
  API members with their checks. (c) Build the new pause card and wire the callables. (d) Restart and start tap in
  `dungeon.gd` and `hub.gd`: `if why == "restart": open_dungeon(_last_dir, _last_opts); return` stands before the
  `b.dungeon_only` branch of `_on_dungeon_left`. (e) Prefs and the first-play rule. (f) `pause_case.gd` and the
  block. (g) Add `card.load`, `card.pause`, `card.refuse` to `engine/ui/census/screens.gd`. (h) API.md, version, index.
- **The case** (pattern: the probe inside `engine/tools/selftest.d/830-hokej-hud.sh`, which builds a throwaway pack
  and drives `dungeon.gd` headless): a pack that declares `go` on Space, key-less `lvl_a` and `lvl_b`, calls
  `hud.set_controls([[&"go", "go"]])` and `ctx.offer_levels([["EASY", &"lvl_a"], ["HARD", &"lvl_b"]], 1)` and sets a
  meta when a level action is pressed. Cases: `dungeon.pause_menu.card` (rows Resume, Restart, Level, Controls,
  Leave in that order; the cap reads "Space"; a pack with neither call shows Resume and Leave only),
  `dungeon.pause_menu.bindings` (declare `go` again on Enter: `controls()` now says "Enter"),
  `dungeon.pause_menu.level` (Right, Enter: `left("restart")`, the result names `lvl_b`, the prefs file holds it,
  a reopen with that start tap sets the meta within 3 frames), `dungeon.pause_menu.first_play` (no prefs: the meta
  is `lvl_a` although the pack said 1), `dungeon.pause_menu.counted` (a run with `frames` set: no meta, no file).
- **Not to do.** No start card before play (`docs/design/METHOD.md:210`, `docs/GAME-QUALITY.md:156`). No drawing in
  the HUD yet. No rebinding. No change to `ctx.own_pause` packs. No key read by the kernel for a level. No fixed
  key text anywhere in the card. Do not record a trophy on restart.
- **Acceptance.** `bash engine/tools/selftest.sh dungeon.pause_menu` (5 PASS); `bash engine/tools/selftest.sh
  dungeon.` (dungeon.list, .bypass, .refused, .hash_alone, .trips, .watchdog PASS as on main);
  `bash engine/tools/selftest.sh hokej.pause` (hokej.pause_own, hokej.pause_frame PASS); `bash
  engine/tools/selftest.sh menu.` (3 PASS); `bash engine/tools/selftest.sh ui.census` (PASS with the three cards
  added); `node devx/bin/tl.mjs arch` (api-v1, api-index-fresh, size-ratchet PASS).
- **Red first.** `dungeon.pause_menu.card` written first fails on main: the card has two buttons.
- **Depends on.** WP-10-01 for step (g) only. **If it runs long:** land (a) to (d) and (f) to (h) first; (e) is a
  second landing the same week.
- **Risk.** Opening a pack twice in one process: `dungeon.trips` does it for three round trips with the 3 v 3
  hockey; a pack on the rink core is not reloaded by this card (it owns its pause). If a reload leaks or crashes for
  one game, that game's Restart row is left out and the journal says which. **Rollback.** Revert; packs that already
  call the new members would then fail to load, so revert WP-10-05 with it.
- **Context.** `kernel` (rule: `engine/tools/selftest.sh` stays green; API additions update
  `engine/kernel/API.md`; `engine/JOURNAL.md` is the engine's history) and `boot` (rule: `tl check --tier full
  --only world`; the exe exports).

### WP-10-05 (M): seven dungeons declare their controls and levels

- **Goal.** Every dungeon without its own pause card tells the kernel its controls by action; the four with levels
  offer them. Bumper-kart football gets a level choice for the first time.
- **Why.** F1, F3. Target T4 (`dungeon.controls`).
- **Files and the calls (one or two lines per pack, placed right after the pack's `TLHud.create()` and its
  `ctx.input.declare` loop).** Read each pack's declare list first and use its real action names. Area 01 lands
  first-match packages for half-court and the kart on days 2 and 3 (ROOKIE as the data default, `level_1` to
  `level_3` on the keys 1 2 3 in the kart, changes to `legend()` and `_screen()`): rebase on them and offer their
  level actions where they exist, the key-less hooks below where they do not.
  - `engine/packs/bumper_kart_football/scripts/main.gd` (551 lines): rows `[[&"forward", &"back"], "drive"]`,
    `[[&"left", &"right"], "steer"]`, `[&"boost", "boost"]`, `[&"jump", "jump; again with a direction: flip"]`,
    `[&"ball_cam", "ball camera"]`, `[&"restart", "new match, after the whistle"]`; levels `[["ROOKIE",
    &"t_level_rookie"], ["PRO", &"t_level_pro"], ["ALL-STAR", &"t_level_allstar"]]` with the index of `level`;
    `set_level` (`:171-175`) calls `offer_levels` again.
  - `engine/packs/half_court/scripts/main.gd` (77 lines; the HUD is `view.hud`, made in `view.gd:83`, so the call
    stands after the declare loop of `main.gd:25-28`): `[[&"up", &"left", &"down", &"right"], "move"]`,
    `[&"turbo", "turbo"]`, `[&"shoot", "shoot, jump; with turbo at the rim: dunk"]`, `[&"pass", "pass, call, steal;
    with turbo: shove"]`, `[&"rematch", "play again, after the match"]`; levels `level_1` to `level_3` named from
    `tune["levels"]`, index `sim.level`.
  - `engine/packs/shield_wall/scripts/show.gd` or `main.gd` (588 lines: mind the room): move, `light`, `heavy`,
    `block`, `bash`, `roll`, `lock`, `view`, `restart` with the words of `show.gd:172`; levels `level_0` to
    `level_3` named from `data/rivals.json`.
  - `engine/packs/biplane_duel/scripts/main.gd`: the actions of `:80-82` with the words of `hud.gd:68`; levels
    `level_1` to `level_3` named from `tune["levels"]`, index `level`.
  - `engine/packs/parkour/scripts/main.gd`, `engine/packs/hockey/scripts/main.gd`,
    `engine/seeds/seed_paddle/scripts/main.gd`: controls only.
  - Each touched `pack.json`: `kernelApi` to the new minor.
  - New block with case `dungeon.controls`: for each of the seven folders run
    `res://boot/boot.tscn -- --dungeon=<dir> --frames=30 --out=<file>` headless (as `640-dungeon.sh` runs
    `dg_run`) and read the result: `controls` at least 1 for all seven, at least 5 for the four team and duel games;
    `levels` 3, 3, 4, 3 for kart, half-court, shield wall, biplane and 0 for the other three.
  - In the same block, case `dungeon.levels_take`: for each of the four games with levels, drive
    `engine/kernel/dungeon/dungeon.gd` headless as the probe in `830-hokej-hud.sh` does (`d.open(dir, {"seed": 1,
    "watch": false, "start_tap": <the hardest level's action>})`), run 5 frames and read `d.ctx.pack_state()`:
    its `level` is the hardest (all four report `level` in `_pack_state`: kart `main.gd:526`, half-court
    `main.gd:73`, shield wall `main.gd:574`, biplane `main.gd:480`). This proves that each real game honors the tap
    on its first frame, which the throwaway pack of WP-10-04 cannot.
- **Not to do.** No new action, no changed key, no change to a sim, a bot, a camera or a data file (the state hash
  takes every action name: `engine/kernel/api/tl_input.gd:369-378`). Leave each game's own key line where it is
  until WP-10-11. Do not offer levels for the 3 v 3 hockey (it has its own panel).
- **Acceptance.** `bash engine/tools/selftest.sh dungeon.controls` prints `PASS dungeon.controls` with "7 of 7";
  `bash engine/tools/selftest.sh dungeon.levels_take` prints PASS with "4 of 4"; for each touched pack
  `bash engine/tools/tl.sh lint --pack=<dir>` and `bash engine/tools/tl.sh smoke --pack=<dir> --frames=300`
  exit 0; at the end of the day
  `node devx/bin/tl.mjs check --tier full --only packs,seeds,world` on a quiet machine (found = completed, hashes
  in a world as alone).
- **Red first.** `dungeon.controls` on the WP-10-04 tree before the pack edits: 0 of 7.
- **Depends on.** WP-10-04. **Collisions.** Areas 01, 03, 04 and 05 edit the same `main.gd`, `view.gd`, `show.gd`
  files; these edits are one or two lines each at the end of setup: land them late in the day and rebase.
- **Risk.** A wrong action name is an error at load (the smoke run shows it). **Rollback.** Remove the calls.
- **Context.** `packs` (every house game passes all verbs) and `seeds` (every seed passes all verbs:
  `engine/tools/seeds.sh`).

### WP-10-06 (M): Create's waits say what is happening

- **Goal.** Designing and building each show the step or progress, the estimate, and that the person may leave;
  other pauses speak a person's words; Play and Try it answer the press; the idea screen says at once when the
  builders cannot be reached.
- **Why.** F5, F9. Target T3.
- **Files.** New `engine/ui/create/create_wait.gd` (pure, like `create_notes.gd`); `engine/ui/job_v2.gd` (172
  lines); `create_design.gd` (`_idea` `:8-72`, `_designing` `:185-199`, `go` `:162-180`); `create_build.gd`
  (`_building` `:12-78`, `launch` `:309-323`, `_package_tile` `:200-205`); `create.gd` (`_poll`);
  `create_kit.gd` (state); `create_checks.gd:393` (budgets); new `engine/ui/create/create_wait_case.gd` and block.
- **Decisions already made.**
  1. `job_v2.gd` adds `design_roles`: the roles of the job-level `builder_run` events (those without `package`)
     since the last `brief_set`, in order. The role is the first part of the event's `transcript` file name,
     `reports/<role>-a<n>-s<seq>.json` (`contracts/JOB.md:411-412`; written by `foreman/src/transcript.ts:20`;
     fixture c13 holds `concept`, `designer`, `design_review`, `designer`, `design_review` at events 3 to 7). A run
     without a transcript counts as role "". `design_reviews` stays as it is (`quality_checks.gd` reads it; note
     that the `design_reviewed` events arrive only after the last run, at events 8 and 9 of c13, so they cannot
     drive the step). A `"builder_run"` arm in `V2.take` returns false so `job_model.gd` still reads the event
     (`job_model.gd:202`, `:268-283`).
  2. `Wait.design_step(job)` goes by the last finished role, since the next one is at work: none gives `{n: 1,
     words: "Finding the idea"}`; `concept` gives `{2, "Writing the design"}`; the first `designer` gives `{3, "A
     second pair of eyes checks it"}`; the first `design_review` gives `{3, "Taking in the check"}` (true whether
     the review said ok or revise: the page cannot know yet); a later `designer` gives `{3, "Checking it once
     more"}`; a later `design_review` gives `{3, "Finishing the pitch"}` (round 2 is final:
     `contracts/JOB.md:359-360`). An unknown or empty role falls back to the count: one run gives step 2, more give
     step 3.
  3. Designing: the node `Thinking` keeps its name and shows the step words; three step dots sit above it; under
     the clock a line `LeaveLine`: "You can leave this page. The work goes on; find it in My games." When three or
     more earlier jobs of this jobs root reached a brief, one more line `History`: "Your last designs took about N
     minutes" (the median of first `brief_set` minus `job_created` over the 8 most recently changed jobs, read once
     when the screen opens). With fewer, no line: no invented figure.
  4. Building: under the strip a thin bar and `ProgressLine` "2 of 5 parts built" (`job["done"]`, `job["total"]`);
     `EtaLine` when the job has an estimate: "The designer guessed about 45 minutes. 13:45 so far." (the time half
     of `Model.estimate_words`); `LeaveLine`: "You can leave: the build goes on. Find it in My games." A tile's
     word "Building again" becomes "Building, try 2" (`create_build.gd:200-202`).
  5. `Wait.pause_words(job)` replaces the raw reason at `create_build.gd:67-72`: `budget` gives "Paused: the
     builders reached this hour's limit. They can go on later."; `other` whose reason holds "machine" or "busy" gives
     "Paused: this computer is busy. The build can go on later."; a reason that starts "spend:" (area 09's
     WP-09-10, when it lands) gives "Paused: this build has used more than was planned. Continue lets it go on.";
     one that starts "foreman error:" gives "Paused: the builders hit a problem of their own. Continue tries
     again."; any other gives "Paused." with the log's reason under it at 16 px. Continue stays as it is
     (`:465-472`).
  6. `launch()` keeps the pid in `_play_pid`. While `OS.is_process_running(_play_pid)` the Play or Try it button is
     disabled and reads "Playing in the other window"; `_poll` clears it when the process ends. In a dry door the
     pid stays 0 and nothing changes for the existing cases.
  7. The idea screen: when `door.available` is false (and the door is not dry) a line `DoorLine` under the box says
     "The builders are not set up on this computer, so new games cannot be made here." and GO is disabled; the
     door's own reason goes to the log as today (`create.gd:41-43`). Call `door.check()` when the screen opens.
  8. The estimate line on the pitch says time first and parts second and leaves tokens out:
     "About 8 hours to build (9 parts)". `Model.estimate_words` keeps its text (the case
     `create_estimate_case.gd` pins it); the pitch calls a new `Wait.estimate_line`.
  9. Word budgets in `create_checks.gd:393`: designing 20 becomes 40; building gets a budget of 75; the others stay.
- **The case** `create.wait.*` (fixtures, dry door, fixed clock): `.design` (prefixes of c13's log cut at 2, 3, 4,
  5, 6 and 7 events, written to a temp folder the way `engine/ui/selftest.gd:91-97` cuts the marble log: the step
  words are, in order, "Finding the idea", "Writing the design", "A second pair of eyes checks it", "Taking in the
  check", "Checking it once more", "Finishing the pitch"; `LeaveLine` is there each time); `.build` (c5:
  `ProgressLine` "1 of ...", `EtaLine`, `LeaveLine`); `.pause` (c5 plus the budget tail of `selftest.gd:108-110`: the words of decision 5, no
  digit run of the log); `.launch` (a non-dry door with a stand-in pid: the button is disabled, then enabled);
  `.door` (a door set up with a missing cli: `DoorLine` shows, GO is disabled, no command line is recorded).
- **Not to do.** No percent the job does not have. No "usually N minutes" from thin air. No new Foreman command.
  No polling of other jobs every half second (the history line is read once). Do not touch `job_model.gd`'s
  `activity` strings (the panel prints them).
- **Acceptance.** `bash engine/tools/selftest.sh create.wait` (5 PASS); `bash engine/tools/selftest.sh create.`
  (all as before, with the new budgets in the words line); `bash engine/tools/selftest.sh ui.census` (no count above
  its baseline).
- **Red first.** `create.wait.design` and `.build` fail on main: the nodes do not exist.
- **Depends on.** WP-10-02. **Risk.** The step words follow the Foreman's role names (`concept`, `designer`,
  `design_review`): a renamed role falls back to the count rule and the case, which pins c13's five runs, turns
  red. A job run with the fake adapter or by an older Foreman has one run and goes from step 1 to the pitch.
  **Rollback.** Revert.
- **Context.** `ui`.

---- cut line: the six packages above are what ships if only three days happen ----

### WP-10-07 (M): the first phase pause is a playtest

- **Goal.** At the first phase the person plays before answering, sees what the first 30 seconds should give, and
  reads two buttons that say what they do.
- **Why.** F8; the owner's person gate (`contracts/JOB.md:294-296`); `docs/design/METHOD.md:363-369`. Target T6.
- **Files.** `create_build.gd` (`_phase_done` `:210-273`, `try_it`, `pass_phase`), `create_kit.gd` (state),
  `create_checks.gd:393`, new `engine/ui/create/create_playtest_case.gd` and block.
- **Decisions already made.**
  1. Labels: `Pass` keeps its node name and reads "Good, go on" with helper words under it "builds the next part";
     `Hold` keeps its name and reads "Change it" with "say what is wrong". Helper words follow
     `create_fail.gd:38-51`. The command lines do not change.
  2. On the first phase only (the phase with index 0 of `Model.strip(job)`): `Pass` is disabled until Try it was
     pressed for this job and phase in this session (`_tried`, a Dictionary keyed by job folder and phase id, set in
     `try_it()` also under a dry door). Under the row a small button `PassAnyway`, "Go on without playing", enables
     it. Later phases are as today.
  3. On the first phase, when the brief has them: `FirstMinute` "In the first 30 seconds: " plus
     `brief.design.first_minute` and `FeelLine` "It should feel like: " plus `brief.concept.hook`, each one line at
     20 px, cut with an ellipsis at the card's width.
  4. While the try process runs (WP-10-06's pid) the card's title reads "Playing in the other window"; when it ends
     the focus goes to `Pass`.
  5. Budget in `create_checks.gd:393`: phase done stays 45 for later phases; the first phase gets 90.
- **Not to do.** No note box on "Good, go on" this week (the Foreman does not read a pass note yet: area 09).
  No gate on later phases. No contract key. Do not rename the nodes `TryIt`, `Pass`, `Hold`, `Ready`, `Try`
  (`create_checks.gd:328`, `:373-389`).
- **Acceptance.** `bash engine/tools/selftest.sh create.playtest` with `create.playtest.gate` (c6: `Pass` disabled;
  after `TryIt` enabled; `PassAnyway` also enables it; the pass command is still `["phase", <job>, "pass"]`),
  `create.playtest.words` (a temp job: the first 82 events of
  `engine/ui/fixtures/create/c14-quality-done/job.jsonl`, whose event 82 is the `phase_done` of `court_plays`,
  plus one appended `job_state` line, paused with reason "phase", the shape of `contracts/JOB.md:345`:
  `FirstMinute` holds "the ball comes slow" and `FeelLine` holds "bank shots"), `create.playtest.later` (a temp
  job from c8 with a `phase_done` of its second phase and the same pause line appended: no gate, no first-minute
  line); `bash engine/tools/selftest.sh create.` all PASS.
- **Red first.** `create.playtest.gate` on main: `Pass` is enabled before `TryIt`.
- **Depends on.** WP-10-02, WP-10-06. **Rollback.** Revert.
- **Context.** `ui`.

### WP-10-08 (M): Create by keyboard

- **Goal.** Every Create screen can be used with Tab, arrows, Enter and Esc; each opens with a sensible focus and
  keeps it across a redraw.
- **Why.** F7. Targets T1, T5 (and the packaged walk of WP-10-12 needs it).
- **Files.** `create_kit.gd` (`_button` `:166-198`, new `_keycap`), `create_design.gd` (`:111`, `:285`, `:411`,
  the sheet `:401-483`), `create.gd` (`_rebuild` `:233-267`, `_unhandled_input` `:321-341`), `create_build.gd`
  (hold note draft), `engine/ui/census/baseline.json`, new `engine/ui/create/create_keys_case.gd` and block.
- **Decisions already made.**
  1. `_button`, the cards and the recipe `OptionButton` get `FOCUS_ALL`. The focus look is a ring: a stylebox with
     no fill, a 5 px `HONEY_LIGHT` border, radius 18, expanded 5 px on each side. The scrim stays `FOCUS_NONE`.
  2. Default focus after a build, in a new `create.gd` `_focus_default(shown)`: idea `Sentence`; pitch `BuildIt`;
     phase done `TryIt` (`Pass` once tried); hold note `HoldNote`; done `Play`; failed `Resume`, else `TryAgain`;
     question card `AnswerBox`; quality card `FixIt`; My games `Game0`, else `NewIdea`; designing, building and
     error: `MyGames` (a press there does no harm). For a text box call `edit()` when the method exists, so typing
     works without a click.
  3. Focus restore: `_rebuild` remembers the focused control's name when it lies under `_body` and takes it again
     on the new body, the caret at the end of the text; otherwise the default. Never take the focus while the page
     is hidden.
  4. With a sheet open, every control outside the node `Sheet` is set to `FOCUS_NONE` for that build, so Tab stays
     inside; Esc closes it (exists, `create.gd:332-333`).
  5. A draft variable for the hold note (`_hold_draft`), written on `text_changed`, as the change box does it.
  6. A hint row at stage y 692, 18 px, three key caps with words (Tab or arrows: move; Enter: choose; Esc: back),
     drawn only after the first key press on the page, so the mouse path keeps its word counts.
  7. `ui.census.focus` and `ui.census.default_focus` go to 0 for every Create screen; lower `baseline.json`.
- **Not to do.** No W A S D navigation (the page has text boxes). No change to what any button does. No focus on
  package tiles or phase chips (they do nothing).
- **Acceptance.** `bash engine/tools/selftest.sh create.keys` with `create.keys.focus` (each fixture's default
  focus is the node of decision 2), `create.keys.activate` (c2: key events pushed through `root.push_input`: Enter
  on `BuildIt` records approve, plan, run; c6: Enter on `TryIt` records the launch), `create.keys.restore` (a
  redraw with a new event keeps the focus on `Hold`), `create.keys.sheet` (Tab ten times never leaves `Sheet`);
  `bash engine/tools/selftest.sh ui.census` with the two focus counts at 0 for Create; `create.` all PASS.
- **Red first.** `create.keys.focus` on main: no focus owner on any fixture.
- **Depends on.** WP-10-01, WP-10-02; lands after WP-10-07 (same files).
- **Risk.** Godot 4.7's `LineEdit` may want `edit()` after a focus taken by code; the case types three letters by
  key events into `Sentence` to prove it. **Rollback.** Revert.
- **Context.** `ui`.

### WP-10-09 (M): the menu says what things are

- **Goal.** A person can read what each menu item does and what each game is; a game that waits for them is
  announced; the focused game has a whole preview.
- **Why.** F10; R-0069 (`RULINGS.md:97`); owner rulings of 26 and 28 Nov kept.
- **Files.** `engine/boot/menu.gd` (321 lines), `engine/boot/hub.gd` (`load_rows` `:96-121`),
  `engine/boot/menu_case.gd`, new `engine/ui/create/create_badge.gd`, `engine/ui/foreman_door.gd` (a static
  `default_jobs_root()` lifted from `create.gd:76-93`), `engine/ui/census/screens.gd`.
- **Decisions already made.**
  1. Each main item gets a visible line under its button (24 px, the look of `UI.label(text, 24, false)`): World
     "walk the valley, build, and step into games"; Dungeons "play a game now"; Create "describe a game and the
     builders make it". The tooltips go.
  2. The list header's second line: "Enter plays the game." The empty list: "No game is listed."
  3. A row's second line: for a shipped game the words after ": " of its `pack.json` title (hub reads that file
     already, `hub.gd:106-108`; half-court gives "street basketball under the viaduct arches"), nothing when the
     title has no colon; for the person's own game "v<version>  ·  made by you in Create" as today; the variation
     part as today. The words "look: ..." go.
  4. The right side of the list becomes list plus preview: the rows keep a small tile; a panel beside them shows
     the focused game's still whole (16:9, `STRETCH_KEEP_ASPECT`, never cropped), its name and its line. The order
     of rows does not change (`menu_case.gd` pins it).
  5. Under Create's line, when something waits: "1 game waits for you". `create_badge.gd` `waiting(jobs_root,
     max_logs = 8)` counts, among the 8 most recently changed job folders, those whose `Model.screen_of` is `pitch`
     or `phase_done`, or `building` with a `question` or `quality` pause. It is read once per `show_menu`.
  6. The key line becomes key caps with words and names only what applies: pages when there are pages, Q E when the
     focused row has variations.
  7. Only with the owner's yes to D5 (a): on the very first start (no `user://dungeon_prefs.json` yet) the focus
     starts on Dungeons and its line reads "New here? Play a game first." Only with a yes to D5 (b): the shipped
     titles of `engine/boot/dungeons.json` become names and the title of `engine/packs/hokej/pack.json` loses the
     word "thirdjam".
- **Not to do.** Do not rename World, Dungeons, Create (owner, `docs/TWO-WORLDS.md:19`). Do not sort the rows. Do
  not add a key to `tl.dungeons/1` (a contract). Do not edit `engine/boot/dungeons.json` titles without D5.
- **Acceptance.** `bash engine/tools/selftest.sh menu.` with the three old cases and `menu.words` (no visible text
  holds "look:", "HUD", "unloaded", ".json"; the three lines are on screen), `menu.badge` (a jobs root with c6 and
  c9 copies: "1 game waits for you"; with c9 only: no line), `menu.preview` (focus on row 2: the panel names row 2);
  `ui.census` no count above its baseline.
- **Red first.** `menu.words` on main finds "look:" in the row text.
- **Depends on.** WP-10-04 merged first (both edit `hub.gd`). **Rollback.** Revert.
- **Context.** `boot` and `ui`.

### WP-10-10 (M): one scale, one type, a window that fits

- **Goal.** Menu, cards and results card scale up and down alike, use the house face, and the window fits the
  screen and can go full screen.
- **Why.** F10, F11. Target T2.
- **Files.** `engine/kernel/dungeon/look_ui.gd` (135 lines), `engine/boot/menu.gd` (`_fit` `:103-110`),
  `engine/kernel/dungeon/results_card.gd` (`_fit` `:135-141`), `engine/kernel/dungeon/cards.gd` (from WP-10-04),
  new `engine/boot/window.gd`, `engine/boot/boot.gd` (`_window_setup` `:369-380`, one added line: the file is at
  597), `engine/ui/census/baseline.json`.
- **Decisions already made.**
  1. `UI.fit(screen: Control, design := Vector2(1920, 1080)) -> float`: scale `min(view.x / design.x, view.y /
     design.y)` clamped to 0.5 and 3, the screen sized `view / k`. Menu, results card and all three frame cards
     call it and connect it to `size_changed`. Scaled roots set `oversampling_with_scale` as `create.gd:54` does.
  2. `UI.label` and `UI.button` take Archivo from `res://style/hud/stock.gd` behind a `ResourceLoader.exists`
     guard (as `tl_hud.gd:45-47`); weight 800 for buttons and titles, 600 for lines.
  3. Floors on the 1080 design surface: no text under 24 (so 16 px at 720p): build tag 24, key row 24, list lines 26.
  4. `window.gd` (`extends Node`, `process_mode` always): at a person's start, when the screen's usable rect is
     smaller than the window, the window is maximized; F11 toggles full screen. Not in an unattended start
     (`boot._unattended`) and not headless. `boot.gd` adds it with one line in `_window_setup`.
  5. The load card's step line: "getting it ready (2 of 5)"; the file name goes to the log. The refuse card: a
     first line "This game cannot start." and the reason under it at the small size.
- **Not to do.** No stretch mode in `engine/project.godot` (captures and benches read the viewport size). No
  palette change. No settings screen. Do not grow `boot.gd` past 600.
- **Acceptance.** `bash engine/tools/selftest.sh shell.` with `shell.fit` (`menu.fit_scale()` is 2.0 at 3840x2160,
  0.667 at 1280x720 and 1.0 at 1920x1080), `shell.cards_words` (no visible text of the load or
  refuse card holds ".gd" or "lint"); `bash engine/tools/selftest.sh ui.census`: `small` at 0 for `menu.*` and
  `card.*` at both sizes; `menu.` and `dungeon.` PASS; `node devx/bin/tl.mjs arch` PASS.
- **Red first.** `shell.fit` on main: scale 1.0 at 3840x2160.
- **Depends on.** WP-10-04, WP-10-09 (same files). **Risk.** Archivo's metrics are wider than the default face: a
  long title may clip; `ui.census.outside` and the stills of day 6 are the check. **Rollback.** Revert.
- **Context.** `kernel` and `boot`.

### WP-10-11 (M): the HUD draws the keys itself; four games drop their own key lines

- **Goal.** One house control panel, bottom left, read from the live bindings; no key text over the play field.
- **Why.** F3; R-0064; standing rule 6 (`RULINGS.md:115`); R-0013 (the HUD is judged as type and art, `:92`).
- **Files.** `engine/kernel/api/tl_hud.gd`, new `engine/kernel/api/tl_hud_controls.gd` (no `class_name`, loaded
  by path like `_SHEET_PATH`, `tl_hud.gd:23-25`), `engine/kernel/API.md`, version; then the packs:
  `bumper_kart_football/scripts/main.gd` (`:42`, `:60`, `:261-263`, `:513-517`), `shield_wall/scripts/show.gd`
  (`:59-61`, `:172`), `biplane_duel/scripts/hud.gd` (`:67-70`), `seeds/seed_paddle/scripts/main.gd`, and
  `parkour/scripts/main.gd` (`{"strip": false}`: its ticket shows them).
- **Decisions already made.** `set_controls` gains two `opts` keys: `strip` (bool, default true) and `rows_max`
  (int, default 6). The panel copies the recipe of the one HUD element the owner has played and not faulted, the
  hockey panel: paper key caps with ink text, words in paper on an ink plate at 0.78 alpha, a 3 px accent rule on
  top, Archivo, cap 18 px and word 20 px on the 1280 x 720 design surface (`engine/style/hud/stock.gd:2`), scaled
  with the window. Full for the first 1,200 frames the pack ticks while visible, then 55 % opaque; in a dungeon one
  more row "Esc: pause, level, all keys". Not built headless. It sits above the village's bottom clearance
  (`tl_hud.gd:86-89`). Half-court keeps its context legend (it says what a key does now) and calls
  `set_controls` again when the context changes. Removing the kart's `keys` action changes that pack's state hash:
  no selftest block pins a kart hash (checked with `git grep`), say so in the journal.
- **Not to do.** No panel in the hockey family. No key read by the kernel. No more than `rows_max` rows on screen.
  The method asks for one hint line at most when a game opens (`docs/design/METHOD.md:210`): this panel replaces
  the lines four games already draw, it adds none, and `rows_max` is the dial if the owner wants it shorter.
- **Acceptance.** `bash engine/tools/selftest.sh hud.strip` (`hud.strip.rows`, `hud.strip.rebind_text`: a second
  `declare` changes the cap; `hud.strip.compact`: after 1,200 frames the alpha is 0.55); `dungeon.controls` 7 of 7;
  lint and smoke of the five packs; `node devx/bin/tl.mjs check --tier full --only packs,seeds,world` at the end.
- **Red first.** `hud.strip.rows` fails before the panel exists. **Depends on.** WP-10-04, WP-10-05.
- **Collisions.** The same pack files as areas 01, 03, 04, 05. **Rollback.** Revert; packs keep the calls.
- **Context.** `kernel`, `packs`, `seeds`.

### WP-10-12 (M): the first ten minutes, walked

- **Goal.** A headless guard that the path works by keys alone, and one walk through the exported exe by the
  engine's own input, looked at.
- **Why.** Target T5; standing rule 9 (`RULINGS.md:118`).
- **Files.** New `engine/ui/census/first10_case.gd` and block; `engine/tools/ui.sh` (new verb `first10`, with its
  usage line; `engine/tools/verbs.json` only if `tl arch` asks for it).
- **Approach.**
  1. `ui.first10.menu`: the real `menu.gd` with three rows; Down, Down puts the focus on `Create`; Up on
     `Dungeons`; Enter opens the list; Enter emits `dungeon(0)`.
  2. `ui.first10.pause`: the pause card of `cards.gd` with two levels and three controls; Down to `Level`, Right,
     Enter calls `level(1)`; Esc calls `resume`.
  3. `ui.first10.create`: the Create page, dry door, fixtures switched by the case as the job "moves": three letters
     typed into `Sentence`, Enter (the `new` line is recorded), `show_job(c2)`, Enter on `BuildIt`, `show_job(c6)`,
     Enter on `TryIt`, Right, Enter on `Pass`, `show_job(c9)`, Enter on `Play`, Right, Enter on `AddMenu` (a temp
     menu list). Every press goes through `root.push_input`; nothing calls a page method except `show_job`.
  4. `ui.first10.back`: Esc on the done screen emits `closed`.
  5. `ui.sh first10 --exe=<abs ThirdLife.exe> --shots=<abs dir>`: starts the exe with `-- --menu`, `TL_EXE_KEYS`,
     `TL_EXE_CAPTURE_AT` and `TL_EXE_QUIT_AT` at a window position below the desktop (`TL_EXE_WINDOW_POS`), with
     `TL_USER_DUNGEONS` and `TL_DUNGEON_PREFS` set to empty scratch files, twice: (a) Down, Enter, Down, Down, Down,
     Enter: half-court, the fourth row (the first three rows are the hockey family, whose title card leaves on
     Esc: `front.gd:48-49`); wait 900 frames; Escape; capture; (b) Down, Down, Enter: Create; three letters;
     capture. It reads the exe's own lines: `[boot] menu: dungeon`, `[dungeon] paused at frame`,
     `[boot] menu: Create`, `[create] screen: idea` (`hub.gd:218`, `:231`, `dungeon.gd:284-291`,
     `create.gd:251-253`). It prints PASS or FAIL per line found and never passes a run that stopped. Leave wide
     margins between keys (a load takes a varying number of frames) and say the margins in the usage text. The
     builder opens both captures and says in the journal what is on them: run (a) must show the card with the
     level row at ROOKIE and the keys of half-court.
- **Not to do.** No real Foreman, no model call. No wall-clock wait: frames only. Do not add the packaged walk to
  the gate this week (it opens windows); it is run at integration.
- **Acceptance.** `bash engine/tools/selftest.sh ui.first10` (4 PASS). At integration: `bash engine/tools/ui.sh
  first10 --exe=<dist>/ThirdLife/ThirdLife.exe --shots=<dir>` prints 4 PASS lines and two captures exist.
- **Red first.** `ui.first10.create` cannot pass before WP-10-08.
- **Depends on.** WP-10-04, WP-10-08, WP-10-09. **Rollback.** Delete the case, the block and the verb.
- **Context.** `ui`, `engine-tools`.

### WP-10-13 (S, partly conditional): the door: stop a build, and a dead Foreman's lock

- **Goal.** A person can stop a design or a build from Create; a lock left by a dead Foreman never makes the page
  say "the builders are still at work". **Why.** F6; area 09's ask (their WP-09-09 and section 6).
- **Not conditional.** `foreman_door.gd` `pid_alive` (`:362-379`) asks `tasklist` for the pid alone, so another
  program that got the same pid reads as a live Foreman. Take the image name from the same CSV line and count the
  pid as alive only when the image is `node.exe`; put the parsing in a static function and check it in a case
  `create.door.lock` with three sample lines (node, another program, nothing).
- **Needs, for the stop.** Owner decision D4 and area 09: an inbox kind the running Foreman honors. Their plan of
  this week has no such package, so expect the fallback below.
- **Approach.** `foreman_door.gd` `stop(job_dir, foreman_running)`: without a Foreman, the `cancel` step that
  `discard` runs today (`:249-250`); with one, the Foreman's stop request. Create shows `Stop` on designing and
  building, with a second press to confirm ("Stop and throw this build away?"), and "Stopped" on the failed card.
- **Without area 09.** `Stop` is shown only where `cancel` works (the pitch, a pause, a dead Foreman); on a live
  build the leave line gains "It cannot be stopped from here yet."
- **Acceptance.** `bash engine/tools/selftest.sh create.stop` (dry door: the command line; two presses needed).
- **Risk.** Never end a Foreman by killing its process from the page: its builders would be left running.
  **Rollback.** Remove the button. **Context.** `ui`.

### WP-10-14 (S): My games opens at once

- **Goal.** Opening My games never freezes the page. **Why.** F13: `Model.games` reads up to 400 job logs and
  byte-compares the base for every finished core game before the first row is drawn (`create_model.gd:347-363`,
  `:399-409`; `create_build.gd:491-495`). Not measured.
- **Approach.** First print the time `Model.games` takes to the log on the main checkout's `site/` and write it in
  the journal. If it is over 250 ms: read 10 logs a drawn frame in `create_games.gd` behind a line "Reading your
  games: 30 of 120", and compute `base_behind` only for the five rows on the page.
- **Acceptance.** `bash engine/tools/selftest.sh create.games_fast` (60 temp copies of c9: the first frame after
  `open_games` draws the title and the reading line; the rows equal `Model.games` when done).
- **Depends on.** WP-10-02. **Risk.** The rows must equal `Model.games` exactly (one row per game, the finished
  build first: owner, 26 Nov, `create_model.gd:366-387`). **Rollback.** Revert. **Context.** `ui`.

### WP-10-15 (S, conditional): a sound row

- **Needs.** Area 04's `TLAudio.user_db(channel, db)` (their WP-04-03).
- **Approach.** One row "Sound: on, 80 %" on the frame's pause card and on the main menu (Left and Right change it
  in five steps, Enter mutes); the value lives in `user://dungeon_prefs.json` under a new `sound` key and is
  applied at boot. **Acceptance.** `bash engine/tools/selftest.sh shell.sound` (the stored value is applied at the
  next start; a file without the key means full volume). **Rollback.** Remove the row; the prefs key is ignored.
  **Context.** `kernel`, `boot`.

### WP-10-16 (S): the map of the UI, written down

- **Files.** New `docs/UI.md`; `docs/EXE.md` (the "For a person" table and the menu section); `engine/ui/JOURNAL.md`.
- **Content.** The path table of F0 as it is after the week; the rules the census enforces; the component kit (key
  cap, focus ring, card, helper words); how a pack tells the kernel its controls and levels, with one example; what
  is frozen (panel, workbench, board, HUD workshop) and why; the open items (rebinding, pads, sound, palette).
- **Acceptance.** `node devx/bin/tl.mjs check --tier fast` exit 0. **Context.** `docs` (docs in the same commit).

## 5. Day-by-day schedule

Three builders, three worktrees. One builder alone runs the packages in this order: 01, 02, 03, 04, 05, 06, then
07, 09, 08, 10, 11, 12, 14, 16, and 13 and 15 when their conditions are met.

| Day | Create track (`w10-create`: `engine/ui/create/**`, `job_v2.gd`) | Game track (`w10-game`: `engine/kernel/api/**`, `engine/kernel/dungeon/**`, packs, templates) | Shell track (`w10-shell`: `engine/ui/census/**`, `engine/boot/**`, `look_ui.gd`, docs) | End-of-day check |
|---|---|---|---|---|
| 1 | WP-10-02, then start 06 | WP-10-03, then step (a) of 04 | WP-10-01 | fast tier; `ui.census` (baseline written), `rink.card_words`, `rink.template`, `base.lines`, `create.` |
| 2 | WP-10-06 | WP-10-04 | WP-10-09 (rebase on 04 before merging: `hub.gd`) | fast tier; `dungeon.pause_menu`, `dungeon.`, `hokej.pause`, `create.wait`, `menu.` |
| 3 | WP-10-06 done, start 07 | WP-10-05 (rebased on area 01's first-match packages when they have landed) | WP-10-10 | fast tier; `dungeon.controls` 7 of 7; `--tier full --only packs,seeds,world` on a quiet machine |
| | **cut line: 01 to 06 merged to main with the full gate green** | | | |
| 4 | WP-10-07 | WP-10-11 | WP-10-10 done, WP-10-14 | fast tier; `create.playtest`, `shell.`, `ui.census` |
| 5 | WP-10-08 | WP-10-11 done; WP-10-15 if area 04 landed | WP-10-12 parts 1, 2, 5; WP-10-13 (the lock part always; Stop as D4 and area 09 allow) | fast tier; `create.keys`, `hud.strip`, `--only packs,seeds,world` |
| 6 | WP-10-12 part 3 and 4 with the shell track; the stills pass | buffer; the packs' full check again | WP-10-16; the stills pass | `ui.first10`; every census count at its goal |
| 7 | Integration | Integration | Integration | see below |

If only three days happen: 01 to 06 must be merged; 09 and 10 merge too when they are green by then, and are not
needed for the cut.

Serial constraints: 02 before 06, 07, 08, 14; 04 before 05, 09, 10, 11; 08 before 12; 07 before 08 (same lines of
`create_build.gd`). Parallel: the three tracks share no file except `hub.gd` (04 then 09) and
`engine/ui/census/baseline.json` (lower your own numbers only; rebase on conflict).

The stills pass (day 6): `"$TL_GODOT" --position 0,1440 --resolution 1280x720 --rendering-driver d3d12 --path engine
res://ui/create/stage.tscn -- --mode=stills --shots=<abs dir>` and the same at 1920x1080, plus two stills of the menu
and two of the pause card. Open every still. Write what is wrong in the journal and fix overlap, clipping and
anything that reads badly. A census count is not a look.

Day 7: merge order game, shell, create (the game track owns the API version); `node devx/bin/tl.mjs arch --index`;
`node devx/bin/tl.mjs check --tier full` on a quiet machine (the kernel step may hit its 1,800 s cap under load:
`STATE.md:412`; a capped step is not a pass, run `bash engine/tools/selftest.sh` uncapped then);
`bash engine/tools/ui.sh selftest` in the main checkout (it needs `site/`); `bash engine/tools/export.sh --commit
<hash>` and `bash engine/tools/export.sh check`; `bash engine/tools/ui.sh first10 --exe=...`; the handoff at
`docs/plans/week-2026-12-01/10-designer-ux-HANDOFF.md`: what landed with its PASS lines, each census number before
and after, what was cut, what the owner should look at first (the pause card in kart; Create's designing screen),
and the open decisions.

## 6. Cross-area dependencies and collisions

The other nine plans were in `docs/plans/week-2026-12-01/` when this section was written; the rows below quote
what they say about the same files.

- **01 game-design, 05 bot-ai.** The default level in each pack's data is theirs (`data/match.json`,
  `data/tuning.json`), and area 01 plans to make ROOKIE that default for half-court and the kart, to put the
  kart's level on the keys 1 2 3 and to change `legend()` and `_screen()` (their WP-01-10 and its kart twin, days
  2 and 3). Their plan says a menu that sets a pack's declared choices "would replace both in-game key hacks":
  WP-10-04 is that menu. The two fit: with their defaults the first-play rule of WP-10-04 has nothing left to do
  in those two games and still covers the rest. Order: WP-10-03 lands on day 1, before they touch `front.gd`;
  WP-10-05 lands after their packages and offers their level actions; WP-10-11 removes key lines only after both.
  Area 05 renames no level. A `bot_first30` for every dungeon (F4) is theirs to decide; `hud.controls()` gives a
  hint-reading hand the rows to read.
- **03 animation-rigs, 04 feel-audio.** Both plan a `KERNEL_API` minor. One step per landing; whoever lands second
  takes the next number and runs `tl arch --index`. Area 04's WP-04-08 edits `engine/templates/rink_game` (order
  with WP-10-03); their `sting_win` call belongs in `results_card.gd` (a file WP-10-10 touches in `_fit` only);
  WP-10-15 waits for their `TLAudio.user_db`. Area 03's decision 4 (tags over fighters) is the owner's; this plan
  draws nothing over a figure.
- **06 code-quality.** `ui.selftest` cannot run in a worktree (F14): their WP-06-14 fixes it with a tracked copy
  of the marble job under `engine/ui/fixtures/marble_job/` and edits `engine/ui/selftest.gd:34-37` and
  `engine/tools/ui.sh:106`. Agreed; it needs no order with this plan (WP-10-12 adds a verb to `ui.sh` on other
  lines). Their WP-06-10 edits the rink template's HUD files and brings robot soccer's copies back to the base
  (see WP-10-03 for the order). The size budget is the reason for WP-10-02; if they move the budget, tell the
  Create track. A test that ties the Foreman's note prefixes to the ones Create reads (F13) belongs in `devx.test`
  or the Foreman's tests.
- **07 performance.** `engine/tools/export.sh check` step 3b calls the page's `go()` directly
  (`engine/boot/hub.gd:243-246`), so the disabled GO button of WP-10-06 does not change that step. The menu badge
  reads at most 8 job logs per `show_menu`. A restart from the pause card reloads the pack: if a load is slow,
  that is their probe. Their WP-07-08 changes the load screen's timing in `dungeon.gd` (`open`, `_hide_loading`,
  `LOAD_SCREEN_FRAMES`) and says this area goes first: WP-10-04 lands on day 2 and leaves those lines in place.
- **08 world-sandbox.** `engine/boot/hub.gd` and `boot.gd` are shared (boot.gd is at 597 lines); the Home's key
  line (`boot.gd:51`, nine bindings in one 22 px line) and build-mode HUD are theirs. Their WP-08-06 adds about 10
  lines to `menu.gd` (a public `show_list`) and 20 to `hub.gd` (`_on_dungeon_left`, `_on_results_closed`), and
  their WP-08-02 one line of the results card; their plan says this area goes first and they rebase. `hub.gd` is at
  488 lines: WP-10-04 and WP-10-09 add about 25, theirs 20. The results card's "new in the Home's build tools"
  line stays.
- **09 foreman-pipeline.** Asked of them: a stop request a running Foreman honors (WP-10-13, D4); their plan of this
  week has none. Later: read the note of a `phase pass`. Keep stable, or put in one file both sides read: the role
  names in transcript file names (`concept`, `designer`, `design_review`: WP-10-06 reads them) and the note
  prefixes of F13. Their asks of this area, answered here: a card for the spend pause and the two new pause
  reasons "spend:" and "foreman error:" (WP-10-06, decision 5); the lock identity in `foreman_door.gd:362-379`
  (WP-10-13). Their offers (`--house` for a "start from this game" picker, a `screen` note for the done screen)
  are not taken up this week. If the owner sets their spend cap, the flag goes into `engine/ui/flags/real.json`,
  one data line. All edits under `engine/ui/create/**`, `engine/ui/job_model.gd`, `job_v2.gd` and
  `foreman_door.gd` this week go through the Create track; send needs as requests.
- **02 graphics.** `look_ui.gd` reads the crisp palette (`:7-29`); WP-10-10 changes the face and the scale, not a
  color, and their plan appends palette keys without changing a value. They ask this area to check one seam with a
  still: `TLHud` is a `CanvasLayer` at layer 1 and so is the look's grade (`engine/style/cel/style_cel.gd:95`), so a
  HUD drawn first would be graded too. The stills pass of day 6 answers it: on one in-game still compare the new
  panel's paper with `#fff0d8` (`engine/style/hud/stock.gd:5`) and tell area 02 what it reads.

## 7. Owner decisions needed

1. **D1. A first play starts at the easiest level in every game** (the frame taps the easiest level on a person's
   first open; hockey's HOME opens with ROOKIE lit; afterwards the last pick). Recommendation: yes; the 29 Nov
   verdict already sends you to rookie first, and area 01 plans the same default in the data of half-court and the
   kart. Without an answer: built as yes, behind one constant (`FIRST_PLAY_EASIEST`) and one line of `screen.gd`.
2. **D2. Rebinding (R-0064).** Your ruling asks that every verb can be rebound and saved. This week reads all hints
   from the live bindings and lays the seam (controls by action, a prefs file). Recommendation: build rebinding next
   week for the seven games that use the frame's card (the kernel takes a person's overrides in `TLInput.declare`;
   the pause card's Controls block becomes a list you can change), and decide the hockey family separately, since
   its bindings live in thirdjam's core. Without an answer: no rebinding; the dead CONTROLS row is removed until it
   does something.
3. **D3. Gamepads.** No game reads one. Recommendation: not this week; it is a kernel input design (buttons and
   sticks in `TLInput.declare`, hints per device). Without an answer: the pad labels are removed because they are
   false today, and nothing else is done.
4. **D4. Stopping a running build** needs a new inbox kind and one line in `contracts/JOB.md` (Director only), built
   by area 09, whose plan of this week does not hold it. Recommendation: yes, and add it to their week. Without an
   answer: Stop appears only where `cancel` already works, and a live build says it cannot be stopped from here yet.
5. **D5. The menu.** (a) On the very first start, should the focus be on Dungeons with the line "New here? Play a
   game first", World staying first in the order? Recommendation: yes. (b) Should the shipped titles become names
   only ("Hokej", "Ice hockey 3 v 3"), with the line under them carrying the rest? Recommendation: yes, and the
   word "thirdjam" leaves the screen (two data edits: the titles of `engine/boot/dungeons.json` and the `title` of
   `engine/packs/hokej/pack.json`, whose words after the colon become the row's line). Without an answer: lines and
   preview are built; focus and titles stay.
6. **D6. The panel, workbench, village board, game sheet and HUD workshop of 11 and 19 Nov** (7,900 lines the exe
   never mounts). Recommendation: frozen this week (tests stay green, no feature work); decide after you have played
   whether to retire them or fold "place it on the map" and the HUD workshop into Create. Without an answer: frozen.
7. **Still open from 19 Nov and not needed by this plan:** H4 (the HUD look: Split Ticket or another) and H5 (a
   PACK.md convention for HUD data). The house control panel of WP-10-11 copies the hockey panel's recipe; say so
   if Split Ticket should be the house look instead.

## 8. Risks, unknowns, and what was not evaluated

- Nothing was run in the engine. Every pixel size at 720p is computed from the code's scale rules; whether a line
  clips or overlaps today is known only from stills of 21 to 29 Nov, some of which predate later changes (the menu
  key line now names Q E; the done screen now has the juice card). The census of day 1 replaces these estimates.
- Not verified: that a detached Foreman survives closing the exe (the leave line of WP-10-06 says it does; the
  journal of N6 calls the process detached, `engine/ui/JOURNAL.md:6-7`); the builder checks it once with the fake
  adapter before the line ships, and words it down if it is false. Not verified: Godot 4.7's `LineEdit` behavior
  when focused by code; pad navigation through built-in `ui_*` actions; the time `Model.games` takes on a long jobs
  root; how long each game takes to reload on Restart.
- The design-step words rest on the role names in transcript file names; the shape is in `contracts/JOB.md:411-412`,
  the three names are the Foreman's and could change.
- A restart reloads a pack inside one process. `dungeon.trips` covers three reloads of one game; six more games have
  never been reloaded this way. The hockey family is not affected (its own pause card restarts inside the core).
- Changing which level a person's first play starts at changes what the owner meets when he plays the six games
  this week: tell him before he plays (the handoff says so), or hold WP-10-04's first-play rule behind D1.
- The template's line count is pinned (5,693). WP-10-03 is written to change no line count; a builder who adds a
  line will see `base.lines` and `rink.template` fail.
- Other areas edit the same pack files and the same kernel version line; the schedule lands this area's pack edits
  last in each day.
- Not read: `engine/ui/panel.gd` and `engine/ui/editor/**` beyond their headers, journals and the grep results
  above; `engine/ui/drive.gd`, `host.gd`, `quality_checks.gd`, `create_iterate_checks.gd`, `stage_pauses.gd`,
  `icon.gd`; `engine/style/hud/sheet.gd` and `ticket.gd`; `tl_hud_layer.gd` beyond its header; the 3 v 3 hockey's
  intro and menu and parkour's and the duel's scripts beyond the lines cited; the Home's HUD and build mode (area
  08); the round reports of lanes K3 and K5; the bodies of the Q6 and L4 reports; any video; any job under `site/`
  (only `tl ledger`'s table). Robot soccer's diverged HUD copies were counted with `git grep`, not read line by line.
- Not evaluated: color contrast (no instrument; judged by eye on four stills), color-blind safety, languages other
  than English, screen readers, text input from an IME, monitors other than the owner's.
- `engine/ui/captures/` is empty; there are no committed stills of the panel generation beyond the lanes' folders.
