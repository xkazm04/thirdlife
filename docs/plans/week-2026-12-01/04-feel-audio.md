# Feel and audio: week plan (2026-12-01)

Planner 04 of 10. Scope: game feel, hit feedback, camera feel, VFX timing, SFX, VO, music.
Read from `main` at `e58344b0`. Nothing was run in Godot; every statement about what a player hears or sees is a
reading of the code and data, and says so.

## 1. Verdict in ten lines

1. The engine has two sound systems of very different quality. `TLSound` plays thirdjam's real sound for the three rink
   games (316 event sounds, 415 voice lines, a music loop, a crowd bed). `TLAudio` plays 23 synthesised test tones, and
   it is the only sound six of the other seven house games have (parkour has none at all). The kernel says so itself:
   "HUD and audio are stand-ins".
2. Hockey's stair names sound as part of step 5 (`docs/design/DIRECTIONS.md:49`, `:66`). Four of the six games called
   "at step 5" (half-court, bumper-kart football, shield wall, biplane duel) have no real sound, and three of them
   end a match in silence.
3. Sound is the one feedback channel the owner's rulings leave fully open: it draws nothing on a figure (R-0069,
   R-0070) and moves no camera (R-0038, R-0064). It is also what his 29 Nov words ask for: "balanced reactivity from key
   bindings to animation and reactions on them".
4. The feel kit for bodies (hit-stop on both, mutual reactions, pushbox, swing trail, occluder fade) is good and is
   kept as it is. What is missing is a way to measure what answered a press or a hit, so feedback is still judged from
   a builder's own claim.
5. The one outcome this week buys: every `TLAudio` call in the engine plays a real, varied, mixed sound from an engine
   sound bank (the six house games that call it improve at their existing call sites, and so does every future
   LLM-built pack), and three games (shield wall, half-court, bumper-kart football) answer every core verb to the ear within
   2 frames, proven by a feedback ledger and gated by a bot per game.
6. Beside it: the rink skins stop speaking hockey words under robot-soccer captions; shake is given in screen terms so
   one number reads the same in every game; an occluding body can fade instead of hiding the player.
7. Deliberately left out: new music (no source, and no builder can hear), new voice lines, the Home's ambience and
   footsteps, any automatic juice pass (the owner picked "only on Make it juicy" on 30 Nov), rig clips (area 03),
   particle looks (area 02), HUD words (area 10), and every change to thirdjam's own mix in hokej (accepted by the
   owner on 24 Nov).
8. No package changes a `state_hash`. New feedback is drawing and sound only; the one new "hit-stop" for games with
   their own simulation is a hold of the picture, as thirdjam's is (`engine/packs/hokej/scripts/main.gd:193-194`).
9. No builder can hear. Every audio claim in this plan is a number (coverage, distinct cues, frames, levels); the
   owner's ear decides, and WP-04-04 builds the sound board he listens on.
10. Blocked on nothing. Seven owner decisions are listed in section 7; each has a default that lets the work proceed.

## 2. Current state (evidence)

Confidence marks: **read** (the cited lines were opened), **inferred** (follows from read code, not observed running),
**not verified** (needs the engine or an ear).

### F1. `TLAudio` is a stand-in: 23 decaying tones, no bus, no variation, no loops (read)
- `engine/kernel/api/tl_audio.gd:3`: "Sound presets by name, with stand-in implementations: short synthesised tones
  (no audio files exist yet)". The presets are `tl_audio.gd:15-39`: one sine plus noise each, 70 to 1200 ms.
- `tl_audio.gd:117-139`: a 22,050 Hz mono wave built once per preset. Every play of a preset is the identical wave.
- `tl_audio.gd:99-104`, `:106-113`: a new `AudioStreamPlayer` per call on the default bus. No channel, no pitch
  option, no limit on voices, no loop call. `TLSound.channel_db` does not reach it.
- `engine/kernel/API.md:974-975`: "HUD and audio are stand-ins: plain labels ..., synthesised tones".
- Cost: every house game outside the rink core sounds like a test harness. A pack cannot do better by itself:
  `contracts/PACK.md:91` counts `AudioStreamPlayer*.new()` as a bypass, and `engine/kernel/api/tl_audio_sound.gd:146-149`
  refuses any file outside `res://cores/<id>/audio/`.

### F2. `TLSound` and the rink core's sound are good, and stop at the rink (read)
- `engine/cores/rink/audio/audio.json`: 47 events, each rendered at up to 5 strengths and up to 3 takes, 316 files,
  4,895,269 bytes; loops: music 28.8 s, crowd bed 9 s, skate stride, carve and noise. `voice.json`: 415 lines,
  6,102,681 bytes, music ducked to 0.45 over 12 frames.
- `engine/cores/rink/audio/rink_audio.gd:239`: the take is chosen by `hash([frame, event, who])`, never by the
  simulation's generator. This is the house pattern for variation without touching state. Keep it.
- `tl_audio_sound.gd:17-20`: time in frames, every call recorded headless, "Sound is never state".
- Measured parity with thirdjam's own recording (`docs/shifts/2026-11-24-night/lanes/K6-arena/REPORT-r3.md:52-57`):
  ours median second -27.1 dB, loudest tenth -21.4, quietest tenth -31.1, whole 90 s -25.9, peak -3.8. This is the
  only mix figure in the repo and is used below as the reference for a game with a bed.
- Selftests `841-rink-audio.sh`, `842-rink-booth.sh`, `867-rink-voice-none.sh` hold it. Must not break.
- Thin spots, all by thirdjam's design and left alone in hokej: one-shots are not placed in space
  (`rink_audio.gd:14-15`), the crowd bed never changes level (`rink_audio.gd:21`), one 28.8 s music loop.

### F3. What each house game gives the hand and the ear today (read; "hears" is inferred from code)

| Game | Core verbs | Hit-stop | Shake | Particles, trails | Sound on the verb | Crowd, voice, music | Score moment | Win moment |
|---|---|---|---|---|---|---|---|---|
| hokej | shoot, pass, check | picture hold 1-6 f (`engine/cores/rink/view/skater_show.gd:41`, `:143`) | none | none at a check (R-0070) | thirdjam's 47 events by strength | bed, goal cheers, 415 lines, music 0.35 / 0.6 | crowd take, lamps, net | `win` / `lose` sting |
| arsenal hockey | same + trick on F | same | none | same | same + `ability` variants | same | same | same |
| robot soccer | kick, pass, tackle | same | none | same | hockey's: a slap shot for a kick, an ice-skate loop under a robot | the voice says hockey's words (F5) | same | same |
| shield wall | light, heavy, block, parry, bash, roll | `TLHit` on both bodies (kernel defaults 5 light, 9 heavy, 10 parry, 8 clash: `engine/kernel/api/tl_hit.gd:102`, `:137`, `:157`; the pack's own numbers in `data/contacts.json` not read) | every hit, a light one too (`scripts/show.gd:356`) | sparks on every hit and block; swing trail by weight | one tone `hit_metal` for hit, blocked, parry and clash (`show.gd:355`, `:371`, `:380`, `:388`); no swing, no whiff, no step | noise burst `cheer`; no bed; no music | n/a | `cheer` or `horn` tone (`scripts/main.gd:514`) |
| half-court | shoot (release at the top), pass, steal, block, dunk | none | dunk 0.14, block 0.1, shove 0.12 (`scripts/view.gd:340-353`) | sparks on dunk and block | 8 of the 34 event kinds the sim emits have a sound (`view.gd:335-365`, `scripts/arena.gd:275-278`); no dribble, release, swish, catch, rebound, landing | onlookers hop without sound; `cheer` tone | "+2" and a tone at -10 dB | text only, 600 frames (`view.gd:364-365`) |
| bumper-kart football | drive, boost, jump, flip, bump | none | bump 0.15, demo 0.3, goal 0.3, only when the player is in it (`scripts/view/view.gd:200-202`, `:220`) | sparks, debris, smoke, confetti; squash on landing | no engine, no boost, no jump or landing; a bump is two tones (`view.gd:190-191`) | `horn` + `cheer` tones | horn, cheer, confetti | none (`scripts/main.gd:425-427`) |
| biplane duel | guns, boost, roll, loop | none | hit 0.25, kill 0.4 (`scripts/main.gd:309`, `:335`) | sparks, flame, smoke, wing trails | the engine is a 400 ms tone started every 9 frames (`main.gd:243-244`); guns are an 880 Hz beep on every second shot (`:254-255`) | none | n/a | none (`main.gd:440-447`) |
| parkour | run, jump, slide, swing | none | none | none | none: the manifest declares neither `audio` nor `vfx` (`engine/packs/parkour/pack.json`) | none | none | none |
| duel (not in the exe's lists) | as shield wall | as shield wall | light hits shake 0.06 (`engine/packs/duel/scripts/show.gd:293`) | same | same single tone (`show.gd:292`, `:306`, `:315`, `:322`); a drum made of hit tones (`scripts/arena.gd:82`) | same | n/a | tone |
| hockey (old house game) | shoot, pass, check | `TLHit` | by closing speed (`scripts/fun/fun.gd:143`) | bursts and squash at hits | tones | tone | tone | tone |

Press to first answer: the six games of 29 Nov answer keys in 1 frame by their own gyms
(`docs/shifts/2026-11-29-night/VERDICT.md:13-17`; robot soccer's bound is 3 frames, `engine/packs/robot_soccer/data/gym_rows.json:3`).
Those gyms read the simulation. Nothing measures the frame a sound, a pose or an effect answered.

The old hockey's fun layer (bursts, rings, squash at hits) is what `docs/research/hockey-teardown/RULINGS.md:73-74`
marks as breaking R-0069 and R-0070. Do not copy it into any game.

### F4. Against the repo's own feel spec, the non-rink games are miscalibrated in four ways (read)
- **A whiff has no sound.** Spec: "A miss plays its full recovery, makes its own sound" (`docs/GAME-QUALITY.md:59-60`).
  `engine/packs/duel/scripts/show.gd:377-379` and its copy in shield wall only print a first-round cue.
- **Light hits shake and burst.** Spec: "A light hit does not shake; a knock-down does" (`GAME-QUALITY.md:71-72`), slop
  id `juice_on_everything` (`:155`). `duel/scripts/show.gd:291-293`: sparks and `shake(0.06, 8)` on every light hit.
- **Different outcomes sound the same.** Hit, blocked, parry and clash play one preset at -6 to +6 dB (F3). A block
  that sounds like a hit cannot be read by ear.
- **Events exist and nothing answers them.** Half-court emits `shot`, `catch`, `pass`, `rebound`, `land`, `takeoff`,
  `whiff`, `steal_miss`, `tip`, `miss` (`engine/packs/half_court/scripts/sim_base.gd:117` and its callers) with no
  sound; karts emit `jump`, `double`, `dodge`, `land`, `pad`, `car_wall`, `countdown`, `respawn`, `match_over` with
  no sound (`engine/packs/bumper_kart_football/scripts/main.gd`, the `events.append` sites).
- Checklist item 24 asks for "3 of hit pause, shake, particle, sound, number pop" on every hit or score
  (`GAME-QUALITY.md:303`) and is marked [C]: a critic's eye on strips. Sound cannot be seen on a strip.

### F5. Robot soccer's commentator speaks hockey under robot-soccer captions (read; not heard)
- `engine/packs/robot_soccer/scripts/hud/captions.gd:584` rewrites the shown line with the skin's 44 word swaps and its
  team names (`data/skin.json`: "puck" to "ball", "Blue" to "Bolts").
- `scripts/hud/hud.gd:168` hands only the line's id on; `scripts/main.gd:315-316` gives it to the core's sound;
  `engine/cores/rink/audio/rink_audio.gd:158-169` plays thirdjam's recording of that id.
- Of the 415 voiced lines, 31 contain "puck", 61 a team colour and 68 an ice word (counts over
  `engine/packs/hokej/scripts/hud/commentary_lines.gd`). The same holds for any future skin with other team names.
- `rink_audio.gd:89-90`, `:277-299`: the ice-skate stride and noise loops always follow the human, a robot too.

### F6. Shake is given in metres at the lens, so one number is a different shake in every game (read; arithmetic mine)
- `engine/kernel/api/tl_cameras.gd:215-226`, `:267-273`: `amount` offsets `h_offset` / `v_offset` in metres.
- Share of the frame height at the play camera's subject, computed from each game's tuning file:

| Game | Camera (source) | Event | Metres | Share of frame height |
|---|---|---|---|---|
| half-court | 11.9 m away, fov 52 (`data/tuning.json` `camera`) | dunk | 0.14 | 1.2 % |
| duel | about 6.0 m at a 2 m gap, fov 50 (`data/tuning.json` `camera`) | heavy hit / wall splat | 0.14 / 0.26 | 2.5 % / 4.7 % |
| shield wall | about 7.0 m at a 2 m gap, fov 50 | heavy hit | 0.14 | 2.2 % |
| bumper karts | 8.9 m, fov 90 horizontal (`data/tuning.json` `camera`, `units.m_per_uu` 0.016) | bump / goal | 0.15 / 0.3 | 1.5 % / 3.0 % |

- The signature moment of half-court (a dunk) shakes half as much as a duel's ordinary heavy. The handbook's
  "0.05 a tap, 0.3 a crash" (`GAME-QUALITY.md:71`) carries no distance, so an LLM builder cannot get it right.

### F7. A body between the lens and the player hides the play, in three games (read: the verdict; the cure is unbuilt)
- `docs/shifts/2026-11-29-night/VERDICT.md`: shield wall "a raider can block the camera"; karts "the camera goes
  behind the boards"; robot soccer "loses you for about 1 s in corners"; next-shift item 3 "one shared camera rule".
- `engine/kernel/feel/occluder_fade.gd:85` skips every `CharacterBody3D`: the K8 fade handles scenery only. Karts do
  not turn it on at all (no `fade_occluders` call under `engine/packs/bumper_kart_football`).
- R-0064 ("no correction the player did not cause", `RULINGS.md:43`) rules out pulling the camera in. A fade moves
  nothing.

### F8. There is no instrument for feedback; the pipeline trusts a builder's own line (read)
- `foreman/src/juicepass.ts:97-111` reads the builder's `JUICE:` checklist line to decide what was skipped.
  `docs/GAME-QUALITY.md:479-480`: "The bot's figures are claims".
- The kernel records sound calls (`ctx.audio_events`, the last 200: `tl_audio.gd:40`) and nothing else. Shake, bursts,
  squash, trails and hit-stops leave no record. Only duel, hockey and shield wall bots report `moments`.

### F9. The audio files are outside the asset spine (read)
- `assets/manifest.json`: 40 entries, 38 `kit_part` and 2 `mesh`, 0 `audio`. `contracts/ASSETS.md:3` still says "no
  imported asset exists". The 736 `.ogg` files under `engine/cores/rink/audio/` carry no licence, provenance or hash
  row. Where thirdjam's source waves came from is not written in this repo (not verified).

### F10. No mix safety and no volume control (read)
- `engine/project.godot` has no audio section and no bus layout. `tl_audio_sound.gd:212-219` adds `TL_<channel>` buses
  at run time; nothing limits the master; `TLSound.channel_db` sets a bus shared by every pack of a world
  (`:221-223`).
- No file under `engine/boot`, `engine/ui` or `engine/kernel/dungeon` touches `AudioServer`: a player cannot turn
  the game down or off.
- `engine/kernel/runner/pack_life.gd:80` sets `ctx.headless` from the display only, and neither sound class reads
  `ctx.on_stage`: a game running off stage in a windowed world would play its unplaced sounds at full level
  (inferred; not verified in a world run).

### F11. The Home is silent (read)
- No sound call exists under `engine/kernel/world/`. The visitor has no footstep, the land no air. Left out this
  week (section 1, line 7); recorded so it is not rediscovered.

### F12. What is good and must not be broken (read)
- `TLHit` (`engine/kernel/api/tl_hit.gd`): hit-stop on both bodies, the six contacts of the duel playbook, the
  pushbox. Its hit-stop is simulation state and is hashed while it runs (`engine/kernel/feel/hit_state.gd:90-94`).
- `TLHit.swing_trail`, `TLBiped.play_clip` clocks, `ctx.cameras.fade_occluders`: drawing only, frame-counted.
- Hokej's camera equals thirdjam's rendered camera, and its hit-stop is a picture hold that the sound and the hall
  ignore (`engine/packs/hokej/scripts/main.gd:188-194`).
- The record: every sound call is written headless with its frame; bots and `world = alone` read counts
  (`engine/kernel/world/bench.gd:496`). `engine/seeds/seed_wall/scripts/main.gd:182` puts sound counts into its state.
  The record's order, names and 200-row window stay exactly as they are.
- `engine/kernel/proc/proc_sim.gd:258-260` reads `e["preset"]` of every record row. A `TLSound` row has `clip`
  instead: the process split would fail on a rink game. Not this plan's work; reported to area 06.

## 3. Targets and how they are measured

Law: a bot figure is quoted with its hand; fun is never claimed from a bot; time is physics frames at 60 Hz.
The instrument of T1 to T4 is the feedback ledger of WP-04-01, read by a new `tests/bot_feel.gd` in each game
(scripted scenes, no hand profile: it measures the game's answers, not a player). T5's instrument is WP-04-02.

| # | Target | Instrument | Baseline | Week's bar |
|---|---|---|---|---|
| T1 | Sound coverage: rows of the game's feel sheet (`data/feel.json`) answered by a sound within 2 frames | `bot_feel` metric `sound_rows` | by code reading: half-court 8 of 34 event kinds; karts 5 sounding events and 9 silent ones; shield wall no whiff, swing or step sound; win moment silent in 3 games (F3) | 100 % of the sheet in shield wall, half-court, karts |
| T2 | Distinct cues across contact outcomes | `bot_feel` metric `distinct_contact_cues` | shield wall 1 preset for 4 outcomes (F4) | one cue per outcome (4 of 4) |
| T3 | Reactivity: frames from a press to the first answer on any channel, and from an event to its sound | `TLFeel.first_answer` in `bot_feel` | simulation answer 1 frame (29 Nov gyms); sound: never measured | press 3 frames or less (`GAME-QUALITY.md:68-70`); event to sound 2 frames or less |
| T4 | Spec conformance: light contacts with a shake; whiffs with their own sound; whiffs with a burst or shake | `bot_feel` metrics `light_shakes`, `whiff_sounds`, `whiff_bursts` | every light hit shakes; 0 whiff sounds (F4) | 0; 100 %; 0 |
| T5 | Mix of a 60 s newcomer round, recorded | `engine/tools/audio/record.sh` + `mix.py` (WP-04-02) | hokej: median second -27.1 dB, peak -3.8 dB (F2); other games: none in the repo, measured on day 1 | peak at or under -1 dBFS; no live second under -50 dBFS; median second within 6 dB of hokej's; loudest tenth at least 5 dB over the median |
| T6 | Determinism: `state_hash` of smoke and of every manifest bot, before and after each package | `bash engine/tools/tl.sh smoke` / `bot` in two worktrees; gate steps `packs` and `world` | `world = alone` 15 of 15 (29 Nov verdict) | identical hashes; `world` 15 of 15 |
| T7 | A person's ear | the sound board (WP-04-04) and three games at the easy level | unheard | the owner marks each cue keep or kill; never claimed by a builder |

The ledger turns checklist item 24 into a counted figure for the first time. It does not make item 24 a pass: a row
of channels says feedback fired, not that it feels good.

## 4. Work packages

Common rules for every package:
- One worktree per package: `git worktree add .claude/worktrees/w04-<nn> -b w04-<nn> main`. Add a claim to
  `.claude/sessions.json` (exact files) and remove it at landing. Stage per file. Remove a worktree only with
  `node devx/bin/tl.mjs trees remove`.
- Godot: one windowed run at a time, through `bash docs/shifts/2026-11-29-night/tools/slot.sh 1 w04 -- <command>`
  (the owner's CPU rule). Headless runs go through a slot too. Never kill a process you did not start.
- No file over 600 lines (`engine/kernel/runner/lint.gd:8`, `tl arch` size-ratchet). `engine/packs/shield_wall/scripts/main.gd`
  is at 588, `half_court/scripts/view.gd` at 526, `bumper_kart_football/scripts/main.gd` at 551: game packages add a
  new small script and one-line calls, never growth in those files.
- A kernel package ends with a dated entry in `engine/JOURNAL.md`.
- Hash proof (T6) for a package that claims drawing only: run `bash engine/tools/tl.sh smoke --pack=<pack>` and every
  manifest bot of one pack per family (`engine/packs/shield_wall`, `half_court`, `hokej`, `engine/seeds/seed_wall`) in
  the package's worktree and in a worktree of `main`; the `state_hash` fields must be equal. Say the hashes in the report.

### WP-04-01: the feedback ledger (`TLFeel`)
- **Goal.** Every feedback call a pack makes is one row with its frame, readable by a bot, headless too.
- **Why.** F8, F4, T1 to T4.
- **Files and symbols.**
  - new `engine/kernel/api/tl_feel.gd`, `class_name TLFeel extends RefCounted`, static:
    `rows(from_frame = 0, to_frame = -1) -> Array` of `[frame, channel, name, amount]`;
    `answers(frame, window = 2) -> Dictionary` (channel to count of rows in `frame .. frame + window`);
    `first_answer(frame, max_wait = 12) -> int` (frames to the first row at or after `frame`, -1 none);
    `count(channel, name = "") -> int`;
    `note(channel, name = "", amount = 0.0)` for feedback only the pack knows (channels `word`, `hold`, `lens`);
    `const CHANNELS` = `sound`, `loop`, `voice`, `stop`, `shake`, `burst`, `squash`, `trail`, `word`, `hold`, `lens`;
    `const MAX_ROWS = 20000`; a kernel door `_row(ctx, channel, name, amount)`.
  - `engine/kernel/api/tl_context.gd`: `var feel_rows: Array = []` beside `audio_events` (line 41).
  - one `_row` call each in: `tl_audio.gd` `_play` (after the record, line 94; channel `sound`, the preset, the dB);
    `tl_audio_sound.gd` `_record` (lines 153-163: `play` to `sound`, `loop` to `loop`, `say` to `voice`; `stop` is not
    a row); `tl_cameras.gd` `shake` (line 218; amount in metres; every call, also one a stronger shake overrides);
    `tl_vfx.gd` `_make` (`burst`, the preset), `squash`, `trail`; `tl_hit.gd` `impact` (line 80; `stop`, the frames set).
  - `engine/kernel/runner/manifest.gd:7`: `KERNEL_API` 1.31 to 1.32. `engine/kernel/API.md`: a new section 30.
    Then `node devx/bin/tl.mjs arch --index` (regenerates `docs/generated/API-INDEX.md` and `API-V1.json`).
  - new example pack `engine/kernel/examples/ex_feel_ledger/` (`pack.json`, `scripts/main.gd`, `tests/bot_ledger.gd`)
    and block `engine/tools/selftest.d/721-feel-ledger.sh` (take the next free number if 721 is gone).
- **Approach.** Rows are plain arrays appended to `ctx.feel_rows`, dropped silently past `MAX_ROWS`. The context is
  `TLContext.of(node)` where a node is at hand (cameras, a biped), else `TLContext.current`; with neither, no row (a
  kernel tool). The example fires one of each channel at fixed frames; its bot asserts the rows, `answers` and
  `first_answer`, and that a second run gives the same rows.
- **Not to do.** No row in `_pack_state` or anything hashed. No change to `TLAudio.events`, its keys or `MAX_EVENTS`.
  No row for `set_loop` (a game calls it every frame). No report key in the runner (`contracts/RUNNER.md` is the
  Director's): a bot puts what it wants into its own `metrics`.
- **Red first.** Write `tests/bot_ledger.gd` and the block before `tl_feel.gd`: the bot run ends in a script error
  ("TLFeel" not declared), `FAIL feel.ledger_bot`.
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh feel.ledger     # PASS feel.ledger_lint, PASS feel.ledger_bot, PASS feel.ledger_invariants
  bash engine/tools/selftest.sh feel.lab        # the 4 PASS lines of block 712, "case_count":12 and "contact_count":13 unchanged
  node devx/bin/tl.mjs arch                     # PASS api-v1, PASS api-index-fresh
  node devx/bin/tl.mjs check --tier fast        # 5/5 PASS
  ```
  plus the hash proof.
- **Size** M. **Depends on** nothing. **Risk.** A row append on every call costs time in the hot path of the old
  hockey, whose `invariants.many_budget` sits on its 1.0 ms budget (1.059 ms on 29 Nov): read that figure before and
  after; if it moves, make the append conditional on a pack that declares a `bot_feel` test or on `TL_FEEL=1`.
  **Rollback.** Revert the commit; no pack depends on it until WP-04-05.
- **Context.** kernel: "`engine/tools/selftest.sh` stays green; API additions update `engine/kernel/API.md`;
  `engine/JOURNAL.md` is the engine's history".

### WP-04-02: the ear instrument (record a round, read its mix)
- **Goal.** One command records a pack's sound for N frames of a bot, one prints its mix figures; a baseline table
  for seven games exists before any sound changes.
- **Why.** T5; F2 has the only figure in the repo.
- **Files.** New `engine/tools/audio/record.sh <pack dir> <out.wav> [frames=3600] [test] [seed=1]`: the body of
  `engine/tools/arena/record_ours.sh` with the pack as an argument (its line 14 hard-codes `packs/hokej`), a 480x270
  window at `--position 0,1440`, `--fixed-fps 60 --write-movie`, ffmpeg to 16-bit wav, the avi deleted, the window lock
  of `engine/tools/view.sh:31-49`; with `KEEP_MP4=1` it records at 1280x720 and also writes `<out>.mp4` with picture
  and sound (for the owner's before and after clips). New `engine/tools/audio/mix.py <wav> [--json]`: median second RMS, loudest and
  quietest tenth, whole-file RMS, peak, the share of seconds under -50 dBFS, three bands; reuse the functions of
  `engine/tools/arena/loudness.py` by import (`py`, numpy 2.5.4 is installed). New
  `docs/reports/FEEL-AUDIO-BASELINE.md`, then `node devx/bin/tl.mjs arch --index` (rule `reports-index-fresh`).
- **Approach.** Record 3600 frames of the bot that plays a whole newcomer round in each of: hokej
  (`tests/bot_match_hand.gd`), robot soccer, arsenal hockey, half-court (`tests/bot_playtest_newcomer.gd`), bumper
  karts (`tests/bot_first_match.gd`), shield wall and biplane duel (pick the manifest bot that plays a round and name
  it in the table). One recording at a time, through a slot. Write the seven rows with the command that made each.
- **Not to do.** No gate step (a windowed recording does not belong in the gate). No normalising, no gain: the wav is
  what the engine put out. Do not keep wav or avi files in the repo (`captures/` and `*.avi` are ignored; write under
  `.tl/audio/`).
- **Acceptance.**
  ```
  bash docs/shifts/2026-11-29-night/tools/slot.sh 1 w04 -- bash engine/tools/audio/record.sh engine/packs/hokej .tl/audio/hokej.wav 3600
  py engine/tools/audio/mix.py .tl/audio/hokej.wav     # one line; median second within 2 dB of -27.1, peak under 0
  node devx/bin/tl.mjs arch                              # PASS reports-index-fresh
  ```
  The hokej row reproducing K6's figure within 2 dB is the instrument's own proof.
- **Red first.** Not applicable (a new instrument); its proof is the reproduction above.
- **Size** M. **Depends on** nothing; runs beside WP-04-01. **Risk.** The movie writer needs a window and the GPU;
  under load a run is slow, never wrong (fixed 60 fps). **Rollback.** Delete the two files.
- **Context.** engine-tools: "usage headers agree with verbs.json (`tl arch` verbs-contract); `tl check --tier full`".
  docs: "docs in the same commit; `docs/generated/**` only from its generator".

### WP-04-03: the sound bank behind `TLAudio`
- **Goal.** `TLAudio.play(&"hit_metal", ...)` and every other existing call plays a real sound with takes, pitch
  variation and a voice limit, on the `sfx` or `crowd` bus, behind a limiter; a pack can hold a loop by cue name.
  With no file loadable it plays today's tone. The record is byte for byte what it was.
- **Why.** F1, F10. This is the package that improves six house games, the seeds and every future pack with no pack
  edit.
- **Files and symbols.**
  - new `engine/kernel/data/sounds.json`: `{"_about", "cues": {<name>: {"channel", "takes": [{"file", "db"}],
    "tiers"?: {"soft": [...], "mid": [...], "hard": [...]}, "pitch": [low, high] (semitones), "gap" (frames between two
    starts of this cue in one pack), "voices" (players of this cue alive at once), "db", "unit_size", "loop"?: true,
    "synth"?: {recipe}, "source", "license", "heard": false}}}`. Unknown keys are errors (log once, the cue falls back).
    Follow the header convention of `engine/kernel/data/materials.json`; no `schema` string (rule `schema-versions`
    would need a contracts line).
  - new folder `engine/kernel/audio/` for the bank's `.ogg` files (content comes in WP-04-04; this package ships
    three files to prove the path).
  - new `engine/kernel/feel/sound_bank.gd` (internal, no `class_name`, preloaded as `hit_state.gd` is): loads and
    checks the table once, resolves a cue to a stream, a gain and a pitch, builds synth streams (the body of
    `tl_audio.gd:117-139` moves here and gains: several partials, a pitch slide, a band for the noise, a seamless
    loop of whole cycles).
  - `engine/kernel/api/tl_audio.gd`: `play(preset, position = null, volume_db = 0.0, opts = {})` with `opts` keys
    `strength` (0..1: picks a tier and scales the gain), `pitch`; new `loop(name, cue, opts = {})`,
    `set_loop(name, opts)`, `stop_loop(name, fade_frames = 0)`, `cues() -> PackedStringArray`,
    `user_db(channel, db)` (a static gain added to that channel's bus in every pack: the hook a settings menu calls).
    `PRESETS` stays: it is each old name's fallback recipe. `contact()` (line 74) passes its impulse as `strength`.
  - `engine/kernel/api/tl_audio_sound.gd`: `TLSoundNode` gains `play_cue(...)` with the per-cue gap and voice count,
    and remembers the last take of each cue (never the same take twice running when a cue has two or more);
    `_bus()` adds an `AudioEffectHardLimiter` (ceiling -1 dB) to `Master` the first time, named so it is added once;
    `_apply_channel` adds the user gain. Players of both classes live under the pack's one sound node, so a paused
    pack pauses all of them.
  - `engine/kernel/API.md` sections 13 and 28; `KERNEL_API` 1.33 (or folded into 1.32 if WP-04-01 has not landed);
    `node devx/bin/tl.mjs arch --index`.
  - new block `engine/tools/selftest.d/722-sound-bank.sh` with a headless case script
    `engine/kernel/feel/sound_bank_case.gd` in the manner of `engine/kernel/feel/clip_clock_case.gd`.
- **Decisions already made.**
  - The take and the pitch come from `hash([ctx.frame, cue, calls of this cue this frame])`, as
    `rink_audio.gd:239` does. Never `ctx.rng`.
  - A call inside a cue's gap, or over its voice count, is recorded (record and ledger) and not played.
  - Unplaced one-shots and loops of a pack with `ctx.on_stage == false` are recorded and not played (F10).
  - Files are loaded with `load()` like the rink's (they export with the game). A file that does not load (a checkout
    not yet imported) logs once and falls back to the synth recipe: a fresh worktree still sounds.
  - Channel by cue: crowd cues (`cheer`) on `crowd`, everything else `sfx`.
- **Not to do.** No change to the order, keys or count of `ctx.audio_events` rows. No path argument on `TLAudio`
  (a pack names cues, never files). No `.tres` bus layout. No new capability. Do not touch `TLSound`'s path rule or
  `rink_audio.gd`. Do not let a pack file reach `res://kernel/audio/`.
- **Red first.** The case script first: it asks for two takes of one cue on two frames and expects two different
  streams, a play inside the gap to leave a record row and no player, a loop to answer `set_loop`, an unknown key to
  fail the table. On `main` it fails at the first line (no `sound_bank.gd`).
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh sound.bank          # PASS sound.bank_table, PASS sound.bank_takes, PASS sound.bank_gap, PASS sound.bank_loop, PASS sound.bank_fallback, PASS sound.bank_record
  bash engine/tools/selftest.sh core.rink.audio     # the 5 PASS lines of block 841 unchanged
  bash engine/tools/selftest.sh core.rink.booth     # block 842 unchanged (duck, pause)
  bash engine/tools/seeds.sh                        # every seed passes all verbs (seed_wall reads sound counts in its state)
  node devx/bin/tl.mjs arch && node devx/bin/tl.mjs check --tier fast
  ```
  `sound.bank_record`: the record of `engine/seeds/seed_wall`'s bot is the same list of `{frame, preset}` on `main`
  and on the branch. Plus the hash proof.
- **Size** L. **Depends on** WP-04-01 (both edit the two sound files; land 01 first, then rebase). **Risk.**
  `AudioEffectHardLimiter` was not checked in 4.7.2 by this planner: if absent use `AudioEffectLimiter`. A limiter on
  `Master` also shapes hokej's mix: re-record hokej with WP-04-02 and keep its median second within 1 dB of the
  baseline, or leave the limiter out. **Rollback.** Empty `cues` in `sounds.json`: every call falls back to its tone.
- **Context.** kernel (rule as in WP-04-01).

### WP-04-04: the bank's first content, and the sound board
- **Goal.** A cue for every old preset name and for the new moments of the three games, each row with its source;
  and a pack the owner opens to hear every cue with one key each.
- **Why.** F1, F3, T7. No builder can hear; this is where a person does.
- **Files.** `engine/kernel/data/sounds.json` (rows), `engine/kernel/audio/**` (files), new
  `engine/tools/audio/pick.py` (prints duration, attack time, spectral centroid and peak of an `.ogg` through ffmpeg
  and numpy), new example pack `engine/kernel/examples/ex_soundboard/` (a `TLHud` grid of cue names, a key per cue,
  1 / 2 / 3 for soft / mid / hard, a marker beside cues with `"heard": false`), a row in
  `engine/tools/selftest.d/722-sound-bank.sh` (`sound.board_smoke`).
- **Sources, in this order.**
  1. thirdjam's own renders, copied (not referenced) from `engine/cores/rink/audio/sfx/` into `engine/kernel/audio/`
     with the source file named in the row. They shipped in a game the owner played and accepted. Starting map, to be
     confirmed by `pick.py` figures, never by the file's name alone:

     | Cue | From event (`audio.json`) | Rule the file must meet |
     |---|---|---|
     | `impact_body` tiers soft / mid / hard, 3 takes each | `check` variant 0 at strengths 0.25 / 0.5 / 1.0, takes 0-2 | a transient under 10 ms |
     | `impact_big` | `knockdown` | longest of the body hits |
     | `impact_block` | `shot_blocked` or `board` variant 1 | low centroid, no ring |
     | `impact_parry` | `post` | a peak over 1.5 kHz ringing past 200 ms |
     | `whoosh_light`, `whoosh_heavy` | `deke` or `dash_start`; `mallet_swing`, `giant_sweep` | no transient: attack over 30 ms |
     | `bump`, `wall_crash` | `bump`; `board` variant 1 at strength 1.0 | |
     | `crowd_cheer` (3 takes), `crowd_groan`, `crowd_ooh`, `crowd_roar` | `goal` variant 0, `goal` variant 1, `save`, `win` | |
     | `bed_crowd` (loop) | `crowd/CRD_Bed_b_lp3000.ogg` | 9 s loop |
     | `sting_win`, `sting_lose`, `buzzer`, `tick` | `win`, `lose`, `period_end`, `clock` | |
     | `ui_ok`, `ui_take`, `power_on`, `power_off`, `boost`, `cannon` | `signal`, `pickup_take`, `effect_start`, `effect_end`, `boost_take`, `cannon_fire` | |

     The 14 `hit_<material>` names map onto these by hardness (metal to `impact_parry`'s family, wood and plastic to
     `impact_block`'s, rubber to `bump`, the soft grounds to a soft `impact_body`), each keeping its tone as fallback.
  2. Synthesised in the kernel (the `synth` recipe of WP-04-03), for what thirdjam has no sound of: `engine_hum`
     (loop, an electric kart), `prop_drone` (loop, a biplane), `wind` (loop), `ball_bounce` (tiers), `net_swish`,
     `sneaker`, `step`, `gun`. Each is flagged `"heard": false`.
  3. Nothing from the network and nothing from a model this week (owner decision 3).
- **Not to do.** Do not edit or delete anything under `engine/cores/rink/audio/`. Do not claim any cue sounds right:
  the report lists figures and "unheard". Keep the added files under 2 MB in total (house estimate of the need: about
  60 files of 15 kB, the average of the rink's).
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh sound.            # PASS sound.bank_* and PASS sound.board_smoke
  bash engine/tools/tl.sh lint --pack=engine/kernel/examples/ex_soundboard    # "id":"lint.fence","ok":true, "bypasses":[]
  node -e "const t=require('./engine/kernel/data/sounds.json');const fs=require('fs');let bad=0;for(const [k,c] of Object.entries(t.cues))for(const x of [...(c.takes||[]),...Object.values(c.tiers||{}).flat()])if(!fs.existsSync('engine/kernel/audio/'+x.file)){bad++;console.log('missing',k,x.file)};console.log(bad?'FAIL':'PASS files',Object.keys(t.cues).length)"
  ```
  and a table in the report: cue, source, takes, duration, attack, centroid, heard.
- **Red first.** The node line above prints `FAIL` while a row names a file not yet copied.
- **Size** M. **Depends on** WP-04-03's table format (the rows can be drafted in parallel). **Risk.** A hockey hit
  on a basketball court may sound wrong; only the owner's ear tells. **Rollback.** Remove a cue's `takes`: it falls
  back to its tone or recipe.
- **Context.** kernel; engine-tools for `pick.py`.

### WP-04-05: shield wall answers to the ear (and its light hits stop shaking)
- **Goal.** Each contact outcome has its own sound scaled by force; a swing, a whiff, a roll and a fall are heard;
  the crowd is a bed that rises with the fight; a light hit no longer shakes; a bot holds all of it.
- **Why.** F3, F4, T1 to T4. Shield wall carries the duel's code and is in the exe.
- **Files.** New `engine/packs/shield_wall/scripts/sound.gd` (reads `data/feel.json`, one function `on_event(f, e)`
  and one `tick()`); new `data/feel.json` (the feel sheet: per event kind its class, cue, strength rule, and the
  shake share for WP-04-09); one call added in `scripts/show.gd` `on_event` (line 340 on) and one in `tick` (line 148); the
  `TLAudio.play` lines of `show.gd:355`, `:371`, `:380`, `:388`, `:394`, `:402` and the light-hit shake of `:356`
  removed in favour of the sheet; `TLFeel.note(&"word", text)` in `show.gd` `banner()`; new `tests/bot_feel.gd`;
  `pack.json` `tests` and version; `README.md` (a "What you hear" table).
- **The sheet (classes are the law, cues are the start).**

  | Event (`show.gd`) | Class | Sound | Other channels |
  |---|---|---|---|
  | `windup` light / heavy / bash | press | `whoosh_light` / `whoosh_heavy` at the wind-up's release frame | trail (exists) |
  | `whiff` | whiff | the whoosh only, plus `step` | none: no burst, no shake, no stop |
  | `hit` light | light | `impact_body` soft or mid by damage | stop (exists), one small burst, **no shake** |
  | `hit` heavy, counter, finisher | big | `impact_body` hard or `impact_big` | stop, shake, burst, word |
  | `blocked` | light | `impact_block` | stop, no shake |
  | `parry` | big | `impact_parry` | stop, flash, word |
  | `clash` | big | `impact_parry` + `impact_block` | stop, shake, word |
  | `guardbreak`, `splat` | big | `bump`; `wall_crash` + `crowd_ooh` | as now |
  | `evade`, a fall, a get-up | light | `whoosh_light`; `impact_body` soft | dust (exists) |
  | KO, `star`, a won level | win | `crowd_roar`, `sting_win` or `sting_lose` | KO camera (exists) |
  | always | bed | `bed_crowd` loop on `crowd`, its level following `g.crowd_level` over 30 frames | |

- **Approach.** `sound.gd` is data-driven: `feel.json` maps kind to cue and class; the strength is the hit's damage
  over the heaviest move's. `bot_feel.gd` plays the existing contact drills (`tests/bot_contact_*.gd` show how each
  outcome is staged; reuse `tests/support/`), records `[frame, kind]` from the same event list `show.on_event` gets,
  and asserts each row's class law with `TLFeel.answers(frame, 2)`; it reports `sound_rows`, `distinct_contact_cues`,
  `light_shakes`, `whiff_sounds`, `whiff_bursts`, `event_to_sound_max_f`.
- **Not to do.** No change to `scripts/contact.gd`, `fighter.gd`, `brain.gd` or any number in `data/contacts.json`
  (rules are area 01's). No new burst on a figure. No HUD change beyond the one `note` line. Do not grow `main.gd`.
  The duel gets the same `sound.gd` only if a spare hour remains (it is not in the exe's lists).
- **Red first.** Land `tests/bot_feel.gd` and `data/feel.json` first, on the unchanged game: it must report
  `whiff_sounds 0`, `distinct_contact_cues 1`, `light_shakes` equal to the light hits, `ok false`. Keep that report.
- **Acceptance.**
  ```
  bash engine/tools/tl.sh bot --pack=engine/packs/shield_wall --test=tests/bot_feel.gd    # "ok":true,"outcome":"passed"; metrics distinct_contact_cues 4, light_shakes 0, whiff_bursts 0, sound_rows = rows
  bash engine/tools/tl.sh invariants --pack=engine/packs/shield_wall                      # "id":"invariants.bot_deterministic","ok":true
  node devx/bin/tl.mjs check --tier full --only packs                                      # found = completed, shield_wall all verbs
  ```
  plus the hash proof on every manifest bot of shield wall, and a 60 s recording with WP-04-02 against T5.
- **Size** M. **Depends on** WP-04-01, 03, 04. **Risk.** The crowd bed's level is taste; it is one number in
  `feel.json`. **Rollback.** Remove the two calls in `show.gd`; the old lines come back with the revert.
- **Context.** packs: "every house game passes all verbs (`tl check --tier full --only packs`); `engine/packs/README.md`".

### WP-04-06: half-court answers to the ear
- **Goal.** The ball is heard (dribble, pass, catch, rim, backboard, net), the release of a shot is heard, a make, a
  miss and the end of the match are moments, and the street has a bed.
- **Why.** F3 (8 of 34 kinds; the win is text only), T1, T3, T5.
- **Files.** New `engine/packs/half_court/scripts/sound.gd` and `data/feel.json`; one call in `scripts/view.gd`
  `_rim_and_events` (line 325) replacing the `TLAudio` lines of `:342-359`; the squeak of `scripts/arena.gd:237` moves
  to the `sneaker` cue and the cheer of `:278` to `crowd_cheer`; `TLFeel.note(&"word", ...)` in `view.gd` `_say`
  (line 377); new `tests/bot_feel.gd`; `pack.json`; `README.md`.
- **The sheet.**

  | Sim event | Class | Sound |
  |---|---|---|
  | a dribble bounce (from the ball's height in the view: the frame it meets the floor) | bed | `ball_bounce` by speed, gap 6 frames |
  | `shot`, `pass`, `fake` | press | `whoosh_light`; a shot let go inside the perfect window also `ui_ok` |
  | `catch`, `pickup`, `rebound`, `tip` | light | `ball_bounce` soft |
  | `rim`, a backboard touch | light | `impact_parry` soft (rim), `impact_block` (board) |
  | `make` | score | `net_swish` + `crowd_cheer` by points; a dunk adds `impact_big` and the shake |
  | `miss` | light | `crowd_groan` soft (the onlookers already lean, `arena.gd:282-283`) |
  | `block`, `steal`, `intercept`, `strip` | big | `impact_block` / `whoosh_light` + `crowd_ooh` |
  | `shove`, `bump` | light / big by force | `bump` |
  | `takeoff`, `land` | light | `sneaker`, `step` |
  | `whiff`, `steal_miss` | whiff | `whoosh_light` only |
  | `shot_clock` last 5 s, `sudden` | cue | `tick` once a second; `buzzer` at zero |
  | `match_end` | win | `buzzer`, then `sting_win` or `sting_lose` + `crowd_roar` |
  | always | bed | `bed_crowd` at a low level, lifted for `spring_window_f` after a cheer (`data/arena.json` `audio`) |

- **Approach.** As WP-04-05. `bot_feel.gd` drives `tests/bot_ball_scenes.gd`'s and `bot_contact_timelines.gd`'s
  scenes through `tests/support/` and reads `sim.events`. The perfect-release cue is the sound of information the
  player already has on screen; it changes no rule.
- **Not to do.** Nothing in `scripts/sim*.gd` or `brain.gd`. No new HUD element. No presentation hold here this week
  (a hold on a broadcast camera is decision 7's second half; build it only if the owner says yes).
- **Red first.** `bot_feel` on the unchanged game: `sound_rows` 8 of the sheet's rows, `ok false`.
- **Acceptance.** As WP-04-05 with `--pack=engine/packs/half_court`; metrics `sound_rows` = rows,
  `whiff_bursts 0`, `event_to_sound_max_f` 2 or less; hash proof on the six manifest bots; a recording against T5.
- **Size** M. **Depends on** WP-04-01, 03, 04. Runs beside WP-04-05 (other pack). **Risk.** `ball_bounce` and
  `net_swish` are synthesised and unheard: if the owner kills them the rows fall back to silence, not to a tone
  (set `"takes": []` and no fallback for these two). **Rollback.** As WP-04-05.
- **Context.** packs.

### WP-04-07: bumper-kart football answers to the ear and to the bump
- **Goal.** The kart has an engine that follows speed, the boost and the jump are heard, a bump and a ball touch
  sound by their force, a goal and the final whistle are moments, a big bump holds the picture a beat.
- **Why.** F3 (no engine, 9 silent events, a silent end), T1, T3, T5; R-0064 point 5: "the game holds the hit a beat".
- **Files.** New `engine/packs/bumper_kart_football/scripts/view/sound.gd` and `data/feel.json`; calls from
  `scripts/view/view.gd` `contact` (line 186), `touch` (205), `goal` (214), `tick` (223) replacing its `TLAudio` lines;
  the `TLAudio` lines of `scripts/main.gd:274`, `:419-420`, `:495` move behind the sheet (events `kickoff`, `goal`,
  an empty tank); `data/tuning.json` gains `feel` (`hold_bump_f`, `hold_demo_f`, `hold_goal_f`); new
  `tests/bot_feel.gd`; `pack.json`; `README.md`.
- **The sheet.** Loops: `engine_hum` on the player's kart, pitch 0.7 to 1.6 and level by speed over top speed,
  set every frame with `TLAudio.set_loop`; a second voice at -12 dB for the nearest rival. Events: `countdown` to
  `tick`, `kickoff` to `buzzer`; boost on to `boost` and the loop's pitch +0.2 while it burns; `jump`, `double`,
  `dodge` to `whoosh_light`; `land` to `impact_body` soft by fall speed; `pad` to `ui_take`; `car_wall` to
  `impact_block` by speed; a contact to `bump` (mid) or `impact_big` + `wall_crash` (demo) by the event's closing
  speed; a ball touch to `ball_bounce` by `t["speed"]` (soft under 10 m/s, hard over 25 as `view.gd:207` has it);
  `goal` to `buzzer` + `crowd_cheer` (the scoring side is the player's) or `crowd_groan`; `match_over` to
  `sting_win` or `sting_lose` + `crowd_roar`; `bed_crowd` on the pier at a low level.
- **The hold.** In `view.gd`: a counter set from `tuning.feel` on a bump with the player in it (3 frames), a demo
  (5), a goal (6); while it runs `tick` does not move poses or the camera, sound goes on; when it ends the picture is
  the simulation's present frame. `TLFeel.note(&"hold", kind, frames)`. Nothing in `scripts/sim/` knows. A value of
  0 turns it off.
- **Not to do.** Nothing in `scripts/sim/`, `scripts/bot/`. No change to the camera's follow numbers. No shake on a
  ball touch.
- **Red first.** `bot_feel` on the unchanged game: no `loop` row, `sound_rows` 5, `ok false`.
- **Acceptance.** As WP-04-05 with `--pack=engine/packs/bumper_kart_football`; `bot_feel` also asserts a `loop` row
  from frame 1, a `hold` row on a staged demo and none on a ball touch; hash proof on the eight manifest bots (the
  hold must leave every hash equal); a recording against T5.
- **Size** M. **Depends on** WP-04-01, 03, 04. **Risk.** `engine_hum` is unheard; a wrong engine is worse than
  none, so its level starts low (-18 dB) and is one number. A held picture on a fast kart can read as a stutter: the
  owner's hand decides (decision 7). **Rollback.** `hold_*_f` 0; loop level to silent.
- **Context.** packs.

### WP-04-08: rink skins say what the caption says
- **Goal.** A commentary line whose words the skin changed is shown and not spoken; a skin can turn the ice-skate
  loop off.
- **Why.** F5.
- **Files.** `engine/cores/rink/audio/rink_audio.gd`: `booth()` (line 126) treats `said.has("line_reworded")` as
  `say()` treats a line with no voice (a `voice_none` row, the running line faded: lines 160-164); `begin(cart, opts = {})`
  (line 70) with `opts.skate` (default true) guarding the two skate loops (lines 89-90) and `_loops`' skate part
  (277-299). `engine/templates/rink_game/scripts/hud/captions.gd` `show()` (the template's twin of
  `engine/packs/robot_soccer/scripts/hud/captions.gd:583-586`): keep `reworded = shown_line != String(line["text"])`;
  `scripts/hud/hud.gd` (twin of `robot_soccer/scripts/hud/hud.gd:168`): `shown["line_reworded"] = true` when so;
  `scripts/main.gd`: `sound.begin(cart, {"skate": bool(view_cfg.get("skate_sound", true))})`. The same two `hud`
  edits, character for character, in the copies under `engine/packs/hokej`, `arsenal_hockey` and `robot_soccer`
  (a pack line equal to the base's line counts as the base's, so identical edits keep every pack's own-line count);
  the `begin` call sites are `engine/packs/hokej/scripts/main.gd:86`, `arsenal_hockey/scripts/main.gd:87` and
  `robot_soccer/scripts/main.gd:91`; `engine/packs/robot_soccer/data/view.json`: `"skate_sound": false`.
  `engine/cores/rink/audio/review/voice_none_case.gd` and `engine/tools/selftest.d/867-rink-voice-none.sh`: a case
  `rink.voice_reworded`.
- **Approach.** Hokej and arsenal keep "Blue" and "Orange" and no word swaps, so no line of theirs is reworded and
  their sound is unchanged: prove it with block 841's `match` and `tj` cases and 842's. Robot soccer loses the voice
  on the reworded share of its lines and keeps it on the rest. Once WP-04-03 has landed, robot soccer's `main.gd`
  may hold `TLAudio.loop(&"motor", &"engine_hum", ...)` by the human's speed in place of the skates (optional).
- **Not to do.** No new skin key (the skin's reader refuses unknown keys: `robot_soccer/scripts/hud/skin.gd:18`).
  Nothing in `engine/cores/rink/native/`. No change to which line the booth picks.
- **Red first.** The new case first: a reworded line leaves a `voice` row on `main`: `FAIL rink.voice_reworded`.
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh rink.voice          # PASS rink.voice_none, PASS rink.voice_none_window, PASS rink.voice_reworded
  bash engine/tools/selftest.sh core.rink.          # blocks 840-843 all PASS
  bash engine/tools/selftest.sh base.lines          # the same verdicts as on main before the edit (block 853 pins the base's line counts)
  node devx/bin/tl.mjs check --tier full --only packs
  ```
- **Size** S. **Depends on** nothing (the motor loop on WP-04-03). **Risk.** Four copies of two files must stay
  alike; diff them at the end. Block `853-base-lines.sh` pins the base's line counts (commit `2d0e6d89` re-pinned
  them on 30 Nov): change lines in place where possible, and if a pinned count moves, move the fixture in the same
  commit and say so. **Rollback.** The `line_reworded` key is the only switch.
- **Context.** cores: "`engine/tools/selftest.sh rink` stays green"; packs.

### WP-04-09: shake in screen terms
- **Goal.** A pack asks for a shake as a share of the frame height at its subject; the three games' shakes are that.
- **Why.** F6; T4's `light_shakes` needs a class, not a metre.
- **Files.** `engine/kernel/api/tl_cameras.gd`: new `shake_share(share, frames, at = null)`: metres =
  `share * 2 * d * tan(fov / 2)` with `d` the distance from the active view to `at` (a world point; default the
  view's subject from `subject_of`; with neither, 10 m), then the existing `shake`. The ledger row carries the share.
  `engine/kernel/API.md` section 12; `KERNEL_API` minor; `tl arch --index`. `docs/GAME-QUALITY.md:71-72`: the house
  numbers become "about 0.5 % a tap, 2.5 % a solid hit, 4.5 % a crash" (the duel's own shares, F6) with the call's
  name. The `shake` numbers in `feel.json` of the three games (WP-04-05 to 07) become shares. New block
  `engine/tools/selftest.d/723-shake-share.sh` on a kernel example (`ex_feel_ledger` grows one scene: two fixed views
  at 5 m and 15 m, the same share, offsets in the ratio 1 to 3).
- **Not to do.** `shake(amount, frames)` stays and keeps its meaning (packs and prompts use it). No change to the
  shake's pattern. Half-court's dunk rises to the solid-hit share only; nothing else gets louder.
- **Red first.** The block first: `FAIL shake.share` (no such method).
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh shake.              # PASS shake.share
  node devx/bin/tl.mjs arch                         # PASS api-v1, PASS api-index-fresh
  bash engine/tools/tl.sh bot --pack=engine/packs/half_court --test=tests/bot_feel.gd    # still "ok":true
  ```
- **Size** S. **Depends on** WP-04-01; edits `feel.json` of WP-04-05 to 07 (after them). **Risk.** The share is
  right at the subject's depth only; that is the depth a player watches. **Rollback.** Packs go back to metres.
- **Context.** kernel; docs; packs.

### WP-04-10: a body in front of the lens fades
- **Goal.** With one option, a figure or kart that stands between the play camera and its subjects fades instead of
  hiding them; shield wall and karts use it.
- **Why.** F7; the 29 Nov next-shift item 3.
- **Files.** `engine/kernel/feel/occluder_fade.gd`: option `bodies` (false) and `body_alpha` (0.35) in `OPTIONS`
  (line 11) and `configure`; in `_cast` (line 85) a `CharacterBody3D` or vehicle body that is not one of the subjects
  counts when `bodies` is on, and its meshes are gathered from its rig (`_gather` already skips other bodies).
  `engine/kernel/api/tl_cameras.gd` doc of `fade_occluders` (line 229); `engine/kernel/API.md` section 12.
  `engine/kernel/examples/ex_occluder_lab` gains a second test file (`tests/bot_body.gd`: a biped walks between
  the lens and the subject) and `engine/tools/selftest.d/714-occluder-lab.sh` a case `feel.occluder_body`; the lab's
  first bot and its pinned figures (`"pillar_samples":11`) stay as they are.
  `engine/packs/shield_wall/scripts/feel.gd:140`: `"bodies": true`. `engine/packs/bumper_kart_football/scripts/view/cam.gd`
  `setup`: `ctx.cameras.fade_occluders(true, {"view": &"play", "subjects": [player's visual, ball], "bodies": true})`
  with a `max_size` that lets the pier's boards fade if they are single parts (read `gen/pier/`; boards merged by a
  layout cannot fade one by one, `engine/kernel/API.md:605`).
- **Approach.** The fade is `GeometryInstance3D.transparency`, as now. Capture before and after stills of the lab
  and of one staged shield-wall frame with a raider between lens and player (`tl.sh capture`), and look at them: a
  toon outline that stays solid around a faded body is a fault to report to area 02, not to fix here.
- **Not to do.** No camera move, pull or lift (R-0064). No fade of the subjects. Nothing in the rink core's camera
  (its ask is the owner's, decision 6). Off by default: no other pack changes.
- **Red first.** The lab's new case first: a biped between lens and subject is not in `ctx.cameras.faded()` on `main`.
- **Acceptance.**
  ```
  bash engine/tools/selftest.sh feel.occluder       # PASS feel.occluder_lint, _smoke, _bot, _invariants (as on main) and PASS feel.occluder_body
  bash engine/tools/tl.sh invariants --pack=engine/packs/shield_wall
  bash engine/tools/tl.sh bot --pack=engine/packs/bumper_kart_football --test=tests/bot_camera.gd    # "ok":true
  ```
  plus the hash proof and the two stills in the report.
- **Size** M. **Depends on** nothing. **Risk.** Transparency on toon materials was not seen by this planner.
  **Rollback.** The option off in the two packs.
- **Context.** kernel; packs.

### WP-04-11: biplane duel answers to the ear (below the cut line)
- **Goal.** A held engine drone by speed and boost, guns that sound like guns, a hit on metal, a kill, a round and
  a match end, wind.
- **Why.** F3 (the engine is a tone restarted every 9 frames; two silent ends).
- **Files.** New `engine/packs/biplane_duel/scripts/sound.gd`, `data/feel.json`; `scripts/main.gd:243-244`,
  `:254-255`, `:297`, `:308`, `:334`, `:407` go behind it; `_emit("round_over")` and `("match_over")` (`:440-447`)
  get `sting_win` / `sting_lose`; new `tests/bot_feel.gd`; `pack.json`; `README.md`.
- **Sheet.** Loops `prop_drone` (pitch 0.8 to 1.4 by speed, +0.15 on boost) and `wind` (level by speed); the
  rival's drone placed at her plane at -9 dB. `gun` on every shot with gap 3 and pitch +/- 1 semitone;
  `impact_parry` soft on a hit; `cannon` + `impact_big` on a kill; `whoosh_heavy` on a roll and a loop.
- **Acceptance.** As WP-04-05 with `--pack=engine/packs/biplane_duel`; a `loop` row from frame 1; hash proof.
- **Size** S to M. **Depends on** WP-04-01, 03, 04. **Context.** packs.

### WP-04-12: the spec and the prompts say what now exists
- **Goal.** A builder (person or model) reading the handbook finds the calls and the laws this week added.
- **Files.** `engine/kernel/API.md` (checked whole after the kernel packages: sections 12, 13, 28, 30, and section
  17's "HUD and audio are stand-ins" line becomes true to the bank); `docs/GAME-QUALITY.md` section 2: the whiff line
  names a cue, the shake line names shares, a new line "Sound answers every verb within 2 frames; different outcomes
  sound different; a repeated cue has takes"; section 10 row 24: verify becomes "[B] `bot_feel` for the count, [H]
  for whether it feels good"; `engine/packs/README.md`: a line on `data/feel.json` and `tests/bot_feel.gd`;
  `docs/reports/FEEL-AUDIO.md`: the week's before and after tables (then `tl arch --index`).
- **Text handed to area 09** (not edited by this package): for `foreman/prompts/juice_pass.md` items 4 to 6, name
  `TLAudio.play(cue, position, db, {"strength": k})`, `TLAudio.loop`, `ctx.cameras.shake_share`, and
  `TLFeel.note(&"word" | &"hold" | &"lens", ...)`; and the offer that `juiceGaps` (`foreman/src/juicepass.ts:97`)
  can read a `bot_feel` metrics block instead of the builder's `JUICE:` line.
- **Acceptance.** `node devx/bin/tl.mjs arch` PASS (api-index-fresh, reports-index-fresh);
  `node devx/bin/tl.mjs check --tier fast` 5/5.
- **Size** S. **Depends on** all kernel packages. **Context.** kernel (`engine/*.md`), docs, packs.

### WP-04-13: integration and handoff (day 7)
- Merge order and the full gate are in section 5. Deliverables: the after table of T1 to T6 beside the baseline in
  `docs/reports/FEEL-AUDIO.md`; three 60 s clips with sound, one per game, before and after
  (`KEEP_MP4=1 bash engine/tools/audio/record.sh ...` of WP-04-02; write them under the shift's folder, not the
  repo root); the owner's ear card: "open `tl play` on `engine/kernel/examples/ex_soundboard`, press each key, say
  keep or kill; then play shield wall level 0, half-court ROOKIE, karts rookie for 5 minutes each"; an entry in
  `engine/JOURNAL.md`; the open items.

## 5. Day-by-day schedule

Each day ends with `node devx/bin/tl.mjs check --tier fast`, the filtered selftests of that day's packages, and one
`node devx/bin/tl.mjs check --tier full` on the merged tree before anything goes to `main` (CLAUDE.md). A package
lands only with its acceptance lines pasted in its report.

| Day | Serial | Parallel (own worktree) | End-of-day check |
|---|---|---|---|
| 1 | WP-04-01 (morning), then WP-04-03 starts on top of it | WP-04-02 all day | `feel.ledger` PASS; baseline table of 7 games written; hokej's row within 2 dB of K6's |
| 2 | WP-04-03 finishes; WP-04-04 on top of it | WP-04-08 (rink skins: no shared file) | `sound.` PASS; `core.rink.` PASS; seeds pass; the sound board opens |
| 3 | none | WP-04-05 (shield wall) and WP-04-06 (half-court) | both `bot_feel` red on `main`, green on the branch; hashes equal; `--only packs` |
| **cut line** | | | |
| 4 | none | WP-04-07 (karts) and WP-04-09 (shake share; edits `feel.json` after 05 / 06 land) | karts `bot_feel` green; `shake.share` PASS |
| 5 | none | WP-04-10 (occluder bodies) and WP-04-11 (biplane) | `occluder.body` PASS with stills; biplane `bot_feel` green |
| 6 | WP-04-12 (docs and spec) | re-record the seven games with WP-04-02; fix what T5 shows (levels only, in `feel.json` and `sounds.json`) | after table complete; T5 met or the miss said |
| 7 | WP-04-13: rebase, `tl check --tier full`, `export.sh check` by whoever owns the exe that day, the handoff | none | full tier green; `world` 15 of 15; clips and the ear card written |

Must be serial: WP-04-01 before WP-04-03 (both edit `tl_audio.gd` and `tl_audio_sound.gd`); WP-04-03 before
WP-04-04; 01, 03 and 04 before any game package; WP-04-09 after the game packages it edits. Kernel API versions:
one `KERNEL_API` step per landing, `tl arch --index` after each rebase.

**If only 3 days happen**, what ships: the ledger, the ear instrument and baseline, the sound bank with its first
content and the sound board, the rink skin fix, and two games (shield wall, half-court) fully sheeted and gated.
Bumper karts, biplane, duel, the old hockey and the seeds already play bank sounds at their old call sites. That is
the week's outcome at two thirds of its size.

## 6. Cross-area dependencies and collisions

- **01 game-design.** May retune verbs in the same packs. This plan touches no rule file; its edits in
  `show.gd` / `view.gd` are single call lines. If 01 adds or renames an event, its `data/feel.json` row is theirs to
  add and `bot_feel` will say when one is missing. The presentation hold (WP-04-07) is a feel decision 01 should know.
- **02 graphics.** `engine/style/tl_style_fx.gd` is not edited. A solid outline around a faded body (WP-04-10) and
  any burst look goes to 02.
- **03 animation-rigs.** Footsteps need the gait's foot-plant frame from `engine/rigs/tl_rig_biped.gd`; this plan
  uses `step` only on events (a fall, a landing) and asks 03 for a `foot_down` read-out for a later week. WP-04-10
  sets `transparency` on rig meshes: tell 03 before it lands.
- **05 bot-ai.** `bot_feel.gd` reuses each pack's `tests/support/` pilots read-only. No ladder cell changes: every
  package is hash-neutral, so ladders stand.
- **06 code-quality.** Selftest numbers 721 to 723 are taken here, and block 714 gains a case. `KERNEL_API` moves 1.31 to 1.32 and on: any
  other plan adding API must order its landing with this one. Latent fault for 06: `engine/kernel/proc/proc_sim.gd:258-260`
  reads `e["preset"]` from rows that a `TLSound` call writes without it.
- **07 performance.** New per-call work in `TLAudio` and a ledger append; the old hockey's `many_budget` is at its
  limit. Export size grows by the bank (bar: under 2 MB). Stream loading on first play is not measured: ask 07 for a
  hitch probe if a first hit stutters.
- **08 world-sandbox.** WP-04-03 stops unplaced sounds of off-stage packs. If the Home wants a game's crowd heard
  from the street, that is a placed sound and a design of 08's. The Home's own sound (F11) is left to a later week.
- **09 foreman-pipeline.** `foreman/prompts/juice_pass.md`, `builder.md` and `juicepass.ts` are theirs; the text and
  the offer are in WP-04-12. The API text reaches builders by itself (the Foreman pastes `engine/kernel/API.md`).
  `engine/templates/rink_game/**` is edited by WP-04-08 (three small edits): order with any base change of theirs.
- **10 designer-ux.** A volume and mute row in the exe's menus calls `TLAudio.user_db(channel, db)` (WP-04-03) and
  stores the value; the menu is theirs. The results card (`engine/kernel/dungeon/results_card.gd`) can play
  `sting_win` / `sting_lose`. `TLFeel.note(&"word", ...)` lines sit in the packs' banner functions that 10 may restyle.
- **Director (contracts).** `contracts/ASSETS.md` and the manifest do not know audio in `engine/` (decision 2).

## 7. Owner decisions needed

1. **May thirdjam's sounds be every game's bank?** They already ship in the exe through hokej, robot soccer and
   Arsenal. Recommendation: yes. Without an answer: yes; each row names its source file, so a "no" is a data edit.
2. **Audio and the asset contract.** 736 sound files (and this week's bank) live under `engine/` with no manifest
   row, licence or provenance; `contracts/ASSETS.md` puts imported files under `assets/<owner>/`. Recommendation:
   the Director amends ASSETS.md to allow an `origin` under `engine/**/audio/` and registers them, with the
   provenance of thirdjam's waves written down by whoever knows it. Without an answer: the bank's rows carry
   `source` and `license` in `sounds.json`, nothing is registered, the `assets` gate step is untouched.
3. **Other sources of sound.** CC0 packs from the network, or sounds made by a model (API cost). Recommendation:
   decide after the sound board: allow CC0 imports only for the cues you kill. Without an answer: thirdjam's renders
   and kernel synthesis only; synthesised cues are marked unheard.
4. **Music.** One 28.8 s loop exists. Recommendation: no new music this week; the three games get a crowd bed, the
   rink games keep theirs. Without an answer: that.
5. **A reworded commentary line: text only, or the hockey voice?** Recommendation: text only (robot soccer's
   commentator stops saying "puck" and "blue"). Without an answer: text only; one key reverses it.
6. **The shared camera rule of 29 Nov (your ask b).** Recommendation: the kernel fades a body that hides the player
   (WP-04-10), and never moves the camera for it (R-0064). The rink core's corner loss stays your ask a. Without an
   answer: WP-04-10 is built as an option and switched on in shield wall and karts.
7. **A held picture on a big bump in karts** (3 to 6 frames, sound going on, no rule touched), and later on a block
   or a dunk in half-court. Recommendation: on in karts, with the three numbers in `data/tuning.json`. Without an
   answer: on in karts, off in half-court.

The ear session (T7) is not a decision but the week's only acceptance that counts: 20 minutes on day 4 or day 7.

## 8. Risks, unknowns, and what was not evaluated

- **Nothing was heard.** This planner ran no engine and no sound. "Sounds the same", "sounds like a test" and every
  cue mapping are readings of code, tables and file names. Builders cannot hear either; the plan gives them figures
  and gives the owner the sound board.
- **thirdjam's hits are hockey hits.** Its `check` renders mix a hit wave with noise and a sine
  (`audio.json` `synth`); on a court or in a ring they may carry ice. `pick.py` cannot tell.
- **Synthesised cues are a guess** until heard: `engine_hum`, `prop_drone`, `ball_bounce`, `net_swish`, `gun`.
- **Not verified in a running world:** that off-stage packs sound today (F10); that a limiter on `Master` leaves
  hokej's mix within 1 dB; `AudioEffectHardLimiter` in Godot 4.7.2; transparency on toon rigs (WP-04-10); how the
  movie writer treats a `Dummy` audio driver flag set by other tools.
- **Import.** New `.ogg` files need Godot's import pass in each checkout (`bash engine/tools/tl.sh import`); until
  then the cue falls back to its tone. A builder who hears nothing new in a recording should import first.
- **The ledger counts, it does not judge.** Four channels on a hit can still feel wrong. T1 to T4 are floors.
- **Figures computed by this planner** (F6's shares, the word counts of F5) are arithmetic over read files, not
  measurements; WP-04-09's selftest and WP-04-08's case replace them with measured ones.
- **Not read:** `engine/packs/parkour/scripts/main.gd` beyond its camera lines, the old hockey's `fun` layer in
  full, `engine/style/tl_style_fx.gd` bodies, `engine/kernel/api/tl_orbit_cam.gd`, `tl_hud.gd`, the PROOF files of
  the juice-day lanes (J2b, JB-back, J2nd, N-newcomer; their REPORT summaries and the shift's VERDICT were read),
  every Foreman source but `juicepass.ts`, hokej's gym tests, and the Create versions of the games in the owner's
  menu (they are job output, not tracked packs; their BONK words, lens kicks and slow beats are not in
  `engine/packs`).
- **Not planned and worth a later week:** parkour's sound (it needs the `audio` capability and footfalls from area
  03), the Home's air and steps, music with a tempo a game can push (the duel's open need E5,
  `docs/shifts/2026-11-22-night/lanes/N2-duel/ENGINE-NEEDS.md:9`), placing the rink's one-shots in space, a crowd
  bed that follows the score in the rink games.
