extends "support/hand_pilot.gd"
## Ablation cell: ACE level, sharp hand, steering and boost only (the mechanic matrix, step 5).


func _init() -> void:
	level = 2
	hand_profile = "sharp"
	for v: String in ["guns", "boost", "brake", "roll", "loop"]:
		verbs[v] = v == "boost"
