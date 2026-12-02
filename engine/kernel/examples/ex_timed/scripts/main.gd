extends Node
## Primitive example (WP-05-03): a marker crosses a line every EVERY frames, CROSSINGS times, the first at frame FIRST.
## The state names the next crossing AHEAD frames before it happens (`next_cross`, -1 while none is announced). The
## player presses "press" (Space) on the crossing. Each press is scored by its distance in frames to the nearest crossing
## (positive: late). Measured per run: presses, exact presses, the sum and the largest of the distances, the latest and
## the earliest press.

const CROSSINGS: int = 20
const EVERY: int = 90
const FIRST: int = 90
const AHEAD: int = 60
var ctx
var ticks: int = 0
var next_cross: int = -1
var presses: int = 0
var exact: int = 0
var sum_abs: int = 0
var max_abs: int = 0
var max_late: int = -9999
var max_early: int = 9999
var over: bool = false


func _pack_setup(c) -> void:
	ctx = c
	ctx.input.declare(&"press", [KEY_SPACE])
	ctx.cameras.add_view(&"top", Vector3(0, 20, 10), Vector3(0, 0, 0), 55.0)


func _pack_start() -> void:
	pass


func _crossing(k: int) -> int:
	return FIRST + EVERY * k


func _pack_tick(frame: int) -> void:
	ticks += 1
	if ctx.input.just_pressed(&"press"):
		var k: int = clampi(roundi(float(frame - FIRST) / float(EVERY)), 0, CROSSINGS - 1)
		var d: int = frame - _crossing(k)
		presses += 1
		exact += 1 if d == 0 else 0
		sum_abs += absi(d)
		max_abs = maxi(max_abs, absi(d))
		max_late = maxi(max_late, d)
		max_early = mini(max_early, d)
	# what the bot reads on the next frame (frame + 1): the next crossing once it is AHEAD frames away or nearer
	next_cross = -1
	for k: int in CROSSINGS:
		var c: int = _crossing(k)
		if c >= frame + 1:
			if c - (frame + 1) <= AHEAD:
				next_cross = c
			break
	over = frame >= _crossing(CROSSINGS - 1) + EVERY / 2


func _pack_state() -> Dictionary:
	return {"ticks": ticks, "next_cross": next_cross, "presses": presses, "exact": exact, "sum_abs": sum_abs,
		"max_abs": max_abs, "max_late": max_late if presses > 0 else 0, "max_early": max_early if presses > 0 else 0, "over": over}
