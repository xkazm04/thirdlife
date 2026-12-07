extends RefCounted
## Collects flat triangles by colour, then commits one mesh per colour (few nodes, merged scenery).

var bins: Dictionary = {}


static func generate(_ctx) -> void:
	pass


## A triangle facing n (the winding is fixed up here: Godot's front face is clockwise).
func tri(col: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if not bins.has(col):
		bins[col] = [PackedVector3Array(), PackedVector3Array()]
	var flip: bool = (b - a).cross(c - a).dot(n) > 0.0
	var v: PackedVector3Array = bins[col][0]
	var m: PackedVector3Array = bins[col][1]
	v.append(a)
	v.append(c if flip else b)
	v.append(b if flip else c)
	for i: int in 3:
		m.append(n.normalized())
	bins[col][0] = v
	bins[col][1] = m


func quad(col: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	tri(col, a, b, c, n)
	tri(col, a, c, d, n)


func box(col: String, size: Vector3, at: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var h: Vector3 = size * 0.5
	for axis: int in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var o: Vector3 = n * h[axis]
			quad(col, at + basis * (o - u - w), at + basis * (o + u - w), at + basis * (o + u + w), at + basis * (o - u + w), basis * n)


## A solid of revolution about +y: profile is [radius, y] pairs, bottom to top; sector colours repeat from cols.
func lathe(cols: Array, profile: Array, seg: int, at: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	for i: int in seg:
		var col: String = cols[i % cols.size()]
		var a0: float = TAU * i / seg
		var a1: float = TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		for j: int in profile.size() - 1:
			var r0: float = profile[j][0]
			var y0: float = profile[j][1]
			var r1: float = profile[j + 1][0]
			var y1: float = profile[j + 1][1]
			var slope := Vector2(y1 - y0, r0 - r1).normalized()
			var n: Vector3 = (d0 + d1).normalized() * slope.x + Vector3.UP * slope.y
			var p: Array = [at + basis * (d0 * r0 + Vector3(0, y0, 0)), at + basis * (d1 * r0 + Vector3(0, y0, 0)),
				at + basis * (d1 * r1 + Vector3(0, y1, 0)), at + basis * (d0 * r1 + Vector3(0, y1, 0))]
			if r0 > 0.001:
				tri(col, p[0], p[1], p[2], basis * n)
			if r1 > 0.001:
				tri(col, p[0], p[2], p[3], basis * n)


func cyl(col: String, r: float, h: float, at: Vector3, basis: Basis = Basis.IDENTITY, seg: int = 10) -> void:
	lathe([col], [[0.0, -h * 0.5], [r, -h * 0.5], [r, h * 0.5], [0.0, h * 0.5]], seg, at, basis)


func ball(cols: Array, r: float, at: Vector3, seg: int = 10, from: float = -0.5, scale: Vector3 = Vector3.ONE) -> void:
	var p: Array = []
	for j: int in 7:
		var a: float = lerpf(from * PI, PI * 0.5, j / 6.0)
		p.append([maxf(cos(a), 0.0) * r, sin(a) * r])
	lathe(cols, p, seg, at, Basis.from_scale(scale))


func torus(col: String, major: float, minor: float, at: Vector3, basis: Basis = Basis.IDENTITY, seg: int = 18) -> void:
	var p: Array = []
	for j: int in 9:
		var a: float = -PI * 0.5 + TAU * j / 8.0
		p.append([major + cos(a) * minor, sin(a) * minor])
	lathe([col], p, seg, at, basis)


## Adds the collected meshes under parent; returns colour -> MeshInstance3D. WP-02-06: bins named by palette keys go
## into one TLMesh (the style's own material, drawn surfaces and glow by key), one MeshInstance3D for all of them; a bin
## named by a "#rrggbb" colour keeps its flat material (TLStyle.flat_material).
func commit(parent: Node3D) -> Dictionary:
	var out: Dictionary = {}
	var mk: TLMesh = null
	var keyed: Array = []
	for col: String in bins:
		if not col.begins_with("#") and TLStyle.has_key(col):
			if mk == null:
				mk = TLMesh.new()
			var v: PackedVector3Array = bins[col][0]
			for i: int in range(0, v.size(), 3):
				mk.tri(v[i], v[i + 2], v[i + 1], col)     # stored clockwise (Godot's front face); TLMesh.tri takes counter-clockwise
			keyed.append(col)
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = bins[col][0]
		arrays[Mesh.ARRAY_NORMAL] = bins[col][1]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = TLStyle.flat_material(Color(col))
		parent.add_child(mi)
		out[col] = mi
	if mk != null:
		var one: MeshInstance3D = mk.instance("Keyed")
		parent.add_child(one)
		for col: String in keyed:
			out[col] = one
	bins = {}
	return out
