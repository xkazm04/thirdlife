extends RefCounted
## WP-02-01 fixture (look audit): the two things a house game must not do, built the way lint cannot see them.
## A 300 m by 40 m quad 120 m behind the origin (a "sky" made of a wall) and a box, both painted with
## TLStyle.flat_material in colours far from every palette key. The look audit counts one sky wall and two far colours;
## lint reports "bypasses": [] (geometry under gen/ is the kit_parts_added figure).


static func generate(ctx) -> void:
	var wall: MeshInstance3D = MeshInstance3D.new()
	wall.name = "SkyWall"
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(300.0, 40.0)
	wall.mesh = q
	wall.position = Vector3(0.0, 20.0, -120.0)
	wall.material_override = TLStyle.flat_material(Color("#ff8aa6"))
	ctx.root.add_child(wall)
	var box: MeshInstance3D = MeshInstance3D.new()
	box.name = "OffBox"
	box.mesh = BoxMesh.new()
	box.position = Vector3(3.0, 0.5, 0.0)
	box.material_override = TLStyle.flat_material(Color("#00ff66"))
	ctx.root.add_child(box)
