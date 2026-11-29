# Night of 29-30 Nov 2026: six games to hockey parity, or the project stops

**The owner (29 Nov ~20:00), verbatim:** "all games are unplayable mess, we did not follow precisions and quality from
hockey. Bugs are preventing to interact in the games to achieve winning condition, provide quality gameplay with
balanced reactivity from key bindings to animation and reactions on them. There are no more specific directions, the
games are in so bad shape we would use this night trying overall to improve and throw the project if not successful. We
cannot develop sandbox where 0/6 games players would having poor game design and bugs preventing any entertainment"

**Handshake (20:05):**
- scope: all 6 games, one lane each (five at once, the sixth when a lane frees up);
- route: by hand, hockey's method (no Create jobs tonight; editor findings are only written down);
- bar: **hockey parity** (docs/design/DIRECTIONS.md: tempo map, mechanic matrix by ablation, the human-limited hand
  ladder, the playtester through real keys, visual defect tests, then the owner's hand).

## What "hockey parity" means for a game that has no thirdjam
Hokej reached its bar by porting a whole reference game 1:1 (direction 1). These six games have no source to port, so each
lane picks a **published reference game** for its genre and writes its numbers down first (direction 2). Then it climbs
the stair (direction 9) one step at a time, and leaves a step only when the step's exit is met:

| Step | Exit |
|---|---|
| 0 Teardown | play the current game as a person (real keys, window); the list of everything that stops a person from playing or winning; the reference's tempo map (6-10 ratios in the player's units) and verb list with cost / reward / answer |
| 1 Gym | one body, the game's camera, nothing else: every key answers within 3 frames with a visible pose; speed, turn and stop meet the tempo rows; visual tests green (no foot under the ground, no body through a body, no pose that pops) |
| 2 The object | the ball / puck / shell / plane's shot / shield: pick-up, carry, release, contact, scored against the reference's staged scenes |
| 3 Contact | every hit, its wind-up, its reaction (knockdown, get-up, tumble), frame timelines written and held |
| 4 Bots | bots that use every verb and answer it; the hand ladder (idle, newcomer, regular, sharp, perfect: `TLHand`, `tl ladder`) spreads results at every level; a level is easy by the bots' clumsiness, never by their absence |
| 5 Match | rules, a reachable win condition, HUD, the first 30 seconds; the mechanic matrix by ablation (each verb matters, none wins alone); the playtester's three worst things are small |
| 6 The owner | his hand (morning) |

**Subtract before adding (direction 9):** a crazy ability that breaks the plain game is switched off, not tuned. The plain
game comes first, then the juice back on top.

## Lanes
| Lane | Game | Start from | Reference | Tree / branch |
|---|---|---|---|---|
| G-robot | Robot soccer | **a cartridge on the rink core** (direction 10: "robot soccer is the test: the second cartridge on hockey's core"); the Create robot pack only as a source of ideas and skin | Rocket League / hokej | d29-robot |
| G-arsenal | Arsenal hockey | the newest Create version (it is already a rink-core cartridge) | hokej / thirdjam | d29-arsenal |
| G-kart | Bumper-kart football | the newest Create version or a rebuild, the lane's call after step 0 | Rocket League (cars, boost, aerials) | d29-kart |
| G-court | Half-court 3 v 3 | the same | NBA Jam / NBA 2K street 3 v 3 | d29-court |
| G-shield | Shield wall | the same; the house duel (`engine/packs/duel`) is the melee reference in this repo | For Honor brawls / Mordhau | d29-shield |
| queued G-plane | Biplane duel | the same | Crimson Skies / Star Fox dogfights | d29-plane |

Each game becomes a **house game**: a tracked pack in `engine/packs/<folder>` that the gate runs (`tl check --only packs`),
like hokej. The Director adds its menu row (names only, the old Create rows become its variants, or are dropped).

## Machine and rules
- 5 Opus agents at most. RAM up to 80 %, disk 361 GB free.
  `bash C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-27-night/tools/room.sh --wait`
  before every heavy step.
- The window lock is shared by five lanes: film only at step exits; measure headless.
- Lanes never block a tool call on a monitor, a tail -f or a long job (the juice day lost a lane twice that way).
- Kernel, kit, rigs and style changes: only by asking the Director first (one lane's kernel change can break five games).
- Selftest blocks: robot 820-829, arsenal 900-909, kart 910-919, court 920-929, shield 930-939, plane 940-949 (corrected 21:10: 830-869 were taken).

## Times
- 20:30 launch. Standups every 90 minutes. 06:15 verdict: on main the fast tier, the packs step, the uncapped suite
  alone, the exe and **its menu opened in the exe**; VERDICT.md and the page with, per game, a parity table (stair step
  reached, tempo rows, ladder, ablation, the playtester's worst three) and a 60 s clip of a full round.
- A game that does not reach step 5 is reported as not fixed, with the step it reached.

## Launched (20:11)
| Lane | Tree | Agent |
|---|---|---|
| G-robot | d29-robot | a721ed1f4793799fc |
| G-arsenal | d29-arsenal | acd2a878ef3ddec86 |
| G-kart | d29-kart | a65903229414ed591 |
| G-court | d29-court | a442924609879b756 |
| G-shield | d29-shield | aa66fb5eb0d7e05de |
| G-plane (queued) | d29-plane | - |
- Timers: standups cron 9fda9b41 (hourly at :23); verdict cron e9eaf192 (30 Nov 06:13).

## Restart (23:20): the owner's CPU rule
The owner killed every Godot at about 23:10 (about 20 ran at once, the PC froze) and asked to keep CPU under 70 %. The five agents
were relaunched fresh from their trees' files, with a shared governor: `tools/slot.sh <k> <lane> -- <cmd>` (5 Godot slots, start under CPU 50 %: 8 read CPU 71 %, 6 read 82 %)
across all lanes, k <= 3 a command, waits while CPU >= 60 %). The Director's watchdog logs to `.tl/slots-watch.log`.
| Lane | Agent (23:20) |
|---|---|
| G-robot | ab2bbcbd027078781 |
| G-arsenal | afc8c31caee6357db |
| G-kart | a704b5b72c7be499e |
| G-court | a756e70e9f03220a2 |
| G-shield | a9fdd8f8d3a1a5335 |
| G-plane | launched (00:25) |
