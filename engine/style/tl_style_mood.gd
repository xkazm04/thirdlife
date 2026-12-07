class_name TLStyleMood
extends RefCounted
## The light a game is played in (WP-02-03, night of 5 Dec 2026): one call a pack makes at its frame 0 to choose the
## time of day, how strongly its lamps burn, whether cloud shadows drift over it and how far the sun's shadows reach,
## all from the loaded style (its `day` section, style/day/style_day.gd). No new shader, no new global, no style file
## change: the values the Home's clock writes, written once.
##
##   TLStyleMood.apply(ctx.root, "dusk", {"clouds": 0.0, "reach": 120.0})
##   TLStyleMood.clock(ctx.root, 0.68, {"clouds": 0.0})       # 0..1 of a day; 0.5 = the style's own look
##   TLStyleMood.clear(ctx.root)                               # the style's own sun, globals and lamps back
##
## Moods: noon (t 0.5), dawn (0.25), dusk (0.75), night (0.0) and hall (TLStyleHall.apply with opt.hall; clouds 0).
## Options (unknown keys are errors: the call returns false): `clouds` 0..1 (the cel cloud shadows' strength, g_cel6.x),
## `lamps` 0..3 (the lamp factor k below, in place of the look's), `reach` 40..500 m (the sun's shadow distance),
## `plum` 0..1 (the grade's plum wash), `hall` (a dictionary for TLStyleHall.apply; mood hall only).
## Lamps: every Light3D under `anchor` keeps its first energy (meta tl_mood_e0) and burns at e0 x k, k = 1 + the look's
## `lamps` (noon 1.0, dawn 1.25, dusk 1.7, night 2.4 with style_crisp.json).
## Headless or without an installed style rig: the name is recorded for asked() and the call returns false. A style
## without a `day` section: noon and hall work, the others return false. A rig with meta tl_style_shared (a world that
## holds several games) refuses: false, and anchor gets meta tl_mood_asked = the name.
## Whole-process, like TLStyleHall: meant for a game alone (a dungeon, `tl play`, a capture).

const Day: GDScript = preload("res://style/day/style_day.gd")
const Cel: GDScript = preload("res://style/cel/cel_surfaces.gd")
const PHASE_T: Dictionary = {"night": 0.0, "dawn": 0.25, "noon": 0.5, "dusk": 0.75, "hall": 0.5}
const OPTIONS: Dictionary = {"clouds": [0.0, 1.0], "lamps": [0.0, 3.0], "reach": [40.0, 500.0], "plum": [0.0, 1.0], "hall": []}

static var _asked: String = ""
static var _lit: Array = []        # lights whose energy a mood changed (restored by clear)
static var _hall: bool = false     # the last mood applied was the hall (clear goes through TLStyleHall.clear)


static func names() -> PackedStringArray:
	return PackedStringArray(["noon", "dawn", "dusk", "night", "hall"])


## The last mood ("dusk", "clock:0.68") asked in this process, "" = none.
static func asked() -> String:
	return _asked


## Pure: what a mood or a clock value and its options come to. {t, clouds, lamps_k, reach, plum, errors}; a value the
## options leave out is -1 (the style's own), except lamps_k (from the look at t).
static func plan(mood_or_t: Variant, opt: Dictionary = {}) -> Dictionary:
	var errors: PackedStringArray = []
	var t: float = 0.5
	var mood: String = ""
	if mood_or_t is String or mood_or_t is StringName:
		mood = String(mood_or_t)
		if not PHASE_T.has(mood):
			errors.append("unknown mood '%s' (known: %s)" % [mood, ", ".join(names())])
		else:
			t = PHASE_T[mood]
	elif mood_or_t is float or mood_or_t is int:
		t = fposmod(float(mood_or_t), 1.0)
	else:
		errors.append("a mood is a name or a clock value 0..1")
	for k: String in opt:
		if not OPTIONS.has(k):
			errors.append("unknown option '%s' (known: %s)" % [k, ", ".join(PackedStringArray(OPTIONS.keys()))])
		elif k == "hall":
			if not opt[k] is Dictionary:
				errors.append("option 'hall' is a dictionary of TLStyleHall options")
			elif mood != "hall":
				errors.append("option 'hall' needs the mood hall")
		elif not (opt[k] is float or opt[k] is int):
			errors.append("option '%s' is a number" % k)
		elif float(opt[k]) < float(OPTIONS[k][0]) or float(opt[k]) > float(OPTIONS[k][1]):
			errors.append("option '%s' = %s is outside %s..%s" % [k, str(opt[k]), str(OPTIONS[k][0]), str(OPTIONS[k][1])])
	var lamps_k: float = 1.0
	if errors.is_empty() and mood != "hall":
		lamps_k = 1.0 + float(Day.look(TLStyle.data, t).get("lamps", 0.0)) if _has_day() or t == 0.5 else 1.0
	if opt.has("lamps") and errors.is_empty():
		lamps_k = float(opt["lamps"])
	var clouds: float = float(opt.get("clouds", 0.0 if mood == "hall" else -1.0)) if errors.is_empty() else -1.0
	return {"t": t, "clouds": clouds, "lamps_k": lamps_k, "reach": float(opt.get("reach", -1.0)) if errors.is_empty() else -1.0,
		"plum": float(opt.get("plum", -1.0)) if errors.is_empty() else -1.0, "errors": errors}


static func apply(anchor: Node, mood: String, opt: Dictionary = {}) -> bool:
	return _go(anchor, mood, mood, opt)


static func clock(anchor: Node, t: float, opt: Dictionary = {}) -> bool:
	return _go(anchor, "clock:%.2f" % t, t, opt)


static func _has_day() -> bool:
	return Day.has_day()


static func _go(anchor: Node, label: String, what: Variant, opt: Dictionary) -> bool:
	var p: Dictionary = plan(what, opt)
	if not (p["errors"] as PackedStringArray).is_empty():
		push_error("TLStyleMood: " + "; ".join(p["errors"]))
		return false
	_asked = label
	if TLStyle.headless() or anchor == null or not anchor.is_inside_tree():
		return false
	var rig: Node = anchor.get_tree().root.find_child(TLStyle.RIG_NODE, true, false)
	if rig == null:
		return false
	if rig.has_meta(&"tl_style_shared"):
		anchor.set_meta(&"tl_mood_asked", label)
		return false
	var hall: bool = what is String and String(what) == "hall"
	if hall:
		if not TLStyleHall.apply(anchor, opt.get("hall", {})):
			return false
		_hall = true
	elif float(p["t"]) != 0.5:
		if not _has_day():
			push_warning("TLStyleMood: the style '%s' has no day section; only noon and hall" % TLStyle.style_name)
			return false
		Day.apply_day(anchor, Day.day_look(float(p["t"])))
	else:
		Day.apply_day(anchor, Day.day_look(0.5))
	if float(p["clouds"]) >= 0.0:
		var g: Vector4 = Cel.globals(TLStyle.data)["g_cel6"]
		TLStyle._g("g_cel6", Vector4(float(p["clouds"]), g.y, g.z, g.w))
	var sun: DirectionalLight3D = rig.get_node_or_null("Sun") as DirectionalLight3D
	if sun != null and float(p["reach"]) > 0.0:
		sun.directional_shadow_max_distance = float(p["reach"])
	if float(p["plum"]) >= 0.0:
		var grade: Node = rig.get_node_or_null("Grade/Rect")
		if grade is CanvasItem and (grade as CanvasItem).material is ShaderMaterial:
			((grade as CanvasItem).material as ShaderMaterial).set_shader_parameter(&"plum_density", float(p["plum"]))
	_lamps(anchor, float(p["lamps_k"]))
	return true


static func _lamps(anchor: Node, k: float) -> void:
	for n: Node in anchor.find_children("*", "Light3D", true, false):
		if not n.has_meta(&"tl_mood_e0"):
			n.set_meta(&"tl_mood_e0", (n as Light3D).light_energy)
			_lit.append(weakref(n))
		(n as Light3D).light_energy = float(n.get_meta(&"tl_mood_e0")) * k


## The style's own sun, fog, globals and grade back (TLStyle.install again), and every lamp at its first energy.
static func clear(anchor: Node) -> void:
	_asked = ""
	for w: WeakRef in _lit:
		var n: Object = w.get_ref()
		if n is Light3D and is_instance_valid(n):
			(n as Light3D).light_energy = float((n as Light3D).get_meta(&"tl_mood_e0"))
			(n as Light3D).remove_meta(&"tl_mood_e0")
	_lit = []
	if TLStyle.headless() or anchor == null or not anchor.is_inside_tree():
		return
	var rig: Node = anchor.get_tree().root.find_child(TLStyle.RIG_NODE, true, false)
	if rig == null or rig.get_parent() == null:
		return
	if _hall:
		_hall = false
		TLStyleHall.clear(anchor)            # its own sun, fog, grade and ink back (an install), then the globals below
	TLStyle._register_globals()
	TLStyle.install(rig.get_parent())
