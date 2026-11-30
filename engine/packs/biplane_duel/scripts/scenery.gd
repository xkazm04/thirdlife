extends RefCounted
## The harvest valley's dressing and the planes' detail (kept from the Create game's art module, v0.1.11). Drawing only:
## nothing here reads input or changes play.

const FIELDS: Array = [Color(0.78, 0.66, 0.24), Color(0.45, 0.6, 0.22), Color(0.66, 0.42, 0.2), Color(0.62, 0.68, 0.26)]
const GOLD := Color(1.0, 0.66, 0.22)

var ctx
var world_data: Dictionary
var art: Dictionary
var built: bool = false
var dressed: int = 0
var parts: int = 0
var tinted: Array = []
var leaves: Array = []
var glints: Array = []
var gold: bool = false
var ribbons: Array = []
var ribbon_left: int = 0
var smoker = null
var smoke: Node3D
var smoke_left: int = 0
var splashed: bool = false
var loop_cool: int = 0
var counts: Dictionary = {"whoosh": 0, "rip": 0, "splash": 0, "loop_spray": 0, "horn": 0}


func setup(c, wd: Dictionary, nodes: Array) -> void:
	ctx = c
	world_data = wd
	var layout: Dictionary = ctx.read_json("dressing.json")
	art = layout["_art"]
	var res: Dictionary = TLKit.build_layout(layout, ctx.root)
	built = res["ok"]
	if not built:
		push_error("dressing.json does not build: %s" % "; ".join(res["errors"]))
	else:
		parts = (res["nodes"] as Dictionary).size()
	_replace_greybox()
	_pears()
	_vines()
	_forest()
	_ring()
	_water()
	var kit: GDScript = ctx.load_script("gen/harvest.gd")
	for pair: Array in nodes:
		kit.dress(pair[0], pair[1])
		if (pair[0] as Node3D).has_meta(&"bd_dressed"):
			dressed += 1


## A kit part (or one of the core's nodes) in a flat colour, remembered for the evening tint.
func _paint(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		mi.material_override = TLStyle.flat_material(color)
		tinted.append([mi, color])
	for child: Node in node.get_children():
		_paint(child, color)


func _part(kind: String, params: Dictionary, at: Vector3) -> Node3D:
	var part: Node3D = TLKit.build(kind, params)
	part.position = at
	ctx.root.add_child(part)
	parts += 1
	return part


func _replace_greybox() -> void:
	var world: Node = ctx.root.get_node("World")
	var hill: int = 0
	for child: Node in world.get_children():
		if str(child.name).begins_with("Flat_"):
			(child as Node3D).visible = false
		elif str(child.name).begins_with("Hill"):
			_paint(child, FIELDS[hill % FIELDS.size()])
			hill += 1
	# the core's barrier blocks and loose trees stand where nothing collides: the stones and orchards replace them
	for wall: Node in ctx.root.find_children("ring_*", "", true, false):
		(wall as Node3D).visible = false
	for child: Node in ctx.root.get_children():
		if child.has_meta(&"tl_kind") and str(child.get_meta(&"tl_kind")) == "tree":
			(child as Node3D).visible = false
	for floor_part: Node in ctx.root.find_children("floor", "", true, false):
		_paint(floor_part, Color(0.5, 0.64, 0.25))


func _pears() -> void:
	var layout: Dictionary = ctx.read_json("dressing.json")
	var n: int = int(art["pears_per_tree"])
	var k: int = 0
	for prop: Dictionary in layout["props"]:
		if prop["kind"] != "tree":
			continue
		var base := Vector3(prop["p"][0], prop["p"][1], prop["p"][2])
		var h: float = float(prop["params"]["height"])
		for i: int in n:
			var a: float = TAU * float(i) / float(n) + k * 0.7
			var pear: Node3D = _part("ball", {"radius": 0.3}, base + Vector3(cos(a) * 1.5, h * (0.55 + 0.1 * (i % 3)), sin(a) * 1.5))
			pear.scale = Vector3(1.0, 1.35, 1.0)
			_paint(pear, Color(0.86, 0.88, 0.2))
		k += 1


func _vines() -> void:
	var n: int = int(art["bushes_per_row"])
	var k: int = 0
	for o: Dictionary in world_data["obstacles"]:
		if o["kind"] != "vine":
			continue
		var hx: float = float(o["half"][0])
		for row: int in 3:
			for i: int in n:
				var x: float = float(o["center"][0]) - hx + (i + 0.5) * hx * 2.0 / n
				var z: float = float(o["center"][1]) + (row - 1) * 4.0
				var bush: Node3D = _part("bush", {"size": 0.9, "seed": k}, Vector3(x, 0, z))
				_paint(bush, Color(0.36, 0.52, 0.16) if row % 2 == 0 else Color(0.74, 0.5, 0.16))
				k += 1


func _forest() -> void:
	var f: Dictionary = art["forest"]
	var n: int = int(f["trees"])
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		var r: float = lerpf(float(f["r_min"]), float(f["r_max"]), float((i * 37) % 11) / 10.0)
		_part("tree", {"species": "pine", "height": 7.0 + (i * 13) % 6, "seed": i % 8}, Vector3(cos(a) * r, -1.5, sin(a) * r))


func _bounds(node: Node, at: Transform3D, box: Array) -> void:
	if node is MeshInstance3D:
		var b: AABB = at * (node as MeshInstance3D).get_aabb()
		box[0] = b if box[0] == null else (box[0] as AABB).merge(b)
	for child: Node in node.get_children():
		if child is Node3D:
			_bounds(child, at * (child as Node3D).transform, box)


## The dry-stone ring: kit stones stretched into chords, low enough to see over.
func _ring() -> void:
	var r: Dictionary = art["ring"]
	var n: int = int(r["segments"])
	var radius: float = float(r["radius"])
	var chord: float = TAU * radius / n
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		var part: Node3D = _part("stones", {"count": 8}, Vector3.ZERO)
		var box: Array = [null]
		_bounds(part, Transform3D.IDENTITY, box)
		var size: AABB = box[0] if box[0] != null else AABB(Vector3.ZERO, Vector3(8, 1, 1))
		var s := Vector3(chord * 1.03 / maxf(0.1, size.size.x), float(r["height"]) / maxf(0.1, size.end.y), float(r["depth"]) / maxf(0.1, size.size.z))
		var b := Basis(Vector3.UP, -(a + PI * 0.5)) * Basis.from_scale(s)
		var mid := Vector3(size.get_center().x, 0, size.get_center().z)
		part.transform = Transform3D(b, Vector3(cos(a), 0, sin(a)) * radius - b * mid)
	var lv: Dictionary = art["leaves"]
	var m: int = int(lv["count"])
	for i: int in m:
		var leaf: Node3D = _part("ball", {"radius": 0.45}, Vector3.ZERO)
		_paint(leaf, Color(0.95, 0.62, 0.12) if i % 2 == 0 else Color(0.8, 0.3, 0.1))
		leaves.append(leaf)
	_swirl(0)


func _swirl(f: int) -> void:
	var lv: Dictionary = art["leaves"]
	var m: int = leaves.size()
	for i: int in m:
		var a: float = TAU * float(i) / float(m) + f * float(lv["turn"])
		var wave: float = 0.5 + 0.5 * sin(f * 0.04 + i * 1.7)
		var leaf: Node3D = leaves[i]
		leaf.position = Vector3(cos(a), 0, sin(a)) * (float(lv["radius"]) + 2.0 * cos(f * 0.05 + i)) + Vector3.UP * lerpf(float(lv["low"]), float(lv["high"]), wave)
		leaf.basis = Basis.from_euler(Vector3(f * 0.07 + i, f * 0.05, i)) * Basis.from_scale(Vector3(1.4, 0.18, 0.8))


## Still water in green and gold (never blue) with glints that wink.
func _water() -> void:
	var river: Node = ctx.root.get_node("World/River")
	_paint(river, Color(0.36, 0.52, 0.36))
	var z: float = float(world_data["river"]["z"])
	var half: float = float(world_data["river"]["width"]) * 0.4
	for i: int in int(art["glints"]):
		var g: Node3D = _part("ball", {"radius": 0.3}, Vector3(-140.0 + (i * 47) % 280, 0.16, z + ((i * 29) % 11 / 5.0 - 1.0) * half))
		g.scale = Vector3(5.0, 0.12, 0.7)
		_paint(g, Color(1.0, 0.92, 0.6))
		glints.append(g)


## Leaves turn round the ring (drawing only).
func tick(f: int) -> void:
	_swirl(f)
