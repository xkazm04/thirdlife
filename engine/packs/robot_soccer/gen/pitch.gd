extends RefCounted
## Robot soccer's pitch (lane G-robot, 29 Nov): the cartridge's rink drawn as a walled football pitch, the way Rocket League
## walls its field. The sim is the rink core's: the outline, the goal line (L/2 - 4, FJamRinkConfig::GoalLineX), the goals
## (game.rink.goal_width_m x goal_height_m) and the walls where the boards are. Only the paint differs from gen/tj_rink.gd:
## mown grass in stripes, white football lines (halfway line, centre circle, both boxes, spots), a steel wall with a white
## cap and a yellow kick strip, white goal frames, and a concrete apron round it under the open sky. Visual only.

const TjRink := preload("tj_rink.gd")
const Z_PAINT: float = 0.006
const LINE_HW: float = 0.06          # 12 cm lines (a football pitch's are 12 cm)
const STRIPE_M: float = 4.0          # mowing stripes 4 m wide
const WALL_H: float = 1.2            # the boards' height (RinkActor.h:60; the sim's wall)
const WALL_T: float = 0.25


static func generate(ctx) -> void:
	ctx.root.set_meta(&"robot_pitch", "gen/pitch.gd")


## Builds the pitch under `parent` (rink x -> x, rink y -> z, up -> y). `rink`: the cartridge's game.rink.
static func build(parent: Node3D, rink: Dictionary) -> Node3D:
	var L: float = float(rink["length_m"])
	var W: float = float(rink["width_m"])
	var R: float = float(rink["corner_radius_m"])
	var goal_w: float = float(rink.get("goal_width_m", 4.0))
	var goal_h: float = float(rink.get("goal_height_m", 0.61))
	var node := Node3D.new()
	node.name = "Pitch"
	parent.add_child(node)
	var line: Array = TjRink.outline(L, W, R, 12)
	var mk := TLMesh.new(51)
	var poly := PackedVector2Array()
	for p: Vector2 in line:
		poly.append(p)
	mk.prism(poly, -0.2, 0.0, "grass", Color.WHITE, 1.0, true, false)
	_stripes(mk, L, W, R)
	_lines(mk, L, W, R, goal_w)
	_walls(mk, line)
	for s: float in [-1.0, 1.0]:
		_goal(mk, s, L * 0.5 - 4.0, goal_w, goal_h)
	_apron(mk, L, W)
	var mi: MeshInstance3D = mk.instance("RobotPitch")
	node.add_child(mi)
	return node


## The half width of the pitch at x (the corner arcs cut it).
static func _half_at(x: float, L: float, W: float, R: float) -> float:
	var hx: float = L * 0.5
	var hz: float = W * 0.5
	var dx: float = absf(x) - (hx - R)
	if dx <= 0.0:
		return hz
	dx = minf(dx, R)
	return hz - (R - sqrt(maxf(0.0, R * R - dx * dx)))


static func _stripes(mk: TLMesh, L: float, W: float, R: float) -> void:
	var n: int = int(ceil(L / STRIPE_M))
	var x0: float = -float(n) * STRIPE_M * 0.5
	for i: int in n:
		if i % 2 == 0:
			continue
		var a: float = maxf(x0 + float(i) * STRIPE_M, -L * 0.5)
		var b: float = minf(a + STRIPE_M, L * 0.5)
		var steps: int = 4
		for k: int in steps:
			var xa: float = lerpf(a, b, float(k) / float(steps))
			var xb: float = lerpf(a, b, float(k + 1) / float(steps))
			var ha: float = _half_at(xa, L, W, R) - 0.02
			var hb: float = _half_at(xb, L, W, R) - 0.02
			mk.quad_up(Vector3(xa, Z_PAINT * 0.5, -ha), Vector3(xb, Z_PAINT * 0.5, -hb), Vector3(xb, Z_PAINT * 0.5, hb), Vector3(xa, Z_PAINT * 0.5, ha), "grass_dark")


static func _strip(mk: TLMesh, a: Vector2, b: Vector2, hw: float) -> void:
	var d: Vector2 = (b - a).normalized()
	var n: Vector2 = Vector2(-d.y, d.x) * hw
	mk.quad_up(Vector3(a.x + n.x, Z_PAINT, a.y + n.y), Vector3(b.x + n.x, Z_PAINT, b.y + n.y), Vector3(b.x - n.x, Z_PAINT, b.y - n.y), Vector3(a.x - n.x, Z_PAINT, a.y - n.y), "line_white")


static func _arc(mk: TLMesh, c: Vector2, r0: float, r1: float, a0: float, a1: float, seg: int) -> void:
	for i: int in seg:
		var t0: float = a0 + (a1 - a0) * float(i) / float(seg)
		var t1: float = a0 + (a1 - a0) * float(i + 1) / float(seg)
		var o0: Vector2 = c + Vector2(cos(t0), sin(t0)) * r1
		var o1: Vector2 = c + Vector2(cos(t1), sin(t1)) * r1
		var i0: Vector2 = c + Vector2(cos(t0), sin(t0)) * r0
		var i1: Vector2 = c + Vector2(cos(t1), sin(t1)) * r0
		mk.quad_up(Vector3(i0.x, Z_PAINT, i0.y), Vector3(o0.x, Z_PAINT, o0.y), Vector3(o1.x, Z_PAINT, o1.y), Vector3(i1.x, Z_PAINT, i1.y), "line_white")


## A football pitch's lines scaled to the cartridge's goal: the halfway line, the centre circle (r 5), both penalty boxes
## (goal width + 11 m wide, 8 m deep) and goal boxes (goal width + 4 m, 3 m deep), the spots, the goal lines.
static func _lines(mk: TLMesh, L: float, W: float, R: float, goal_w: float) -> void:
	var gl: float = L * 0.5 - 4.0
	var hz_gl: float = _half_at(gl, L, W, R) - 0.5
	_strip(mk, Vector2(0, -W * 0.5 + 0.5), Vector2(0, W * 0.5 - 0.5), LINE_HW)
	_arc(mk, Vector2.ZERO, 5.0 - LINE_HW, 5.0 + LINE_HW, 0.0, TAU, 72)
	_arc(mk, Vector2.ZERO, 0.0, 0.22, 0.0, TAU, 16)
	for s: float in [-1.0, 1.0]:
		_strip(mk, Vector2(s * gl, -hz_gl), Vector2(s * gl, hz_gl), LINE_HW)
		for box: Array in [[goal_w * 0.5 + 5.5, 8.0], [goal_w * 0.5 + 2.0, 3.0]]:
			var hw: float = minf(float(box[0]), hz_gl)
			var x1: float = s * (gl - float(box[1]))
			_strip(mk, Vector2(s * gl, -hw), Vector2(x1, -hw), LINE_HW)
			_strip(mk, Vector2(s * gl, hw), Vector2(x1, hw), LINE_HW)
			_strip(mk, Vector2(x1, -hw - LINE_HW), Vector2(x1, hw + LINE_HW), LINE_HW)
		_arc(mk, Vector2(s * (gl - 6.0), 0.0), 0.0, 0.18, 0.0, TAU, 16)
		var a0: float = PI * 0.5 if s > 0.0 else -PI * 0.5
		var c := Vector2(s * (gl - 6.0), 0.0)
		var cut: float = acos(clampf(2.0 / 4.5, -1.0, 1.0))   # the arc outside the box: 2 m from the spot to the box's edge
		_arc(mk, c, 4.5 - LINE_HW, 4.5 + LINE_HW, a0 + cut, a0 + PI - cut, 32)


## The walls on the outline (the sim's boards): steel, a white cap, a yellow kick strip on the pitch side.
static func _walls(mk: TLMesh, line: Array) -> void:
	for i: int in line.size():
		var p0: Vector2 = line[i]
		var p1: Vector2 = line[(i + 1) % line.size()]
		if p0.distance_to(p1) < 0.01:
			continue
		var d: Vector2 = (p1 - p0).normalized()
		var o: Vector2 = Vector2(d.y, -d.x)
		var e: Vector2 = d * 0.02
		mk.bar(Vector3(p0.x - e.x + o.x * WALL_T * 0.5, 0.0, p0.y - e.y + o.y * WALL_T * 0.5), Vector3(p1.x + e.x + o.x * WALL_T * 0.5, 0.0, p1.y + e.y + o.y * WALL_T * 0.5), WALL_T, WALL_H * 2.0, "steel_dark")
		mk.bar(Vector3(p0.x - e.x + o.x * WALL_T * 0.5, WALL_H, p0.y - e.y + o.y * WALL_T * 0.5), Vector3(p1.x + e.x + o.x * WALL_T * 0.5, WALL_H, p1.y + e.y + o.y * WALL_T * 0.5), WALL_T + 0.06, 0.16, "white")
		mk.bar(Vector3(p0.x - e.x - o.x * 0.01, 0.0, p0.y - e.y - o.y * 0.01), Vector3(p1.x + e.x - o.x * 0.01, 0.0, p1.y + e.y - o.y * 0.01), 0.02, 0.5, "yellow")


## The goals: the rink core's goal volume (posts' inner faces at +-w/2, the bar's underside at h, 1.5 m deep), in white.
static func _goal(mk: TLMesh, sd: float, gl: float, w: float, h: float) -> void:
	var pt: float = 0.14
	var lt: float = 0.08
	var dd: float = 1.5
	var hw: float = w * 0.5
	var xp: float = hw + pt * 0.5
	var top: float = h + pt * 0.5
	var bh: float = minf(1.0, h * 0.7)
	var ct: float = 0.03
	var cell: float = 0.3
	for sx: float in [-1.0, 1.0]:
		mk.bar(_at(sd, gl, sx * xp, 0.0, 0.0), _at(sd, gl, sx * xp, 0.0, h + pt), pt, pt, "white")
		mk.bar(_at(sd, gl, sx * xp, -lt * 0.5, lt * 0.5), _at(sd, gl, sx * xp, dd + lt * 0.5, lt * 0.5), lt, lt, "white")
		mk.bar(_at(sd, gl, sx * xp, dd, 0.0), _at(sd, gl, sx * xp, dd, bh), lt, lt, "white")
		mk.bar(_at(sd, gl, sx * xp, 0.0, top), _at(sd, gl, sx * xp, dd, bh), lt, lt, "white")
	mk.bar(_at(sd, gl, -(hw + pt), 0.0, top), _at(sd, gl, hw + pt, 0.0, top), pt, pt, "white")
	mk.bar(_at(sd, gl, -(hw + pt), dd, lt * 0.5), _at(sd, gl, hw + pt, dd, lt * 0.5), lt, lt, "white")
	mk.bar(_at(sd, gl, -(hw + pt), dd, bh), _at(sd, gl, hw + pt, dd, bh), lt, lt, "white")
	var nx: int = maxi(4, roundi(w / cell))
	var f0 := Vector2(pt * 0.2, top)
	var b0 := Vector2(dd, bh)
	var nt: int = maxi(3, roundi((b0 - f0).length() / cell))
	for i: int in range(1, nx):
		var x: float = -hw + w * float(i) / float(nx)
		mk.bar(_at(sd, gl, x, f0.x, f0.y), _at(sd, gl, x, b0.x, b0.y), ct, ct, "goal_net")
		mk.bar(_at(sd, gl, x, dd, bh), _at(sd, gl, x, dd, lt * 0.5), ct, ct, "goal_net")
	for j: int in range(1, nt):
		var q: Vector2 = f0.lerp(b0, float(j) / float(nt))
		mk.bar(_at(sd, gl, -xp, q.x, q.y), _at(sd, gl, xp, q.x, q.y), ct, ct, "goal_net")
	var nb: int = maxi(2, roundi(bh / cell))
	for j: int in range(1, nb):
		mk.bar(_at(sd, gl, -xp, dd, bh * float(j) / float(nb)), _at(sd, gl, xp, dd, bh * float(j) / float(nb)), ct, ct, "goal_net")


static func _at(side: float, gl: float, x: float, o: float, z: float) -> Vector3:
	return Vector3(side * (gl + o), z, x)


## Round the walls: a concrete apron 8 m wide, then dry grass to the horizon (the sky is the style's).
static func _apron(mk: TLMesh, L: float, W: float) -> void:
	var hx: float = L * 0.5 + 8.0
	var hz: float = W * 0.5 + 8.0
	mk.boxm(Vector3(-hx, -0.25, -hz), Vector3(hx, -0.03, hz), "concrete")
	mk.boxm(Vector3(-hx - 120.0, -0.4, -hz - 120.0), Vector3(hx + 120.0, -0.26, hz + 120.0), "grass_dark")
