extends Node
## The bot sheet (WP-05-06): one autopilot match at one level (bot_sheet_<level>.gd sets it), read every frame from
## pack_state as a referee would, for the three rivals (crane, pip, moss). Are they fair, present and readable?
## - fair: their fastest speed in a free run, without and with turbo, against move.run and move.turbo of the tuning file
##   (`speed_ratio_max`); the level row's `aim` and `speed` (`aim_max`: a shot multiplier above 1 is odds a player
##   never gets).
## - present: the longest stretch one rival stands in act `free` under 0.3 m/s while the ball is held or in the air
##   (`idle_max_f`); each verb the level gives them (shot, pass, steal, shove, jump, dunk, fake) a live minute, the three
##   together (`verbs_min_per_min` is the rarest).
## - readable: for every rival act that turns to `steal` or `shove`, the frames since he came inside `steal.reach` of
##   the carrier (`tell_min_f`, `tells`); the minds' own counters (pack_state "mind": bites, fakes seen, beaten drives,
##   help; zero until WP-05-07 and -08 count them).
## ok: the match ended and speed_ratio_max is at most 1.02. The verbs are reported, not judged (`unused`, `slow_verbs`:
## under twice a live minute): on main the rivals never fake and never dunk in a match, and no bound may fail on main
## without the package that fixes it (WP-05-07 and -08 own the rivals' fakes and drives).
## It reads; it adds no state key and presses only the autopilot and the level.

const RIVALS := ["crane", "pip", "moss"]
const RUN_SETTLE_F := 20             # frames after the turbo goes off before a run speed counts (move.brake 34 m/s2 takes 7.1 to 5.0 in 4)
var ctx
var level := 1
var tune: Dictionary
var row: Dictionary
var seen := {}
var verbs := {"shot": 0, "pass": 0, "steal": 0, "shove": 0, "jump": 0, "dunk": 0, "fake": 0}
var live_f := 0
var run_max := 0.0
var turbo_max := 0.0
var idle := {}
var off_turbo := {}                 # rival -> frames since his turbo went off (a run is read once the turbo speed has bled off)
var idle_max_f := 0
var acts := {}
var inside_since := {}
var tells: Array = []
var done := false
var state: Dictionary = {}


func _bot_setup(c) -> void:
	ctx = c
	tune = ctx.read_json("tuning.json")
	row = (tune["levels"] as Array)[level]
	for r in RIVALS:
		idle[r] = 0
		off_turbo[r] = 0
		acts[r] = "free"
		inside_since[r] = -1


func _bot_tick(frame: int) -> void:
	if frame == 1:
		ctx.input.tap(&"autopilot")
		ctx.input.tap(StringName("level_%d" % (level + 1)))
	state = ctx.pack_state()
	if bool(state["over"]):
		done = true
		return
	_events(state)
	var ps: Dictionary = state["players"]
	var bs: String = state["ball_state"]
	var live: bool = bs in ["held", "shot", "pass", "loose"]
	if live:
		live_f += 1
	var carrier: String = state["owner"] if bs == "held" else ""
	for r in RIVALS:
		var p: Dictionary = ps[r]
		var v := Vector2(float(p["vel"][0]), float(p["vel"][1])).length()
		var act: String = p["act"]
		off_turbo[r] = 0 if bool(p["turbo"]) else int(off_turbo[r]) + 1
		if act == "free" and int(p["stop"]) == 0:
			if bool(p["turbo"]):
				turbo_max = maxf(turbo_max, v)
			elif int(off_turbo[r]) > RUN_SETTLE_F:
				run_max = maxf(run_max, v)
		# present: standing still in a free act while the ball is held or in the air
		if act == "free" and v < 0.3 and bs in ["held", "shot", "pass"]:
			idle[r] += 1
			idle_max_f = maxi(idle_max_f, int(idle[r]))
		else:
			idle[r] = 0
		# readable: frames from coming inside the reach of the carrier (of the other side) to the reach or the shove
		var near := false
		if carrier != "" and String(ps[carrier]["team"]) != String(p["team"]):
			var cp := Vector2(float(ps[carrier]["pos"][0]), float(ps[carrier]["pos"][1]))
			near = Vector2(float(p["pos"][0]), float(p["pos"][1])).distance_to(cp) <= float(tune["steal"]["reach"])
		if not near:
			inside_since[r] = -1
		elif int(inside_since[r]) < 0:
			inside_since[r] = frame
		if act in ["steal", "shove"] and not (String(acts[r]) in ["steal", "shove"]) and int(inside_since[r]) >= 0:
			tells.append(frame - int(inside_since[r]))
		acts[r] = act


func _events(s: Dictionary) -> void:
	for e in s["events"]:
		var key := "%s|%d|%s|%s" % [e["kind"], e["frame"], e["by"], e["on"]]
		if seen.has(key):
			continue
		seen[key] = true
		if not (String(e["by"]) in RIVALS):
			continue
		var k: String = e["kind"]
		var d: Dictionary = e.get("data", {})
		if k == "shot" and String(d.get("timing", "")) != "dunk":
			verbs["shot"] += 1
		elif k == "pass" or k == "fake" or k == "dunk":
			verbs[k] += 1
		elif k == "press" and String(d.get("verb", "")) in ["steal", "shove", "jump"]:
			verbs[String(d["verb"])] += 1


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var mins := maxf(live_f / 3600.0, 0.001)
	var given := ["shot", "pass", "jump", "dunk"]
	if float(row["steal_rate"]) > 0.0:
		given.append("steal")
	if float(row["shove_rate"]) > 0.0:
		given.append("shove")
	if float(row["fake"]) > 0.0:
		given.append("fake")
	var rates := {}
	var rarest := INF
	var unused: Array = []
	var slow: Array = []
	for v in given:
		rates[v] = snappedf(verbs[v] / mins, 0.01)
		rarest = minf(rarest, float(rates[v]))
		if int(verbs[v]) == 0:
			unused.append(v)
		elif float(rates[v]) < 2.0:
			slow.append(v)
	var m: Dictionary = tune["move"]
	var ratio := maxf(run_max / float(m["run"]), turbo_max / float(m["turbo"]))
	var tell_min := -1
	for t in tells:
		tell_min = int(t) if tell_min < 0 else mini(tell_min, int(t))
	var mind: Dictionary = state.get("mind", {})
	var metrics := {"idle_max_f": idle_max_f, "tell_min_f": tell_min, "tells": tells.size(), "speed_ratio_max": snappedf(ratio, 0.001),
		"aim_max": float(row["aim"]), "verbs_min_per_min": snappedf(rarest, 0.01)}
	var ok: bool = done and ratio <= 1.02
	return {"ok": ok, "summary": "%s: live %.1f min; speed ratio %.3f (run %.2f of %.1f, turbo %.2f of %.1f); aim %.2f, speed %.2f; idle max %d f; tells %d, fastest %d f; verbs a live minute %s; unused %s; under 2 a minute %s; mind %s" % [
			row["name"], mins, ratio, run_max, float(m["run"]), turbo_max, float(m["turbo"]), float(row["aim"]), float(row["speed"]),
			idle_max_f, tells.size(), tell_min, str(rates), str(unused), str(slow), str(mind)],
		"level": row["name"], "metrics": metrics, "verbs_per_min": rates, "unused": unused, "slow_verbs": slow, "speed": float(row["speed"]),
		"bites": int(mind.get("bite", 0)), "fakes_at_rival": int(mind.get("fake_seen", 0)), "beaten": int(mind.get("beaten", 0)), "help": int(mind.get("help", 0)),
		"winner": String(state.get("winner", "")), "frames": int(ctx.frame)}
