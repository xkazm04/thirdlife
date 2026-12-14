extends RefCounted
## Toybox (14 Dec 2026, docs/plans/toybox-2026-12-14/PLAN.md): what build mode (build_mode.gd) runs for the Home's
## toybox, in one place, so build mode calls one object once per physics frame (after `build.step()`, before the rules):
##   touch   touch_answer.gd: every touch answered on screen and in the ear (A/1 #2 fused with B/1 #8)
## Never a pack's space, never a state hash: the answers are drawing and sound.
## TL_TOYBOX_OFF=1 (a capture instrument: the "before" of a before/after pair) turns every part off, as the Home was.

const TouchAnswer := preload("res://kernel/world/build/touch_answer.gd")

var host: Node = null                    # build_mode.gd
var touch: RefCounted = null


func _init(h: Node) -> void:
	host = h
	touch = TouchAnswer.new(h)
	touch.set("on", OS.get_environment("TL_TOYBOX_OFF") != "1")
	var b: Variant = h.get("build") if h != null else null
	if b is RefCounted:
		var edits: RefCounted = (b as RefCounted).get("edits")
		edits.set("watch", Callable(touch, "edited"))


func tick(frame: int) -> void:
	touch.call("tick", frame)


func free_all() -> void:
	touch.call("clear")
