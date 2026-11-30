extends Node
## Greybox venue (hills, flat obstacle boxes) and the two biplanes with their poses. Nose faces -Z.


static func generate(ctx) -> void:
	var w: Dictionary = ctx.read_json("world.json")
	var world := Node3D.new()
	world.name = "World"
	ctx.root.add_child(world)
	for h: Dictionary in w["hills"]:
		var m := SphereMesh.new()
		m.radius = float(h["r"])
		m.height = float(h["h"]) * 2.0
		m.is_hemisphere = false
		_mesh(world, "Hill", m, Vector3(h["c"][0], 0, h["c"][1]), Color(0.45, 0.62, 0.28))
	var tint: Dictionary = {"orchard": Color(0.35, 0.55, 0.2), "vine": Color(0.55, 0.4, 0.55), "house": Color(0.85, 0.75, 0.6), "bridge": Color(0.6, 0.6, 0.58)}
	for o: Dictionary in w["obstacles"]:
		if o["kind"] == "bridge":
			continue
		var s := Vector3(float(o["half"][0]) * 2.0, float(o["top"]), float(o["half"][1]) * 2.0)
		_box(world, "Flat_" + str(o["id"]), s, Vector3(o["center"][0], s.y * 0.5, o["center"][1]), tint[o["kind"]])
	_box(world, "River", Vector3(300, 0.1, float(w["river"]["width"])), Vector3(0, 0.08, float(w["river"]["z"])), Color(0.3, 0.6, 0.8))


static func _mesh(parent: Node3D, n: String, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.position = at
	mi.material_override = TLStyle.flat_material(color)
	parent.add_child(mi, true)
	return mi


static func _box(parent: Node3D, n: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, n, b, at, color)


static func _group(parent: Node3D, n: String, at: Vector3) -> Node3D:
	var g := Node3D.new()
	g.name = n
	g.position = at
	parent.add_child(g)
	return g


## A 6 m long, 2.6 m tall biplane. Root -> Body (everything that vibrates and rolls) -> named parts.
static func build(side: String) -> Node3D:
	var me: bool = side == "me"
	var main: Color = Color(0.95, 0.48, 0.08) if me else Color(0.12, 0.3, 0.85)
	var tip: Color = Color(0.97, 0.92, 0.75) if me else Color(0.2, 0.45, 0.95)
	var tail_c: Color = main if me else Color(1.0, 0.85, 0.1)
	var root := Node3D.new()
	root.name = "Plane_" + side
	var body: Node3D = _group(root, "Body", Vector3.ZERO)
	_box(body, "Fuselage", Vector3(0.9, 1.0, 4.6), Vector3(0, 0, 0.1), main)
	var nose := CylinderMesh.new()
	nose.bottom_radius = 0.65 if me else 0.5
	nose.top_radius = 0.55 if me else 0.02
	nose.height = 0.8 if me else 1.3
	var n: MeshInstance3D = _mesh(body, "Nose", nose, Vector3(0, 0, -2.5), main.darkened(0.25))
	n.rotation.x = -PI * 0.5
	var prop: Node3D = _group(body, "Prop", Vector3(0, 0, -3.05))
	_box(prop, "Blade", Vector3(2.2, 0.16, 0.06), Vector3.ZERO, Color(0.3, 0.2, 0.12))
	var sweep: float = 0.0 if me else 0.28
	for sgn: int in [-1, 1]:
		var wing: Node3D = _group(body, "WingL" if sgn < 0 else "WingR", Vector3.ZERO)
		for y: float in [-0.55, 1.15]:
			var half: MeshInstance3D = _box(wing, "Span", Vector3(3.4, 0.12, 1.25), Vector3(sgn * 2.0, y, -0.7 + (0.0 if me else 0.5)), main)
			half.rotation.y = -sgn * sweep
			_box(wing, "Tip", Vector3(0.6, 0.14, 1.2), Vector3(sgn * 3.8, y, -0.7 + (0.0 if me else 1.0)), tip)
		_box(wing, "Strut", Vector3(0.1, 1.7, 0.1), Vector3(sgn * 2.4, 0.3, -0.6), Color(0.3, 0.2, 0.12))
	_box(body, "GunL", Vector3(0.14, 0.14, 1.4), Vector3(-0.28, 0.62, -1.7), Color(0.12, 0.12, 0.12))
	_box(body, "GunR", Vector3(0.14, 0.14, 1.4), Vector3(0.28, 0.62, -1.7), Color(0.12, 0.12, 0.12))
	var panel: Node3D = _group(body, "PanelL", Vector3(-2.2, 1.24, -0.6))
	_box(panel, "Skin", Vector3(1.4, 0.06, 0.9), Vector3.ZERO, main.lightened(0.2))
	var tail: Node3D = _group(body, "Tail", Vector3(0, 0.1, 2.5))
	_box(tail, "Flat", Vector3(2.8, 0.1, 0.9), Vector3(0, 0, 0.15), main)
	_box(tail, "Fin", Vector3(0.12, 1.0 if me else 1.7, 0.8), Vector3(0, 0.55 if me else 0.9, 0.15), tail_c)
	var head: Node3D = _group(body, "Head", Vector3(0, 0.75, 0.45))
	var skull := SphereMesh.new()
	skull.radius = 0.3
	skull.height = 0.6
	_mesh(head, "Helm", skull, Vector3.ZERO, Color(0.35, 0.2, 0.1))
	_box(head, "Goggles", Vector3(0.42, 0.1, 0.1), Vector3(0, 0.05, -0.28), Color(0.1, 0.1, 0.12))
	var scarf: Node3D = _group(body, "Scarf", Vector3(0, 0.62, 0.7))
	var long_s: float = 1.2 if me else 3.0
	_box(scarf, "Cloth", Vector3(0.3, 0.08, long_s), Vector3(0, 0, long_s * 0.5), Color(0.98, 0.98, 0.95) if me else Color(1.0, 0.85, 0.1))
	var flash: MeshInstance3D = _box(body, "Flash", Vector3(0.9, 0.35, 0.35), Vector3(0, 0.62, -2.6), Color(1.0, 0.9, 0.4))
	flash.visible = false
	return root
