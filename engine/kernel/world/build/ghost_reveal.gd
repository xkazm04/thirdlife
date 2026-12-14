extends RefCounted
## Toybox A8 (A/1 #8 "The ghost builds itself", with B/1 #8's bottom-up assembly; docs/plans/toybox-2026-12-14): the
## command tool's ghost assembles when the model's answer arrives instead of popping in whole. The ground first (land,
## paint, water, paths: at once), the blocks course by course from the lowest (at most COURSES_MAX courses; the first on
## the frame the ghost is shown, so it is never empty, the last by BLOCKS_TO), then the pieces, then the zones, rules and
## plants; everything is shown by END (90 frames, however large the answer). A soft tick per course, a step higher each
## time, through the Home's voice (home/home_voice.gd). Drawing only: the answer's ops, the dry run, the space check and
## accept never read it, so Enter on any frame keeps the whole batch and Esc on any frame leaves every byte as it was.
##   var rv := GhostReveal.new(preview, layer_nodes, r.store, r.removed, voice, frame)   # ground + first course now
##   rv.step(frame)        # once per physics frame; rv.done when everything is shown
## The pure part (no node): `courses(ys)` (the course tops) and `plan(n, layer_ids)` (the frame of every step).

const Blocks := preload("res://kernel/world/build/blocks.gd")
const COURSES_MAX := 12
const BLOCKS_TO := 70                   # the last course shows on this frame after the ghost
const LAYER_AT := {"land": 0, "paint": 0, "water": 0, "paths": 0, "pieces": 76, "rules": 84, "plants": 84}
const LAYER_LATE := 84                  # a layer the table does not name
const END := 90
const TICK := &"tick"
const TICK_DB := -10.0
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19]   # a course's tick, a major scale up from the first

var steps: Array = []                   # [frame after the ghost, "course", k] or [frame, "layer", node], by frame
var shown_courses := 0
var courses_n := 0
var done := false
var ticks := 0                          # ticks asked of the voice (it may cull one: its own log says why)
var frame0 := 0
var _preview: Node3D                    # preview_mesh.gd
var _grow: RefCounted = null            # blocks.gd: the cells shown so far (one course added per step)
var _buckets: Array = []                # per course: [[cell, code], ...]
var _voice: Node = null
var _at: Variant = null                 # where the ticks sound (the answer's lowest cell's centre)
var _next := 0


## `preview`: the command tool's preview_mesh.gd; `nodes`: the other layers' ghost nodes (each with the meta
## "tl_layer"), hidden until their frame; `store`/`removed`: the dry run's added and removed blocks (the removed are
## drawn at once, red: they are what would go); `voice`: home_voice.gd or null; `frame`: the frame the ghost is shown.
func _init(preview: Node3D, nodes: Array, store: RefCounted, removed: RefCounted, voice: Node, frame: int) -> void:
	_preview = preview
	_voice = voice
	frame0 = frame
	var cells := []
	var ys := []
	for s: Vector2i in Blocks.sorted_ids(store.sections):
		var d: Dictionary = store.sections[s]
		var idxs := d.keys()
		idxs.sort()
		for idx: int in idxs:
			var c: Vector3i = store.cell_of(s, idx)
			cells.append([c, int(d[idx])])
			ys.append(c.y)
	var tops := courses(ys)
	courses_n = tops.size()
	for k: int in courses_n:
		_buckets.append([])
	for cc: Array in cells:
		(_buckets[tops.bsearch((cc[0] as Vector3i).y)] as Array).append(cc)
	if not cells.is_empty():
		var low: Vector3i = (_buckets[0] as Array)[0][0]
		_at = Vector3(low) + Vector3(0.5, 0.5, 0.5)
	_grow = Blocks.new(int(store.sec))
	_preview.call("show_stores", _grow, removed)
	var ids := []
	for n: Node in nodes:
		ids.append(str(n.get_meta(&"tl_layer", "")))
		(n as Node3D).visible = false
	var whole := OS.get_environment("TL_TOYBOX_OFF") == "1"     # the capture instrument's "before": all on frame 0
	for st: Array in plan(courses_n, ids):
		steps.append([0 if whole else st[0], st[1], nodes[int(st[2])] if str(st[1]) == "layer" else st[2]])
	step(frame)


## The tops of the courses: the distinct block rows `ys` (any order) grouped into at most COURSES_MAX courses of rows as
## even as they divide; course k holds the rows above course k - 1's top up to its own.
static func courses(ys: Array) -> Array:
	var rows := ys.duplicate()
	rows.sort()
	var u := []
	for y: int in rows:
		if u.is_empty() or int(u[-1]) != y:
			u.append(y)
	var n := mini(u.size(), COURSES_MAX)
	var out := []
	for k: int in n:
		out.append(u[((k + 1) * u.size() + n - 1) / n - 1])
	return out


## Every step's frame after the ghost is shown, sorted (a course before a layer on the same frame): `n` block courses,
## then one step per layer id of `layer_ids` (its index as the step's argument). [[frame, "course"|"layer", k], ...]
static func plan(n: int, layer_ids: Array) -> Array:
	var out := []
	for k: int in n:
		out.append([0 if n <= 1 else roundi(float(k * BLOCKS_TO) / float(n - 1)), "course", k])
	for i: int in layer_ids.size():
		out.append([int(LAYER_AT.get(str(layer_ids[i]), LAYER_LATE)), "layer", i])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		if str(a[1]) != str(b[1]):
			return str(a[1]) == "course"
		return int(a[2]) < int(b[2]))
	return out


## Shows every step due by `frame` (the build mode's physics frame).
func step(frame: int) -> void:
	var f := frame - frame0
	var grew := false
	while _next < steps.size() and int(steps[_next][0]) <= f:
		var st: Array = steps[_next]
		_next += 1
		if str(st[1]) == "course":
			for cc: Array in _buckets[int(st[2])]:
				_grow.put(cc[0], int(cc[1]))
			shown_courses += 1
			grew = true
			if _voice != null and is_instance_valid(_voice):
				ticks += 1
				var semis: int = SCALE[mini(int(st[2]), SCALE.size() - 1)]
				_voice.call("cue", TICK, _at, TICK_DB, {"pitch": pow(2.0, semis / 12.0)})
		elif is_instance_valid(st[2]):
			(st[2] as Node3D).visible = true
	if grew:
		_preview.call("redraw")
	done = _next >= steps.size()


## Everything shown now (the frame the reveal would end on).
func finish() -> void:
	step(frame0 + END)
