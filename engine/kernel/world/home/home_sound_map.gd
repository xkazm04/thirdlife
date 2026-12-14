extends RefCounted
## Toybox A5 (14 Dec 2026): the Home's sound map: what the Home sounds like where the visitor stands, read from the
## layers the player already builds. home_voice.gd makes one and ticks it once per physics frame. Sound is never state.
## (Steps and beds land in the A5 commit; the voice's door lands first, with the touch answers.)

var voice: Node = null                   # home_voice.gd


func _init(v: Node) -> void:
	voice = v


func tick(_frame: int) -> void:
	pass
