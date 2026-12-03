extends RefCounted
## WP-10-06 (2 Dec 2026): Create's waits say what is happening. The words are pure static functions of the job picture
## (ui/job_model.gd + ui/job_v2.gd); the drawing helpers take the page and draw through its own makers, as
## create_juice.gd does (kept here so the page stays under its size budget). Nothing here invents a figure: no percent
## the job does not have, no history line from fewer than three earlier designs, no time the designer did not guess.

const Model = preload("res://ui/create/create_model.gd")
const JobModel = preload("res://ui/job_model.gd")
const Kit = preload("res://ui/create/create_kit.gd")

const DESIGN_LEAVE := "You can leave this page. The work goes on; find it in My games."
const BUILD_LEAVE := "You can leave; find it in My games."   # the building screen's budget is 75 words (create_checks.gd)
const DOOR_WORDS := "The builders are not set up on this computer, so new games cannot be made here."
const PLAYING := "Playing in the other window"
const HISTORY_JOBS := 8                 # the most recently changed jobs the history line reads
const HISTORY_MIN := 3                  # fewer earlier designs than this: no line


## The design room's step, by the last finished run (the next one is at work): {n: 1..3, words}. The roles are the
## transcript names of the job-level builder runs since the last brief (job_v2.gd design_roles): concept, designer,
## design_review; round 2 of the review is final (contracts/JOB.md). An unknown role falls back to the count of runs.
static func design_step(job: Dictionary) -> Dictionary:
	var roles: Array = job.get("design_roles", [])
	if roles.is_empty():
		return {"n": 1, "words": "Finding the idea"}
	var last: String = str(roles.back())
	var seen: int = roles.count(last)
	match last:
		"concept":
			return {"n": 2, "words": "Writing the design"}
		"designer":
			return {"n": 3, "words": "A second pair of eyes checks it" if seen == 1 else "Checking it once more"}
		"design_review":
			return {"n": 3, "words": "Taking in the check" if seen == 1 else "Finishing the pitch"}
	return {"n": 2, "words": "Writing the design"} if roles.size() == 1 else {"n": 3, "words": "A second pair of eyes checks it"}


## A pause in a person's words: [line, the log's own reason under it or ""] (decision 5 of WP-10-06).
static func pause_words(job: Dictionary) -> Array:
	var reason: String = str(job.get("job_reason", ""))
	if str(job.get("pause_kind", "")) == "budget":
		return ["Paused: the builders reached this hour's limit. They can go on later.", ""]
	if reason.begins_with("spend:"):
		return ["Paused: this build has used more than was planned. Continue lets it go on.", ""]
	if reason.begins_with("foreman error:"):
		return ["Paused: the builders hit a problem of their own. Continue tries again.", ""]
	if reason.contains("machine") or reason.contains("busy"):
		return ["Paused: this computer is busy. The build can go on later.", ""]
	return ["Paused.", JobModel.one_line(reason, 90)]


## The designer's guess, time first and parts second, no tokens: "About 8 hours to build (9 parts)"; "" without a time.
static func estimate_line(est: Dictionary) -> String:
	if int(est.get("wallMinutes", 0)) <= 0:
		return ""
	return Model.estimate_words({"wallMinutes": est["wallMinutes"], "packages": est.get("packages", 0)})


## The building screen's line: "Designer's guess: 45 minutes. 13:45 so far." ("" when the brief had no time). The plan's
## longer words put c5's screen at 81 words over its budget of 75.
static func eta_words(job: Dictionary, elapsed: float) -> String:
	var est: Dictionary = job.get("estimate", {}) if job.get("estimate", {}) is Dictionary else {}
	if int(est.get("wallMinutes", 0)) <= 0:
		return ""
	var time: String = Model.estimate_words({"wallMinutes": est["wallMinutes"]}).trim_prefix("About ").trim_suffix(" to build")
	return "Designer's guess: %s. %s so far." % [time, JobModel.fmt_time(elapsed)]


## "2 of 5 parts built" (job_model's done and total); "" before the plan.
static func progress_words(job: Dictionary) -> String:
	var total: int = int(job.get("total", 0))
	return "%d of %d parts built" % [int(job.get("done", 0)), total] if total > 0 else ""


## The median minutes from a job's start to its first brief over the most recently changed jobs of `root` (not `except`);
## -1 when fewer than HISTORY_MIN of them reached a brief (0: under a minute, as fake-adapter fixtures are).
static func history_minutes(root: String, except: String) -> int:
	var dirs: Array = []
	for d: String in JobModel.list_job_dirs(root):
		if d.replace("\\", "/") != except.replace("\\", "/"):
			dirs.append([FileAccess.get_modified_time(d.path_join("job.jsonl")), d])
	dirs.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var spans: Array = []
	for row: Array in dirs.slice(0, HISTORY_JOBS):
		var t0: float = 0.0
		for e: Dictionary in JobModel.read_events(str(row[1]))["events"]:
			var t: String = str(e.get("type", ""))
			if t == "job_created" and t0 == 0.0:
				t0 = JobModel.ts_unix(str(e.get("ts", "")))
			elif t == "brief_set" and t0 > 0.0:
				spans.append((JobModel.ts_unix(str(e.get("ts", ""))) - t0) / 60.0)
				break
	if spans.size() < HISTORY_MIN:
		return -1
	spans.sort()
	var mid: int = spans.size() / 2
	var m: float = float(spans[mid]) if spans.size() % 2 == 1 else (float(spans[mid - 1]) + float(spans[mid])) * 0.5
	return roundi(m)


# ---------------------------------------------------------------- drawn on the page

## Designing: three step dots above `Thinking` (which shows the step's words), LeaveLine and History under the clock.
static func designing(page: Control, t: Label) -> void:
	var job: Dictionary = page.get("job")
	var step: Dictionary = design_step(job)
	t.text = str(step["words"])
	var body: Control = page.get("_body")
	for i: int in 3:
		var dot: Panel = Panel.new()
		dot.name = "Step%d" % (i + 1)
		dot.add_theme_stylebox_override("panel", page.call("_box", Kit.HONEY if i < int(step["n"]) else Kit.NIGHT_DEEP, Kit.HONEY, 3, 9))
		dot.position = Vector2(Kit.W * 0.5 - 50.0 + float(i) * 40.0, 440)
		dot.size = Vector2(18, 18)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(dot)
	var leave: Label = page.call("_label", DESIGN_LEAVE, 22, 600, Kit.MUTED, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
	leave.name = "LeaveLine"
	page.call("_place", leave, Vector2(0, 572))
	var key: String = str(page.get("job_dir"))
	var cache: Dictionary = page.get("wait_history")
	if not cache.has(key):                      # read once when the screen opens, never polled
		var root: String = str(page.get("jobs_root"))
		cache[key] = history_minutes(root, key) if not root.is_empty() else -1
	var m: int = int(cache[key])
	if m >= 0:
		var said: String = "under a minute" if m == 0 else ("about 1 minute" if m == 1 else "about %d minutes" % m)
		var h: Label = page.call("_label", "Your last designs took " + said, 20, 600, Kit.MUTED, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
		h.name = "History"
		page.call("_place", h, Vector2(0, 610))


## Building: a thin bar and ProgressLine between the "Soon" line and the tiles; EtaLine and LeaveLine along the foot.
static func building(page: Control) -> void:
	var job: Dictionary = page.get("job")
	var body: Control = page.get("_body")
	var words: String = progress_words(job)
	if not words.is_empty():
		var bar: Panel = Panel.new()
		bar.name = "ProgressBar"
		bar.add_theme_stylebox_override("panel", page.call("_box", Kit.NIGHT_DEEP, Kit.NIGHT_LINE, 2, 6))
		bar.position = Vector2(50, 356)
		bar.size = Vector2(400, 14)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(bar)
		var f: float = clampf(float(job.get("done", 0)) / maxf(1.0, float(job.get("total", 1))), 0.0, 1.0)
		if f > 0.0:
			var fill: Panel = Panel.new()
			fill.add_theme_stylebox_override("panel", page.call("_box", Kit.GREEN, Kit.GREEN, 0, 6))
			fill.position = Vector2(2, 2)
			fill.size = Vector2(396.0 * f, 10)
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_child(fill)
		var pl: Label = page.call("_label", words, 20, 700, Kit.PAPER, 400)
		pl.name = "ProgressLine"
		page.call("_place", pl, Vector2(470, 348))
	var eta: String = eta_words(job, float(page.call("_elapsed")))
	if not eta.is_empty():
		var el: Label = page.call("_label", eta, 18, 600, Kit.MUTED, 590)
		el.name = "EtaLine"
		page.call("_place", el, Vector2(50, 678))
		page.set("_eta", el)
	var ll: Label = page.call("_label", BUILD_LEAVE, 18, 600, Kit.MUTED, 590, HORIZONTAL_ALIGNMENT_RIGHT)
	ll.name = "LeaveLine"
	page.call("_place", ll, Vector2(Kit.W - 640, 678))


## A pause other than a phase, a question or a quality hold: its words, and the log's reason under them at 16 px.
static func paused(page: Control) -> void:
	var w: Array = pause_words(page.get("job"))
	var c: Control = page.call("_callout", str(w[0]), Vector2(50, 556), "pause", Kit.ORANGE)
	c.name = "PauseLine"
	if not str(w[1]).is_empty():
		var r: Label = page.call("_label", str(w[1]), 16, 600, Kit.MUTED, 900)
		r.name = "PauseReason"
		page.call("_place", r, Vector2(240, 572))


## Play and Try it while the game they started still runs: disabled, and saying so.
static func playing(page: Control, b: Button) -> void:
	var pid: int = int(page.get("_play_pid"))
	if pid > 0 and OS.is_process_running(pid):
		b.disabled = true
		b.text = PLAYING
		b.add_theme_font_size_override("font_size", 22)


## The idea screen when the builders cannot be reached (a real door, not a dry one): DoorLine, and GO disabled.
static func door(page: Control, go_b: Button) -> void:
	var d: RefCounted = page.get("door")
	if d == null or bool(d.get("dry")):
		return
	if not bool(d.get("available")):
		d.call("check")                         # the screen opened: look again (a Foreman built since)
	if bool(d.get("available")):
		return
	go_b.disabled = true
	var l: Label = page.call("_label", DOOR_WORDS, 18, 700, Kit.ORANGE, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
	l.name = "DoorLine"
	page.call("_place", l, Vector2(0, 306))
