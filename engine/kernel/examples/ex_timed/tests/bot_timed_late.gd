extends "bot_timed.gd"
## Bot (WP-05-03): a regular hand told of each crossing only 3 frames ahead (a cue too late to time): tap_at falls back
## to a plain reaction from the cue.


func _init() -> void:
	profile = "regular"
	mode = "late"
