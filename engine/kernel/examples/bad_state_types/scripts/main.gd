extends Node
## Entry of a deliberately bad example pack (WP-06-08): _pack_state() returns a Vector2i and a Color, which the state hash
## reads only by their type names. The run warns about each; the warning fails nothing.

var frame: int = 0


func _pack_setup(_ctx) -> void:
	pass


func _pack_start() -> void:
	pass


func _pack_tick(_frame: int) -> void:
	frame += 1


func _pack_state() -> Dictionary:
	return {"frame": frame, "cell": Vector2i(frame % 7, 3), "tint": Color(0.5, 0.25, 1.0)}
