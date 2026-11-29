# G-robot: Robot soccer to hockey parity (night of 29-30 Nov)

Tree `C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot` (branch d29-robot, from main; foreman built, class cache imported). Model: Opus.
Lane folder: `C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot/docs/shifts/2026-11-29-night/lanes/G-robot/` (STANDUP.md, PROOF-G-robot.md, clips/, stills/).
Your house game: `engine/packs/robot_soccer/`. Selftest blocks: 820-829.

- **The game now:** C:/Users/kazda/kiro/third-life/.tl/proof-games/n_robot_taught (v0.1.12, Create; sledgehammer on F, magnet yank on Q). Copy it from there; never change the original.
- **The reference to measure against:** Rocket League for the ball game; hokej for feel and contact.
- **Your start:** **Rebuild it as a cartridge on the rink core** (`engine/templates/rink_game`, `engine/cores/rink/CARTRIDGE.md`). This is direction 10's own test: "robot soccer is the second cartridge on hockey's core". The rink core carries hokej's measured quality: body law, bots, camera, controls. Your game is the cartridge (a football pitch, a ball for the puck, robots for skaters) plus a skin. Use the Create pack only for its ideas, its look and the hammer and magnet, which come back as cartridge abilities after the plain game stands. If the core cannot say something the game needs, write it down and ask the Director.

---

# Night rules (29-30 Nov 2026): hockey parity, or the project stops

**The owner, verbatim:** "all games are unplayable mess, we did not follow precisions and quality from hockey. Bugs are
preventing to interact in the games to achieve winning condition, provide quality gameplay with balanced reactivity from
key bindings to animation and reactions on them. ... the games are in so bad shape we would use this night trying overall
to improve and throw the project if not successful. We cannot develop sandbox where 0/6 games players would having poor
game design and bugs preventing any entertainment"

The owner chose: **by hand, hockey's method**, and the bar **hockey parity**. You are this game's engineer and designer.
No Create jobs tonight. Write down anything the editor would have to learn as `editor-finding:` lines in your PROOF.

## Read first (in `C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/`)
- `docs/shifts/2026-11-29-night/PLAN.md`: the stair and what parity means without a source game.
- `docs/design/DIRECTIONS.md`: the ten directions. 1, 2, 3, 4, 5, 6, 7 and 9 are your method.
- `docs/design/METHOD.md`: sections 8a (the measured behaviour sheet), 9 (reference teardown) and 12 (the playtest loop).
- `docs/design/HOCKEY-BALANCE.md` and `engine/packs/hokej/README.md` with `engine/packs/hokej/tests/`: how hockey's gym,
  hand and match tests are built. Copy their shape.
- `engine/kernel/api/tl_hand.gd` (the human-limited hands) and `node devx/bin/tl.mjs ladder` (the hand ladder).
- `CLAUDE.md`, `contracts/PACK.md`, `engine/kernel/API.md`, `engine/kits/KIT.md`.

## The stair (leave a step only when its exit is met; write each exit's evidence in PROOF)
0. **Teardown.**
   - Play the current game as a person, in a window, through the real keys. Use the exe or the engine window, with a key
     stream that presses as a newcomer does, and never a key the screen has not named.
   - List everything that stops a person from playing or winning: dead keys, keys whose answer is late or invisible,
     bodies stuck, the ball lost, a goal that can't be reached, a HUD that lies.
   - Pick a published reference game for the genre. Write its tempo map (6-10 ratios in the player's units: time to
     cross the arena against the wind-up of a hit, a chaser's gain against a poke's reach, and so on) and its verb list
     (each verb's cost, reward, window and answer). Mark every figure you could not source as [estimate].
1. **Gym:** one body, the game's camera, nothing else.
   - Every key answers within 3 frames with a visible pose or motion.
   - Speed, acceleration, turn and stop meet the tempo rows.
   - Visual tests run every frame and stay green: no foot under the ground, no body through a body, no limb that changes
     length, no pose that pops.
2. **The object** (the ball, puck, shell, shot or shield): pick-up, carry, release and contact, staged as scenes with
   expected results.
3. **Contact:** every hit's wind-up, impact and reaction (knockdown, get-up, tumble), with frame timelines written and
   held by tests.
4. **Bots:** they use every verb and answer it.
   - The hand ladder (idle, newcomer, regular, sharp, perfect) spreads results at every level.
   - A level is easy by the bots' clumsiness, never by their absence.
   - Quote every figure with the hand it was read through.
5. **Match:**
   - rules, a win condition a newcomer hand can reach, the HUD, the first 30 seconds;
   - the mechanic matrix by ablation: take each verb away and count what the hand loses; give a hand one verb and count
     what it wins;
   - a playtester run whose three worst things are small.

**Subtract before adding:** an ability that breaks the plain game is switched off (a data flag), not tuned. Bring the
juice back only on a plain game that stands.

## Where the game lives
- A tracked **house game** in your tree: `engine/packs/<folder>/`, a pack as `contracts/PACK.md` defines it, with its own
  `README.md` (how to play, keys, what it is) and `tests/bot_*.gd` for each step's exit (gym, object, contact, ladder,
  match).
- The gate's packs step runs it, as for hokej: `node devx/bin/tl.mjs check --tier full --only packs` must pass for your
  folder.
- TL* API only; no class_name in packs.
- Never edit `engine/kernel/**`, `engine/kits/**`, `engine/rigs/**`, `engine/style/**`, `engine/boot/**` or
  `contracts/**`, or another lane's pack. If the game needs a kernel change, end your turn with the ask (what, why, the
  test) and the Director decides; keep working on what doesn't need it.

## The machine and the other lanes
- Five lanes run at once. Before every heavy step (any Godot run longer than a minute, a film, a ladder) run
  `bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-27-night/tools/room.sh --wait`.
- **Never block a tool call on a monitor, a tail -f or a long job.** Run long things detached
  (`... > log 2>&1 &`) and poll their logs with short commands. A lane hung for hours this way on the juice day.
- The window lock is shared: film only at a step's exit (a clip of 30 s or less, at most 960 px wide, crf about 30), and
  measure headless the rest of the time. Raw film stays under `.tl/` and is deleted once cut.
- Absolute paths only; never `cd` in a backgrounded command. Never kill a process you did not start.

## Standups and landing
- A STANDUP line at least every 45 minutes, and at each step exit.
- After each step exit that leaves the game better than main, write "landable <lane> step <n>" and end your turn with
  it: the Director lands it on main, then continues you.
- After a landable message, don't edit until the Director says it landed.
- By 05:45: REPORT.txt, plus your final message containing:
  - the step reached;
  - the parity table: tempo rows (ours against the reference), the ladder table, the ablation matrix, the playtester's
    worst three;
  - a 60 s clip of a full round;
  - the keys.
- Be honest: a step not reached is reported as not reached. The owner will play it.

---

# Lane rules (pasted verbatim into every lane brief)

## Standups: you report, the Director reads
- Keep `docs/shifts/2026-11-29-night/lanes/G-robot/STANDUP.md` in YOUR worktree (the Director reads it there and copies it to main
  when the lane lands).
- Append one line at each milestone and at least every 60 minutes of work:
  `HH:MM | state: working|blocked|done|cut | did: <one line> | next: <one line> | gates: <last PASS/FAIL line or ->`
- `blocked` names the question in the same line. Then keep working on whatever the block does not touch.
- When you finish, write `REPORT.txt` beside it (the harness refuses agent writes to files named REPORT.md), return the
  full report as your final message too, and set the last standup line to `done`.

## Honesty
- Evidence or it is not done: a gate line, a test count, a still, a video, a repro before and after.
- A stopped run is never a pass. NOT RUN is not PASS. Fewer tests completed than on main is a stopped run.
- Unmeasured is not zero. Never fake a frame, a figure or a hash.
- A behaviour change that moves a test expectation is named, with why. Never loosen a test to make it pass.
- What the player sees or feels is judged as a person meets it (a window, the exported game), not only headless.

## Laws (CLAUDE.md)
- Work only in your worktree. No git that writes (read-only `git diff`/`git status` are fine). The Director lands.
- Never kill a process you did not start. Prefer `--headless`. Build the class cache once: `"$G" --headless --path engine --import`.
- Time is physics frames; determinism (same pack + seed + frames = same state_hash); unknown keys are errors; packs use only
  the TL* API and never declare class_name; kit, rigs, style reference nothing outside themselves.
- Contracts (`contracts/*`) are Director-only: put the question in your report.
- New selftest cases go in your own `engine/tools/selftest.d/NNN-<name>.sh` files, numbered inside the block range your brief
  assigns (two lanes once collided on 360).
- Raw captures (frame folders, long or uncompressed clips, mkv/avi) stay under `.tl/` in your worktree. The lane folder
  gets only sheets, notes, JPG stills and mp4 clips of 30 s or less.
- A kernel API addition updates `engine/kernel/API.md`; the Director regenerates docs on main (`tl arch --index`).
- Gates before `done`: `node devx/bin/tl.mjs check --tier fast`; when kernel, kits, rigs, style or seeds changed, also
  `node devx/bin/tl.mjs check --tier full` (perf alone if it says NOT RUN).

## REPORT.md
- Outcome against each acceptance criterion: met / not met, with its evidence.
- Gates with PASS/FAIL lines and counts.
- Changed files; behaviour changes; anything the owner should look at, and how.
- Questions for the Director; the next three things this lane would do.
