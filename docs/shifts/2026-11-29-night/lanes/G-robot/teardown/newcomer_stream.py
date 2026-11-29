# A newcomer's 60 s on the Create robot soccer (step 0): only keys the screen names first, then the usual WASD a person tries.
import json, sys
ev = []
def tap(f, k, n=8): ev.extend([[f, "key", k, 1], [f + n, "key", k, 0]])
def hold(f, k, n): ev.extend([[f, "key", k, 1], [f + n, "key", k, 0]])
# 0-8 s: what the screen says ("Space: slide")
tap(60, "Space"); tap(150, "Space", 10); tap(260, "Space", 6)
# 8-20 s: a person tries W (not named), steering with A and D
hold(480, "W", 360); hold(560, "A", 40); hold(700, "D", 50)
tap(780, "Space", 8)
# 20-35 s: run with Shift (named only after a loss), hold Space to shoot ("Hold Space: shoot")
hold(1200, "W", 600); hold(1250, "Shift", 200); hold(1400, "Space", 50); hold(1500, "D", 30); hold(1600, "Space", 45)
# 35-45 s: F (hammer, "Hold F, let go: SMASH") and Q ("Hold Q, let go: YANK IT")
hold(2100, "F", 60); hold(2300, "Q", 40); hold(2400, "W", 240); hold(2450, "A", 30)
# 45-60 s: chase again
hold(2700, "W", 800); hold(2800, "D", 35); hold(2950, "Space", 10); hold(3100, "A", 40); hold(3200, "Space", 50)
ev.sort(key=lambda e: e[0])
json.dump(ev, open(sys.argv[1], "w"))
