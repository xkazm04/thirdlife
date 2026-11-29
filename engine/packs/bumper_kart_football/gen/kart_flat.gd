extends RefCounted
## Flat-shape bumper kart (facing -z). Every posable node holds its meshes in a child "Flat".

static func generate(_ctx) -> void:
	pass


static func mesh(parent: Node3D, m: Mesh, col: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = TLStyle.flat_material(col)
	mi.position = at
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, col: Color, at: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, col, at)


static func disc(parent: Node3D, r: float, h: float, col: Color, at: Vector3) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	return mesh(parent, m, col, at)


static func part(parent: Node3D, id: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = at
	parent.add_child(n)
	var f := Node3D.new()
	f.name = "Flat"
	n.add_child(f)
	return n


static func torus(parent: Node3D, inner: float, outer: float, col: Color, at: Vector3) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	return mesh(parent, m, col, at)


static func self_ring(visual: Node3D) -> void:
	torus(visual, 1.15, 1.4, Color("#d8e88a"), Vector3(0, 0.08, 0)).name = "SelfRing"


static func ball_visual(r: float) -> Node3D:
	var vis := Node3D.new()
	vis.name = "BallVisual"
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	mesh(vis, m, Color("#e9d9b0"), Vector3.ZERO)
	torus(vis, r - 0.04, r + 0.12, Color("#ff4a1c"), Vector3.ZERO)
	disc(vis, r * 0.9, 0.02, Color("#3a2a22"), Vector3(0, 0.03 - r, 0))
	vis.position = Vector3(0, r, 0)
	return vis


static func build(team) -> Node3D:
	var red: bool = str(team) == "red"
	var main := Color("#c8342c") if red else Color("#8fd9b6")
	var cream := Color("#f2e6c8")
	var dark := Color("#1c1a1e")
	var v := Node3D.new()
	v.name = "Visual"
	var ring := part(v, "Ring", Vector3.ZERO)
	disc(ring.get_child(0), 1.02, 0.3, dark, Vector3(0, 0.28, 0))
	var tub := part(v, "Tub", Vector3(0, 0.65, 0))
	box(tub.get_child(0), Vector3(1.5, 0.55, 1.9), main, Vector3.ZERO)
	box(tub.get_child(0), Vector3(1.52, 0.16, 1.92), cream, Vector3(0, 0.12, 0))
	# a round cream nose and a dark tail board, so a spin reads from far off
	disc(tub.get_child(0), 0.66, 0.4, cream, Vector3(0, 0.18, -0.62))
	box(tub.get_child(0), Vector3(1.6, 0.7, 0.3), dark, Vector3(0, 0.12, 0.88))
	var spring := part(v, "Spring", Vector3(0, 0.55, -1.0))
	box(spring.get_child(0), Vector3(0.3, 0.2, 0.35), Color("#b8bcc4"), Vector3.ZERO)
	box(spring.get_child(0), Vector3(1.0, 0.28, 0.16), dark, Vector3(0, 0, -0.22))
	var driver := part(v, "Driver", Vector3(0, 0.95, 0.2))
	box(driver.get_child(0), Vector3(0.7, 0.65, 0.45), cream if red else dark, Vector3(0, 0.25, 0))
	var head := part(driver, "Head", Vector3(0, 0.92, 0))
	var helmet := SphereMesh.new()
	helmet.radius = 0.42
	helmet.height = 0.84
	mesh(head.get_child(0), helmet, main, Vector3.ZERO)
	box(head.get_child(0), Vector3(0.18, 0.88, 0.62), cream, Vector3.ZERO)
	box(head.get_child(0), Vector3(0.56, 0.16, 0.14), dark, Vector3(0, 0, -0.38))
	for side: int in [-1, 1]:
		var arm := part(driver, "ArmL" if side < 0 else "ArmR", Vector3(0.52 * side, 0.45, 0))
		box(arm.get_child(0), Vector3(0.24, 0.24, 0.75), main, Vector3(0, 0, -0.35))
		box(arm.get_child(0), Vector3(0.3, 0.3, 0.26), cream, Vector3(0, 0, -0.8))
	var pole := part(v, "Pole", Vector3(0.55, 0.9, 0.7))
	# a thick pole, a wide flag across the view and a brass knob: the tell reads from the high camera
	box(pole.get_child(0), Vector3(0.16, 3.0, 0.16), dark, Vector3(0, 1.5, 0))
	disc(pole.get_child(0), 0.2, 0.24, Color("#ffd24a"), Vector3(0, 3.1, 0))
	var pennant := part(pole, "Pennant", Vector3(0, 2.7, 0))
	box(pennant.get_child(0), Vector3(1.5, 0.9, 0.1), main, Vector3(0.82, -0.1, 0))
	box(pennant.get_child(0), Vector3(1.5, 0.24, 0.14), cream, Vector3(0.82, -0.1, 0))
	for side: int in [-1, 1]:
		var lamp := part(v, "TailLampL" if side < 0 else "TailLampR", Vector3(0.5 * side, 1.2, 1.08))
		var glow := SphereMesh.new()
		glow.radius = 0.26
		glow.height = 0.52
		mesh(lamp.get_child(0), glow, Color("#fff06a"), Vector3.ZERO)
		lamp.visible = false
	return v
