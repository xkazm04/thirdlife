extends CanvasLayer
## L4 (night of 21 Nov): the main menu of the exe. World / Dungeons / Create / Quit, over the crisp sky in the broadcast
## kit's look (7 Dec: look_ui.gd kit_*: dark plates, the yellow rule and focus fill, Roboto at the kit's type scale), keyboard (arrows or W/S, Enter or Space, Esc back) and mouse. boot.gd makes one each time
## the menu is shown and frees it when the person picks something; it decides what a pick does.
##
##   open(rows, tag, create_ok)   rows: [{title, look?, pack_id?, dir}] ("" dir: this build does not carry it)
##   signals: world, dungeon(index), create, quit
## No class_name; no kernel class is used by name.

signal world
signal dungeon(index: int)
signal create
signal quit

const UI: GDScript = preload("res://kernel/dungeon/look_ui.gd")
const Dungeon: GDScript = preload("res://kernel/dungeon/dungeon.gd")
const TINTS: Array = ["#3a724c", "#dc4238", "#5c6478", "#e8742c", "#754bb6", "#b9794a"]

var rows: Array = []
var _main: Control = null
var _list: Control = null
var _first_main: Button = null
var _first_list: Button = null
var _screen: Control = null
## L4c: the menu is laid out for 1920 x 1080 and scaled to the window: by the window's height (7 Dec: a 1024 x 768 window
## keeps its text at the 1280 x 720 size), by its width only when that leaves less than MIN_W design units, never above
## 1; the screen keeps the window's shape in those units, so the sky fills it and nothing overlaps.
const DESIGN: Vector2 = Vector2(1920, 1080)
const MIN_W: float = 1440.0
const Kit: GDScript = preload("res://kernel/api/tl_hud_broadcast.gd")   # the broadcast kit's colours (read only)


func _init() -> void:
	name = "Menu"
	layer = 90


func open(dungeon_rows: Array, tag: String, create_ok: bool) -> void:
	rows = dungeon_rows
	var root: Control = Control.new()
	root.name = "Screen"
	_screen = root
	add_child(root)
	_fit()
	root.get_viewport().size_changed.connect(_fit)
	root.add_child(UI.sky_backdrop())
	var cols: HBoxContainer = HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 96
	cols.offset_right = -96
	cols.offset_top = 96
	cols.offset_bottom = -120
	cols.add_theme_constant_override("separation", 72)
	root.add_child(cols)
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(480, 0)
	left.add_theme_constant_override("separation", 12)
	cols.add_child(left)
	left.add_child(_over_sky(UI.kit_label("Third Life", 96, "black", Kit.TEXT, 30), 10))
	left.add_child(_over_sky(UI.kit_label("a world to shape, and games to enter", 30), 6))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	left.add_child(gap)
	var plate: PanelContainer = UI.kit_card()             # the buttons on the kit's plate (readable over any sky)
	left.add_child(plate)
	_main = VBoxContainer.new()
	_main.name = "Main"
	_main.add_theme_constant_override("separation", 12)
	plate.add_child(_main)
	_first_main = _add(_main, "World", "the village: walk, enter its games", func() -> void: world.emit())
	var dn: Button = _add(_main, "Dungeons", "a game on its own: hockey, parkour, ...", _show_list)
	dn.focus_entered.connect(func() -> void: _list.visible = true)      # a preview of the list; Enter goes into it
	if create_ok:
		_add(_main, "Create", "describe a game; the builder makes it", func() -> void: create.emit())
	else:
		var b: Button = _add(_main, "Create (coming tonight)", "", Callable())
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	_add(_main, "Quit", "", func() -> void: quit.emit())
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_list = _make_list()
	_list.visible = false
	right.add_child(_list)
	for b: Node in _main.get_children():
		if b.name != "Dungeons":
			(b as Control).focus_entered.connect(func() -> void: _list.visible = false)
	var keys: Label = UI.kit_label("arrows or W S  choose      A D  pages      Q E  variant      Enter  open      Esc  back", UI.TEXT_PX)
	var strip: PanelContainer = PanelContainer.new()       # the key line on a dark plate, as the kit's key strip sits
	strip.name = "Keys"
	strip.add_theme_stylebox_override("panel", UI.kit_plate(Color(Kit.PANEL, 0.85), 4, Vector2(UI.GRID * 2, UI.GRID / 2)))
	strip.add_child(keys)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	strip.offset_left = 96
	strip.offset_top = -84
	strip.offset_bottom = -48
	root.add_child(strip)
	if not tag.is_empty():
		var t: Label = _over_sky(UI.kit_label(tag, UI.TEXT_PX), 4)
		t.name = "BuildTag"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		t.offset_left = -360
		t.offset_right = -14
		t.offset_top = 10
		root.add_child(t)
	_first_main.grab_focus.call_deferred()


## A text over the sky: the kit's letters with an ink outline so they read on the sky's light and dark ends.
static func _over_sky(l: Label, outline: int) -> Label:
	l.add_theme_color_override("font_outline_color", Kit.INK)
	l.add_theme_constant_override("outline_size", outline)
	return l


func _fit() -> void:
	if _screen == null or not _screen.is_inside_tree():
		return
	var vp: Vector2 = _screen.get_viewport().get_visible_rect().size
	var k: float = minf(1.0, vp.y / DESIGN.y)
	if vp.x / maxf(k, 0.0001) < MIN_W:
		k = vp.x / MIN_W
	_screen.position = Vector2.ZERO
	_screen.scale = Vector2(k, k)
	_screen.size = vp / k


## The scale the screen is drawn at now (selftest 640 reads it).
func fit_scale() -> float:
	return _screen.scale.x if _screen != null else 1.0


func _add(box: Control, text: String, hint: String, on_press: Callable) -> Button:
	var b: Button = UI.kit_button(text)
	b.name = text.split(" ")[0]
	if not hint.is_empty():
		b.tooltip_text = hint
	if on_press.is_valid():
		b.pressed.connect(on_press)
	box.add_child(b)
	return b


## 26 Nov (the owner: no way "to browse through dozens of games"): the list shows PAGE rows at a time; Previous / Next
## (and Left / Right, A / D, Page Up / Page Down) turn the pages, and the line between them says which page of how many.
const PAGE: int = 5
var page: int = 0
var _rows_box: VBoxContainer = null
var _pager: HBoxContainer = null
var _back: Button = null


func _make_list() -> Control:
	var card: PanelContainer = UI.kit_card()
	card.name = "Dungeons"
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.GRID)
	card.add_child(v)
	v.add_child(UI.kit_label("Dungeons", 45, "black", Kit.TEXT, 30))
	var sub: Label = UI.kit_label("each game alone: its own camera, HUD and look; the world is unloaded", UI.TEXT_PX, "bold_condensed", Kit.DIM)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	_rows_box = VBoxContainer.new()
	_rows_box.name = "Rows"
	_rows_box.add_theme_constant_override("separation", UI.GRID)
	v.add_child(_rows_box)
	_pager = HBoxContainer.new()
	_pager.name = "Pager"
	_pager.add_theme_constant_override("separation", UI.GRID)
	v.add_child(_pager)
	_back = UI.kit_button("Back", 30)
	_back.name = "Back"
	_back.pressed.connect(_show_main)
	v.add_child(_back)
	_fill_page()
	return card


func pages() -> int:
	return maxi(1, ceili(float(rows.size()) / PAGE))


## Turns the list a page (-1 back, +1 on) and puts the focus on its first game.
func turn(by: int) -> void:
	var to: int = clampi(page + by, 0, pages() - 1)
	if to == page:
		return
	page = to
	_fill_page()
	_first_list.grab_focus()


func _fill_page() -> void:
	for c: Node in _rows_box.get_children() + _pager.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	_first_list = null
	if rows.is_empty():
		_rows_box.add_child(UI.kit_label("no dungeon is listed (engine/boot/dungeons.json)", UI.TEXT_PX))
	for i: int in range(page * PAGE, mini(rows.size(), (page + 1) * PAGE)):
		var r: Dictionary = rows[i]
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", UI.GRID)
		line.add_child(_icon(r, i))
		var b: Button = UI.kit_button(_row_text(r), 30)   # E4: the person's own; 28 Nov: the name, then version and variant
		b.name = "Dungeon%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 96)
		b.clip_text = true                                   # a long title ends in "..." and never widens the card
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = str(r["title"])
		if str(r.get("dir", "")).is_empty():
			b.text = "%s
not in this build" % str(r["title"])
			b.disabled = true
		else:
			b.pressed.connect(func() -> void: dungeon.emit(i))
			if _first_list == null:
				_first_list = b
		line.add_child(b)
		_rows_box.add_child(line)
	if pages() > 1:
		var prev: Button = UI.kit_button("Previous", UI.TEXT_PX)
		prev.name = "Previous"
		prev.disabled = page == 0
		prev.pressed.connect(turn.bind(-1))
		_pager.add_child(prev)
		var at: Label = UI.kit_label("page %d of %d  ·  %d games" % [page + 1, pages(), rows.size()], UI.TEXT_PX, "bold_condensed", Kit.DIM)
		at.name = "Page"
		at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_pager.add_child(at)
		var nxt: Button = UI.kit_button("Next", UI.TEXT_PX)
		nxt.name = "Next"
		nxt.disabled = page == pages() - 1
		nxt.pressed.connect(turn.bind(1))
		_pager.add_child(nxt)
	if _first_list == null:
		_first_list = _back


## 28 Nov (the owner: "keep there only game names, version can be another metadata"; "one version and if
## modes/variations, then possibility to switch inside"): the first line is the game's name; the second its version, who
## made it, and, when the game has variations (row "choices", hub.gd), which one Enter opens: Q / E switch it.
func _row_text(r: Dictionary) -> String:
	var parts: Array = []
	var choices: Array = r.get("choices", [])
	var pick: int = int(r.get("pick", 0))
	var ver: String = str((choices[pick] as Dictionary).get("version", "")) if not choices.is_empty() else str(r.get("version", ""))
	if not ver.is_empty():
		parts.append("v" + ver)
	parts.append("made by you in Create" if r.get("mine", false) == true else "look: " + str(r.get("look", "default")))
	if choices.size() > 1:
		parts.append("%s  (Q E: %d of %d)" % [str((choices[pick] as Dictionary)["variant"]), pick + 1, choices.size()])
	return "%s\n%s" % [str(r["title"]), "  ·  ".join(parts)]


## Switches row i to its next (+1) or previous (-1) variation: Enter then opens that one (hub.gd reads row "dir").
func cycle_variant(i: int, by: int) -> void:
	if i < 0 or i >= rows.size():
		return
	var r: Dictionary = rows[i]
	var choices: Array = r.get("choices", [])
	if choices.size() < 2:
		return
	var pick: int = posmod(int(r.get("pick", 0)) + by, choices.size())
	r["pick"] = pick
	r["dir"] = str((choices[pick] as Dictionary)["dir"])
	r["pack_id"] = str((choices[pick] as Dictionary).get("pack_id", ""))
	var b: Button = _rows_box.find_child("Dungeon%d" % i, true, false) as Button
	if b != null:
		b.text = _row_text(r)


## The still the person last saw in that dungeon (user://dungeon_stills), else a letter tile.
func _icon(r: Dictionary, i: int) -> Control:
	var p: String = Dungeon.still_path(str(r.get("pack_id", ""))) if not str(r.get("pack_id", "")).is_empty() else ""
	if not p.is_empty() and FileAccess.file_exists(p):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			var tr: TextureRect = TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.custom_minimum_size = Vector2(170, 96)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			return tr
	var words: PackedStringArray = str(r["title"]).split(" ", false)
	var mono: String = (words[0].left(1) + (words[1].left(1) if words.size() > 1 and words[1].length() > 0 and words[1][0] != "|" and words[1][0] != ":" else "")).to_upper()
	var tile: PanelContainer = PanelContainer.new()       # a letter tile on the kit's plate, the game's tint
	tile.add_theme_stylebox_override("panel", UI.kit_plate(Color(str(TINTS[i % TINTS.size()])), 4, Vector2.ZERO))
	var l: Label = UI.kit_label(mono, 48, "black", Kit.TEXT, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile.add_child(l)
	tile.custom_minimum_size = Vector2(170, 96)
	return tile


func _show_list() -> void:
	_list.visible = true
	_first_list.grab_focus()


func _show_main() -> void:
	_list.visible = false
	_first_main.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var f: Control = get_viewport().gui_get_focus_owner()
	match k.keycode:
		KEY_ESCAPE:
			if _list.visible:
				_show_main()
				get_viewport().set_input_as_handled()
		KEY_W, KEY_S:                            # the walker's keys move the focus too
			if f != null:
				var nb: Control = f.find_valid_focus_neighbor(SIDE_TOP if k.keycode == KEY_W else SIDE_BOTTOM)
				if nb != null:
					nb.grab_focus()
				get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			if f != null and f.get_parent() == _main and f.name == "Dungeons":
				_show_list()
				get_viewport().set_input_as_handled()
			elif f != null and _list.is_ancestor_of(f):
				turn(1)
				get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_A, KEY_PAGEUP:
			if f != null and _list.is_ancestor_of(f):
				turn(-1)
				get_viewport().set_input_as_handled()
		KEY_PAGEDOWN:
			if f != null and _list.is_ancestor_of(f):
				turn(1)
				get_viewport().set_input_as_handled()
		KEY_Q, KEY_E:                            # 28 Nov: the focused game's variation
			if f != null and _list.is_ancestor_of(f) and str(f.name).begins_with("Dungeon"):
				cycle_variant(str(f.name).trim_prefix("Dungeon").to_int(), -1 if k.keycode == KEY_Q else 1)
				get_viewport().set_input_as_handled()
