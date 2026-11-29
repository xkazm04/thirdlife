extends "support/pilot.gd"
## The mechanic matrix (stair step 5): level 1, the regular hand, never the verb light (tl ladder --cells ablnolight_regular).


func _init() -> void:
	level = 1
	hand_profile = "regular"
	ban = ["light"]
