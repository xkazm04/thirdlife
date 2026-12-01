class_name TLRigs
extends RefCounted
## Rigs (kernelApi 0.1, contracts/KIT-RIG-STYLE.md): TLRigs.build(family, params) -> Node3D for `biped`, `vehicle`, `bot`.
## A rig is visual only. Every rig node answers: family, metrics(), clips(), play(clip, blend),
## set_locomotion(velocity_local, grounded), set_param(name, value), socket(name), tick(frame).
## TLRigs.spec(family) / TLRigs.validate(family, params) mirror the kit functions (same shapes as TLKit.spec / validate).
## One typed param table per family: FAMILIES (build params) and RUNTIME (runtime-only params), each row marked `when`:
## build (build time only: set_param refuses it), both (built, then changed by set_param) or runtime (set_param; also
## accepted by build as the initial value). TLRigNode.set_param refuses an unknown name, a build-only name, a value of the
## wrong type or outside its enum (TLRigs._param_errors); a number outside its range is stored as given (the rig clamps it).

const BIPED_COLORS: Array = ["skin", "hair", "top", "trim", "legs", "boots", "pack", "strap", "stick"]

## family -> [doc, "", false, {param: [type, default, min, max, doc, when]}]  (the row format of TLKit.PARTS, plus `when`)
const FAMILIES: Dictionary = {
	"biped": ["Standard biped on Godot humanoid bone names, 29 bones. Clips: idle, walk, run, skate, skate_stop, shoot, pass, cheer, fall, carry, work, jump, land, slide, slope_slide, air, fly, hang, mantle, swing; fight: strike, strike_heavy, block, roll, dodge, body_check, cross_check, taunt.", "", false, {
		"seed": ["int", 1, 0, 1000000, "reserved for variation (no effect in v0.1)", "build"], "scale": ["float", 1.0, 0.5, 2.0, "uniform scale (1 = 2.0 m tall with hair)", "build"],
		"colors": ["dict", {}, ["skin", "hair", "top", "trim", "legs", "boots", "pack", "strap", "stick"], "", "palette key per part; absent parts keep the default look", "both"],
		"mode": ["enum", "walk", ["walk", "skate"], "", "locomotion mode: walk = one planted gait from standing to a sprint, read from the speed and direction; skate = glide / stride by speed, skate blades shown", "both"],
		"stick": ["bool", false, "", "", "show a hockey stick in hand_r; arms take the two-handed hold (same as prop = stick)", "both"],
		"prop": ["enum", "auto", ["auto", "none", "stick", "hammer"], "", "what hand_r holds: auto = the stick in skate mode, nothing in walk mode; hammer goes with the work clip", "both"],
		"headgear": ["enum", "auto", ["auto", "none", "helmet"], "", "auto = a team helmet in the top colour and the hockey kit (white hem band, number patch) in skate mode, hair in walk mode", "both"],
		"backpack": ["bool", true, "", "", "the lane-B backpack (build time only)", "build"],
		"expression": ["enum", "happy", ["happy", "focus", "blink"], "", "face", "both"],
		"lean": ["float", 0.0, -1.0, 1.0, "side lean of the locomotion pose, + = right", "both"]}],
	"vehicle": ["Coupe. Clips: idle. Wheels steer and spin, each wheel moves with its suspension value, nitro flame, brake lights.", "", false, {
		"seed": ["int", 1, 0, 1000000, "reserved for variation (no effect in v0.1)", "build"], "scale": ["float", 1.0, 0.5, 2.0, "uniform scale", "build"],
		"colors": ["dict", {}, ["body", "stripe"], "", "palette key per part", "both"],
		"spoiler": ["bool", true, "", "", "rear wing (build time only)", "build"],
		"steer": ["float", 0.0, -1.0, 1.0, "+ = left", "both"], "throttle": ["float", 0.0, 0.0, 1.0, "", "both"], "brake": ["float", 0.0, 0.0, 1.0, "shows the brake lights", "both"],
		"wheel_spin": ["float", 0.0, -400.0, 400.0, "rad/s, + = rolling forward", "both"],
		"suspension": ["floats", [0.0, 0.0, 0.0, 0.0], 4, "", "metres of compression, order FL FR RL RR", "both"],
		"nitro": ["float", 0.0, 0.0, 1.0, "flame size", "both"]}],
	"bot": ["Crew bot, 11 bones. Clips: idle, walk, work, carry, weld.", "", false, {
		"seed": ["int", 1, 0, 1000000, "reserved for variation (no effect in v0.1)", "build"], "scale": ["float", 1.0, 0.3, 3.0, "uniform scale (1 = about 1.5 m with hat and beacon, the lane-B site size)", "build"],
		"colors": ["dict", {}, ["body", "hat"], "", "palette key per part", "both"],
		"beacon": ["bool", true, "", "", "the lamp on the hat glows", "both"]}],
}
## runtime-only params (set_param, or build's initial value), documented in spec() under `runtime`; the same row format.
## Type `point`: a Vector3 in world space, or null to clear (default null = absent).
const RUNTIME: Dictionary = {
	"biped": {"look_at": ["point", null, "", "", "Vector3 in world space, or null to clear: neck and head turn towards it (clamped)", "runtime"],
		"stick_yaw": ["float", 0.0, -1.2, 2.0, "radians, + = left (a value outside the range is clamped, not refused); 0 = no turn: with a stick in hand the upper body, both hands and the blade turn about the vertical (set it every frame)", "runtime"],
		"dodge_side": ["int", 0, -1, 1, "-1 = the dodge clip steps left, +1 = right, 0 (default) = the side the body moves at the play", "runtime"],
		"upper_blend": ["int", 0, 0, 120, "frames, 0 = off (G-shield): an upper clip hands the legs and hips to locomotion over this many frames, both ways", "runtime"],
		"fight_blend_cap": ["float", 0.0, 0.0, 1.0, "seconds, 0 = off (G-shield): raises each fight clip's cap on the blend-in a play asks for to this", "runtime"],
		"plant_soles": ["bool", false, "", "", "G-shield: the fight and reaction clips stand on the floor (the falls' sole contacts)", "runtime"],
		"react_blend": ["float", 0.0, 0.0, 1.0, "seconds, 0 = off (G-shield): the reaction clips (hit_* and the reaction poses) blend in at least this long", "runtime"],
		"pose_rate": ["float", 0.0, 0.0, 180.0, "degrees, 0 = off (G-shield): no bone turns more than this in one tick", "runtime"],
		"hips_rate": ["float", 0.0, 0.0, 1.0, "metres, 0 = off (G-shield, with pose_rate): the hips move at most this far in one tick", "runtime"]},
	"vehicle": {},
	"bot": {"look_at": ["point", null, "", "", "Vector3 in world space, or null to clear: the head turns towards it", "runtime"]},
}


static func list() -> PackedStringArray:
	return PackedStringArray(FAMILIES.keys())


static func spec(family: String) -> Dictionary:
	if not FAMILIES.has(family):
		return {}
	var out: Dictionary = TLKit.expand_spec(FAMILIES[family])
	for pn: String in (out["params"] as Dictionary):
		out["params"][pn]["when"] = FAMILIES[family][3][pn][5]
	var rt: Dictionary = TLKit.expand_spec(["", "", false, RUNTIME[family]])["params"]
	for pn: String in rt:
		if typeof(RUNTIME[family][pn][1]) == TYPE_NIL:
			(rt[pn] as Dictionary).erase("default")
		rt[pn]["when"] = "runtime"
	out["runtime"] = rt
	return out


## Build params: the build table, and the runtime params as initial values. Numbers are checked against their range here.
static func validate(family: String, params: Dictionary) -> PackedStringArray:
	if not FAMILIES.has(family):
		return PackedStringArray(["'%s' is not a rig family (families: %s)" % [family, ", ".join(FAMILIES.keys())]])
	var table: Dictionary = FAMILIES[family][3]
	var out: PackedStringArray = PackedStringArray()
	var built: Dictionary = {}
	for pn: Variant in params:
		var n: String = str(pn)
		if table.has(n) or n.begins_with("_"):
			built[pn] = params[pn]
		elif (RUNTIME[family] as Dictionary).has(n):
			out.append_array(_value_errors(family, n, RUNTIME[family][n], params[pn], true))
		else:
			out.append("rig %s: unknown param '%s' (params: %s)" % [family, n, ", ".join(_names(family, true))])
	out.append_array(TLKit.check_params("rig " + family, table, built))
	return out


## The one runtime check (TLRigNode.set_param): an unknown name, a build-only name, a value of the wrong type or outside its
## enum is an error line. A number is not range-checked here: it is stored as given and the rig clamps it, as before.
static func _param_errors(family: String, pname: String, value: Variant) -> PackedStringArray:
	if not FAMILIES.has(family):
		return PackedStringArray(["'%s' is not a rig family (families: %s)" % [family, ", ".join(FAMILIES.keys())]])
	var row: Array = FAMILIES[family][3].get(pname, RUNTIME[family].get(pname, []))
	if row.is_empty():
		return PackedStringArray(["rig %s: unknown param '%s' (set_param takes: %s)" % [family, pname, ", ".join(_names(family, false))]])
	if String(row[5]) == "build":
		return PackedStringArray(["rig %s: '%s' is set at build time only (TLRigs.build); set_param takes: %s" % [family, pname, ", ".join(_names(family, false))]])
	return _value_errors(family, pname, row, value, false)


static func _value_errors(family: String, pname: String, row: Array, value: Variant, at_build: bool) -> PackedStringArray:
	match String(row[0]):
		"point":
			if typeof(value) == TYPE_NIL or value is Vector3:
				return PackedStringArray()
			return PackedStringArray(["rig %s.%s = %s must be a Vector3 in world space, or null to clear" % [family, pname, str(value)]])
		"float", "int":
			if not at_build:
				if value is float or value is int:
					return PackedStringArray()
				return PackedStringArray(["rig %s.%s = %s must be a number" % [family, pname, str(value)]])
	return TLKit.check_params("rig " + family, {pname: row}, {pname: value})


## The names a family takes: at build every name of both tables; through set_param all but the build-only ones.
static func _names(family: String, at_build: bool) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for pn: String in FAMILIES[family][3]:
		if at_build or String(FAMILIES[family][3][pn][5]) != "build":
			out.append(pn)
	out.append_array(PackedStringArray((RUNTIME[family] as Dictionary).keys()))
	return out


static func build(family: String, params: Dictionary = {}) -> Node3D:
	var main: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var rig: Node3D = null
	if main:
		if _recording:
			_record.append([family, params.duplicate(true)])
		if _ahead_count > 0:
			rig = _take_ahead(_key_of(family, params))
	if rig == null:
		rig = _build_rig(family, params)
	return rig


# ---- P12: a rig built ahead of the `build` call that will ask for it (as TLKit's layouts, P5) ---------------------
# A rig references nothing outside rigs/kit/style and is built off the scene tree, so it may be built on a worker
# thread. `_rig_ahead(family, params)` builds exactly what `build` builds and keeps it; the next `build` of the same
# family and EQUAL params on the main thread takes it instead of building. One result serves one call. The kernel's
# loader learns which rigs a pack builds by recording a build of it (`record`), and builds those ahead next time.
static var _ahead: Dictionary = {}       # key -> Array of rigs
static var _ahead_count: int = 0
static var _ahead_lock: Mutex = Mutex.new()
static var _recording: bool = false
static var _record: Array = []


## The identity of a call: family and params (equal params give the same key).
static func _key_of(family: String, params: Dictionary) -> String:
	if family == "biped":
		return family + "|" + _biped_model() + "|" + var_to_str(params)
	return family + "|" + var_to_str(params)


static func _biped_model() -> String:
	TLStyle.ensure()
	if TLStyle.data.get("figure", {}).get("model", "") == "cel":
		return "cel"
	return "clay" if TLStyle.style_path.get_file() == "style_diorama.json" else "classic"


## Builds a rig ahead (any thread). Returns its key ("" when the params are not valid).
static func _rig_ahead(family: String, params: Dictionary) -> String:
	if validate(family, params).size() > 0:
		return ""
	var rig: Node3D = _build_rig(family, params)
	var key: String = _key_of(family, params)
	_ahead_lock.lock()
	if not _ahead.has(key):
		_ahead[key] = []
	(_ahead[key] as Array).append(rig)
	_ahead_count += 1
	_ahead_lock.unlock()
	return key


static func _take_ahead(key: String) -> Node3D:
	var rig: Node3D = null
	_ahead_lock.lock()
	if _ahead.has(key):
		var list: Array = _ahead[key]
		rig = list.pop_front()
		_ahead_count -= 1
		if list.is_empty():
			_ahead.erase(key)
	_ahead_lock.unlock()
	return rig


## Frees one rig built ahead that no `build` asked for (main thread). True when there was one.
static func _drop_rig(key: String) -> bool:
	var rig: Node3D = _take_ahead(key)
	if rig == null:
		return false
	rig.free()
	return true


## Main thread. `_record_rigs(true)` starts noting every `build` call; `_record_rigs(false)` stops and returns the calls as
## [[family, params], ...] in call order.
static func _record_rigs(on: bool) -> Array:
	_recording = on
	var out: Array = _record
	_record = []
	return out


static func _build_rig(family: String, params: Dictionary) -> Node3D:
	var errs: PackedStringArray = validate(family, params)
	if errs.size() > 0:
		push_error("TLRigs.build: " + "; ".join(errs))
		return null
	var p: Dictionary = TLKit.with_defaults(FAMILIES[family][3], params)
	var rig: TLRigNode
	match family:
		"biped":
			match _biped_model():
				"cel": rig = preload("res://rigs/biped/cel_rig.gd").new()
				"clay": rig = preload("res://rigs/biped/clay_rig.gd").new()
				_: rig = TLRigBiped.new()
		"vehicle": rig = TLRigVehicle.new()
		_: rig = TLRigBot.new()
	rig.set_meta("tl_kind", "rig." + family)
	rig.set_meta("tl_params", p)
	rig.call("setup", p)
	for pn: String in p:   # a runtime-only param given at build: the rig takes it as set_param would
		if (RUNTIME[family] as Dictionary).has(pn):
			rig.call("_param_changed", pn, p[pn])
	# walker-feel: a rig moves. Its meshes carry their mottle and hatching with them, and a biped or a bot casts its shadow from
	# further down the sun's rays, so that no part of it shadows another (style/shaders/toon.gdshader, `tl_body`): shading
	# anchored to the world or to shadow-map texels crawls over a moving figure.
	_mark_body(rig, Vector2(1.0, 0.0 if family == "vehicle" else 0.6 * float(p.get("scale", 1.0))))
	return rig


static func _mark_body(n: Node, body: Vector2) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).set_instance_shader_parameter(&"tl_body", body)
	for c: Node in n.get_children():
		_mark_body(c, body)
