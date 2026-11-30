extends "support/pilot.gd"
## The mechanic matrix by ablation (step 5), cell onlyboost: a whole one-against-one match (RL's Duel: the hand's own result,
## not two mates') against an allstar rival (since 30 Nov 01:50: with every kickoff a 50/50 the pro rival no longer told the verbs apart), p1 through the regular hand with only the verbs this cell leaves it (the rival
## keeps all its own). tl ladder runs it over N seeds.


func _init() -> void:
	rung = "allstar"
	hand_profile = "regular"
	size = 1
	hand_verbs = HAND_CELLS["onlyboost"]
