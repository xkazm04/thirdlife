extends "support/pilot.gd"
## A whole round in a minute (the t_minute hook): the film of step 5 and the playtester's seat. p1 through a regular
## hand against the pro bots, 3 v 3, from the countdown to the end card.


func _init() -> void:
	rung = "pro"
	hand_profile = "regular"


func _hooks() -> void:
	super._hooks()
	ctx.input.tap(&"t_minute")
