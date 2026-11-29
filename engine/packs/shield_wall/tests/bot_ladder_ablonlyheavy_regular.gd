extends "support/pilot.gd"
## The mechanic matrix (stair step 5): level 1, the regular hand with ONE verb, heavy (and walking).


func _init() -> void:
	level = 1
	hand_profile = "regular"
	only = ["heavy"]
