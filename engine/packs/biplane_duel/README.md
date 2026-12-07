# Biplane Duel (house game)

You (orange) against Celeste Vesper (blue) over the harvest valley. Best of three rounds; a round ends when a plane is
shot down (it corkscrews to the ground) or when the 90 s clock runs out (more hull takes it). Rebuilt by hand on the
night of 29-30 Nov 2026 from the Create game (v0.1.11): the look is kept, the flight law, the guns, the rival and the
rules are new (lane G-plane, `docs/shifts/2026-11-29-night/lanes/G-plane/PROOF-G-plane.md`).

## Keys (the key strip shows the first six; Esc's card lists them all)

| Key | Does |
|---|---|
| ARROWS or W A S D | steer: LEFT / RIGHT turn (the plane banks), UP climbs, DOWN dives |
| SPACE (hold) | guns: 12 rounds a second, tracers you can see |
| SHIFT (hold) | boost: +52 % speed while the energy bar lasts (3 s) |
| CTRL (hold) | brake: down to 2/3 speed, a chaser overshoots |
| Q | barrel roll: 0.6 s jink of 9 m sideways; bullets pass through you in the middle of it (25 energy) |
| E | loop: 1.6 s somersault back onto your heading; a close chaser flies under you (35 energy) |
| 1 2 3 | Vesper's level: ROOKIE, PRO, ACE (starts a new match) |
| R | a new match |

A roll or loop pressed while another is flying waits and flies after it (never dropped; "ROLL QUEUED" on top);
without the energy the ENERGY row turns red and a banner names the verb.

## The screen (7 Dec, the broadcast kit of kernel 1.41; `scripts/hud.gd`)

The score bar top centre (YOU | score | clock or PRACT | score | VESPER, both hulls as thin meters under the names, the
round and Vesper's level under the clock), ENERGY and KM/H rows bottom right, the key strip bottom left, one banner at
a time (ROUND n and the round and match results in the centre while play waits; SHOT DOWN, YOU ARE HIT, ON YOUR TAIL,
NOT ENOUGH ENERGY, STALL low; EDGE OF THE VALLEY and a queued move small on top). On the world, as aiming aids: the gun
cross, Vesper's box with her distance and the lead ring, the edge arrow when she is out of the picture, HIT over her.

## How it flies (data/tune.json)

- Speed is energy: the throttle settles you at 30 m/s; climbing pays for height with speed (g = 9.81), diving gives it
  back; a hard turn bleeds 2 m/s2. Below 17 m/s you stall: the nose drops and the stick goes soft until 21 m/s.
- The turn rate peaks at the corner speed (30 m/s, 90 deg/s): slower has less lift, faster is held by g (60 deg/s at
  boost speed). A full sustained turn takes 4.6 s.
- Rounds fly at 150 m/s past your own speed, so a crossing target needs lead: the white ring ahead of Vesper is where
  to put the cross; it turns red when you are on it.
- The valley is a 150 m circle with a 105 m ceiling; the edge wind turns you home; the ground skids you up (6 hull).

## The rival

`scripts/pilot.gd`. One mind for every level; a level is easy by clumsiness, never by absence: she always flies, chases,
shoots back and defends. ROOKIE / PRO / ACE: decides every 22 / 14 / 10 frames; aims within 7 / 4.5 / 3.4 degrees (fires inside 25 / 6 / 4.5) with
50 / 80 / 100 % of the lead (the rookie keeps her last look between decisions); pulls 75 / 80 / 100 % of the stick;
notices you on her tail after 45 / 25 / 14 frames, breaks toward you for at most 150 / 200 / 240 frames, then reverses
into you; rolls and loops off your guns 10-0 / 30-12 / 40-20 % of the looks; boosts from PRO, brakes at ACE.

Through a person's hand (TLHand, 6 seeds each, wins of a best-of-three; lane ladder H and I): ROOKIE idle 0, newcomer 6,
regular 6, sharp 6, perfect 6; PRO idle 0, newcomer 3, regular 6, sharp 6, perfect 5; ACE idle 0, newcomer 0, regular 1,
sharp 2, perfect 4. ROOKIE sprays from a 25 degree cone (she shoots back, mostly misses); inside 15 m and closing any
pilot pulls up and away; the brake is a defender's verb.

## What you hear (`data/feel.json`, `scripts/sound.gd`; held by `tests/bot_feel.gd`; WP-04-11)
Cues of the kernel's sound bank (hear each on the sound board, Dungeons menu). Every shot and every event below is heard
within 2 frames.

| Moment | Sound |
|---|---|
| always | your engine: `prop_drone` held, pitch 0.8 to 1.4 and level -20 to -14 dB by speed (20 to 46 m/s), +0.15 pitch while the boost burns; Vesper's drone a second loop, -24 dB within 40 m fading to -40 dB at 300 m; `wind` -30 to -18 dB by your speed (all over the cues' own levels) |
| a shot | `gun` (yours -3 dB, hers -4 dB at her plane) |
| a hit; shot down; the crash | `impact_parry` soft; `cannon` + `impact_big`; `wall_crash` |
| a ram; a ground skid | `bump` + `impact_big`; `impact_block` |
| a roll, a loop | `whoosh_heavy` |
| a stall; a dodged burst | `power_off`; `whoosh_light` |
| FIGHT; a round won or lost; the match | `buzzer`; `buzzer` + `sting_win` / `sting_lose`; `sting_win` / `sting_lose` |

## Tests (tests/, the gate runs the manifest's)

| Test | Step | Holds |
|---|---|---|
| `bot_gym.gd` | 1 gym | every key answers in 1-3 frames; speed, boost, brake, turn, stall, roll, loop against the tempo rows; buffered presses; per-frame visual checks (nothing under the ground, rigid frame, no pop, no camera jump) |
| `bot_shot.gd` | 2 object | the shot: flight time, range, lead vs no lead, the roll's dodge window |
| `bot_contact.gd` | 3 contact | frame timelines of a hit, a shot down, a ram and a ground skid |
| `bot_feel.gd` | sound | the feel sheet held through the TLFeel ledger: every shot, hit, shot down, crash, ram, skid, roll and loop answered by a sound in 2 frames; the engine loops from the first frame |
| `bot_verbs.gd` | 5 verbs | the ACE 25 m on your tail: roll, brake and loop each cut her hits against no answer (34 -> 14 / 21 / 5 in 5 s) |
| `bot_ladder_<level>_<hand>.gd`, `bot_ladder_prono<verb>_regular.gd`, `bot_ladder_proonly<verb>_regular.gd` | 4 bots, 5 ablation | one match through TLHand (idle, newcomer, regular, sharp, perfect) at each level; NOT in the manifest: `tl ladder --pack engine/packs/biplane_duel --seeds N --par K` finds them on disk and runs them in a copy it stages at `.tl/ladder/biplane_duel/` (the ablation cells print apart from the grid; `--against last` gives before -> after). The pilot's own draws are seeded without the hand's name, so every hand flies one plan (0.2.1) |

Drills (actions without a key, for tests): `drill_gym`, `drill_ahead`, `drill_far`, `drill_cross`, `drill_tail`,
`drill_behind`, `drill_merge`, `drill_ram`, `drill_ground`, `drill_down`: each stages one scene (main.gd `_drills`).

Switched off from the Create game (subtract before adding): the harpoon, the loop's REVERSED ring, deflect, the
lessons and the season modules, poise and composure.
