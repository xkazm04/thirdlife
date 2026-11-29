extends RefCounted
## The green iron pavilion round the deck (striped awnings, hanging lamps) and the lit pier out at sea.
## Everything stands well beyond the boards, so the camera never meets it and it hides no play.

static func generate(_ctx) -> void:
	pass


## Returns the two lamp meshes whose colour the module changes: "hang" and "pierlight".
static func build(Batch: GDScript, root: Node3D, look: Dictionary) -> Dictionary:
	var c: Dictionary = look["colors"]
	var p: Dictionary = look["pavilion"]
	var iron: String = c["iron"]
	var dark: String = c["iron_dark"]
	var b = Batch.new()
	var lamps = Batch.new()
	var x: float = p["col_x"]
	var out: float = p["roof_out"]
	var eave: float = p["eave_y"]
	var ridge: float = p["ridge_y"]
	var far: float = p["far_z"]
	var near: float = p["near_z"]
	var cord: float = p["lamp_drop"]
	var lamp_r: float = p["lamp_r"]
	# the two long sides: columns, beam, arched braces, a pitched striped awning and its valance
	for s: float in [-1.0, 1.0]:
		var bays: int = p["side_bays"]
		var bay: float = (near - far) / bays
		for i: int in bays + 1:
			_column(b, iron, c["brass"], Vector3(s * x, 0, far + bay * i), eave)
		b.box(iron, Vector3(0.45, 0.5, near - far), Vector3(s * x, eave, (near + far) * 0.5))
		for i: int in bays:
			var z: float = far + bay * i
			_arch(b, dark, Vector3(s * x, eave - 2.6, z), Vector3(s * x, eave - 2.6, z + bay), 2.2)
		var n: int = ceili((near - far) / float(p["stripe_w"]))
		var w: float = (near - far) / n
		var mid: float = (x + out) * 0.5
		for i: int in n:
			var z0: float = far + w * i
			var col: String = c["red"] if i % 2 == 0 else c["cream"]
			for edge: float in [x, out]:
				var up := Vector3(-s * signf(mid - edge), 1.5, 0).normalized()
				b.quad(col, Vector3(s * edge, eave + 0.25, z0), Vector3(s * edge, eave + 0.25, z0 + w),
					Vector3(s * mid, ridge, z0 + w), Vector3(s * mid, ridge, z0), up)
			b.tri(col, Vector3(s * (x - 0.27), eave + 0.3, z0), Vector3(s * (x - 0.27), eave + 0.3, z0 + w),
				Vector3(s * (x - 0.27), eave - float(p["valance_h"]), z0 + w * 0.5), Vector3(-s, 0, 0))
		b.box(c["brass"], Vector3(0.2, 0.2, near - far), Vector3(s * mid, ridge + 0.05, (near + far) * 0.5))
		for i: int in bays * 2:
			_lamp(b, lamps, c, Vector3(s * x, eave - 0.2,far + bay * 0.5 * (i + 0.5)), cord, lamp_r)
	# the far gable beyond the goal: the roof's edge across the top of the view, the sunset under it
	var top: float = p["far_eave_y"]
	var cols: Array = p["far_columns"]
	for at: float in cols:
		_column(b, iron, c["brass"], Vector3(at, 0, far), top)
	for i: int in cols.size() - 1:
		_arch(b, iron, Vector3(cols[i], top - 3.0, far), Vector3(cols[i + 1], top - 3.0, far), 2.7)
	b.box(iron, Vector3(x * 2.0, 0.55, 0.5), Vector3(0, top, far))
	var m: int = ceili(x * 2.0 / float(p["stripe_w"]))
	var step: float = x * 2.0 / m
	for i: int in m:
		var x0: float = -x + step * i
		var col: String = c["red"] if i % 2 == 0 else c["cream"]
		b.quad(col, Vector3(x0, top + 0.25, far + 0.4), Vector3(x0 + step, top + 0.25, far + 0.4),
			Vector3(x0 + step, top + float(p["far_roof_h"]), far - 1.5), Vector3(x0, top + float(p["far_roof_h"]), far - 1.5), Vector3(0, 0.6, 1).normalized())
		b.tri(col, Vector3(x0, top + 0.3, far + 0.42), Vector3(x0 + step, top + 0.3, far + 0.42),
			Vector3(x0 + step * 0.5, top - float(p["valance_h"]), far + 0.42), Vector3.BACK)
	var count: int = p["far_lamps"]
	for i: int in count:
		_lamp(b, lamps, c, Vector3(lerpf(-x, x, (i + 0.5) / count), top - 0.3, far + 0.7), cord, lamp_r)
	var made: Dictionary = {}
	made["hang"] = lamps.commit(root)[c["warm"]]
	_far_pier(b, lamps, look)
	b.commit(root)
	made["pierlight"] = lamps.commit(root)[c["warm"]]
	return made


static func _column(b, iron: String, brass: String, at: Vector3, h: float) -> void:
	b.cyl(iron, 0.22, h, at + Vector3(0, h * 0.5, 0), Basis.IDENTITY, 8)
	for y: float in [0.3, h - 0.5]:
		b.cyl(brass, 0.34, 0.25, at + Vector3(0, y, 0), Basis.IDENTITY, 8)


## An iron brace curving up from one column to the next.
static func _arch(b, col: String, from: Vector3, to: Vector3, rise: float) -> void:
	var last: Vector3 = from
	for i: int in range(1, 11):
		var u: float = i / 10.0
		var here: Vector3 = from.lerp(to, u) + Vector3(0, sqrt(sin(PI * u) if i < 10 else 0.0) * rise, 0)
		b.box(col, Vector3(0.16, 0.2, last.distance_to(here) + 0.05), (last + here) * 0.5, Basis.looking_at((here - last).normalized()))
		last = here


static func _lamp(b, lamps, c: Dictionary, at: Vector3, drop: float, r: float) -> void:
	b.box(c["dark"], Vector3(0.07, drop, 0.07), at + Vector3(0, -drop * 0.5, 0))
	b.lathe([c["iron_dark"]], [[r * 1.35, 0.0], [r * 0.3, r * 0.9], [0.0, r * 0.95]], 8, at + Vector3(0, -drop, 0))
	lamps.ball([c["warm"]], r, at + Vector3(0, -drop - r * 0.35, 0), 8)


## Silhouette piers with lamp strings and a big wheel on the horizon, with their light on the water.
static func _far_pier(b, lamps, look: Dictionary) -> void:
	var c: Dictionary = look["colors"]
	var p: Dictionary = look["far_pier"]
	var sea: float = look["pier"]["sea_y"]
	var z: float = p["z"]
	var y: float = p["deck_y"]
	var dim: String = c["silhouette"]
	for span: Array in p["spans"]:
		var from: float = span[0]
		var to: float = span[1]
		b.box(dim, Vector3(to - from, 0.5, 2.0), Vector3((from + to) * 0.5, y, z))
		var n: int = int((to - from) / float(p["post_step"]))
		for i: int in n + 1:
			var at: float = from + (to - from) * i / maxi(n, 1)
			b.box(dim, Vector3(0.35, y - sea, 0.35), Vector3(at, (y + sea) * 0.5, z))
			b.box(dim, Vector3(0.15, 2.0, 0.15), Vector3(at, y + 1.0, z))
			lamps.ball([c["warm"]], float(p["bulb_r"]), Vector3(at, y + 2.2, z + 0.1), 6)
			for k: int in 4:
				lamps.box(c["warm"], Vector3(0.9 - k * 0.18, 0.04, 0.22), Vector3(at, sea + 0.09, z + 2.0 + k * 2.2))
	var r: float = p["wheel_r"]
	var hub := Vector3(float(p["wheel_x"]), y + r + 0.5, z - 1.0)
	for i: int in 16:
		var a: float = TAU * i / 16.0
		var spoke := Basis(Vector3.BACK, a)
		b.box(dim, Vector3(r, 0.12, 0.12), hub + spoke * Vector3(r * 0.5, 0, 0), spoke)
		b.box(dim, Vector3(0.14, TAU * r / 16.0, 0.14), hub + Basis(Vector3.BACK, a + PI / 16.0) * Vector3(r * 0.98, 0, 0), Basis(Vector3.BACK, a + PI / 16.0))
		lamps.ball([c["warm"]], float(p["bulb_r"]), hub + spoke * Vector3(r, 0, 0.2), 6)
	for e: float in [-1.0, 1.0]:
		var foot := Vector3(hub.x + e * r * 0.55, y, hub.z)
		b.box(dim, Vector3(0.3, 0.3, foot.distance_to(hub)), (foot + hub) * 0.5, Basis.looking_at((hub - foot).normalized()))
