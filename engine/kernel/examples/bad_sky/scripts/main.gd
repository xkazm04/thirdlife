extends Node
## WP-02-01 fixture: a kit ground patch; the generator (gen/sky.gd) has already added the sky wall and the box.

var ctx


func _pack_setup(c) -> void:
	ctx = c
	var p: Node3D = TLKit.build("ground_patch", {"size_x": 20.0, "size_z": 20.0, "surface": "grass"})
	ctx.root.add_child(p)


func _pack_state() -> Dictionary:
	return {"ok": true}


func _pack_start() -> void:
	pass


func _pack_tick(_frame: int) -> void:
	pass
