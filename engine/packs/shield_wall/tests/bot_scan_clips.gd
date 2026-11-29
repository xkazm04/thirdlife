extends Node
## A tool, not a test: the gym's clip scan for every fight clip (scripts/probe.gd scan). Its result is the per-tick
## socket log of each clip at 0.1 clip frame a tick, read to lay move timelines that do not pop (lane G-shield, step 1).
var ctx
var clips: Array = ["strike", "strike_heavy", "body_check", "block", "roll"]
var logs: Dictionary = {}
var done: bool = false


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if frame == 1:
		ctx.input.tap(&"probe")
	if frame == 2:
		ctx.input.tap(&"gym")
	var i: int = (frame - 20) / 420
	if frame >= 20 and (frame - 20) % 420 == 0 and i < clips.size():
		ctx.input.tap(StringName("scan_" + clips[i]))
	if frame >= 20 and (frame - 20) % 420 == 410 and i < clips.size():
		logs[clips[i]] = ctx.pack_state()["probe"]["scan_log"]
	done = frame > 20 + 420 * clips.size()


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	return {"ok": true, "summary": "scanned %d clips" % logs.size(), "logs": logs}
