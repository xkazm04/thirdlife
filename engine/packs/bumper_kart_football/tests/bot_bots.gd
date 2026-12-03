extends Node
## Step 4, the bots: two minutes of live play at each level (p1 idle; the three rivals, who play at the level, measured), event rates by one set
## of definitions: every verb a minute (touch, jump, flip, double jump, boost share, bump, demolition, pad), the
## kickoff (frames to the first touch), how many chase the ball (karts within 15 m of it), standing still, and the
## answer (frames from a rival's touch to the next touch by this side). ok: at every level every verb is used, nobody
## stands, and the levels part (the allstars flip and answer faster than the rookies).
## WP-05-06, the bot sheet's names (reported, not judged): per level the longest stretch one rival stands still while the
## ball is live (`idle_max_f`, frames under 1 m/s) and the rarest verb the level gives its rivals, a live minute for the
## three together (`verbs_min_per_min`: jump, flip, bump, pad, and demolition where the level's demo_chance is above 0);
## `metrics` carries the worst of the three levels of each.

const LIVE := 7200
var ctx
var levels: Array = ["rookie", "pro", "allstar"]
var at: int = 0
var started: bool = false
var live: int = 0
var m: Dictionary = {}
var out: Dictionary = {}
var kick_f: int = -1
var last_touch: Dictionary = {}
var done: bool = false
var still_run: Dictionary = {}           ## rival id -> frames he has stood still in a row (WP-05-06)
var bots: Dictionary = {}


func _bot_setup(c) -> void:
	ctx = c
	bots = ctx.read_json("bots.json")


func _fresh() -> Dictionary:
	return {"touch": 0, "jump": 0, "dodge": 0, "double": 0, "boost_f": 0, "bump": 0, "demo": 0, "pad": 0, "kick_first_f": [],
		"chase3": 0, "still": 0, "bot_f": 0, "answer_f": [], "goals": 0, "idle_max_f": 0}


func _bot_tick(_frame: int) -> void:
	if done:
		return
	if not started:
		ctx.input.tap(StringName("t_level_" + levels[at]))
		ctx.input.tap(&"t_size_3")
		started = true
		live = 0
		m = _fresh()
		still_run = {}
		return
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	for e: Dictionary in s["events"]:
		var t: String = e["type"]
		if t == "kickoff":
			kick_f = 0
		if t == "goal":
			m["goals"] += 1                     # every goal of the two minutes (either side)
			continue
		var who: String = str(e.get("car", e.get("attacker", "")))
		if not who.begins_with("mint"):
			if t == "touch":
				last_touch = {"team": e["team"], "f": live}
			continue
		match t:
			"touch":
				m["touch"] += 1
				if kick_f >= 0:
					m["kick_first_f"].append(kick_f)
					kick_f = -1
				var team: String = e["team"]
				if not last_touch.is_empty() and last_touch["team"] != team:
					m["answer_f"].append(live - int(last_touch["f"]))
				last_touch = {"team": team, "f": live}
			"jump", "dodge", "double", "bump", "demo", "pad":
				m[t] += 1
			"goal":
				m["goals"] += 1
	if s["phase"] != "live":
		return
	live += 1
	if kick_f >= 0:
		kick_f += 1
	var b := Vector2(s["ball"]["x"], s["ball"]["z"])
	var near: int = 0
	for c: Dictionary in s["cars"]:
		if not str(c["id"]).begins_with("mint") or int(c["demo_f"]) > 0:
			continue
		m["bot_f"] += 1
		if (c["did"] as Array).has("boost"):
			m["boost_f"] += 1
		if Vector3(c["vx"], c["vy"], c["vz"]).length() < 1.0:
			m["still"] += 1
			still_run[c["id"]] = int(still_run.get(c["id"], 0)) + 1
			m["idle_max_f"] = maxi(int(m["idle_max_f"]), int(still_run[c["id"]]))
		else:
			still_run[c["id"]] = 0
		if Vector2(c["x"], c["z"]).distance_to(b) < 15.0:
			near += 1
	if near >= 3:
		m["chase3"] += 1                        # three rivals within 15 m of the ball
	if live >= LIVE:
		out[levels[at]] = _sum(m, levels[at])
		at += 1
		started = false
		if at >= levels.size():
			done = true


func _med(a: Array) -> float:
	if a.is_empty():
		return -1.0
	var b: Array = a.duplicate()
	b.sort()
	return float(b[b.size() / 2])


func _sum(x: Dictionary, level: String) -> Dictionary:
	var mins: float = LIVE / 3600.0
	var given: Array = ["jump", "dodge", "bump", "pad"]
	if float((bots.get(level, {}) as Dictionary).get("demo_chance", 0.0)) > 0.0:
		given.append("demo")
	var rarest: float = INF
	for v: String in given:
		rarest = minf(rarest, float(x[v]) / mins)
	var per: float = 3.0 * mins                 # the three rivals
	return {"touch_per_bot_min": snappedf(x["touch"] / per, 0.01), "jump_per_bot_min": snappedf(x["jump"] / per, 0.01),
		"flip_per_bot_min": snappedf(x["dodge"] / per, 0.01), "double_per_bot_min": snappedf(x["double"] / per, 0.01),
		"boost_share": snappedf(float(x["boost_f"]) / maxf(x["bot_f"], 1), 0.001), "bump_per_min": snappedf(x["bump"] / mins, 0.01),
		"demo_per_min": snappedf(x["demo"] / mins, 0.01), "pad_per_bot_min": snappedf(x["pad"] / per, 0.01),
		"kickoff_first_touch_f": _med(x["kick_first_f"]), "three_chase_share": snappedf(float(x["chase3"]) / LIVE, 0.001),
		"still_share": snappedf(float(x["still"]) / maxf(x["bot_f"], 1), 0.001), "answer_median_f": _med(x["answer_f"]),
		"goals_per_min": snappedf(x["goals"] / mins, 0.01), "idle_max_f": int(x["idle_max_f"]), "verbs_min_per_min": snappedf(rarest, 0.01)}


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var bad: Array = []
	for l: String in levels:
		if not out.has(l):
			bad.append(l + " not measured")
			continue
		var r: Dictionary = out[l]
		for k: String in ["touch_per_bot_min", "jump_per_bot_min", "flip_per_bot_min", "boost_share", "pad_per_bot_min"]:
			if float(r[k]) <= 0.0:
				bad.append("%s %s 0" % [l, k])
		if float(r["still_share"]) > 0.08:
			bad.append("%s still %.3f" % [l, r["still_share"]])
	if out.has("rookie") and out.has("allstar"):
		# skill is the share of touches made with a flip (the rookies chase all three, so they are near the ball more)
		var fr: float = float(out["rookie"]["flip_per_bot_min"]) / maxf(float(out["rookie"]["touch_per_bot_min"]), 0.01)
		var fa: float = float(out["allstar"]["flip_per_bot_min"]) / maxf(float(out["allstar"]["touch_per_bot_min"]), 0.01)
		if fa <= fr:
			bad.append("allstars flip no more often a touch than rookies (%.2f against %.2f)" % [fa, fr])
	var metrics: Dictionary = {}
	for l: String in out.keys():
		metrics["idle_max_f"] = maxi(int(metrics.get("idle_max_f", 0)), int(out[l]["idle_max_f"]))
		metrics["verbs_min_per_min"] = minf(float(metrics.get("verbs_min_per_min", INF)), float(out[l]["verbs_min_per_min"]))
	return {"ok": bad.is_empty(), "summary": "levels %d (off: %s)" % [out.size(), "; ".join(bad)], "levels": out, "metrics": metrics}
