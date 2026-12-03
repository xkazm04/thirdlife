extends SceneTree
## WP-10-06 (2 Dec 2026): Create's waits say what is happening (selftest block 892, create.wait.*). Headless, a fixed
## clock, fixture logs (ui/fixtures/create), nothing started:
##   godot --headless --path engine --script res://ui/create/create_wait_case.gd
##   .design  c13's log cut after 2, 3, 4, 5, 6 and 7 events: Thinking says, in order, "Finding the idea", "Writing the
##            design", "A second pair of eyes checks it", "Taking in the check", "Checking it once more", "Finishing the
##            pitch"; LeaveLine is there each time
##   .build   c5: ProgressLine "1 of 5 parts built", EtaLine "Designer's guess: ... so far.", LeaveLine
##   .pause   c5 with a budget pause after it: the words of a person ("this hour's limit"), no digit run of the log
##   .launch  the game Play started still runs (a stand-in pid: this process's own): Play is disabled and says so; the
##            process gone, a poll gives Play back
##   .door    a real door whose Foreman is missing: DoorLine shows, GO is disabled, pressing it starts nothing
## Prints PASS / FAIL create.wait.* lines and a trailer "[create-wait] n passed, m failed".

const CreateScene = preload("res://ui/create/create.tscn")
const FIX: String = "res://ui/fixtures/create"

var passed: int = 0
var failed: int = 0


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		passed += 1
		print("PASS %s" % name)
	else:
		failed += 1
		print("FAIL %s: %s" % [name, detail])


func _initialize() -> void:
	_run.call_deferred()


func _page(o: Dictionary) -> Control:
	var page: Control = CreateScene.instantiate()
	var base: Dictionary = {"jobs": ProjectSettings.globalize_path("user://tl_create_wait/jobs"), "dry": true, "now": 1795289400.0,
		"flags": {"new": ["--adapter", "fake"], "plan": [], "run": [], "resume": []}}
	base.merge(o, true)
	page.call("setup", base)
	root.add_child(page)
	page.call("open")
	return page


func _text(page: Node, name: String) -> String:
	var n: Node = page.find_child(name, true, false)
	if n == null or not (n as CanvasItem).is_visible_in_tree():
		return ""
	return (n as Label).text if n is Label else ((n as Button).text if n is Button else "(shown)")


func _cut(src: String, n: int, dir: String, tail: String = "") -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var lines: PackedStringArray = FileAccess.get_file_as_string(ProjectSettings.globalize_path(FIX).path_join(src).path_join("job.jsonl")).strip_edges().split("\n")
	var f: FileAccess = FileAccess.open(dir.path_join("job.jsonl"), FileAccess.WRITE)
	f.store_string("\n".join(lines.slice(0, n)) + "\n" + tail)
	f.close()
	return dir


func _run() -> void:
	await process_frame
	var tmp: String = ProjectSettings.globalize_path("user://tl_create_wait")
	_rm(tmp)
	var page: Control = _page({})
	await process_frame
	# .design
	var want: Array = ["Finding the idea", "Writing the design", "A second pair of eyes checks it", "Taking in the check",
		"Checking it once more", "Finishing the pitch"]
	var got: Array = []
	var leave: int = 0
	var history: int = 0
	for n: int in range(2, 8):
		page.call("show_job", _cut("c13-quality-hold", n, tmp.path_join("design-%d" % n)))
		got.append(_text(page, "Thinking"))
		if not _text(page, "LeaveLine").is_empty():
			leave += 1
		if not _text(page, "History").is_empty():
			history += 1
	# three earlier designs in the jobs root (c2's brief came 50 s after its start): the history line, read once
	var hist: String = tmp.path_join("hist")
	for i: int in 3:
		_cut("c2-pitch", 4, hist.path_join("earlier-%d" % i))
	var hp: Control = _page({"jobs": hist})
	await process_frame
	hp.call("show_job", _cut("c13-quality-hold", 2, tmp.path_join("design-hist")))
	var hl: String = _text(hp, "History")
	hp.queue_free()
	_check("create.wait.design: the design room's step in words as its runs finish (c13 cut at 2..7 events), that the person may leave, and the history line only from three earlier designs",
		got == want and leave == 6 and history == 0 and hl == "Your last designs took about 1 minute",
		"steps %s (want %s); LeaveLine on %d of 6; History with no earlier design on %d; with three: '%s'" % [str(got), str(want), leave, history, hl])
	# .build
	page.call("show_job", ProjectSettings.globalize_path(FIX).path_join("c5-building"))
	var pl: String = _text(page, "ProgressLine")
	var eta: String = _text(page, "EtaLine")
	var bl: String = _text(page, "LeaveLine")
	_check("create.wait.build: building shows the parts built, the designer's guess and the time so far, and that the person may leave (c5)",
		pl == "1 of 5 parts built" and eta.begins_with("Designer's guess: ") and eta.ends_with(" so far.") and not bl.is_empty(),
		"ProgressLine '%s', EtaLine '%s', LeaveLine '%s'" % [pl, eta, bl])
	# .pause
	var head: String = "{\"v\":1,\"seq\":%d,\"ts\":\"2026-11-21T19:20:00.000Z\",\"job\":\"penguin-push-20261121-1\","
	var tail: String = (head % 23) + "\"type\":\"budget\",\"policy\":{\"kind\":\"tokens_per_hour\",\"limit\":3000000},\"state\":\"paused\",\"reason\":\"3000000 tokens used this hour\"}\n" \
		+ (head % 24) + "\"type\":\"job_state\",\"state\":\"paused\",\"reason\":\"budget: 3000000 tokens used this hour\"}\n"
	page.call("show_job", _cut("c5-building", 22, tmp.path_join("budget"), tail))
	var said: String = ""
	var shown: Node = page.find_child("PauseLine", true, false)
	if shown != null:
		said = (shown.get_child(0) as Label).text
	var all_words: String = str(page.get("job").get("job_reason", ""))
	var digits: bool = false
	for item: Array in (load("res://ui/create/create_model.gd").screen_words(page)["items"] as Array):
		if str(item[1]).contains("3000000"):
			digits = true
	_check("create.wait.pause: a budget pause in a person's words, no digit run of the log (%s)" % all_words,
		said == "Paused: the builders reached this hour's limit. They can go on later." and not digits, "PauseLine '%s'; the log's figure on screen: %s" % [said, str(digits)])
	# .launch
	page.call("show_job", ProjectSettings.globalize_path(FIX).path_join("c9-done"))
	page.set("_play_pid", OS.get_process_id())
	page.call("_rebuild")
	var play: Button = page.find_child("Play", true, false) as Button
	var while_on: bool = play != null and play.disabled and play.text == "Playing in the other window"
	page.set("_play_pid", 2147483000)        # a pid no process holds: the game was closed
	page.call("_poll")
	play = page.find_child("Play", true, false) as Button
	var after: bool = play != null and not play.disabled and play.text == "Play" and int(page.get("_play_pid")) == 0
	_check("create.wait.launch: Play says the game runs in the other window and waits; when it ends Play comes back",
		while_on and after, "while running: %s; after: %s" % [str(while_on), str(after)])
	page.queue_free()
	await process_frame
	# .door
	var dp: Control = _page({"dry": false, "door": {"cli": tmp.path_join("no-foreman/cli.js")}})
	await process_frame
	var go_b: Button = dp.find_child("Go", true, false) as Button
	var line: String = _text(dp, "DoorLine")
	dp.set("sentence", "a penguin pushes rivals off the ice")
	dp.call("go")
	var d: RefCounted = dp.get("door")
	var nothing: bool = (d.get("started") as Array).is_empty() and (d.get("dry_steps") as Array).is_empty()
	_check("create.wait.door: no Foreman on this computer: the idea screen says so at once, GO is disabled, nothing is started",
		line == "The builders are not set up on this computer, so new games cannot be made here." and go_b != null and go_b.disabled and nothing,
		"DoorLine '%s', GO disabled %s, started %d" % [line, str(go_b != null and go_b.disabled), (d.get("started") as Array).size()])
	dp.queue_free()
	await process_frame
	_rm(tmp)
	print("[create-wait] %d passed, %d failed" % [passed, failed])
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
