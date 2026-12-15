extends RefCounted
## Toybox A2 + B8 (14 Dec 2026), "Every touch lands" fused with "Building has weight": the Home's answer to a touch,
## seen and heard within 2 frames, its full motion by 9 (docs/GAME-QUALITY.md: feedback within 3 f, the full pose by 6,
## sound within 2). One table, ANSWERS, for every touch the Home answers: a block placed or removed, a piece put or
## lifted, an accepted batch (a command answer, a stamp), a hard landing of the walker, a loose thing's knock.
## Drawing and sound only: nothing here is read by a rule, a body or a hash, and the edit is in the log and solid on
## its frame (`build.json` is the same with or without the answers).
##
##   place   the block drops the last 25 cm and pops 0.6 -> 1.12 -> 1.0 (B/1's curve) over 9 frames: a copy of it
##           (block_mesh.gd, one cell) is drawn while its cell is left out of the section's DRAWING for those frames
##           (blocks_layer.gd `set_mask`, as an open door; not near the walker, never in a big batch); dust at its foot
##           in its material's tone and a knock by material on the contact frame (2); in a drag each block is one step
##           higher on a major scale, 8 steps, then back to the root
##   remove  a copy shrinks to 0.4 over 8 frames with debris and `break`
##   put / lift  dust at the piece's foot and a knock by the part's material
##   batch   more than BIG ops in a frame (a stamp, an assembly, an accepted answer): one answer for the batch (a puff
##           at a few of its lowest cells, a thunk, `ui_ok`), never one per block
##   land    the walker lands faster than LAND_MPS: dust at his feet and a knock by what is under them
## The Home's feel ledger (`rows`, `presses`, `first_answer`) mirrors TLFeel's for packs: each press (an edit applied by
## a live gesture, an undo or a redo; never a load or a journal replayed) and each picture or sound row, by frame.

const Blocks := preload("res://kernel/world/build/blocks.gd")
const BlockMesh := preload("res://kernel/world/build/block_mesh.gd")
const HomeVoice := preload("res://kernel/world/home/home_voice.gd")
const ANSWERS := {
	"place": {"frames": 9, "drop_m": 0.25, "contact": 2, "pop": [0.6, 1.12, 1.0], "burst": "dust", "cue": "hit_%s"},
	"remove": {"frames": 8, "to": 0.4, "burst": "debris", "cue": "break"},
	"put": {"burst": "dust", "cue": "hit_%s"},
	"lift": {"burst": "dust", "cue": "hit_%s"},
	"batch": {"bursts": 6, "burst": "dust", "cue": "hit_stone", "ok": "ui_ok"},
	"land": {"burst": "dust", "cue": "hit_%s"},
	"knock": {"burst": "dust", "cue": "hit_%s"},
}
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12]  # semitones: a major scale (B/1 #8), a drag climbs it
const BIG := 24                          # ops in one frame past which a batch is answered once
const MASK_MAX := 8                      # cells masked for a drop in one frame at most (each costs a section redraw)
const NEAR_WALKER_M := 1.2               # no mask within this of the walker: the cell is solid on frame 0 for him
const LAND_MPS := 8.0                    # a landing faster than this answers (a fall of about 1.3 m; a hop does not)
const KEY0 := -1000000                   # mask keys of the answers (zones use positive ids)
const ROWS_MAX := 2048

var host: Node = null                    # build_mode.gd
var on := true                           # off: no answer at all (a case compares build.json with and without)
var rows: Array = []                     # [frame, what, "picture" | "sound", the sound's pitch factor or the picture's kind]
var presses: Array = []                  # [frame, kind]
var overlays: Array = []                 # {node, kind, f0, frames, key, cell, mask_off, drop_m}
var _pending: Array = []                 # [kind, rec] edits applied this frame, answered in `tick`
var _frame := 0
var _drag_batch := -1
var _drag_n := 0
var _serial := 0
var _was_air := false
var _fall_v := 0.0
var _due: Array = []                     # [frame, Callable]: a contact frame's sound or dust, a burst's end
var _masked_now := 0                     # cells masked by this frame's edits (MASK_MAX)
var _masks := {}                         # cell -> mask key, set in `edited` (before the section is redrawn)
var _meshes := {}                        # block code -> MeshInstance3D: the one-cell copy, meshed once per code (freed by `clear`)
var _orphans: Array = []                 # effects made for a later frame, not in the tree yet (freed by `clear`)


func _init(h: Node) -> void:
	host = h


## edit_log.gd `watch`: one op applied by a live gesture, an undo or a redo (never a load or a replay).
func edited(rec: Dictionary) -> void:
	if not on:
		return
	var op := str(rec.get("op", ""))
	if op in ["place", "remove", "put", "lift"]:
		_pending.append([op, rec])
	if op == "place" and _masked_now < MASK_MAX:      # masked now, before build.step() draws the section: one redraw
		var cell := _cell(rec)
		if not _near_walker(cell):
			var bl: RefCounted = _blocks_layer()
			if bl != null:
				var key := KEY0 - _serial
				_serial += 1
				bl.call("set_mask", key, cell, cell, true)
				_masks[cell] = key
				_masked_now += 1


## One physics frame (build_mode.gd, after `build.step()`): this frame's edits answered, the overlays moved, a landing.
func tick(frame: int) -> void:
	_frame = frame
	if not _pending.is_empty():
		var ops := _pending
		_pending = []
		if ops.size() > BIG:
			_batch(ops)
		else:
			for x: Array in ops:
				_answer(str(x[0]), x[1])
	var bl: RefCounted = _blocks_layer()
	for cell: Vector3i in _masks:                     # a mask no overlay took (a big batch): off again
		if bl != null:
			bl.call("set_mask", int(_masks[cell]), cell, cell, false)
	_masks.clear()
	_masked_now = 0
	var due: Array = []
	for d: Array in _due:
		if int(d[0]) <= frame:
			(d[1] as Callable).call()
		else:
			due.append(d)
	_due = due
	_move_overlays()
	_landing()


## The frames from the press at `press_frame` to its first answer (a picture or a sound row at or after it), -1: none.
func first_answer(press_frame: int, channel := "") -> int:
	for r: Array in rows:
		if int(r[0]) >= press_frame and (channel == "" or str(r[2]) == channel):
			return int(r[0]) - press_frame
	return -1


## The family of a block material's knock: stone, wood or glass (the bank's hit_<family>).
static func family_of_mat(mat: int) -> String:
	match Blocks.mat_key(mat):
		"plank", "wood_dark":
			return "wood"
		"glass":
			return "glass"
	return "stone"


## The knock of a kit part's material (TLLaws' sound set: hit_wood, hit_rubber, hit_plastic ...).
static func family_of_part(part: String) -> String:
	var m := str((TLKit.PARTS.get(part, ["", "wood"]) as Array)[1])
	return str(TLLaws.material(m).get("sound", "wood"))


# ------------------------------------------------------------------ the answers
## Answers one op.
func _answer(kind: String, rec: Dictionary) -> void:
	presses.append([_frame, kind])
	var a: Dictionary = ANSWERS[kind]
	match kind:
		"place", "remove":
			var cell := _cell(rec)
			var code := Blocks.code(int(rec.get("shape", 1)), int(rec.get("mat", 1)), int(rec.get("rot", 0)), bool(rec.get("flip", false)))
			var fam := family_of_mat(int(rec.get("mat", 1)))
			var foot := Vector3(cell) + Vector3(0.5, 0.0, 0.5)
			if kind == "place":
				var batch := int(rec.get("batch", -1))
				_drag_n = _drag_n + 1 if batch == _drag_batch else 0
				_drag_batch = batch
				var key := int(_masks.get(cell, 0))
				_masks.erase(cell)
				_overlay(kind, cell, code, key, float(a.drop_m) if key != 0 else 0.0)
				_sound(a.cue % fam, foot, -4.0, {"pitch": pow(2.0, float(SCALE[_drag_n % SCALE.size()]) / 12.0)}, int(a.contact))
				_burst(a.burst, foot, 0.5, Blocks.mat_key(int(rec.get("mat", 1))), int(a.contact))
				return
			_overlay(kind, cell, code, 0, 0.0)
			_sound(a.cue, foot + Vector3(0, 0.5, 0), -6.0, {}, 0)
			_burst(a.burst, foot + Vector3(0, 0.5, 0), 0.5, Blocks.mat_key(int(rec.get("mat", 1))), 0)
		"put", "lift":
			var at := Vector3(_cell(rec)) + Vector3(0.5, 0.0, 0.5)
			_sound(a.cue % family_of_part(str(rec.get("part", ""))), at, -4.0, {}, 0)
			_burst(a.burst, at, 0.7, "", 0)


## More than BIG ops in one frame: one answer, at a few of the batch's lowest cells.
func _batch(ops: Array) -> void:
	presses.append([_frame, "batch"])
	var a: Dictionary = ANSWERS.batch
	var cells: Array = []
	for x: Array in ops:
		if (x[1] as Dictionary).has("at"):
			cells.append(_cell(x[1]))
	cells.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return p.y < q.y or (p.y == q.y and (p.z < q.z or (p.z == q.z and p.x < q.x))))
	var n := mini(int(a.bursts), cells.size())
	for i: int in n:
		var c: Vector3i = cells[i * cells.size() / maxi(n, 1)]
		_burst(a.burst, Vector3(c) + Vector3(0.5, 0.0, 0.5), 0.9, "", 0)
	var mid: Vector3 = Vector3(cells[cells.size() / 2]) if not cells.is_empty() else Vector3.ZERO
	_sound(a.cue, mid, 0.0, {"strength": 1.0}, 0)
	_sound(a.ok, null, -6.0, {}, 0)


## The walker landed hard this frame: dust at his feet, a knock by what is under them (blocks, the paint, grass).
func _landing() -> void:
	var p: Variant = host.get("play") if host != null else null
	var v: Node3D = (p as RefCounted).call("visitor_node") if p is RefCounted else null
	if v == null or not v.visible:
		return
	var mode := str(v.get("mode"))
	var air := mode == "air"
	if _was_air and not air and mode != "fly" and _fall_v >= LAND_MPS:
		presses.append([_frame, "land"])
		var feet: Vector3 = v.get("feet")
		_sound(ANSWERS.land.cue % ground_family(feet), feet, -2.0, {"strength": clampf(_fall_v / 20.0, 0.2, 1.0)}, 0)
		_burst(ANSWERS.land.burst, feet, clampf(_fall_v / 12.0, 0.6, 1.4), "", 0)
	_was_air = air
	if air:
		_fall_v = maxf(0.0, -float((v.get("vel") as Vector3).y))


## What is under `feet`: a block's family, else the ground's paint (grass, dirt, sand, stone), else grass.
func ground_family(feet: Vector3) -> String:
	var b: RefCounted = host.get("build") if host != null else null
	if b == null:
		return "grass"
	var under := Vector3i((feet - Vector3(0, 0.1, 0)).floor())
	var c: int = b.call("code_at", under)
	if c != 0:
		return family_of_mat(Blocks.mat_of(c))
	var land: RefCounted = b.call("layer", "land")
	if land != null:
		var pnt := str((land.get("store") as RefCounted).call("paint_at", Vector2i(floori(feet.x / 3.0), floori(feet.z / 3.0))))
		match pnt:
			"dirt", "sand":
				return "dirt"
			"stone", "rock_warm", "cliff":
				return "stone"
	return "grass"


# ------------------------------------------------------------------ drawing and sound
## A copy of the block at `cell` (its code) under the Home's root; `key` != 0: its cell is masked by that key until the
## copy settles (the copy is then the only picture of the block).
func _overlay(kind: String, cell: Vector3i, code: int, key: int, drop_m: float) -> void:
	var a: Dictionary = ANSWERS[kind]
	rows.append([_frame, kind, "picture", "overlay"])
	_trim()
	var root: Node3D = _root()
	var tmpl := _mesh_of(code) if root != null else null
	if tmpl == null:
		if key != 0:
			var bl: RefCounted = _blocks_layer()
			if bl != null:
				bl.call("set_mask", key, cell, cell, false)
		return
	var pivot := Node3D.new()
	pivot.name = "Touch_%d" % _serial
	_serial += 1
	var mi := tmpl.duplicate() as MeshInstance3D
	mi.position = Vector3(-0.5, 0.0, -0.5)
	pivot.add_child(mi)
	root.add_child(pivot)
	pivot.position = Vector3(cell) + Vector3(0.5, drop_m, 0.5)
	overlays.append({"node": pivot, "kind": kind, "f0": _frame, "frames": int(a.frames), "key": key, "cell": cell,
		"drop_m": drop_m, "done": key == 0})
	_pose(overlays[overlays.size() - 1], 0)


func _move_overlays() -> void:
	var keep: Array = []
	for o: Dictionary in overlays:
		var t := _frame - int(o.f0)
		if not is_instance_valid(o.node):
			continue
		if t < int(o.frames):
			_pose(o, t)
			keep.append(o)
			continue
		(o.node as Node3D).scale = Vector3.ONE
		(o.node as Node3D).position.y = float((o.cell as Vector3i).y)
		if not bool(o.done):                     # the cell is drawn again; the copy stays until its section is
			o.done = true
			var bl: RefCounted = _blocks_layer()
			if bl != null:
				bl.call("set_mask", int(o.key), o.cell, o.cell, false)
			keep.append(o)
			continue
		if o.kind == "place" and _section_pending(o.cell):
			keep.append(o)
			continue
		(o.node as Node).queue_free()
	overlays = keep


## The copy's pose `t` frames after its press. place: falls `drop_m` by the contact frame growing from pop[0], then
## squashes past pop[1] and settles on pop[2]; remove: shrinks to `to`.
func _pose(o: Dictionary, t: int) -> void:
	var n: Node3D = o.node
	var a: Dictionary = ANSWERS[str(o.kind)]
	var cell: Vector3i = o.cell
	if o.kind == "remove":
		var k := 1.0 - (1.0 - float(a.to)) * clampf(float(t) / float(a.frames), 0.0, 1.0)
		n.scale = Vector3.ONE * k
		n.position.y = float(cell.y) + (1.0 - k) * 0.5
		return
	var pop: Array = a.pop
	var c := int(a.contact)
	if t < c:
		var u := float(t) / float(c)
		var s := lerpf(float(pop[0]), 1.0, u * u)
		n.scale = Vector3(s, s, s)
		n.position.y = float(cell.y) + float(o.drop_m) * (1.0 - u * u)
		return
	var u2 := clampf(float(t - c) / float(maxi(1, int(a.frames) - c)), 0.0, 1.0)
	var over := float(pop[1]) - 1.0
	var w := over * exp(-4.0 * u2) * cos(u2 * PI * 1.5)        # a damped squash: wide and low, then back
	n.scale = Vector3(1.0 + w, 1.0 - w * 1.2, 1.0 + w) * lerpf(1.0, float(pop[2]), u2)
	n.position.y = float(cell.y)


func _sound(cue: String, at: Variant, db: float, opts: Dictionary, delay: int) -> void:
	rows.append([_frame + delay, cue, "sound", float(opts.get("pitch", 1.0))])
	_trim()
	var voice: Node = HomeVoice.of(host.get("land")) if host != null and host.get("land") != null else null
	if voice == null:
		return
	var play := func() -> void:
		if is_instance_valid(voice):
			voice.call("cue", StringName(cue), at, db, opts)
	if delay <= 0:
		play.call()
	else:
		_due.append([_frame + delay, play])


func _burst(preset: String, at: Vector3, size: float, palette_key: String, delay: int) -> void:
	rows.append([_frame + delay, preset, "picture", "burst"])
	_trim()
	var root: Node3D = _root()
	if root == null:
		return
	var opts := {"scale": size, "life_frames": 50}
	if palette_key != "" and TLStyle.has_key(palette_key):
		opts["color"] = TLStyle.color(palette_key).lerp(Color(0.8, 0.76, 0.68), 0.45)
	var p: CPUParticles3D = TLStyleFx.preset(preset, opts)
	if p == null:
		return
	p.position = at
	var add := func() -> void:
		_orphans.erase(p)
		if is_instance_valid(root):
			root.add_child(p)
		else:
			p.free()
	if delay <= 0:
		add.call()
	else:
		_orphans.append(p)
		_due.append([_frame + delay, add])
	_due.append([_frame + delay + 120, func() -> void:
		if is_instance_valid(p):
			p.queue_free()])


# ------------------------------------------------------------------ helpers
## The block `code` alone at cell (0, 0, 0), meshed by block_mesh.gd in the Home's look (with its glass), kept as a
## template node (never in the tree) and duplicated per copy.
func _mesh_of(code: int) -> MeshInstance3D:
	if _meshes.has(code):
		return _meshes[code]
	var scratch: RefCounted = Blocks.new(16)
	scratch.call("put", Vector3i(0, 0, 0), code)
	var holder := Node3D.new()
	var m: RefCounted = BlockMesh.new(scratch, holder, null)
	m.call("rebuild", Vector2i(0, 0))
	var mi: MeshInstance3D = null
	for c: Node in holder.get_children():
		if c is MeshInstance3D:
			mi = c as MeshInstance3D
			break
	if mi != null:
		holder.remove_child(mi)
		mi.position = Vector3.ZERO
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.free()
	_meshes[code] = mi
	return mi


func _root() -> Node3D:
	var b: RefCounted = host.get("build") if host != null else null
	var r: Variant = b.get("root") if b != null else null
	return r if r is Node3D and is_instance_valid(r) else null


func _blocks_layer() -> RefCounted:
	var b: RefCounted = host.get("build") if host != null else null
	return b.call("layer", "blocks") if b != null else null


func _section_pending(cell: Vector3i) -> bool:
	var b: RefCounted = host.get("build") if host != null else null
	if b == null:
		return false
	var store: RefCounted = b.get("blocks")
	return (store.get("dirty") as Dictionary).has(store.call("section_of", cell))


func _near_walker(cell: Vector3i) -> bool:
	var p: Variant = host.get("play") if host != null else null
	var v: Node3D = (p as RefCounted).call("visitor_node") if p is RefCounted else null
	var feet: Vector3
	if v != null:
		feet = v.get("feet")
	elif host != null and (host.get("feet_at") as Callable).is_valid():
		feet = (host.get("feet_at") as Callable).call()
	else:
		return false
	var c := Vector3(cell) + Vector3(0.5, 0.5, 0.5)
	var dy := clampf(c.y, feet.y + 0.3, feet.y + 1.5)
	return Vector3(c.x - feet.x, c.y - dy, c.z - feet.z).length() < NEAR_WALKER_M + 0.5


static func _cell(rec: Dictionary) -> Vector3i:
	var at: Array = rec.get("at", [0, 0, 0])
	return Vector3i(int(at[0]), int(at[1]), int(at[2]))


func _trim() -> void:
	if rows.size() > ROWS_MAX:
		rows = rows.slice(rows.size() - ROWS_MAX)
	if presses.size() > ROWS_MAX:
		presses = presses.slice(presses.size() - ROWS_MAX)


## Every overlay freed and its mask taken off at once (build mode leaves, the Home is left).
func clear() -> void:
	var bl: RefCounted = _blocks_layer()
	for o: Dictionary in overlays:
		if not bool(o.done) and bl != null:
			bl.call("set_mask", int(o.key), o.cell, o.cell, false)
		if is_instance_valid(o.node):
			(o.node as Node).queue_free()
	overlays.clear()
	_pending.clear()
	for cell: Vector3i in _masks:
		if bl != null:
			bl.call("set_mask", int(_masks[cell]), cell, cell, false)
	_masks.clear()
	_due.clear()
	for n: Variant in _orphans:
		if is_instance_valid(n):
			(n as Node).free()
	_orphans.clear()
	for k: int in _meshes:
		if is_instance_valid(_meshes[k]):
			(_meshes[k] as Node).free()
	_meshes.clear()
