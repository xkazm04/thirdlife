extends "bot_obj_shot.gd"
## The same shot with orange's back standing in the crease (scene shot_crease): held, the shot leaves as in the open scene
## and ends in a goal or a save (which one is the core's: a parked back is a body in the crease, not a goalie's read).


func _init() -> void:
	SCENE = "shot_crease"
	END = 420
	EXPECT_GOAL = false
