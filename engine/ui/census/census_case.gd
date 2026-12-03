extends SceneTree
## WP-10-01 (2 Dec 2026): the screen census, headless (selftest ui.census, block 890). Every screen of ui/census/screens.gd
## is built, given two frames, scanned and judged (ui/census/census.gd) at the window size this run was given:
##   godot --headless --path engine --script res://ui/census/census_case.gd -- [--view=1280x720] [--out=<abs json>] [--baseline=<res path>|none]
## A headless window is 64 x 64 px whatever --resolution says (kernel/world/build/build_mode_case.gd), so the window size is
## `--view` (default 1280x720), set on the root before any screen is built.
## One line a rule, `PASS ui.census.<rule>  (<count> ...; <w>x<h>)` or `FAIL ui.census.<rule>: <count> ... (baseline n): <the first ones>`,
## then `[census] n passed, m failed`. A rule passes when its count is at or under the baseline's for this window size
## (ui/census/baseline.json; `none` = a baseline of 0). The rules: small, focus (buttons that cannot take keyboard focus),
## outside, overlap, default_focus (screens that open with no focus). `--out` writes every screen's lists as JSON.

const Census = preload("res://ui/census/census.gd")
const Screens = preload("res://ui/census/screens.gd")

const RULES: Array = [["small", "small"], ["focus", "unfocusable"], ["outside", "outside"], ["overlap", "overlap"], ["default_focus", "no_focus"]]
const SCHEMA: String = "thirdlife.ui-census/1"

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--%s=" % name):
			return a.trim_prefix("--%s=" % name)
	return fallback


func _run() -> void:
	var want: PackedStringArray = _arg("view", "1280x720").split("x")
	root.size = Vector2i(int(want[0]), int(want[1]))
	await process_frame
	await process_frame
	var view: Vector2 = root.get_visible_rect().size
	var size_key: String = "%dx%d" % [roundi(view.x), roundi(view.y)]
	var base_path: String = _arg("baseline", "res://ui/census/baseline.json")
	var base: Dictionary = {}
	if base_path != "none":
		var b: Variant = JSON.parse_string(FileAccess.get_file_as_string(base_path))
		if not (b is Dictionary) or str((b as Dictionary).get("schema", "")) != SCHEMA or not (b as Dictionary).has(size_key):
			print("FAIL ui.census.baseline: %s has no %s counts of %s" % [base_path, size_key, SCHEMA])
			print("[census] 0 passed, 1 failed")
			quit(1)
			return
		base = b[size_key]
	var tmp: String = ProjectSettings.globalize_path("user://tl_ui_census")
	_rm(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var report: Dictionary = {"schema": SCHEMA, "view": size_key, "screens": {}}
	var found: Dictionary = {}
	for r: Array in RULES:
		found[r[0]] = []
	var n_texts: int = 0
	var n_buttons: int = 0
	for id: String in Screens.ids():
		var node: Node = Screens.build(id, self, tmp.path_join(id.replace(".", "_")))
		if node == null:
			print("FAIL ui.census.screens: %s could not be built" % id)
			failed += 1
			continue
		await process_frame
		await process_frame
		var s: Dictionary = Census.scan(node)
		var j: Dictionary = Census.judge(s, view)
		n_texts += (s["texts"] as Array).size()
		n_buttons += (s["buttons"] as Array).size()
		var row: Dictionary = {"texts": (s["texts"] as Array).size(), "buttons": (s["buttons"] as Array).size(), "focus": s["focus"]}
		for r: Array in RULES:
			row[r[0]] = j[r[1]]
			for e: Variant in j[r[1]]:
				(found[r[0]] as Array).append("%s %s" % [id, str(e)] if r[0] != "default_focus" else id)
		report["screens"][id] = row
		node.queue_free()
		await process_frame
	report["counts"] = {}
	for r: Array in RULES:
		var rule: String = r[0]
		var list: Array = found[rule]
		report["counts"][rule] = list.size()
		var limit: int = int(base.get(rule, 0))
		var of: String = {"small": "%d texts" % n_texts, "focus": "%d buttons" % n_buttons, "outside": "%d texts" % n_texts,
			"overlap": "%d texts" % n_texts, "default_focus": "%d screens" % Screens.ids().size()}[rule]
		if list.size() <= limit:
			passed += 1
			print("PASS ui.census.%s  (%d of %s, baseline %d; %s)" % [rule, list.size(), of, limit, size_key])
		else:
			failed += 1
			print("FAIL ui.census.%s: %d of %s (baseline %d; %s): %s" % [rule, list.size(), of, limit, size_key, "; ".join(list.slice(0, 12))])
	var out: String = _arg("out", "")
	if not out.is_empty():
		var f: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(report, " ", false) + "\n")
			f.close()
	_rm(tmp)
	print("[census] %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


static func _rm(dir: String) -> void:
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return
	for f: String in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	for sub: String in d.get_directories():
		_rm(dir.path_join(sub))
	DirAccess.remove_absolute(dir)
