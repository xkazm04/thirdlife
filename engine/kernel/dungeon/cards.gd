extends RefCounted
## WP-10-04 (night of 5 Dec 2026): the dungeon frame's cards, out of kernel/dungeon/dungeon.gd: the load card, the message
## card (refused, error, tripped) and the pause card. No class_name; loaded by path. Drawn in the broadcast kit's look
## (7 Dec, lane look; kernel/api/tl_hud_broadcast.gd, read only: its plate, ink, text, dim and chip colours and its type
## scale at 1.5 times, Roboto from style/hud/faces.gd): a dark plate with a yellow rule on top, paper key caps, the chip
## for the level, the yellow fill on the row that has the focus; sizes on a 12-unit grid (8 px at 720). Every card is
## drawn on a 1920 x 1080 design and scaled by the window's height (`fit`; by its width only when a window is narrower
## than 1200 design units), so its smallest text (24 at 1080) is 16 px at 720 lines in any window shape (the census
## floor, ui/census), 1024 x 768 and 2560 x 1080 included.
##
## The pause card (an instance: it keeps the focus and the level being picked):
##   var c = Cards.new(); var card: Control = c.pause(spec, on)
##   spec {title, back, controls: [[cap, word]], levels: [[label, action]], level: int, restart: bool}
##   on   {resume: Callable(), restart: Callable(), level: Callable(action: String), leave: Callable()}
## Rows top to bottom: Resume; Restart; Level (a button "Level: ROOKIE" with LevelDown and LevelUp beside it; Left and
## Right on it change the pick, Enter plays the pick: the label reads "Play at PRO" while the pick differs from the level
## in force); the Controls block (cap and word per row, two pairs a line past five rows, not focusable); Leave (the
## caller's label); a hint row. No Level row without levels, no Controls block without controls. `pause_key(keycode)`
## drives it from the keyboard (the frame hands it every key but Esc while its card is up).

const UI: GDScript = preload("res://kernel/dungeon/look_ui.gd")
const Kit: GDScript = preload("res://kernel/api/tl_hud_broadcast.gd")   # the broadcast kit: colours and type scale (read only)
const Faces: GDScript = preload("res://style/hud/faces.gd")
const DESIGN: Vector2 = Vector2(1920, 1080)
const MIN_W: float = 1200.0              # the narrowest design width a card is laid out in (a narrower window scales by width)
const AT: float = 1.5                    # the kit's px at 720 -> this 1080 design
const GRID: int = 12                     # the kit's 8 px grid at 1080
const TEXT: int = 24                     # body text at 1080 (the kit's 16 px at 720: the census floor)

var _rows: Array = []                    # the focusable rows, top to bottom (Buttons)
var _levels: Array = []                  # [[label, action]]
var _level_now: int = 0
var _pick: int = 0
var _level_btn: Button = null
var _on: Dictionary = {}


## A full-window root on the design size, scaled to the window now and whenever the window changes.
static func screen(name_: String) -> Control:
	var c: Control = Control.new()
	c.name = name_
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	var refit: Callable = func() -> void:
		if is_instance_valid(c) and c.is_inside_tree():
			fit(c)
	c.tree_entered.connect(func() -> void:
		refit.call()
		if not c.get_viewport().size_changed.is_connected(refit):
			c.get_viewport().size_changed.connect(refit))
	c.tree_exiting.connect(func() -> void:
		if c.get_viewport().size_changed.is_connected(refit):
			c.get_viewport().size_changed.disconnect(refit))
	return c


static func fit(c: Control) -> void:
	var vp: Vector2 = c.get_viewport().get_visible_rect().size
	var k: float = vp.y / DESIGN.y                          # by height, so text keeps its size at 720 lines in any shape
	if vp.x / maxf(k, 0.0001) < MIN_W:
		k = vp.x / MIN_W                                    # a window narrower than 1200 design units: by width
	if k <= 0.0:
		return
	c.position = Vector2.ZERO
	c.scale = Vector2(k, k)
	c.size = vp / k


static func centered(card: Control) -> CenterContainer:
	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.add_child(card)
	return cc


static func dim() -> ColorRect:
	var d: ColorRect = ColorRect.new()
	d.name = "Dim"
	d.color = Color(Kit.INK, 0.6)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return d


static func wrapped(text: String, size: int, face: String = "bold_condensed", color: Color = Kit.TEXT) -> Label:
	var l: Label = label(text, size, face, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ------------------------------------------------------------------ the kit's look at 1080
## A text in one of the kit's faces (Roboto: regular, bold, bold_condensed, black) at `size` design units.
static func label(text: String, size: int, face: String = "bold_condensed", color: Color = Kit.TEXT, track: int = 0) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", Faces.font(face, roundi(size * track / 1000.0)))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func plate(fill: Color, radius: int = 6, pad: Vector2 = Vector2(24, 12)) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


## The card: the kit's dark plate with a yellow rule on top.
static func card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = plate(Color(Kit.PANEL, 0.95), 6, Vector2(GRID * 3, GRID * 3))
	s.border_width_top = 6
	s.border_color = Kit.CHIP
	p.add_theme_stylebox_override("panel", s)
	return p


## A row a person presses: a quiet plate with the kit's text; with the focus or the mouse over it, the chip's yellow
## with ink text (the level chip's colours). Keyboard and mouse both work.
static func button(text: String, size: int = int(22 * AT)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Faces.font("bold_condensed", roundi(size * 0.04)))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Kit.TEXT)
	for k: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Kit.INK)
	b.add_theme_color_override("font_disabled_color", Kit.DIM)
	var pad := Vector2(GRID * 2, GRID)
	b.add_theme_stylebox_override("normal", plate(Color(1, 1, 1, 0.07), 4, pad))
	b.add_theme_stylebox_override("hover", plate(Color(Kit.CHIP, 0.85), 4, pad))
	b.add_theme_stylebox_override("focus", plate(Kit.CHIP, 4, pad))
	b.add_theme_stylebox_override("pressed", plate(Kit.CHIP.darkened(0.15), 4, pad))
	b.add_theme_stylebox_override("hover_pressed", plate(Kit.CHIP.darkened(0.15), 4, pad))
	b.add_theme_stylebox_override("disabled", plate(Color(1, 1, 1, 0.03), 4, pad))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, GRID * 5)
	return b


## A key cap as the strip draws it: paper with ink letters in the black face.
static func cap(text: String) -> Label:
	var l: Label = label(text, TEXT, "black", Kit.INK, 30)
	l.add_theme_stylebox_override("normal", plate(Color(Kit.TEXT, 0.92), 3, Vector2(9, 2)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The yellow chip (the kit's level chip): ink letters on the chip's yellow.
static func chip(text: String) -> Label:
	var l: Label = label(text.to_upper(), TEXT, "bold_condensed", Kit.INK, 80)
	l.add_theme_stylebox_override("normal", plate(Kit.CHIP, 3, Vector2(GRID, 2)))
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l


## The load card: "Entering", the title, the look, a track whose block "Bar" the frame moves, and the step line "Step".
static func loading(title: String, look: String) -> Control:
	var root: Control = screen("Loading")
	root.add_child(UI.sky_backdrop())
	var plate_: PanelContainer = card()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", GRID)
	v.custom_minimum_size = Vector2(900, 0)
	v.add_child(chip("Entering"))
	v.add_child(wrapped(title, int(30 * AT), "black"))
	v.add_child(label("look: %s" % (look if not look.is_empty() else "default"), TEXT, "bold_condensed", Kit.DIM))
	var track: ColorRect = ColorRect.new()                  # the bar moves every drawn frame, also between the load's steps
	track.name = "Track"
	track.color = Color(Kit.TEXT, 0.15)
	track.custom_minimum_size = Vector2(900, 16)
	track.clip_contents = true
	var bar: ColorRect = ColorRect.new()
	bar.name = "Bar"
	bar.color = Kit.CHIP
	bar.size = Vector2(160, 16)
	track.add_child(bar)
	v.add_child(track)
	var step: Label = wrapped("checking the game", TEXT)
	step.name = "Step"
	v.add_child(step)
	plate_.add_child(v)
	root.add_child(centered(plate_))
	return root


## A card with the title, why, and one button "Leave" (the caller's label). `kind`: refused, error (the game stands still
## behind it, dimmed) or tripped (over the sky). The button takes the focus; pressing it calls `on_leave`.
static func message(title: String, text: String, kind: String, back: String, on_leave: Callable) -> Control:
	var root: Control = screen("Card_" + kind)
	root.add_child(dim() if kind == "error" else UI.sky_backdrop())
	var plate_: PanelContainer = card()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", GRID)
	v.custom_minimum_size = Vector2(1008, 0)
	v.add_child(wrapped(title if not title.is_empty() else "This game", int(30 * AT), "black"))
	v.add_child(wrapped(text, int(18 * AT)))
	var b: Button = button(back)
	b.name = "Leave"
	if on_leave.is_valid():
		b.pressed.connect(on_leave)
	v.add_child(b)
	plate_.add_child(v)
	root.add_child(centered(plate_))
	b.grab_focus.call_deferred()
	return root


## The pause card (see the head of this file). Resume takes the focus.
func pause(spec: Dictionary, on: Dictionary) -> Control:
	_on = on
	_levels = spec.get("levels", [])
	_level_now = clampi(int(spec.get("level", 0)), 0, maxi(0, _levels.size() - 1))
	_pick = _level_now
	_rows = []
	_level_btn = null
	var root: Control = screen("Pause")
	root.add_child(dim())
	var plate_: PanelContainer = card()
	var v: VBoxContainer = VBoxContainer.new()
	v.name = "Rows"
	v.add_theme_constant_override("separation", GRID)
	v.custom_minimum_size = Vector2(768, 0)
	v.add_child(wrapped(str(spec.get("title", "")), int(30 * AT), "black"))
	v.add_child(chip("paused"))
	_rows.append(_row(v, "Resume", "Resume", "resume"))
	if bool(spec.get("restart", true)):
		_rows.append(_row(v, "Restart", "Restart", "restart"))
	if not _levels.is_empty():
		var h: HBoxContainer = HBoxContainer.new()
		h.name = "LevelRow"
		h.add_theme_constant_override("separation", GRID)
		var down: Button = button("<")
		down.name = "LevelDown"
		down.pressed.connect(func() -> void: turn(-1))
		_level_btn = button("")
		_level_btn.name = "Level"
		_level_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_level_btn.pressed.connect(_play_pick)
		var up: Button = button(">")
		up.name = "LevelUp"
		up.pressed.connect(func() -> void: turn(1))
		h.add_child(down)
		h.add_child(_level_btn)
		h.add_child(up)
		v.add_child(h)
		_rows.append(_level_btn)
		_level_text()
	var ctl: Array = spec.get("controls", [])
	if not ctl.is_empty():
		var g: GridContainer = GridContainer.new()
		g.name = "Controls"
		g.columns = 4 if ctl.size() > 5 else 2
		g.add_theme_constant_override("h_separation", GRID)
		g.add_theme_constant_override("v_separation", GRID / 2)
		for r: Variant in ctl:
			var key_cap: Label = cap(str((r as Array)[0]))
			key_cap.name = "Cap"
			g.add_child(key_cap)
			var word: Label = label(str((r as Array)[1]), TEXT)
			word.name = "Word"
			g.add_child(word)
		v.add_child(g)
	_rows.append(_row(v, "Leave", str(spec.get("back", "Leave")), "leave"))
	var hint: String = "Esc  resume     Up / Down  choose     Enter  select"
	if not _levels.is_empty():
		hint += "     Left / Right  level"
	var hl: Label = label(hint, TEXT, "bold_condensed", Kit.DIM)
	hl.name = "Hint"
	v.add_child(hl)
	plate_.add_child(v)
	root.add_child(centered(plate_))
	(_rows[0] as Button).grab_focus.call_deferred()
	return root


func _row(v: VBoxContainer, node_name: String, text: String, what: String) -> Button:
	var b: Button = button(text)
	b.name = node_name
	var cb: Callable = _on.get(what, Callable())
	if cb.is_valid():
		b.pressed.connect(cb)
	v.add_child(b)
	return b


## Moves the level being picked by `by` (Left -1, Right +1), within the levels offered.
func turn(by: int) -> void:
	if _levels.is_empty():
		return
	_pick = clampi(_pick + by, 0, _levels.size() - 1)
	_level_text()


func picked() -> int:
	return _pick


func _level_text() -> void:
	if _level_btn == null:
		return
	var label: String = str((_levels[_pick] as Array)[0])
	_level_btn.text = ("Level: %s" % label) if _pick == _level_now else ("Play at %s" % label)


func _play_pick() -> void:
	var cb: Callable = _on.get("level", Callable())
	if _pick != _level_now and cb.is_valid():
		cb.call(str((_levels[_pick] as Array)[1]))


func _focused() -> int:
	if _rows.is_empty() or not (_rows[0] as Button).is_inside_tree():
		return 0
	var f: Control = (_rows[0] as Button).get_viewport().gui_get_focus_owner()
	var i: int = _rows.find(f)
	if i < 0 and f != null and _level_btn != null and f.get_parent() == _level_btn.get_parent():
		i = _rows.find(_level_btn)                  # LevelDown or LevelUp (a click gave it the focus): the Level row
	return maxi(i, 0)


## The keyboard on the pause card: Up / Down (W / S) move between rows, Left / Right (A / D) on the Level row change the
## pick, Enter or Space presses the row. True when the key was the card's.
func pause_key(code: int) -> bool:
	if _rows.is_empty():
		return false
	var i: int = _focused()
	var n: int = _rows.size()
	match code:
		KEY_UP, KEY_W:
			(_rows[(i - 1 + n) % n] as Button).grab_focus()
		KEY_DOWN, KEY_S:
			(_rows[(i + 1) % n] as Button).grab_focus()
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			if _rows[i] == _level_btn:
				turn(-1 if code == KEY_LEFT or code == KEY_A else 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			(_rows[i] as Button).pressed.emit()
		_:
			return false
	return true
