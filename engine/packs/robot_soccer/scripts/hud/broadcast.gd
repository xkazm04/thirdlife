extends RefCounted
## Robot soccer on the house broadcast HUD (kernel 1.41, lane huda, 7 Dec; the owner: "one compact score bar at the top
## centre, a small key strip at the bottom, everything else hidden until it matters"). screen.gd calls frame() once a
## drawn frame after hud.gd (in broadcast mode hud.gd keeps only what lives on the pitch: the rings, the chevron, the
## goal diamond and the edge arrows, and the end card). Here: the score bar (the two teams in their colours, the clock,
## the level), the key strip (with or without the ball, swapped with the panel's 12-frame hold), the banners (GOAL,
## KICKOFF / DROP, GOLDEN GOAL, the kick hint) and a BOOST status row while the legs are spent. Drawing only: nothing is
## built headless (screen.gd returns first), nothing is read by the core.

const R := preload("rules.gd")
const ROWS_WITH: Array = [[[&"k_w", &"k_a", &"k_s", &"k_d"], "drive"], [&"m_left", "kick"], [&"m_right", "pass"],
	[&"k_space", "tackle"], [&"k_shift", "boost"], [&"k_ctrl", "brake"]]
const ROWS_ALL: Array = [[[&"k_w", &"k_a", &"k_s", &"k_d"], "drive"], [&"m_left", "kick / shove"], [&"m_right", "pass / bump"],
	[&"k_e", "spin"], [&"k_space", "tackle"], [&"k_shift", "boost"], [&"k_ctrl", "brake"], [&"k_r", "restart"]]
const ROWS_WITHOUT: Array = [[[&"k_w", &"k_a", &"k_s", &"k_d"], "drive"], [&"m_left", "shove"], [&"m_right", "bump"],
	[&"k_space", "tackle"], [&"k_shift", "boost"], [&"k_ctrl", "brake"]]

var hud                                 # the pack's TLHud
var view                                # hud.gd
var names: Array = ["HOME", "AWAY"]
var last_frame: int = -1
var last_score: Array = [-1, -1]
var counting: bool = false
var count_digit: int = -1
var golden_said: bool = false
var hint_was: String = ""
var swap: Dictionary = {}               # R.panel_swap_step's memory: the strip's half
var strip_with: int = -1
var shown: Dictionary = {}              # what this frame asked for (tests and stills read it)


func _init(tl_hud, hud_view, skin: Dictionary) -> void:
	hud = tl_hud
	view = hud_view
	var tn: Array = skin.get("team_names", [])
	for t: int in mini(2, tn.size()):
		names[t] = String(tn[t]).to_upper().left(8)
	hud.score_bar([{"id": "t0", "name": names[0], "color": view.col(0)}, {"id": "t1", "name": names[1], "color": view.col(1)}],
		{"clock": &"down" if view.cards.timer else &"off"})
	hud.set_period("")
	hud.move_child(view.lay, 0)               # QA (7 Dec): thirdjam's layer (the rings) under the kit's layer: a ring never draws over the strip
	view.broadcast = true


func frame(snap: Dictionary, ui: Dictionary) -> void:
	shown = {}
	view.keep_top = kit_bottom(hud, view.lay)
	if bool(ui.get("paused", false)):
		return
	var f: int = int(snap["Frame"])
	var score: Array = snap["Score"]
	var phase: String = R.phase_of(snap)
	var end: bool = phase == "win" or phase == "lose"
	if f < last_frame:                                  # a restart (R): the match starts again
		hud.clear_banners()
		last_score = [-1, -1]
		golden_said = false
		counting = false
		count_digit = -1
		swap = {}
	last_frame = f
	hud.set_score(&"t0", int(score[0]))
	hud.set_score(&"t1", int(score[1]))
	hud.set_level(view.cards.level)
	if view.cards.timer:
		var left: int = int(snap.get("TimerLeft", 0))
		if left <= 0 and not end:
			hud.set_clock_text("GOLDEN")
			if not golden_said:
				golden_said = true
				hud.banner("GOLDEN GOAL", {"sub": "NEXT GOAL WINS", "place": &"top", "priority": 2, "frames": 150})
		else:
			hud.set_clock_frames(left, &"down")
	else:
		hud.set_clock_text(R.format_goal_rule(view.cards.score_to_win))
	if last_score[0] >= 0 and (int(score[0]) > last_score[0] or int(score[1]) > last_score[1]):   # a goal
		var by: int = 0 if int(score[0]) > last_score[0] else 1
		hud.banner("GOAL", {"sub": "%s SCORE  ·  %d : %d" % [names[by], int(score[0]), int(score[1])], "place": &"centre",
			"priority": 3, "frames": 110, "side": "t%d" % by})
		shown["goal"] = by
	last_score = [int(score[0]), int(score[1])]
	var cd: int = int(snap["FaceoffCountdown"]) if int(snap["Phase"]) == 3 else 0
	var digit: int = ceili(cd / 60.0)
	if cd > 0 and digit != count_digit and not end:     # the kickoff: HOLD and the seconds, then kick at the drop (the dial's words, off the pitch)
		if counting:
			hud.clear_banner()
		hud.banner("KICKOFF  ·  HOLD %d" % digit, {"sub": "KICK AT THE DROP", "place": &"top", "priority": 2, "frames": cd - (digit - 1) * 60})
		shown["kickoff"] = digit
	count_digit = digit if cd > 0 else -1
	if cd <= 0 and counting and phase == "play":
		hud.clear_banner()
		hud.banner("DROP  ·  KICK!", {"place": &"top", "priority": 2, "frames": R.DROP_FRAMES})
		shown["drop"] = true
	counting = cd > 0
	var hint: String = String(ui.get("pack_hint", ""))
	if hint != "" and hint != hint_was:
		hud.banner(hint, {"place": &"lower", "priority": 1, "frames": 90})
		shown["hint"] = hint
	hint_was = hint
	_strip(bool(ui.get("with_puck", false)), bool(ui.get("press", false)), f)
	var hu: Dictionary = snap["Skaters"][int(snap["HumanIndex"])]
	var st01: float = float(ui.get("stamina01", 1.0))
	if R.legs_spent(st01, bool(hu.get("bSprinting", false))) and phase == "play":
		hud.set_status(&"boost", {"label": "BOOST", "value": "%d" % roundi(st01 * 100.0), "frac": st01, "warn": true})
		shown["boost"] = st01
	else:
		hud.set_status(&"boost", {})


## The key strip: the half with the ball or without, swapped as the controls panel swapped (FControlsPanelSwap's hold).
func _strip(with_ball: bool, press: bool, f: int) -> void:
	R.panel_swap_step(swap, with_ball, press, f)
	var half: int = int(swap["shown"])
	if half != strip_with:
		strip_with = half
		hud.set_controls(ROWS_ALL, {"strip": true, "rows_max": 8, "strip_rows": ROWS_WITH if half == 1 else ROWS_WITHOUT})   # 1.42: the card keeps every key
	shown["strip"] = "with" if half == 1 else "without"


## The kit's bar and level chip bottom in the HUD layer's units (lane huda, QA 7 Dec): hud.gd keeps its markers below it.
static func kit_bottom(tl, lay) -> float:
	var r: Dictionary = tl.broadcast_rects()
	var px: float = 0.0
	for k: String in ["bar", "tab"]:
		if r.get(k) is Rect2 and (r[k] as Rect2).size != Vector2.ZERO:
			px = maxf(px, (r[k] as Rect2).end.y)
	var vh_px: float = lay.get_viewport_rect().size.y
	return px * lay.extent().y / vh_px if vh_px > 0.0 else 0.0


## Lane huda (QA 7 Dec): the goal diamond and the edge arrows stay below the kit's score bar and level chip (keep_top:
## their bottom in the HUD layer's units, kit_bottom above).
static func below_kit(marks: Array, keep_top: float) -> void:
	if keep_top <= 0.0:
		return
	var lim: float = keep_top + 24.0
	for g: Dictionary in marks:
		if g.get("diamond") is Vector2:
			var d: Vector2 = g["diamond"]
			g["diamond"] = Vector2(d.x, maxf(d.y, lim))
		if g.get("arrow") is Vector2:
			var a: Vector2 = g["arrow"]
			g["arrow"] = Vector2(a.x, maxf(a.y, lim))
		elif g.get("arrow") is Dictionary and (g["arrow"] as Dictionary).get("at") is Vector2:
			var at: Vector2 = g["arrow"]["at"]
			(g["arrow"] as Dictionary)["at"] = Vector2(at.x, maxf(at.y, lim))
