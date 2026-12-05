extends Node
## Bot: nothing to play; done at frame 60.

var ctx
var frames: int = 0


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	frames = frame


func _bot_done() -> bool:
	return frames >= 60


func _bot_result() -> Dictionary:
	return {"ok": frames >= 60, "summary": "idle for %d frames" % frames}
