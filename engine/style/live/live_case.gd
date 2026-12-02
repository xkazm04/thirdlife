extends SceneTree
## Live style (challenge-2026-12-01 style-B), headless with the look forced on (TLStyle.set_headless(false), the dummy
## renderer); block engine/tools/selftest.d/616-style-live.sh. The watcher is style/live/style_watch.gd, polled by
## frame number here (the node itself counts its own physics frames).
##   style.live.apply    TL_STYLE_LIVE=1: install adds the watcher; sun.energy 0.9 saved -> applied within 30 frames
##   style.live.refuse   an unknown section saved -> refused, the look kept, the notice names the file and 'refused'
##   style.live.clamp    sun.elev 500 saved -> applied at 80 with one clamp note (a note, not a refusal)
##   style.live.palette  two palette keys swapped -> refused (a mesh stores the palette column), the look kept
##   style.live.poll     300 frames, no edit: read 10 times, no reload; a refused edit, then a valid one applies; the
##                       watcher reads no file time and no clock
##   style.live.off      GUARD: TL_STYLE_LIVE unset -> the rig's children as before; headless with it set -> no watcher
##   style.live.hall     a hall (TLStyleHall + TLStyleArena.post) applied, a live sun.energy edit: applied, and the
##                       hall's roof sun, closed fog and post values are in place afterwards
## One line per case: STYLELIVE <name> ok|failed <detail>.

const WATCH_PATH := "res://style/live/style_watch.gd"
const CRISP := "res://style/style_crisp.json"
const LIVE := "user://live/style_live.json"
## the TLStyleRig children of a crisp install on BASE c634e2f7 (install's ink and grade on)
const RIG_CHILDREN: PackedStringArray = ["Sun", "WorldEnvironment", "InkPost", "Grade"]
var _watch: GDScript = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_watch = load(WATCH_PATH) if ResourceLoader.exists(WATCH_PATH) else null
	_say("apply", _apply())
	_say("refuse", _refuse())
	_say("clamp", _clamp())
	_say("palette", _palette())
	_say("poll", _poll())
	_say("off", _off())
	_say("hall", _hall())
	OS.set_environment("TL_STYLE_LIVE", "")
	quit(0)


func _say(name: String, why: String) -> void:
	print("STYLELIVE %s %s" % [name, "ok" if why.begins_with("+") else "failed"], " ", why.trim_prefix("+"))


func _crisp() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CRISP))


func _write(d: Variant) -> void:
	DirAccess.make_dir_recursive_absolute("user://live")
	var f := FileAccess.open(LIVE, FileAccess.WRITE)
	f.store_string(d if d is String else JSON.stringify(d, "\t", false))   # keep key order (the default sorts: a palette moved)
	f.close()


## A fresh live file (a byte copy of crisp), loaded with load_style, installed under a new host with TL_STYLE_LIVE=1;
## returns [host, watcher] (watcher null when there is none).
func _fresh() -> Array:
	TLStyle.set_headless(false)
	_write(FileAccess.get_file_as_string(CRISP))
	var notes := TLStyle.load_style(LIVE)
	assert(notes.is_empty(), "crisp copy: %s" % "; ".join(notes))
	var host := Node3D.new()
	root.add_child(host)
	OS.set_environment("TL_STYLE_LIVE", "1")
	TLStyle.install(host)
	return [host, host.get_node_or_null("TLStyleRig/StyleWatch")]


func _done(h: Array) -> void:
	OS.set_environment("TL_STYLE_LIVE", "")
	(h[0] as Node).free()


func _step(w: Node, from: int, to: int) -> void:
	for f: int in range(from, to + 1):
		w.call("poll", f)


func _energy() -> float:
	return float((TLStyle.data["sun"] as Dictionary)["energy"])


func _with(sec: String, key: String, v: Variant) -> Dictionary:
	var d := _crisp()
	d[sec][key] = v
	return d


func _apply() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var w: Node = h[1]
	if w == null:
		_done(h)
		return "TL_STYLE_LIVE=1: install added no TLStyleRig/StyleWatch"
	_write(_with("sun", "energy", 0.9))
	_step(w, 1, 29)
	var early: float = _energy()
	_step(w, 30, 30)
	var why := ""
	if is_equal_approx(early, 0.9):
		why = "applied before frame 30"
	elif not is_equal_approx(_energy(), 0.9):
		why = "sun.energy %s after 30 frames, want 0.9 (refusals %s: %s)" % [_energy(), w.get("refusals"), w.get("last_messages")]
	elif int(w.get("reloads")) != 1 or not (w.get("last_messages") as PackedStringArray).is_empty():
		why = "reloads %s messages %s" % [w.get("reloads"), w.get("last_messages")]
	var note: String = w.call("notice_text")
	_done(h)
	return why if why != "" else "+energy 1.17 -> 0.9 at frame 30, reloads 1, notice '%s'" % note


func _refuse() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var w: Node = h[1]
	_write(_with("sun", "energy", 0.9))
	_step(w, 1, 30)
	var d := _with("sun", "energy", 0.5)
	d["bogus"] = {"x": 1}
	_write(d)
	_step(w, 31, 60)
	var msgs: PackedStringArray = w.get("last_messages")
	var note: String = w.call("notice_text")
	var why := ""
	if not is_equal_approx(_energy(), 0.9):
		why = "data moved: energy %s" % _energy()
	elif int(w.get("refusals")) != 1:
		why = "refusals %s" % w.get("refusals")
	elif not "\n".join(msgs).contains("unknown section 'bogus'"):
		why = "messages %s" % msgs
	elif not note.begins_with("style_live.json refused"):
		why = "notice '%s'" % note
	_done(h)
	return why if why != "" else "+kept 0.9, notice '%s'" % note.left(70)


func _clamp() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var w: Node = h[1]
	_write(_with("sun", "elev", 500.0))
	_step(w, 1, 30)
	var msgs: PackedStringArray = w.get("last_messages")
	var note: String = w.call("notice_text")
	var elev := float((TLStyle.data["sun"] as Dictionary)["elev"])
	var why := ""
	if not is_equal_approx(elev, 80.0) or int(w.get("reloads")) != 1:
		why = "elev %s reloads %s" % [elev, w.get("reloads")]
	elif msgs.size() != 1 or not msgs[0].begins_with("clamped: sun.elev"):
		why = "messages %s" % msgs
	elif not note.begins_with("style_live.json applied") or not note.contains("1 clamp note") or note.contains("refused"):
		why = "notice '%s'" % note
	_done(h)
	return why if why != "" else "+elev 80, notice '%s'" % note


func _palette() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var w: Node = h[1]
	var before: Dictionary = TLStyle.data
	var d := _crisp()
	var pal: Dictionary = d["palette"]
	var keys: Array = pal.keys()
	var swapped: Dictionary = {}
	for i: int in keys.size():
		var k: String = keys[1 if i == 2 else (2 if i == 1 else i)]
		swapped[k] = pal[k]
	d["palette"] = swapped
	_write(d)
	_step(w, 1, 30)
	var msgs: PackedStringArray = w.get("last_messages")
	var why := ""
	if not is_same(TLStyle.data, before):
		why = "data replaced"
	elif int(w.get("refusals")) != 1 or int(w.get("reloads")) != 0:
		why = "refusals %s reloads %s" % [w.get("refusals"), w.get("reloads")]
	elif not "\n".join(msgs).contains("palette order changed: restart to rebuild meshes"):
		why = "messages %s" % msgs
	_done(h)
	return why if why != "" else "+%s <-> %s refused" % [keys[1], keys[2]]


func _poll() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var w: Node = h[1]
	_step(w, 1, 300)
	var why := ""
	if int(w.get("reloads")) != 0 or int(w.get("reads")) != 10:
		why = "no edit: reloads %s reads %s (want 0, 10)" % [w.get("reloads"), w.get("reads")]
	if why == "":
		var d := _crisp()
		d["bogus"] = {}
		_write(d)
		_step(w, 301, 330)
		_write(_with("sun", "energy", 0.8))
		_step(w, 331, 360)
		if int(w.get("refusals")) != 1 or int(w.get("reloads")) != 1 or not is_equal_approx(_energy(), 0.8):
			why = "refused then valid: refusals %s reloads %s energy %s" % [w.get("refusals"), w.get("reloads"), _energy()]
	_done(h)
	if why == "":
		var src := FileAccess.get_file_as_string(WATCH_PATH)
		for bad: String in ["get_modified_time", "Time.", "get_ticks"]:
			if src.contains(bad):
				why = "the watcher reads '%s' (content digest by frame only)" % bad
	return why if why != "" else "+10 reads in 300 frames, refused then applied"


func _off() -> String:
	TLStyle.set_headless(false)
	TLStyle.load_style(CRISP)
	OS.set_environment("TL_STYLE_LIVE", "")
	var host := Node3D.new()
	root.add_child(host)
	TLStyle.install(host)
	var names := PackedStringArray()
	for c: Node in host.get_node("TLStyleRig").get_children():
		names.append(String(c.name))
	host.free()
	if names != RIG_CHILDREN:
		return "unset: rig children %s, want %s" % [names, RIG_CHILDREN]
	OS.set_environment("TL_STYLE_LIVE", "1")
	TLStyle.set_headless(true)
	var h2 := Node3D.new()
	root.add_child(h2)
	TLStyle.install(h2)
	var n2 := h2.get_node("TLStyleRig").get_child_count()
	h2.free()
	OS.set_environment("TL_STYLE_LIVE", "")
	TLStyle.set_headless(false)
	if n2 != 0:
		return "headless with TL_STYLE_LIVE=1: %d rig children" % n2
	return "+unset: %s; headless: no watcher" % ", ".join(names)


func _hall() -> String:
	if _watch == null:
		return "no watcher (%s)" % WATCH_PATH
	var h := _fresh()
	var host: Node3D = h[0]
	var w: Node = h[1]
	if not TLStyleHall.apply(host, {"color": "#b8a8b4", "energy": 1.0}) or not TLStyleArena.post(host, {"grade": {"sat": 0.9}}):
		_done(h)
		return "the hall did not apply"
	var rig: Node = host.get_node("TLStyleRig")
	var sun: DirectionalLight3D = rig.get_node("Sun")
	var grade := (rig.get_node("Grade/Rect") as ColorRect).material as ShaderMaterial
	var ink := (rig.get_node("InkPost") as MeshInstance3D).material_override as ShaderMaterial
	_write(_with("sun", "energy", 0.9))
	_step(w, 1, 30)
	var why := ""
	var env: Environment = (rig.get_node("WorldEnvironment") as WorldEnvironment).environment
	if not is_equal_approx(_energy(), 0.9) or int(w.get("reloads")) != 1:
		why = "the edit did not apply: energy %s reloads %s" % [_energy(), w.get("reloads")]
	elif not is_equal_approx(sun.rotation_degrees.x, -90.0):
		why = "the hall's roof sun is gone: sun pitch %s (want -90)" % sun.rotation_degrees.x
	elif env.fog_enabled:
		why = "the hall's fog-off is gone"
	elif not is_equal_approx(float(grade.get_shader_parameter("sat")), 0.9) or not is_equal_approx(float(grade.get_shader_parameter("plum_density")), 0.0):
		why = "the hall's grade is gone: sat %s plum %s" % [grade.get_shader_parameter("sat"), grade.get_shader_parameter("plum_density")]
	elif not is_equal_approx(float(ink.get_shader_parameter("fade_far")), 16.0):
		why = "the hall's ink is gone: fade_far %s" % ink.get_shader_parameter("fade_far")
	TLStyleHall.clear(host)
	_done(h)
	return why if why != "" else "+energy 0.9; roof sun, fog off, grade sat 0.9, ink fade_far 16 kept"
