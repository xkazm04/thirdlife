extends Node
## Live style (challenge-2026-12-01 style-B): with TL_STYLE_LIVE=1 in a windowed run, TLStyle.install adds this node
## ("StyleWatch", a child of the TLStyleRig). Every 30th physics frame it reads the loaded style file (TLStyle.style_path)
## and compares a digest of its content (no file time, no clock). On a change it loads the file through the same strict
## reader as a start does (TLStyle.load_style: an unknown section or key, or a bad value, is refused and the previous look
## stays; an out-of-range number is clamped with a note), installs the look again on the same host and puts back the hall
## overlay a pack applied (TLStyleHall.apply, TLStyleArena.post), and shows on screen what happened for 240 frames.
## A file whose palette keys moved column (reordered or removed) is refused: a mesh stores the palette column of each
## face (STYLE.md), so only a restart rebuilds it. Drawing only: nothing a simulation reads changes.
## poll(frame) is the whole decision and is testable headless (style/live/live_case.gd); the notice is the node's part.

const EVERY: int = 30            # frames between two reads of the file
const NOTICE_FRAMES: int = 240   # how long the on-screen notice stays
const PALETTE_MOVED: String = "palette order changed: restart to rebuild meshes"

var path: String = ""
var reads: int = 0               # file reads by poll (the baseline read at attach is not counted)
var reloads: int = 0             # edits applied
var refusals: int = 0            # edits refused (the previous look stayed)
var last_messages: PackedStringArray = PackedStringArray()
var last_applied: bool = false
var _host: Node = null
var _opt: Dictionary = {}
var _digest: String = ""
var _frame: int = 0
var _notice_left: int = 0
var _layer: CanvasLayer = null


## TLStyle.install calls this on every install: one watcher per rig, following the host, install options and file.
static func attach(rig: Node, host: Node, opt: Dictionary) -> void:
	var w: Node = rig.get_node_or_null("StyleWatch")
	if w == null:
		w = load("res://style/live/style_watch.gd").new()
		w.name = "StyleWatch"
		w.process_mode = Node.PROCESS_MODE_ALWAYS
		rig.add_child(w)
	w.call("follow", host, opt, TLStyle.style_path)


func follow(host: Node, opt: Dictionary, style_path: String) -> void:
	_host = host
	_opt = opt.duplicate()
	if style_path != path:
		path = style_path
		_digest = _read_digest()


func _read_digest() -> String:
	return FileAccess.get_file_as_string(path).md5_text() if path != "" else ""


## One physics frame (counted from 1). Returns true when the file changed and was applied or refused.
func poll(frame: int) -> bool:
	if path == "" or frame % EVERY != 0:
		return false
	if TLStyle.style_path != path:
		follow(_host, _opt, TLStyle.style_path)      # another file was loaded (load_style without install): watch that one
		return false
	reads += 1
	var dg: String = _read_digest()
	if dg == _digest:
		return false
	_digest = dg
	last_messages = _palette_moved()
	if last_messages.is_empty():
		last_messages = TLStyle.load_style(path)
	last_applied = true
	for m: String in last_messages:
		if not m.begins_with("clamped: "):
			last_applied = false
	if not last_applied:
		refusals += 1
		return true
	reloads += 1
	if _host != null and is_instance_valid(_host):
		TLStyle.install(_host, _opt)
		TLStyleHall._reapply(_host)
		TLStyleArena._repost(_host)
	return true


## The palette keys of the loaded look must keep their columns in the new file (keys may be appended).
func _palette_moved() -> PackedStringArray:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("palette") is Dictionary):
		return PackedStringArray()       # load_style says what is wrong with it
	var now: Array = (TLStyle.data.get("palette", {}) as Dictionary).keys()
	var new: Array = ((parsed as Dictionary)["palette"] as Dictionary).keys()
	if new.slice(0, now.size()) != now:
		return PackedStringArray([PALETTE_MOVED])
	return PackedStringArray()


## What the window shows after a change: "<file> applied", "<file> applied (N clamp notes)" or "<file> refused: <why>".
func notice_text() -> String:
	var f: String = path.get_file()
	if not last_applied:
		var errs := PackedStringArray()
		for m: String in last_messages:
			if not m.begins_with("clamped: "):
				errs.append(m)
		return "%s refused: %s (the previous look stays)" % [f, "; ".join(errs)]
	if last_messages.is_empty():
		return "%s applied" % f
	return "%s applied (%d clamp note%s)\n%s" % [f, last_messages.size(), "" if last_messages.size() == 1 else "s", "\n".join(last_messages)]


func _physics_process(_delta: float) -> void:
	_frame += 1
	if poll(_frame):
		_show(notice_text())
	if _notice_left > 0:
		_notice_left -= 1
		if _notice_left == 0 and _layer != null:
			_layer.visible = false


func _show(text: String) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.name = "Notice"
		_layer.layer = 120
		var label := Label.new()
		label.name = "Text"
		label.position = Vector2(16, 16)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 6)
		_layer.add_child(label)
		add_child(_layer)
	var lbl := _layer.get_node("Text") as Label
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(1, 0.55, 0.45) if not last_applied else Color(0.85, 1, 0.8))
	_layer.visible = true
	_notice_left = NOTICE_FRAMES
