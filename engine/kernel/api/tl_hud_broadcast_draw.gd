extends RefCounted
## Kernel 1.41: the broadcast kit's drawing (tl_hud_broadcast.gd holds the state and the layout). Static functions on the
## kit `bc`, into a TLHudLayer of 720 units a screen. Loaded by path; no class_name.

const B := preload("res://kernel/api/tl_hud_broadcast.gd")


static func draw(bc, lay, ext: Vector2, clear_bottom: float) -> void:
	lay.clear()
	bc._last_ext = ext
	if not bc._shown:
		return
	var L: Dictionary = bc.layout(ext, clear_bottom)
	var v: Dictionary = bc.values()
	if L.has("bar"):
		_draw_bar(bc, lay, L, v)
	if L.has("strip"):
		_draw_strip(bc, lay, L)
	if L.has("status"):
		var rects: Array = L["status"]
		var i := 0
		for id: String in bc.status:
			_draw_status(bc, lay, rects[i], bc.status[id])
			i += 1
	if L.has("banner"):
		_draw_banner(bc, lay, L["banner"], bc.current, ext)


static func _draw_bar(bc, lay, L: Dictionary, v: Dictionary) -> void:
	var rects: Array = L["cells"]
	var kinds: Array = L["cell_kinds"]
	var n: int = rects.size()
	for i: int in n:
		var r: Rect2 = rects[i]
		var k: Array = kinds[i]
		var first: bool = i == 0
		var last: bool = i == n - 1
		match k[0]:
			"name":
				var s: Dictionary = bc.sides[int(k[2])]
				lay.box(r.position, r.size, B._a(B.PANEL, 0.9), 4.0 if (first or last) else 0.0)
				var ex: float = r.position.x if first else r.end.x - 4.0
				lay.box(Vector2(ex, r.position.y), Vector2(4, r.size.y), s["color"])
				var nm: String = bc._fit(str(s["name"]), "name", r.size.x - 20.0)
				_text(bc, lay, Vector2(r.get_center().x + (2.0 if first else -2.0), r.get_center().y), nm, "name", B.TEXT, 0.5)
				if bc.meters.has(s["id"]):
					var mw: float = r.size.x - 8.0
					var mx: float = r.position.x + 4.0 if first else r.position.x
					lay.box(Vector2(mx, r.end.y - 5.0), Vector2(mw, 3), B._a(B.INK, 0.7))
					var f: float = mw * float(bc.meters[s["id"]])
					lay.box(Vector2(mx if first else mx + mw - f, r.end.y - 5.0), Vector2(f, 3), s["color"])
			"score":
				var s: Dictionary = bc.sides[int(k[2])]
				var c: Color = s["color"]
				lay.box(r.position, r.size, c, 4.0 if (first or last) else 0.0)
				_digits(bc, lay, r.get_center(), str(v["score"][s["id"]]), "score", B.INK if c.get_luminance() > 0.6 else Color.WHITE)
			"clock":
				lay.box(r.position, r.size, B._a(B.INK, 0.92), 4.0 if (first or last) else 0.0)
				if B.clock_is_digits(str(v["clock"])):
					_digits(bc, lay, r.get_center(), str(v["clock"]), "clock", B.TEXT)
				else:
					_text(bc, lay, r.get_center(), bc._fit(str(v["clock"]), "clock_text", r.size.x - 16.0), "clock_text", B.TEXT, 0.5)
	if L.has("tab"):
		var t: Rect2 = L["tab"]
		lay.box(t.position, t.size, B._a(B.PANEL, 0.86), 4.0)
		lay.box(t.position, Vector2(t.size.x, 4), B._a(B.PANEL, 0.86))          # square top: it hangs from the bar
		var x: float = t.position.x + 10.0
		var cy: float = t.get_center().y
		if not (v["period"] as String).is_empty():
			x += _text(bc, lay, Vector2(x, cy), v["period"], "tab", B.TEXT, 0.0) + 10.0
		if not (v["level"] as String).is_empty():
			var cw: float = bc._measure(v["level"], "chip").x + 12.0
			lay.box(Vector2(x, t.position.y + 3.0), Vector2(cw, t.size.y - 6.0), B.CHIP, 3.0)
			_text(bc, lay, Vector2(x + cw * 0.5, cy), v["level"], "chip", B.INK, 0.5, false)


static func _draw_strip(bc, lay, L: Dictionary) -> void:
	var r: Rect2 = L["strip"]
	var a: float = bc.strip_alpha()                    # the text fades to 85 %; the plate keeps its 0.78 (QA K3: readable on sand and ice)
	lay.box(r.position, r.size, B._a(B.PANEL, 0.78), 4.0, B.EDGE, 1.0)
	lay.box(r.position, Vector2(r.size.x, 2), bc._player_color())
	for it: Array in L["items"]:
		var cw: float = it[2]
		var x: float = r.position.x + float(it[4])
		var cy: float = r.position.y + 15.0 + B._STRIP_LINE * int(it[5])
		lay.box(Vector2(x, cy - 10.0), Vector2(cw, 20), B._a(B.TEXT, 0.92 * a), 3.0)
		_text(bc, lay, Vector2(x + cw * 0.5, cy), it[0], "cap", B._a(B.INK, a), 0.5, false)
		_text(bc, lay, Vector2(x + cw + 6.0, cy), it[1], "word", B._a(B.TEXT, a), 0.0)


static func _draw_status(bc, lay, r: Rect2, row: Dictionary) -> void:
	lay.box(r.position, r.size, B._a(B.PANEL, 0.78), 4.0, B.EDGE, 1.0)
	var cy: float = r.get_center().y
	var lw: float = _text(bc, lay, Vector2(r.position.x + 8.0, cy), row["label"], "status_label", B.DIM, 0.0)
	if row.has("frac"):
		var bx: float = maxf(r.position.x + 8.0 + lw + 8.0, r.position.x + 64.0)
		var vw: float = bc._digits_width(str(row["value"]), "status_value")
		var bw: float = clampf(r.end.x - 8.0 - vw - 8.0 - bx, 0.0, 56.0)     # the bar never runs under the value
		if bw >= 12.0:
			lay.box(Vector2(bx, cy - 2.0), Vector2(bw, 4), B._a(B.INK, 0.7), 2.0)
			lay.box(Vector2(bx, cy - 2.0), Vector2(bw * float(row["frac"]), 4), _warn_color(float(row["frac"])) if row.has("warn") else row["color"], 2.0)
	_digits(bc, lay, Vector2(r.end.x - 8.0, cy), row["value"], "status_value", B.TEXT, 1.0)


static func _draw_banner(bc, lay, r: Rect2, b: Dictionary, ext: Vector2) -> void:
	var age: int = int(b["age"])
	var left: int = int(b["frames"]) - age if int(b["frames"]) > 0 else B.BANNER_OUT
	var a: float = clampf(minf(float(age + 1) / B.BANNER_IN, float(left) / B.BANNER_OUT), 0.0, 1.0)
	var acc: Color = b["accent"]
	match b["place"]:
		&"centre":
			lay.box(r.position, r.size, B._a(B.INK, 0.55 * a))
			lay.box(r.position, Vector2(ext.x, 4), B._a(acc, a))
			lay.box(Vector2(0, r.end.y - 4.0), Vector2(ext.x, 4), B._a(acc, a))
			var has_sub: bool = not (b["sub"] as String).is_empty()
			var room: float = ext.x - B.SAFE.x * 2.0
			_text_fit(bc, lay, Vector2(ext.x * 0.5, r.position.y + (44.0 if has_sub else 52.0)), b["text"], "centre", B._a(Color.WHITE, a), 0.5, room)
			if has_sub:
				_text_fit(bc, lay, Vector2(ext.x * 0.5, r.position.y + 84.0), b["sub"], "centre_sub", B._a(B.TEXT, a), 0.5, room)
		&"top":
			lay.box(r.position, r.size, B._a(B.PANEL, 0.88 * a), 4.0, B._a(B.EDGE, a), 1.0)
			lay.box(Vector2(r.position.x, r.end.y - 2.0), Vector2(r.size.x, 2), B._a(acc, a))
			if (b["sub"] as String).is_empty():
				_text_fit(bc, lay, r.get_center(), b["text"], "top", B._a(B.TEXT, a), 0.5, r.size.x - 40.0)
			else:
				var x: float = r.position.x + 20.0
				x += _text_fit(bc, lay, Vector2(x, r.get_center().y), b["text"], "top", B._a(B.TEXT, a), 0.0, r.size.x - 40.0) + 14.0
				_text_fit(bc, lay, Vector2(x, r.get_center().y), b["sub"], "tab", B._a(B.DIM, a), 0.0, r.end.x - 20.0 - x)
		_:
			var slide: float = (1.0 - a) * 12.0
			var p := r.position + Vector2(0, slide)
			lay.box(p, r.size, B._a(B.PANEL, 0.88 * a), 4.0, B._a(B.EDGE, a), 1.0)
			lay.box(p, Vector2(4, r.size.y), B._a(acc, a), 2.0)
			var has_sub: bool = not (b["sub"] as String).is_empty()
			var cx: float = p.x + r.size.x * 0.5
			_text_fit(bc, lay, Vector2(cx, p.y + (17.0 if has_sub else 26.0)), b["text"], "lower", B._a(B.TEXT, a), 0.5, r.size.x - 32.0)
			if has_sub:
				_text_fit(bc, lay, Vector2(cx, p.y + 38.0), b["sub"], "lower_sub", B._a(B.DIM, a), 0.5, r.size.x - 32.0)


## Text whose cap height is centred on `at.y`, `ax` of its width at `at.x`. Returns its width.
static func _text(bc, lay, at: Vector2, s: String, role: String, color: Color, ax: float, shadow: bool = true, px_over: float = 0.0) -> float:
	var t: Array = B.TYPE[role]
	var px: float = px_over if px_over > 0.0 else float(t[0])
	var sz: Vector2 = bc._measure(s, role, px)
	var top: float = at.y + px * B.CAP_EM * 0.5 - bc._ascent(px, str(t[1]))
	var o := {"face": t[1], "tracking": t[2], "align": Vector2(ax, 0)}
	if shadow:
		o["shadow"] = Vector2(0, 1)
		o["shadow_color"] = Color(0, 0, 0, 0.45)
	lay.text(Vector2(at.x, top), s, px * 0.75, color, o)
	return sz.x


## Figures in cells of the face's widest digit (tabular whatever the face does), centred (ax 0.5) or right-set (1.0).
static func _digits(bc, lay, at: Vector2, s: String, role: String, color: Color, ax: float = 0.5) -> void:
	var w: float = bc._digits_width(s, role)
	var x: float = at.x - w * ax
	var cell: float = bc._digit_cell(role)
	for ch: String in s:
		var cw: float = cell if ch.is_valid_int() else bc._measure(ch, role).x
		_text(bc, lay, Vector2(x + cw * 0.5, at.y), ch, role, color, 0.5)
		x += cw


## 1.41: the no-text bars over a tag (a targeted rival's health and posture): up to 2 bars of 56 x 5 px, 2 px apart,
## centred on `at` (units), their bottom at `at.y`. `bars` = [[frac, Color]].
static func tag_bars(lay, at: Vector2, bars: Array) -> void:
	var y: float = at.y - bars.size() * 7.0
	for b: Array in bars:
		var p := Vector2(round(at.x - 28.0), round(y))
		lay.box(p - Vector2(1, 1), Vector2(58, 7), B._a(B.INK, 0.8), 2.0)
		lay.box(p, Vector2(56.0 * clampf(float(b[0]), 0.0, 1.0), 5), b[1], 1.0)
		y += 7.0


## Text in `room` units: shrunk toward the floor (16 px, 11 px cap height) first; cut with an ellipsis only at the floor.
## Returns its width.
static func _text_fit(bc, lay, at: Vector2, s: String, role: String, color: Color, ax: float, room: float) -> float:
	var px: float = float(B.TYPE[role][0])
	var w: float = bc._measure(s, role).x
	if w <= room:
		return _text(bc, lay, at, s, role, color, ax)
	var floor_px: float = ceilf(B.CAP_FLOOR / B.CAP_EM)
	px = maxf(floor_px, floorf(px * room / w))
	while px > floor_px and bc._measure(s, role, px).x > room:
		px -= 1.0
	var out := s
	while out.length() > 1 and bc._measure(out if out == s else out + "…", role, px).x > room:
		out = out.left(out.length() - 1).strip_edges()
	return _text(bc, lay, at, out if out == s else out + "…", role, color, ax, true, px)


## QA K5: healthy above 30 %, low to 10 %, critical below.
static func _warn_color(frac: float) -> Color:
	return Color("#8fdc6a") if frac > 0.3 else (B.CHIP if frac > 0.1 else Color("#ff5a4f"))
