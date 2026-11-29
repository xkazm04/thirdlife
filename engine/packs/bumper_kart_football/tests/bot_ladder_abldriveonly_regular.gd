extends "support/pilot.gd"
## The mechanic matrix by ablation (step 5), cell driveonly: a whole one-against-one match (RL's Duel: the hand's own result,
## not two mates') against a pro rival, p1 through the regular hand with only the verbs this cell leaves it (the rival
## keeps all its own). tl ladder runs it over N seeds.


func _init() -> void:
	rung = "pro"
	hand_profile = "regular"
	size = 1
	hand_verbs = HAND_CELLS["driveonly"]
