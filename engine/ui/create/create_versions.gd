extends RefCounted
## challenge-2026-12-01 ui-B: the Versions screen of Create's done page. Each change a person makes is a new version, and
## the Foreman keeps every one (contracts/JOB.md: each later promotion goes to promoted/<pack id>@<version>/; earlier
## promotions are kept), writing a "what changed in v<n>" note before each 2nd or later promotion
## (foreman/src/fastchange.ts whatChangedNote) and a hand-check report per seq (reports/hand-checks-s<seq>.json). This
## module reads them per version and draws one row each: what was asked, what changed, the balance it moved, what was not
## made, who wins its hand check; Play on any version; Keep one in the menu.
##
## Keep writes the person's dungeon list (kernel/dungeon/dungeons.gd add_user) and a pin in create.pins.json beside the
## list (schema tl.create.pins/1: {schema, pins: [{job, version}]}, unknown keys refused): the done page's menu row then
## stays on that version (follow_menu) until the person picks "Follow the newest". Read-only on jobs: nothing in a job
## directory is written. Drawn on the page like create_juice.gd (create_build.gd stays under its size budget).

const JobModel = preload("res://ui/job_model.gd")
const Model = preload("res://ui/create/create_model.gd")
const Notes = preload("res://ui/create/create_notes.gd")
const Kit = preload("res://ui/create/create_kit.gd")
const Dungeons = preload("res://kernel/dungeon/dungeons.gd")

const WHAT_CHANGED := "[foreman] what changed in v"
const PINS_SCHEMA := "tl.create.pins/1"
const PINS_FILE := "create.pins.json"
const PAGE: int = 5


# ---------------------------------------------------------------- the versions of a job

## One row per promotion, newest first: {seq, n, version, dir, exists, asked[], changed, lines[], hands, current, first}.
## A version's window is the log after the promotion before it up to its own promotion: its notes and hand check are
## read there. A person's change that ended unmade is a slim row in order: {seq, unmade: true, asked[], outcome, why}.
static func rows(job: Dictionary) -> Array:
	var proms: Array = job.get("promotions", [])
	var dir: String = str(job.get("dir", "")).replace("\\", "/")
	var mine: Array = Model.person_changes(job)
	var out: Array = []
	var lo: int = -1
	for i: int in proms.size():
		var p: Dictionary = proms[i]
		var hi: int = int(p.get("seq", 0))
		var v: String = str(p.get("version", ""))
		var dest: String = str(p.get("dest", ""))
		var d: String = dir.path_join(dest) if dest.begins_with("promoted/") else ""
		var asked: Array = []
		for c: Dictionary in mine:
			if str(c.get("outcome", "")) == "made" and str(c.get("version", "")) == v:
				asked.append(str(c.get("text", "")))
		var row: Dictionary = {"seq": hi, "n": i + 1, "version": v, "dir": d, "exists": not d.is_empty() and FileAccess.file_exists(d.path_join("pack.json")),
			"asked": asked, "changed": "", "lines": [], "hands": "", "current": i == proms.size() - 1, "first": i == 0}
		for n: Variant in job.get("notes", []):
			var s: int = int((n as Dictionary).get("seq", 0)) if n is Dictionary else -1
			if s <= lo or s > hi:
				continue
			var t: String = str((n as Dictionary).get("text", ""))
			if t.begins_with(WHAT_CHANGED):
				var parts: PackedStringArray = t.split("\n")
				row["changed"] = changed_words(parts[0])
				for k: int in range(1, parts.size()):
					_add(row["lines"], parts[k])
			elif t.begins_with(Notes.BALANCE_MOVED) or t.begins_with(Notes.NOT_MADE):
				_add(row["lines"], t.get_slice("\n", 0))
		for h: Dictionary in job.get("hand_checks", []):
			if int(h.get("seq", 0)) > lo and int(h.get("seq", 0)) <= hi:
				row["hands"] = hands_words(h.get("summary", {}))
		out.append(row)
		lo = hi
	for c: Dictionary in mine:
		if str(c.get("outcome", "")) in ["not made", "failed", "cancelled"]:
			out.append({"seq": int(c.get("seq", 0)), "unmade": true, "asked": [str(c.get("text", ""))], "outcome": str(c["outcome"]), "why": str(c.get("why", ""))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) > int(b["seq"]))
	return out


## The what-changed note's first line after its header and the person's words: "<keys before -> after>; files: ...".
static func changed_words(first: String) -> String:
	var rest: String = first.substr(first.find(": ") + 2) if first.contains(": ") else first
	if rest.begins_with("asked \"") and rest.contains("\"; "):
		rest = rest.substr(rest.find("\"; ") + 3)
	return rest.strip_edges()


## A note line in a person's words, once per version: the Foreman's balance line without its lead, "Not made: ...".
static func _add(lines: Array, raw: String) -> void:
	var t: String = raw.strip_edges().trim_prefix("[foreman] ")
	if t.begins_with(Notes.BALANCE_MOVED.trim_prefix("[foreman] ")):
		t = t.substr(Notes.BALANCE_MOVED.length() - 10)
		t = t.substr(0, 1).to_upper() + t.substr(1)
	elif t.begins_with(Notes.NOT_MADE.trim_prefix("[foreman] ")):
		t = "Not made: " + t.substr(Notes.NOT_MADE.length() - 10)
	if not t.is_empty() and not lines.has(t):
		lines.append(t)


## Who wins a hand check (tl.hand-checks/1 rows), in JobModel.HAND_WORDS words: "a newcomer wins 11 of 20; ...".
static func hands_words(summary: Dictionary) -> String:
	var parts: PackedStringArray = []
	for r: Variant in summary.get("rows", []):
		if not (r is Dictionary) or not JobModel.HAND_WORDS.has(str((r as Dictionary).get("hand", ""))):
			continue
		var n: int = int(r.get("seeds", summary.get("seeds", 0)))
		var who: String = JobModel.HAND_WORDS[str(r["hand"])]
		parts.append(("%s wins %d of %d" if bool(r.get("ok", false)) else "%s won only %d of %d") % [who, int(r.get("wins", 0)), n])
	return "; ".join(parts)


# ---------------------------------------------------------------- the pin: a version the person keeps in the menu

static func pins_path(list: String) -> String:
	return (list if not list.is_empty() else Dungeons.user_path()).replace("\\", "/").get_base_dir().path_join(PINS_FILE)


## {ok, pins: [{job, version}], errors}. A missing file is no pins; an unknown key is an error (that pin is left out).
static func read_pins(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": true, "pins": [], "errors": []}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or str((d as Dictionary).get("schema", "")) != PINS_SCHEMA or not ((d as Dictionary).get("pins") is Array):
		return {"ok": false, "pins": [], "errors": ["%s: not a %s file {schema, pins: [...]}" % [path.get_file(), PINS_SCHEMA]]}
	var errors: Array = []
	for k: Variant in (d as Dictionary).keys():
		if not k in ["schema", "pins"]:
			errors.append("unknown key '%s' (unknown keys are errors)" % str(k))
	var out: Array = []
	for p: Variant in d["pins"]:
		var bad: bool = not (p is Dictionary) or (p as Dictionary).keys().any(func(k: Variant) -> bool: return not k in ["job", "version"])
		if bad or typeof(p.get("job")) != TYPE_STRING or typeof(p.get("version")) != TYPE_STRING or str(p["job"]).is_empty() or str(p["version"]).is_empty():
			errors.append("a pin is {job, version}, no other key: %s" % JSON.stringify(p))
			continue
		out.append({"job": str(p["job"]), "version": str(p["version"])})
	return {"ok": errors.is_empty(), "pins": out, "errors": errors}


static func _key(job_dir: String) -> String:
	return job_dir.replace("\\", "/").trim_suffix("/")


static func pinned(job_dir: String, list: String) -> String:
	for p: Dictionary in read_pins(pins_path(list))["pins"]:
		if str(p["job"]) == _key(job_dir):
			return str(p["version"])
	return ""


static func _write_pins(job_dir: String, version: String, list: String) -> String:
	var path: String = pins_path(list)
	var pins: Array = (read_pins(path)["pins"] as Array).filter(func(p: Dictionary) -> bool: return str(p["job"]) != _key(job_dir))
	if not version.is_empty():
		pins.append({"job": _key(job_dir), "version": version})
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "cannot write %s" % path
	f.store_line(JSON.stringify({"schema": PINS_SCHEMA, "pins": pins}, " "))
	f.close()
	return ""


## Keep this version in the menu: the person's row on its folder, and a pin so later promotions leave it there.
static func keep(job: Dictionary, job_dir: String, row: Dictionary, list: String) -> String:
	var listed: Dictionary = Dungeons.user_row(job_dir, list)
	var err: String = Dungeons.add_user(str(row["dir"]), str(listed.get("title", job.get("title", "My game"))), job_dir, list)
	return err if not err.is_empty() else _write_pins(job_dir, str(row["version"]), list)


static func unpin(job_dir: String, list: String) -> String:
	return _write_pins(job_dir, "", list) if not pinned(job_dir, list).is_empty() else ""


## E4's rule with the pin (create_build.gd _follow_menu_row): a listed game moves to its newest promotion, unless the
## person keeps a version that is still on disk and still the row's; a pin the row has left is dropped.
static func follow_menu(job: Dictionary, job_dir: String, list: String) -> void:
	var row: Dictionary = Dungeons.user_row(job_dir, list)
	if row.is_empty():
		return
	var pin: String = pinned(job_dir, list)
	if not pin.is_empty():
		for r: Dictionary in rows(job):
			if str(r.get("version", "")) == pin and bool(r["exists"]) and str(row["pack"]) == str(r["dir"]):
				return
		unpin(job_dir, list)
	var newest: String = Model.play_dir(job).replace("\\", "/").trim_suffix("/")
	if str(row["pack"]) != newest:
		Dungeons.add_user(newest, str(row["title"]), job_dir, list)


# ---------------------------------------------------------------- the screen (drawn on the page, as create_juice.gd)

static func open(page: Control) -> void:
	page.set("showing_versions", true)
	page.set("versions_page", 0)
	page.call("_rebuild")


## The top bar's Versions button on the done screen of a game with two versions or more.
static func top_button(page: Control, job: Dictionary) -> void:
	if Model.version_n(job) < 2:
		return
	var b: Button = page.call("_button", "Versions", "Versions", "story", Kit.CREAM, Vector2(Kit.W - 634, 18), Vector2(190, 54), 22)
	b.tooltip_text = "Every version of this game: what changed, play any, keep one in the menu"
	b.pressed.connect(open.bind(page))
	(page.get("_body") as Control).add_child(b)


static func sheet(page: Control) -> void:
	var job: Dictionary = page.get("job")
	var job_dir: String = page.get("job_dir")
	var list: String = page.get("menu_list")
	var body: Control = page.get("_body")
	var t: Label = page.call("_label", "Versions of " + JobModel.one_line(str(job.get("title", "")), 34), 46, 950, Kit.HONEY, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
	t.name = "VersionsTitle"
	page.call("_place", t, Vector2(0, 92))
	var back: Button = page.call("_button", "VersionsBack", "The game", "back", Kit.CREAM, Vector2(Kit.W - 634, 18), Vector2(190, 54), 22)
	back.pressed.connect(func() -> void:
		page.set("showing_versions", false)
		page.call("_rebuild"))
	body.add_child(back)
	var all: Array = rows(job)
	var pages: int = ceili(float(all.size()) / PAGE)
	var at: int = clampi(int(page.get("versions_page")), 0, maxi(0, pages - 1))
	page.set("versions_page", at)
	var pin: String = pinned(job_dir, list)
	var listed: Dictionary = Dungeons.user_row(job_dir, list)
	var y: float = 168.0
	for r: Dictionary in all.slice(at * PAGE, at * PAGE + PAGE):
		y += _unmade_row(page, r, y) if r.get("unmade", false) == true else _version_row(page, r, y, pin, listed)
	if pages > 1:
		var py: float = 168.0 + PAGE * 88.0 + 14.0
		var pl: Label = page.call("_label", "Page %d of %d  ·  %d versions" % [at + 1, pages, Model.version_n(job)], 22, 700, Kit.MUTED, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
		pl.name = "VersionsPage"
		page.call("_place", pl, Vector2(0, py + 14))
		for d: Array in [["VersionsNewer", "Newer", "back", 140.0, -1], ["VersionsOlder", "Older", "arrow", 940.0, 1]]:
			if (int(d[4]) < 0 and at > 0) or (int(d[4]) > 0 and at < pages - 1):
				var nb: Button = page.call("_button", d[0], d[1], d[2], Kit.CREAM, Vector2(float(d[3]), py), Vector2(200, 56), 22)
				nb.pressed.connect(func() -> void:
					page.set("versions_page", at + int(d[4]))
					page.call("_rebuild"))
				body.add_child(nb)


## One version: its number, what was asked, what changed and its lines, who wins; Play; Keep in the menu.
static func _version_row(page: Control, r: Dictionary, y: float, pin: String, listed: Dictionary) -> float:
	var n: int = int(r["n"])
	var p: Panel = Panel.new()
	p.name = "Version%d" % n
	p.add_theme_stylebox_override("panel", page.call("_box", Kit.HONEY_LIGHT if bool(r["current"]) else Kit.PAPER, Kit.INK, 4, 16, 8))
	p.position = Vector2(140, y)
	p.size = Vector2(1000, 76)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var said: String = "The first build" if bool(r["first"]) else ", ".join((r["asked"] as Array).map(func(a: String) -> String: return "“%s”" % a))
	if said.is_empty():
		said = "A version the Foreman made"
	var what: PackedStringArray = []
	for s: String in [str(r["changed"])] + Array(r["lines"]):
		if not s.is_empty():
			what.append(s)
	p.tooltip_text = "\n".join(PackedStringArray([said]) + what + PackedStringArray([str(r["hands"])] if not str(r["hands"]).is_empty() else []))
	(page.get("_body") as Control).add_child(p)
	var num: Label = page.call("_label", "v%d" % n, 30, 950, Kit.INK, 70, HORIZONTAL_ALIGNMENT_CENTER)
	num.position = Vector2(12, 16)
	p.add_child(num)
	var head: Label = page.call("_label", JobModel.one_line(said, 44) + "  ·  " + str(r["version"]) + ("  ·  newest" if bool(r["current"]) else ""), 22, 850, Kit.INK)
	_fit(head, Vector2(92, 3), 496.0)
	p.add_child(head)
	var mid: Label = page.call("_label", JobModel.one_line(" · ".join(what), 66), 17, 700, Color(Kit.INK, 0.78))
	_fit(mid, Vector2(92, 29), 496.0)
	p.add_child(mid)
	var foot: String = ("not on disk" if not bool(r["exists"]) else "") + ("  ·  " if not bool(r["exists"]) and not str(r["hands"]).is_empty() else "") + str(r["hands"])
	var low: Label = page.call("_label", JobModel.one_line(foot, 70), 16, 700, Kit.RED.darkened(0.3) if not bool(r["exists"]) else Color(Kit.INK, 0.62))
	_fit(low, Vector2(92, 49), 496.0)
	p.add_child(low)
	if not bool(r["exists"]):
		return 88.0
	var play: Button = page.call("_button", "PlayVersion%d" % n, "Play", "play", Kit.HONEY, Vector2(600, 10), Vector2(150, 56), 22)
	play.pressed.connect(func() -> void: page.call("launch", str(r["dir"])))
	p.add_child(play)
	var job_dir: String = page.get("job_dir")
	var list: String = page.get("menu_list")
	var on_it: bool = str(listed.get("pack", "")) == str(r["dir"])
	if on_it and pin == str(r["version"]):
		var fb: Button = page.call("_button", "FollowNewest", "Follow newest", "redo", Kit.GREEN, Vector2(764, 10), Vector2(224, 56), 20)
		fb.tooltip_text = "Kept in the menu. Press to let the menu play the newest version again"
		fb.pressed.connect(func() -> void:
			unpin(job_dir, list)
			page.call("_follow_menu_row")
			page.call("_rebuild"))
		p.add_child(fb)
	elif on_it:
		var il: Label = page.call("_label", "In the menu", 20, 850, Kit.GREEN.darkened(0.45), 224, HORIZONTAL_ALIGNMENT_CENTER)
		il.name = "InMenu%d" % n
		il.position = Vector2(764, 24)
		p.add_child(il)
	else:
		var kb: Button = page.call("_button", "KeepVersion%d" % n, "Keep in menu", "plus", Kit.CREAM, Vector2(764, 10), Vector2(224, 56), 20)
		kb.tooltip_text = "Keep this version in the main menu's Dungeons, also after later changes"
		kb.pressed.connect(func() -> void:
			var err: String = keep(page.get("job"), job_dir, r, list)
			page.set("message", "" if err.is_empty() else "Not kept in the menu: " + err)
			page.call("_rebuild"))
		p.add_child(kb)
	return 88.0


## One line of a row, cut with an ellipsis at `w` (the row's buttons start right of it).
static func _fit(l: Label, at: Vector2, w: float) -> void:
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.position = at
	l.size = Vector2(w, l.get_minimum_size().y)


## A change that was not made, between the versions it fell between: its words and why.
static func _unmade_row(page: Control, r: Dictionary, y: float) -> float:
	var p: Panel = Panel.new()
	p.name = "Unmade%d" % int(r["seq"])
	p.add_theme_stylebox_override("panel", page.call("_box", Kit.NIGHT_DEEP.lightened(0.12), Kit.ORANGE, 3, 14))
	p.position = Vector2(200, y)
	p.size = Vector2(880, 40)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.tooltip_text = str(r["why"])
	(page.get("_body") as Control).add_child(p)
	var why: String = JobModel.one_line(str(r["why"]).trim_prefix("the change was NOT made: "), 60)
	var l: Label = page.call("_label", JobModel.one_line("Not made: “%s”" % JobModel.one_line(str((r["asked"] as Array)[0]), 40) + ("  ·  " + why if not why.is_empty() else ""), 110), 17, 700, Kit.ORANGE)
	l.position = Vector2(18, 8)
	p.add_child(l)
	return 52.0
