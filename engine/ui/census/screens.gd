extends RefCounted
## WP-10-01 (2 Dec 2026): every 2D screen a player of the exe can reach, built headless for the census
## (ui/census/census_case.gd). `ids()` lists them; `build(id, tree, tmp)` adds that screen to the tree, opened as a person
## meets it, and returns its root (the case waits two frames, scans and frees it). Create is built from the fixture job
## logs (ui/fixtures/create) with a dry door, as ui/create/create_checks.gd `_page` builds it; jobs it needs that no
## fixture holds are written under `tmp`. Not here: the panel, the workbench and the village board (not in the exe).
## WP-10-04: the dungeon frame's load, pause and refuse cards (kernel/dungeon/cards.gd), built as the frame builds them.

const Menu: GDScript = preload("res://boot/menu.gd")
const Card: GDScript = preload("res://kernel/dungeon/results_card.gd")
const CreateScene = preload("res://ui/create/create.tscn")
const IterateChecks = preload("res://ui/create/create_iterate_checks.gd")
const Cards: GDScript = preload("res://kernel/dungeon/cards.gd")

const FIXTURES: String = "res://ui/fixtures/create"
const STUB: String = "res://seeds/seed_wall"
const TAG: String = "build 2026-12-02 03:00 · 1a2b3c4d"

## id -> what it is (the order is the census's order).
const SCREENS: Dictionary = {
	"menu.main": "the main menu", "menu.dungeons": "the Dungeons list: 12 games, a long title, a game with three variations",
	"card.results": "the results card after a won game, six things unlocked",
	"card.load": "the dungeon's load card", "card.pause": "the dungeon's pause card: three levels, nine controls",
	"card.refuse": "the card of a game that cannot be opened",
	"create.idea": "Create: the sentence box", "create.drawer": "Create: the sentence box, More open",
	"create.designing": "c1", "create.pitch": "c2", "create.sheet": "c2, the orca's sheet open",
	"create.building": "c5", "create.phase_done": "c6", "create.hold": "c6, the hold note open", "create.done": "c9",
	"create.done_notes": "c9 + a made change with four balance notes", "create.failed": "c10",
	"create.design_failed": "c11", "create.quality": "c13", "create.question": "c5 + a question, paused",
	"create.games": "My games, twelve games", "create.error": "a job whose log is empty",
}


static func ids() -> Array:
	return SCREENS.keys()


static func dir_of(name: String) -> String:
	return ProjectSettings.globalize_path(FIXTURES).path_join(name)


## Adds screen `id` to the tree, opened, and returns its root (null for an unknown id).
static func build(id: String, tree: SceneTree, tmp: String) -> Node:
	match id:
		"menu.main", "menu.dungeons":
			var m: CanvasLayer = Menu.new()
			tree.root.add_child(m)
			m.call("open", _menu_rows(), TAG, true)
			if id == "menu.dungeons":
				m.call("_show_list")
			return m
		"card.results":
			var c: CanvasLayer = Card.new()
			tree.root.add_child(c)
			c.call("open", {"trophies": {"title": "Penguin Push", "plays": 3, "wins": 2, "best": 5, "won": true,
				"unlocked": ["parts:bench", "parts:light_mast", "parts:brick_wall", "stamps:star", "shapes:1", "mats:12"]}})
			return c
		"card.load", "card.pause", "card.refuse":
			var layer: CanvasLayer = CanvasLayer.new()
			tree.root.add_child(layer)
			layer.add_child(_frame_card(id, layer))
			return layer
	if not id.begins_with("create."):
		return null
	var jobs: String = tmp.path_join("jobs")
	if id == "create.games":
		jobs = tmp.path_join("games")
		for i: int in 12:
			_titled(jobs.path_join("game-%02d" % i), "Game number %d of the census" % (i + 1))
	var page: Control = CreateScene.instantiate()
	page.call("setup", {"jobs": jobs, "dry": true, "now": 1795289400.0, "try_stub": ProjectSettings.globalize_path(STUB),
		"menu_list": tmp.path_join("dungeons.user.json"), "flags": {"new": ["--adapter", "fake"], "plan": [], "run": [], "resume": []}})
	tree.root.add_child(page)
	page.call("open")
	match id:
		"create.drawer":
			page.set("drawer_open", true)
			page.call("_rebuild")
		"create.designing": page.call("show_job", dir_of("c1-designing"))
		"create.pitch": page.call("show_job", dir_of("c2-pitch"))
		"create.sheet":
			page.call("show_job", dir_of("c2-pitch"))
			page.call("expand", "orca")
		"create.building": page.call("show_job", dir_of("c5-building"))
		"create.phase_done": page.call("show_job", dir_of("c6-phase-done"))
		"create.hold":
			page.call("show_job", dir_of("c6-phase-done"))
			page.set("holding", true)
			page.call("_rebuild")
		"create.done": page.call("show_job", dir_of("c9-done"))
		"create.done_notes": page.call("show_job", _done_notes(tmp.path_join("done-notes")))
		"create.failed": page.call("show_job", dir_of("c10-failed"))
		"create.design_failed": page.call("show_job", dir_of("c11-design-failed"))
		"create.quality": page.call("show_job", dir_of("c13-quality-hold"))
		"create.question":
			page.call("show_job", IterateChecks._copy_job("c5-building", tmp.path_join("question"), [
				{"type": "question", "package": "penguin_moves", "text": "Should the penguin slide further on the ice when it dives?"},
				{"type": "job_state", "state": "paused", "reason": "waiting for answers: penguin_moves"}]))
		"create.games": page.call("open_games")
		"create.error":
			var d: String = tmp.path_join("empty")
			DirAccess.make_dir_recursive_absolute(d)
			FileAccess.open(d.path_join("job.jsonl"), FileAccess.WRITE).close()
			page.call("show_job", d)
	return page


## WP-10-04: one of the dungeon frame's cards, with the words a person meets in bumper-kart football.
static func _frame_card(id: String, layer: CanvasLayer) -> Control:
	match id:
		"card.load":
			var l: Control = Cards.loading("Bumper-kart football", "")
			(l.find_child("Step", true, false) as Label).text = "building its parts  (2 of 5: gen/art_hook.gd)"
			return l
		"card.pause":
			var c: RefCounted = Cards.new()
			layer.set_meta(&"cards", c)                # the card's buttons call into it: keep it alive with the layer
			return c.call("pause", {"title": "Bumper-kart football", "back": "Leave", "level": 0,
				"levels": [["ROOKIE", "t_level_rookie"], ["PRO", "t_level_pro"], ["ALL-STAR", "t_level_allstar"]],
				"controls": [["W S", "drive"], ["A D", "steer"], ["Shift", "boost"], ["Space", "jump; again with a direction: flip"],
					["C", "ball camera"], ["R", "new match, after the whistle"], ["1 2 3", "level"], ["H", "hints"], ["Tab", "score"]]}, {})
	return Cards.message("Penguin Push", "Penguin Push cannot be opened as a dungeon: it does not pass lint (3 finding(s)); first: scripts/main.gd uses a class the kernel does not offer",
		"refused", "Leave", Callable())


## Twelve games for the Dungeons list: one title of 80 characters, one game with three variations.
static func _menu_rows() -> Array:
	var rows: Array = []
	for i: int in 12:
		rows.append({"title": "Game %02d" % i, "dir": "C:/census/game%02d" % i, "look": "default"})
	rows[3]["title"] = "The very long name of a game that a person typed in Create without stopping at all"
	rows[5]["choices"] = [{"variant": "rookie", "version": "0.1.2", "dir": "C:/census/v0"},
		{"variant": "regular", "version": "0.1.2", "dir": "C:/census/v1"}, {"variant": "pro", "version": "0.1.2", "dir": "C:/census/v2"}]
	rows[5]["pick"] = 0
	rows[7]["mine"] = true
	return rows


## A copy of the done fixture under its own title (My games folds builds of one title into one row).
static func _titled(dir: String, title: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var text: String = FileAccess.get_file_as_string(dir_of("c9-done").path_join("job.jsonl")).strip_edges()
	var f: FileAccess = FileAccess.open(dir.path_join("job.jsonl"), FileAccess.WRITE)
	f.store_string(text.replace("\"title\":\"Penguin Push\"", "\"title\":\"%s\"" % title) + "\n")
	f.close()


## The done fixture after a change was made: four balance notes on it.
static func _done_notes(dir: String) -> String:
	var note: Callable = func(text: String) -> Dictionary:
		return {"type": "note", "package": "penguin_moves", "round": 2, "text": "[foreman] balance moved by your change: " + text}
	return IterateChecks._copy_job("c9-done", dir, [
		{"type": "change_requested", "text": "make the orca faster"}, {"type": "job_state", "state": "running", "reason": "change request"},
		note.call("built as you asked; the gulls side now wins 3 of 3 of the Foreman's test rounds (was 1 of 3). Say \"make it fairer\" to tune it."),
		note.call("built as you asked; matches now run longer (the Foreman's test needed about 2 times the frames it planned). Say \"make matches shorter\" to tune it."),
		note.call("built as you asked; the orca now catches the penguin in 4 of 5 rounds (was 2 of 5)."),
		note.call("built as you asked; the first goal now comes after 40 seconds (was 25)."),
		{"type": "promoted", "packId": "game.penguin_push", "version": "0.1.1", "dest": "promoted/game.penguin_push@0.1.1"},
		{"type": "job_state", "state": "done", "reason": "promoted 0.1.1"}])
