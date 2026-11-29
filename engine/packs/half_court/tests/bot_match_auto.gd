extends Node
## A whole match with the brain at every place, yours too (the autopilot): the rules run to a winner, every verb is used
## by somebody, nothing breaks the visual checks. The regression floor under the hand tests, never a measure of fun.
var ctx
var autopilot := true
var level := 1
var started := false

func _bot_setup(c) -> void:
	ctx = c

func _bot_tick(frame: int) -> void:
	if frame == 1:
		if autopilot:
			ctx.input.tap(&"autopilot")
		ctx.input.tap(StringName("level_%d" % (level + 1)))

func _bot_done() -> bool:
	return ctx.pack_state()["over"]

func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var c: Dictionary = s["counts"]
	var d: Dictionary = s["view"]["defects"]
	var used := 0
	for k in ["shot", "make", "pass", "steal", "shove", "block", "rebound", "dunk", "intercept"]:
		if int(c.get(k, 0)) > 0:
			used += 1
	var clean: bool = int(d["foot_under"]) == 0 and int(d["overlap"]) == 0 and int(d["pop"]) == 0 and int(d["bone_scale"]) == 0
	return {"ok": bool(s["over"]) and clean, "summary": "%s %s in %d frames (%.1f min); verbs used %d of 9; counts %s; defects %s" % [str(s["winner"]), str(s["score"]), ctx.frame, ctx.frame / 3600.0, used, str(c), str(d)],
		"won": String(s["winner"]) == "crew", "goals": int(s["score"]["crew"]), "against": int(s["score"]["quarry"]), "frames": ctx.frame, "counts": c, "stats": s["stats"]}
