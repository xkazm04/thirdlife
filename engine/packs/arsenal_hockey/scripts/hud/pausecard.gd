extends RefCounted
## thirdjam's pause card (UJamDirectorsCallWidget, DirectorsCallWidget.cpp:170-232, 373-382, 506-530, ... [base README: scripts/hud/pausecard.gd §1]

const R := preload("rules.gd")
const W := 808.0                 # PauseCardWidth (DirectorsCallWidget.h:64)
const PAD := Vector2(32, 24)
const ITEM_PT := 22              # PauseItemSize
# CHANGE A RULE (the Director's Call) and CONTROLS (the rebinding screen) are not ported, so no row names them (R-0064 asks for rebinding).
const ITEMS := [["RESUME", true], ["RESTART", true], ["LEVEL", true], ["QUIT TO MENU", true]]   # LEVEL: lane huda (7 Dec), left / right picks, enter restarts at it
const WHY := "The score of this match is thrown away. The season keeps what you have won."   # DirectorsCallWidget.cpp:777
const LEAVE_ITEMS := [["NO, KEEP PLAYING", true], ["YES, LEAVE TO THE MENU", true]]

var kit
var screen_: String = "pause"    # pause | leave
var focus: int = 0
var levels: Array = []           # the level row's labels (the skin's, as HOME shows them); [] = no level row's choice
var level_i: int = 0             # the level lit on the row
var ability: bool = false        # the game has a trick on F (the key list names it)


func _init(kit_) -> void:
	kit = kit_


func open() -> void:
	screen_ = "pause"
	focus = 0                    # Pause() focuses RESUME (DirectorsCallController.cpp:212-244)


## The level row: `labels` as HOME names them, `now` the one in force (screen.gd, on open).
func set_levels(labels: Array, now: int) -> void:
	levels = labels
	level_i = clampi(now, 0, maxi(0, labels.size() - 1))


## The keys of this drawn frame; returns what the card asks: "", "resume", "restart", "leave", "level" (restart at level_i).
func keys(ks: PackedStringArray) -> String:
	var items: Array = ITEMS if screen_ == "pause" else LEAVE_ITEMS
	for k: String in ks:
		match k:
			"esc":
				if screen_ == "leave":
					screen_ = "pause"
					focus = 3
				else:
					return "resume"
			"left", "right":
				if screen_ == "pause" and focus == 2 and not levels.is_empty():
					level_i = (level_i + (1 if k == "right" else -1) + levels.size()) % levels.size()
			"up", "down":
				var step: int = -1 if k == "up" else 1
				for n: int in items.size():
					focus = (focus + step + items.size()) % items.size()
					if bool(items[focus][1]):
						break
			"enter":
				if screen_ == "leave":
					if focus == 1:
						return "leave"
					screen_ = "pause"
					focus = 3
				else:
					match focus:
						0: return "resume"
						1: return "restart"
						2:
							if not levels.is_empty():
								return "level"
						3:
							screen_ = "leave"
							focus = 0
	return ""


func paint(lay, vw: float, vh: float, period: int, level: String) -> String:
	lay.box(Vector2.ZERO, Vector2(vw, vh), Color(0, 0, 0, 0.62))          # FJamMenuLook::Scrim
	var inner: float = W - 2.0 * PAD.x
	var title: String = "PAUSED" if screen_ == "pause" else "LEAVE THE MATCH?"
	var t_sz: Vector2 = lay.measure(title, 40, "black", 120)
	var items: Array = ITEMS if screen_ == "pause" else LEAVE_ITEMS
	var item_h: float = 12.0 + lay.measure("A", ITEM_PT, "bold_condensed", R.TRACK_LABEL).y + 12.0
	var line_h: float = lay.measure("A", 14, "bold_condensed", R.TRACK_LABEL).y
	var stick_h: float = lay.measure("A", R.LINE_PT, "bold_condensed", R.TRACK_LABEL).y * 1.25
	var body_h: float = t_sz.y
	if screen_ == "pause":
		body_h += line_h + 16.0 + items.size() * item_h + (items.size() - 1) * 8.0 + 12.0 + stick_h * ceili(key_rows().size() / 2.0)
	else:
		var why_lines: int = kit.wrap(WHY, R.LINE_PT, "regular", inner).size()
		body_h += 12.0 + lay.measure("A", R.LINE_PT, "regular").y * why_lines + 16.0 + items.size() * item_h + (items.size() - 1) * 8.0
	body_h += 16.0 + 1.0 + 12.0 + line_h + 6.0
	var h: float = 4.0 + PAD.y + body_h + PAD.y
	var tl := Vector2(vw * 0.5 - W * 0.5, vh * 0.5 - h * 0.5)
	kit.panel(Rect2(tl, Vector2(W, h)))
	var x: float = tl.x + PAD.x
	var y: float = tl.y + 4.0 + PAD.y
	lay.text(Vector2(x, y), title, 40, R.ML_TEXT, {"face": "black", "tracking": 120})
	y += t_sz.y
	if screen_ == "pause":
		lay.text(Vector2(x, y), "%s   -   %s (YOUR LEVEL)" % [R.format_period(period), level], 14, R.ML_TEXT_DIM, {"face": "bold_condensed", "tracking": R.TRACK_LABEL})
		y += line_h + 16.0
	else:
		y += 12.0
		for ln: String in kit.wrap(WHY, R.LINE_PT, "regular", inner):              # wrapped at the card's inner width
			lay.text(Vector2(x, y), ln, R.LINE_PT, R.ML_TEXT_DIM, {"face": "regular"})
			y += lay.measure("A", R.LINE_PT, "regular").y
		y += 16.0
	for i: int in items.size():
		var state: int = 2 if i == focus else (1 if bool(items[i][1]) else 0)
		var word: String = items[i][0]
		if screen_ == "pause" and i == 2:
			word = "LEVEL   <  %s  >" % String(levels[level_i]) if not levels.is_empty() else "LEVEL   %s" % level
		y += kit.item(Vector2(x, y), inner, word, ITEM_PT, state) + 8.0
	y -= 8.0
	if screen_ == "pause":
		# every key of the game (lane huda, 7 Dec: the panel that named "every other key" is gone): two columns, the
		# two-role buttons as "with / without" (rules.gd's caps and words, the game's own)
		y += 12.0
		var rows: Array = key_rows()
		for r: int in rows.size():
			var col_x: float = x + (inner * 0.5 if r % 2 == 1 else 0.0)
			lay.text(Vector2(col_x, y), rows[r][0], R.LINE_PT, R.YELLOW, {"face": "bold_condensed", "tracking": R.TRACK_LABEL})
			lay.text(Vector2(col_x + 96.0, y), rows[r][1], R.LINE_PT, R.ML_TEXT, {"face": "bold_condensed", "tracking": R.TRACK_LABEL})
			if r % 2 == 1 or r == rows.size() - 1:
				y += stick_h
	y += 16.0
	kit.team_rule(Vector2(x, y), inner, 1.0)
	y += 1.0 + 12.0
	kit.hints(Vector2(x, y + (line_h + 6.0) * 0.5), [["ESC", "RESUME"], ["ENTER", "SELECT"], ["UP / DOWN", "MOVE"], ["LEFT / RIGHT", "LEVEL"]])
	return "%s focus=%s" % [title, items[focus][0]]


## The card's key list: [cap, word] from rules.gd (the game's own words), with and without the puck on one row.
func key_rows() -> Array:
	var out: Array = [[R.KEYCAP["Skate"], R.LABEL["Skate"]],
		[R.KEYCAP["Shoot"], "%s / %s" % [R.LABEL["Shoot"], R.LABEL["CrossCheck"]]],
		[R.KEYCAP["Pass"], "%s / %s" % [R.LABEL["Pass"], R.LABEL["Check"]]]]
	for v: String in ["Poke", "Deke", "Spin", "Sprint", "Brake"]:
		out.append([R.KEYCAP[v], R.LABEL[v]])
	if ability:
		out.append([R.KEYCAP["Ability"], R.LABEL["Ability"]])
	out.append(["R", "RESTART"])
	return out
