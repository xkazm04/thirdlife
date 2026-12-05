extends RefCounted
## WP-02-01 (night of 5 Dec 2026): what a pack's picture is made of, read from its scene tree at the end of a run.
## The worker prints `[look] audit <json>` when TL_LOOK_AUDIT is set (engine/tools/lookaudit.sh reads it). Figures only:
## nothing here fails a run, and lint does not read it.
##   mesh_nodes   MeshInstance3D and MultiMeshInstance3D under the pack root
##   kit_parts    nodes with meta tl_kind (a kit part); kit_kinds: the count by kind
##   pack_meshes  MeshInstance3D with a mesh, not inside a kit part, a Layout_* node or a rig (a node with `family`)
##   far_meshes   pack meshes whose every vertex is FAR_M or more from the pack origin in the ground plane, TALL_M or more tall
##   sky_walls    far meshes WALL_M or more across (a sky made of geometry)
##   flat_colors  {asked, exact, near, far}: the distinct colours asked of TLStyle.flat_material against the palette
##                (CIE76 in Lab from sRGB; near below NEAR_DE, far at NEAR_DE or more; exact = a palette value)
##   crowd        multimesh instances under kit parts of kind `crowd`
##   triangles    TLKit.triangles(root)
##   mood         TLStyleMood.asked() when that class exists, else ""

const FAR_M: float = 60.0
const TALL_M: float = 3.0
const WALL_M: float = 200.0
const NEAR_DE: float = 12.0
const MOOD_PATH: String = "res://style/tl_style_mood.gd"


static func of(root: Node3D) -> Dictionary:
	var acc: Dictionary = {"mesh_nodes": 0, "kit_parts": 0, "kit_kinds": {}, "pack_meshes": 0, "far_meshes": 0,
		"sky_walls": 0, "crowd": 0}
	var inv: Transform3D = root.global_transform.affine_inverse()
	_walk(root, inv, acc, false, false)
	acc["flat_colors"] = flat_colors(TLStyle._asked_colors())
	acc["triangles"] = TLKit.triangles(root)
	acc["mood"] = ""
	if ResourceLoader.exists(MOOD_PATH):
		acc["mood"] = str((load(MOOD_PATH) as GDScript).call("asked"))
	return acc


static func _walk(n: Node, inv: Transform3D, acc: Dictionary, in_kit: bool, in_crowd: bool) -> void:
	var kit: bool = in_kit
	var crowd: bool = in_crowd
	if n.has_meta(&"tl_kind"):
		kit = true
		acc["kit_parts"] = int(acc["kit_parts"]) + 1
		var kind: String = str(n.get_meta(&"tl_kind"))
		var kinds: Dictionary = acc["kit_kinds"]
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if kind == "crowd":
			crowd = true
	elif String(n.name).begins_with("Layout_") or n.get("family") != null:
		kit = true
	if n is MultiMeshInstance3D:
		acc["mesh_nodes"] = int(acc["mesh_nodes"]) + 1
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		if crowd and mm != null:
			acc["crowd"] = int(acc["crowd"]) + mm.instance_count
	elif n is MeshInstance3D:
		acc["mesh_nodes"] = int(acc["mesh_nodes"]) + 1
		var mesh: Mesh = (n as MeshInstance3D).mesh
		if not kit and mesh != null:
			acc["pack_meshes"] = int(acc["pack_meshes"]) + 1
			_far(n as MeshInstance3D, inv, acc)
	for c: Node in n.get_children():
		_walk(c, inv, acc, kit, crowd)


## Far and sky-wall tests of one pack mesh, in the pack root's frame.
static func _far(mi: MeshInstance3D, inv: Transform3D, acc: Dictionary) -> void:
	var xf: Transform3D = inv * mi.global_transform
	var box: AABB = xf * mi.mesh.get_aabb()
	if box.size.y < TALL_M:
		return
	# the nearest point of the box to the origin in the ground plane: the whole box is far when it is far
	var nx: float = clampf(0.0, box.position.x, box.end.x)
	var nz: float = clampf(0.0, box.position.z, box.end.z)
	if Vector2(nx, nz).length() < FAR_M and not _verts_far(mi.mesh, xf):
		return
	acc["far_meshes"] = int(acc["far_meshes"]) + 1
	if maxf(box.size.x, box.size.z) >= WALL_M:
		acc["sky_walls"] = int(acc["sky_walls"]) + 1


static func _verts_far(mesh: Mesh, xf: Transform3D) -> bool:
	var pts: PackedVector3Array = PackedVector3Array()
	if mesh is ArrayMesh:
		for i: int in mesh.get_surface_count():
			pts.append_array(mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	else:
		var a: AABB = mesh.get_aabb()
		for k: int in 8:
			pts.append(a.get_endpoint(k))
	if pts.is_empty():
		return false
	for p: Vector3 in pts:
		var q: Vector3 = xf * p
		if Vector2(q.x, q.z).length() < FAR_M:
			return false
	return true


## {asked, exact, near, far} of a set of asked colours ("rrggbb" keys) against the loaded palette.
static func flat_colors(asked: Dictionary) -> Dictionary:
	var labs: Array = []
	var exact_set: Dictionary = {}
	var pal: Dictionary = TLStyle.data.get("palette", {})
	for k: String in pal.keys():
		var v: Variant = pal[k]
		if typeof(v) != TYPE_STRING or not Color.html_is_valid(str(v)):
			continue
		var c: Color = Color(str(v))
		exact_set[c.to_html(false)] = true
		labs.append(lab(c))
	var out: Dictionary = {"asked": asked.size(), "exact": 0, "near": 0, "far": 0}
	for h: String in asked.keys():
		if exact_set.has(h):
			out["exact"] = int(out["exact"]) + 1
			continue
		var l: Vector3 = lab(Color(h))
		var best: float = INF
		for p: Vector3 in labs:
			best = minf(best, l.distance_to(p))
		if best < NEAR_DE:
			out["near"] = int(out["near"]) + 1
		else:
			out["far"] = int(out["far"]) + 1
	return out


## CIE Lab (D65) of an sRGB colour, as (L, a, b).
static func lab(c: Color) -> Vector3:
	var lin: Color = c.srgb_to_linear()
	var x: float = (lin.r * 0.4124 + lin.g * 0.3576 + lin.b * 0.1805) / 0.95047
	var y: float = lin.r * 0.2126 + lin.g * 0.7152 + lin.b * 0.0722
	var z: float = (lin.r * 0.0193 + lin.g * 0.1192 + lin.b * 0.9505) / 1.08883
	var fx: float = _f(x)
	var fy: float = _f(y)
	var fz: float = _f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
