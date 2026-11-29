extends RefCounted
## The painted tubs, kid drivers and the stitched ball. Visual only; sizes are metres on the core's kart nodes.

static func generate(_ctx) -> void:
	pass


static func dress_kart(Batch: GDScript, visual: Node3D, red: bool, c: Dictionary, kid: Dictionary) -> void:
	var main: String = c["red"] if red else c["mint"]
	var cream: String = c["cream"]
	var dark: String = c["dark"]
	var steel: String = c["steel"]
	var b = Batch.new()
	var lie := Basis(Vector3.RIGHT, PI * 0.5)
	b.torus(dark, 0.8, 0.27, Vector3(0, 0.29, 0))
	_put(b, visual.get_node("Ring"))
	var long := Basis.from_scale(Vector3(1.0, 1.0, 1.15))
	b.lathe([main, cream], [[0.0, -0.3], [0.55, -0.28], [0.74, -0.08], [0.78, 0.14], [0.72, 0.32]], 16, Vector3.ZERO, long)
	b.torus(cream, 0.7, 0.07, Vector3(0, 0.33, 0), long, 20)
	b.lathe([dark], [[0.66, 0.28], [0.0, 0.29]], 16, Vector3.ZERO, long)
	_put(b, visual.get_node("Tub"))
	for i: int in 4:
		b.torus(steel, 0.14, 0.035, Vector3(0, 0, 0.16 - i * 0.1), lie, 12)
	b.cyl(dark, 0.14, 0.95, Vector3(0, 0, -0.24), Basis(Vector3.BACK, PI * 0.5))
	for s: float in [-0.5, 0.5]:
		b.ball([steel], 0.1, Vector3(s, 0, -0.24), 8)
	_put(b, visual.get_node("Spring"))
	var tr: float = kid["torso_r"]
	b.lathe([main, cream], [[0.0, 0.0], [tr, 0.05], [tr * 0.95, 0.45], [tr * 0.55, 0.68], [0.0, 0.72]], 12, Vector3.ZERO)
	_put(b, visual.get_node("Driver"))
	# a big kid's head under a striped crash helmet; offsets are baked in, hits.gd moves the Look node
	var hr: float = kid["helmet_r"]
	var o := Vector3(0, float(kid["head_up"]), 0)
	b.ball([c["skin"]], hr * 0.84, o + Vector3(0, -0.03, -0.03), 12)
	_helmet(b, [main, cream if red else c["mint_deep"]], hr, o + Vector3(0, 0.05, 0.03), int(kid["stripes"]))
	for s: float in [-0.3, 0.3]:
		b.ball([dark], hr * 0.13, o + Vector3(s * hr, -0.08 * hr, -0.84 * hr), 6)
		b.ball([cream], hr * 0.18, o + Vector3(s * hr * 1.9, -0.2 * hr, -0.1), 6)
	b.box(dark, Vector3(hr * 0.4, 0.04, 0.04), o + Vector3(0, -0.45 * hr, -0.76 * hr))
	_put(b, visual.get_node("Driver/Head"))
	for arm: Node in [visual.get_node("Driver/ArmL"), visual.get_node("Driver/ArmR")]:
		b.cyl(main, float(kid["arm_r"]), 0.5, Vector3(0, 0, -0.25), lie, 8)
		b.ball([cream if red else dark], float(kid["glove_r"]), Vector3(0, 0, -0.55), 8)
		_put(b, arm)
	# the pole's top is 3 m above the deck (the node sits 0.9 m up)
	b.cyl(dark, 0.04, 2.1, Vector3(0, 1.05, 0), Basis.IDENTITY, 6)
	b.ball([c["brass"]], 0.09, Vector3(0, 2.1, 0), 8)
	_put(b, visual.get_node("Pole"))
	# the Pennant node sits 3.7 m up: the cloth hangs from 3.0 m down to 2.5 m, over the 2.4 m ball
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		var x: float = n.x * 0.012
		b.tri(main, Vector3(x, -0.65, 0), Vector3(x, -1.25, 0), Vector3(x, -0.95, 1.4), n)
		b.tri(cream, Vector3(x * 2.0, -0.85, 0), Vector3(x * 2.0, -1.05, 0), Vector3(x * 2.0, -0.95, 0.95), n)
	# a level wing of the same cloth: from behind and above the upright one is edge-on
	for up: Vector3 in [Vector3.UP, Vector3.DOWN]:
		var y: float = -0.95 + up.y * 0.012
		b.tri(main, Vector3(-0.45, y, 0), Vector3(0.45, y, 0), Vector3(0, y, 1.4), up)
		b.tri(cream, Vector3(-0.16, y + up.y * 0.012, 0), Vector3(0.16, y + up.y * 0.012, 0), Vector3(0, y + up.y * 0.012, 0.95), up)
	_put(b, visual.get_node("Pole/Pennant"))
	for lamp: Node in [visual.get_node("TailLampL"), visual.get_node("TailLampR")]:
		b.cyl(c["lamp"], 0.19, 0.1, Vector3(0, 0, 0.0), lie, 10)
		b.cyl(c["lamp_core"], 0.11, 0.16, Vector3(0, 0, 0.02), lie, 10)
		b.torus(c["hot"], 0.2, 0.035, Vector3.ZERO, lie, 12)
		_put(b, lamp)


## A crash helmet with stripes running front to back, open over the face (the kart faces -z).
static func _helmet(b, cols: Array, r: float, at: Vector3, stripes: int) -> void:
	for j: int in stripes:
		var u0: float = -PI * 0.5 + PI * j / stripes
		var u1: float = -PI * 0.5 + PI * (j + 1) / stripes
		for i: int in 10:
			var p: Array = []
			for q: Array in [[u0, i], [u1, i], [u1, i + 1], [u0, i + 1]]:
				# from low at the back, over the top, to the brow
				var a: float = lerpf(-0.12, 0.83, q[1] / 10.0) * PI
				p.append(Vector3(sin(q[0]), cos(q[0]) * sin(a), cos(q[0]) * cos(a)) * r)
			var n: Vector3 = (p[0] + p[1] + p[2] + p[3]).normalized()
			if j > 0:
				b.tri(cols[j % cols.size()], at + p[0], at + p[2], at + p[3], n)
			if j < stripes - 1:
				b.tri(cols[j % cols.size()], at + p[0], at + p[1], at + p[2], n)


static func _put(b, node: Node) -> void:
	(node.get_node("Flat") as Node3D).visible = false
	var look := Node3D.new()
	look.name = "Look"
	node.add_child(look)
	b.commit(look)


## Leather panels and stitched seams on a node that the module rolls; the core's rim and shadow stay.
static func dress_ball(Batch: GDScript, visual: Node3D, r: float, c: Dictionary) -> Node3D:
	(visual.get_child(0) as Node3D).visible = false
	var roller := Node3D.new()
	roller.name = "Stitches"
	visual.add_child(roller)
	var b = Batch.new()
	var lat: int = 10
	var lon: int = 16
	for j: int in lat:
		for i: int in lon:
			var col: String = c["leather"] if (i / 4 + j / 5) % 2 == 0 else c["leather_dark"]
			var p: Array = []
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				p.append(_on_ball(r, TAU * q[0] / lon, -PI * 0.5 + PI * q[1] / lat))
			var n: Vector3 = (p[0] + p[1] + p[2] + p[3]).normalized()
			if j > 0:
				b.tri(col, p[0], p[1], p[2], n)
			if j < lat - 1:
				b.tri(col, p[0], p[2], p[3], n)
	# three great circles of seam, crossed by pale stitches
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5)]:
		for k: int in 20:
			var a: float = TAU * k / 20.0
			var here: Basis = turn * Basis(Vector3.UP, a)
			b.box(c["dark"], Vector3(0.07, 0.07, r * 0.33), here * Vector3(r, 0, 0), here)
			b.box(c["stitch"], Vector3(0.09, 0.34, 0.08), here * Vector3(r + 0.02, 0, 0), here)
	b.commit(roller)
	return roller


static func _on_ball(r: float, lon: float, lat: float) -> Vector3:
	return Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * r
