extends RefCounted
## WP-10-04 (night of 5 Dec 2026): the dungeon frame's cards, out of kernel/dungeon/dungeon.gd: the load card, the message
## card (refused, error, tripped) and the pause card. No class_name; loaded by path. Built with look_ui.gd (the crisp 2D
## look). Every card is drawn on a 1920 x 1080 design and scaled with the window both ways (`fit`), so its smallest text
## (24 at 1080) is 16 px on a 1280 x 720 window (the census floor, ui/census).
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
const DESIGN: Vector2 = Vector2(1920, 1080)
const TEXT: int = 26                     # body text at 1080 (17 px at 720)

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
	var k: float = minf(vp.x / DESIGN.x, vp.y / DESIGN.y)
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
	d.color = Color(UI.colors()["ink"], 0.55)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return d


static func wrapped(text: String, size: int) -> Label:
	var l: Label = UI.label(text, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## The load card: "Entering", the title, the look, a track whose block "Bar" the frame moves, and the step line "Step".
static func loading(title: String, look: String) -> Control:
	var root: Control = screen("Loading")
	root.add_child(UI.sky_backdrop())
	var card: PanelContainer = UI.card()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(900, 0)
	v.add_child(UI.label("Entering", 32))
	v.add_child(wrapped(title, 64))
	v.add_child(UI.label("look: %s" % (look if not look.is_empty() else "default"), TEXT))
	var track: ColorRect = ColorRect.new()                  # the bar moves every drawn frame, also between the load's steps
	track.name = "Track"
	track.color = Color(UI.colors()["ink"], 0.15)
	track.custom_minimum_size = Vector2(900, 16)
	track.clip_contents = true
	var bar: ColorRect = ColorRect.new()
	bar.name = "Bar"
	bar.color = UI.colors()["accent"]
	bar.size = Vector2(160, 16)
	track.add_child(bar)
	v.add_child(track)
	var step: Label = wrapped("checking the game", TEXT)
	step.name = "Step"
	v.add_child(step)
	card.add_child(v)
	root.add_child(centered(card))
	return root


## A card with the title, why, and one button "Leave" (the caller's label). `kind`: refused, error (the game stands still
## behind it, dimmed) or tripped (over the sky). The button takes the focus; pressing it calls `on_leave`.
static func message(title: String, text: String, kind: String, back: String, on_leave: Callable) -> Control:
	var root: Control = screen("Card_" + kind)
	root.add_child(dim() if kind == "error" else UI.sky_backdrop())
	var card: PanelContainer = UI.card()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(1000, 0)
	v.add_child(wrapped(title if not title.is_empty() else "This game", 48))
	v.add_child(wrapped(text, TEXT))
	var b: Button = UI.button(back)
	b.name = "Leave"
	if on_leave.is_valid():
		b.pressed.connect(on_leave)
	v.add_child(b)
	card.add_child(v)
	root.add_child(centered(card))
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
	var card: PanelContainer = UI.card()
	var v: VBoxContainer = VBoxContainer.new()
	v.name = "Rows"
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(760, 0)
	v.add_child(wrapped(str(spec.get("title", "")), 48))
	v.add_child(UI.label("paused", TEXT))
	_rows.append(_row(v, "Resume", "Resume", "resume"))
	if bool(spec.get("restart", true)):
		_rows.append(_row(v, "Restart", "Restart", "restart"))
	if not _levels.is_empty():
		var h: HBoxContainer = HBoxContainer.new()
		h.name = "LevelRow"
		h.add_theme_constant_override("separation", 10)
		var down: Button = UI.button("<")
		down.name = "LevelDown"
		down.pressed.connect(func() -> void: turn(-1))
		_level_btn = UI.button("")
		_level_btn.name = "Level"
		_level_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_level_btn.pressed.connect(_play_pick)
		var up: Button = UI.button(">")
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
		g.add_theme_constant_override("h_separation", 22)
		g.add_theme_constant_override("v_separation", 4)
		for r: Variant in ctl:
			var cap: Label = UI.label(str((r as Array)[0]), TEXT)
			cap.name = "Cap"
			cap.add_theme_color_override("font_color", UI.colors()["accent_dark"])
			g.add_child(cap)
			var word: Label = UI.label(str((r as Array)[1]), TEXT)
			word.name = "Word"
			g.add_child(word)
		v.add_child(g)
	_rows.append(_row(v, "Leave", str(spec.get("back", "Leave")), "leave"))
	var hint: String = "Esc  resume     Up / Down  choose     Enter  select"
	if not _levels.is_empty():
		hint += "     Left / Right  level"
	var hl: Label = UI.label(hint, 24)
	hl.name = "Hint"
	v.add_child(hl)
	card.add_child(v)
	root.add_child(centered(card))
	(_rows[0] as Button).grab_focus.call_deferred()
	return root


func _row(v: VBoxContainer, node_name: String, text: String, what: String) -> Button:
	var b: Button = UI.button(text)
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
