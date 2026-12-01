extends RefCounted
## challenge-2026-12-01 ui-A: how a person's change ends, read by the Foreman's own boundary (foreman/src/changeend.ts:
## the first promotion after the change makes it; a job ending without one ends it not made, failed or cancelled), on
## Create, the game sheet and the job model. Run by create_checks.gd (ui.sh selftest and the kernel selftest block 630).
## The logs are the shared corpus ui/fixtures/changes/endings.json, which the Foreman's test change_endings.test.ts reads
## too: both readers are pinned to one set of endings. Headless, the door dry; jobs are written under `tmp`.

const JobModel = preload("res://ui/job_model.gd")
const Model = preload("res://ui/create/create_model.gd")
const CreateScene = preload("res://ui/create/create.tscn")
const GameChanges = preload("res://ui/editor/game_changes.gd")
const IterateChecks = preload("res://ui/create/create_iterate_checks.gd")

const CHECKS: int = 7
const CORPUS: String = "res://ui/fixtures/changes/endings.json"
const TEXT: String = "make the penguins faster"


static func corpus() -> Dictionary:
	var out: Dictionary = {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CORPUS))
	if data is Dictionary:
		for c: Variant in (data as Dictionary).get("cases", []):
			if c is Dictionary:
				out[str((c as Dictionary)["name"])] = c
	return out


## The corpus case's log written as a job directory under `tmp`, read as the panel and Create read it.
static func job_of(tmp: String, case: Dictionary) -> Dictionary:
	var dir: String = tmp.path_join("ui-a-endings").path_join(str(case["name"]))
	DirAccess.make_dir_recursive_absolute(dir)
	var lines: PackedStringArray = []
	for e: Variant in case["events"]:
		lines.append(JSON.stringify(e))
	var f: FileAccess = FileAccess.open(dir.path_join("job.jsonl"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return JobModel.read_job(dir, 0.0)


## The person's change rows as the corpus writes them: {seq, outcome, version when made}.
static func rows(job: Dictionary) -> String:
	var out: Array = []
	for c: Dictionary in Model.person_changes(job):
		var r: Dictionary = {"seq": int(c["seq"]), "outcome": str(c["outcome"])}
		if not str(c.get("version", "")).is_empty():
			r["version"] = str(c["version"])
		out.append(r)
	return JSON.stringify(out)


static func expected(case: Dictionary) -> String:
	var out: Array = []
	for x: Dictionary in case["expect"]:
		var r: Dictionary = {"seq": int(x["seq"]), "outcome": str(x["outcome"])}
		if x.has("version"):
			r["version"] = str(x["version"])
		out.append(r)
	return JSON.stringify(out)


static func run(tree: SceneTree, check: Callable, tmp: String) -> bool:
	var cases: Dictionary = corpus()
	var jobs: Dictionary = {}
	for n: String in cases:
		jobs[n] = job_of(tmp, cases[n])
	var empty: Dictionary = {"changes": []}
	var ask2: Dictionary = jobs.get("asktwice", empty)
	var fin: Dictionary = jobs.get("final-unmade", empty)
	var then: Dictionary = jobs.get("unmade-then-made", empty)
	var two: Dictionary = jobs.get("two-in-one-run", empty)

	# 1. asktwice.ts:56 then foreman.ts:1850: a package promoted again with "the change was NOT made", the job done
	var c1: Array = ask2["changes"]
	check.call("create.ending.asktwice: a change the package asked about twice ends not made (the job done without a promotion), version empty",
		c1.size() == 1 and str(c1[0]["outcome"]) == "not made" and str(c1[0]["version"]) == "", str(c1))

	# 2. foreman.ts:1888: the final verification spent; no "change not finished" note: the job's reason says why
	var note: String = Model.change_note(fin)
	var lines: PackedStringArray = note.split("\n")
	var reason: String = str(fin.get("job_reason", ""))
	var c2: Array = fin["changes"]
	check.call("create.ending.final-unmade: the final verification spent ends the change not made; Create says it could not be made and the job's reason, in its words, why",
		c2.size() == 1 and str(c2[0]["outcome"]) == "not made" and lines.size() == 2 and lines[0].begins_with("Your last change could not be made: “" + TEXT)
		and lines[1].begins_with("the final verification still fails at bot (V4)") and reason.contains(lines[1].trim_suffix("…")), "rows %s; note '%s'" % [str(c2), note])

	# 3. changeend.ts: a job ending without a promotion closes the change in flight; the next change is made on its own
	check.call("create.ending.unmade-then-made: a change the job ended without promoting is not made; the next change is made at 0.1.2",
		rows(then) == "[{\"outcome\":\"not made\",\"seq\":10},{\"outcome\":\"made\",\"seq\":20,\"version\":\"0.1.2\"}]", rows(then))

	# 4. two person changes before one promotion: both are in it
	check.call("create.ending.two-in-one-run: two changes sent before one promotion are both made at 0.1.1",
		rows(two) == "[{\"outcome\":\"made\",\"seq\":10,\"version\":\"0.1.1\"},{\"outcome\":\"made\",\"seq\":14,\"version\":\"0.1.1\"}]", rows(two))

	# 5. the page (a dry door, a fixed clock): Change it on a done game, then the asktwice ending reaches the log
	var dir: String = tmp.path_join("ui-a-jobs").path_join("ui-a-page")
	IterateChecks._job(dir, [], ["0.1.0"])
	var page: Control = CreateScene.instantiate()
	var fake: Array = ["--adapter", "fake"]
	page.call("setup", {"jobs": tmp.path_join("ui-a-jobs"), "dry": true, "now": 1795289400.0, "menu_list": tmp.path_join("ui-a-dungeons.user.json"), "flags": {"change": fake, "resume": fake}})
	tree.root.add_child(page)
	page.call("open")
	await tree.process_frame
	page.call("show_job", dir)
	(page.find_child("ChangeBox", true, false) as LineEdit).text = TEXT
	(page.find_child("SendChange", true, false) as BaseButton).pressed.emit()
	var sent: String = str(page.call("shown_screen"))
	var asked: int = int(JobModel.read_job(dir, 0.0)["last_seq"]) + 1
	var ending: Array = []
	for e: Dictionary in (cases.get("asktwice", {"events": []}) as Dictionary)["events"]:
		if int(e["seq"]) < 10:
			continue
		var x: Dictionary = e.duplicate(true)
		for k: String in ["v", "seq", "ts", "job"]:
			x.erase(k)
		if str(x["type"]) == "reopened":
			x["reason"] = "change request (event %d)" % asked
		ending.append(x)
	IterateChecks._job(dir, ending, ["0.1.0"])
	page.call("_poll")
	await tree.process_frame
	var cn: Label = page.find_child("ChangeNote", true, false) as Label
	var said: String = cn.text if cn != null else ""
	check.call("create.ending.page-settles: after Change it, an ending without a promotion settles the page on done with 'Your last change could not be made'",
		sent == "building" and str(page.call("shown_screen")) == "done" and said.begins_with("Your last change could not be made"), "sent %s; then %s; note '%s'" % [sent, str(page.call("shown_screen")), said])
	page.queue_free()

	# 6. the game sheet pairs its sent change with the log's row: not made, never in flight
	var out: PackedStringArray = GameChanges.outcomes([{"key": "speed", "to": "fast", "text": TEXT}], ask2["changes"])
	check.call("create.ending.sheet-outcome: the game sheet's sent change reads not made on the asktwice log", Array(out) == ["not made"], str(out))

	# 7. the corpus: every case's person rows are the rows the Foreman's changeOutcomes gives (change_endings.test.ts)
	var bad: PackedStringArray = []
	for n: String in cases:
		if rows(jobs[n]) != expected(cases[n]):
			bad.append("%s: %s, corpus %s" % [n, rows(jobs[n]), expected(cases[n])])
	check.call("create.ending.corpus: the job model reads each of the %d logs of ui/fixtures/changes/endings.json to the rows the Foreman's changeOutcomes gives" % cases.size(),
		cases.size() == 8 and bad.is_empty(), "; ".join(bad))
	return true
