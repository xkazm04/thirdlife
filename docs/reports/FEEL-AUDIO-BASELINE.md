# Feel and audio: the mix of seven games, recorded (WP-04-02, night of 5 Dec 2026)

The ear instrument of plan 04 (`docs/plans/week-2026-12-01/04-feel-audio.md`, target T5): one command records a pack's
sound for N frames of one of its bots, one prints the mix figures. No builder can hear; these are levels, not taste.

```
bash docs/shifts/2026-12-05-night/tools/slot.sh 1 sound -- bash engine/tools/audio/record.sh engine/packs/<pack> .tl/audio/<pack>.wav 3600 <test>
py engine/tools/audio/mix.py .tl/audio/<pack>.wav
```

`record.sh` plays the bot in a window through Godot's movie writer at a fixed 60 frames a second (the sound goes into
the movie, not to the sound card: a loaded machine is slow, never wrong), keeps the sound as 16-bit wav and deletes the
movie; `KEEP_MP4=1` also writes an mp4 with picture and sound. `mix.py` reads the wav with the functions of
`engine/tools/arena/loudness.py` (lane K6). Nothing is normalised. Wav files stay under `.tl/audio/` (not in the repo).

## The figures (60 s from frame 0, seed 1, main at 17692ac2: the sound bank of WP-04-03/04 in; recorded 6 Dec 00:41-01:12, and the
engine code the games run is unchanged on main since: only three README files moved)

Levels in dBFS. Median second = the bed; loudest / quietest tenth = the mean of the loudest / quietest 6 seconds;
silent = the share of seconds under -50 dBFS; bands = under 300 Hz / 300 Hz to 3 kHz / over 3 kHz.

| Game | Bot | Median second | Loudest tenth | Quietest tenth | Whole | Peak | Silent | Bands |
|---|---|---|---|---|---|---|---|---|
| hokej | `tests/bot_match_hand.gd` | -27.3 | -21.2 | -31.4 | -26.0 | -3.8 | 0 % | -32.6 / -27.8 / -39.5 |
| hokej, main bc2fe503 (no limiter) | `tests/bot_match_hand.gd` | -27.3 | -21.2 | -31.4 | -26.0 | -3.8 | 0 % | -32.6 / -27.8 / -39.5 |
| robot_soccer | `tests/bot_first_match.gd` | -30.3 | -19.7 | -33.2 | -26.5 | -3.6 | 0 % | -33.6 / -28.9 / -44.3 |
| arsenal_hockey | `tests/bot_first_match.gd` | -26.6 | -19.2 | -30.6 | -24.6 | -3.8 | 0 % | -31.5 / -26.5 / -39.5 |
| half_court | `tests/bot_playtest_newcomer.gd` | -180.0 | -38.2 | -180.0 | -46.3 | -24.1 | 80 % | -57.7 / -48.3 / -85.0 |
| bumper_kart_football | `tests/bot_first_match.gd` | -49.3 | -20.7 | -180.0 | -28.7 | -4.3 | 47 % | -43.1 / -30.5 / -44.0 |
| shield_wall | `tests/bot_clumsy.gd` | -35.0 | -20.1 | -132.2 | -27.1 | -6.0 | 13 % | -38.6 / -28.9 / -46.1 |
| biplane_duel (20 s: its bot ends at frame 1200) | `tests/bot_verbs.gd` | -43.6 | -39.9 | -67.7 | -43.2 | -14.7 | 5 % | -45.0 / -47.4 / -72.7 |

## What the figures say

- **The instrument reproduces K6's figure.** Hokej's median second is -27.3 dB against K6's -27.1
  (`docs/shifts/2026-11-24-night/lanes/K6-arena/REPORT-r3.md`: 4500 frames of the same bot; here 3600), peak -3.8 against -3.8.
- **The limiter on Master (WP-04-03, a hard limiter at -1 dBFS) leaves hokej's mix as it was.** The same 3600 frames on
  main at bc2fe503 (before the bank and the limiter) give the same figures to 0.1 dB; per second the two differ by at
  most 0.13 dB (mean 0.013 dB). Hokej's peak is -3.8 dBFS, under the ceiling, so the limiter never acts on it.
- **Three rink-core games carry a bed; the other four go quiet between events.** Half-court is silent in 48 of 60
  seconds (median second at the floor of the meter, -180 dB: no sound at all), bumper-kart football in 28, shield wall
  in 8, biplane duel in 3. Their loud events still reach -20 dB (half-court only -38): what is missing is the bed, not
  the events. This is the gap WP-04-05 (shield wall) and WP-04-06 (half-court) fill with `bed_crowd`.
- **Biplane duel is flat:** its loudest tenth is only 3.7 dB over its median (the engine tone restarted every 9
  frames fills every second at one level), so its events do not stand out (WP-04-11, below the plan's cut line).
- The bots: hokej's is K6's reference bot; the others are the manifest bot that plays a round from the start
  (robot soccer, arsenal hockey and karts `bot_first_match`, half-court `bot_playtest_newcomer`, shield wall
  `bot_clumsy` at level 0 with a regular hand, biplane `bot_verbs`). A first minute includes each game's opening.

## Against T5 (plan 04 section 3)

T5's bar for a 60 s newcomer round: peak at or under -1 dBFS; no live second under -50 dBFS; median second within 6 dB of
hokej's (-27.3); loudest tenth at least 5 dB over the median.

| Game | Peak | No silent second | Median within 6 dB | Loudest tenth 5 dB over | T5 |
|---|---|---|---|---|---|
| hokej | yes (-3.8) | yes | (the reference) | yes (6.1) | met |
| robot_soccer | yes | yes | yes (3.0 under) | yes (10.6) | met |
| arsenal_hockey | yes | yes | yes (0.7 over) | yes (7.4) | met |
| half_court | yes | no (80 %) | no | (no median) | not met |
| bumper_kart_football | yes | no (47 %) | no (22.0 under) | yes | not met |
| shield_wall | yes | no (13 %) | no (7.7 under) | yes (14.9) | not met |
| biplane_duel | yes | no (5 %) | no (16.3 under) | no (3.7) | not met |

WP-04-05 and WP-04-06 re-record shield wall and half-court against this table.

## After WP-04-05 (shield wall's sounds, 7 Dec)

The same bot (`tests/bot_clumsy.gd`, 3600 frames, seed 1) after shield wall's feel sheet (`data/feel.json`) and its
crowd bed: median second -28.0 dB (was -35.0), loudest tenth -17.8 (10.2 over the median), quietest tenth -36.4, whole
-24.4, peak -1.0 dBFS (the Master limiter's ceiling), silent seconds 0 % (was 13 %). T5 met. A first take with the bed
at -20 dB gave -34.6 and 2 silent seconds: the crowd bed file itself is quiet (-35.8 dB RMS), so the sheet plays it at
0 dB rising to +6 dB with the fight (over the cue's own -6 dB).

## After WP-04-11 (biplane duel's sounds, 7 Dec)

Your engine is a held `prop_drone` whose pitch and level follow speed and boost (it was a 400 ms tone restarted every 9
frames), Vesper's drone fades with distance, the wind follows speed, every shot is a `gun`. The same bot as the baseline
(`tests/bot_verbs.gd`, 20 s: it ends at frame 1200): median second -29.5 dB (was -43.6), loudest tenth -26.4 (3.1 over
the median; was 3.7), quietest tenth -31.6, peak -10.3 dBFS, silent seconds 0 (was 1). This bot flies with the ACE on
your tail the whole time, so the level hardly varies: the loudest-tenth line of T5 is not met by it. The scripted scenes
of `tests/bot_feel.gd` (guns, a roll, a loop, the boost, a kill, a ram, a skid; 13 s): median -30.4, loudest tenth
-21.0 (9.4 over), peak -4.6, silent 0: T5 met. A first take with the drone at -4..+2 dB gave a median of -14.8 (12.5 dB
over hokej) and a flat mix; the sheet's levels were cut twice to these.
