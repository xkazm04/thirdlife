Lane sound, night of 6 Dec, round 5 (last): WP-04-12 the spec and the prompts say what now exists

Acceptance (plan 04, WP-04-12): node devx/bin/tl.mjs arch PASS (api-index-fresh, reports-index-fresh: 87 reports);
node devx/bin/tl.mjs check --tier fast 6/6 PASS; foreman npm test (the juice-pass prompt changed): 600 tests, 594 pass,
0 fail, 6 skipped (a first run failed 2: row 24 tagged [H] put item 24 into the critic's never-judge list, which
n4.test pins; row 24 now reads [C]; [B], so the critic still judges it from strips).

Changed files (docs and one prompt; no code)
- engine/kernel/API.md section 17: "HUD and audio are stand-ins" becomes "The HUD is a stand-in"; audio plays the
  kernel's sound bank (section 35); what is missing is house music, voice outside the rink core, placed loops.
  (Sections 12, 13, 28, 32, 35 and 38 were read whole; they already name the calls of 1.34 to 1.40.)
- docs/GAME-QUALITY.md section 2: the whiff line names its cue (`whoosh_light` or a `step`, never the hit's); a new line
  "Sound answers every verb within 2 frames; different outcomes sound different; a repeated cue has takes" with the
  calls, data/feel.json and tests/bot_feel.gd; section 10 row 24: Verify "[C]; [B] for the count", Who "critic on strips;
  tests/bot_feel.gd counts the channels on the TLFeel ledger (whether it feels good stays a person's)". (The shake line became shares in WP-04-09.)
- engine/packs/README.md: a section "Sound and feedback" (feel sheet, sound.gd, bot_feel, the ear instrument).
- foreman/prompts/juice_pass.md (the plan handed this text to area 09; tonight's ask was "docs and prompts"): item 1's
  tap shake as `shake_share(0.005, 8)`; item 4 `ctx.cameras.shake_share` 0.025-0.045 and the lens kick noted with
  `TLFeel.note(&"lens", ...)`; item 5 `TLFeel.note(&"word", text)`; item 6 `TLAudio.play(cue, position, db,
  {"strength": k})` with the bank's cues by role, `TLAudio.loop`, each outcome its own cue, the slow beat noted with
  `TLFeel.note(&"hold", ...)`. The nine part names and the JUICE: checklist line, which juicepass.ts and its test read,
  are unchanged.
- new docs/reports/FEEL-AUDIO.md: the plan's targets T1 to T7 before and after, what exists, what is handed on
  (juicepass.ts may read bot_feel metrics instead of the JUICE: line; WP-04-06 / 07 next night; proc_sim's preset read).
- docs/generated/REPORTS.md (tl arch --index).

Behaviour: none. No state hash can move (no engine code changed).

Not done tonight: WP-04-06 (half-court), WP-04-07 (karts), WP-04-10 (bodies in front of the lens fade). Next three
things this lane would do: WP-04-06 and WP-04-07 from their drafts (half-court's sheet and sound.gd are written under
the lane's .tl/hold), then WP-04-10.
