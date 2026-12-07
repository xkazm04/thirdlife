LANDABLE: the broadcast HUD taught to cards, the new-pack scaffold and the Foreman's builders (lane look, day of 7 Dec)

What:
1. Cards (engine/cards; versions +0.0.1): knock_down, timed_drive, two_sides_ball, team_possession: juice[0] now says
   "The screen is a sports broadcast (TLHud, kernel 1.41): one score bar at the top centre (score_bar), the keys on a
   strip at the bottom left (set_controls with the strip), at most two status rows (set_status), one banner at a time
   (banner): low while play runs, small on top for a call, the centre band only while play has stopped ...", keeping
   the YOU ARE and safe-area clauses; first_minute hint lines become the key strip; end screens become a held centre
   banner; score readouts become the score bar. duel: its banner line says low during the fight, centre only while
   play stops, plus the bar, status rows and strip. two_sides_ball's api adds TLHud.score_bar, banner, set_controls
   (seed_paddle uses them). rink_core (the hockey family's core card) unchanged; team_possession says the house
   hockey keeps its own HUD.
2. Scaffold (devx/templates/pack): main.gd builds a one-side score bar (BALLS, score, clock up), set_controls with the
   strip, a low banner "2 OF 3 HOME" per ball, "ALL HOME" as a held centre banner; pack.json kernelApi 1.41; README.
3. Foreman: prompts/builder.md "Words on the screen: a sports broadcast" (bar, strip, status, banner places, equal
   priority waits so a newer moment clears first; hockey family keeps its own); juice_pass.md item 5 "AN IMPACT WORD"
   (a tag or a low banner, never a centre banner while play runs); src/templates.ts the duel's show.gd role;
   docs/GAME-QUALITY.md one line (the first phase's HUD is the kit). Tests changed with the rule (named): d27 5 checks
   the new builder wording and, for every card without a core, the banner rule (rink_core keeps the old one);
   juicepass 4 looks for "AN IMPACT WORD" in place of "WORD MID-SCREEN".

Acceptance
- tl cards check: PASS shape, references, coverage.
- tl new pack demo_hud (in .tl): lint, smoke, bot PASS ("1 ball(s) past the finish line after 1 nudges"); stills
  stills/new-pack-template-hud-f300-520-700.jpg (2 OF 3 HOME low; ALL HOME centre; the bar and strip).
- foreman npm run build + npm test (slot k=1): 604 tests, 598 pass, 0 fail, 6 skipped (after the last edit).
- Fast tier: PASS 6/6 steps.

Behaviour: no game changes (cards, a template, prompts). A Foreman builder and a new pack from tl new now start on the
kit. No hash moves (no house pack touched).
Questions: contracts/CARDS.md may want one line that a card's juice names the broadcast kit (Director's file).
