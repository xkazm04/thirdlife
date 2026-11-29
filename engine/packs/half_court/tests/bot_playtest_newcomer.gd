extends "support/pilot.gd"
## The playtester (METHOD.md section 12, as far as a machine can go): a newcomer's hand at PRO that presses only keys the
## screen names now (the legend at the bottom; W A S D are on it) and keeps a list of what a newcomer would complain about,
## ranked worst first:
##   - a dead key: a press that got no answer
##   - lying on the floor
##   - the ball taken from me (a steal, an interception of my pass, a strip)
##   - my shot blocked
##   - a stretch of play without touching the ball
##   - our shot clock running out
##   - a sole snapping (the kernel gait)
## It also keeps the first 30 seconds: when I first touch the ball, the first shot, the first score.

var first := {}
var down_f := 0
var dry := 0
var dry_max := 0
var seen := {}
var lost := {"steal": 0, "intercept": 0, "strip": 0, "blocked": 0, "dead_key": 0, "shot_clock": 0}


func _init() -> void:
	level = 1
	hand_profile = "newcomer"


func _bot_tick(frame: int) -> void:
	var s: Dictionary = ctx.pack_state()
	if started and not bool(s["over"]):
		var legend: String = s["view"]["legend"]
		# a newcomer uses what the screen names
		verbs["shoot"] = legend.contains("SPACE: SHOOT")
		verbs["dunk"] = legend.contains("DUNK")
		verbs["pass"] = legend.contains("Q: PASS")
		verbs["call"] = legend.contains("CALL")
		verbs["steal"] = legend.contains("Q: STEAL")
		verbs["shove"] = legend.contains("SHOVE")
		verbs["jump"] = legend.contains("SPACE: JUMP")
		verbs["turbo"] = legend.contains("SHIFT")
		_watch(s, frame)
	super._bot_tick(frame)


func _watch(s: Dictionary, frame: int) -> void:
	var me: Dictionary = s["players"]["you"]
	if String(me["act"]) in ["down", "getup"]:
		down_f += 1
	if s["owner"] == "you":
		dry = 0
		if not first.has("touch"):
			first["touch"] = frame
	else:
		dry += 1
		dry_max = maxi(dry_max, dry)
	for e in s["events"]:
		var key := "%s|%d|%s|%s" % [e["kind"], e["frame"], e["by"], e["on"]]
		if seen.has(key):
			continue
		seen[key] = true
		var k: String = e["kind"]
		if k == "shot" and not first.has("shot"):
			first["shot"] = int(e["frame"])
		if k == "make" and not first.has("score"):
			first["score"] = int(e["frame"])
		if k in ["steal", "strip"] and String(e["on"]) == "you":
			lost[k] += 1
		if k == "intercept" and String(e["on"]) == "you":
			lost["intercept"] += 1
		if k == "block" and String(e["on"]) == "you":
			lost["blocked"] += 1
		if k == "dead_key" and String(e["by"]) == "you":
			lost["dead_key"] += 1
		if k == "shot_clock" and String(e["data"].get("team", "")) == "crew":
			lost["shot_clock"] += 1


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var mins: float = maxf(ctx.frame / 3600.0, 0.01)
	var d: Dictionary = ctx.pack_state()["view"]["defects"]
	# what a newcomer feels, by weight: a dead key or a lost ball is felt at once; lying down, by the second; waiting, by
	# the stretch; a sole snapping, barely (a third of a weight)
	var worst: Array = [
		["dead keys", lost["dead_key"], lost["dead_key"] * 3.0],
		["balls taken from me (steals, strips, my passes cut)", lost["steal"] + lost["strip"] + lost["intercept"], (lost["steal"] + lost["strip"] + lost["intercept"]) * 1.5],
		["seconds on the floor", snappedf(down_f / 60.0, 0.1), down_f / 60.0],
		["my shots blocked", lost["blocked"], lost["blocked"] * 1.0],
		["longest stretch without the ball (s)", snappedf(dry_max / 60.0, 0.1), maxf(0.0, dry_max / 60.0 - 20.0) * 0.3],
		["our shot clock ran out", lost["shot_clock"], lost["shot_clock"] * 1.0],
		["soles snapping (kernel gait)", int(d.get("foot_snap", 0)), int(d.get("foot_snap", 0)) / 3.0],
	]
	worst.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	r["worst3"] = worst.slice(0, 3).map(func(x): return "%s: %s" % [x[0], str(x[1])])
	r["first_30s"] = {"touch_s": snappedf(int(first.get("touch", -60)) / 60.0, 0.1), "first_shot_s": snappedf(int(first.get("shot", -60)) / 60.0, 0.1), "first_score_s": snappedf(int(first.get("score", -60)) / 60.0, 0.1)}
	r["per_minute"] = snappedf((lost["dead_key"] + lost["steal"] + lost["strip"] + lost["intercept"]) / mins, 0.01)
	r["summary"] = String(r["summary"]) + "; worst three: " + "; ".join(r["worst3"]) + "; first 30 s " + str(r["first_30s"])
	return r
