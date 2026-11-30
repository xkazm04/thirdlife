extends RefCounted
## A pilot's mind: what it wants from the stick this frame. The rival flies with it; a test bot reads the same wants and
## presses them through a person's hand (TLHand). A level is easy by clumsiness, never by absence: a rookie decides less
## often (think_f), aims looser (aim_err_deg) and with less lead, pulls the stick less hard, sprays from a wider cone and
## dodges less. Every level uses every verb it is given (steer, guns, boost, brake, roll, loop).

var lv: Dictionary
var tune: Dictionary
var world
var rng: RandomNumberGenerator
var next_think := 0
var err := Vector3.ZERO
var aim_at := Vector3.ZERO
var burst_left := 0
var rest_left := 0
var plan := "chase"        # chase | defend | reverse | home
var want := {"turn": 0.0, "pitch": 0.0, "fire": false, "boost": false, "brake": false, "roll": false, "loop": false}
var why := ""
var break_dir := 1.0
var tailed_f := 0          # frames the foe has sat on my tail
var plan_f := 0            # frames in the current plan


func setup(level: Dictionary, t: Dictionary, w, r: RandomNumberGenerator) -> void:
	lv = level
	tune = t
	world = w
	rng = r
	next_think = 0


## The point to shoot at: the foe's place after the bullets' flight, times the level's lead.
func lead_point(me, foe) -> Vector3:
	var g: Dictionary = tune["guns"]
	var d: float = (foe.pos - me.pos).length()
	var t: float = d / (float(g["speed"]) + me.speed)
	var p: Vector3 = foe.pos + foe.velocity() * t
	t = (p - me.pos).length() / (float(g["speed"]) + me.speed)
	return foe.pos + foe.velocity() * t * float(lv["lead"])


func think(me, foe, f: int) -> Dictionary:
	want["roll"] = false
	want["loop"] = false
	if not me.flying() or not foe.flying():
		want["fire"] = false
		want["turn"] = 0.0
		want["pitch"] = 0.0
		want["boost"] = false
		want["brake"] = false
		return want
	var rel: Vector3 = foe.pos - me.pos
	var dist: float = rel.length()
	var fwd: Vector3 = me.forward()
	# is the foe on my tail (behind me, nose on me)?
	var tailed: bool = dist < float(lv["defend_range"]) and fwd.dot(rel) < 0.0 and foe.forward().angle_to(-rel) < deg_to_rad(float(lv.get("tail_cone_deg", 20.0)))
	tailed_f = tailed_f + 1 if tailed else 0
	plan_f += 1
	if f >= next_think:
		next_think = f + int(lv["think_f"])
		var e: float = deg_to_rad(float(lv["aim_err_deg"]))
		err = Vector3(rng.randf_range(-e, e), rng.randf_range(-e, e), 0.0)
		aim_at = lead_point(me, foe)
		# defend: the dodge is decided as a person would, once a look
		if tailed and me.state == "fly":
			var r: float = rng.randf()
			if r < float(lv["loop_chance"]) and dist < 40.0 and me.speed > 22.0:
				want["loop"] = true
				why = "loop off the tail"
			elif r < float(lv["loop_chance"]) + float(lv["roll_chance"]) and foe.gun_cool > 0:
				want["roll"] = true
				why = "roll under fire"
		# a tail is seen late (react_tail_f) and a break is held at most defend_max_f; then she reverses into him
		var was: String = plan
		if plan == "reverse" and plan_f < int(lv["reverse_f"]):
			pass
		elif plan == "defend" and plan_f >= int(lv["defend_max_f"]):
			plan = "reverse"
		elif tailed and tailed_f >= int(lv["react_tail_f"]):
			plan = "defend"
		else:
			plan = "chase"
		if plan != was:
			plan_f = 0
		# the break goes toward the side the chaser sits on: it turns across his nose and makes him overshoot
		var side_x: float = (Basis.from_euler(Vector3(me.pitch, me.yaw, 0.0)).inverse() * rel).x
		break_dir = 1.0 if side_x >= 0.0 else -1.0
	if bool(lv.get("track", false)) and plan == "chase":
		aim_at = lead_point(me, foe)
	var target: Vector3 = aim_at
	if plan == "reverse":
		target = foe.pos
	if plan == "defend":
		# break turn: hard across the chaser's line
		target = me.pos + (me.right() * break_dir + fwd * 0.3) * 50.0
	# never fly into him: inside 15 m, closing, she pulls up and away (the ram slid them along together for seconds)
	if dist < 15.0 and (foe.velocity() - me.velocity()).dot(rel) < 0.0:
		target = me.pos - rel.normalized() * 30.0 + Vector3.UP * 12.0
	# keep off the ground and inside the ring
	var floor_y: float = world.top_at(me.pos.x, me.pos.z) + 14.0
	var flat := Vector2(me.pos.x, me.pos.z)
	if flat.length() > float(world.radius) - 25.0 and Vector2(fwd.x, fwd.z).dot(flat) > 0.0:
		target = Vector3(0.0, maxf(me.pos.y, 40.0), 0.0)
		plan = "home"
	if me.pos.y < floor_y and target.y < floor_y + 10.0:
		target.y = floor_y + 30.0
	var to: Vector3 = (target - me.pos)
	var b: Basis = Basis.from_euler(Vector3(me.pitch, me.yaw, 0.0))
	var local: Vector3 = b.inverse() * to.normalized()
	var yaw_err: float = atan2(-local.x, -local.z) + err.x
	var pitch_err: float = atan2(local.y, Vector2(local.x, local.z).length()) + err.y
	var stick: float = float(lv["stick"])
	want["turn"] = clampf(-yaw_err * 3.0, -1.0, 1.0) * stick
	want["pitch"] = clampf(pitch_err * 3.0, -1.0, 1.0) * stick
	# energy sense: below 21 m/s the nose goes down before the stall, not after
	if me.stall or (me.speed < 21.0 and want["pitch"] > 0.0):
		want["pitch"] = -1.0 if me.stall else 0.0
	# guns: a burst while the nose is near the lead, then a rest
	var off: float = rad_to_deg(minf(fwd.angle_to(aim_at - me.pos), fwd.angle_to(rel)))
	var on_target: bool = off < float(lv["fire_cone_deg"]) and dist < float(lv["fire_range"]) and plan != "home"
	if burst_left > 0:
		burst_left -= 1
		if burst_left == 0:
			rest_left = int(lv["rest_f"])
	elif rest_left > 0:
		rest_left -= 1
	elif on_target:
		burst_left = int(lv["burst_f"])
	want["fire"] = burst_left > 0 and off < float(lv["fire_cone_deg"]) * 2.0
	# throttle: boost to close a long gap, brake not to overshoot a close one
	var ahead: bool = fwd.dot(rel) > 0.0
	want["boost"] = bool(lv["boost"]) and ((ahead and dist > 80.0) or (plan == "defend" and dist > 25.0)) and me.energy > 30.0
	# the brake is a defender's verb (a chaser who brakes to match never overshoots, and nothing would beat it)
	want["brake"] = bool(lv["brake"]) and plan == "defend" and dist < 30.0
	if want["brake"]:
		want["boost"] = false
	return want
