extends RefCounted
## E4: Create's My games screen, drawn on the page (create_build.gd keeps a one-line forwarder for each name code and
## cases call: open_games, _games, games_turn, move_to_base, open_game). Moved here by WP-10-02 (2 Dec 2026) so the
## build screens have room under the size budget; the screen, its node names and what its buttons do are unchanged.

const Model = preload("res://ui/create/create_model.gd")
const JobModel = preload("res://ui/job_model.gd")
const Kit = preload("res://ui/create/create_kit.gd")
const Icon = preload("res://ui/create/icon.gd")
const Dungeons = preload("res://kernel/dungeon/dungeons.gd")

## 26 Nov (the owner: "Create has no pagination, so I cannot access the games"): My games shows PAGE games a page;
## Newer and Older (and Page Up / Page Down) turn the pages, and the line between them says which page of how many.
const PAGE: int = 5


static func open(page: Control) -> void:
	page.set("showing_games", true)
	page.set("games_page", 0)
	var root: String = str(page.get("jobs_root"))
	page.set("games_rows", Model.games(root) if not root.is_empty() else [])
	page.call("_rebuild")


static func draw(page: Control) -> void:
	var body: Control = page.get("_body")
	var rows: Array = page.get("games_rows")
	var t: Label = page.call("_label", "My games", 46, 950, Kit.HONEY, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
	t.name = "GamesTitle"
	page.call("_place", t, Vector2(0, 92))
	if rows.is_empty():
		var none: Label = page.call("_label", "Nothing made yet: say a game and press Go.", 26, 700, Kit.MUTED, Kit.W, HORIZONTAL_ALIGNMENT_CENTER)
		none.name = "NoGames"
		page.call("_place", none, Vector2(0, 300))
		return
	var pages: int = ceili(float(rows.size()) / PAGE)
	var at_page: int = clampi(int(page.get("games_page")), 0, pages - 1)
	page.set("games_page", at_page)
	var first: int = at_page * PAGE
	var n: int = mini(PAGE, rows.size() - first)
	var menu_list: String = str(page.get("menu_list"))
	for i: int in n:
		var g: Dictionary = rows[first + i]
		var in_menu: bool = not Dungeons.user_row(str(g["dir"]), menu_list).is_empty()
		var row: Button = page.call("_button", "Game%d" % i, "", "", Kit.PAPER, Vector2(140, 168 + float(i) * 88), Vector2(1000, 76), 24)
		row.tooltip_text = str(g["sentence"])
		row.pressed.connect(Callable(page, "open_game").bind(str(g["dir"])))
		body.add_child(row)
		var glyph: String = {"done": "play", "phase_done": "hold", "failed": "cross", "pitch": "story", "designing": "time"}.get(str(g["screen"]), "build")
		var ic: Icon = Icon.new(glyph, 52)
		ic.disc = {"done": Kit.GREEN, "phase_done": Kit.ORANGE, "failed": Kit.RED}.get(str(g["screen"]), Kit.BLUE)
		ic.position = Vector2(14, 12)
		ic.size = Vector2(52, 52)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var tl: Label = page.call("_label", JobModel.one_line(str(g["title"]), 34), 26, 850, Kit.INK, 470)
		tl.name = "GameName"
		tl.position = Vector2(84, 18)
		row.add_child(tl)
		var behind: bool = str(g["screen"]) == "done" and int(g.get("behind", 0)) > 0
		var builds: String = "  ·  %d builds" % int(g["builds"]) if int(g.get("builds", 1)) > 1 else ""
		var wl: Label = page.call("_label", str(g["word"]) + builds + ("  ·  in the menu" if in_menu else ""), 21, 700, Color(Kit.INK, 0.7), 420 - (210 if behind else 0), HORIZONTAL_ALIGNMENT_RIGHT)
		wl.name = "GameState"
		wl.position = Vector2(560, 24)
		row.add_child(wl)
		if behind:
			# H2: the base got better after this game was made: one control moves it to the newest base (foreman rebase)
			var nb: Button = page.call("_button", "Base%d" % i, "Newest base", "redo", Kit.HONEY, Vector2(784, 10), Vector2(204, 56), 20)
			nb.tooltip_text = "Move this game to the newest base: its cartridge, rules, skin and match stay; it plays as it is until the new version has passed its checks."
			nb.pressed.connect(Callable(page, "move_to_base").bind(str(g["dir"]), str(g["title"])))
			row.add_child(nb)
	if pages > 1:
		var at: float = 168 + PAGE * 88 + 14
		var pl: Label = page.call("_label", "Page %d of %d  ·  %d games" % [at_page + 1, pages, rows.size()], 22, 700, Kit.MUTED, Kit.W - 720.0, HORIZONTAL_ALIGNMENT_CENTER)
		pl.name = "GamesPage"
		page.call("_place", pl, Vector2(360, at + 14))   # 7 Dec: between Newer and Older, not under them (census overlap)
		if at_page > 0:
			var nb: Button = page.call("_button", "GamesNewer", "Newer", "back", Kit.CREAM, Vector2(140, at), Vector2(200, 56), 22)
			nb.pressed.connect(Callable(page, "games_turn").bind(-1))
			body.add_child(nb)
		if at_page < pages - 1:
			var ob: Button = page.call("_button", "GamesOlder", "Older", "arrow", Kit.CREAM, Vector2(940, at), Vector2(200, 56), 22)
			ob.pressed.connect(Callable(page, "games_turn").bind(1))
			body.add_child(ob)


## Turns My games a page (-1 newer, +1 older).
static func turn(page: Control, by: int) -> void:
	page.set("games_page", int(page.get("games_page")) + by)
	page.call("_rebuild")


## H2 (25 Nov): a finished game moves to the newest base (foreman_door.gd rebase). My games stays open; its row says
## "Moving to the newest base" while the Foreman verifies, then "Ready, version n+1" (or the old version, with a note).
static func move_to_base(page: Control, dir: String, title: String) -> void:
	var door: Object = page.get("door")
	var err: String = door.call("rebase", dir)
	page.set("message", err if not err.is_empty() and not bool(door.get("dry")) else "Moving “%s” to the newest base: it plays as it is until the new version has passed its checks." % JobModel.one_line(title, 40))
	var root: String = str(page.get("jobs_root"))
	page.set("games_rows", Model.games(root) if not root.is_empty() else [])
	page.call("_rebuild")


## Reopens a game at the state its log is in: play and change it, pass a waiting phase, continue a stopped build.
static func open_game(page: Control, dir: String) -> void:
	page.set("showing_games", false)
	print("[create] my games: open %s" % dir)
	page.call("show_job", dir)              # create.gd (the subclass) reads the job
