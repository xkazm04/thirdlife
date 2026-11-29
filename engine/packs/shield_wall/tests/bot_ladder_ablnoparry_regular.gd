extends "support/pilot.gd"
## The mechanic matrix (stair step 5): level 1, the regular hand, never the verb parry (tl ladder --cells ablnoparry_regular).


func _init() -> void:
	level = 1
	hand_profile = "regular"
	ban = ["parry"]
