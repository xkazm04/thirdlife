extends "bot_trick_hip.gd"
## The hip check's control (scene plain_check: the same stand, no trick): the same slow approach and the same contact, no
## key pressed. Held: he stays up (a body that only skates into a man at walking pace does not fell him), so the hip
## check's knockdown is the trick's, not the contact's.


func _init() -> void:
	SCENE = "plain_check"
	END = 300
	KEY = &""
	EXPECT_DOWN = false
