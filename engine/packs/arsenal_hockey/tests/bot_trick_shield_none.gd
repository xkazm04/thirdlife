extends "bot_trick_shield.gd"
## The shield's control (scene no_shield): the same stand with no trick. It always passes; its figures are the comparison.


func _init() -> void:
	SCENE = "no_shield"
	END = 420
	KEY_F = false
