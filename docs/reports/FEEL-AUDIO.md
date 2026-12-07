# Feel and audio: what plan 04 delivered (nights of 5 and 6 Dec 2026)

Plan: `docs/plans/week-2026-12-01/04-feel-audio.md`. Lane `sound`, nights of 5 and 6 Dec. Figures are bot and meter
readings (no builder can hear); the owner's ear is the bar, and on 6 Dec he ruled: "I can't judge long term each
sound, accept currently build shape": the bank stays as built, no per-cue verdicts.

## What now exists

| Package | What | Where |
|---|---|---|
| WP-04-01 | the feedback ledger: one row per feedback call, headless too (kernel 1.34) | `TLFeel`, API.md section 32, selftest 721 |
| WP-04-03 / 04 | the sound bank behind every `TLAudio` call: 54 cues (49 of thirdjam's renders, 8 kernel synths), takes, pitch spread, gap, voices, a -1 dBFS limiter; the sound board (kernel 1.37) | `engine/kernel/data/sounds.json`, `engine/kernel/audio/`, API.md section 35, selftest 722, `engine/kernel/examples/ex_soundboard` (exe: Dungeons, "Sound board") |
| WP-04-02 | the ear instrument: record a bot's round, read its mix | `engine/tools/audio/record.sh`, `mix.py`, `docs/reports/FEEL-AUDIO-BASELINE.md` |
| WP-04-05 | shield wall's feel sheet and crowd bed; light hits stop shaking | `engine/packs/shield_wall/data/feel.json`, `scripts/sound.gd`, `tests/bot_feel.gd` |
| WP-04-11 | biplane duel's feel sheet: a held engine drone, guns, every event | `engine/packs/biplane_duel/data/feel.json`, `scripts/sound.gd`, `tests/bot_feel.gd` |
| WP-04-09 | a shake as a share of the frame height (kernel 1.40); shield wall's shakes are shares | `ctx.cameras.shake_share`, API.md section 38, selftest 723 |
| WP-04-12 | the handbook, the API text, the packs' README and the juice-pass prompt say all of the above | `docs/GAME-QUALITY.md` section 2 and row 24, `engine/kernel/API.md` section 17, `engine/packs/README.md`, `foreman/prompts/juice_pass.md` |

Landed earlier: WP-04-08 (rink skins say what the caption says, 2 Dec). Not done: WP-04-06 half-court and WP-04-07
bumper-kart football (their packs were busy with other lanes both nights), WP-04-10 (a body in front of the lens fades).

## Targets, before and after (plan section 3)

| # | Target | Before | After |
|---|---|---|---|
| T1 | sound rows answered within 2 frames (`bot_feel` `sound_rows`) | shield wall 7 of 10 (the unchanged game; its bot then misdated releases), biplane 18 of 25 | shield wall 13 of 13, biplane 25 of 25; half-court and karts: not measured |
| T2 | distinct cues across contact outcomes | shield wall 1 (`hit_metal` for hit, block, parry, clash) | 4 (`impact_body`, `impact_big`, `impact_block`, `impact_parry`) |
| T3 | event to sound (frames) | never measured | 0 in both games (`event_to_sound_max_f`) |
| T4 | light contacts with a shake; whiffs with their own sound; whiff bursts | shield wall 1 of 1; 0 of 1; 0 | 0; 1 of 1; 0 |
| T5 | mix of a round (`FEEL-AUDIO-BASELINE.md`) | met by hokej, robot soccer, arsenal hockey; not by half-court (silent 48 of 60 s), karts, shield wall (median -35.0, 8 silent s), biplane (median -43.6) | shield wall met (median -28.0, 0 silent s, loudest tenth +10.2); biplane met on its feel scenes (median -30.4, +9.4), not on `bot_verbs` (+3.1: the ACE on your tail all the time) |
| T6 | determinism (`state_hash`) | | unchanged in every package: 24 of 24 (WP-04-01, WP-04-03/04 against main), shield wall 51 of 51 then 52 of 52, biplane 7 of 7 (each new `bot_feel` row accepted in `devx/hashes/`); `world = alone` 16 of 16 with the sound board |
| T7 | a person's ear | unheard | the owner accepted the bank as built (6 Dec); per-cue verdicts will not come |

The limiter on Master (WP-04-03) leaves hokej's mix as it was: the same 3600 frames before and after agree to 0.1 dB.

## Handed on

- To the Foreman (area 09): `foreman/src/juicepass.ts` could read a game's `bot_feel` metrics (`sound_rows`,
  `distinct_contact_cues`, `light_shakes`, `whiff_sounds`, `whiff_bursts`, `event_to_sound_max_f`) instead of the
  builder's own `JUICE:` line. The prompt (`foreman/prompts/juice_pass.md`) now names the calls.
- To the next night: WP-04-06 (half-court) and WP-04-07 (karts) are drafted; half-court records silence in 48 of 60
  seconds today.
- To area 06: `engine/kernel/proc/proc_sim.gd` reads `e["preset"]` of every record row; a `TLSound` row has `clip`
  instead (plan 04, F12).
