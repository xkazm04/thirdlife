extends Node
## Robot soccer's ladder (lane G-robot, stair step 4): one whole match at a level (the bots' difficulty, chosen as HOME's
## PLAY row does: the key-less level action on frame 0) played through a person's hand (TLHand: newcomer, regular, sharp,
## perfect; `idle` presses nothing). The brain is a plain script that uses every verb the person has: drive at the loose
## ball (boosting when it is far), carry it at the far goal and kick (a full kick inside 16 m, a tap inside 9 m), pass to a
## mate who is ahead and open when an opponent closes in, bump or tackle an opponent carrier within reach, shove one who
## blocks the lane, kick at the drop of a kickoff. `remove` takes verbs away (the ablation matrix, step 5): drive, boost,
## kick, pass, bump, tackle, shove. A cell is a file bot_ladder_<level>_<hand>.gd that sets `level` and `hand_profile`.
## ok = his side won (a lost match is a sample, not a failure of the run: tl ladder counts it).

const MAX_FRAMES: int = 36000
const KEYS: Dictionary = {"left": &"k_a", "right": &"k_d", "up": &"k_w", "down": &"k_s"}

var level: String = "rookie"
var hand_profile: String = "regular"
var remove: Array = []

var ctx
var hand: TLHand
var done: bool = false
var shots: int = 0
var passes: int = 0
var bumps: int = 0
var tackles: int = 0
var shoves: int = 0
var carried: int = 0
var hold_kick: int = 0
var net_x: float = 28.0
var started: bool = false
var ready_at: Dictionary = {}     # verb -> the first frame it may be pressed again (a person does not mash: one press, then a look)
var verbs: Array = [{}, {}]      # per team: sim event name -> count (the bots' verbs: shot, pass, check, poke, lift, deke, knockdown)
var boost_frames: Array = [0, 0]
var press_at: int = -1           # the frame he last took the ball; the frames until an opponent is within 3 m of him
var pressures: Array = []
const COOLDOWN: Dictionary = {"pass": 40, "tackle": 24, "bump": 24, "shove": 40}


func _bot_setup(c) -> void:
	ctx = c
	ctx.root.set_meta(&"robot_probe_on", true)   # the brain reads where the robots are (the probe the pack exports)
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)
	var m: Dictionary = ctx.read_json("match.json")
	var g: Dictionary = (ctx.read_json(String(m["cartridge"])) as Dictionary)["game"]
	net_x = float(g["rink"]["length_m"]) * 0.5 - 4.0


func _can(verb: String) -> bool:
	return not remove.has(verb)


## The verb is not removed and not cooling down; pressing it starts its cooldown.
func _use(verb: String, frame: int) -> bool:
	if remove.has(verb) or frame < int(ready_at.get(verb, 0)):
		return false
	ready_at[verb] = frame + int(COOLDOWN.get(verb, 0))
	return true


## The camera-relative direction to `to` as a person's keys see it (x right, y down: W is up).
func _dir(s: Dictionary, to: Vector2) -> Vector2:
	if to.length() < 0.5:
		return Vector2.ZERO
	var w: Vector2 = to.normalized()
	var cy: float = deg_to_rad(float(s["cam_yaw"]))
	return Vector2(w.dot(Vector2(-sin(cy), cos(cy))), -w.dot(Vector2(cos(cy), sin(cy))))


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.tap(StringName("level_" + level))
		return
	var s: Dictionary = ctx.pack_state()
	if frame >= MAX_FRAMES or bool(s.get("over", false)):
		done = true
		if hand != null:
			hand.release_all()
			hand.tick()
		return
	_count(s, frame)
	if hand == null:
		return                                   # idle: nothing pressed, ever
	var me := Vector2(float(s["x"]), float(s["y"]))
	var ball := Vector2(float(s["puck_x"]), float(s["puck_y"]))
	var human: int = int(s["human"])
	var carrier: int = int(s["carrier"])
	var team: int = int(s["team"])
	var net := Vector2(net_x if team == 0 else -net_x, 0.0)
	var target: Vector2 = ball
	var aim: Vector2 = ball
	var boost: bool = false
	var probe: Array = ctx.root.get_meta(&"robot_probe", [])
	if int(s["phase"]) == 3:                                   # a kickoff: stand, then the kick at the drop
		target = me
		if int(s["faceoff"]) <= 1 and _can("kick"):
			hand.tap(&"m_left", 2)
	elif carrier == human:
		carried += 1
		target = net
		aim = net
		boost = me.distance_to(net) > 24.0
		var d: float = me.distance_to(net)
		var pressed: bool = _pressure(probe, me, team) < 3.5
		if pressed and _mate_ahead(probe, me, team, net) and _use("pass", frame):
			hand.tap(&"m_right", 2)
			passes += 1
		elif _can("kick") and d < 16.0 and hold_kick == 0:
			hold_kick = 30 if d > 9.0 else 2
	elif carrier >= 0 and _team_of(probe, carrier) != team:
		var cpos: Vector2 = _pos(probe, carrier)
		var dc: float = me.distance_to(cpos)
		target = cpos
		aim = cpos
		boost = dc > 10.0
		if dc < 2.4:
			if frame % 2 == 0 and _use("tackle", frame):
				hand.tap(&"k_space", 2)
				tackles += 1
			elif _use("bump", frame):
				hand.tap(&"m_right", 2)
				bumps += 1
	else:
		boost = me.distance_to(ball) > 14.0
		var blocker: int = _blocker(probe, me, ball, team)
		if blocker >= 0 and me.distance_to(_pos(probe, blocker)) < 1.6 and _use("shove", frame):
			hand.tap(&"m_left", 2)
			shoves += 1
	if hold_kick > 0 and carrier != human and int(s["phase"]) != 3:
		hold_kick = 0                                         # lost it while winding up: the kick is off
		hand.release(&"m_left")
	if hold_kick > 0:
		hand.press(&"m_left")
		hold_kick -= 1
		if hold_kick == 0:
			hand.release(&"m_left")
			shots += 1
	if _can("drive"):
		hand.steer(KEYS["left"], KEYS["right"], KEYS["up"], KEYS["down"], _dir(s, target - me))
	if boost and _can("boost"):
		hand.press(&"k_shift")
	else:
		hand.release(&"k_shift")
	hand.set_aim(&"aim", Vector3(aim.x, 0.0, aim.y))
	hand.tick()


## The bots' verbs and answers, read from the sim (the same for every hand): events by the doer's team, boost frames,
## and how long an opponent takes to come within 3 m of him once he has the ball (time to pressure).
func _count(s: Dictionary, frame: int) -> void:
	var probe: Array = ctx.root.get_meta(&"robot_probe", [])
	for ev: Array in ctx.root.get_meta(&"robot_events", []):
		var who: int = int(ev[1])
		var t: int = _team_of(probe, who)
		if t >= 0:
			(verbs[t] as Dictionary)[String(ev[0])] = int((verbs[t] as Dictionary).get(String(ev[0]), 0)) + 1
	for i: int in probe.size():
		if (probe[i] as Dictionary).has("sim") and bool(probe[i]["sim"]["sprint"]):
			boost_frames[_team_of(probe, i)] += 1
	var human: int = int(s["human"])
	if int(s["carrier"]) == human:
		if press_at < 0:
			press_at = frame
		elif press_at > 0 and _pressure(probe, Vector2(float(s["x"]), float(s["y"])), int(s["team"])) < 3.0:
			pressures.append(frame - press_at)
			press_at = 0
	else:
		press_at = -1


func _pos(probe: Array, i: int) -> Vector2:
	return (probe[i]["sim"]["pos"] as Vector2) if i < probe.size() and (probe[i] as Dictionary).has("sim") else Vector2(1e6, 1e6)


func _team_of(probe: Array, i: int) -> int:
	return int(probe[i]["sim"]["team"]) if i < probe.size() and (probe[i] as Dictionary).has("sim") else -1


## The nearest opponent's distance.
func _pressure(probe: Array, me: Vector2, team: int) -> float:
	var best: float = 1e9
	for i: int in probe.size():
		if _team_of(probe, i) != team and _team_of(probe, i) >= 0:
			best = minf(best, me.distance_to(_pos(probe, i)))
	return best


## A mate nearer the far goal than him with no opponent within 3 m of him.
func _mate_ahead(probe: Array, me: Vector2, team: int, net: Vector2) -> bool:
	for i: int in probe.size():
		if _team_of(probe, i) == team and _pos(probe, i).distance_to(me) > 2.0 and _pos(probe, i).distance_to(net) < me.distance_to(net) - 3.0:
			if _pressure(probe, _pos(probe, i), team) > 3.0:
				return true
	return false


## An opponent standing between him and the ball.
func _blocker(probe: Array, me: Vector2, ball: Vector2, team: int) -> int:
	var dir: Vector2 = (ball - me).normalized()
	for i: int in probe.size():
		if _team_of(probe, i) != team and _team_of(probe, i) >= 0:
			var rel: Vector2 = _pos(probe, i) - me
			if rel.dot(dir) > 0.0 and rel.dot(dir) < me.distance_to(ball) and absf(rel.cross(dir)) < 1.0:
				return i
	return -1


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var s: Dictionary = ctx.pack_state()
	var score: Array = s["rink"]["score"]
	var team: int = int(s.get("team", 0))
	var mine: int = int(score[team])
	var theirs: int = int(score[1 - team])
	var won: bool = bool(s["over"]) and mine > theirs
	return {"ok": won, "summary": "%s x %s: %d:%d in %d frames%s; shots %d, passes %d, bumps %d, tackles %d, shoves %d, carried %d frames" % [level, hand_profile, mine, theirs, ctx.frame,
		"" if bool(s["over"]) else " (not over)", shots, passes, bumps, tackles, shoves, carried],
		"frames": ctx.frame, "won": won, "goals": mine, "against": theirs, "shots": shots, "passes": passes,
		"metrics": {"level": level, "hand": hand_profile, "won": won, "goals_for": mine, "goals_against": theirs, "over": bool(s["over"]),
			"shots": shots, "passes": passes, "bumps": bumps, "tackles": tackles, "shoves": shoves, "carried_frames": carried, "removed": remove,
			"hand_stats": hand.stats() if hand != null else {}, "verbs_his_side": verbs[0], "verbs_bots_side": verbs[1], "boost_frames": boost_frames,
			"pressure_frames_mean": (pressures.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(pressures.size())) if not pressures.is_empty() else -1.0, "pressures": pressures.size()}}
