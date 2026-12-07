extends SceneTree
## Kernel 1.41, the broadcast HUD kit (lane hudkit, 7 Dec): blocks 970-973 run this headless with one group after `--`:
## layout | strip | banner | compat. One line per case: "HUDKIT <id> PASS|FAIL <detail>". Errors a case provokes on
## purpose begin "ERROR: TLHud." and are counted by the case, nothing else may log an error.

const B := preload("res://kernel/api/tl_hud_broadcast.gd")
const D := preload("res://kernel/api/tl_hud_broadcast_draw.gd")
const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(1024, 768), Vector2i(2560, 1080)]

var failed := false
var ctx: TLContext
var _inputs: Array = []                 # TLInput nodes outside the tree, freed before quitting


func _initialize() -> void:
	run.call_deferred()


func check(id: String, ok: bool, detail: String = "") -> void:
	print("HUDKIT %s %s %s" % [id, "PASS" if ok else "FAIL", detail])
	failed = failed or not ok


func make_hud() -> TLHud:
	ctx = TLContext.new()
	ctx.manifest = {"capabilities": ["ui", "input", "camera", "rules"]}
	ctx.input = TLInput.new()
	_inputs.append(ctx.input)
	ctx.cameras = TLCameras.new()
	root.add_child(ctx.cameras)
	var prev := TLContext.enter(ctx)
	var hud := TLHud.create()
	root.add_child(hud)
	ctx.input.declare(&"fwd", [KEY_W])
	ctx.input.declare(&"back", [KEY_S])
	ctx.input.declare(&"left", [KEY_A])
	ctx.input.declare(&"right", [KEY_D])
	ctx.input.declare(&"kick", [], [MOUSE_BUTTON_LEFT])
	ctx.input.declare(&"pass", [], [MOUSE_BUTTON_RIGHT])
	ctx.input.declare(&"boost", [KEY_SHIFT])
	ctx.input.declare(&"jump", [KEY_SPACE])
	ctx.input.declare(&"cam", [KEY_C])
	TLContext.leave(prev)
	return hud


func full_kit(hud: TLHud, place: String = "lower") -> void:
	hud.score_bar([{"id": "blue", "name": "CHAMPION", "color": Color("#2f6bff")}, {"id": "gold", "name": "WANDERER", "color": Color("#f2b51b")}])
	hud.set_score(&"blue", 2)
	hud.set_score(&"gold", 11)
	hud.set_clock("OT 1:23")
	hud.set_period("P3")
	hud.set_level("ALL STAR")
	hud.set_controls(ROWS, {"strip": true})
	hud.set_status(&"boost", {"label": "BOOST", "value": "100", "frac": 1.0})
	hud.set_status(&"wall", {"label": "WALL", "value": "44", "frac": 0.44})
	hud.banner("A VERY LONG BANNER LINE THAT HAS TO BE FITTED INTO ITS PLATE", {"sub": "and a sub line that is long too", "place": place})


const ROWS := [[[&"fwd", &"back", &"left", &"right"], "move"], [&"kick", "kick"], [&"pass", "pass"], [&"boost", "boost"], [&"jump", "jump"], [&"cam", "ball cam"], [&"kick", "shoot"]]


func run() -> void:
	var group: String = (OS.get_cmdline_user_args() + PackedStringArray(["layout"]))[0]
	match group:
		"layout":
			layout_cases()
		"strip":
			strip_cases()
		"banner":
			banner_cases()
		"compat":
			compat_cases()
	for i: Node in _inputs:
		i.free()
	var faces: GDScript = load(B.FACES_PATH)       # the faces' static caches, so the exit reports no resource in use
	faces._base.clear()
	faces._var.clear()
	quit(1 if failed else 0)


# ------------------------------------------------------------------ 970: layout
func pieces(r: Dictionary) -> Dictionary:
	var out := {}
	for k: String in ["bar", "tab", "strip", "banner"]:
		if r.has(k):
			out[k] = r[k]
	if r.has("status"):
		for i: int in (r["status"] as Array).size():
			out["status%d" % i] = r["status"][i]
	return out


func layout_cases() -> void:
	for place: String in ["lower", "top", "centre"]:
		for sz: Vector2i in SIZES:
			var hud := make_hud()
			full_kit(hud, place)
			var r: Dictionary = hud.broadcast_rects(sz)
			var k: float = sz.y / 720.0
			var safe := Rect2(B.SAFE * k, Vector2(sz) - B.SAFE * 2.0 * k).grow(0.5)
			var p := pieces(r)
			var why := PackedStringArray()
			for a: String in p:
				if a == "banner" and place == "centre":
					continue
				if not safe.encloses(p[a]):
					why.append("%s %s outside the safe area" % [a, p[a]])
				if a != "banner" and (p[a] as Rect2).intersects(r["middle"]):
					why.append("%s over the middle box" % a)
				for b: String in p:
					if a < b and (p[a] as Rect2).intersects(p[b]):
						why.append("%s overlaps %s" % [a, b])
			if place == "lower" and (r["banner"] as Rect2).intersects(r["middle"]):
				why.append("lower banner in the middle box")
			if not r.has("strip") or not r.has("bar") or not r.has("banner") or (r.get("status", []) as Array).size() != 2:
				why.append("a piece is missing: %s" % str(r.keys()))
			if (r["bar"] as Rect2).size.x > B.BAR_MAX_W * k + 0.5:
				why.append("bar %.0f px wider than %.0f" % [(r["bar"] as Rect2).size.x, B.BAR_MAX_W * k])
			check("hud.kit.layout.%s_%dx%d" % [place, sz.x, sz.y], why.is_empty(), "; ".join(why))
			hud.free()
	# the text floor: every role's cap height, measured from the glyph, and every text the kit queues on a layer
	var why := PackedStringArray()
	var ts := TextServerManager.get_primary_interface()
	var faces: GDScript = load(B.FACES_PATH)
	for role: String in B.TYPE:
		var t: Array = B.TYPE[role]
		var f: Font = faces.font(str(t[1]), 0)
		var rid: RID = f.get_rids()[0]
		var g: int = ts.font_get_glyph_index(rid, int(t[0]) * 4, "H".unicode_at(0), 0)
		var cap: float = ts.font_get_glyph_size(rid, Vector2i(int(t[0]) * 4, 0), g).y / 4.0
		if cap < B.CAP_FLOOR - 0.01 or float(t[0]) * B.CAP_EM < B.CAP_FLOOR:
			why.append("%s cap %.2f px" % [role, cap])
	var hud2 := make_hud()
	full_kit(hud2)
	hud2.set_clock_text("FIRST TO 3")
	var lay := TLHudLayer.new()
	lay.unit_h = 720.0
	var n := 0
	for place: String in ["lower", "top", "centre"]:
		hud2.clear_banners()
		hud2.banner("EVENT", {"sub": "sub", "place": place})
		D.draw(hud2._bc, lay, Vector2(1280, 720), 0.0)
		for op: Array in lay._ops:
			if int(op[0]) == 1:
				n += 1
				if float(op[3]) * 4.0 / 3.0 * B.CAP_EM < B.CAP_FLOOR - 0.01:
					why.append("drawn '%s' at %.1f pt" % [op[2], op[3]])
	lay.free()
	check("hud.kit.layout.floor", why.is_empty() and n > 20, "%d texts drawn; %s" % [n, "; ".join(why)])
	# tabular digits
	var bc = hud2._bc
	var w0: float = bc._digits_width("0:00", "clock")
	var wobble := 0.0
	for m: int in 10:
		for s: int in 60:
			wobble = maxf(wobble, absf(bc._digits_width("%d:%02d" % [m, s], "clock") - w0))
	for d: int in 10:
		wobble = maxf(wobble, absf(bc._digits_width(str(d), "score") - bc._digits_width("0", "score")))
	check("hud.kit.digits", wobble < 0.01, "widest difference %.3f px" % wobble)
	# bar widths: 1, 2 (long names, 3 digits), 4 sides; free clock text keeps the digit cells
	var widths := PackedStringArray()
	var ok := true
	for list: Array in [[{"id": "a"}], [{"id": "a", "name": "CHAMPIONS"}, {"id": "b", "name": "WANDERERS"}], [{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}]]:
		bc.score_bar(list, {})
		for s: Dictionary in list:
			bc.set_score(s["id"], 999)
		bc.set_clock("FIRST TO 3")
		var L: Dictionary = bc.layout(Vector2(1280, 720))
		var w: float = (L["bar"] as Rect2).size.x
		widths.append("%d sides %.0f" % [list.size(), w])
		ok = ok and w <= B.BAR_MAX_W + 0.01
		for c: Array in L["cell_kinds"]:
			ok = ok and (c[0] != "score" or float(c[1]) == B.SCORE_W.y)
	check("hud.kit.layout.bar_width", ok, ", ".join(widths))
	# a lower banner sits above the strip and the status column (a narrow window, two status rows, a wide banner)
	var why2 := PackedStringArray()
	for sz: Vector2i in SIZES:
		var r: Dictionary = hud2.broadcast_rects(sz)
		hud2.clear_banners()
		hud2.banner("A VERY LONG BANNER LINE THAT HAS TO BE FITTED INTO ITS PLATE AND MORE", {"sub": "sub"})
		r = hud2.broadcast_rects(sz)
		var bn: Rect2 = r["banner"]
		for key: String in ["strip"]:
			if bn.end.y > (r[key] as Rect2).position.y - 0.5:
				why2.append("%dx%d banner bottom %.0f below the strip top %.0f" % [sz.x, sz.y, bn.end.y, (r[key] as Rect2).position.y])
		for st: Rect2 in r["status"]:
			if bn.intersects(st):
				why2.append("%dx%d banner over status" % [sz.x, sz.y])
	hud2.free()
	check("hud.kit.layout.lower_clear", why2.is_empty(), "; ".join(why2))
	# 2: the reserved rects are what is drawn, nothing more
	var hud3 := make_hud()
	hud3.score_bar([{"id": "a"}, {"id": "b"}])
	var r3: Dictionary = hud3.broadcast_rects(Vector2i(1280, 720))
	check("hud.kit.layout.reserved", r3.has("bar") and not r3.has("strip") and not r3.has("status") and not r3.has("banner") and not r3.has("tab"), str(r3.keys()))
	hud3.free()


# ------------------------------------------------------------------ 971: the key strip (WP-10-11)
func strip_cases() -> void:
	var hud := make_hud()
	hud.set_controls(ROWS)
	check("hud.strip.default_off", hud._bc == null and (hud.broadcast_state()["strip"] as Array).is_empty(), "")
	hud.set_controls(ROWS, {"strip": true})
	var rows: Array = hud.broadcast_state()["strip"]
	check("hud.strip.rows", rows.size() == 6 and rows[0] == ["W S A D", "move"] and rows[1] == ["LMB", "kick"], str(rows))
	var L: Dictionary = hud._bc.layout(Vector2(1280, 720))
	check("hud.strip.fits", L.has("strip") and (L["items"] as Array).size() >= 4 and (L["strip"] as Rect2).size.x <= 1280 * B.STRIP_SHARE, "%d items, %s" % [(L.get("items", []) as Array).size(), L.get("strip")])
	ctx.input.declare(&"kick", [KEY_E])
	rows = hud.broadcast_state()["strip"]
	check("hud.strip.rebind_text", rows[1] == ["E", "kick"], str(rows[1]))
	for i: int in 1199:
		hud._physics_process(0.0)
	var a1: float = hud.broadcast_state()["strip_alpha"]
	hud._physics_process(0.0)
	var a2: float = hud.broadcast_state()["strip_alpha"]
	check("hud.strip.compact", a1 == 1.0 and is_equal_approx(a2, 0.55), "frame 1199 %.2f, frame 1200 %.2f" % [a1, a2])
	hud.set_controls([[&"jump", "jump"], [&"boost", "boost"], [&"cam", "cam"]], {"strip": true, "rows_max": 2})
	rows = hud.broadcast_state()["strip"]
	check("hud.strip.rows_max", rows.size() == 2 and rows[0] == ["Space", "jump"], str(rows))
	check("hud.strip.swap_in_place", is_equal_approx(float(hud.broadcast_state()["strip_alpha"]), 0.55), "a swap mid-match keeps the compact strip (no flash)")
	var h2 := make_hud()
	h2.set_controls(ROWS, {"strip": true})
	for i: int in 600:
		h2._physics_process(0.0)
	h2.set_controls([[&"jump", "jump"]], {"strip": true})
	for i: int in 600:
		h2._physics_process(0.0)
	check("hud.strip.timer_first_call", is_equal_approx(float(h2.broadcast_state()["strip_alpha"]), 0.55) and h2.broadcast_state()["strip"] == [["Space", "jump"]], "600 + 600 frames across a swap = compact")
	hud.free()
	h2.free()


# ------------------------------------------------------------------ 972: banners
func banner_cases() -> void:
	var hud := make_hud()
	hud.score_bar([{"id": "blue", "color": Color("#2f6bff")}, {"id": "gold", "color": Color("#f2b51b")}])
	var bc = hud._bc
	hud.banner("low", {"priority": 1, "frames": 100})
	hud.banner("high", {"priority": 3, "frames": 100})
	check("hud.kit.banner.preempt", bc.current["text"] == "high" and bc.queue.is_empty(), "%s, %d queued" % [bc.current.get("text"), bc.queue.size()])
	hud.banner("b1", {"priority": 1, "frames": 300})
	hud.banner("b2", {"priority": 2, "frames": 300})
	hud.banner("b3", {"priority": 2, "frames": 500})
	var order := PackedStringArray()
	for i: int in 1000:
		hud._physics_process(0.0)
		var t: String = hud.broadcast_state()["banner"]
		if not t.is_empty() and (order.is_empty() or order[-1] != t):
			order.append(t)
	check("hud.kit.banner.queue_order", ",".join(order) == "high,b2,b3", ",".join(order))
	hud.clear_banners()
	hud.banner("now", {"frames": 50})
	hud.banner("stale", {"frames": 20})
	for i: int in 60:
		hud._physics_process(0.0)
	check("hud.kit.banner.expiry", hud.broadcast_state()["banner"] == "" and bc.queue.is_empty(), "a banner that waited past its frames is dropped")
	hud.banner("same", {"frames": 30})
	for i: int in 20:
		hud._physics_process(0.0)
		hud.banner("same", {"frames": 30})
	check("hud.kit.banner.repeat", hud.broadcast_state()["banner"] == "same" and bc.queue.is_empty() and int(bc.current["age"]) <= B.BANNER_IN, "age %d" % int(bc.current["age"]))
	hud.clear_banners()
	hud.banner("shown", {"priority": 9})
	for i: int in 7:
		hud.banner("q%d" % i, {"priority": 1 + i % 2})
	var kept := PackedStringArray()
	for q: Dictionary in bc.queue:
		kept.append(q["text"])
	check("hud.kit.banner.cap", bc.queue.size() == B.BANNER_QUEUE_MAX and not kept.has("q0") and kept.has("q1") and kept.has("q6"), ",".join(kept))
	hud.clear_banners()
	hud.banner("GOAL", {"place": &"centre", "side": &"gold"})
	var gold: bool = bc.current["accent"] == Color("#f2b51b")
	hud.clear_banners()
	hud.banner("GOAL", {"place": &"centre"})
	check("hud.kit.banner.side_accent", gold and bc.current["accent"] == B.CHIP, "side colour when given, house accent otherwise")
	hud.clear_banners()
	hud.banner("held", {"frames": 0})
	hud.banner("next", {"frames": 0})
	for i: int in 5000:
		hud._physics_process(0.0)
	var held: bool = hud.broadcast_state()["banner"] == "held" and bc.queue.size() == 1
	hud.clear_banner()
	hud._physics_process(0.0)
	check("hud.kit.banner.hold", held and hud.broadcast_state()["banner"] == "next", "frames 0 stays until clear_banner; the queued one comes next")
	hud.clear_banners()
	hud.banner("GOAL", {"place": &"centre"})
	var lay := TLHudLayer.new()
	lay.unit_h = 720.0
	hud.banner("other", {"place": &"top", "priority": 0})
	D.draw(bc, lay, Vector2(1280, 720), 0.0)
	var drawn := 0
	for op: Array in lay._ops:
		if int(op[0]) == 1 and (op[2] == "GOAL" or op[2] == "OTHER"):
			drawn += 1
	lay.free()
	check("hud.kit.banner.one", drawn == 1, "%d banners drawn" % drawn)
	hud.free()


# ------------------------------------------------------------------ 973: old calls unchanged, the rest of 1.41
func compat_cases() -> void:
	var hud := make_hud()
	var rules := TLRules.create({"sides": ["home", "away"], "periods": 3, "period_seconds": 60})
	root.add_child(rules)
	rules.start()
	hud.add_score(rules, "home", &"top_left")
	hud.add_clock(rules, &"top")
	hud.add_label(&"hint", "Space: jump", &"bottom")
	hud.set_controls(ROWS)
	hud.set_controls(ROWS, {"strip": false})
	hud._physics_process(0.0)
	var kids := PackedStringArray()
	for c: Node in hud.get_children():
		kids.append(c.name)
	check("hud.kit.compat", hud._bc == null and ",".join(kids) == "score_home,clock,hint" and hud.text_of(&"score_home") == "home 0" and hud.text_of(&"clock") == rules.clock_text() + "  P1", ",".join(kids) + " | " + hud.text_of(&"clock"))
	hud.score_bar([{"id": "home"}, {"id": "away"}], {"rules": rules})
	rules.add_score("away")
	var st: Dictionary = hud.broadcast_state()
	check("hud.kit.rules", st["score"] == {"home": 0, "away": 1} and st["clock"] == rules.clock_text().trim_prefix("0") and st["period"] == "P1", str(st))
	hud.set_score(&"home", 4)
	hud.set_clock_frames(13260)
	check("hud.kit.pushed", hud.broadcast_state()["score"]["home"] == 4 and hud.broadcast_state()["clock"] == "3:41", str(hud.broadcast_state()))
	hud.set_clock_text("first to 3")
	var ct: String = hud.broadcast_state()["clock"]
	hud.set_clock_text("PRACT")
	var w5: String = hud.broadcast_state()["clock"]
	hud.score_bar([{"id": "home", "color": &"car_red"}, {"id": "away", "color": "car_blue"}], {"rules": rules})
	var keyed: bool = hud._bc.sides[0]["color"] == TLStyle.color("car_red")
	check("hud.kit.clock_text", ct == "FIRST TO 3" and w5 == "PRACT" and B.clock_is_digits(w5) and keyed, "%s, %s, palette keys %s" % [ct, w5, keyed])
	check("hud.kit.headless", hud._bc_layer == null and hud._tag_layer == null and hud.get_node_or_null("layer__broadcast") == null, "nothing that draws is built headless")
	var errs := 0
	hud.score_bar([{"id": "a", "colour": Color.RED}])
	hud.banner("x", {"where": "top"})
	hud.set_status(&"s", {"lable": "X"})
	hud.set_controls(ROWS, {"strip": true, "rows": 2})
	var target := Node3D.new()
	root.add_child(target)
	hud.add_tag(&"rival", target, "", Vector3(0, 2, 0), {"bars": [[0.8, Color.RED], [0.4, Color.YELLOW]]})
	var bars_ok: bool = hud.tag_bars_of(&"rival").size() == 2 and is_equal_approx(float(hud.tag_bars_of(&"rival")[1][0]), 0.4)
	hud.set_tag_bars(&"rival", [[1.0, Color.RED], [1.0, Color.RED], [1.0, Color.RED]])
	check("hud.kit.tag_bars", bars_ok and hud.tag_bars_of(&"rival").size() == 2, str(hud.tag_bars_of(&"rival")))
	var h4 := make_hud()
	h4.set_status(&"t", {"label": "SLOW PCK", "value": "x3", "frac": 1.0})
	var lay4 := TLHudLayer.new()
	lay4.unit_h = 720.0
	D.draw(h4._bc, lay4, Vector2(1280, 720), 0.0)
	var bar_end := 0.0
	var val_x := 99999.0
	for op: Array in lay4._ops:
		if int(op[0]) == 0 and is_equal_approx((op[2] as Vector2).y, 4.0):
			bar_end = maxf(bar_end, (op[1] as Vector2).x + (op[2] as Vector2).x)
		if int(op[0]) == 1 and (op[2] == "x" or op[2] == "3"):
			val_x = minf(val_x, (op[1] as Rect2).position.x)
	lay4.free()
	h4.free()
	check("hud.kit.status_clear", bar_end > 0.0 and bar_end <= val_x, "bar ends %.1f, value starts %.1f" % [bar_end, val_x])
	check("hud.kit.strict", hud.broadcast_state()["status"] == [] and hud.broadcast_state()["banner"] == "" and hud._bc.sides.size() == 2, "unknown keys are errors and change nothing")
	hud.free()
	rules.free()
	target.free()
