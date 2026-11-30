# Biplane Duel (house game)

You (orange) against Celeste Vesper (blue) over the harvest valley. Best of three rounds; a round ends when a plane is
shot down (it corkscrews to the ground) or when the 90 s clock runs out (more hull takes it). Rebuilt by hand on the
night of 29-30 Nov 2026 from the Create game (v0.1.11): the look is kept, the flight law, the guns, the rival and the
rules are new (lane G-plane, `docs/shifts/2026-11-29-night/lanes/G-plane/PROOF-G-plane.md`).

## Keys (all on screen, always)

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

A roll or loop pressed while another is flying waits and flies after it (never dropped); without the energy the bar
turns red and names the verb.

## How it flies (data/tune.json)

- Speed is energy: the throttle settles you at 30 m/s; climbing pays for height with speed (g = 9.81), diving gives it
  back; a hard turn bleeds 2 m/s2. Below 17 m/s you stall: the nose drops and the stick goes soft until 21 m/s.
- The turn rate peaks at the corner speed (30 m/s, 90 deg/s): slower has less lift, faster is held by g (60 deg/s at
  boost speed). A full sustained turn takes 4.6 s.
- Rounds fly at 150 m/s past your own speed, so a crossing target needs lead: the white ring ahead of Vesper is where
  to put the cross; it turns red when you are on it.
- The valley is a 150 m circle with a 105 m ceiling; the edge wind turns you home; the ground skids you up (6 hull).

## The rival

`scripts/pilot.gd`. One mind for every level; a level is easy by clumsiness (decides every 26 / 14 / 7 frames, aims
within 9 / 4.5 / 2 degrees with 35 / 80 / 100 % of the lead, pulls 55 / 80 / 100 % of the stick, rolls and loops off
your guns less), never by absence: she always flies, chases and shoots.

## Tests (tests/, the gate runs the manifest's)

| Test | Step | Holds |
|---|---|---|
| `bot_gym.gd` | 1 gym | every key answers in 1-3 frames; speed, boost, brake, turn, stall, roll, loop against the tempo rows; buffered presses; per-frame visual checks (nothing under the ground, rigid frame, no pop, no camera jump) |
| `bot_shot.gd` | 2 object | the shot: flight time, range, lead vs no lead, the roll's dodge window |
| `bot_contact.gd` | 3 contact | frame timelines of a hit, a shot down, a ram and a ground skid |
| `bot_ladder_<level>_<hand>.gd` | 4 bots | one match through TLHand (idle, newcomer, regular, sharp, perfect) at each level; NOT in the manifest: run them with `tl ladder` on a copy whose manifest names them (lane tool `tools/ladder.sh`) |

Drills (actions without a key, for tests): `drill_gym`, `drill_ahead`, `drill_far`, `drill_cross`, `drill_tail`,
`drill_behind`, `drill_merge`, `drill_ram`, `drill_ground`, `drill_down`: each stages one scene (main.gd `_drills`).

Switched off from the Create game (subtract before adding): the harpoon, the loop's REVERSED ring, deflect, the
lessons and the season modules, poise and composure.
