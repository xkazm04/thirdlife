extends "support/hand_pilot.gd"
## Ablation cell: PRO level, regular hand, steering and brake only (the mechanic matrix, step 5).


func _init() -> void:
	level = 1
	hand_profile = "regular"
	for v: String in ["guns", "boost", "brake", "roll", "loop"]:
		verbs[v] = v == "brake"
