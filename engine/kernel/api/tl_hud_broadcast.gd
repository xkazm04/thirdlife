extends RefCounted
## Kernel 1.41 (lane hudkit, 7 Dec): the house broadcast HUD kit behind TLHud's score_bar, banner, set_status and the
## key strip of set_controls. Loaded by TLHud by path (no class_name). State, the banner queue and the layout live here
## and work headless (bots and tests read them); drawing goes to one TLHudLayer of 720 units a screen that TLHud adds
## only when a display exists. Presentation only: nothing here is read by the simulation.
##
## Layout units are px at 1280x720; the layer scales them with the window height. Every rule of the sketch
## (docs/shifts/2026-12-07-day/lanes/hudkit/API-SKETCH.md) is a constant below.

const UNIT_H := 720.0
const SAFE := Vector2(24, 16)                 # left/right, top/bottom
const CAP_EM := 0.711                         # Roboto's cap height per em (1456 / 2048); every face of style/hud
const CAP_FLOOR := 11.0                       # no text with a smaller cap height (px at 720)
const FACES_PATH := "res://style/hud/faces.gd"
const _Fit := preload("res://kernel/feel/hud_broadcast_fit.gd")
## Type scale: role -> [px at 720, face, tracking in 1/1000 em]. No other sizes are drawn.
const TYPE := {
	"score": [30, "bold_condensed", 0], "clock": [24, "bold_condensed", 0], "clock_text": [16, "bold_condensed", 60], "name": [16, "bold_condensed", 60],
	"tab": [16, "bold_condensed", 60], "chip": [16, "bold_condensed", 60], "cap": [16, "black", 30],
	"word": [16, "bold_condensed", 40], "status_label": [16, "bold_condensed", 60], "status_value": [20, "bold_condensed", 0],
	"lower": [22, "black", 40], "lower_sub": [16, "bold_condensed", 20], "top": [18, "black", 60],
	"centre": [64, "black", 60], "centre_sub": [18, "bold_condensed", 80],
}
const BAR_Y := 16.0
const BAR_H := 36.0
const BAR_MAX_W := 416.0
const NAME_W := Vector2(80, 104)              # min, max
const SCORE_W := Vector2(44, 56)
const CLOCK_W := Vector2(80, 120)            # a clock is 80-104; free text ("FIRST TO 3") may take 120
const TAB_H := 22.0
const STRIP_H := 28.0
const _STRIP_LINE := 26.0                      # a second strip line sits this much above the first
const STRIP_SHARE := 0.55
const STRIP_FULL_FRAMES := 1200
const STRIP_COMPACT := 0.85                   # QA K3: after 1,200 frames caps and words at 85 %, the plate stays as it is
const STATUS_SIZE := Vector2(168, 28)
const _STATUS_MAX_W := 320.0                  # a status row grows to fit its label whole, up to this
const STATUS_MAX := 2
const BANNER_GAP := 16.0
const BANNER_LOWER := Vector2(320, 560)       # width min, max
const BANNER_LOWER_H := 52.0
const BANNER_TOP_H := 32.0
const BANNER_CENTRE_H := 104.0
const BANNER_QUEUE_MAX := 4
const BANNER_IN := 8
const BANNER_OUT := 8
const MIDDLE_TOP := 128.0                     # the middle box: x 20-80 % of the width, y from here to the lower banners

const PANEL := Color("#141821")
const INK := Color("#0a0c10")
const TEXT := Color("#f5f6f8")
const DIM := Color("#a3abb8")
const EDGE := Color(1, 1, 1, 0.12)
const CHIP := Color("#ffd966")
const HOUSE := [Color("#2f6bff"), Color("#f26a1b"), Color("#2fbf71"), Color("#b04fd8")]

var hud                                       # the TLHud
var ctx                                       # TLContext at create (levels, pause)
var sides: Array = []                         # [{id: String, name: String, color: Color}]
var rules = null                              # TLRules
var clock_mode: StringName = &"down"
var names_on := true
var pushed := {}                              # "score:<id>", "clock", "period", "level" -> pushed value
var meters := {}                              # side id -> 0..1
var status := {}                              # id -> {label, value, frac, color}; insertion order is the stack order
var strip_on := false
var rows_max := 6
var strip_frames := 0
var _strip_custom: Array = []                 # set_controls' strip_rows (parsed); [] = its rows
var _shown := true                            # TLHud.set_broadcast_visible (1.42)
var _last_ext := Vector2(1280, 720)            # the screen of the last drawn frame (state's strip_dropped reads it)
var current: Dictionary = {}                  # the banner shown
var queue: Array = []
var _seq := 0
var _faces: GDScript
var _cell_cache := {}


func _init(h, c) -> void:
	hud = h
	ctx = c
	if ResourceLoader.exists(FACES_PATH):
		_faces = load(FACES_PATH)


# ------------------------------------------------------------------ the calls (TLHud forwards; errors do nothing)
func score_bar(list: Array, opts: Dictionary) -> bool:
	for k: Variant in opts:
		if not str(k) in ["rules", "clock", "names"]:
			return _err("score_bar: unknown option '%s'" % str(k))
	if list.is_empty() or list.size() > 4:
		return _err("score_bar: 1 to 4 sides, got %d" % list.size())
	var keep: Array = []
	var seen := {}
	for i: int in list.size():
		var s: Variant = list[i]
		if not (s is Dictionary):
			return _err("score_bar: a side is a Dictionary: %s" % str(s))
		for k: Variant in s:
			if not str(k) in ["id", "name", "color"]:
				return _err("score_bar: unknown side key '%s'" % str(k))
		var id := str((s as Dictionary).get("id", ""))
		if id.is_empty() or seen.has(id):
			return _err("score_bar: every side needs its own id: %s" % str(s))
		seen[id] = true
		var col: Variant = _color_of((s as Dictionary).get("color", HOUSE[i]), "score_bar")
		if col == null:
			return false
		keep.append({"id": id, "name": str((s as Dictionary).get("name", id)).to_upper(), "color": col})
	var r: Variant = opts.get("rules", null)
	if r != null and not (r is TLRules):
		return _err("score_bar: rules is a TLRules")
	var mode := StringName(str(opts.get("clock", "down")))
	if not mode in [&"down", &"up", &"off"]:
		return _err("score_bar: clock is down, up or off")
	if opts.has("names") and not (opts["names"] is bool):
		return _err("score_bar: names is a bool")
	sides = keep
	rules = r
	clock_mode = mode
	names_on = bool(opts.get("names", keep.size() <= 2))
	return true


func set_score(id: String, value: int) -> void:
	if _side(id).is_empty():
		_err("set_score: no side '%s' (score_bar first)" % id)
		return
	pushed["score:" + id] = clampi(value, 0, 999)


## A clock ("3:41", "OT 1:23": up to 7 glyphs, set in digit cells) or short free text ("FIRST TO 3": up to 12, caps).
func set_clock(text: String) -> void:
	pushed["clock"] = text.left(7) if clock_is_digits(text) else text.to_upper().left(12)


static func clock_is_digits(text: String) -> bool:
	return text.length() <= 7


func set_clock_frames(frames: int, mode: StringName) -> void:
	if not mode in [&"down", &"up"]:
		_err("set_clock_frames: mode is down or up")
		return
	var s: int = ceili(maxi(frames, 0) / 60.0) if mode == &"down" else floori(maxi(frames, 0) / 60.0)
	pushed["clock"] = "%d:%02d" % [s / 60, s % 60]


func set_period(text: String) -> void:
	pushed["period"] = text.to_upper().left(16)          # the tab grows to fit (no 10-letter cut)


func set_level(text: String) -> void:
	pushed["level"] = text.to_upper().left(16)


func set_meter(id: String, frac: float) -> void:
	if _side(id).is_empty():
		_err("set_meter: no side '%s'" % id)
		return
	if frac < 0.0:
		meters.erase(id)
	else:
		meters[id] = clampf(frac, 0.0, 1.0)


func banner(text: String, opts: Dictionary) -> void:
	for k: Variant in opts:
		if not str(k) in ["sub", "place", "priority", "frames", "side", "color"]:
			_err("banner: unknown option '%s'" % str(k))
			return
	var place := StringName(str(opts.get("place", "lower")))
	if not place in [&"lower", &"top", &"centre"]:
		_err("banner: place is lower, top or centre")
		return
	var accent: Variant = CHIP if place == &"centre" else HOUSE[0]
	if opts.has("side"):
		var s := _side(str(opts["side"]))
		if s.is_empty():
			_err("banner: no side '%s'" % str(opts["side"]))
			return
		accent = s["color"]
	if opts.has("color"):
		accent = _color_of(opts["color"], "banner")
		if accent == null:
			return
	var e := {"text": text.to_upper() if place != &"lower" else text, "sub": str(opts.get("sub", "")), "place": place,
		"priority": int(opts.get("priority", 1)), "frames": maxi(0, int(opts.get("frames", 120 if place == &"centre" else 150))),
		"accent": accent, "age": 0, "waited": 0, "seq": _seq}
	_seq += 1
	if not current.is_empty() and current["text"] == e["text"] and current["place"] == place:
		current["age"] = mini(int(current["age"]), BANNER_IN)       # the same call again restarts it, no flood
		return
	for q: Dictionary in queue:
		if q["text"] == e["text"] and q["place"] == place:
			q["waited"] = 0
			return
	if current.is_empty() or int(e["priority"]) >= int(current["priority"]):
		current = e                                 # latest news wins: equal or higher replaces at once (1.42 polish)
		return
	queue.append(e)
	if queue.size() > BANNER_QUEUE_MAX:
		var worst := 0                      # the lowest priority goes, the oldest of them first (old news)
		for i: int in queue.size():
			var q: Dictionary = queue[i]
			var w: Dictionary = queue[worst]
			if int(q["priority"]) < int(w["priority"]) or (int(q["priority"]) == int(w["priority"]) and int(q["seq"]) < int(w["seq"])):
				worst = i
		queue.remove_at(worst)


## The shown banner goes (a banner of frames 0 stays until this); the next queued one comes in.
func clear_banner() -> void:
	current = {}


func clear_banners() -> void:
	current = {}
	queue.clear()


func set_status(id: String, r: Dictionary) -> void:
	if r.is_empty():
		status.erase(id)
		return
	for k: Variant in r:
		if not str(k) in ["label", "value", "frac", "color", "warn"]:
			_err("set_status: unknown key '%s'" % str(k))
			return
	if not status.has(id) and status.size() >= STATUS_MAX:
		_err("set_status: at most %d status rows" % STATUS_MAX)
		return
	var col: Variant = _color_of(r.get("color", CHIP), "set_status")
	if col == null:
		return
	var row := {"label": str(r.get("label", "")).to_upper().left(16), "value": str(r.get("value", "")).left(5), "color": col}
	# QA K5: a fill that warns by its frac (healthy / low under 30 % / critical under 10 %): "warn" true, or by default for
	# a HEALTH or HP row given no colour of its own
	if r.has("warn") and not (r["warn"] is bool):
		_err("set_status: warn is a bool")
		return
	if bool(r.get("warn", not r.has("color") and row["label"] in ["HEALTH", "HP"])):
		row["warn"] = true
	if r.has("frac"):
		row["frac"] = clampf(float(r["frac"]), 0.0, 1.0)
	status[id] = row


## One physics frame while the HUD is visible (the pack ticks; a paused tree does not call it).
func tick() -> void:
	if strip_on:
		strip_frames += 1
	if not current.is_empty():
		current["age"] = int(current["age"]) + 1
		if int(current["frames"]) > 0 and int(current["age"]) >= int(current["frames"]):
			current = {}
	var keep: Array = []
	for q: Dictionary in queue:
		q["waited"] = int(q["waited"]) + 1
		if int(q["frames"]) == 0 or int(q["waited"]) <= int(q["frames"]):
			keep.append(q)
	queue = keep
	if current.is_empty() and not queue.is_empty():
		var best := 0
		for i: int in queue.size():
			if _ranks_below(queue[best], queue[i]):
				best = i
		current = queue[best]
		queue.remove_at(best)


# ------------------------------------------------------------------ reading
func values() -> Dictionary:
	var score := {}
	for s: Dictionary in sides:
		var id: String = s["id"]
		if pushed.has("score:" + id):
			score[id] = int(pushed["score:" + id])
		elif rules != null and is_instance_valid(rules) and rules.sides.has(id):
			score[id] = rules.score(id)
		else:
			score[id] = 0
	var clock := ""
	if pushed.has("clock"):
		clock = pushed["clock"]
	elif rules != null and is_instance_valid(rules) and clock_mode != &"off":
		clock = rules.clock_text()
		if clock.length() == 5 and clock.begins_with("0"):
			clock = clock.substr(1)
	var period := ""
	if pushed.has("period"):
		period = pushed["period"]
	elif rules != null and is_instance_valid(rules) and rules.periods > 1:
		period = "P%d" % rules.period
	var level := ""
	if pushed.has("level"):
		level = pushed["level"]
	elif ctx != null and not ctx._levels.is_empty() and ctx._levels.size() > 1:
		level = str(ctx._levels[ctx._level_now][0]).to_upper()
	return {"score": score, "clock": clock, "period": period, "level": level}


func strip_rows() -> Array:
	if not strip_on:
		return []
	var rows: Array = _Fit.resolve_rows(_strip_custom, hud._input) if not _strip_custom.is_empty() else hud.controls()
	var dungeon: bool = ctx != null and ctx.can_pause()
	var room: int = rows_max - (1 if dungeon else 0)
	rows = rows.slice(0, maxi(room, 0))
	if dungeon:
		rows.append(["ESC", "pause"])
	return rows


func strip_alpha() -> float:
	return 1.0 if strip_frames < STRIP_FULL_FRAMES else STRIP_COMPACT


func state() -> Dictionary:
	var v := values()
	v["banner"] = str(current.get("text", ""))
	v["banner_place"] = String(current.get("place", &""))
	v["queued"] = queue.size()
	v["status"] = status.keys()
	var rows := {}
	for id: String in status:
		var r: Dictionary = status[id]
		rows[id] = {"label": r["label"], "value": r["value"]}
		if r.has("frac"):
			rows[id]["frac"] = r["frac"]
	v["status_rows"] = rows
	v["strip"] = strip_rows()
	var L := layout(_last_ext)
	v["strip_dropped"] = L.get("dropped", [])
	v["strip_lines"] = int(L.get("lines", 0))
	v["strip_alpha"] = strip_alpha()
	v["visible"] = _shown
	return v


# ------------------------------------------------------------------ layout (units = px at 720); pure, headless
## The kit's boxes for a screen of `ext` units (Vector2(w * 720 / h, 720)). `clear_bottom` = the village's bottom
## clearance in units. Keys appear only for parts on screen: bar, cells (Array of Rect2), tab, strip, items, status
## (Array), banner, middle.
func layout(ext: Vector2, clear_bottom: float = 0.0) -> Dictionary:
	var out := {}
	var v := values()
	var bottom: float = ext.y - maxf(SAFE.y, clear_bottom)
	var bar_bottom := 0.0
	if not sides.is_empty():
		var cells := _bar_cells(v)
		var total := 0.0
		for c: Array in cells:
			total += float(c[1])
		var x: float = round(ext.x * 0.5 - total * 0.5)
		var rects: Array = []
		for c: Array in cells:
			rects.append(Rect2(x, BAR_Y, float(c[1]), BAR_H))
			x += float(c[1])
		out["bar"] = Rect2((rects[0] as Rect2).position, Vector2(total, BAR_H))
		out["cells"] = rects
		out["cell_kinds"] = cells
		bar_bottom = BAR_Y + BAR_H
		if not (v["period"] as String).is_empty() or not (v["level"] as String).is_empty():
			var tw := _tab_width(v)
			out["tab"] = Rect2(round(ext.x * 0.5 - tw * 0.5), bar_bottom, tw, TAB_H)
			bar_bottom += TAB_H
	var status_rects: Array = []
	var y: float = bottom - STATUS_SIZE.y
	var sw: float = _Fit.status_width(self)
	for id: String in status:
		status_rects.append(Rect2(ext.x - SAFE.x - sw, y, sw, STATUS_SIZE.y))
		y -= STATUS_SIZE.y + 8.0
	if not status_rects.is_empty():
		out["status"] = status_rects
	var strip_line: float = bottom - STRIP_H
	var rows := strip_rows()
	if not rows.is_empty():
		var right: float = ext.x - SAFE.x
		if not status_rects.is_empty():
			right = (status_rects[0] as Rect2).position.x - SAFE.x
		var fit: Dictionary = _Fit.strip_fit(self, rows, minf(ext.x * STRIP_SHARE, right - SAFE.x), right - SAFE.x)
		if not (fit["items"] as Array).is_empty():
			var h: float = STRIP_H + _STRIP_LINE * (int(fit["lines"]) - 1)
			strip_line = bottom - h
			out["strip"] = Rect2(SAFE.x, strip_line, float(fit["w"]), h)
			out["items"] = fit["items"]
			out["lines"] = fit["lines"]
		if not (fit["dropped"] as Array).is_empty():
			out["dropped"] = fit["dropped"]
	if not current.is_empty():
		out["banner"] = _banner_rect(current, ext, bar_bottom, strip_line, status_rects)
	out["middle"] = Rect2(ext.x * 0.2, MIDDLE_TOP, ext.x * 0.6, strip_line - BANNER_GAP - BANNER_LOWER_H - MIDDLE_TOP)
	return out


func _bar_cells(v: Dictionary) -> Array:
	# [kind, width, side index]: kinds name, score, clock
	var big := false
	for id: String in v["score"]:
		big = big or int(v["score"][id]) >= 100
	var sw: float = SCORE_W.y if big else SCORE_W.x
	var ck := str(v["clock"])
	var cw: float = clampf((_digits_width(ck, "clock") if clock_is_digits(ck) else _measure(ck, "clock_text").x) + 28.0, CLOCK_W.x, CLOCK_W.y if not clock_is_digits(ck) else 104.0)
	var nw: Array = []
	for s: Dictionary in sides:
		nw.append(clampf(_measure(str(s["name"]), "name").x + 28.0, NAME_W.x, NAME_W.y) if names_on else 0.0)
	var cells: Array = []
	match sides.size():
		1:
			if names_on:
				cells.append(["name", nw[0], 0])
			cells += [["score", sw, 0], ["clock", cw, -1]]
		2:
			if names_on:
				cells.append(["name", nw[0], 0])
			cells += [["score", sw, 0], ["clock", cw, -1], ["score", sw, 1]]
			if names_on:
				cells.append(["name", nw[1], 1])
		_:
			var half: int = int(ceil(sides.size() / 2.0))
			for i: int in sides.size():
				if i == half:
					cells.append(["clock", cw, -1])
				cells.append(["score", sw, i])
	var total := 0.0
	for c: Array in cells:
		total += float(c[1])
	while total > BAR_MAX_W:                  # names give way first, down to their minimum, then the clock
		var cut := false
		for c: Array in cells:
			if c[0] == "name" and float(c[1]) > NAME_W.x and total > BAR_MAX_W:
				c[1] = float(c[1]) - 1.0
				total -= 1.0
				cut = true
		if not cut:
			for c: Array in cells:
				if c[0] == "clock":
					var take: float = minf(float(c[1]) - CLOCK_W.x, total - BAR_MAX_W)
					c[1] = float(c[1]) - take
					total -= take
			break
	return cells


func _tab_width(v: Dictionary) -> float:
	var w := 10.0
	if not (v["period"] as String).is_empty():
		w += _measure(v["period"], "tab").x + 10.0
	if not (v["level"] as String).is_empty():
		w += _measure(v["level"], "chip").x + 12.0 + 10.0
	return maxf(w, 48.0)


func _banner_rect(b: Dictionary, ext: Vector2, bar_bottom: float, strip_line: float, status_rects: Array) -> Rect2:
	match b["place"]:
		&"centre":
			return Rect2(0, round(ext.y * 0.322), ext.x, BANNER_CENTRE_H)
		&"top":
			var tw: float = _measure(b["text"], "top").x + 40.0     # a sub sits beside the title on the same line, dim
			if not (b["sub"] as String).is_empty():
				tw += 14.0 + _measure(b["sub"], "tab").x
			tw = minf(tw, ext.x - SAFE.x * 2.0)
			return Rect2(round(ext.x * 0.5 - tw * 0.5), maxf(bar_bottom, BAR_Y) + 8.0, tw, BANNER_TOP_H)
	var wt: float = maxf(_measure(b["text"], "lower").x, _measure(b["sub"], "lower_sub").x if not (b["sub"] as String).is_empty() else 0.0)
	var room: float = minf(BANNER_LOWER.y, ext.x - SAFE.x * 2.0)
	for s: Rect2 in status_rects:                # narrow windows: keep clear of the status column beside it
		room = minf(room, 2.0 * (s.position.x - BANNER_GAP - ext.x * 0.5))
	var w: float = clampf(wt + 48.0, minf(BANNER_LOWER.x, room), room)
	var r := Rect2(round(ext.x * 0.5 - w * 0.5), strip_line - BANNER_GAP - BANNER_LOWER_H, w, BANNER_LOWER_H)
	for s: Rect2 in status_rects:                # above the status column too, where they share columns
		if r.grow(BANNER_GAP - 0.5).intersects(s):
			r.position.y = s.position.y - BANNER_GAP - BANNER_LOWER_H
	return r


# ------------------------------------------------------------------ type
func _digits_width(s: String, role: String) -> float:
	var cell := _digit_cell(role)
	var w := 0.0
	for ch: String in s:
		w += cell if ch.is_valid_int() else _measure(ch, role).x
	return w


func _digit_cell(role: String) -> float:
	if not _cell_cache.has(role):
		var m := 0.0
		for d: String in "0123456789":
			m = maxf(m, _measure(d, role).x)
		_cell_cache[role] = m
	return _cell_cache[role]


func _measure(s: String, role: String, px_over: float = 0.0) -> Vector2:
	var t: Array = TYPE[role]
	var px: float = px_over if px_over > 0.0 else float(t[0])
	var f := _font(str(t[1]))
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(px * 8.0))).x / 8.0
	w += ceilf(px * float(t[2]) / 1000.0) * s.length()           # the layer draws tracking as whole px a glyph: never under-measure
	return Vector2(w, f.get_height(int(round(px * 8.0))) / 8.0)


func _ascent(px: float, face: String) -> float:
	return _font(face).get_ascent(int(round(px * 8.0))) / 8.0


func _font(face: String) -> Font:
	return _faces.font(face, 0) if _faces != null else ThemeDB.fallback_font


func _fit(s: String, role: String, room: float) -> String:
	var out := s
	while out.length() > 1 and _measure(out, role).x > room:
		out = out.left(out.length() - 1)
	return out


## The layout in px for a window of `px` (TLHud.broadcast_rects): the boxes the kit holds, for a pack placing its own
## corner piece clear of them. The kit reserves nothing it does not draw.
func rects_px(px: Vector2, clear_px: float) -> Dictionary:
	var k: float = UNIT_H / maxf(px.y, 1.0)
	var L := layout(px * k, clear_px * k)
	var out := {}
	for key: String in ["bar", "tab", "strip", "banner", "middle"]:
		if L.has(key):
			out[key] = Rect2((L[key] as Rect2).position / k, (L[key] as Rect2).size / k)
	if L.has("status"):
		out["status"] = (L["status"] as Array).map(func(r: Rect2) -> Rect2: return Rect2(r.position / k, r.size / k))
	return out


## TLHud.set_tag_bars' rows checked: [[frac, Color]] (palette keys resolved), or null after an error.
func tag_bars(bars: Array) -> Variant:
	if bars.size() > 2:
		return _err("set_tag_bars: at most 2 bars")
	var keep: Array = []
	for b: Variant in bars:
		var col: Variant = null
		if b is Array and (b as Array).size() == 2 and ((b as Array)[0] is float or (b as Array)[0] is int):
			col = _color_of((b as Array)[1], "set_tag_bars")
		if col == null:
			return _err("set_tag_bars: a bar is [frac, Color or palette key]: %s" % str(b))
		keep.append([clampf(float((b as Array)[0]), 0.0, 1.0), col])
	return keep


# ------------------------------------------------------------------ helpers
func _player_color() -> Color:
	return sides[0]["color"] if not sides.is_empty() else HOUSE[0]


func _side(id: String) -> Dictionary:
	for s: Dictionary in sides:
		if s["id"] == id:
			return s
	return {}


func _ranks_below(a: Dictionary, b: Dictionary) -> bool:
	# a ranks below b: lower priority, or the same priority and later
	return int(a["priority"]) < int(b["priority"]) or (int(a["priority"]) == int(b["priority"]) and int(a["seq"]) > int(b["seq"]))


func _color_of(c: Variant, where: String) -> Variant:
	if c is Color:
		return c
	if c is String or c is StringName:
		var style := TLStandin.ext("TLStyle")
		if style != null and style.call("has_key", String(c)):
			return style.call("color", String(c))
	_err("%s: '%s' is not a Color or a palette key" % [where, str(c)])
	return null


static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


func _err(msg: String) -> bool:
	push_error("TLHud." + msg)
	return false
