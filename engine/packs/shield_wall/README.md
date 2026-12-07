# Shield wall: two against two (`game.shield_wall`)

You (blue) and your mate BJORN (green), swords and round shields, against two raiders in a walled ring. For Honor's Brawl:
2 v 2, no respawn, a round is won when both foes are down (at 90 s: the side with more standing, then the larger share
of health), first to 3 rounds. Every shield guards its owner's front only: the raider you turn your back on lands.
Built by hand on the night of 29-30 Nov 2026 (lane G-shield, hockey's stair) on the house duel's melee core
(`engine/packs/duel`), which it copies whole; the Create pack of the same name (v0.1.19) was torn down and not kept
(`docs/shifts/2026-11-29-night/lanes/G-shield/PROOF-G-shield.md`).

```
node devx/bin/tl.mjs play shield_wall      # or: bash engine/tools/tl.sh play --pack=engine/packs/shield_wall
```

## Lineage (held by the gate, not by this page)

`engine/packs/lineage.json` holds the copy of the duel: shield_wall is in the family of `engine/packs/duel`. Every shared file (`scripts/**`,
`gen/**`, `assets/**`, the tests both have, the 25 `tests/bot_contact_*.gd` among them) equals the duel's, or is a declared
fork with a why and the duel file's sha256 at review (the game's own `main.gd`, `brain.gd`, `contact.gd`, `feel.gd`,
`fighter.gd`, `show.gd` and the tests' `support/pilot.gd`, `support/drill_bot.gd`), or a declared absence (`arena.gd`,
`lessons.gd`). The pilot fork times its parry and roll through `TLHand.tap_at` (0.1.1; before, it sent a plain tap early by the hand's mean reaction); the duel's pilot still presses twice: a fix in
one copy only, listed there. `tl check --tier fast --only lineage` fails on any undeclared difference or a moved source.

## Keys (on the screen in the first round)

| Key | Does |
|---|---|
| W A S D | walk; you face your lock (the raider marked ▼ in gold): W closes in, S backs off, A / D circle |
| LMB or J | light: 30-frame wind-up; press again as it ends for a chain of 3 (24-frame wind-ups) |
| RMB or K | heavy: 46 frames, armoured from frame 18. HOLD it past frame 28: the red unblockable (72) |
| SPACE or L | hold: shield up (your front 120 degrees). TAP it as a blow lands (a fresh guard's frames 2-16): PARRY: he is open, loses stamina (20, a heavy 30) and posture (three parried lights or two heavies break him). A tap that meets nothing leaves you open 20 frames |
| E | shield bash: breaks a raised guard, splats a raider on the wall; any blow already swinging beats it |
| SHIFT | roll (with W / S or no direction: away) or dodge (with A / D) |
| TAB | your lock to the next raider (held 2 s); without it the lock turns you to a raider who swings at you |
| V | camera: behind your shoulder (both of you in the shot), side, wide |
| R / ENTER | restart the match / after a won match, the next level |

## What answers what (frames at 60 Hz; `data/timelines.json`, held by `tests/bot_timeline_*.gd`)
A parried light leaves him open 60 frames: a heavy (46) lands. A parried heavy: 44, a light (30) lands. His heavy on
your shield: he rebounds 52, your light lands. Your bash: he is guard-broken 46, a light lands; against the wall a
heavy. A light that hits: +2, the chain is yours. A blow from beside or behind goes round your shield (the loss card
names it: "blows from the foe you were not facing").

## What you hear (`data/feel.json`, `scripts/sound.gd`; held by `tests/bot_feel.gd`; WP-04-05)
Cues of the kernel's sound bank (`TLAudio.cues()`; hear each on the sound board, Dungeons menu). Every contact and every
miss is heard within 2 frames; each outcome has its own sound; a light blow does not shake the camera.

| Moment | Class | Sound |
|---|---|---|
| a wind-up lets go (light / heavy, bash, charged) | press | `whoosh_light` / `whoosh_heavy` |
| your swing misses | whiff | the whoosh, then `step`; no burst, no shake |
| a light hit | light | `impact_body` by damage (soft / mid); one small burst, no shake |
| a heavy, a counter, a finisher, a knockdown | big | `impact_big`; shake, burst, word |
| a block | light | `impact_block` |
| a parry | big | `impact_parry` |
| a clash | big | `impact_parry` + `impact_block` |
| a guard break; a wall splat | big | `bump`; `wall_crash` + `crowd_ooh` |
| an evade, a roll, a dodge | light | `whoosh_light` |
| a KO | win | `impact_big` + `crowd_roar`, then `sting_win` or `sting_lose` |
| a star; the red charge; a tell; a raider's roar | win; press; press; big | `crowd_cheer`; `power_on`; `tick`; `crowd_ooh` + `buzzer` |
| always | bed | `bed_crowd`, from 0 dB quiet to +6 dB (over the cue's own -6) as the fight's crowd figure rises, over 30 frames |

A fight that is not yours (your mate's) is 6 dB quieter. The glint before a blow keeps its `beep`.

## Levels (`data/rivals.json` levels; ENTER after a win goes up)
0 THE WALL AND THE DUELIST (slow minds, never two on one, and clumsy: half their defences come 10 frames late and about a third of their swings start 1.2 m too far, a whiff to punish; `scripts/clumsy.gd`); 1 the same, awake (a quarter of their lock checks join their
partner on a man who shows them his back); 2 THE DUELIST AND THE DANCER (half); 3 THE CHAMPIONS (0.7). Your mate's mind
is fixed (the duel's rung-2 tier): a level is harder by the raiders' skill, never by your mate's absence.

## Files
| File | What |
|---|---|
| `scripts/main.gd` | the ring, the four fighters, input, rounds, levels, gym, `_pack_state` |
| `scripts/locks.gd` | who faces whom every frame: your soft lock and TAB, the mate's pick, the raiders' gank share |
| `scripts/fighter.gd`, `contact.gd`, `feel.gd`, `brain.gd`, `show.gd` | the duel's, made for four (contacts between every pair of foes, the guard against the one who swings) |
| `scripts/clumsy.gd` | level 0's clumsiness (rivals.json tiers fumble / early; absent at the other levels) |
| `scripts/drills.gd` | drills one against one and the shield's scenes with a second raider |
| `data/tuning.json` `rig` | the rig's fight-feel opt-ins (`engine/rigs/RIGS.md` "Fight feel opt-ins"): no pose pops, soles on the floor (selftest block 930) |
| `scripts/sound.gd`, `data/feel.json` | what the fight sounds like: the feel sheet maps each event to a class and bank cues (WP-04-05) |
| `scripts/probe.gd` | the eye's tests every frame: soles, limb lengths, pops, pushbox gap, the shield through its owner, key answers |
| `tests/bot_gym.gd`, `bot_scan_clips.gd` | step 1: you alone, every key; the clip scan |
| `tests/bot_shield_*.gd` | step 2: the shield's scenes |
| `tests/bot_contact_*.gd`, `bot_timeline_*.gd` | step 3: every contact both-change, and their frame timelines |
| `tests/bot_feel.gd` | the feel sheet held: drills one after another, each contact and whiff answered by a sound in 2 frames, light ones without shake, four distinct contact cues (TLFeel ledger) |
| `tests/bot_first30.gd` | step 5: a newcomer's first 30 seconds: the keys on screen, a blow landed, one stopped by the shield, a cue, no pop |
| `tests/bot_ladder_ablno<verb>_regular.gd`, `bot_ladder_ablonly<verb>_regular.gd` | step 5: the mechanic matrix (level 1, regular hand without one verb, or with only one) |
| `tests/bot_ladder_l<level>_<hand>.gd` | step 4: a match through a TLHand (`tl ladder --pack engine/packs/shield_wall`: the cells are not in the manifest; tl ladder finds them on disk, stages a copy at `.tl/ladder/shield_wall/` and prints the ablation cells apart from the l0..l3 grid; `--against last` gives before -> after) |

## The ladder (baseline, WP-05-05)

Printed by `tl ladder --pack engine/packs/shield_wall --print docs/ladders/shield_wall.json`; no figure typed by hand. Read through scripted hands (`TLHand`): the newcomer figure is an upper bound on a real newcomer. Re-read with `--compare`.

game.shield_wall 0.1.1 at 63c87f95, pack tree eb59354e4f; 12/20/32/40 seeds a cell; wins of n (Wilson 95 %)

| level | idle | newcomer | regular | sharp | perfect |
|---|---|---|---|---|---|
| l0 | 0 of 40 (0..9) | 40 of 40 (91..100) | 20 of 20 (84..100) | 20 of 20 (84..100) | 20 of 20 (84..100) |
| l1 | 0 of 40 (0..9) | 15 of 20 (53..89) | 37 of 40 (80..97) | 20 of 20 (84..100) | 20 of 20 (84..100) |
| l2 | 0 of 12 (0..24) | 11 of 12 (65..99) | 12 of 12 (76..100) | 12 of 12 (76..100) | 12 of 12 (76..100) |
| l3 | 0 of 32 (0..11) | 6 of 12 (25..75) | 10 of 12 (55..95) | 31 of 32 (84..99) | 11 of 12 (65..99) |
