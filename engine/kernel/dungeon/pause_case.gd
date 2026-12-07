extends SceneTree
## WP-10-04 (night of 5 Dec 2026): the dungeon frame's pause card with the keys, the level and Restart, headless.
##   godot --headless --fixed-fps 60 --path engine --script res://kernel/dungeon/pause_case.gd
## Two throwaway packs are written under user://tl_pause_case: `levels` declares `go` on Space and the key-less `lvl_a`,
## `lvl_b`, calls hud.set_controls([[&"go", "go"]]) and ctx.offer_levels([["EASY", &"lvl_a"], ["HARD", &"lvl_b"]], 1), and
## sets a meta when a level action is pressed; `plain` calls neither. The prefs file is TL_DUNGEON_PREFS in the same
## folder. kernel/dungeon/dungeon.gd is driven as the probe of selftest 830 drives it (keys into its _input). One line per
## case, then `[pause_case] n passed, m failed`:
##   dungeon.pause_menu.card        rows Resume, Restart, Level, Controls, Leave; the cap reads "Space"; `plain`: no Level
##                                  row and no Controls block
##   dungeon.pause_menu.bindings    `go` declared again on Enter: the card and controls() say "Enter"
##   dungeon.pause_menu.level       Down, Down, Right, Enter: left("restart"), the result names lvl_b, the prefs file holds
##                                  it; a reopen with that start tap sets the meta within 3 frames
##   dungeon.pause_menu.first_play  no prefs: the meta is lvl_a although the pack said 1; with the stored pick: lvl_b
##   dungeon.pause_menu.counted     a run with `frames` set: no meta, no prefs read or written; its result line holds
##                                  the controls, the levels and the level
##   dungeon.pause_menu.hud_hidden  WP-10-11: the pack's HUD is hidden while the frame's card is up and shown again at Resume

const DUNGEON: String = "res://kernel/dungeon/dungeon.gd"

var passed: int = 0
var failed: int = 0
var tmp: String = ""
var prefs: String = ""

const MAIN_LEVELS: String = """extends Node
var ctx
var hud
const LEVELS: Array = [["EASY", &"lvl_a"], ["HARD", &"lvl_b"]]

func _pack_setup(c) -> void:
	ctx = c
	ctx.input.declare(&"go", [KEY_SPACE])
	ctx.input.declare(&"lvl_a")
	ctx.input.declare(&"lvl_b")
	hud = TLHud.create()
	ctx.root.add_child(hud)
	hud.set_controls([[&"go", "go"]])
	ctx.offer_levels(LEVELS, 1)

func _pack_start() -> void:
	pass

func _pack_tick(_frame: int) -> void:
	for i: int in LEVELS.size():
		if ctx.input.just_pressed(LEVELS[i][1]):
			ctx.root.set_meta(&"lvl", String(LEVELS[i][1]))
			ctx.offer_levels(LEVELS, i)

func _pack_teardown() -> void:
	pass

func _pack_state() -> Dictionary:
	return {}
"""

const MAIN_PLAIN: String = """extends Node
func _pack_setup(_c) -> void:
	pass

func _pack_start() -> void:
	pass

func _pack_tick(_frame: int) -> void:
	pass

func _pack_teardown() -> void:
	pass

func _pack_state() -> Dictionary:
	return {}
"""

const BOT: String = """extends Node
func _bot_setup(_c) -> void:
	pass
func _bot_tick(_f: int) -> void:
	pass
func _bot_done() -> bool:
	return true
func _bot_result() -> Dictionary:
	return {"ok": true, "summary": "idle"}
"""


func _initialize() -> void:
	_run.call_deferred()


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _pack(name_: String, main: String) -> String:
	var dir: String = tmp.path_join(name_)
	_write(dir.path_join("pack.json"), JSON.stringify({"id": "selftest." + name_, "version": "0.1.0", "kernelApi": "1.33",
		"title": "Pause card " + name_, "capabilities": ["ui", "input"], "entry": "scripts/main.gd", "assets": [],
		"tests": ["tests/bot_idle.gd"], "cameras": []}))
	_write(dir.path_join("scripts/main.gd"), main)
	_write(dir.path_join("tests/bot_idle.gd"), BOT)
	return dir


func _verdict(name_: String, why: String, note: String) -> void:
	if why.is_empty():
		passed += 1
		print("PASS %s  (%s)" % [name_, note])
	else:
		failed += 1
		print("FAIL %s: %s" % [name_, why])


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _key(d: Node, code: int) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	d.call("_input", e)


func _open(dir: String, o: Dictionary) -> Node:
	var d: Node = (load(DUNGEON) as GDScript).new()
	root.add_child(d)
	d.left.connect(func(w: String) -> void: d.set_meta(&"why", w))
	o["seed"] = 1
	o["watch"] = false
	await d.call("open", dir, o)
	return d


func _done(d: Node) -> void:
	if is_instance_valid(d):
		if not bool(d.get("finished")):
			d.call("close", "leave")
		d.queue_free()
	await _frames(2)


func _rows(d: Node) -> String:
	var p: Control = d.get("_pause")
	if p == null:
		return "no card"
	var out: PackedStringArray = PackedStringArray()
	for c: Node in p.find_child("Rows", true, false).get_children():
		var n: String = String(c.name)
		if n in ["Resume", "Restart", "Controls", "Leave"]:
			out.append(n)
		elif n == "LevelRow":
			out.append("Level")
	return ",".join(out)


func _cap(d: Node) -> String:
	var g: Node = (d.get("_pause") as Control).find_child("Controls", true, false) if d.get("_pause") != null else null
	return (g.get_child(0) as Label).text if g != null and g.get_child_count() > 0 else "none"


func _level_text(d: Node) -> String:
	var b: Node = (d.get("_pause") as Control).find_child("Level", true, false) if d.get("_pause") != null else null
	return (b as Button).text if b != null else "none"


func _meta(d: Node) -> String:
	var ctx: TLContext = d.get("ctx")
	return str(ctx.root.get_meta(&"lvl", "none")) if ctx != null and ctx.root != null else "no pack"


func _prefs_level() -> String:
	if not FileAccess.file_exists(prefs):
		return "no file"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(prefs))
	return str(((d as Dictionary).get("levels", {}) as Dictionary).get("selftest.levels", "none")) if d is Dictionary else "bad file"


func _no_prefs() -> void:
	if FileAccess.file_exists(prefs):
		DirAccess.remove_absolute(prefs)


func _run() -> void:
	tmp = ProjectSettings.globalize_path("user://tl_pause_case")
	_rm(tmp)
	prefs = tmp.path_join("prefs.json")
	OS.set_environment("TL_DUNGEON_PREFS", prefs)
	var a: String = _pack("levels", MAIN_LEVELS)
	var b: String = _pack("plain", MAIN_PLAIN)

	# card
	_no_prefs()
	var d: Node = await _open(a, {})
	await _frames(5)
	_key(d, KEY_ESCAPE)
	await _frames(2)
	var rows_a: String = _rows(d)
	var cap: String = _cap(d)
	var lvl: String = _level_text(d)
	await _done(d)
	d = await _open(b, {})
	await _frames(5)
	_key(d, KEY_ESCAPE)
	await _frames(2)
	var rows_b: String = _rows(d)
	await _done(d)
	var why: String = ""
	if rows_a != "Resume,Restart,Level,Controls,Leave":
		why = "levels pack rows: " + rows_a
	if cap != "Space":
		why += ("; " if why != "" else "") + "cap: " + cap
	if rows_b != "Resume,Restart,Leave":
		why += ("; " if why != "" else "") + "plain pack rows: " + rows_b
	_verdict("dungeon.pause_menu.card", why, "%s, cap %s, '%s'; plain: %s" % [rows_a, cap, lvl, rows_b])

	# bindings
	d = await _open(a, {})
	await _frames(5)
	(d.get("ctx") as TLContext).input.declare(&"go", [KEY_ENTER])
	_key(d, KEY_ESCAPE)
	await _frames(2)
	cap = _cap(d)
	var live: Array = d.call("controls_now")
	await _done(d)
	why = "" if cap == "Enter" and str(live) == str([["Enter", "go"]]) else "after declaring go on Enter the card says %s, controls() %s" % [cap, str(live)]
	_verdict("dungeon.pause_menu.bindings", why, "card %s, controls() %s" % [cap, str(live)])

	# level
	_no_prefs()
	d = await _open(a, {})
	await _frames(5)
	_key(d, KEY_ESCAPE)
	await _frames(2)
	_key(d, KEY_DOWN)
	_key(d, KEY_DOWN)
	_key(d, KEY_RIGHT)
	var picked: String = _level_text(d)
	_key(d, KEY_ENTER)
	await _frames(2)
	var left_why: String = str(d.get_meta(&"why", "none"))
	var tap: String = str((d.get("result") as Dictionary).get("start_tap", "none"))
	var kept: String = _prefs_level()
	await _done(d)
	d = await _open(a, {"start_tap": tap})
	await _frames(3)
	var again: String = _meta(d)
	var at: int = int(d.get("frame"))
	await _done(d)
	why = ""
	if picked != "Play at HARD":
		why = "after Right the row reads '%s'" % picked
	if left_why != "restart" or tap != "lvl_b":
		why += ("; " if why != "" else "") + "Enter: left(%s), start_tap %s" % [left_why, tap]
	if kept != "lvl_b":
		why += ("; " if why != "" else "") + "prefs: " + kept
	if again != "lvl_b":
		why += ("; " if why != "" else "") + "the reopen's meta: " + again
	_verdict("dungeon.pause_menu.level", why, "'%s', left(%s), start_tap %s, prefs %s, reopened: %s by frame %d" % [picked, left_why, tap, kept, again, at])

	# first_play
	_no_prefs()
	d = await _open(a, {})
	await _frames(3)
	var first: String = _meta(d)
	await _done(d)
	Prefs.set_level("selftest.levels", "lvl_b")
	d = await _open(a, {})
	await _frames(3)
	var stored: String = _meta(d)
	await _done(d)
	why = "" if first == "lvl_a" and stored == "lvl_b" else "no prefs: %s (want lvl_a); stored lvl_b: %s" % [first, stored]
	_verdict("dungeon.pause_menu.first_play", why, "no prefs: %s although the pack said 1; stored pick: %s" % [first, stored])

	# counted
	_no_prefs()
	d = await _open(a, {"frames": 30})
	await _frames(5)
	var c_meta: String = _meta(d)
	await _frames(40)
	var c_why: String = str(d.get_meta(&"why", "none"))
	var res: Dictionary = d.get("result")
	var c_file: bool = FileAccess.file_exists(prefs)
	await _done(d)
	Prefs.set_level("selftest.levels", "lvl_a")
	d = await _open(a, {"frames": 30})
	await _frames(5)
	var c_meta2: String = _meta(d)
	await _frames(40)
	await _done(d)
	why = ""
	if c_meta != "none" or c_meta2 != "none":
		why = "a counted run was tapped: %s / %s" % [c_meta, c_meta2]
	if c_file:
		why += ("; " if why != "" else "") + "a counted run wrote the prefs file"
	if c_why != "frames":
		why += ("; " if why != "" else "") + "it ended with " + c_why
	if str(res.get("controls", [])) != str([["Space", "go"]]) or str(res.get("levels", [])) != str([["EASY", "lvl_a"], ["HARD", "lvl_b"]]) or str(res.get("level", "")) != "HARD":
		why += ("; " if why != "" else "") + "result controls %s levels %s level %s" % [str(res.get("controls")), str(res.get("levels")), str(res.get("level"))]
	_verdict("dungeon.pause_menu.counted", why, "meta %s / %s, prefs written %s, result level %s, controls %s" % [c_meta, c_meta2, str(c_file), str(res.get("level", "")), str(res.get("controls", []))])

	# hud_hidden (WP-10-11)
	d = await _open(a, {})
	await _frames(5)
	var hud: CanvasLayer = (d.get("ctx") as TLContext).huds[0]
	var before: bool = hud.visible
	_key(d, KEY_ESCAPE)
	await _frames(2)
	var under: bool = hud.visible
	_key(d, KEY_ESCAPE)
	await _frames(2)
	var after: bool = hud.visible
	await _done(d)
	why = "" if before and not under and after else "the pack's HUD visible: before %s, under the card %s, after Resume %s" % [str(before), str(under), str(after)]
	_verdict("dungeon.pause_menu.hud_hidden", why, "HUD visible %s -> under the card %s -> after Resume %s" % [str(before), str(under), str(after)])

	_rm(tmp)
	print("[pause_case] %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


const Prefs: GDScript = preload("res://kernel/dungeon/prefs.gd")


func _rm(dir: String) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	for f: String in da.get_files():
		da.remove(f)
	for sub: String in da.get_directories():
		_rm(dir.path_join(sub))
	DirAccess.remove_absolute(dir)
