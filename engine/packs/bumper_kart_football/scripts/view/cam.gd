extends RefCounted
## The play camera, as Rocket League's: behind the player's kart, low; ball cam (C) turns it to keep the ball in
## view, car cam looks along the kart. Numbers in data/tuning.json camera (uu). Visual only.

var ctx
var g
var cam: Camera3D
var at := Vector3.ZERO
var look := Vector3.ZERO
var dir := Vector3(0, 0, 1)            # from the kart to the camera, flat (turned, never cut through: the distance holds)
var pitch_now: float = 0.0


func setup(c, game) -> void:
	ctx = c
	g = game
	var k = g.player
	at = k.pos + Vector3(0, 3, 6)
	cam = ctx.cameras.add_view(&"play", at, k.pos, _fov_v())
	ctx.cameras.set_subject(&"play", k.visual)
	ctx.cameras.add_view(&"overview", Vector3(0, 95, 120), Vector3(0, 0, 8), 50.0)
	snap()


## Rocket League's field of view is horizontal (90 by default); Godot's lens angle is vertical: converted by the picture's shape.
func _fov_v() -> float:
	var h: float = deg_to_rad(float(g.cfg["camera"]["fov"]))
	return rad_to_deg(2.0 * atan(tan(h * 0.5) / ctx.cameras.aspect()))


func _m(uu: float) -> float:
	return uu * float(g.cfg["units"]["m_per_uu"])


func _want(d_now: Variant = null) -> Array:
	var c: Dictionary = g.cfg["camera"]
	var k = g.player
	var base: Vector3 = k.pos if k.alive() else k.pos
	var aim: Vector3
	var d: Vector3
	if g.ball_cam:
		d = base - (g.ball["pos"] as Vector3)
		d.y = 0.0
		if d.length() < 0.5:
			d = -k.fwd()
		d = d.normalized()
		aim = g.ball["pos"]
	else:
		var v: Vector3 = k.vel
		v.y = 0.0
		d = -(v.normalized() if v.length() > 3.0 and v.dot(k.fwd()) > 0.0 else k.fwd())
		aim = base - d * 20.0
	if d_now != null:
		d = d_now
	# a high ball pulls the lens back (up to twice as far), so it can tilt up to the ball and keep the kart in
	var pull: float = 1.0
	if g.ball_cam:
		pull += clampf(((g.ball["pos"] as Vector3).y - 4.0) / 10.0, 0.0, 1.0)
	var pos: Vector3 = base + d * _m(c["dist"]) * pull + Vector3(0, _m(c["height"]), 0)
	# behind the boards the lens stays high enough to look over them (as a TV camera on the rail); past the deck's edge
	# it is held in, and comes down as it comes in, so the kart and the ball keep their angles
	var a: Dictionary = g.law.arena
	var out_x: float = float(a["hx"]) + 4.0
	var out_z: float = float(a["hz"]) + float(a["goal_depth"]) + 2.0
	var inside := Vector3(clampf(pos.x, -out_x, out_x), pos.y, clampf(pos.z, -out_z, out_z))
	pos.x = inside.x
	pos.z = inside.z
	var want_flat: float = _m(c["dist"]) * pull
	var got_flat: float = Vector2(pos.x - base.x, pos.z - base.z).length()
	pos.y = base.y + _m(c["height"]) * clampf(got_flat / maxf(want_flat, 0.1), 0.35, 1.0)
	if absf(pos.x) > float(a["hx"]) or absf(pos.z) > float(a["hz"]):
		pos.y = maxf(pos.y, _m(float(g.cfg["arena"]["board_h"])) + 1.5)
	# never look so far up that the kart leaves the bottom of the picture
	var to: Vector3 = aim - pos
	var flat: float = Vector2(to.x, to.z).length()
	var pitch: float = atan2(to.y, maxf(flat, 0.01))
	# the kart stays in the lower part of the picture: the lens tilts up at most until the kart nears the bottom edge
	var half_v: float = deg_to_rad(cam.fov) * 0.5
	var kd: float = maxf(Vector2(base.x - pos.x, base.z - pos.z).length(), 0.5)
	var kart_angle: float = atan2(base.y + 0.5 - pos.y, kd)
	var hi: float = minf(float(c["ball_pitch_max"]), kart_angle + half_v - float(c["kart_margin"]))
	var lo: float = float(c["car_pitch"]) - 0.25
	pitch = clampf(pitch, minf(lo, hi - 0.3), hi)
	var fl := Vector3(to.x, 0, to.z).normalized() if flat > 0.01 else -d
	return [pos, fl, pitch, d]


func snap() -> void:
	var w: Array = _want()
	dir = w[3]
	look = w[1]
	pitch_now = w[2]
	_place(_want(dir))


## The swing: the direction from the kart to the lens turns toward the wanted one by `follow` of the angle a frame,
## so the lens circles the kart at its distance; the look turns the same way.
func tick(_frame: int) -> void:
	var f: float = float(g.cfg["camera"]["follow"])
	var w: Array = _want()
	var want_d: Vector3 = w[3]
	var ang: float = dir.signed_angle_to(want_d, Vector3.UP)
	dir = dir.rotated(Vector3.UP, ang * f).normalized()
	var now: Array = _want(dir)
	var wl: Vector3 = now[1]
	var la: float = look.signed_angle_to(wl, Vector3.UP)
	look = look.rotated(Vector3.UP, la * f).normalized()
	pitch_now = lerpf(pitch_now, float(now[2]), f)
	_place(now)


func _place(now: Array) -> void:
	at = now[0]
	# the last word: the kart is never under the picture's bottom edge, whatever the swing and the boards did
	var k = g.player
	var kp: Vector3 = k.pos + Vector3(0, 0.6, 0)
	var flat_k: float = maxf(Vector2(kp.x - at.x, kp.z - at.z).length(), 0.3)
	var along: float = maxf(Vector3(kp.x - at.x, 0, kp.z - at.z).dot(look), flat_k * 0.5)
	var below: float = atan2(kp.y - at.y, along)
	var half_v: float = deg_to_rad(cam.fov) * 0.5
	var floor_p: float = below + half_v - float(g.cfg["camera"]["kart_margin"])
	if pitch_now > floor_p and flat_k > 2.0:
		pitch_now = floor_p
	var tgt: Vector3 = at + look * cos(pitch_now) * 10.0 + Vector3(0, sin(pitch_now) * 10.0, 0)
	cam.look_at_from_position(at, tgt)
