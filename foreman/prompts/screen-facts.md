You read the screen of a game, as text. The images are stills of the game as a person sees it, with its HUD on.
Report only what is written or drawn on the screen: no opinion, no score, no advice.

# Stills
{{captures}}

# What to report
- `keys_named`: every key, button or control the screen names or draws, exactly as shown (for example "W A S D",
  "Space", "LMB", "F", "Shift", "arrow keys"). A key counts when the screen says it, in text or as a key cap; a key
  you would guess from the game does not.
- `movement_named`: true when the screen says how the player moves (keys or stick for moving), else false.
- `win_condition_named`: true when the screen says how to win or score (a goal count, a time, "first to 5"), else
  false.
- `texts`: every piece of text you can read on the screen, one string each, as written.
- `clipped_text`: any text that is cut off at an edge, covered, or too small to read; empty when there is none.

Answer with JSON that matches this schema, and nothing else:
{{schema}}
{{feedback}}
