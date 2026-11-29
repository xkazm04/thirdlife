extends RefCounted
## The boost pads: a small one a flat disc, a big one a brass lamp post.

static func generate(_ctx) -> void:
	pass


## A small pad is a flat disc; a big one a brass lamp post under 1 m. Children "Top" (sinks when empty) and "Base".
static func build_pad(big: bool, look: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "BigPad" if big else "SmallPad"
	var r: float = float(look.get("big_r" if big else "small_r", 0.85))
	var h: float = float(look.get("post_h", 0.9))
	var rim := Color(str(look.get("rim", "#5a3520")))
	_disc(root, "Base", r * 1.25, r * 1.25, 0.05, rim, Vector3(0, 0.03, 0))
	var top := Node3D.new()
	top.name = "Top"
	root.add_child(top)
	if big:
		var brass := Color(str(look.get("brass", "#d9a33a")))
		_disc(top, "Post", r * 0.22, r * 0.34, h * 0.65, brass, Vector3(0, h * 0.33, 0))
		_disc(top, "Lamp", r * 0.55, r * 0.35, h * 0.3, Color(str(look.get("glow", "#fff0a0"))), Vector3(0, h * 0.78, 0))
		_disc(top, "Cap", 0.05, r * 0.62, h * 0.1, brass, Vector3(0, h * 0.96, 0))
	else:
		_disc(top, "Disc", r, r, 0.12, Color(str(look.get("disc", "#ffb52e"))), Vector3(0, 0.1, 0))
		_disc(top, "Pip", r * 0.35, r * 0.45, 0.1, Color(str(look.get("glow", "#fff0a0"))), Vector3(0, 0.2, 0))
	return root


static func _disc(parent: Node3D, id: String, top_r: float, bottom_r: float, h: float, col: Color, at: Vector3) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = h
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = m
	mi.material_override = TLStyle.flat_material(col)
	mi.position = at
	parent.add_child(mi)
