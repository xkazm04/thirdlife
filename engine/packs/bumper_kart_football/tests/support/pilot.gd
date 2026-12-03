extends Node
## The player's seat for the ladder and the match tests: one plan (what a person who knows the game wants: get behind
## the ball and drive it at their goal, boost when lined up and far, jump at a high ball, flip into a low one; the same plan
## for every hand) pressed through a TLHand of a person's limits. Reads only what the screen shows (pack_state: where the
## karts and the ball are). The hand is the variable; `idle` presses nothing at all.
##   rung: the bots' level (rookie, pro, allstar); hand_profile: idle, newcomer, regular, sharp, perfect.
##   ablate: abilities switched off for this run (t_no_<ability>); only: the one verb kept on (the rest off).

var ctx
var hand: TLHand = null
var rung: String = "pro"
var hand_profile: String = "regular"
var size: int = 3
var ablate: Array = []
var only: String = ""
var verbs: Array = ["boost", "jump", "dodge", "bump", "demo", "pads"]
## The verbs the hand presses (the mechanic matrix takes them away one by one); the game keeps them all.
const HAND_CELLS: Dictionary = {"full": ["boost", "jump", "flip"], "noboost": ["jump", "flip"], "nojump": ["boost", "flip"], "noflip": ["boost", "jump"],
	"driveonly": [], "onlyboost": ["boost"], "onlyjump": ["jump"], "onlyflip": ["flip"]}
var hand_verbs: Array = ["boost", "jump", "flip"]
var over: bool = false
var res: Dictionary = {}
var started: bool = false
var flip_at: int = -1
var flip_second: int = -1                ## WP-05-04c: the frame the flip's second jump goes down (forward pressed with it)
var jump_at: int = -1
var touches: int = 0
var goals_by_p1: int = 0
var own_goals: int = 0
var pressed: Dictionary = {}
var live: int = 0
var near: int = 0
var speed_sum: float = 0.0
var slow_f: int = 0
var stuck_f: int = 0
var back_f: int = 0
var pl_go_f: int = -1
var pl_first_touch_f: int = -1


func _bot_setup(c) -> void:
	ctx = c
	if hand_profile != "idle":
		hand = TLHand.create(ctx, hand_profile)


func _hooks() -> void:
	ctx.input.tap(StringName("t_level_" + rung))
	ctx.input.tap(StringName("t_size_%d" % size))
	var off: Array = ablate.duplicate()
	if only != "":
		for v: String in verbs:
			if v != only:
				off.append(v)
	for a: String in off:
		ctx.input.tap(StringName("t_no_" + a))


func _bot_tick(frame: int) -> void:
	if not started:
		_hooks()
		started = true
		return
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	for e: Dictionary in s["events"]:
		if e["type"] == "touch" and e["car"] == "p1":
			touches += 1
			if pl_first_touch_f < 0 and pl_go_f >= 0:
				pl_first_touch_f = ctx.frame - pl_go_f
		if e["type"] == "goal" and e["scorer"] == "p1" and e["team"] == "red":
			goals_by_p1 += 1
		if e["type"] == "goal" and e["scorer"] == "p1" and e["team"] == "mint":
			own_goals += 1
	if s["phase"] == "over" and not over:
		over = true
		res = s
	if over or hand == null:
		return
	if s["phase"] == "live":
		if pl_go_f < 0:
			pl_go_f = ctx.frame
		live += 1
		_play(s, frame)
	else:
		hand.set_axis(&"back", &"forward", 0.0)
		hand.set_axis(&"left", &"right", 0.0)
		hand.release(&"boost")
		hand.release(&"jump")
	hand.tick()


func _play(s: Dictionary, frame: int) -> void:
	var me: Dictionary = s["cars"][0]
	if int(me["demo_f"]) > 0:
		return
	var a: Dictionary = s["arena"]
	var hz: float = a["hz"]
	var p := Vector3(me["x"], 0, me["z"])
	var yaw: float = me["yaw"]
	var f := Vector3(sin(yaw), 0, -cos(yaw))
	var r := Vector3(cos(yaw), 0, sin(yaw))
	var b: Dictionary = s["ball"]
	var bp := Vector3(b["x"], b["y"], b["z"])
	var bv := Vector3(b["vx"], b["vy"], b["vz"])
	var flat := Vector3(bp.x, 0, bp.z)
	var goal := Vector3(0, 0, -hz)
	# where I can meet the ball: its flight read forward (gravity and the deck), the first point I reach in time
	var aim: Vector3 = _meet(p, Vector3(me["vx"], 0, me["vz"]).length(), bp, bv, float(a["ball_r"]))
	aim.x = clampf(aim.x, -60.0, 60.0)
	aim.z = clampf(aim.z, -80.0, 80.0)
	# one plan for every hand (the hand is the variable): go for the ball. (Until 30 Nov 01:00 the sharp and perfect plans
	# left it to a nearer mate; with mates at the level, deferring to a rookie cost the better hands their touches.)
	var line: Vector3 = (aim - goal).normalized()
	var target: Vector3 = aim + line * 1.2
	if (p - aim).dot(-line) > 1.5:
		var perp := Vector3(-line.z, 0, line.x)
		var sg: float = signf((p - aim).dot(perp))
		target = aim + perp * (sg if sg != 0.0 else 1.0) * 7.0 + line * 7.0
	var to: Vector3 = target - p
	var ang: float = atan2(to.dot(r), to.dot(f))
	var dist: float = to.length()
	hand.set_axis(&"left", &"right", clampf(ang * 3.0, -1.0, 1.0))
	# W stays down while turning, as a person holds it; S only to back off the boards after being stuck there; and off
	# the throttle when the target is inside the circle the kart can turn at this speed (or it only orbits it)
	var th: float = 1.0
	var sp: float = Vector3(me["vx"], 0, me["vz"]).length()
	var kappa: float = _curvature(sp / 0.016) / 0.016
	var need: float = 2.0 * (1.0 / maxf(kappa, 0.001)) * sin(minf(absf(ang), PI * 0.5))
	if absf(ang) > 0.25 and dist < need and sp > 4.0:
		th = -1.0 if dist < need * 0.5 else 0.0
	if Vector3(me["vx"], 0, me["vz"]).length() < 1.0 and bool(me["ground"]):
		stuck_f += 1
	else:
		stuck_f = maxi(stuck_f - 2, 0)
	if stuck_f > 40:
		back_f = 40
		stuck_f = 0
	if back_f > 0:
		back_f -= 1
		th = -1.0
		hand.set_axis(&"left", &"right", clampf(-ang * 3.0, -1.0, 1.0))
	hand.set_axis(&"back", &"forward", th)
	var bd: float = p.distance_to(flat)
	speed_sum += Vector3(me["vx"], 0, me["vz"]).length()
	if bd < 10.0:
		near += 1
	if Vector3(me["vx"], 0, me["vz"]).length() < 3.0:
		slow_f += 1
	if hand_verbs.has("boost") and absf(ang) < 0.25 and dist > 18.0 and float(me["boost"]) > 0.0 and bool(me["ground"]):
		hand.press(&"boost")
	else:
		hand.release(&"boost")
	# a flip into a low ball close ahead; a held jump under a high one
	var ahead: bool = f.dot((flat - p).normalized()) > 0.9
	if bool(me["ground"]) and frame - flip_at > 90 and frame - jump_at > 60 and ahead:
		if hand_verbs.has("flip") and bp.y < 2.2 and bd < 5.0:
			flip_at = frame
			# a flip is two jump taps 8 frames apart: the first is a reaction (a cue seen now), the second is timed to the
			# first one's landing through the hand once (TLHand.tap_at), so the gap is the flip's, not two reactions' (F4)
			var d: int = hand.tap_at(&"jump", frame, 3)
			flip_second = hand.tap_at(&"jump", d + 8, 3) if d >= 0 else -1
		elif hand_verbs.has("jump") and bp.y > 2.8 and bp.y < 5.0 and bd < 6.0:
			jump_at = frame
			hand.tap(&"jump", 12)
	if flip_second >= 0 and frame == flip_second:
		hand.press(&"forward")


## RL's turning curvature by forward speed (uu): what a player learns of his car's circle by feel.
static func _curvature(v: float) -> float:
	var t: Array = [[0.0, 0.0069], [500.0, 0.00398], [1000.0, 0.00235], [1500.0, 0.001375], [1750.0, 0.0011], [2500.0, 0.0008]]
	for i: int in range(1, t.size()):
		if v <= t[i][0]:
			return lerpf(t[i - 1][1], t[i][1], (v - t[i - 1][0]) / (t[i][0] - t[i - 1][0]))
	return 0.0008


## The ball's flight read forward a frame at a time: the first point this kart reaches in time (or where it lands).
func _meet(p: Vector3, sp: float, bp: Vector3, bv: Vector3, r: float) -> Vector3:
	var q: Vector3 = bp
	var v: Vector3 = bv
	var g: float = 650.0 * 0.016
	for i: int in 120:
		v.y -= g / 60.0
		q += v / 60.0
		if q.y < r:
			q.y = r
			v.y = absf(v.y) * 0.6
		var t: float = (i + 1) / 60.0
		var d: float = Vector2(q.x - p.x, q.z - p.z).length()
		if d / clampf(sp + 6.0, 12.0, 23.0) <= t and q.y < 3.5:
			return Vector3(q.x, 0, q.z)
	return Vector3(q.x, 0, q.z)


## A match with an overtime past ten minutes in all ends the test as a draw (the run's frame budget is 36000).
func _bot_done() -> bool:
	return over or ctx.frame >= 35500


func _bot_result() -> Dictionary:
	var g: Dictionary = res.get("goals", {})
	var gf: int = int(g.get("red", 0))
	var ga: int = int(g.get("mint", 0))
	var won: bool = str(res.get("winner", "")) == "red"
	var st: Dictionary = hand.stats() if hand != null else {}
	return {"ok": over or ctx.frame >= 35500, "won": won, "long_overtime": not over, "goals": gf, "against": ga, "frames": ctx.frame, "hand": hand_profile, "level": rung,
		"p1_touches": touches, "p1_goals": goals_by_p1, "p1_own_goals": own_goals, "p1_first_touch_after_go_f": pl_first_touch_f, "taps_lost": int(st.get("taps_lost", 0)), "ablate": ablate, "only": only, "hand_verbs": hand_verbs,
		"summary": "%s %s: %s %d-%d, p1 touches %d goals %d own goals %d" % [rung, hand_profile, "won" if won else "lost/drew", gf, ga, touches, goals_by_p1, own_goals],
		"hand_stats": st, "near_ball_share": snappedf(float(near) / maxf(live, 1), 0.001), "mean_speed": snappedf(speed_sum / maxf(live, 1), 0.1),
		"slow_share": snappedf(float(slow_f) / maxf(live, 1), 0.001)}
