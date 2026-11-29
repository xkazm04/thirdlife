extends RefCounted
## Robot soccer's match drawn from the core's snapshot (lane G-robot, 29 Nov): the same order as the base's match_view.gd
## (thirdjam's show first: its hit-stop and the carrier it shows), but every skater is a robot on wheels (gen/robot_build.gd)
## and the puck is a ball. Everything here is presentation read from the snapshot; the match hash does not see it.
##
## What each sim value shows (a key's answer must be on screen within 3 frames, stair step 1):
##   Pos / Yaw: the robot's place and heading; its wheels turn by the ground it covers.
##   Vel change: the body pitches with the acceleration (nose up speeding up, down braking) and rolls into a turn,
##     at most 0.035 rad a frame (no pose pops).
##   BladePos: the kicking foot (two fixed bones, solved each frame); ChargeFrames draws the foot back and up (the wind-up),
##     bShotThisFrame / bPassThisFrame swing it through the ball (8 frames).
##   CheckWindupLeft: the body rocks back; bCheckThisFrame: it lunges forward (the hit's beat).
##   KnockFrames / KnockDir: the robot tips over its base edge toward KnockDir in 11 frames, lies, and rights itself over
##     the last 30 frames; StumbleFrames: it wobbles. bSprinting: its back pack glows (the boost) and it leans in.

var Build                   # gen/robot_build.gd (the constructor's second argument: ctx.load_script, packs never preload '..')
const DT: float = 1.0 / 60.0
const LEAN_MAX: float = 0.2
const LEAN_STEP: float = 0.035      # rad a frame at most: the eye reads a pop above about 0.05
const FALL_FRAMES: float = 11.0       # the fall: 1.45 rad in 11 frames, at most 0.2 rad a frame
const RISE_FRAMES: float = 30.0
const TIP_DOWN: float = 1.45        # rad: lying on its side
const PIVOT_M: float = 0.44         # the base's edge it tips over (outside every body part but the leg)

var figures: bool = true
var bodies: Array = []      # the robot's root a skater: the camera's subject
var robots: Array = []      # gen/robot_build.gd parts a skater
var st: Array = []          # per robot: the pose state (lean, knock, kick, wheel turn, foot)
var shown: Array = []
var puck: Node3D            # the ball
var ball_r: float = 0.3
var show                    # K2's skater_show.gd: the hit-stop and the shown carrier
var _human_input: Dictionary = {}


func _init(root: Node3D, build_script, snap: Dictionary, puck_radius: float, cart: Dictionary, _pawn_script: GDScript, show_script: GDScript, _hits_script: GDScript, _boost_script: GDScript, _use_figures: bool) -> void:
	Build = build_script
	show = show_script.new()
	show.cfg = show_script.config_of(cart)
	ball_r = puck_radius
	var teams: Array = cart["game"]["teams"]
	var sk: Array = snap["Skaters"]
	var human: int = int(snap["HumanIndex"])
	for i: int in sk.size():
		var team: int = int(sk[i]["Team"])
		var colour: Color = Color(String(teams[team]["colour_hex"])) if team < teams.size() else Color.WHITE
		var parts: Dictionary = Build.robot(root, colour.srgb_to_linear(), i == human, "Robot%d" % i)
		robots.append(parts)
		bodies.append(parts["root"])
		shown.append(true)
		st.append({"pitch": 0.0, "roll": 0.0, "vel": Vector2.ZERO, "wheel": 0.0, "knock_total": 0, "knock_age": 0, "knock_dir": Vector2.ZERO,
			"tip": 0.0, "kick": 0, "foot": Vector3.ZERO, "foot_set": false, "lunge": 0.0, "wob": 0})
	puck = Build.ball(root, ball_r)


func set_human_input(i: Dictionary) -> void:
	_human_input = i


func show_only(i: int) -> void:
	for k: int in bodies.size():
		shown[k] = k == i
		(bodies[k] as Node3D).visible = k == i
	# the gym keeps the ball: its scenes (tests/bot_ball.gd) are about it


## One sim frame: the show (hit-stop, shown carrier), every robot posed, the ball placed. Returns the hit-stop hold.
func draw(snap: Dictionary) -> bool:
	var sk: Array = snap["Skaters"]
	var frame: int = int(snap["Frame"])
	show.step_sim(snap, [])
	var held: bool = show.presentation_held(frame)
	for i: int in sk.size():
		if shown[i]:
			pose(i, sk[i], snap)                  # the robots are never held: a held pair would jump when the hold ends
	show.after_pawns(snap, [])
	var d: Dictionary = show.render(snap, [], 1.0)
	_place_ball(snap, d["puck"])
	return held


## The proof modes: one robot alone, and the ball where the sim has it.
func draw_skater(i: int, s: Dictionary, _frame: int = 0) -> void:
	pose(i, s, {})


func draw_ball(snap: Dictionary) -> void:
	var pk: Dictionary = snap["Puck"]
	var at: Vector2 = pk["Pos"]
	_place_ball(snap, Vector3(at.x, float(show.PUCK_HALF_HEIGHT_M) + float(pk["Z"]), at.y))


func head_world(i: int) -> Variant:
	if i < 0 or i >= robots.size():
		return null
	var head: Node3D = robots[i]["head"]
	return head.global_transform * Vector3(0, 0.5, 0)


## A world direction (rink x, y) in the robot's own frame (x ahead, z to its right as Godot draws it).
static func _local(d: Vector2, yaw: float) -> Vector3:
	return Vector3(d.x * cos(yaw) + d.y * sin(yaw), 0.0, -d.x * sin(yaw) + d.y * cos(yaw))


static func _step_to(x: float, want: float, step: float) -> float:
	return x + clampf(want - x, -step, step)


func pose(i: int, s: Dictionary, snap: Dictionary) -> void:
	var p: Dictionary = robots[i]
	var q: Dictionary = st[i]
	var pos: Vector2 = s["Pos"]
	var yaw: float = float(s["Yaw"])
	var root: Node3D = p["root"]
	var teleport: bool = (s["PrevPos"] as Vector2) == pos and Vector2(root.position.x, root.position.z).distance_to(pos) > 0.5
	root.position = Vector3(pos.x, 0.0, pos.y)
	root.rotation = Vector3(0.0, -yaw - deg_to_rad(float(s.get("SpinVisualYawDeg", 0.0))), 0.0)   # the spin move turns the body
	if teleport:
		root.reset_physics_interpolation()
	q["cut"] = teleport
	var vel: Vector2 = s["Vel"]
	var acc: Vector2 = (vel - (q["vel"] as Vector2)) / DT
	q["vel"] = vel
	var fwd := Vector2(cos(yaw), sin(yaw))
	var right := Vector2(-sin(yaw), cos(yaw))
	# wheels: the ground covered along the heading
	q["wheel"] = fmod(float(q["wheel"]) + vel.dot(fwd) * DT / Build.WHEEL_R, TAU)
	for w: String in ["wheel_l", "wheel_r"]:
		(p[w] as Node3D).rotation = Vector3(0.0, 0.0, -float(q["wheel"]))
	# lean: nose up when it speeds up, into the turn; the check's rock back and lunge; the sprint leans in
	var lunge: float = 0.0
	if int(s.get("CheckWindupLeft", 0)) > 0:
		lunge = -0.12
	if bool(s.get("bCheckThisFrame", false)) or bool(s.get("bLiftThisFrame", false)) or (bool(s.get("bHuman", false)) and bool(_human_input.get("bCheck", false))):
		q["lunge"] = 10.0                                         # the human's check press shows on its frame, landed or not
	if int(s.get("LiftWindupLeft", 0)) > 0 or bool(s.get("bCrossBraced", false)):
		lunge = -0.08
	if float(q["lunge"]) > 0.0:
		lunge = 0.22 * float(q["lunge"]) / 10.0
		q["lunge"] = float(q["lunge"]) - 1.0
	var want_pitch: float = clampf(acc.dot(fwd) * 0.012, -LEAN_MAX, LEAN_MAX) - lunge - (0.06 if bool(s.get("bSprinting", false)) else 0.0)
	var want_roll: float = clampf(-acc.dot(right) * 0.01, -LEAN_MAX, LEAN_MAX)
	if int(s.get("StumbleFrames", 0)) > 0:
		q["wob"] = int(q["wob"]) + 1
		want_roll += sin(float(q["wob"]) * 0.6) * 0.15
	q["pitch"] = _step_to(float(q["pitch"]), want_pitch, LEAN_STEP)
	q["roll"] = _step_to(float(q["roll"]), want_roll, LEAN_STEP)
	# the knock: tip over the base's edge toward KnockDir, lie, right itself
	var kf: int = int(s.get("KnockFrames", 0))
	if kf > 0:
		if int(q["knock_total"]) == 0 or kf > int(q["knock_total"]) - int(q["knock_age"]):
			q["knock_total"] = kf
			q["knock_age"] = 0
			var kd: Vector2 = s.get("KnockDir", Vector2.ZERO)
			q["knock_dir"] = kd if kd.length() > 0.1 else -fwd
		q["knock_age"] = int(q["knock_age"]) + 1
		var age: float = float(q["knock_age"])
		var tip: float = TIP_DOWN * smoothstep(0.0, 1.0, minf(1.0, age / FALL_FRAMES))
		if float(kf) < RISE_FRAMES:
			tip = minf(tip, TIP_DOWN * smoothstep(0.0, 1.0, float(kf) / RISE_FRAMES))
		q["tip"] = tip
	else:
		q["tip"] = _step_to(float(q["tip"]), 0.0, LEAN_STEP * 2.0)
		if float(q["tip"]) == 0.0:
			q["knock_total"] = 0
			q["knock_age"] = 0
	var tilt: Node3D = p["tilt"]
	var body: Node3D = p["body"]
	var dl: Vector3 = _local(q["knock_dir"], yaw)
	var piv: Vector3 = dl * PIVOT_M if float(q["tip"]) > 0.0 else Vector3.ZERO
	# the lean: the pitch turns the body about its axle (both wheels stay on the grass), the roll about the outer wheel's
	# contact (the inner wheel lifts); the knock tips the whole robot over its base's edge toward KnockDir
	var axle := Vector3(0.0, Build.WHEEL_R, 0.0)
	var foot_c := Vector3(0.0, 0.0, Build.WHEEL_Z * signf(float(q["roll"])))   # a positive roll (about +x) lowers the +z side: that wheel stays down
	var lean: Transform3D = Transform3D(Basis.IDENTITY, axle) * Transform3D(Basis(Vector3(0, 0, 1), float(q["pitch"])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -axle)
	lean = Transform3D(Basis.IDENTITY, foot_c) * Transform3D(Basis(Vector3(1, 0, 0), float(q["roll"])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot_c) * lean
	var knock := Transform3D.IDENTITY
	if float(q["tip"]) > 0.0 and dl.length() > 0.1:
		knock = Transform3D(Basis.IDENTITY, piv) * Transform3D(Basis(Vector3.UP.cross(dl).normalized(), float(q["tip"])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -piv)
	tilt.transform = knock * lean
	body.position = Vector3.ZERO
	_leg(i, s, snap, fwd)


## The kicking foot: on the blade (the sim's stick), drawn back by a charge, swung through on a shot or a pass, folded
## under the body while it is down. Two fixed bones (Build.THIGH, Build.SHIN) solved toward it.
func _leg(i: int, s: Dictionary, snap: Dictionary, fwd: Vector2) -> void:
	var p: Dictionary = robots[i]
	var q: Dictionary = st[i]
	var body: Node3D = p["body"]
	var blade: Vector2 = s["BladePos"]
	var pos: Vector2 = s["Pos"]
	if blade.distance_to(pos) > 3.0 or blade == Vector2.ZERO:
		blade = pos + fwd * 1.0
	var to: Vector2 = (blade - pos)
	var dir: Vector2 = to.normalized() if to.length() > 0.05 else fwd
	var target2: Vector2 = blade - dir * (ball_r * 0.7)            # the foot behind the ball, the ball at the blade
	var lift: float = 0.08
	var charge: int = maxi(int(s.get("ChargeFrames", 0)), int(s.get("PassChargeFrames", 0)))
	if charge > 0:
		var c01: float = clampf(float(charge) / 30.0, 0.0, 1.0)
		target2 -= dir * 0.45 * c01
		lift += 0.3 * c01
	if bool(s.get("bShotThisFrame", false)) or bool(s.get("bPassThisFrame", false)) or bool(s.get("bPokeThisFrame", false)) or bool(s.get("bLiftThisFrame", false)) or bool(s.get("bDekeThisFrame", false)):
		q["kick"] = 8
	if int(q["kick"]) > 0:
		var k01: float = float(q["kick"]) / 8.0
		target2 += dir * 0.55 * k01
		lift += 0.22 * k01
		q["kick"] = int(q["kick"]) - 1
	var world := Vector3(target2.x, lift, target2.y)
	var bx: Transform3D = body.global_transform
	var inv: Transform3D = bx.affine_inverse()
	var t: Vector3 = inv * world
	if float(q["tip"]) > 0.05:
		t = Build.HIP + Vector3(0.35, -0.2, 0.05)                  # folded while down
	# the foot never jumps more than 0.3 m a frame in the body (a kick's swing is 0.07 m a frame)
	if bool(q["foot_set"]) and not bool(q.get("cut", false)):
		var prev: Vector3 = q["foot"]
		var dlt: Vector3 = t - prev
		if dlt.length() > 0.3:
			t = prev + dlt.normalized() * 0.3
	var fw: Vector3 = bx * solve_leg(p, t)
	if fw.y < 0.06:                                           # never through the grass: lift the target by what is missing
		t = inv * (bx * t + Vector3(0.0, 0.06 - fw.y, 0.0))
		solve_leg(p, t)
	q["foot"] = t
	q["foot_set"] = true


## Two-bone solve in the body's frame: thigh from the hip, the knee bent up and out, the shin to the foot. Bone lengths fixed.
func solve_leg(p: Dictionary, target: Vector3) -> Vector3:
	var hip: Vector3 = Build.HIP
	var l1: float = Build.THIGH
	var l2: float = Build.SHIN
	var v: Vector3 = target - hip
	var d: float = clampf(v.length(), 0.15, l1 + l2 - 0.001)
	var u: Vector3 = v.normalized() if v.length() > 1e-4 else Vector3(1, 0, 0)
	var side: Vector3 = u.cross(Vector3.UP)
	side = side.normalized() if side.length() > 1e-3 else Vector3(0, 0, 1)
	var a: float = acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var thigh_dir: Vector3 = u.rotated(side, a)
	if thigh_dir.y < u.rotated(side, -a).y:
		thigh_dir = u.rotated(side, -a)                             # the knee up
	var knee: Vector3 = hip + thigh_dir * l1
	var foot: Vector3 = hip + u * d
	var shin_dir: Vector3 = (foot - knee).normalized()
	(p["thigh"] as Node3D).transform = Transform3D(_basis_y(thigh_dir), hip)
	(p["shin"] as Node3D).transform = Transform3D(_basis_y(shin_dir), knee)
	return foot                                                 # the foot in the body's frame


static func _basis_y(y: Vector3) -> Basis:
	var x: Vector3 = Vector3.UP.cross(y) if absf(y.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	x = x.normalized()
	var z: Vector3 = x.cross(y).normalized()
	return Basis(x, y, z)


## The ball: the show's place (its centre: the sim's Z is the ball's bottom), rolled by its own travel.
func _place_ball(snap: Dictionary, at: Vector3) -> void:
	var y: float = at.y - float(show.PUCK_HALF_HEIGHT_M) + ball_r
	var c := Vector3(at.x, y, at.z)
	var was: Vector3 = puck.position
	var cut: bool = Vector2(was.x, was.z).distance_to(Vector2(c.x, c.z)) > 3.0
	puck.position = c
	var mv := Vector3(c.x - was.x, 0.0, c.z - was.z)
	if not cut and mv.length() > 1e-4:
		var spin: Node3D = puck.get_meta(&"spin")
		var axis: Vector3 = Vector3.UP.cross(mv).normalized()
		spin.transform.basis = Basis(axis, mv.length() / ball_r) * spin.transform.basis
		spin.transform.basis = spin.transform.basis.orthonormalized()
	var shadow: Node3D = puck.get_meta(&"shadow")
	shadow.position = Vector3(c.x, 0.004, c.z)
	if cut:
		puck.reset_physics_interpolation()
		shadow.reset_physics_interpolation()


func reset_interpolation() -> void:
	for n: Node3D in bodies + [puck, puck.get_meta(&"shadow")]:
		n.reset_physics_interpolation()


## The visual checks' points (stair step 1): every robot's lowest drawn points and its two bones' measured lengths.
func probe(i: int) -> Dictionary:
	var p: Dictionary = robots[i]
	var body: Node3D = p["body"]
	var lows: Array = []
	for w: String in ["wheel_l", "wheel_r"]:
		var wn: Node3D = p[w]
		var ax: Vector3 = wn.global_transform.basis.z.normalized()      # the axle: the disc's lowest point is r * sqrt(1 - axle.y^2) below its centre
		lows.append(wn.global_transform.origin.y - Build.WHEEL_R * sqrt(maxf(0.0, 1.0 - ax.y * ax.y)))
	for c: Vector3 in [Vector3(0.36, 0.22, 0.3), Vector3(0.36, 0.22, -0.3), Vector3(-0.36, 0.22, 0.3), Vector3(-0.36, 0.22, -0.3), Vector3(-0.12, Build.HEAD_TOP, 0)]:
		lows.append((body.global_transform * c).y)
	var thigh: Node3D = p["thigh"]
	var shin: Node3D = p["shin"]
	var hip_w: Vector3 = thigh.global_transform.origin
	var knee_w: Vector3 = shin.global_transform.origin
	var foot_w: Vector3 = (p["foot"] as Node3D).global_transform.origin
	var root: Node3D = p["root"]
	return {"low": lows.min(), "foot": foot_w, "yaw": root.rotation.y, "root": root.position, "foot_y": foot_w.y, "thigh": hip_w.distance_to(knee_w), "shin": knee_w.distance_to(foot_w),
		"pitch": float(st[i]["pitch"]), "roll": float(st[i]["roll"]), "tip": float(st[i]["tip"]), "pos": Vector2(body.global_transform.origin.x, body.global_transform.origin.z)}
