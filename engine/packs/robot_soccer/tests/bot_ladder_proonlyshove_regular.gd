extends "support/ladder_hand.gd"
## The ablation cell (stair step 5): pro x regular with only driving and shove (every other verb taken away).


func _init() -> void:
	level = "pro"
	hand_profile = "regular"
	remove = ["boost", "kick", "pass", "bump", "tackle"]
