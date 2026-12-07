extends Node
## Step 2, the object: the ball's pick-up, carry, release (shot, pass, layup, dunk) and contact (block, steal, shove,
## rebound), each a staged scene (sim.gd DRILLS) played through the keys, with its expected result. Scenes with odds are
## repeated and their rates held to the designed odds; the block is played early, on time and late to measure its window.

var ctx
var plan: Array = []          # [scene, repeats]
var pi := 0
var rep := 0
var t0 := 0
var cur := {}
var res := {}
var done := false
var base := {}

const PLAN := [["pickup", 1], ["carry", 1], ["shot_perfect", 12], ["shot_tap", 12], ["pass", 3], ["layup", 6], ["dunk", 4],
	["block_on_time", 8], ["block_early", 4], ["block_late", 4], ["block_dunk", 4], ["steal_front", 16], ["steal_back", 16],
	["shove", 2], ["rebound", 4], ["drive_bump", 2]]
const LEN := {"pickup": 70, "carry": 70, "shot_perfect": 120, "shot_tap": 110, "pass": 60, "layup": 140, "dunk": 140,
	"block_on_time": 110, "block_early": 110, "block_late": 110, "block_dunk": 100, "steal_front": 45, "steal_back": 45,
	"shove": 110, "rebound": 100, "drive_bump": 70}
const DRILL := {"pickup": "loose", "carry": "ball", "shot_perfect": "ball", "shot_tap": "ball", "pass": "pass", "layup": "ball",
	"dunk": "ball", "block_on_time": "block", "block_early": "block", "block_late": "block", "block_dunk": "block_dunk",
	"steal_front": "steal", "steal_back": "steal_back", "shove": "shove", "rebound": "rebound", "drive_bump": "drive"}


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if done or frame < 2:
		return
	if frame == 2:
		_begin()
		return
	var name: String = PLAN[pi][0]
	var k := frame - t0
	var s: Dictionary = ctx.pack_state()
	if k >= 0:
		_drive(name, k, s)
		_watch(name, k, s)
	if k >= int(LEN[name]):
		_end(name, s)
		rep += 1
		if rep >= int(PLAN[pi][1]):
			rep = 0
			pi += 1
		if pi >= PLAN.size():
			done = true
			ctx.input.release_all()
			return
		_begin()


func _begin() -> void:
	ctx.input.release_all()
	var name: String = PLAN[pi][0]
	ctx.input.tap(StringName("drill_" + String(DRILL[name])))
	t0 = ctx.frame + 3
	cur = {}
	base = ctx.pack_state()["counts"].duplicate()


func _hold(a: String, on: bool) -> void:
	if on:
		ctx.input.press(StringName(a))
	else:
		ctx.input.release(StringName(a))


func _drive(name: String, k: int, s: Dictionary) -> void:
	var you: Dictionary = s["players"]["you"]
	var dh := Vector2(float(you["pos"][0]) - 0.0, float(you["pos"][1]) - 1.575).length()
	match name:
		"pickup":
			_hold("up", k < 60)
		"carry":
			_hold("right", k < 60)
		"shot_perfect":
			# 12 frames of set, 18 to the top of the jump: let go on frame 30
			_hold("shoot", k < 30)
		"shot_tap":
			# let go early, before the take-off (gather_f 12): held 11, since a press of 9 frames or less is a pump fake (7 Dec)
			_hold("shoot", k < 11)
		"pass":
			_hold("right", k < 10)
			_hold("pass", k >= 2 and k < 7)
		"layup":
			_hold("up", k < 100)
			if dh < 2.2 and not cur.has("pressed"):
				cur["pressed"] = k
				ctx.input.tap(&"shoot", 6)
		"dunk":
			_hold("up", k < 100)
			_hold("turbo", k < 100)
			if dh < 3.6 and not cur.has("pressed"):
				cur["pressed"] = k
				ctx.input.tap(&"shoot", 6)
		"block_on_time":
			# the shooter presses on 20 and lets go at the top, on 50: be in the air at 50
			if k == 34: ctx.input.tap(&"shoot", 6)
		"block_early":
			if k == 2: ctx.input.tap(&"shoot", 6)
		"block_late":
			if k == 52: ctx.input.tap(&"shoot", 6)
		"block_dunk":
			if k == 28: ctx.input.tap(&"shoot", 6)
		"steal_front", "steal_back":
			if k == 2: ctx.input.tap(&"pass", 5)
		"shove":
			_hold("turbo", k >= 2 and k < 10)
			_hold("pass", k >= 3 and k < 8)
		"rebound":
			var b: Array = s["ball"]
			var to := Vector2(float(b[0]), float(b[2])) - Vector2(float(you["pos"][0]), float(you["pos"][1]))
			_hold("right", to.x > 0.3)
			_hold("left", to.x < -0.3)
			_hold("down", to.y > 0.3)
			_hold("up", to.y < -0.3)
			if to.length() < 0.9 and float(b[1]) > 2.0 and float(b[1]) < 3.2 and not cur.has("jumped") and s["ball_state"] == "loose":
				cur["jumped"] = k
				ctx.input.tap(&"shoot", 6)
		"drive_bump":
			_hold("up", k < 60)


func _watch(name: String, k: int, s: Dictionary) -> void:
	var you: Dictionary = s["players"]["you"]
	var b: Array = s["ball"]
	for e in s["events"]:
		if int(e["frame"]) < t0 or cur.has("ev_" + String(e["kind"])):
			continue
		cur["ev_" + String(e["kind"])] = int(e["frame"]) - t0
		cur["by_" + String(e["kind"])] = String(e["by"])
		if String(e["kind"]) == "shot":
			cur["timing"] = String(e["data"]["timing"])
			cur["make"] = bool(e["data"]["make"])
			cur["odds"] = float(e["data"]["odds"])
	if name == "carry" and s["owner"] == "you":
		var hand := Vector2(float(b[0]), float(b[2])).distance_to(Vector2(float(you["pos"][0]), float(you["pos"][1])))
		cur["ball_far"] = maxf(float(cur.get("ball_far", 0.0)), hand)
		var y := float(b[1])
		if cur.has("y1") and cur.has("y2") and float(cur["y1"]) < float(cur["y2"]) and float(cur["y1"]) <= y:
			cur["bounces"] = int(cur.get("bounces", 0)) + 1
		cur["y2"] = cur.get("y1", y)
		cur["y1"] = y
	if name == "shove":
		var crane: Dictionary = s["players"]["crane"]
		if String(crane["act"]) == "down":
			cur["down_f"] = int(cur.get("down_f", 0)) + 1
		if String(crane["act"]) == "getup":
			cur["getup_f"] = int(cur.get("getup_f", 0)) + 1
	if name == "drive_bump" and String(you["act"]) == "stagger":
		cur["stagger_f"] = int(cur.get("stagger_f", 0)) + 1


func _end(name: String, s: Dictionary) -> void:
	var r: Dictionary = res.get(name, {"n": 0})
	r["n"] = int(r["n"]) + 1
	for key in ["ev_loose_pick", "ev_shot", "ev_make", "ev_miss", "ev_catch", "ev_dunk", "ev_block", "ev_steal", "ev_steal_miss", "ev_shove", "ev_strip", "ev_rebound", "ev_bump", "ev_takeoff", "ev_pass"]:
		if cur.has(key):
			r[key.substr(3)] = int(r.get(key.substr(3), 0)) + 1
			r["at_" + key.substr(3)] = cur[key]
	if cur.has("ev_make") and cur.has("ev_shot"):
		r["flight_f"] = int(cur["ev_make"]) - int(cur["ev_shot"])
	if cur.has("ev_miss") and cur.has("ev_shot"):
		r["flight_f"] = int(cur["ev_miss"]) - int(cur["ev_shot"])
	if cur.has("ev_catch") and cur.has("ev_pass"):
		r["pass_f"] = int(cur["ev_catch"]) - int(cur["ev_pass"])
	for key in ["timing", "odds", "ball_far", "bounces", "down_f", "getup_f", "stagger_f"]:
		if cur.has(key):
			r[key] = cur[key]
	if cur.get("by_rebound", "") == "you" or cur.get("by_loose_pick", "") == "you":
		r["you_got_it"] = int(r.get("you_got_it", 0)) + 1
	res[name] = r


func _bot_done() -> bool:
	return done


func _r(n: String, k: String) -> int:
	return int(res.get(n, {}).get(k, 0))


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var d: Dictionary = s["view"]["defects"]
	var fails: Array = []
	# the expected results of the staged scenes
	if _r("pickup", "loose_pick") != 1: fails.append("pickup")
	if float(res.get("carry", {}).get("ball_far", 9.0)) > 0.6: fails.append("carry: ball %.2f m from the body" % float(res.get("carry", {}).get("ball_far", 9.0)))
	if _r("carry", "bounces") < 2: fails.append("carry: %d bounces in a second" % _r("carry", "bounces"))
	if res.get("shot_perfect", {}).get("timing", "") != "perfect": fails.append("shot_perfect timing %s" % str(res.get("shot_perfect", {}).get("timing", "")))
	if res.get("shot_tap", {}).get("timing", "") != "poor": fails.append("shot_tap timing %s" % str(res.get("shot_tap", {}).get("timing", "")))
	var mp := _r("shot_perfect", "make")
	var mt := _r("shot_tap", "make")
	if mp < 4 or mp > 11: fails.append("perfect makes %d of 12 (odds %.2f)" % [mp, float(res.get("shot_perfect", {}).get("odds", 0))])
	if mt >= mp: fails.append("a tap made %d, the perfect release %d" % [mt, mp])
	if _r("pass", "catch") != 3: fails.append("pass caught %d of 3" % _r("pass", "catch"))
	if _r("layup", "shot") != 6 or res.get("layup", {}).get("timing", "") != "layup": fails.append("layup %d %s" % [_r("layup", "shot"), str(res.get("layup", {}).get("timing", ""))])
	if _r("dunk", "dunk") != 4 or _r("dunk", "make") < 3: fails.append("dunk %d, made %d" % [_r("dunk", "dunk"), _r("dunk", "make")])
	if _r("block_on_time", "block") < 6: fails.append("on time blocked %d of 8" % _r("block_on_time", "block"))
	if _r("block_early", "block") > 1 or _r("block_late", "block") > 1: fails.append("early %d / late %d blocked" % [_r("block_early", "block"), _r("block_late", "block")])
	if _r("block_dunk", "block") < 3: fails.append("dunk rejected %d of 4" % _r("block_dunk", "block"))
	var sf := _r("steal_front", "steal")
	var sb := _r("steal_back", "steal")
	if sf < 4 or sf > 14: fails.append("front steals %d of 16" % sf)
	if sb >= sf: fails.append("a shielded ball stolen as often (%d) as an open one (%d)" % [sb, sf])
	if _r("shove", "shove") != 2 or _r("shove", "strip") != 2: fails.append("shove %d strip %d" % [_r("shove", "shove"), _r("shove", "strip")])
	if _r("rebound", "you_got_it") < 3: fails.append("rebounds %d of 4" % _r("rebound", "you_got_it"))
	if _r("drive_bump", "bump") != 2: fails.append("bump %d of 2" % _r("drive_bump", "bump"))
	for k in ["foot_under", "overlap", "bone_scale", "pop"]:
		if int(d[k]) > 0:
			fails.append("%s %d" % [k, int(d[k])])
	return {"ok": done and fails.is_empty(), "summary": "ball: %d scenes; %s" % [res.size(), "all held" if fails.is_empty() else "; ".join(fails)], "scenes": res, "defects": d, "fails": fails}
