extends RefCounted
## Toybox (14 Dec 2026, docs/plans/toybox-2026-12-14/PLAN.md): what build mode (build_mode.gd) runs for the Home's
## toybox, in one place, so build mode calls one object once per physics frame (after `build.step()`, before the rules):
##   loose   loose/loose.gd: the loose things (ball, cone, crate) as bodies of the visitor's space (A/1 #1 + B/1 #1)
##   touch   touch_answer.gd: every touch answered on screen and in the ear (A/1 #2 fused with B/1 #8)
##   carry   loose/carry.gd: the walker's hands, E to pick up and set down, Q to throw (A/1 #9 with B/1 #2's hands)
##   residents  residents.gd: neighbours who try the Home's run through a person's hand, a sign of their tally (A/1 #6)
## Edits reach both through edit_log.gd's one `watch` (`edited`). Never a pack's space, never a state hash.
## TL_TOYBOX_OFF=1 (a capture instrument: the "before" of a before/after pair) turns every part off, as the Home was.

const TouchAnswer := preload("res://kernel/world/build/touch_answer.gd")
const Loose := preload("res://kernel/world/build/loose/loose.gd")
const Carry := preload("res://kernel/world/build/loose/carry.gd")
const Residents := preload("res://kernel/world/build/residents.gd")

var host: Node = null                    # build_mode.gd
var touch: RefCounted = null
var loose: RefCounted = null
var carry: RefCounted = null
var residents: RefCounted = null


func _init(h: Node) -> void:
	host = h
	var on := OS.get_environment("TL_TOYBOX_OFF") != "1"
	touch = TouchAnswer.new(h)
	touch.set("on", on)
	loose = Loose.new(h)
	loose.set("on", on)
	carry = Carry.new(h, loose)
	carry.set("on", on)
	residents = Residents.new(h)
	residents.set("on", on)
	var b: Variant = h.get("build") if h != null else null
	if b is RefCounted:
		var edits: RefCounted = (b as RefCounted).get("edits")
		edits.set("watch", Callable(self, "edited"))


## edit_log.gd's watch (a live op, an undo, a redo; never a load or a replay): every part that answers an edit hears it.
func edited(rec: Dictionary) -> void:
	touch.call("edited", rec)
	loose.call("mark")


func tick(frame: int) -> void:
	loose.call("tick", frame)
	carry.call("tick", frame)
	residents.call("tick", frame)
	touch.call("tick", frame)


func free_all() -> void:
	residents.call("free_all")
	carry.call("free_all")
	loose.call("free_all")
	touch.call("clear")
