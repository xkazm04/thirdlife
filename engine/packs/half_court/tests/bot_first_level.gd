extends Node
## WP-01-10, the first match (a newcomer's first minute, by the keys, no hand): every check is a frame of the real game.
##   1. no key: the level is ROOKIE (0) and the level line names ROOKIE and "1 2 3"
##   2. level_2 at frame 300 (0:0, the first 10 s): a new match at PRO
##   3. level_3 once the new match's clock is past 600 frames with the score still 0:0: nothing changes, the line drops "1 2 3"
##   4. a staged win (t_win) at PRO: the legend offers ENTER: NEXT LEVEL (ALL-STAR); level_1 after the end: a match at ROOKIE
##   5. a staged win at ROOKIE: ENTER: NEXT LEVEL (PRO); next: a match at PRO
##   6. R tapped during play: nothing; R held 45 frames during play: one new match
var ctx
var fails: Array = []
var notes := {}
var done := false
var mark := {}

func _bot_setup(c) -> void:
	ctx = c


# the level line as a person reads it: since the broadcast HUD (7 Dec) the bar's level chip and the key strip's rows
# (the level keys are a strip row while they work); before, one label of that id
func _line(id: StringName) -> String:
	for h in ctx.huds:
		if not is_instance_valid(h):
			continue
		var b: Dictionary = h.broadcast_state()
		if id == &"level" and String(b.get("level", "")) != "":
			var words := [String(b["level"])]
			for r: Array in b.get("strip", []):
				words.append("%s %s" % [String(r[0]), String(r[1])])
			return "   ".join(words)
		if h.text_of(id) != "":
			return h.text_of(id)
	return ""


func _starts(s: Dictionary) -> int:
	return int((s["counts"] as Dictionary).get("match_start", 0))


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	match frame:
		2:
			var line := _line(&"level")
			notes["first_line"] = line
			_check(int(s["level"]) == 0, "1: a fresh start is level %d, not ROOKIE (0)" % int(s["level"]))
			_check(line.contains("ROOKIE") and line.contains("1 2 3"), "1: the level line says '%s'" % line)
		300:
			mark["starts"] = _starts(s)
			ctx.input.tap(&"level_2")
		303:
			_check(int(s["level"]) == 1 and _starts(s) == int(mark["starts"]) + 1, "2: level_2 at frame 300 gave level %d, %d new matches" % [int(s["level"]), _starts(s) - int(mark["starts"])])
			mark["t2"] = frame
	if mark.has("t2") and not mark.has("t3") and int(s["clock"]) >= 650:
		mark["t3"] = frame
		mark["starts"] = _starts(s)
		notes["closed_at"] = {"clock": int(s["clock"]), "score": s["score"], "line": _line(&"level")}
		_check(not _line(&"level").contains("1 2 3"), "3: the line still offers 1 2 3 at clock %d: '%s'" % [int(s["clock"]), _line(&"level")])
		ctx.input.tap(&"level_3")
	elif mark.has("t3") and frame == int(mark["t3"]) + 3:
		_check(int(s["level"]) == 1 and _starts(s) == int(mark["starts"]), "3: level_3 at clock %d changed the level to %d (%d new matches)" % [int(notes["closed_at"]["clock"]), int(s["level"]), _starts(s) - int(mark["starts"])])
		ctx.input.tap(&"t_win")
	elif mark.has("t3") and frame == int(mark["t3"]) + 6:
		notes["legend_pro_win"] = String(s["view"]["legend"])
		_check(bool(s["over"]) and String(s["winner"]) == "crew", "4: the staged win did not end the match for the crew")
		_check(String(s["view"]["legend"]).contains("ENTER: NEXT LEVEL (ALL-STAR)"), "4: after a win at PRO the legend says '%s'" % String(s["view"]["legend"]))
		ctx.input.tap(&"level_1")
	elif mark.has("t3") and frame == int(mark["t3"]) + 9:
		_check(int(s["level"]) == 0 and not bool(s["over"]), "4: level_1 after the end gave level %d (over %s)" % [int(s["level"]), str(s["over"])])
		ctx.input.tap(&"t_win")
	elif mark.has("t3") and frame == int(mark["t3"]) + 12:
		notes["legend_rookie_win"] = String(s["view"]["legend"])
		_check(String(s["view"]["legend"]).begins_with("ENTER: NEXT LEVEL (PRO)"), "5: after a win at ROOKIE the legend says '%s'" % String(s["view"]["legend"]))
		ctx.input.tap(&"next")
	elif mark.has("t3") and frame == int(mark["t3"]) + 15:
		_check(int(s["level"]) == 1 and not bool(s["over"]), "5: next after the win gave level %d (over %s)" % [int(s["level"]), str(s["over"])])
		mark["starts"] = _starts(s)
		ctx.input.tap(&"rematch")
	elif mark.has("t3") and frame == int(mark["t3"]) + 30:
		_check(_starts(s) == int(mark["starts"]), "6: a tap of R during play started %d new matches" % (_starts(s) - int(mark["starts"])))
		ctx.input.press(&"rematch")
	elif mark.has("t3") and frame == int(mark["t3"]) + 30 + 44:
		notes["starts_before_45"] = _starts(s) - int(mark["starts"])
	elif mark.has("t3") and frame == int(mark["t3"]) + 30 + 60:
		ctx.input.release(&"rematch")
		var got := _starts(s) - int(mark["starts"])
		_check(int(notes["starts_before_45"]) == 0 and got == 1, "6: R held: %d new matches before 45 frames, %d after 60 (want 0 and 1)" % [int(notes["starts_before_45"]), got])
		done = true
	if frame > 3000 and not done:
		fails.append("the sequence did not finish by frame 3000 (clock %d, score %s)" % [int(s["clock"]), str(s["score"])])
		done = true


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	return {"ok": fails.is_empty(), "summary": "first match: %s" % ("all 6 checks hold" if fails.is_empty() else "; ".join(fails)), "notes": notes}
