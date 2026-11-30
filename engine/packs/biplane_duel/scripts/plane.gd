extends RefCounted
## One biplane's flight law (rebuilt at step 0: PROOF-G-plane.md). Heading (yaw) and nose (pitch, held inside +-pitch_max
## outside a loop); the bank is drawn only. Speed is energy: the throttle settles it at cruise, a climb pays for height
## with speed and a dive gives it back (g), a hard turn bleeds it. The turn rate peaks at the corner speed: slower has
## less lift, faster is held by the pilot's g. Below the stall speed the nose drops and the stick goes soft.
## Verbs: steer, guns (hold), boost (meter), brake, barrel roll (a sideways jink that bullets pass through), loop.

const DT := 1.0 / 60.0

var side := "you"
var tune: Dictionary
var node: Node3D
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var bank := 0.0
var speed := 30.0
var hull := 100.0
var energy := 100.0
var state := "fly"          # fly | roll | loop | falling | down | parked
var state_f := 0
var stall := false
var roll_dir := 1.0
var roll_side := 0.0        # metres of the jink already flown
var gun_cool := 0
var gun_left := true
var wobble_f := 0
var wobble_dir := 1.0
var hit_f := -9999
var buffered := {"roll": 0, "loop": 0}
var refused := ""            # a verb asked for with too little meter (the HUD says so)
var refused_f := 0
var fall_axis := Vector3.ZERO
var intent := {"turn": 0.0, "pitch": 0.0, "fire": false, "boost": false, "brake": false, "roll": false, "loop": false}
var counts := {"shots": 0, "hits": 0, "rolls": 0, "loops": 0, "boost_f": 0, "brake_f": 0, "stall_f": 0, "dodged": 0, "rams": 0, "skids": 0}
var verbs := {"steer": true, "guns": true, "boost": true, "brake": true, "roll": true, "loop": true}


func forward() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Vector3.FORWARD


func right() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.RIGHT


func velocity() -> Vector3:
	return forward() * speed


func flying() -> bool:
	return state in ["fly", "roll", "loop"]


func place(p: Vector3, heading: float, s: float) -> void:
	pos = p
	yaw = heading
	pitch = 0.0
	bank = 0.0
	speed = s
	state = "fly"
	state_f = 0
	stall = false
	hull = float(tune["hull"]["max"])
	energy = float(tune["energy"]["max"])
	wobble_f = 0
	buffered = {"roll": 0, "loop": 0}
	refused = ""
	gun_cool = 0


## The turn rate (degrees a second) at a speed: the corner speed gives the most.
func turn_rate(v: float) -> float:
	var fl: Dictionary = tune["flight"]
	var vs: float = float(fl["stall_speed"])
	var vc: float = float(fl["corner_speed"])
	var top: float = float(fl["rate_max_dps"])
	if v >= vc:
		return top * vc / v
	var share: float = lerpf(float(fl["rate_slow_share"]), 1.0, clampf((v - vs) / (vc - vs), 0.0, 1.0))
	return top * share


## Presses that come while the plane is busy are kept for buffer_f frames and flown when it is free.
## While a roll or a loop flies, the press waits (never dropped); once free it waits buffer_f more frames at most.
func _ask(verb: String, _f: int) -> void:
	if bool(intent[verb]) and verbs[verb]:
		buffered[verb] = int(tune["buffer_f"])
	elif buffered[verb] > 0 and state == "fly":
		buffered[verb] -= 1


func tick(f: int) -> Array:
	var ev: Array = []
	state_f += 1
	if state in ["falling", "down", "parked"]:
		return ev
	var fl: Dictionary = tune["flight"]
	var en: Dictionary = tune["energy"]
	_ask("roll", f)
	_ask("loop", f)
	if wobble_f > 0:
		wobble_f -= 1
	# start a manoeuvre from the buffer when free
	if state == "fly":
		if buffered["loop"] > 0:
			buffered["loop"] = 0
			if energy >= float(en["loop_cost"]):
				energy -= float(en["loop_cost"])
				state = "loop"
				state_f = 0
				pitch = maxf(pitch, 0.0)
				counts["loops"] += 1
				ev.append({"type": "loop", "by": side})
			else:
				refused = "loop"
				refused_f = f
		elif buffered["roll"] > 0:
			buffered["roll"] = 0
			if energy >= float(en["roll_cost"]):
				energy -= float(en["roll_cost"])
				state = "roll"
				state_f = 0
				roll_side = 0.0
				var t: float = float(intent["turn"]) if verbs["steer"] else 0.0
				roll_dir = signf(t) if absf(t) > 0.1 else (1.0 if (f / 7) % 2 == 0 else -1.0)
				counts["rolls"] += 1
				ev.append({"type": "roll", "by": side})
			else:
				refused = "roll"
				refused_f = f
	var turn: float = float(intent["turn"]) if verbs["steer"] else 0.0
	var pit: float = float(intent["pitch"]) if verbs["steer"] else 0.0
	var rate: float = deg_to_rad(turn_rate(speed))
	var ctrl: float = float(fl["stall_ctrl"]) if stall else 1.0
	var pmax: float = deg_to_rad(float(fl["pitch_max_deg"]))
	if state == "loop":
		var lp: Dictionary = tune["loop"]
		pitch += TAU / float(lp["frames"])
		if state_f >= int(lp["frames"]):
			pitch = 0.0
			state = "fly"
			state_f = 0
			ev.append({"type": "loop_done", "by": side})
		speed = maxf(speed, float(lp["speed_floor"]))
		bank = move_toward(bank, 0.0, deg_to_rad(float(fl["bank_dps"])) * DT)
	else:
		var share: float = float(tune["roll"]["turn_share"]) if state == "roll" else 1.0
		yaw -= turn * rate * ctrl * share * DT
		if absf(pit) > 0.1:
			pitch += pit * deg_to_rad(float(fl["pitch_rate_dps"])) * ctrl * share * DT
		else:
			pitch = move_toward(pitch, 0.0, deg_to_rad(float(fl["level_dps"])) * DT)
		if stall:
			pitch = move_toward(pitch, deg_to_rad(float(fl["stall_nose_deg"])), deg_to_rad(float(fl["stall_drop_dps"])) * DT)
		pitch = clampf(pitch, -pmax, pmax)
		bank = move_toward(bank, -turn * deg_to_rad(float(fl["bank_max_deg"])), deg_to_rad(float(fl["bank_dps"])) * DT)
		if state == "roll":
			var rl: Dictionary = tune["roll"]
			var n: int = int(rl["frames"])
			# the jink: a bell of sideways speed that covers side_m over the roll
			var t2: float = float(state_f) / float(n)
			var step: float = float(rl["side_m"]) * (PI * 0.5) * sin(PI * t2) / float(n)
			pos += right() * roll_dir * step
			roll_side += step
			if state_f >= n:
				state = "fly"
				state_f = 0
	# speed: throttle, gravity on the climb, bleed in the turn
	var want: float = float(fl["cruise"])
	var boosting: bool = bool(intent["boost"]) and verbs["boost"] and energy > 0.0 and state != "loop"
	var braking: bool = bool(intent["brake"]) and verbs["brake"] and not boosting and state != "loop"
	if boosting:
		want = float(fl["boost_speed"])
		energy = maxf(0.0, energy - float(en["boost_drain"]) * DT)
		counts["boost_f"] += 1
	elif braking:
		want = float(fl["brake_speed"])
		counts["brake_f"] += 1
	if not boosting:
		energy = minf(float(en["max"]), energy + float(en["regen"]) * DT)
	speed += (want - speed) * float(fl["boost_k" if boosting and want > speed else ("brake_k" if braking else "throttle_k")]) * DT
	speed -= float(fl["gravity"]) * sin(pitch) * DT
	speed -= float(fl["turn_bleed"]) * absf(turn) * minf(1.0, speed / float(fl["cruise"])) * DT
	speed = clampf(speed, float(fl["speed_min"]), float(fl["speed_max"]))
	if state == "fly":
		if not stall and speed < float(fl["stall_speed"]):
			stall = true
			ev.append({"type": "stall", "by": side})
		elif stall and speed > float(fl["stall_out"]):
			stall = false
	else:
		stall = false
	if stall:
		counts["stall_f"] += 1
	pos += forward() * speed * DT
	if gun_cool > 0:
		gun_cool -= 1
	return ev


## True while bullets pass through: the middle of a barrel roll.
func dodging() -> bool:
	var rl: Dictionary = tune["roll"]
	return state == "roll" and state_f >= int(rl["safe_from"]) and state_f <= int(rl["safe_to"])


## Where the drawn plane stands and leans this frame (visual only).
func draw(f: int) -> void:
	if node == null:
		return
	var b: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var lean: float = bank
	if state == "roll":
		lean += roll_dir * -TAU * clampf(float(state_f) / float(tune["roll"]["frames"]), 0.0, 1.0)
	if wobble_f > 0:
		lean += wobble_dir * deg_to_rad(float(tune["contact"]["hit_jolt_deg"])) * sin(float(wobble_f) * 0.9) * float(wobble_f) / float(tune["contact"]["hit_wobble_f"])
	if state == "falling":
		lean = deg_to_rad(float(tune["contact"]["fall_spin_dps"])) * float(state_f) / 60.0
	node.transform = Transform3D(b * Basis(Vector3.BACK, lean), pos)
	var body: Node3D = node.get_node("Body")
	var prop: Node3D = body.get_node("Prop")
	prop.rotation.z = float(f) * (0.9 if state != "down" else 0.0)
	(body.get_node("Flash") as Node3D).visible = gun_cool >= int(tune["guns"]["every_f"]) - 2 and flying()
