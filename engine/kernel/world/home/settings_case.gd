extends SceneTree
## WP-08-01 (night of 2 Dec 2026): one settings file for the Home (engine/tools/selftest.d/769-home-settings.sh).
## `<home>/settings.json` is read and written by two modules: the day cycle (home/day_cycle.gd: `day`) and the command
## bar's calls log (build/command_calls.gd: `llm_calls_per_day`). Both now read it through home/home_settings.gd, so
## each accepts the other's key. Headless, no landscape, scratch folders under user://. Prints
## `HOME settings.<case> ok|fail <detail>` lines, `HOME settings ok` when all pass, and `HOME DONE`.
##   both    a clock save, then the calls log opens the folder: no settings error, the default cap (30); the file's
##           bytes are those a clock-only save wrote before this package (schema, day; one-space indent)
##   cap     a file with schema, day and a cap of 2: the clock opens it (nothing blocked); N and H save; the file still
##           holds the cap and the calls log reads 2
##   legacy  the 26 Nov form {"llm_calls_per_day": 5}: the cap is 5, the clock opens at noon and running, and after a
##           clock save the file holds schema, day, llm_calls_per_day in that order
##   bad     an extra key `volume`: both readers refuse with "unknown key 'volume'", and a clock save leaves the bytes

const CaseUtil := preload("res://kernel/world/build/case_util.gd")
const Cycle := preload("res://kernel/world/home/day_cycle.gd")
const Calls := preload("res://kernel/world/build/command_calls.gd")
const TMP := "user://tl_settings_case"

var ok_all := true


func _initialize() -> void:
	call_deferred("run")


func say(case_name: String, ok: bool, detail: String) -> void:
	ok_all = ok_all and ok
	print("HOME settings.%s %s %s" % [case_name, "ok" if ok else "fail", detail])


func run() -> void:
	CaseUtil.remove_dir(TMP)
	both_case()
	cap_case()
	legacy_case()
	bad_case()
	CaseUtil.remove_dir(TMP)
	print("HOME settings %s" % ("ok" if ok_all else "fail"))
	print("HOME DONE")
	quit(0)


func put(d: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(d)
	var f := FileAccess.open(d.path_join("settings.json"), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func text_of(d: String) -> String:
	var p := d.path_join("settings.json")
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


func cycle_on(d: String) -> Node:
	var c: Node = Cycle.new()
	c.set("dir", d)
	c.set("on", true)
	return c


func both_case() -> void:
	var d := TMP.path_join("both")
	DirAccess.make_dir_recursive_absolute(d)
	var day := cycle_on(d)
	var e: String = day.save("case")
	day.free()
	var calls: RefCounted = Calls.new(d)
	# the bytes a clock-only save wrote on main before this package (day_cycle.gd save: JSON.stringify(settings(), " ",
	# false) + "\n" of {"schema", "day": {"frame", "cycle"}}), written out literally here, not derived from the new code
	var want := "{\n \"schema\": \"tl.home-settings/1\",\n \"day\": {\n  \"frame\": 43200,\n  \"cycle\": \"run\"\n }\n}\n"
	var got := text_of(d)
	say("both", e == "" and str(calls.get("settings_error")) == "" and int(calls.get("cap")) == 30 and got == want,
		"clock save '%s'; calls log error '%s', cap %d; file bytes %s" % [e, calls.get("settings_error"), int(calls.get("cap")),
		"as a clock-only save" if got == want else "differ: " + got.c_escape()])


func cap_case() -> void:
	var d := TMP.path_join("cap")
	put(d, '{"schema":"tl.home-settings/1","day":{"frame":100,"cycle":"run"},"llm_calls_per_day":2}')
	var day: Node = Cycle.new()
	var why: String = day.open(d)
	var blocked := str(day.get("blocked"))
	day.step_phase()
	day.toggle_hold()
	var frame: int = day.get("frame_of_day")
	day.free()
	var doc: Variant = JSON.parse_string(text_of(d))
	var kept: bool = doc is Dictionary and (doc as Dictionary).has("llm_calls_per_day") and int(doc.llm_calls_per_day) == 2 \
		and doc.get("day") is Dictionary and int(doc.day.frame) == frame and str(doc.day.cycle) == "hold"
	var calls: RefCounted = Calls.new(d)
	say("cap", why == "" and blocked == "" and kept and int(calls.get("cap")) == 2 and str(calls.get("settings_error")) == "",
		"open '%s', blocked '%s'; after N and H the file %s; calls log cap %d, error '%s'" % [why, blocked,
		"holds the cap and the clock" if kept else "is " + text_of(d).c_escape(), int(calls.get("cap")), calls.get("settings_error")])


func legacy_case() -> void:
	var d := TMP.path_join("legacy")
	put(d, '{"llm_calls_per_day": 5}')
	var calls: RefCounted = Calls.new(d)
	var cap: int = calls.get("cap")
	var err := str(calls.get("settings_error"))
	var day: Node = Cycle.new()
	var why: String = day.open(d)
	var at := "frame %d, %s" % [int(day.get("frame_of_day")), "running" if bool(day.get("running")) else "held"]
	var noon: bool = int(day.get("frame_of_day")) == 43200 and bool(day.get("running"))
	var e: String = day.save("case")
	day.free()
	var doc: Variant = JSON.parse_string(text_of(d))
	var keys: Array = (doc as Dictionary).keys() if doc is Dictionary else []
	var after: RefCounted = Calls.new(d)
	say("legacy", cap == 5 and err == "" and why == "" and noon and e == "" and keys == ["schema", "day", "llm_calls_per_day"]
		and int(doc.llm_calls_per_day) == 5 and int(after.get("cap")) == 5,
		"calls log cap %d, error '%s'; clock open '%s', %s; save '%s'; keys after %s; cap read back %d" % [cap, err, why,
		at, e, str(keys), int(after.get("cap"))])


func bad_case() -> void:
	var d := TMP.path_join("bad")
	var t := '{"schema":"tl.home-settings/1","day":{"frame":1,"cycle":"run"},"llm_calls_per_day":3,"volume":7}'
	put(d, t)
	var calls: RefCounted = Calls.new(d)
	var a := str(calls.get("settings_error"))
	var day: Node = Cycle.new()
	var b: String = day.open(d)
	day.set("frame_of_day", 9)
	var e: String = day.save("case")
	day.free()
	var same := text_of(d) == t
	var want := "unknown key 'volume'"
	say("bad", a.ends_with(want) and b == want and e != "" and same,
		"calls log '%s'; clock '%s'; clock save refused '%s'; bytes %s" % [a, b, e, "unchanged" if same else "changed"])
