extends SceneTree
## WP-02-03 (night of 5 Dec 2026): TLStyleMood, the light a game is played in (engine/tools/selftest.d/881-style-mood.sh).
## Prints `MOOD <case> ok|fail <detail>` lines and `MOOD DONE`. Style only: no kernel, no pack.
## headless (`--mode=headless`, the default):
##   names     names() is noon, dawn, dusk, night, hall
##   plan      dusk gives t 0.75 and lamp factor 1.7 (style_crisp.json); a clock of 0.68 gives t 0.68; clouds pass through
##   refuse    an unknown mood and an unknown option give errors (and apply returns false)
##   headless  apply returns false headless and asked() names the mood
##   noon      plan("noon") has t 0.5, and Day.day_look(0.5) equals Day.noon(TLStyle.data) key for key
## window (`--mode=window`, in a window; run once, quoted in the report):
##   window    after TLStyle.install, dusk moves the sun, the shadow reach, fog, sky and grade and a lamp burns at 1.7 x;
##             clear gives every one of them back as before (and the five globals where the renderer answers a read)

const Day: GDScript = preload("res://style/day/style_day.gd")
const GLOBALS: PackedStringArray = ["g_sun", "g_shade", "g_sun_dir", "g_haze", "g_cel6"]

var ok_all: bool = true
var mode: String = "headless"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("MOOD %s %s %s" % [case_name, "ok" if ok else "fail", detail])


func run() -> void:
	TLStyle.ensure()
	if mode == "window":
		await window_case()
	else:
		headless_cases()
	print("MOOD DONE %s" % ("ok" if ok_all else "fail"))
	quit(0 if ok_all else 1)


func headless_cases() -> void:
	var n: PackedStringArray = TLStyleMood.names()
	say("names", n == PackedStringArray(["noon", "dawn", "dusk", "night", "hall"]), ", ".join(n))
	var d: Dictionary = TLStyleMood.plan("dusk")
	var c: Dictionary = TLStyleMood.plan(0.68)
	var cl: Dictionary = TLStyleMood.plan("noon", {"clouds": 0.25})
	say("plan", is_equal_approx(float(d["t"]), 0.75) and is_equal_approx(float(d["lamps_k"]), 1.7)
		and is_equal_approx(float(c["t"]), 0.68) and is_equal_approx(float(cl["clouds"]), 0.25) and (d["errors"] as PackedStringArray).is_empty(),
		"dusk t %.2f k %.2f; clock t %.2f; clouds %.2f" % [float(d["t"]), float(d["lamps_k"]), float(c["t"]), float(cl["clouds"])])
	var r1: PackedStringArray = TLStyleMood.plan("teatime")["errors"]
	var r2: PackedStringArray = TLStyleMood.plan("noon", {"wind": 1.0})["errors"]
	var r3: PackedStringArray = TLStyleMood.plan("noon", {"reach": 9000.0})["errors"]
	say("refuse", not r1.is_empty() and not r2.is_empty() and not r3.is_empty() and not TLStyleMood.apply(root, "teatime"),
		"%s | %s | %s" % [r1[0] if not r1.is_empty() else "-", r2[0] if not r2.is_empty() else "-", r3[0] if not r3.is_empty() else "-"])
	var applied: bool = TLStyleMood.apply(root, "dusk", {"clouds": 0.0})
	say("headless", TLStyle.headless() and not applied and TLStyleMood.asked() == "dusk", "apply %s, asked '%s'" % [str(applied), TLStyleMood.asked()])
	var nn: Dictionary = TLStyleMood.plan("noon")
	var lk: Dictionary = Day.day_look(0.5)
	var nd: Dictionary = Day.noon(TLStyle.data)
	var diff: PackedStringArray = []
	for k: String in nd:
		if not lk.has(k) or lk[k] != nd[k]:
			diff.append(k)
	say("noon", is_equal_approx(float(nn["t"]), 0.5) and diff.is_empty(), "%d keys equal%s" % [nd.size() - diff.size(), "" if diff.is_empty() else "; differ: " + ", ".join(diff)])


func snapshot(host: Node) -> Dictionary:
	var out: Dictionary = {}
	for g: String in GLOBALS:
		out[g] = RenderingServer.global_shader_parameter_get(StringName(g))   # null where the renderer does not answer
	var rig: Node = host.get_node_or_null(TLStyle.RIG_NODE)
	var sun: DirectionalLight3D = rig.get_node("Sun")
	out["sun.rot"] = sun.rotation
	out["sun.color"] = sun.light_color
	out["sun.energy"] = sun.light_energy
	out["sun.reach"] = sun.directional_shadow_max_distance
	var env: Environment = (rig.get_node("WorldEnvironment") as WorldEnvironment).environment
	for p: String in ["fog_light_color", "fog_density", "fog_height_density", "ambient_light_color", "tonemap_exposure"]:
		out["env." + p] = env.get(p)
	var sm: ShaderMaterial = env.sky.sky_material
	for k: String in Day.KEYS["sky"]:
		out["sky." + k] = sm.get_shader_parameter(k)
	var gm: ShaderMaterial = (rig.get_node("Grade/Rect") as CanvasItem).material
	for k: String in Day.KEYS["grade"]:
		out["grade." + k] = gm.get_shader_parameter(k)
	return out


func window_case() -> void:
	TLStyle.load_style(TLStyle._chosen_path())     # registers the globals (install alone does not; plan 02 F11)
	var host: Node3D = Node3D.new()
	root.add_child(host)
	TLStyle.install(host)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_energy = 2.0
	host.add_child(lamp)
	for i: int in 3:
		await process_frame
	var before: Dictionary = snapshot(host)
	var applied: bool = TLStyleMood.apply(host, "dusk", {"clouds": 0.0, "reach": 120.0, "plum": 0.2})
	await process_frame
	var dusk: Dictionary = snapshot(host)
	var lamp_dusk: float = lamp.light_energy
	TLStyleMood.clear(host)
	await process_frame
	var after: Dictionary = snapshot(host)
	var moved: int = 0
	var diff: PackedStringArray = []
	for k: String in before:
		if var_to_bytes(dusk[k]) != var_to_bytes(before[k]):
			moved += 1
		if var_to_bytes(after[k]) != var_to_bytes(before[k]):
			diff.append(k)
	var answered: bool = before["g_sun"] != null
	say("window", applied and moved >= 10 and diff.is_empty() and is_equal_approx(lamp_dusk, 3.4) and is_equal_approx(lamp.light_energy, 2.0) and TLStyleMood.asked() == "",
		"apply %s; dusk moved %d of %d values (sun, reach %.0f, fog, sky, grade); lamp 2.0 -> %.2f -> %.2f; after clear %s; renderer answers globals: %s" % [
			str(applied), moved, before.size(), float(dusk["sun.reach"]), lamp_dusk, lamp.light_energy,
			"every value equal" if diff.is_empty() else "differ: " + ", ".join(diff), str(answered)])
