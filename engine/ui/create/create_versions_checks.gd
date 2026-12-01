extends RefCounted
## challenge-2026-12-01 ui-B: the checks of Create's Versions screen (ui/create/create_versions.gd), run by
## create_checks.gd (ui.sh selftest and the kernel selftest block 630). Headless, the door dry; jobs are written under
## `tmp` from the done fixture (ui/fixtures/create/c9-done, promoted 0.1.0) plus two changes made (0.1.1, 0.1.2), each
## with the Foreman's "what changed" note before its promotion (foreman/src/fastchange.ts whatChangedNote), a balance
## note and a hand-check report between promotions. The person's dungeon list and the pin file are under `tmp`.

const JobModel = preload("res://ui/job_model.gd")
const CreateScene = preload("res://ui/create/create.tscn")
const Dungeons = preload("res://kernel/dungeon/dungeons.gd")
const IterateChecks = preload("res://ui/create/create_iterate_checks.gd")

const CHECKS: int = 8
const GOALS: String = "make the goals bigger"
const DASH: String = "add a dash"
const GULLS: String = "built as you asked; the gulls side now wins 3 of 3 of the Foreman's test rounds (was 1 of 3). Say \"make it fairer\" to tune it."
const LONGER: String = "built as you asked; matches now run longer (the Foreman's test needed about 2 times the frames it planned). Say \"make matches shorter\" to tune it."
const CHANGED2: String = "game.rink.goal_width_m: 4 -> 4.4; files: data/game.cartridge.json"
const HANDS: String = "a newcomer wins 11 of 20; a sharp player wins 18 of 20"


## The versions module, loaded at run time (a missing module fails the cases instead of the whole run).
static func _versions() -> Script:
	return load("res://ui/create/create_versions.gd") if ResourceLoader.exists("res://ui/create/create_versions.gd") else null


## A job of three versions: 0.1.0 (the fixture), 0.1.1 (GOALS), 0.1.2 (DASH); a hand check between 0.1.0 and 0.1.1.
static func three(dir: String) -> String:
	var note: Callable = func(round: int, text: String) -> Dictionary: return {"type": "note", "package": "penguin_moves", "round": round, "text": text}
	var running: Dictionary = {"type": "job_state", "state": "running", "reason": "change request"}
	IterateChecks._job(dir, [
		{"type": "change_requested", "text": GOALS}, running,
		note.call(2, "[foreman] balance moved by your change: " + GULLS + "\nfigures (tests/bot_tofu.gd, not judged in this change): close_rounds 0 (was 1)"),
		note.call(2, "[foreman] what changed in v0.1.1 (since v0.1.0): asked \"%s\"; %s" % [GOALS, CHANGED2]),
		{"type": "promoted", "packId": "game.penguin_push", "version": "0.1.1", "dest": "promoted/game.penguin_push@0.1.1"},
		{"type": "job_state", "state": "done", "reason": "promoted 0.1.1"},
		{"type": "change_requested", "text": DASH}, running,
		note.call(3, "[foreman] balance moved by your change: " + LONGER + "\nfigures (tests/bot_tofu.gd): not done within 36000 frames"),
		note.call(3, "[foreman] part of your change was NOT made: the dash leaves no trail"),
		note.call(3, "[foreman] what changed in v0.1.2 (since v0.1.1): asked \"%s\"; files: scripts/dash.gd\nNot made: the dash leaves no trail\nbalance moved by your change: %s" % [DASH, LONGER]),
		{"type": "promoted", "packId": "game.penguin_push", "version": "0.1.2", "dest": "promoted/game.penguin_push@0.1.2"},
		{"type": "job_state", "state": "done", "reason": "promoted 0.1.2"}], ["0.1.0", "0.1.1", "0.1.2"])
	var p: Array = JobModel.read_job(dir, 0.0)["promotions"]
	DirAccess.make_dir_recursive_absolute(dir.path_join("reports"))
	var f: FileAccess = FileAccess.open(dir.path_join("reports/hand-checks-s%d.json" % (int(p[0]["seq"]) + 2)), FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": "tl.hand-checks/1", "card": "card.x", "seeds": 20, "rows": [
		{"hand": "newcomer", "wins": 11, "seeds": 20, "completed": 20, "ok": true}, {"hand": "sharp", "wins": 18, "seeds": 20, "completed": 20, "ok": true}]}))
	f.close()
	return dir


## More events after the job's last (seq and ts follow it).
static func append(dir: String, extra: Array) -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string(dir.path_join("job.jsonl")).strip_edges().split("\n")
	var last: Dictionary = JSON.parse_string(lines[lines.size() - 1])
	for i: int in extra.size():
		var e: Dictionary = {"v": 1, "seq": int(last["seq"]) + 1 + i, "ts": "2026-11-21T21:%02d:00.000Z" % i, "job": str(last["job"])}
		e.merge(extra[i])
		lines.append(JSON.stringify(e))
	var f: FileAccess = FileAccess.open(dir.path_join("job.jsonl"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


static func _rm_pack(dir: String) -> void:
	DirAccess.remove_absolute(dir.path_join("pack.json"))
	DirAccess.remove_absolute(dir)


static func run(tree: SceneTree, check: Callable, tmp: String) -> bool:
	var V: Script = _versions()
	var root: String = tmp.path_join("versions")
	var job: String = three(root.path_join("v-three"))
	var list: String = root.path_join("lists/dungeons.user.json")
	var j: Dictionary = JobModel.read_job(job, 0.0)

	# 1. rows: one per version, newest first, with what was asked and the Foreman's what-changed words
	var rows: Array = V.call("rows", j) if V != null else []
	var shape: Callable = func(r: Dictionary) -> String:
		return "%s %s %s %s cur=%s first=%s" % [str(r.get("n")), str(r.get("version")), str(r.get("asked")), str(r.get("changed", "")), str(r.get("current")), str(r.get("first"))]
	var ok1: bool = rows.size() == 3
	if ok1:
		var r0: Dictionary = rows[0]
		var r1: Dictionary = rows[1]
		var r2: Dictionary = rows[2]
		ok1 = int(r0["n"]) == 3 and r0["version"] == "0.1.2" and r0["asked"] == [DASH] and r0["current"] == true and r0["first"] == false and r0["changed"] == "files: scripts/dash.gd"
		ok1 = ok1 and int(r1["n"]) == 2 and r1["version"] == "0.1.1" and r1["asked"] == [GOALS] and r1["changed"] == CHANGED2 and r1["current"] == false and r1["first"] == false
		ok1 = ok1 and int(r2["n"]) == 1 and r2["version"] == "0.1.0" and r2["asked"] == [] and r2["first"] == true and r2["current"] == false
		ok1 = ok1 and str(r1["dir"]) == job.path_join("promoted/game.penguin_push@0.1.1") and str(r2["dir"]) == job.path_join("promoted/game.penguin_push") and r1["exists"] == true
	# a change not made after the newest version reads in order, as a slim row with its reason
	var unmade: String = three(root.path_join("v-unmade"))
	append(unmade, [{"type": "change_requested", "text": "make it rain"}, {"type": "job_state", "state": "running", "reason": "change request"},
		{"type": "job_state", "state": "done", "reason": "the change was NOT made: the final verification still fails at bot (V4)"}])
	var ur: Array = V.call("rows", JobModel.read_job(unmade, 0.0)) if V != null else []
	var slim: bool = ur.size() == 4 and (ur[0] as Dictionary).get("unmade", false) == true and (ur[0] as Dictionary).get("asked", []) == ["make it rain"] \
		and str((ur[0] as Dictionary).get("outcome", "")) == "not made" and str((ur[0] as Dictionary).get("why", "")).contains("final verification") and int((ur[1] as Dictionary).get("n", 0)) == 3
	check.call("create.versions.rows: Versions.rows(job) gives one row per promotion newest first (n, version, what was asked, the what-changed words, current, first); a change not made is a slim row in order",
		ok1 and slim, "rows %s; unmade %s" % [" | ".join(rows.map(shape)), str(ur.slice(0, 1))])

	# 2. each version's own lines: the notes of its window (between its promotion and the one before), never a neighbour's
	var l0: Array = (rows[0] as Dictionary).get("lines", []) if rows.size() == 3 else []
	var l1: Array = (rows[1] as Dictionary).get("lines", []) if rows.size() == 3 else []
	var l2: Array = (rows[2] as Dictionary).get("lines", []) if rows.size() == 3 else []
	var want0: Array = ["Built as you asked; matches now run longer (the Foreman's test needed about 2 times the frames it planned). Say \"make matches shorter\" to tune it.", "Not made: the dash leaves no trail"]
	var want1: Array = ["Built as you asked; the gulls side now wins 3 of 3 of the Foreman's test rounds (was 1 of 3). Say \"make it fairer\" to tune it."]
	var disjoint: bool = l0.all(func(x: Variant) -> bool: return not l1.has(x))
	check.call("create.versions.lines: a version's lines are the notes of its own window (v2: the gulls balance; v3: the what-changed note's Not made and balance lines, once each); v1 has none",
		disjoint and l0 == want0 and l1 == want1 and l2.is_empty(), "v3 %s; v2 %s; v1 %s" % [str(l0), str(l1), str(l2)])

	# 3. a hand check between two promotions belongs to the later version only
	var h: Array = rows.map(func(r: Dictionary) -> String: return str(r.get("hands", "?")))
	check.call("create.versions.hands: the hand check between 0.1.0 and 0.1.1 is v2's (“%s”); v3 and v1 have none" % HANDS,
		h == ["", HANDS, ""], str(h))

	# the page, as the exe mounts it (a dry door), with the person's list under tmp
	var page: Control = CreateScene.instantiate()
	var fake: Array = ["--adapter", "fake"]
	page.call("setup", {"jobs": root, "dry": true, "now": 1795289400.0, "menu_list": list, "flags": {"run": fake, "resume": fake, "change": fake}})
	tree.root.add_child(page)
	page.call("open")
	await tree.process_frame
	var has: Callable = func(name: String) -> bool:
		var n: Node = page.find_child(name, true, false)
		return n != null and (n as CanvasItem).is_visible_in_tree()
	var press: Callable = func(name: String) -> bool:
		var b: BaseButton = page.find_child(name, true, false) as BaseButton
		if b != null:
			b.pressed.emit()
		return b != null
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true

	# 4. the done screen opens the Versions screen; Esc goes back; one version has no Versions button
	page.call("show_job", job)
	var on_done: bool = page.call("shown_screen") == "done" and has.call("Versions")
	press.call("Versions")
	var sheet: bool = page.call("shown_screen") == "versions" and has.call("Version3") and has.call("Version2") and has.call("Version1") and not has.call("Version4") and not has.call("Play")
	page.call("_unhandled_input", esc)
	var back: bool = page.call("shown_screen") == "done" and has.call("Play")
	var one: String = IterateChecks._job(root.path_join("v-one"), [], ["0.1.0"])
	page.call("show_job", one)
	var none: bool = page.call("shown_screen") == "done" and not has.call("Versions")
	check.call("create.versions.screen: a done game of 3 versions has a Versions button; it shows the versions screen with rows Version3..Version1; Esc goes back to done; a game of one version has no Versions button",
		on_done and sheet and back and none, "done %s, sheet %s, back %s, one-version %s" % [str(on_done), str(sheet), str(back), str(none)])

	# 5. Play on a row plays that version; a version whose folder is gone says so and has no Play
	var gone: String = three(root.path_join("v-gone"))
	page.call("show_job", gone)
	press.call("Versions")
	var pressed1: bool = press.call("PlayVersion1")
	var launched: PackedStringArray = page.get("last_launch")
	_rm_pack(gone.path_join("promoted/game.penguin_push@0.1.1"))
	page.call("show_job", gone)
	press.call("Versions")
	var row2: Node = page.find_child("Version2", true, false)
	var said: String = " ".join(row2.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) if row2 != null else ""
	check.call("create.versions.play: Play on version 1 launches its own folder (promoted/game.penguin_push); a version whose folder is gone has no Play and says it is not on disk",
		pressed1 and launched == Dungeons.launch_args(gone.path_join("promoted/game.penguin_push")) and row2 != null and not has.call("PlayVersion2") and has.call("PlayVersion3") and said.contains("not on disk"),
		"launch %s; row 2 says '%s'" % [str(launched), said])

	# 6. Keep in the menu: the person's row on that version and a pin beside the list; the pin holds over a newer
	# promotion; Follow the newest lets it go
	var kept: String = three(root.path_join("v-keep"))
	page.call("show_job", kept)
	press.call("Versions")
	var pressed_keep: bool = press.call("KeepVersion2")
	var urows: Array = Dungeons.read_user(list)["dungeons"]
	var on_v2: Callable = func(want: String) -> bool:
		var r: Dictionary = Dungeons.user_row(kept, list)
		return not r.is_empty() and str(r["pack"]) == kept.path_join("promoted/game.penguin_push" + want)
	var row_ok: bool = urows.size() == 1 and on_v2.call("@0.1.1") and str((urows[0] as Dictionary).get("job", "")) == kept
	var pins_file: String = list.get_base_dir().path_join("create.pins.json")
	var pins: Variant = JSON.parse_string(FileAccess.get_file_as_string(pins_file)) if FileAccess.file_exists(pins_file) else null
	var pin_ok: bool = pins is Dictionary and (pins as Dictionary).keys().size() == 2 and str(pins.get("schema", "")) == "tl.create.pins/1" and pins.get("pins") == [{"job": kept, "version": "0.1.1"}]
	var bad: String = root.path_join("lists-bad/create.pins.json")
	DirAccess.make_dir_recursive_absolute(bad.get_base_dir())
	var bf: FileAccess = FileAccess.open(bad, FileAccess.WRITE)
	bf.store_string(JSON.stringify({"schema": "tl.create.pins/1", "pins": [{"job": kept, "version": "0.1.1", "colour": "red"}, {"job": job, "version": "0.1.0"}]}))
	bf.close()
	var rb: Dictionary = V.call("read_pins", bad) if V != null else {}
	var refused: bool = rb.get("ok", true) == false and (rb.get("pins", []) as Array).size() == 1 and str((rb["pins"][0] as Dictionary).get("job", "")) == job
	page.call("_read_job")
	var held: bool = on_v2.call("@0.1.1")
	append(kept, [{"type": "change_requested", "text": "make it snow"}, {"type": "job_state", "state": "running", "reason": "change request"},
		{"type": "promoted", "packId": "game.penguin_push", "version": "0.1.3", "dest": "promoted/game.penguin_push@0.1.3"}, {"type": "job_state", "state": "done", "reason": "promoted 0.1.3"}])
	var p4: String = kept.path_join("promoted/game.penguin_push@0.1.3")
	DirAccess.make_dir_recursive_absolute(p4)
	var pf: FileAccess = FileAccess.open(p4.path_join("pack.json"), FileAccess.WRITE)
	pf.store_string(JSON.stringify({"id": "game.penguin_push", "version": "0.1.3"}))
	pf.close()
	page.call("_read_job")
	var held4: bool = on_v2.call("@0.1.1") and int(JobModel.read_job(kept, 0.0)["promotions"].size()) == 4
	page.call("_rebuild")
	var pressed_follow: bool = press.call("FollowNewest")
	page.call("_read_job")
	var followed: bool = on_v2.call("@0.1.3")
	var after: Variant = JSON.parse_string(FileAccess.get_file_as_string(pins_file)) if FileAccess.file_exists(pins_file) else null
	var unpinned: bool = after is Dictionary and ((after as Dictionary).get("pins", [null]) as Array).is_empty()
	check.call("create.versions.keep: Keep in the menu writes the person's row on @0.1.1 and a pin (tl.create.pins/1, unknown keys refused); the row stays on @0.1.1 after 0.1.3 is promoted; Follow the newest drops the pin and the row moves to @0.1.3",
		pressed_keep and row_ok and pin_ok and refused and held and held4 and pressed_follow and followed and unpinned,
		"keep %s row %s pin %s (%s) refused %s held %s/%s follow %s moved %s unpinned %s" % [str(pressed_keep), str(row_ok), str(pin_ok), str(pins), str(refused), str(held), str(held4), str(pressed_follow), str(followed), str(unpinned)])

	# GUARD (create.iterate.menu): an older version listed without a pin still moves to the newest on the next read
	var free: String = three(root.path_join("v-free"))
	Dungeons.add_user(free.path_join("promoted/game.penguin_push"), "Penguin Push", free, list)
	page.call("show_job", free)
	var moved: Dictionary = Dungeons.user_row(free, list)
	check.call("create.versions.guard.follow: a version listed without a pin (another job pinned in the same list) moves to the newest promotion when the job is read",
		not moved.is_empty() and str(moved["pack"]).ends_with("@0.1.2"), str(moved))

	# GUARD (create.iterate.change, the c9-done stills): the done screen keeps its controls; one version shows no Versions
	page.call("show_job", job)
	var title: String = (page.find_child("GameTitle", true, false) as Label).text if has.call("GameTitle") else ""
	var three_ok: bool = has.call("Play") and has.call("AddMenu") and has.call("ChangeBox") and has.call("SendChange") and title.contains("version 3")
	page.call("show_job", ProjectSettings.globalize_path("res://ui/fixtures/create/c9-done"))
	var c9: bool = has.call("Ready") and has.call("Play") and has.call("ChangeBox") and not has.call("Versions") and not (page.find_child("GameTitle", true, false) as Label).text.contains("version")
	check.call("create.versions.guard.done: the done screen keeps Play, Add to menu, the change box and 'version 3'; c9-done (one version) draws as before, no Versions button",
		three_ok and c9, "title '%s'; c9 %s" % [title, str(c9)])
	page.queue_free()
	return true
