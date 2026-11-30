extends "support/hand_pilot.gd"
## Ablation cell: ACE level, sharp hand, every verb but brake (the mechanic matrix, step 5).


func _init() -> void:
	level = 2
	hand_profile = "sharp"
	verbs["brake"] = false
