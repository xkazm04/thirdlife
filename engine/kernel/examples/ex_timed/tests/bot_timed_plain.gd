extends "bot_timed.gd"
## Bot (WP-05-03, the red-first figure): a regular hand pressing with a plain tap() on the crossing frame, as the pilots
## did before tap_at: every press lands a whole reaction (8 to 13 frames) late.


func _init() -> void:
	profile = "regular"
	mode = "plain"
