extends "support/ladder_hand.gd"
## The ablation cell (stair step 5): pro x regular with tackle taken away (support/ladder_hand.gd `remove`).


func _init() -> void:
	level = "pro"
	hand_profile = "regular"
	remove = ["tackle"]
