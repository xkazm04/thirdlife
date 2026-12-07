extends Node
## WP-01-11, the first match (a newcomer's first minute, by the keys, no hand): every check is a frame of the real game.
##   1. no key: the bots play at ROOKIE and, during the first countdown, the level line names the keys ("1 2 3: LEVEL")
##   2. level_2 during that countdown: PRO, and match_index unchanged (nothing happened yet: no restart)
##   3. level_3 while live: nothing changes, and the level line no longer offers 1 2 3
##   4. R tapped while live: nothing; R held while live: no new match before 45 frames, one new match by 60
var ctx
var fails: Array = []
var notes := {}
var done := false
var mark := {}

func _bot_setup(c) -> void:
	ctx = c


func _line(id: StringName) -> String:
	for h in ctx.huds:
		if is_instance_valid(h) and h.text_of(id) != "":
			return h.text_of(id)
	return ""


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	if frame == 2:
		notes["first_line"] = _line(&"level")
		_check(str(s["level"]) == "rookie", "1: a fresh start plays at %s, not rookie" % str(s["level"]))
		_check(str(s["phase"]) == "countdown" and _line(&"level").contains("ROOKIE") and _line(&"level").contains("1 2 3"),
			"1: in the first countdown (phase %s) the level line says '%s'" % [str(s["phase"]), _line(&"level")])
		mark["index"] = int(s["match_index"])
		ctx.input.tap(&"level_2")
	elif frame == 5:
		_check(str(s["level"]) == "pro" and int(s["match_index"]) == int(mark["index"]),
			"2: level_2 in the countdown gave %s, match_index %d -> %d" % [str(s["level"]), int(mark["index"]), int(s["match_index"])])
	elif not mark.has("live") and str(s["phase"]) == "live":
		mark["live"] = frame
	elif mark.has("live"):
		var t: int = frame - int(mark["live"])
		if t == 30:
			notes["live_line"] = _line(&"level")
			_check(not _line(&"level").contains("1 2 3"), "3: while live the level line still offers 1 2 3: '%s'" % _line(&"level"))
			ctx.input.tap(&"level_3")
		elif t == 33:
			_check(str(s["level"]) == "pro", "3: level_3 while live changed the level to %s" % str(s["level"]))
			mark["index"] = int(s["match_index"])
			ctx.input.tap(&"restart")
		elif t == 45:
			_check(int(s["match_index"]) == int(mark["index"]), "4: a tap of R while live started a new match")
			ctx.input.press(&"restart")
		elif t == 45 + 44:
			notes["before_45"] = int(s["match_index"]) - int(mark["index"])
		elif t == 45 + 60:
			ctx.input.release(&"restart")
			var got: int = int(s["match_index"]) - int(mark["index"])
			_check(int(notes["before_45"]) == 0 and got == 1, "4: R held: %d new matches before 45 frames, %d after 60 (want 0 and 1)" % [int(notes["before_45"]), got])
			done = true
	if frame > 2400 and not done:
		fails.append("the sequence did not finish by frame 2400 (phase %s)" % str(s["phase"]))
		done = true


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	return {"ok": fails.is_empty(), "summary": "first match: %s" % ("all 4 checks hold" if fails.is_empty() else "; ".join(fails)), "notes": notes}
