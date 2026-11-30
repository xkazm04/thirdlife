extends Node
## Extra airframe detail attached under the core's named parts. Drawing only.


static func generate(_ctx) -> void:
	pass


static func _add(parent: Node3D, n: String, mesh: Mesh, at: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.position = at
	mi.rotation = rot
	mi.material_override = TLStyle.flat_material(color)
	parent.add_child(mi, true)
	return mi


static func _box(parent: Node3D, n: String, size: Vector3, at: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	_add(parent, n, b, at, color, rot)


static func _cyl(parent: Node3D, n: String, bottom: float, top: float, h: float, at: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	_add(parent, n, c, at, color, rot)


## Wheels, struts and the details that tell the two silhouettes apart.
static func dress(root: Node3D, side: String) -> void:
	var body: Node3D = root.get_node("Body")
	var mine: bool = side == "me"
	var main: Color = Color(0.95, 0.48, 0.08) if mine else Color(0.12, 0.3, 0.85)
	var cream := Color(0.97, 0.92, 0.75)
	var yellow := Color(1.0, 0.85, 0.1)
	var dark := Color(0.16, 0.11, 0.08)
	var along_z := Vector3(PI * 0.5, 0, 0)
	for sgn: int in [-1, 1]:
		_cyl(body, "DressWheel", 0.38, 0.38, 0.2, Vector3(sgn * 0.8, -1.15, -1.3), dark, Vector3(0, 0, PI * 0.5))
		_box(body, "DressLeg", Vector3(0.1, 0.95, 0.1), Vector3(sgn * 0.55, -0.75, -1.3), dark, Vector3(0, 0, sgn * 0.6))
		_box(body, "DressCabane", Vector3(0.08, 0.75, 0.08), Vector3(sgn * 0.38, 0.82, -0.9), dark)
		var wing: Node3D = body.get_node("WingL") if sgn < 0 else body.get_node("WingR")
		var z: float = -0.7 if mine else 0.75
		# roundels on the top wing, so a bank reads at distance
		_cyl(wing, "DressRoundel", 0.46, 0.46, 0.03, Vector3(sgn * 2.7, 1.23, z), cream if mine else yellow)
		_cyl(wing, "DressDot", 0.2, 0.2, 0.03, Vector3(sgn * 2.7, 1.25, z), main.darkened(0.35))
		_box(wing, "DressWire", Vector3(0.035, 2.1, 0.035), Vector3(sgn * 1.65, 0.3, z), dark, Vector3(0, 0, sgn * 0.75))
	if mine:
		# the round cowl: a fat cream ring, a dark engine face and a hub
		_cyl(body, "DressCowl", 0.74, 0.68, 0.45, Vector3(0, 0, -2.55), cream, along_z)
		_cyl(body, "DressEngine", 0.52, 0.52, 0.1, Vector3(0, 0, -2.92), dark, along_z)
		_cyl(body, "DressHub", 0.02, 0.2, 0.3, Vector3(0, 0, -3.12), cream, Vector3(-PI * 0.5, 0, 0))
		_box(body, "DressStripe", Vector3(0.94, 1.04, 0.3), Vector3(0, 0, 1.3), cream)
		_cyl(body.get_node("Tail") as Node3D, "DressRudder", 0.42, 0.42, 0.14, Vector3(0, 0.95, 0.15), cream, Vector3(0, 0, PI * 0.5))
	else:
		_cyl(body, "DressSpinner", 0.34, 0.0, 1.0, Vector3(0, 0, -3.55), yellow, Vector3(-PI * 0.5, 0, 0))
		_box(body, "DressStripe", Vector3(0.94, 1.04, 0.3), Vector3(0, 0, 1.3), yellow)
		_box(body.get_node("Tail") as Node3D, "DressFinTop", Vector3(0.16, 0.8, 0.5), Vector3(0, 1.9, 0.35), yellow, Vector3(0.35, 0, 0))
	var head: Node3D = body.get_node("Head")
	_box(head, "DressStrap", Vector3(0.64, 0.07, 0.64), Vector3(0, 0.03, 0), dark)
	for sgn2: int in [-1, 1]:
		_cyl(head, "DressLens", 0.1, 0.1, 0.06, Vector3(sgn2 * 0.12, 0.06, -0.33), Color(0.9, 0.95, 0.8), along_z)
		_box(head, "DressFlap", Vector3(0.08, 0.34, 0.24), Vector3(sgn2 * 0.3, -0.12, 0.02), Color(0.35, 0.2, 0.1))
	var scarf: Node3D = body.get_node("Scarf")
	var length: float = 1.2 if mine else 3.0
	var cloth: Color = Color(0.98, 0.98, 0.95) if mine else yellow
	_box(scarf, "DressWrap", Vector3(0.5, 0.18, 0.4), Vector3(0, 0.02, -0.15), cloth)
	_box(scarf, "DressEnd", Vector3(0.24, 0.06, length * 0.7), Vector3(0.2, 0.16, length * 1.2), cloth, Vector3(-0.18, 0.2, 0))
	root.set_meta(&"bd_dressed", true)
