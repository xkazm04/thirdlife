extends RefCounted
## The pier round the kit parts: planks, painted boards, boardwalk, sea, stalls, bunting, lanterns and the sky.

static func generate(_ctx) -> void:
	pass


## Half width of the deck at z, following the rounded corners.
static func _half(d: Dictionary, z: float) -> float:
	var cr: float = d["corner"]
	var u: float = maxf(absf(z) - (float(d["half_z"]) - cr), 0.0)
	return float(d["half_x"]) - cr + sqrt(maxf(cr * cr - u * u, 0.0))


static func build(Batch: GDScript, root: Node3D, d: Dictionary, look: Dictionary) -> void:
	var c: Dictionary = look["colors"]
	var p: Dictionary = look["pier"]
	var hx: float = d["half_x"]
	var hz: float = d["half_z"]
	var cr: float = d["corner"]
	var b = Batch.new()
	# planks across the deck
	var step: float = p["plank_w"]
	var rows: int = ceili(hz * 2.0 / step)
	for i: int in rows:
		var z0: float = -hz + i * hz * 2.0 / rows
		var z1: float = -hz + (i + 1) * hz * 2.0 / rows
		var a: float = _half(d, z0)
		var e: float = _half(d, z1)
		var col: String = c["planks"][(i * 2 + i / 3) % c["planks"].size()]
		b.quad(col, Vector3(-a, 0.008, z0), Vector3(a, 0.008, z0), Vector3(e, 0.008, z1 - 0.07), Vector3(-e, 0.008, z1 - 0.07), Vector3.UP)
		b.quad(c["gap"], Vector3(-e, 0.006, z1 - 0.07), Vector3(e, 0.006, z1 - 0.07), Vector3(e, 0.006, z1), Vector3(-e, 0.006, z1), Vector3.UP)
	b.box(c["cream"], Vector3(hx * 2.0, 0.004, 0.35), Vector3(0, 0.014, 0))
	var circle: float = p["circle_r"]
	for i: int in 40:
		var turn := Basis(Vector3.UP, TAU * i / 40.0)
		b.box(c["cream"], Vector3(0.35, 0.004, circle * TAU / 40.0 + 0.05), turn * Vector3(circle, 0.016, 0), turn)
	# painted panels on the inner face of the boards: [from, to, inward normal]
	var run: Array = []
	for s: float in [-1.0, 1.0]:
		run.append([Vector3(s * (hx - 0.02), 0, -(hz - cr)), Vector3(s * (hx - 0.02), 0, hz - cr), Vector3(-s, 0, 0)])
		for e: float in [-1.0, 1.0]:
			run.append([Vector3(e * float(d["goal_half"]), 0, s * (hz - 0.02)), Vector3(e * (hx - cr), 0, s * (hz - 0.02)), Vector3(0, 0, -s)])
			for j: int in 5:
				var a0: float = j * PI * 0.1
				var a1: float = (j + 1) * PI * 0.1
				var r: float = cr - 0.05
				var from := Vector3(e * (hx - cr + cos(a0) * r), 0, s * (hz - cr + sin(a0) * r))
				var to := Vector3(e * (hx - cr + cos(a1) * r), 0, s * (hz - cr + sin(a1) * r))
				run.append([from, to, Vector3(-e * cos((a0 + a1) * 0.5), 0, -s * sin((a0 + a1) * 0.5))])
	for seg: Array in run:
		var from: Vector3 = seg[0]
		var to: Vector3 = seg[1]
		var n: int = maxi(roundi(from.distance_to(to) / float(p["panel_w"])), 1)
		for i: int in n:
			var u: Vector3 = from.lerp(to, (i + 0.06) / n)
			var v: Vector3 = from.lerp(to, (i + 0.94) / n)
			var col: String = c["panels"][i % c["panels"].size()]
			var low := Vector3(0, float(p["panel_low"]), 0)
			var high := Vector3(0, float(p["panel_high"]), 0)
			b.quad(col, u + low, v + low, v + high, u + high, seg[2])
	# the boardwalk outside the deck, its pilings and low railing
	var wx: float = p["walk_x"]
	var wz: float = p["walk_z"]
	b.box(c["walk"], Vector3(wx * 2.0, 0.5, wz * 2.0), Vector3(0, -0.31, 0))
	for k: int in int(wz * 2.0 / 3.0):
		b.box(c["gap"], Vector3(wx * 2.0, 0.004, 0.08), Vector3(0, -0.055, -wz + 1.5 + k * 3.0))
	for s: float in [-1.0, 1.0]:
		b.box(c["cream"], Vector3(0.16, 0.12, wz * 2.0), Vector3(s * wx, 1.0, 0))
		b.box(c["cream"], Vector3(wx * 2.0, 0.12, 0.16), Vector3(0, 1.0, s * wz))
		for k: int in int(wz * 2.0 / 4.0) + 1:
			b.box(c["wood_dark"], Vector3(0.2, 1.05, 0.2), Vector3(s * wx, 0.48, -wz + k * 4.0))
			b.cyl(c["wood_dark"], 0.4, 3.0, Vector3(s * (wx - 1.0), -2.0, -wz + k * 4.0), Basis.IDENTITY, 6)
		for k: int in int(wx * 2.0 / 4.0) + 1:
			b.box(c["wood_dark"], Vector3(0.2, 1.05, 0.2), Vector3(-wx + k * 4.0, 0.48, s * wz))
	# stalls with striped awnings
	var stall: int = 0
	for at: Array in p["stalls"]:
		var o := Vector3(at[0], 0, at[1])
		b.box(c["panels"][stall % 2], Vector3(3.2, 1.3, 2.4), o + Vector3(0, 0.65, 0))
		for sx: float in [-1.5, 1.5]:
			b.box(c["wood_dark"], Vector3(0.16, 3.0, 0.16), o + Vector3(sx, 1.5, 1.2))
			b.box(c["wood_dark"], Vector3(0.16, 3.0, 0.16), o + Vector3(sx, 1.5, -1.2))
		for k: int in 6:
			b.box(c["red"] if k % 2 == 0 else c["cream"], Vector3(0.6, 0.18, 3.2), o + Vector3(-1.5 + k * 0.6, 3.05, 0))
		stall += 1
	# bunting: [from, to]
	for line: Array in p["bunting"]:
		_bunting(b, Vector3(line[0][0], line[0][1], line[0][2]), Vector3(line[1][0], line[1][1], line[1][2]), c["flags"], float(p["flag_step"]), float(p["flag_h"]))
	# team bunting on the goal frames
	var gw: float = d["goal_half"]
	_bunting(b, Vector3(-gw, 3.0, -hz - 0.4), Vector3(gw, 3.0, -hz - 0.4), [c["mint"], c["cream"]], 0.8, 0.4)
	_bunting(b, Vector3(-gw, 2.9, hz + 2.8), Vector3(gw, 2.9, hz + 2.8), [c["red"], c["cream"]], 0.8, 0.3)
	b.commit(root)


static func _bunting(b, from: Vector3, to: Vector3, cols: Array, step: float, h: float) -> void:
	var n: int = maxi(int(from.distance_to(to) / step), 1)
	var along: Vector3 = (to - from) / n
	var face: Vector3 = along.cross(Vector3.UP).normalized()
	for i: int in n:
		var u: Vector3 = from + along * i + Vector3(0, -sin(PI * i / n) * h, 0)
		var v: Vector3 = from + along * (i + 1) + Vector3(0, -sin(PI * (i + 1) / float(n)) * h, 0)
		for s: float in [-1.0, 1.0]:
			b.tri(cols[i % cols.size()], u, v, (u + v) * 0.5 + Vector3(0, -h, 0), face * s)
		b.box("#3a2a22", Vector3(0.05, 0.05, u.distance_to(v)), (u + v) * 0.5, Basis.looking_at((v - u).normalized()))


## Meshes whose colour changes with the time of day, each under its own role name.
static func build_lit(Batch: GDScript, root: Node3D, d: Dictionary, look: Dictionary) -> Dictionary:
	var p: Dictionary = look["pier"]
	var s: Dictionary = look["sky"]
	var out: Dictionary = {}
	var b = Batch.new()
	var far: float = p["horizon"]
	var side: float = p["horizon_side"]
	var sea_y: float = p["sea_y"]
	b.quad("#000001", Vector3(-side, sea_y, -far), Vector3(side, sea_y, -far), Vector3(side, sea_y, side), Vector3(-side, sea_y, side), Vector3.UP)
	out["sea"] = b.commit(root)["#000001"]
	for k: int in 26:
		var x: float = fposmod(k * 47.0, 150.0) - 75.0
		var z: float = fposmod(k * 29.0, far + 40.0) - far + 4.0
		if absf(x) < float(p["walk_x"]) + 4.0 and absf(z) < float(p["walk_z"]) + 2.0:
			x = signf(x + 0.5) * (float(p["walk_x"]) + 6.0 + fposmod(k * 7.0, 20.0))
		b.box("#000001", Vector3(5.0 + k % 4, 0.05, 0.35), Vector3(x, sea_y + 0.05, z))
	out["foam"] = b.commit(root)["#000001"]
	var bands: Array = s["band_tops"]
	var low: float = sea_y
	for i: int in bands.size():
		var top: float = bands[i]
		b.quad("#000001", Vector3(-side, low, -far), Vector3(side, low, -far), Vector3(side, top, -far), Vector3(-side, top, -far), Vector3.BACK)
		for e: float in [-1.0, 1.0]:
			b.quad("#000001", Vector3(e * side, low, -far), Vector3(e * side, low, side), Vector3(e * side, top, side), Vector3(e * side, top, -far), Vector3(-e, 0, 0))
		out["band%d" % i] = b.commit(root)["#000001"]
		low = top
	# the setting sun, half sunk in the sea
	var sun: float = s["sun_r"]
	var centre := Vector3(float(s["sun_x"]), sea_y, -far + 0.3)
	for i: int in 16:
		var a0: float = PI * i / 16.0
		var a1: float = PI * (i + 1) / 16.0
		b.tri("#000001", centre, centre + Vector3(cos(a0), sin(a0), 0) * sun, centre + Vector3(cos(a1), sin(a1), 0) * sun, Vector3.BACK)
	# the sun's path on the water, in broken streaks that widen towards the pier
	for k: int in int(s["glints"]):
		var w: float = sun * (0.5 + 0.09 * k) * (1.0 if k % 2 == 0 else 0.6)
		b.box("#000001", Vector3(w, 0.04, 0.4), Vector3(centre.x + (k % 3 - 1) * 1.2, sea_y + 0.08, -far + 2.0 + k * 2.6))
	out["sun"] = b.commit(root)["#000001"]
	for at: Array in p["mast_lamps"]:
		b.box("#000001", Vector3(1.4, 0.8, 1.4), Vector3(at[0], at[1], at[2]))
	out["mast"] = b.commit(root)["#000001"]
	# lanterns on the board rail, round the deck
	var hx: float = d["half_x"]
	var hz: float = d["half_z"]
	var y: float = float(d["board_h"]) + 0.42
	var spots: Array = []
	for e: float in [-1.0, 1.0]:
		for k: int in 9:
			spots.append(Vector3(e * (hx + 0.2), y, -28.0 + k * 7.0))
		for x: float in [-14.0, -9.5, 9.5, 14.0]:
			spots.append(Vector3(x, y, e * (hz + 0.2)))
	for at: Vector3 in spots:
		b.ball(["#000001"], float(p["lantern_r"]), at, 8)
	out["lantern"] = b.commit(root)["#000001"]
	return out
