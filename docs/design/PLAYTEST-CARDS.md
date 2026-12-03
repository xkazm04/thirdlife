# Playtest cards (WP-01-12, night of 2 Dec 2026)

One card a game, for a person's hand (`docs/design/METHOD.md` section 12). A card holds what the game promises, what
changed since the last build a person saw, what to watch for and how to answer. Nothing on a card says whether the
game is fun: the person playing it says that. Every figure names its hand and seeds and comes from a scripted or a
planning hand, never from a person.

## Robot soccer (`engine/packs/robot_soccer`, `game.robot_soccer` 0.2.0, main `055d1fd1`)

**Who has played it:** nobody. Status: unplayed by a person.

**Play:** `tl play robot_soccer`, or its row in the Dungeons menu. Start at ROOKIE (HOME lights it). Five minutes,
then the three questions below, then "stop or play again". Keys: W A S D drive; the mouse aims the kicking foot; left
button kicks with the ball (hold: harder and higher), shoves without it; right button passes with the ball, bumps without
it; Space tackles; Shift boosts; Ctrl brakes; wheel / E feint and spin; R a new match.

**The promise** (`docs/design/ROBOT-SOCCER.md` section 1):

```
FANTASY: I'm the striker bot: I ram through traffic, line up the big goal and hammer the ball in before their robots bash me off it. Sensation, challenge.
30 SECONDS: 0-5 s kickoff, you boost to the ball and touch it first; 5-15 s you carry past a slow rookie robot; 15-30 s at the big goal the screen says KICK, you press, it flies in, the horn sounds.
KILL IF: a newcomer drives the ball at the goal three times and never learns that it must be kicked.
KILL IF: the hammer flattens you and you cannot say which robot swung.
KILL IF: robots bunch in one knot round the ball so nobody drives into open grass.
KILL IF: at 0:2 after a minute nobody believes the match can turn.
```

The second KILL IF has nothing to judge in this build: the hammer was measured and rejected (R3), so there is none.

**What changed since the night of 29 Nov** (one line each, as a player would feel it):
- R1 (kept): the ball stops on their goal line when you drive it in; you have to kick it. At the line the bar under the
  score says KICK IT IN: LEFT BUTTON.

**Two asks for your hand:**
1. **The kick hint.** It shows after 20 frames at the line, stays at least 90 frames (1.5 s), at most three times a
   match. The bots' figure: without the hold it flashed for 9 to 12 frames, because a robot is stripped at the line
   almost at once (the newcomer hand without the kick, two whole rookie matches). Does it teach, or does it nag? Too
   long, too short? (`data/kick_hint.json`: `hold_frames`, `frames`, `max_a_match`).
2. **The tackle (Space): keep or cut?** Taken away alone, it costs neither scripted hand anything (lab, pro, 100
   seeds: planning hand -1.0 points of wins, thirdjam's playtester +1.0). The shove matters in both hands. The design
   page lists the tackle as a cut for you to decide (`ROBOT-SOCCER.md` section 7, R2). Did you press Space, and did it
   ever do something you wanted?

**Also watch for** (each measured by a hand, not by a person):
- How often you are knocked down. Thirdjam's regular hand is knocked down 4.4 times a match at pro (100 seeds), above
  the design's bar of 3. Do the knockdowns feel like moments or like a rhythm?
- The camera in the corners and by the goal frame (the night's lane, its question 1).

**After five minutes, three questions** (METHOD section 12):
1. What were you doing?
2. What was the best moment?
3. What was the worst?

Then: **stop or play again?**

**What no machine judged** (`docs/GAME-QUALITY.md` section 10, the items only a person passes):
- 2: with no opponent or goal, do you keep using the verb for 30 s or more?
- 4: do the rules fit in one sentence shown in the first 5 s?
- 13: do most losses have a cause you can name?
- 21: is the variation something you see, not only numbers?
- 26: can you read the score, the threat and the goal at a glance?
- 28: would a 10-second clip of the best moment make sense to a non-player?
- 30: offered "stop or play again", did you play again?

**Record:** who played, the build sha (`055d1fd1` or later), how long, the best and the worst moment, which KILL IF you
saw. The worst line is the next change.

## Hokej

Placeholder: this card is not written tonight (the owner's ruling of 1 Dec: hokej is not a focus this week).

## Half-court

Placeholder: this card is not written tonight (its first-match package, WP-01-10, has not been built).

## Bumper-kart football

Placeholder: this card is not written tonight (its first-match package, WP-01-11, has not been built).
