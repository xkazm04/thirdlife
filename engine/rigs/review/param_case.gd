extends SceneTree
## Typed rig params (challenge-2026-12-01 rigs-A, selftest block 335-rig-params.sh), headless. One `RIGPARAMS <case> ok|failed
## <figures>` line per case; a case that prints nothing is a FAIL in the block. Frame-free: nothing here ticks a rig.
##   spec        TLRigs.spec("biped").runtime names the nine runtime params, each with a type, a default and a range
##   unknown     set_param of an unknown name stores nothing; TLRigs._param_errors names it and lists the known ones
##   build_only  scale and backpack (vehicle: spoiler) are build-time only: set_param refuses them, params keep the built value
##   values      a value of the wrong type or outside an enum is refused; params unchanged
##   at_build    a runtime param can be given to TLRigs.build as its initial value (validate accepts it)
##   callers     GUARD: every name and value the tree passes to set_param today is accepted with zero refusals: the kernel,
##               the house packs, shield_wall's tuning.json rig.params (--tuning=<path>), the kit and rig review cases, the
##               lab sheet's configs, and every literal name found in the tree (--names=a,b,c, from the block's grep)
## Args after `--`: --tuning=<absolute path of a tuning.json with rig.params>, --names=<comma-separated names>.

const NINE: Array = ["look_at", "stick_yaw", "dodge_side", "upper_blend", "fight_blend_cap", "plant_soles", "react_blend", "pose_rate", "hips_rate"]

## [family, name, value, where]: every call the tree makes today (challenge-2026-12-01 rigs-A card and its revision)
const CALLERS: Array = [
	["biped", "mode", &"walk", "kernel tl_biped.gd:184,238"], ["biped", "mode", &"skate", "kernel tl_biped.gd:184,238"],
	["biped", "lean", 0.0, "kernel tl_hit.gd:321,371"], ["biped", "lean", -0.6, "kernel tl_biped.gd:350, tl_hit.gd:422"],
	["vehicle", "steer", -0.8, "kernel tl_vehicle.gd:274"], ["vehicle", "throttle", 0.7, "kernel tl_vehicle.gd:275"],
	["vehicle", "brake", 1.0, "kernel tl_vehicle.gd:276"], ["vehicle", "wheel_spin", 30.0, "kernel tl_vehicle.gd:277"],
	["vehicle", "wheel_spin", 520.0, "kernel tl_vehicle.gd:277 (no clamp at the caller)"],
	["vehicle", "suspension", [0.05, 0.0, 0.01, -0.02], "kernel tl_vehicle.gd:278"], ["vehicle", "nitro", 1.0, "kernel tl_vehicle.gd:280"],
	["biped", "look_at", Vector3(3, 1.0, -4), "hockey player.gd:51"], ["biped", "look_at", null, "hockey player.gd:38"],
	["biped", "stick_yaw", 1.7, "hockey rink_api.gd:232"], ["biped", "dodge_side", 1, "duel/shield_wall fighter.gd:416,412"],
	["biped", "dodge_side", -1, "duel/shield_wall fighter.gd"], ["biped", "dodge_side", -1.0, "fight_case.gd:217"],
	["biped", "stick_yaw", 0.0, "fight_case.gd:54"], ["biped", "stick_yaw", -2.5, "move_lab.gd (a caller past the clamp)"],
	["biped", "mode", &"skate", "kits_lab selftest.gd:263"], ["biped", "stick", true, "kits_lab selftest.gd:264"],
	["biped", "look_at", Vector3(3, 1.5, -4), "kits_lab selftest.gd:265"], ["biped", "expression", &"focus", "kits_lab selftest.gd:266"],
	["biped", "lean", 0.7, "kits_lab selftest.gd:267"], ["biped", "colors", {"top": "car_red", "legs": "black"}, "kits_lab selftest.gd:268"],
	["biped", "expression", &"blink", "bugfix_rig_cases.gd:123"], ["biped", "colors", {"stick": "car_red"}, "bugfix_rig_cases.gd:145"],
	["biped", "colors", {"top": "car_blue"}, "cel_case.gd:20"], ["biped", "colors", {}, "cel_case.gd:22, clay_case.gd:77"],
	["biped", "colors", {"top": "flag_b"}, "clay_case.gd:75"],
	["biped", "lean", 1.0, "lab.gd:308 sheet biped_params"], ["biped", "look_at", Vector3(-30, 1.5, -8), "lab.gd:308"],
	["biped", "expression", &"focus", "lab.gd:308"], ["biped", "expression", &"blink", "lab.gd:308"],
	["biped", "mode", &"skate", "lab.gd:308"], ["biped", "stick", true, "lab.gd:308"],
	["vehicle", "steer", 0.4, "review.gd:197"], ["vehicle", "throttle", 0.6, "review.gd:199"], ["vehicle", "brake", 0.8, "review.gd:200"],
	["vehicle", "suspension", [0.1, -0.1, -0.1, 0.1], "review.gd:202"], ["vehicle", "nitro", 0.0, "review.gd:203"],
	["bot", "look_at", Vector3(1, 1, 1), "RIGS.md bot look_at"], ["bot", "beacon", false, "bot beacon (runtime in tl_rig_bot.gd)"],
]

var _rigs: GDScript = load("res://rigs/tl_rigs.gd")
var _args: Dictionary = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			_args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	run.call_deferred()


func _line(cname: String, ok: bool, figures: String) -> void:
	print("RIGPARAMS %s %s %s" % [cname, "ok" if ok else "failed", figures])


func run() -> void:
	_spec()
	_unknown()
	_build_only()
	_values()
	_at_build()
	_callers()
	quit()


## TLRigs._param_errors(family, name, value), or nothing at all on a tree that has no such check (the GUARD stays readable).
func _errs(family: String, pname: String, value: Variant) -> PackedStringArray:
	for m: Dictionary in _rigs.get_script_method_list():
		if String(m["name"]) == "_param_errors":
			return _rigs.call("_param_errors", family, pname, value)
	return PackedStringArray()


func _has_check() -> bool:
	for m: Dictionary in _rigs.get_script_method_list():
		if String(m["name"]) == "_param_errors":
			return true
	return false


func _spec() -> void:
	var rt: Dictionary = TLRigs.spec("biped").get("runtime", {})
	var names: Array = rt.keys()
	names.sort()
	var want: Array = NINE.duplicate()
	want.sort()
	var bad: PackedStringArray = PackedStringArray()
	for n: String in rt:
		var d: Variant = rt[n]
		if not (d is Dictionary) or not (d as Dictionary).has("type") or not (d as Dictionary).has("doc"):
			bad.append("%s: not {type, doc}" % n)
			continue
		var t: String = String(d["type"])
		if t != "point" and not d.has("default"):
			bad.append("%s: no default" % n)
		if (t == "float" or t == "int") and not (d.has("min") and d.has("max")):
			bad.append("%s: no range" % n)
	var bot_rt: Dictionary = TLRigs.spec("bot").get("runtime", {})
	var ok: bool = names == want and bad.is_empty() and bot_rt.keys() == ["look_at"] and (TLRigs.spec("vehicle").get("runtime", {}) as Dictionary).is_empty()
	_line("spec", ok, "names=%s %s" % [",".join(names), "; ".join(bad)])


func _unknown() -> void:
	var rig: TLRigNode = TLRigs.build("biped")
	rig.set_param(&"pose_rte", 10)
	var stored: bool = rig.params.has("pose_rte")
	var e: PackedStringArray = _errs("biped", "pose_rte", 10)
	var named: bool = e.size() == 1 and e[0].contains("pose_rte") and e[0].contains("pose_rate")
	rig.free()
	_line("unknown", not stored and named, "stored=%s errors=%d: %s" % [stored, e.size(), "; ".join(e)])


func _build_only() -> void:
	var rig: TLRigNode = TLRigs.build("biped")
	rig.set_param(&"scale", 1.5)
	rig.set_param(&"backpack", false)
	var sc: float = float(rig.params["scale"])
	var bp: bool = bool(rig.params["backpack"])
	var car: TLRigNode = TLRigs.build("vehicle")
	car.set_param(&"spoiler", false)
	var sp: bool = bool(car.params["spoiler"])
	var e: PackedStringArray = _errs("biped", "scale", 1.5)
	rig.free()
	car.free()
	_line("build_only", sc == 1.0 and bp and sp and e.size() == 1, "scale=%s backpack=%s spoiler=%s errors=%s" % [sc, bp, sp, "; ".join(e)])


func _values() -> void:
	var rig: TLRigNode = TLRigs.build("biped")
	rig.set_param(&"mode", &"swim")
	rig.set_param(&"pose_rate", "ten")
	rig.set_param(&"look_at", 5)
	rig.set_param(&"plant_soles", 1)
	var mode: String = String(rig.params["mode"])
	var kept: bool = mode == "walk" and not rig.params.has("pose_rate") and not rig.params.has("look_at") and not rig.params.has("plant_soles")
	rig.set_param(&"mode", &"skate")
	var good: bool = String(rig.params["mode"]) == "skate"
	var e: int = _errs("biped", "mode", &"swim").size() + _errs("biped", "pose_rate", "ten").size()
	rig.free()
	_line("values", kept and good and e == 2, "mode_after_swim=%s params_unchanged=%s skate_taken=%s refusals_named=%d" % [mode, kept, good, e])


func _at_build() -> void:
	var v: PackedStringArray = TLRigs.validate("biped", {"pose_rate": 10, "upper_blend": 8})
	var rig: TLRigNode = TLRigs.build("biped", {"pose_rate": 10})
	var pr: Variant = rig.params.get("pose_rate") if rig != null else null
	if rig != null:
		rig.free()
	var yaw: TLRigNode = TLRigs.build("biped", {"stick_yaw": 0.5, "look_at": Vector3(1, 2, 3)})
	var yaw_ok: bool = yaw != null and yaw.get("_fight") != null and is_equal_approx(float(yaw.get("_fight").get("yaw")), 0.5)
	if yaw != null:
		yaw.free()
	var bad: int = TLRigs.validate("biped", {"pose_rate": "ten"}).size() + TLRigs.validate("biped", {"upper_blend": -3}).size()
	_line("at_build", v.is_empty() and pr is int and int(pr) == 10 and yaw_ok and bad == 2,
		"validate=%s pose_rate=%s stick_yaw_at_build=%s bad_refused=%d" % ["; ".join(v), str(pr), yaw_ok, bad])


func _callers() -> void:
	var calls: Array = CALLERS.duplicate()
	var tuning: String = String(_args.get("tuning", ""))
	var tuned: int = 0
	if tuning != "":
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(tuning))
		if j is Dictionary and j.get("rig", {}) is Dictionary and (j["rig"] as Dictionary).get("params", null) is Dictionary:
			var rp: Dictionary = j["rig"]["params"]
			for k: String in rp:
				calls.append(["biped", k, rp[k], "shield_wall tuning.json rig.params"])
				tuned += 1
	var bad: PackedStringArray = PackedStringArray()
	for c: Array in calls:
		var e: PackedStringArray = _errs(String(c[0]), String(c[1]), c[2])
		var rig: TLRigNode = TLRigs.build(String(c[0]))
		rig.set_param(StringName(String(c[1])), c[2])
		var stored: Variant = rig.params.get(String(c[1]), "<absent>")
		var refused: Variant = rig.get("_refused")
		if not e.is_empty() or typeof(stored) != typeof(c[2]) or stored != c[2] or (refused is Dictionary and not (refused as Dictionary).is_empty()):
			bad.append("%s.%s = %s (%s): %s" % [c[0], c[1], str(c[2]), c[3], "; ".join(e) if not e.is_empty() else "stored " + str(stored)])
		rig.free()
	# every literal name the tree passes to set_param (the block greps engine/), accepted at runtime by at least one family
	var names: PackedStringArray = String(_args.get("names", "")).split(",", false)
	for n: String in names:
		var any: bool = false
		for fam: String in TLRigs.list():
			if _settable(fam, n):
				any = true
		if not any:
			bad.append("%s: no family takes it at runtime" % n)
	var ok: bool = bad.is_empty() and tuned == 6 and names.size() >= 12
	_line("callers", ok, "calls=%d tuning_keys=%d tree_names=%d check=%s refused=%d %s" % [calls.size(), tuned, names.size(), _has_check(), bad.size(), " | ".join(bad.slice(0, 6))])


## A name `family` takes through set_param: known to the build table or the runtime table and not build-only (a tree
## without the check takes every name).
func _settable(family: String, n: String) -> bool:
	if not _has_check():
		return true
	var e: PackedStringArray = _errs(family, n, null)
	return e.is_empty() or not (e[0].contains("unknown param") or e[0].contains("build time only"))
