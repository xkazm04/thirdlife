extends "support/hand_pilot.gd"
## Ablation cell: PRO level, regular hand, every verb but brake (the mechanic matrix, step 5).


func _init() -> void:
	level = 1
	hand_profile = "regular"
	verbs["brake"] = false
