extends RefCounted
## The chase view: behind your plane, its line pulled toward Vesper when she is off your nose (at most pull_max of the
## way), so the duel stays in one picture; in a loop it holds still and watches you go round; never under the ground. Visual only,
## except `rival_in_frame` (read from the camera's own pose, the same in every run) for the tests.

var game
var view: Camera3D
var eye := Vector3.ZERO
var look := Vector3.ZERO
var up := Vector3.UP
var rival_in_frame := false
var you_in_frame := false
var jump := 0.0
var loop_eye := Vector3.ZERO   # in a loop the view holds where it stood and watches the plane go round (never upside down)


func setup(g) -> void:
	game = g
	var c: Dictionary = game.tune["camera"]
	view = game.ctx.cameras.add_view(&"chase", Vector3(0, 50, 80), Vector3(0, 45, 0), float(c["fov"]))
	game.ctx.cameras.set_subject(&"chase", game.me.node)


func _want() -> Array:
	var c: Dictionary = game.tune["camera"]
	var me = game.me
	var f: Vector3 = me.forward()
	var u: Vector3 = Vector3.UP
	var dir: Vector3 = f
	var rv = game.rival
	if rv.state != "parked" and rv.state != "down" and me.flying():
		var rel: Vector3 = rv.pos - me.pos
		var ang: float = f.angle_to(rel)
		var from: float = deg_to_rad(float(c["pull_from_deg"]))
		if ang > from and rel.length() < 220.0 and me.state != "loop":
			var w: float = clampf((ang - from) / PI, 0.0, float(c["pull_max"]))
			dir = f.slerp(rel.normalized(), w).normalized()
	# the horizon stays in the picture: the view's line is held within max_tilt of level (not in a loop)
	if me.state != "loop":
		var flat := Vector3(dir.x, 0.0, dir.z)
		if flat.length() < 0.05:
			flat = Vector3(f.x, 0.0, f.z) if Vector2(f.x, f.z).length() > 0.05 else Vector3.FORWARD
		var lim: float = deg_to_rad(float(c["max_tilt_deg"]))
		var a: float = clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()), -lim, lim)
		dir = flat.normalized() * cos(a) + Vector3.UP * sin(a)
	if me.state == "falling" or me.state == "down":
		dir = Vector3(f.x, 0.0, f.z).normalized() if Vector2(f.x, f.z).length() > 0.05 else Vector3.FORWARD
	var e: Vector3 = me.pos - dir * float(c["back"]) + u * float(c["up"])
	var at: Vector3 = me.pos + dir * float(c["ahead"])
	var top: float = game.world.top_at(e.x, e.z) + float(c["floor"])
	e.y = maxf(e.y, top)
	return [e, at, u]


func snap() -> void:
	var w: Array = _want()
	eye = w[0]
	look = w[1]
	up = w[2]
	_apply()


func tick() -> void:
	var c: Dictionary = game.tune["camera"]
	var w: Array = _want()
	var was: Vector3 = eye
	if game.me.state == "loop":
		if loop_eye == Vector3.ZERO:
			loop_eye = eye
		eye = eye.lerp(loop_eye, float(c["follow"]))
		look = look.lerp(game.me.pos, float(c["look"]))
		up = Vector3.UP
	else:
		loop_eye = Vector3.ZERO
		eye = eye.lerp(w[0], float(c["follow"]))
		look = look.lerp(w[1], float(c["look"]))
		up = Vector3.UP
	jump = (eye - was).length()
	_apply()


func _apply() -> void:
	var d: Vector3 = look - eye
	if d.length() < 0.1:
		return
	var u: Vector3 = up if absf(d.normalized().dot(up)) < 0.98 else Vector3.BACK
	view.transform = Transform3D(Basis.looking_at(d.normalized(), u), eye)
	rival_in_frame = _in_frame(game.rival.pos)
	you_in_frame = _in_frame(game.me.pos)


func _in_frame(p: Vector3) -> bool:
	var v: Vector3 = view.transform.basis.inverse() * (p - eye)
	if v.z > -0.5:
		return false
	var tv: float = tan(deg_to_rad(float(game.tune["camera"]["fov"])) * 0.5)
	return absf(v.y / -v.z) < tv and absf(v.x / -v.z) < tv * 16.0 / 9.0


func state() -> Dictionary:
	return {"eye": [eye.x, eye.y, eye.z], "look": [look.x, look.y, look.z], "rival_in_frame": rival_in_frame, "you_in_frame": you_in_frame, "jump": jump}
