extends Node
## Step 5, the rules a newcomer meets, each staged and checked (FIBA 3x3 with this game's changes; PROOF step 5):
##   A. the first possession is yours, at the top, cleared; the legend names SPACE: SHOOT, Q: PASS; nobody presses: the
##      12 s shot clock runs out (a turnover to QUARRY, inbound), never earlier than 11.5 s
##   B. after a steal the ball must go back past the arc: the legend says so, Space is a pump fake (an answer, never a dead
##      key), past the arc the legend gives the shot back
##   C. a basket from beyond the arc is 2, inside it 1
##   D. a whole match with the brain at every place: after every basket the other side inbounds; it ends first to 11 or at 4:00
var ctx
var phase := "A"
var t0 := 0
var notes := {}
var fails: Array = []
var done := false
var seen := {}

func _bot_setup(c) -> void:
	ctx = c

func _ev(s: Dictionary, kind: String) -> Array:
	var out: Array = []
	for e in s["events"]:
		if String(e["kind"]) == kind and int(e["frame"]) >= t0:
			out.append(e)
	return out

func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	var k := frame - t0
	match phase:
		"A":
			if frame == 3:
				notes["first_owner"] = s["owner"]
				notes["first_cleared"] = s["cleared"]
				notes["first_legend"] = s["view"]["legend"]
			var sc := _ev(s, "shot_clock")
			if not sc.is_empty() and not notes.has("shot_clock_f"):
				notes["shot_clock_f"] = int(sc[0]["frame"])
			if notes.has("shot_clock_f") and frame > int(notes["shot_clock_f"]) + 60:
				notes["after_clock_side"] = s["side"]
				phase = "B"
				ctx.input.tap(&"drill_steal")
				t0 = frame + 3
			elif frame > 1200:
				fails.append("A: no shot clock turnover in 20 s")
				phase = "B"
				ctx.input.tap(&"drill_steal")
				t0 = frame + 3
		"B":
			if k == 2:
				ctx.input.tap(&"pass", 5)
			if k == 40:
				notes["steal"] = not _ev(s, "steal").is_empty()
				notes["legend_after_steal"] = s["view"]["legend"]
				ctx.input.tap(&"shoot", 6)
			if k == 50:
				notes["fake"] = not _ev(s, "fake").is_empty()
				notes["dead_after_steal"] = _ev(s, "dead_key").size()
			if k >= 70 and k < 170:
				ctx.input.press(&"down")
				ctx.input.press(&"right")
			if k == 170:
				ctx.input.release(&"down")
				ctx.input.release(&"right")
				notes["cleared_ev"] = not _ev(s, "cleared").is_empty()
				notes["legend_cleared"] = s["view"]["legend"]
				phase = "C"
				ctx.input.tap(&"drill_ball_deep")
				t0 = frame + 3
		"C":
			var kk := k % 130
			if k >= 0 and kk == 0:
				ctx.input.press(&"shoot")
			if k >= 0 and kk == 30:
				ctx.input.release(&"shoot")
			if kk == 125 and k > 0:
				for e in _ev(s, "make"):
					notes["deep_pts"] = int(e["data"]["pts"])
				ctx.input.tap(&"drill_ball_deep")
			if notes.has("deep_pts") or k > 130 * 12:
				phase = "C2"
				ctx.input.tap(&"drill_ball")
				t0 = frame + 3
		"C2":
			var kk2 := k % 130
			if k >= 0 and kk2 == 0:
				ctx.input.press(&"shoot")
			if k >= 0 and kk2 == 30:
				ctx.input.release(&"shoot")
			if kk2 == 125 and k > 0:
				for e in _ev(s, "make"):
					notes["near_pts"] = int(e["data"]["pts"])
				ctx.input.tap(&"drill_ball")
			if notes.has("near_pts") or k > 130 * 12:
				phase = "D"
				ctx.input.tap(&"level_2")
				ctx.input.tap(&"autopilot")
				t0 = frame + 3
		"D":
			for e in s["events"]:
				var key := "%s|%d|%s" % [e["kind"], e["frame"], e["by"]]
				if int(e["frame"]) < t0 or seen.has(key):
					continue
				seen[key] = true
				if e["kind"] == "make":
					notes["makes"] = int(notes.get("makes", 0)) + 1
					notes["last_make_team"] = s["players"][String(e["by"])]["team"]
				if e["kind"] == "possession":
					if String(e["data"]["how"]) == "inbound":
						notes["inbounds"] = int(notes.get("inbounds", 0)) + 1
					# the first possession after a basket is the other side's inbound
					if notes.has("last_make_team"):
						if String(e["data"]["how"]) != "inbound" or s["players"][String(e["by"])]["team"] == notes["last_make_team"]:
							fails.append("D: after a basket the ball went %s to %s" % [e["data"]["how"], e["by"]])
						notes.erase("last_make_team")
			if bool(s["over"]):
				notes["end"] = [s["winner"], s["score"], s["clock"]]
				done = true

func _bot_done() -> bool:
	return done

func _bot_result() -> Dictionary:
	if notes.get("first_owner", "") != "you" or not bool(notes.get("first_cleared", false)): fails.append("A: first ball %s cleared %s" % [notes.get("first_owner", ""), notes.get("first_cleared", "")])
	if not String(notes.get("first_legend", "")).contains("SPACE: SHOOT") or not String(notes.get("first_legend", "")).contains("Q: PASS"): fails.append("A: legend %s" % notes.get("first_legend", ""))
	var scf := int(notes.get("shot_clock_f", 0))
	if scf < 690 or scf > 740: fails.append("A: shot clock at frame %d (12 s = 720)" % scf)
	if notes.get("after_clock_side", "") != "quarry": fails.append("A: after the clock the ball is %s's" % notes.get("after_clock_side", ""))
	if not bool(notes.get("steal", false)): fails.append("B: no steal")
	if not String(notes.get("legend_after_steal", "")).contains("PAST THE ARC"): fails.append("B: legend %s" % notes.get("legend_after_steal", ""))
	if not bool(notes.get("fake", false)) or int(notes.get("dead_after_steal", 1)) > 0: fails.append("B: Space before the clear: fake %s, dead keys %d" % [notes.get("fake", false), int(notes.get("dead_after_steal", -1))])
	if not bool(notes.get("cleared_ev", false)) or not String(notes.get("legend_cleared", "")).contains("SPACE: SHOOT"): fails.append("B: cleared %s legend %s" % [notes.get("cleared_ev", false), notes.get("legend_cleared", "")])
	if int(notes.get("deep_pts", 0)) != 2: fails.append("C: a make beyond the arc gave %d" % int(notes.get("deep_pts", 0)))
	if int(notes.get("near_pts", 0)) != 1: fails.append("C: a make inside gave %d" % int(notes.get("near_pts", 0)))
	var end: Array = notes.get("end", ["", {}, 0])
	if end[0] == "" : fails.append("D: no end")
	elif int(end[1][end[0]]) < 11 and int(end[2]) < 14400: fails.append("D: ended %s %s at %d" % end)
	if int(notes.get("inbounds", 0)) < int(notes.get("makes", 0)) - 1: fails.append("D: %d makes, %d inbounds" % [int(notes.get("makes", 0)), int(notes.get("inbounds", 0))])
	return {"ok": done and fails.is_empty(), "summary": "rules: %s" % ("all held" if fails.is_empty() else "; ".join(fails)), "notes": notes}
