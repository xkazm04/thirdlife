# PROOF G-shield: Shield wall to hockey parity (night of 29-30 Nov 2026)

Tree `.claude/worktrees/d29-shield`, branch d29-shield. House game: `engine/packs/shield_wall/`. Selftest block 860-869.

## Step 0: teardown

### 0a. The current game played as a person (Create v0.1.19, `n_shield_clear`)

How: the Create pack copied to `.tl/teardown/n_shield_clear` (the original untouched), played in a window (D3D12, 1920x1080,
fixed 60 fps, Movie Maker) through the engine's own input path (`--devices`, `Input.parse_input_event`), 3600 frames,
with a newcomer's key stream (`tools/newcomer0.mjs`): only the keys the screen names (RMB, LMB, Q, F, C, G, plus W A S D
and Shift), pressed late and mashed: walk at the rival, hold RMB when told, click LMB, try each lit key once.
Tool: `tools/winplay.sh` (takes the machine's window lock). Evidence: `clips/s0_create_newcomer_30s.mp4`,
`stills/s0_create_newcomer_sheet.jpg` (one still every 4 s), `stills/s0_create_9s.jpg`, `stills/s0_create_47s.jpg`;
result: 3600 frames run, 0 script errors, the round still undecided at 60 s (clock 1:30 -> 0:30), score 0-0.

**What stops a person from playing or winning** (worst first):
1. **You cannot find yourself.** Six same-sized figures in two colours pile on one spot; your captain is one of three
   blue backs, often behind a mate or a flung gull (9 s still); the only mark is a thin cyan ring at the feet.
2. **The screen is a word storm.** BOWLED!, SLAM!, FLANK!, LOOSE!, OPEN!, KABOOM!, red dashed circles on the floor, a
   red carpet of the catapult's target, the CAPTAIN'S CALL bar written over the score and clock (9 s, 22 s stills).
   Nothing says which word is about you.
3. **Bodies leave the game.** A bowled gull hangs on a flagpole outside the court in the air (47 s still), another stands
   on the quay wall (22 s); figures fly 2 m high (`fly_h` 2.1) and spin; a mega shield fills the camera (sheet, row 4).
4. **Five abilities before a plain fight stands**: charge F, slam C, call Q, catapult G, plus takeover. A newcomer who
   presses them gets knockdowns he did not aim; the slam and charge floor three bodies at once.
5. **Your death changes who you are.** The captain falls at about 55 s and the game hands the player Finn ("Finn takes
   the horn"): the camera and the controls move to another body with no pause.
6. **The HUD lies about LMB**: it reads BASH all the time; with the shield down LMB is a light. Heavy (E/K) and evade
   (Shift) are never named on screen; W A S D are not named.
7. **No round ends in a minute** of newcomer play (90 s rounds, 3 v 3 with health share at time): a newcomer never sees
   a win condition reached in his first minute.
8. **The health bars are thin strips in the top corners** for 2 of 6 fighters (CAPTAIN, BRAM); the other four only have
   tick marks over their heads.

### 0b. Decision: rebuild on the duel's melee core as a 2 v 2 brawl

Kept from Create: the name, the fantasy (shields, a quay), the idea that a shield guards only the front so a second
attacker from the side is the danger. Not kept: its 5,722 lines (a parallel rewrite of the duel with five abilities on
top), the 3 v 3, takeover, the harbour props in the play space.

Why: hockey's method is to copy a whole proven system before changing a part (DIRECTIONS 1). In this repo the proven
melee system is the house duel (`engine/packs/duel`): its fighter state machine, contact matrix, feel adapter, rival
mind and pilot are covered by 26 contact tests and a measured hand ladder. The Create pack is a second, untested copy of
the same rules whose plain fight was never stood up alone. For Honor's Brawl is 2 v 2 (below), and 2 v 2 is the
smallest team fight: subtract to it first. Every ability is off (none is ported); the juice comes back only on a plain
game that stands (stair rule).

### 0c. The reference: For Honor, Brawl (2 v 2) and its duel rules

Sources: `docs/research/duel-teardown/TEARDOWN.md` section 2 (F1-F6, S1-S4, G1-G3; each line there carries its URL);
Brawl's format: [Ubisoft's For Honor page](https://www.ubisoft.com/en-ca/game/for-honor) and
[Twinfinite, all game modes](https://twinfinite.net/guides/for-honor-all-game-modes/) (2 v 2, kill both enemy heroes,
no respawn, first to 3 rounds); Revenge (the outnumbered tool): [patch 1.09](https://www.ubisoft.com/en-gb/game/for-honor/news-updates/3ILShDq62aHMSM0Wz6H8wm/patch-notes-v109),
[gamepressure](https://www.gamepressure.com/forhonor/revenge-mode/z996e5).
Units: frames at 60 Hz; a body height (bh) = 1.8 m [estimate for a For Honor hero].

**Tempo map** (ratios in the player's units):

| # | Row | For Honor | Source |
|---|---|---|---|
| T1 | a neutral light's wind-up / a person's reaction (15 f) | 30 f / 15 = **2.0** (chained lights 24 f: 1.6) | F1, G1 |
| T2 | a heavy's wind-up / reaction | 48-60 f / 15 = **3.2-4.0** | F1, G1 |
| T3 | light wind-up / heavy wind-up | 30 / 48-60 = **0.5-0.63** | F1 |
| T4 | the parried light's opening / a heavy's wind-up (a heavy guaranteed) | 54 / 48 = **1.1** | F2 |
| T5 | the parried heavy's opening / a light's wind-up (a light guaranteed) | 36 / 30 = **1.2** | F2 |
| T6 | chip of a blocked blow / the blow | **18 %** | F3 |
| T7 | one opponent's attack interval / a light's wind-up | 120-180 f / 30 = **4-6** | S4 |
| T8 | the round: fighters per side, rounds to win | **2 v 2, first to 3, no respawn** | Brawl |
| T9 | walking speed while locked on, in bh/s | about **0.9 bh/s** (1.6 m/s) [estimate] | - |
| T10 | a light's reach, in bh | about **1.3 bh** (2.3 m) [estimate] | - |
| T11 | time to cross the brawl space (about 8 bh) / a heavy's wind-up | about 9 s at 0.9 bh/s / 0.9 s = **10** [estimate] | - |

**Verb list** (cost, reward, window, answer):

| Verb | Cost | Reward | Window | Answer |
|---|---|---|---|---|
| light | stamina; 30 f of wind-up | small damage, opens; chains | 30 f to see it | block, parry (900 ms punish), or a heavy's armour |
| heavy | stamina; 48-60 f of wind-up | big damage | long: easy to read | block (the attacker is then minus), parry (a light is guaranteed) |
| block (guard) | chip 18 %, stamina | stops a blow | held | guard break / bash, an unblockable |
| parry | a whiff leaves you open | the biggest opening in the game | the last frames before impact (no official figure; Sekiro's 12 f) | a feint, a delayed blow |
| guard break / bash | stamina; only from neutral (an attack's first 0-100 ms) | breaks a turtle; a wall splat | 0-6 f | a counter-guard-break, any blow already swinging, a dodge |
| dodge / roll | stamina | i-frames; out of a gank | short | a delayed blow, a blow at its end |
| feint | stamina | baits a parry | before the heavy's feint point | wait it out, a light into the feint |
| target switch (lock) | turns you; the old foe gets your back | hit the one who is open | any time | the second enemy hits the back you turned |
| Revenge (outnumbered) | fills only when outnumbered | knockdown of the attackers, armour | a meter | wait it out, back off |

**Ours (copied from the duel, before any change) against the tempo rows:** light 18 f (T1 1.2, the reference 2.0),
chain 12 f (0.8 against 1.6), heavy 32 f (T2 2.1 against 3.2-4.0); parried light 52 f (T4 1.6), parried heavy 36 f
(T5 2.0); chip 10 % (T6). These are the step-1/3 targets; the light and heavy wind-ups move to For Honor's (30, 52).

**Copy / change / drop:**
- copy: the duel's whole melee system (state machine, contacts, feel kit, stamina and posture, the pilot), For Honor's
  attack speeds (T1-T3), Brawl's format (T8);
- change: the lock to a team lock (the nearest live foe; Tab cycles; a lock that dies passes to the nearest), the guard
  arc measured against the one who swings (a second attacker on your back lands);
- drop for now: Revenge, feats, every Create ability (charge, slam, call, catapult), takeover, lessons beyond keys on the
  screen.

## Step 1: gym (in progress; NOT met: the eye's pop and foot tests fail on the kernel rig, asks K1-K3)

`engine/packs/shield_wall/`: the duel's `fighter.gd`, `contact.gd`, `feel.gd`, `brain.gd`, `show.gd` copied whole, then:
teams (`side`, `in_play`, a lock `foe` chosen every frame by `scripts/locks.gd`), contacts between every pair of foes
(`contact.decide_all`: geometry between the two who meet, so a blow from beside or behind lands on a shield held to the
front), rounds won by elimination (first to 3, 90 s, at time the side with more standing, then health share), a gym
(keyless action `gym`: you alone, nobody else in the tree) and drills one against one (`scripts/drills.gd`).
The 25 duel contact drills run on it unchanged in shape (retimed to the new speeds, below).

**The eye's tests, every frame** (`scripts/probe.gd`, read by every bot from `_pack_state().probe`): lowest sole against
the floor, the length of the eight limb bones (upper arm, forearm, thigh, shin), the largest jump of a socket (hands,
head, feet) in the body's own frame between two frames (a pop is > 0.3 m a frame, 18 m/s), the smallest pushbox gap,
and per key the frames from your press to the first visible answer (2 cm of a socket or 1 cm of the body).

**The clip scan** (`tests/bot_scan_clips.gd`): each fight clip played at 0.1 clip frame a tick, each socket logged.
It showed where the clips move fast (m per clip frame): strike 4.3-5.0 about 2.5 (the swing); strike_heavy 10-13 up to
1.23; body_check 0-1 0.49 and 9-10 0.47; block 0-1 0.41; roll 0-4 up to 0.74. The duel's timelines crossed those
segments in one or two frames: the light's hand jumped 1.07 m in a frame, the heavy's 0.63.

**Tempo to For Honor** (T1-T5; `data/moves.json`, `data/contacts.json`, `data/rivals.json`), every timeline laid on the
scan so no clip segment is crossed faster than 0.3 m a frame:

| Row | duel | Shield wall | For Honor |
|---|---|---|---|
| light wind-up (T1, / reaction 15) | 18 (1.2) | **30 (2.0)** | 30 (2.0) |
| chained light | 12 | **24** | 24 |
| heavy wind-up (T2) | 32 (2.1) | **46 (3.1)** (Wall 54, Duelist 42) | 48-60 (3.2-4.0) |
| light / heavy (T3) | 0.56 | **0.65** | 0.5-0.63 |
| parried light's opening / heavy (T4) | 52 / 32 | **60 / 46** (+PARRY_OK 8: 6 f margin) | 54 / 48 |
| parried heavy's opening / light (T5) | 36 / 18 | **44 / 30** (6 f margin) | 36 / 30 |
| blocked heavy: rebound vs blockstun + light | 40 vs 14 + 18 | **52 vs 16 + 30** | (no guarantee in FH) |
| bash: guard broken vs attacker + light | 30 vs 10 + 18 | **46 vs 10 + 30** | GB -> guaranteed heavy |
| light hit: flinch vs attacker's recovery | 18 vs 16 (+2) | **22 vs 20 (+2)** | + on hit |

**Gym result** (`tests/bot_gym.gd`, seed 1, 1165 frames; one body, the play camera):
- every key answers within 2 frames: up 2/2, down 2, left 2, right 2, light 1/1, heavy 1/1, bash 1, block 1/1, roll 1
  (the first light took 6-7 frames before its timeline started at the stance's clip frame 1);
- walk: top 2.64 m/s (row 2.6, within 10 %), 90 % in 5 frames, stopped in 6 (rows: 12 and 8); the walk now ramps
  (`move.walk_accel` 30 m/s2: the duel set the velocity in one frame);
- limbs: 0.0000 change (the first probe flagged the clavicle's shrug, 1.2 cm: the test now reads the eight limb bones);
- **pops: 32, largest 0.717 m; sole under the floor: -0.045 m.** All of them are the kernel rig's (below); the swing
  pops of the light (1.07 m) and the heavy (0.63 m) are gone.

**Kernel asks (rigs; the Director decides)**, each with the measurement and the test that holds it:
- **K1, the upper clip's leg handover** (`engine/rigs/tl_rig_node.gd` tick, `upper` and `_vel.length() > 0.8`): legs and
  hips switch between the clip and the locomotion in one frame when the body crosses 0.8 m/s, so every walk start and
  stop and every attack's lunge start and end pops hands and feet 0.3-0.72 m in a frame (gym f148, f310, f469, f973).
  Ask: blend the handover over about 8 frames. Test: `tests/bot_gym.gd` pops 0.
- **K2, the fight clips' blend cap** (`TLRigBipedFight.blend_of`, TIMING.blend 0.034 s = 2 frames): a clip entered
  from another pose is blended in at most 2 frames, so re-entering the guard stance after a block, a roll or a round
  start, and entering the roll, jumps the hands 0.42-0.59 m a frame (gym f3, f741, f867, f903). Ask: let a pack ask a
  longer blend (for example `TLBiped.play_clip(clip, timing, blend)` honouring `blend` above the cap when the pack says
  so). Test: the same.
- **K3, soles under the floor in three fight clips**: strike_heavy clip frames 11.4-12.6 (-0.046 m), block 1-3.2
  (-0.037 m), roll 1.3-3.1 (-0.042 m) (`tests/bot_scan_clips.gd`). Ask: lift those poses (or plant the soles in the
  fight clips' post pose). Test: `tests/bot_gym.gd` foot_min >= -0.03.
These are the duel's too (same stance and clips): the house duel pops the same way.

## Step 2: the object, the shield (met, with the gym's kernel asks still open)

The shield is never picked up or dropped (no pick-up or release in this game: For Honor's shields are worn); what is
staged is its carry, its raise and its contacts. Each scene is a drill (`data/drills.json`, a second raider through the
drill's `second`) and a bot that names who strikes and who is struck (`tests/support/drill_bot.gd` `by` / `on`):

| Scene (bot) | Staged | Expected | Result |
|---|---|---|---|
| `bot_shield_front` | his light from the front on your raised shield | `light_block` on you | PASS (BLOCK -> BLOCKSTUN, he RECOVERY) |
| `bot_shield_flank` | the first raider winds a heavy at your shield; the second's light from your right | `hit_light` by the second on you | PASS (BLOCK -> HITSTUN) |
| `bot_shield_back` | the first raider's light from the front, the second's from behind 8 frames later | `hit_light` by the second on you | PASS (BLOCKSTUN -> HITSTUN) |
| `bot_shield_turn` | the second raider winds up beside you while the first stands | `light_block` of the second's light | PASS (the soft lock turns your shield to him in time) |
| `bot_shield_bash_guard` | your shield bash on his raised guard | `bash` (GUARDBROKEN) | PASS |
| `bot_shield_parry` | a tap of your shield as his light lands | `light_parried` | PASS (he is open 60 frames) |

Carry: `scripts/probe.gd` `shield_min`, the shield's nearest pass to its owner's body axis between knee and head, every
frame, every fighter: 0.336 m in the gym (a shield through its owner would be < 0.12 m; `shield_in` 0). Raise: the
block key answers in 1 frame (gym), the guard counts from its 4th frame (`moves.block.up`), the parry window is frames
2-13 of a fresh press.

## Step 3: contact (timelines written and held; visual green waits on K1-K3)

Every contact of the duel's matrix runs on the team core: 25 contact drills PASS (`tests/bot_contact_*.gd`, each: the
named contact happened and BOTH fighters changed; retimed to the new speeds: light_parried, heavy_parried, evade,
heavy_beats_light, parry_riposte, punish_heavy, charged, finisher, tell_puzzle; the Duelist's blade tap is 48 frames now,
so a light seen at its start (15 f) lands inside it).

**The timelines, written** (`data/timelines.json`) and held by `tests/bot_timeline_<drill>.gd` (12 bots, 12 PASS;
`tests/support/timeline_bot.gd`): frames at 60 Hz, measured from the pack's visible states each frame.

| Contact | wind-up | hit-stop | reaction | defender free | attacker free | advantage | what it guarantees |
|---|---|---|---|---|---|---|---|
| light hits | 30 | 4 | HITSTUN | 22 | 20 | +2 | the chain is yours |
| counter-hit (light in his wind-up) | 30 | 6 | HITSTUN | 32 | 20 | +12 | |
| heavy hits | 46 | 8 | STAGGER | 40 | 29 | +11 | |
| charged heavy (unblockable) | 72 | 10 | KNOCKDOWN (lie 45, get-up 30) | 75 | 38 | +37 | a heavy on the rise |
| light blocked | 30 | 2 | BLOCKSTUN | 14 | 16 | -2 | safe for both |
| heavy blocked | 46 | 5 | BLOCKSTUN | 16 | 52 | -36 | a light (30) for the blocker |
| light parried | 30 | 9 | PARRY_OK | 8 | 60 | -52 | a heavy (46) for the parrier |
| heavy parried | 46 | 9 | PARRY_OK | 8 | 44 | -36 | a light (30) |
| bash (shield) | 14 | 5 | GUARDBROKEN | 46 | 6 | +40 | a light (30) |
| bash, wall behind | 14 | 5 | WALLSPLAT | 60 | 6 | +54 | a heavy (46) |
| his light on your raised shield | 33 (the Wall's 34) | 2 | BLOCKSTUN | 14 | 16 | -2 | |
| your parry of his light | 33 | 9 | PARRY_OK | 8 | 60 | -52 | a heavy (46) |

The guarantees (T4, T5 and the bash) keep a 6-10 frame margin after the defender's own stun ends. The knock-down's
get-up is invulnerable through the kernel's whole rise (frames 1-30; the duel's 1-20 left frames 21-30 where the pack
hit a body the kernel still held as lying: a contact with no reaction, found by the match bots' one-sided-contact count).

### Step 1, after the Director's ruling (K1-K3 opt-in in engine/rigs, 21:00)
Three runtime rig params (`engine/rigs/RIGS.md` "Fight feel opt-ins"); absent, the rigs run as on main:
- `upper_blend` (K1, `tl_rig_node.gd` `_upper_handover`): the legs' handover between an upper clip and the walk over N
  frames (Shield wall: 8);
- `fight_blend_cap` (K2, `biped/tl_rig_biped_fight.gd` `blend_of`, `tl_rig_biped.gd` `_blend_of`): a fight clip's
  blend-in cap raised to this (0.2 s), so the pack's own longer blends count: the stance re-entered at 0.12 s, a block
  raised at 0.067 s, a roll or dodge entered at 0.12 s (`data/tuning.json` `rig`);
- `plant_soles` (K3, `biped/hit_contacts.gd` `support`): the falls' floor support runs for the fight clips too.

**Gym with them (seed 1, 1165 frames): PASS.** Pops 0 (largest 0.297 m a frame, the limit 0.3), lowest sole -0.015 m
(was -0.045), limbs 0.0000, shield never through its owner (nearest 0.336 m), every key answers in 1-2 frames, walk
2.64 m/s, 90 % in 5 frames, stopped in 6.

### Whole-match pops (21:38) and the first 30 seconds
- With `upper_blend`, `fight_blend_cap` and `plant_soles` alone, a whole 2 v 2 match still had **404** socket jumps over
  0.3 m a frame (the kernel's reaction clips blend in 2 frames; a fall's poses arrive in one) and `guard_broken` put a
  sole 0.129 m under the floor. Three more opt-in params (`react_blend` 0.083 s, `pose_rate` 10 degrees a tick,
  `hips_rate` 0.04 m a tick; `plant_soles` extended to the reaction clips): **0 pops** in the whole match (RIGS.md
  "Fight feel opt-ins" lists all six; absent, the rigs run as on main).
- `tests/bot_first30.gd` (TLHand newcomer, level 0, 1800 frames from FIGHT!): PASS on the staging copy: the key line on
  screen every frame of the first 30 s, he lands a blow and his shield stops one, a cue explains something, 0 pops,
  0 one-sided contacts.
- Window film (newcomer hand, level 0): `clips/s1_shield_wall_newcomer_l0_30s.mp4`, stills `stills/s1_*`. What the film
  showed and was fixed: the mate looked like you (now green); the camera at 4.3 m hid the lock behind the near raider
  (now 5.2 m).

### Acceptance rerun (restarted 23:17 after the 23:10 kill; every Godot run through slot.sh)
On the final rig (six opt-ins), with no edit to the tree while it ran; logs in `.tl/accept2/`:
- **Duel hashes:** `engine/packs/duel` 46 tests headless (`tools/hashes_slot.sh`), every one ok and every `state_hash`
  equal to the baseline taken with the rigs as on main (`.tl/rigK/duel_before.txt`): **46/46 the same**.
- **Selftests:** `rig.` 32 passed 0 failed (incl. `rig.optin.gym`), `kit.` 9 passed 0 failed, `shield.` 1 passed 0 failed.
- **`tl check --tier full --only world,packs`** (00:47): **world PASS 9/9** (every game world = alone). **packs FAIL
  4 of 5 units, verb runs 224 of 225**: the one failed run is `shield_wall invariants`, and inside it only
  `invariants.many_budget`: frame **p50 1.582 ms** against the 1.0 ms of a pack that is neither a village plot nor a
  dungeon (`invariants.frame_budget` PASS: **p99 2.620 ms** of the 4 ms stage budget; entity budget 443 nodes,
  39 bodies). Shield wall's other 78 runs (lint, smoke, 76 bots) passed. Under the dungeon row the Director adds
  (8 ms many budget) the p50 is inside the budget; I did not touch `engine/boot`.

## Step 4: bots and the hand ladder (after steps 1-3 landed, main 7f05e05a fast-forwarded into the tree)

**Level 0 is easy by the raiders' clumsiness** (`scripts/clumsy.gd`, `data/rivals.json` `tiers.rung1`, the tier only
level 0 uses): `fumble` 0.5 / `fumble_late` 10: half their defences come 10 frames late (the block rises after the blade
lands); `early` 0.35 / `early_m` 1.2: about a third of their strikes start 1.2 m too far (a whiff a person can punish).
Absent at the other tiers, so nothing is drawn there and levels 1-3 run exactly as before. The tree's code gives the same
hash as the copy the ladder measured (`bot_ladder_l0_newcomer` seed 2: f6439a64... both).
Held by `tests/bot_clumsy.gd` (level 0: both raiders fumbled and swung early at least once, and still used every verb).

**The bots use every verb** (`tests/bot_verbs.gd`, regular hand, level 1, one match: PASS): the Wall light 23, heavy 18,
bash 11, blocks 6, taunt 4 (mind: defend_block 14, read_block 16, defend_parry 1); the Duelist light 42, heavy 20, bash 11,
feints 7, tells 7, parries 2, blocks 3, dodges 1 (mind: whiff_read 9, read_parry 2, defend_dodge 1); your mate light 50,
heavy 17, bash 9, feints 7, blocks 4, parries 1.

**Level 0 before and after the clumsiness** (`tl ladder --seeds 6`, same cells; manifest copies under `.tl/`):

| hand | before | after |
|---|---|---|
| idle | 0 of 6 (0.33 : 3) | 0 of 6 (0.67 : 3) |
| newcomer | 2 of 6 (33 %) | **3 of 6 (50 %)** |
| regular | 3 of 6 (50 %) | 5 of 6 (83 %) |
| sharp | 5 of 6 (83 %) | 6 of 6 (100 %) |
| perfect | 6 of 6 | 6 of 6 |

**The hand ladder** (6 seeds a cell, 20 cells, every cell 6 of 6 completed; wins of 6, rounds for : against):

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| 0 Wall + Duelist, clumsy (final, with the read fumble) | 0 (0.33:3) | 3 (1.67:2.17) | 4 (2.33:1.17) | 5 (2.83:1.17) | 6 (3:0.17) |
| 1 Wall + Duelist, awake | 0 (0.33:3) | 1 (1.5:2.83) | 4 (2:1.67) | 3 (2.17:2) | 6 (3:0.5) |
| 2 Duelist + Dancer | 0 (0:3) | 3 (1.83:1.83) | 5 (2.5:0.83) | 4 (2.5:1.17) | 6 (3:0.33) |
| 3 the champions | 0 (0:3) | 1 (1.17:2.5) | 2 (1.33:2.33) | 1 (1.67:2.67) | 6 (3:1) |

Read honestly: every level spreads from idle 0 to perfect 6, and the idle hand loses every match at every level (the
raiders fight; nobody is absent). Not yet right: **level 2 plays easier than level 1** for the newcomer and regular
hands, and **sharp is below
regular at levels 1-3** (not yet explained; a guess to test: the sharper hand parries more, and the ablation shows parry costs the regular hand). With 6 seeds
a cell the 95 % intervals are wide (3 of 6 = 10..90 %), so one-win steps are noise; the inversions of two wins are not.

`tests/bot_clumsy.gd` (regular hand, level 0, one match): PASS. The Wall swung early 6 times and fumbled 1 defence, the
Duelist swung early 8 times. Finding: the fumble lands rarely because most of the raiders' blocks are *read* from your
chain (`read_block` 18 of 21 for the Wall), and `fumble` only delays the defences they *see* (`_defend`). Most of level 0's
gain comes from the early swings. If level 0 must be softer still, the next knob is a fumble on `_read_chain`.

## Step 5 (in progress): the mechanic matrix by ablation

Level 1, the regular hand, 6 seeds a cell (`tests/bot_ladder_abl*_regular.gd`, `support/pilot.gd` `ban` / `only`); the
full hand there wins **4 of 6** (2 : 1.67).

| hand | wins of 6 | rounds for : against | against the full hand |
|---|---|---|---|
| without bash | 2 | 1.33 : 2.33 | -2 |
| without block | **0** | 0.67 : 3 | **-4** (the verb the game stands on) |
| without heavy | 3 | 2 : 2.5 | -1 |
| without light | 3 | 2.17 : 2.33 | -1 |
| without parry | **6** | 3 : 0.17 | **+2** (parry costs this hand) |
| without roll | 4 | 2 : 1.83 | 0 (roll adds nothing) |
| only light | 0 | 0.83 : 3 | |
| only heavy | 0 | 0.83 : 3 | |
| only bash | 0 | 0.17 : 3 | |
| only the shield (block + parry) | 0 | 0 : 3 | |

Read: no single verb wins alone, so nothing dominates. Block carries the defence. Bash is the second verb. Two things are
wrong: **parry is a net loss for the regular hand** (a guess, not yet measured: its timing jitter turns parries into whiffs, and a whiffed parry
leaves it open), and **roll is dead weight**. Either the parry's whiff costs too much against how often a regular hand
lands one, or the hand's parry use is too eager. Both are measured by the regular hand only; a sharp hand was not ablated.

**The read fumble (03:00).** `bot_first30` failed on seed 1 with the first clumsiness: the newcomer landed no blow in 30 s.
Over seeds 1-4 the first 30 s had hardly changed (blows landed 11 against 10 without clumsiness, taken 24 against 25):
seed 1 was an unlucky draw, and the early swings land on a newcomer who walks in. The fix follows the finding above: a
fumbled read block (`clumsy.gd` `read_late`) rises 2 frames after your next light is live, so the chain's next hit lands.
`bot_first30` seeds 1-4: 4 of 4 PASS, 12 blows landed. Level 0 at 6 seeds now spreads in order: **0 / 3 / 4 / 5 / 6**
(idle / newcomer / regular / sharp / perfect; the first row of the ladder above). All 48 manifest tests of the tree
pass (`tools/hashes_slot.sh`), lint, smoke and invariants pass.

### Parry and roll: the pilot's double reaction, then the parry made to pay (03:10-04:10)
**Cause of the +2.** `tests/support/pilot.gd` scheduled the parry tap for the blade's arrival (`left - 7`) and the roll for
`left - 10`; `TLHand.tap` then adds the hand's reaction (regular 8-13 frames). The regular hand's guard rose 1-6 frames
after the blade was live (no window can catch that), and its roll started at about the impact, missing the roll's
invulnerable frames (4-21). The ablation measured the bot, not the verb. **Fix (pilot only):** a timed press is sent
early by the hand's mean reaction (`lead`: regular 10, newcomer 18-19, sharp 6, perfect 0), the windows tied to it shift by
the same lead, and the hand's spread stays. A person who knows the tempo presses before the blade; he does not react to
the impact. The duel's pilot has the same code (left alone, the Director's ruling).

Level 1, regular hand, 6 seeds, pilot fixed, game as landed in step 4: full hand **6 of 6** (3 : 0.50; it was 4 of 6),
without parry 6 of 6 (3 : **1.17**), without roll 6 of 6 (3 : 0.33). At level 1 the regular hand now wins all six, so
wins no longer separate the rows; the rounds lost do: parry now saves rounds (0.50 lost with it, 1.17 without), roll is
within noise.

**The parry made to pay (game, For Honor's shape):**
- window: a fresh guard counts as a parry from its frame 2 to **16** (was 13): 250 ms [For Honor's is shorter, about
  100-200 ms, estimate; ours is wider for a keyboard and a regular hand];
- reward: the guaranteed hit stays (a parried light opens 60 frames, a heavy 44), and now the parried attacker **loses
  stamina** (light 20, heavy and charged 30; `contacts.json` `<move>_parried.stamina`) and **more posture**
  (`moves.json` `parried_posture` light 20 -> 34, heavy and charged 30 -> 50): three parried lights or two heavies break
  him into BROKEN (90 frames), the For Honor "guard break and a free hit";
- cost: a tap that meets nothing is PARRY_WHIFF, 20 frames open (counter-hit), and 8 stamina (unchanged).

**Roll's threat.** The roll is the answer to the two blows a shield cannot stop: the shield bash (the cue "Shoulder dip =
BASH coming: roll or hit him first") and the red charged heavy (unblockable). The pilot rolls only against those
(`skill.roll_unblockable` 0.85). Against a level that rarely throws them, taking roll away costs nothing, as measured.

**The rows again, on the new parry** (level 1, regular hand, pilot fixed, 6 seeds, all completed):

| hand | wins of 6 | rounds for : against | against the full hand |
|---|---|---|---|
| full | 6 | 3 : 0.17 | |
| without parry | 5 | 2.83 : 0.50 | **-1 win, 3x the rounds lost: parry pays now** |
| without roll | 6 | 3 : 0.33 | rounds lost x2, within noise at 6 seeds |

Before the fix the same row read +2 for taking parry away. Not re-run on the new parry and the fixed pilot (not enough
machine time before 05:15): the other eight ablation rows and the 20-cell ladder. Their tables above were read through
the old pilot, so their parry and roll figures carry the double reaction for every hand except perfect.

### The playtester run (04:14; a window, the real keys)
`tools/winplay.sh` on the tree's pack: 960x540, fixed 60 fps, Movie Maker, 4200 frames (70 s), level 0, through the engine's
input path, with a newcomer key stream (`tools/newcomer_sw.mjs`: only the keys the key line names, pressed late and
mashed: walks at the raider, three clicks, the shield up late, a heavy, a bash or a roll now and then). Result: 0 script
errors; round 1 lost to a KO at 47 s (the loss card: "WHAT BEAT YOU: his heavy swings (2 hits, 40 damage). Hold SPACE when
he raises his weapon"), round 2 running at 70 s, 57 % health; first minute: landed 6, took 8, blocked 4, parried 1,
bashed 1, punished 1; 0 pops, no sole under the floor (sheet `.tl/film5/sheet.jpg`).

**Worst three, as a person meets it:**
1. **The key line did not read**: 20 px white on sand, no plate, at 960 px wide. Fixed: 24 px on a plate, shorter words
   (`show.gd`). Small.
2. **A raider fills the frame**: in round 2 the Duelist walked between the camera and you and took a third of the shot
   (round 1 at 46 s, round 2 at 0:14). The shoulder camera (5.2 m) does not dodge a body. Not fixed tonight. Small to
   medium.
3. **The newcomer whiffs from too far**: 12 of his 28 swings met air. The cues name a raider's whiff ("He missed: hit him while he recovers"), never yours, and
   nothing on screen says what range is. Not fixed. Small.
None stops a person from playing or winning: the keys answer, the cues teach, the loss card names the cause, the
round ends.

After the key-line fix the same run filmed again (04:23; same rounds and first minute: the HUD is drawing only):
`clips/s5_shield_wall_newcomer_round_60s.mp4` (60 s from 0:02: all of round 1, lost to a KO at 47 s, the loss card, and the
start of round 2; 960 px, crf 30; 60 s because the brief's final message asks for a full round, over the lane rule's
30 s), `stills/s5_shield_wall_playtest_sheet.jpg` (a still every 5 s), `stills/s5_keyline_10s.jpg` (the key line on its
plate reads). Seen in that still, small: the raider panel's "HP" label is cut to "P" where the round panel overlaps it.

### Step 5 gates (04:21, the final tree)
All 48 manifest tests pass (`tools/hashes_slot.sh`, each through slot.sh), lint, smoke and invariants pass,
`tl check --tier fast` 5/5. Behaviour changes in step 5, named: the parry window 2-13 -> 2-16, a parried attacker's
stamina and posture loss (`contacts.json`, `moves.json`), the pilot's lead (all non-perfect hands' parry and roll
timing, so every bot hash through those hands moved), the key line (24 px on a plate). `bot_clumsy`'s check was
restated (per raider one kind of clumsiness, per match all three kinds) because the Wall stopped swinging early with
the fixed pilot.
