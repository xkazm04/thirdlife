extends RefCounted
## M3 (spark world-sandbox, 26 Nov 2026): build mode's stamp tool (tl.stamp/1, stamp_file.gd; PIECES.md has the keys).
##   0            a new selection: LMB the first corner, LMB the opposite corner (the block under the cursor, or the
##                cell on the ground), wheel the box's top; G names it in a field (command_bar.gd, "Stamp N" already
##                in it and selected: type to replace it, at most 60 characters), Enter saves it as
##                user://home/stamps/<slug>.json, Esc cancels. While the field is open the tool has the keyboard
##   1-9          a saved stamp of the shown page (Tab / Shift+Tab page, wheel the next or previous stamp)
##   R            turn the stamp (quarter turns)          LMB   place it: ONE batch of place and put ops (one undo)
##   X            export the current stamp as a shared item: user://home/stamps/export/<slug>.tlitem (kind stamp)
##   I            import every .tlitem dropped into user://home/stamps/inbox/ (also when the tool is picked)
## Enter is the host's (the command bar), so a selection is saved with G. While placing, the ghost is the stamp's blocks
## (preview_mesh.gd) and pieces (piece_ghost.gd) where they would go, red when `build.preview(ops)` refuses any of them
## (the reason in the hotbar); a refused stamp is not placed at all. A stamp holding a locked part or material
## (unlocks.gd) refuses with the condition. The tool interface is BUILD.md "Tools".
## M6 round 2, lane T (contracts/BUILD.md "Courses travel"): a box takes the zones wholly inside it and their rules
## (tl.stamp/2, stamp_file.gd), its automatic top reaches the zones' tops too; placing writes the blocks, pieces, zones
## and rules as ONE batch with the Home's next free ids, and the ghost shows the zones (rules_layer.gd `preview_node`).
##   Ctrl+C / Ctrl+V   the current stamp's share code ("TL1-...", its length in the info line) to the clipboard / a code
##                     from it, checked as a stamp file, added like an import (headless: `fake_clip`, a case's hook)
## Round 3: the sharing is stamp_code.gd's. The starter courses (res://kernel/world/build/starters, read-only) are the
## first page ("Starters"; Tab: your own stamps); `stamps` holds your own first, then the starters (so an index of
## your own is what it was). Placing a course whose run name the Home already has asks once in a field prefilled
## "<name> (2)": Enter places it with that run name, Esc places it sharing the record (contracts/BUILD.md).

const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const Blocks := preload("res://kernel/world/build/blocks.gd")
const StampFile := preload("res://kernel/world/build/stamp_file.gd")
const Unlocks := preload("res://kernel/world/build/unlocks.gd")
const PreviewMesh := preload("res://kernel/world/build/preview_mesh.gd")
const PieceGhost := preload("res://kernel/world/build/piece_ghost.gd")
const Check := preload("res://kernel/world/build/rules_check.gd")
const Catalog := preload("res://kernel/world/build/piece_catalog.gd")
const Bar := preload("res://kernel/world/build/command_bar.gd")
const StampCode := preload("res://kernel/world/build/stamp_code.gd")
const ZoneDraw := preload("res://kernel/world/build/zone_draw.gd")
const StampCard := preload("res://kernel/world/build/stamp_card.gd")
const RulesCard := preload("res://kernel/world/build/rules_tool_card.gd")
const NAME_KEYS := [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
const PAGE := 9
const SCAN_UP := 48                     # cells above the box's floor the automatic top looks for content
const STEADY := 6                       # frames the aim stays on one cell before the dry run is asked
const KEY_HELP := "0 new box: LMB corner, LMB corner, wheel top, G save   1-9 stamp   Tab page   R turn   LMB place   Ctrl+C copy code   Ctrl+V paste code   X export   I import   T tool   B leave"

var id := "stamp"
var title := "Stamps"
var host: Node = null                   # build_mode.gd
var stamps: Array = []                  # stamp_file.gd list(): [{slug, path, stamp}]
var current := -1                       # index into stamps; -1: selecting a new box
var turn := 0
var corner_a: Variant = null            # Vector3i or null
var corner_b: Variant = null
var top := 0                            # the box's top cell y
var reason := ""
var note := ""                          # the last thing done ("saved Stamp 2", "imported 1")
var unlocks: RefCounted = null
var preview: Node3D = null              # preview_mesh.gd of the current stamp at turn `turn`, relative cells
var pghost: Node3D = null               # piece_ghost.gd
var box_ghost: MeshInstance3D = null
var _drawn := ""                        # "<slug>|<turn>" drawn in `preview`
var _aim_cell: Variant = null
var _steady := 0
var _checked := ""
var name_bar: CanvasLayer = null        # command_bar.gd: the stamp's name, opened by G
var _latched := false                   # Enter or Esc closed the name field and is still held: build mode must not read
                                        # it as a new press (Enter would open the command bar, Esc would leave)
var zghost: Node3D = null               # M6: the stamp's zones where they would go (the rules layer's ghost)
var fake_clip := ""                     # the clipboard where there is none (headless: a case's test hook)
var copied := ""                        # the last share code copied
var page := 0                           # the page shown while no stamp is current (0: Starters when there are any)
var run_bar: CanvasLayer = null         # command_bar.gd: a placed course's run name (R5)
var _placing := {}                      # {"ops", "run", "cell"}: a placing waiting for the run name
var red_ghost := false                  # F2: the block ghost is drawn red now (the stamp would be refused)
var ops_builds := 0                     # WP-08-05: op lists built by `ops_at` (a case reads it)
var _ops_key := ""
var _ops_of: Dictionary = {}
var _ops: Array = []
var card: CanvasLayer = null            # WP-08-05: "What this course does" (stamp_card.gd in rules_tool_card.gd's look)
var _card_of: Variant = null
var _red: Material = null
var _reddened := ""


func setup(h: Node) -> void:
	host = h
	unlocks = Unlocks.new("")


func polled() -> Array:
	return [KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_TAB, KEY_R, KEY_G, KEY_X, KEY_I, KEY_C, KEY_V]


## The Home's folders: <dir>/stamps, <dir>/stamps/inbox, <dir>/stamps/export ("" when nothing is saved here).
func stamps_dir() -> String:
	var d := str(host.get("dir"))
	return "" if d == "" else d.path_join("stamps")


func selected(on: bool) -> void:
	reason = ""
	if not on and naming():
		for b: Variant in [name_bar, run_bar]:
			if b != null and (b as CanvasLayer).call("is_open"):
				(b as CanvasLayer).call("close")
		_placing = {}
	_checked = ""
	_hide()
	if on:
		turn = 0
		unlocks = Unlocks.new(str(host.get("dir")))
		StampCode.import_inbox(self)
		refresh()


func refresh() -> void:
	var dir := stamps_dir()
	stamps = (StampFile.list(dir).stamps if dir != "" else []) + StampCode.shipped()
	if current >= stamps.size():
		current = stamps.size() - 1
	_drawn = ""


func stamp() -> Dictionary:
	return stamps[current].stamp if current >= 0 and current < stamps.size() else {}


## The pages of the slot row: the starters first (one page), then your own stamps nine a page; each a list of indices.
func pages() -> Array:
	var own := []
	var starts := []
	for i: int in stamps.size():
		(starts if bool(stamps[i].get("starter", false)) else own).append(i)
	var out := []
	for k: int in range(0, starts.size(), PAGE):      # WP-08-09: the shipped stamps fill more than one page
		out.append(starts.slice(k, k + PAGE))
	for k: int in range(0, own.size(), PAGE):
		out.append(own.slice(k, k + PAGE))
	return out


## The page shown: the current stamp's, else `page`.
func shown() -> int:
	var ps := pages()
	for p: int in ps.size():
		if (ps[p] as Array).has(current):
			return p
	return clampi(page, 0, maxi(ps.size() - 1, 0))


func own_stamps() -> Array:
	return stamps.filter(func(e: Dictionary) -> bool: return not bool(e.get("starter", false)))


func slots() -> Array:
	var out := [{"key": "0", "label": "new box", "lit": current < 0}]
	var ps := pages()
	var items: Array = ps[shown()] if not ps.is_empty() else []
	for j: int in items.size():
		var i: int = items[j]
		var label := str(stamps[i].stamp.name)
		if locked_in(stamps[i].stamp) != "":
			label += "\nlocked"
		elif bool(stamps[i].get("starter", false)):
			label += "\ntrophy" if bool(stamps[i].get("trophy", false)) else "\nstarter"
		out.append({"key": str(j + 1), "label": label, "lit": i == current})
	return out


func status() -> Dictionary:
	var info := ""
	if current < 0:
		if corner_a == null:
			info = "new box: LMB the first corner"
		elif corner_b == null:
			info = "new box: LMB the opposite corner"
		else:
			var b := box()
			var s: Vector3i = b[1] - b[0] + Vector3i.ONE
			info = "box %d x %d x %d   wheel top   G save" % [s.x, s.y, s.z]
	else:
		var d := stamp()
		info = ("starter: " if bool(stamps[current].get("starter", false)) else "") + "%s   %d blocks   %d pieces   rot %d" % [str(d.name), (d.get("blocks", []) as Array).size(), (d.get("pieces", []) as Array).size(), turn]
		if d.has("zones") or d.has("rules"):
			info += "   %d zones   %d rules" % [(d.get("zones", []) as Array).size(), (d.get("rules", []) as Array).size()]
	if current < 0 and corner_a == null and not pages().is_empty():
		info += "   %s (Tab: more)" % ("Starters" if bool(stamps[(pages()[shown()] as Array)[0]].get("starter", false)) else "your stamps")
	if note != "":
		info += "   (%s)" % note
	return {"info": info, "reason": reason}


func hint() -> String:
	if run_bar != null and run_bar.is_open():
		return "Enter place with this run name   Esc place sharing the record"
	return "Enter save   Esc cancel" if naming() else KEY_HELP


## True while the name field has the keyboard, and until the key that closed it is let go.
func blocks_input() -> bool:
	return naming() or _latched


func naming() -> bool:
	return (name_bar != null and name_bar.is_open()) or (run_bar != null and run_bar.is_open())


## The selection box [lo, hi] (inclusive cells), or [] while a corner is missing.
func box() -> Array:
	if corner_a == null or corner_b == null:
		return []
	var a: Vector3i = corner_a
	var b: Vector3i = corner_b
	var lo := Vector3i(mini(a.x, b.x), mini(a.y, b.y), mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x), maxi(top, maxi(a.y, b.y)), maxi(a.z, b.z))
	return [lo, hi]


func key(e: InputEvent) -> bool:
	if e is InputEventMouseButton:
		var bi: int = (e as InputEventMouseButton).button_index
		if bi != MOUSE_BUTTON_WHEEL_UP and bi != MOUSE_BUTTON_WHEEL_DOWN:
			return false
		var up := bi == MOUSE_BUTTON_WHEEL_UP
		if current < 0 and corner_b != null:
			var floor_y: int = mini((corner_a as Vector3i).y, (corner_b as Vector3i).y)
			top = clampi(top + (1 if up else -1), floor_y, floor_y + StampFile.SIDE_MAX - 1)
		elif not stamps.is_empty():
			current = posmod(current + (-1 if up else 1), stamps.size())
		_checked = ""
		return true
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return false
	var code: int = k.physical_keycode
	note = ""
	if code == KEY_0:
		current = -1
		corner_a = null
		corner_b = null
	elif code >= KEY_1 and code <= KEY_9:
		var ps := pages()
		var items: Array = ps[shown()] if not ps.is_empty() else []
		if code - KEY_1 < items.size():
			current = items[code - KEY_1]
	elif code == KEY_TAB:
		var ps := pages()
		if not ps.is_empty():
			page = posmod(shown() + (-1 if k.shift_pressed else 1), ps.size())
			current = (ps[page] as Array)[0]
	elif code == KEY_R:
		turn = (turn + 1) % 4
	elif code == KEY_G:
		ask_name()
	elif code == KEY_X:
		StampCode.export_current(self)
	elif code == KEY_I:
		StampCode.import_inbox(self)
		refresh()
	elif code == KEY_C and k.ctrl_pressed:
		StampCode.copy(self)
	elif code == KEY_V and k.ctrl_pressed:
		StampCode.paste(self)
	else:
		return false
	_checked = ""
	return true


# ------------------------------------------------------------------ saving, sharing
## G: the name field opens with the next free default name ("Stamp N"), or the hotbar says why nothing can be saved.
func ask_name() -> void:
	if box().is_empty() or stamps_dir() == "":
		save_box()                      # says why: no corners, or no Home file here
		return
	if name_bar == null or not is_instance_valid(name_bar):
		name_bar = Bar.new()
		name_bar.name = "StampName"
		host.add_child(name_bar)
		name_bar.submitted.connect(_on_named)
		name_bar.cancelled.connect(func() -> void:
			name_bar.close()
			_latched = true
			note = "not saved")
	var s: Vector3i = box()[1] - box()[0] + Vector3i.ONE
	name_bar.open("Name the stamp (box %d x %d x %d)   Enter save   Esc cancel" % [s.x, s.y, s.z],
		StampFile.next_name(stamps_dir()), StampFile.NAME_MAX, "a name for this stamp")


func _on_named(text: String) -> void:
	name_bar.close()
	_latched = true
	var n := text.replace("\n", " ").strip_edges()
	save_box(n if n != "" else StampFile.next_name(stamps_dir()))


## Saves the selection box as a new stamp ("Stamp N"). Returns "" or why not.
func save_box(name := "") -> String:
	var b := box()
	var dir := stamps_dir()
	if b.is_empty():
		reason = "choose two corners first"
	elif dir == "":
		reason = "not saved (no Home file here)"
	else:
		var r: Dictionary = StampFile.from_region(host.build, b[0], b[1], name if name != "" else StampFile.next_name(dir))
		if not bool(r.ok):
			reason = str(r.reason)
		else:
			var w: Dictionary = StampFile.save(dir, r.stamp)
			reason = "" if bool(w.ok) else str(w.reason)
			if reason == "":
				refresh()
				for i: int in stamps.size():
					if str(stamps[i].path) == str(w.path):
						current = i
				note = "saved %s%s" % [str(r.stamp.name), "" if int(r.left_out) == 0 else ", %d pieces reach out of the box: left out" % int(r.left_out)]
				corner_a = null
				corner_b = null
				print(JSON.stringify({"schema": "tl.view/1", "kind": "build_stamp", "saved": str(w.path), "frame": host.frames}, "", false))
	return reason


func export_current() -> String:
	return StampCode.export_current(self)


func import_inbox() -> int:
	return StampCode.import_inbox(self)


## "" or the condition of the first locked part or material stamp `d` holds.
func locked_in(d: Dictionary) -> String:
	if StampCode.shipped_lock(self, d) != "":           # WP-08-09: a shipped stamp a rule grants
		return StampCode.shipped_lock(self, d)
	for p: Dictionary in d.get("pieces", []):
		var why: String = unlocks.locked("parts", str(p.part))
		if why != "":
			return "%s is locked: %s" % [str(p.part).replace("_", " "), why]
	var seen := {}
	for b: Array in d.get("blocks", []):
		var m := Blocks.mat_of(int(b[3]))
		if not seen.has(m):
			seen[m] = true
			var why: String = unlocks.locked("mats", m)
			if why != "":
				return "%s is locked: %s" % [Blocks.mat_key(m), why]
	return ""


# ------------------------------------------------------------------ the cursor
## Where the stamp's turned box goes for an aim at `cell`: centred on it in x and z, its floor on the cell's y.
func anchor_for(cell: Vector3i) -> Vector3i:
	var s := StampFile.turned_size(Vector3i(int(stamp().size[0]), int(stamp().size[1]), int(stamp().size[2])), turn)
	return cell - Vector3i(s.x / 2, 0, s.z / 2)


## M6: blocks, pieces, zones and rules, the zones and rules with the Home's next free ids. WP-08-05: built once per
## (stamp, turn, cell, next ids) and kept while the cursor rests (`ops_builds` counts the builds); callers that apply
## or dry-run the list take a copy.
func ops_at(cell: Vector3i) -> Array:
	var d := stamp()
	var rl: RefCounted = host.build.layer("rules") if d.has("zones") or d.has("rules") else null
	var k := "%d|%d|%s|%s" % [turn, current, str(cell), "%d,%d" % [rl.next_zone_id(), rl.next_rule_id()] if rl != null else ""]
	if k != _ops_key or not is_same(d, _ops_of):
		_ops_key = k
		_ops_of = d
		_ops = StampFile.placed_ops(host.build, d, anchor_for(cell), turn).ops
		ops_builds += 1
	return _ops


func _corner_of(h: Dictionary) -> Vector3i:
	return h.remove if bool(h.get("block", false)) and h.remove != HomeBuild.NO_CELL else h.place


func aim(h: Dictionary, _mode: Dictionary) -> void:
	if h.is_empty():
		_hide()
		if current >= 0:
			reason = ""                 # M6: an aim's refusal is not kept once the cursor leaves the ground
			_checked = ""
		return
	if current < 0:
		_show_box(h)
		return
	var cell: Vector3i = h.place
	if _aim_cell != cell:
		_aim_cell = cell
		_steady = 0
	_steady += 1
	_draw_stamp()
	var at := anchor_for(cell)
	(preview as Node3D).position = Vector3(at)
	var items := []
	for op: Dictionary in ops_at(cell):
		if op.op == "put":
			var fp: Array = host.build.layer("pieces").footprint_of(op)
			if not fp.is_empty():
				items.append([fp[3], fp[2]])
	var k := "%s|%d|%s" % [str(stamps[current].slug), turn, str(cell)]
	if _steady >= STEADY and _checked != k:
		_checked = k
		reason = check_at(cell)
	elif _checked != k:
		reason = ""
	pghost.show_pieces(items, reason != "", k + reason)
	_redden(reason != "")
	box_ghost.visible = false


## F2 (playtest #7: "the refused ghost is cyan"): the stamp's block ghost turns red while it would be refused, and
## holo again when it fits. Red is the style's own material for its palette's `hazard_red` (the glass look, alpha
## blended, its opacity raised in a private copy): the holo look in red is added light and hardly shows on sunlit
## grass (seen in the window, 27 Nov).
func _redden(bad: bool) -> void:
	var k := "%s|%s" % [_drawn, str(bad)]
	if k == _reddened or preview == null or not is_instance_valid(preview):
		return
	_reddened = k
	if bad and _red == null:
		_red = TLStyle.material_instance("hazard_red")
		if _red is ShaderMaterial and not TLStyle.headless():
			(_red as ShaderMaterial).set_shader_parameter(&"base_a", 0.42)
			(_red as ShaderMaterial).set_shader_parameter(&"fres_a", 0.3)
	var stack: Array = [preview.get_node_or_null(^"Added")]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == null:
			continue
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).material_override = _red if bad else null
		stack.append_array(n.get_children())
	red_ghost = bad


## "" or why the current stamp may not be placed at `cell` now: a lock, or the dry run's first refusal.
func check_at(cell: Vector3i) -> String:
	var why := locked_in(stamp())
	if why != "":
		return why
	var r: Dictionary = host.build.preview(ops_at(cell).duplicate(true))
	StampCode.zone_ghost(self, r)
	return "" if bool(r.ok) else "%d of %d refused: %s" % [(r.refused as Array).size(), (r.refused as Array).size() + int(r.applied), str(r.reason)]


func _draw_stamp() -> void:
	_nodes()
	var k := "%s|%d" % [str(stamps[current].slug), turn]
	if _drawn == k:
		preview.visible = true
		return
	_drawn = k
	_reddened = ""                      # F2: new meshes: `_redden` paints them again
	var store: RefCounted = Blocks.new(16)
	store.cap_chunk = 1 << 30
	store.cap_home = 1 << 30
	for op: Dictionary in StampFile.ops(stamp(), Vector3i.ZERO, turn):
		if op.op == "place":
			store.put(Vector3i(int(op.at[0]), int(op.at[1]), int(op.at[2])), Blocks.code(int(op.shape), int(op.mat), int(op.rot), bool(op.get("flip", false))))
	store.dirty.clear()
	preview.show_stores(store, null)
	preview.visible = true


func _show_box(h: Dictionary) -> void:
	_nodes()
	preview.visible = false
	pghost.hide_ghost()
	var a: Variant = corner_a
	var b: Variant = corner_b if corner_b != null else (_corner_of(h) if corner_a != null else null)
	if a == null:
		var c := _corner_of(h)
		_box_mesh(c, c)
		return
	var lo := Vector3i(mini(a.x, b.x), mini(a.y, b.y), mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x), maxi(a.y, b.y), maxi(a.z, b.z))
	if corner_b != null:
		hi.y = maxi(hi.y, top)
	_box_mesh(lo, hi)


## The selection's outline: a thin frame along the box's 12 edges in the style's holo look (zone_draw.gd's frame).
func _box_mesh(lo: Vector3i, hi: Vector3i) -> void:
	box_ghost.mesh = ZoneDraw.frame_mesh(lo, hi)
	box_ghost.visible = true


func _nodes() -> void:
	if preview == null or not is_instance_valid(preview):
		preview = PreviewMesh.new()
		host.add_child(preview)
		pghost = PieceGhost.new()
		host.add_child(pghost)
		box_ghost = MeshInstance3D.new()
		box_ghost.name = "StampBox"
		box_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box_ghost.material_override = TLStyle.material("holo")
		host.add_child(box_ghost)


func _hide() -> void:
	if preview != null and is_instance_valid(preview):
		preview.visible = false
		pghost.hide_ghost()
		box_ghost.visible = false
	if zghost != null and is_instance_valid(zghost):
		zghost.visible = false


func ghost_state() -> Dictionary:
	return {}


# ------------------------------------------------------------------ edits
func press(button: int, _mods: Dictionary) -> bool:
	var h: Dictionary = host.hit
	if button != MOUSE_BUTTON_LEFT or h.is_empty():
		return false
	if current < 0:
		var c := _corner_of(h)
		if corner_a == null or corner_b != null:
			corner_a = c
			corner_b = null
		else:
			corner_b = c
			top = _auto_top(corner_a, corner_b)
		return false
	place_at(h.place)
	return false


## Places the current stamp aimed at `cell` as one batch. Returns "" or why nothing was placed.
func place_at(cell: Vector3i) -> String:
	reason = check_at(cell)
	if reason != "":
		return reason
	var ops := ops_at(cell).duplicate(true)
	var clash := StampCode.run_clash(host.build, ops)
	if clash != "":                     # R5: the Home has a run of this name: ask once
		_placing = {"ops": ops, "run": clash, "cell": cell}
		StampCode.ask_run(self, clash)
		return "asked"
	return _put(ops, cell)


func _put(ops: Array, cell: Vector3i) -> String:
	var r: Dictionary = host.build.apply(ops)
	reason = "" if bool(r.ok) else str(r.reason)
	_checked = ""
	_ops_key = ""                       # the Home changed: the next aim builds the list again
	if host.scripted():
		print(JSON.stringify({"schema": "tl.view/1", "kind": "build_edit", "frame": host.frames, "op": "stamp %s" % str(stamps[current].slug),
			"at": str(cell), "ok": bool(r.ok), "applied": int(r.applied), "reason": str(r.reason)}, "", false))
	return reason


## The highest cell with a block or a piece over the box's columns (at most SCAN_UP above its floor), or the corners'.
func _auto_top(a: Vector3i, b: Vector3i) -> int:
	var lo := Vector3i(mini(a.x, b.x), mini(a.y, b.y), mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x), lo.y + SCAN_UP, maxi(a.z, b.z))
	var t := maxi(a.y, b.y)
	var reg: Dictionary = host.build.read_region(lo, hi)
	for blk: Array in reg.get("blocks", []):
		t = maxi(t, int(blk[1]))
	var layer: RefCounted = host.build.layer("pieces")
	for p: Dictionary in reg.get("pieces", []):
		t = maxi(t, int((layer.pieces[Vector3i(int(p.at[0]), int(p.at[1]), int(p.at[2]))] as Dictionary).hi.y))
	for z: Dictionary in reg.get("zones", []):        # M6: a zone (a finish flag on a tower) raises the top too
		if int(z.box[0][1]) >= lo.y:
			t = maxi(t, mini(int(z.box[1][1]), hi.y))
	return t


func drag(_h: Dictionary) -> void:
	pass


func release(_button: int) -> void:
	pass


func dragging() -> bool:
	return false


func tick(_frame: int) -> void:
	var bar: CanvasLayer = run_bar if run_bar != null and run_bar.is_open() else name_bar
	if naming() and not (bar.line as LineEdit).has_focus():
		(bar.line as LineEdit).grab_focus()     # a click in the world took the keyboard from the field: give it back
	if _latched and NAME_KEYS.all(func(k: int) -> bool: return not Input.is_physical_key_pressed(k)):
		_latched = false
	if preview != null and is_instance_valid(preview) and (not bool(host.get("active")) or host.call("tool") != self or bool(host.get("looking"))):
		_hide()
	if card == null or not is_instance_valid(card):
		card = RulesCard.new()
		host.add_child(card)
	var d: Dictionary = stamp() if bool(host.get("active")) and host.call("tool") == self and not bool(host.get("looking")) else {}
	if not is_same(d, _card_of):
		_card_of = d
		card.show_card(StampCard.card_of(d))
