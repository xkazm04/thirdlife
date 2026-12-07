extends RefCounted
## Arsenal hockey on the house broadcast HUD kit (kernel 1.41, lane hudkit, 7 Dec; spec: lane huda's
## arsenal_hockey-INVENTORY.md). The owner: "one compact score bar at the top centre, a small key strip at the bottom,
## everything else hidden until it matters". Arsenal's own file (the template has none); hud.gd (a fork) calls frame()
## once a drawn frame. Presentation only: the kit draws in a window, nothing here reaches the core or the state hash.
##
##   bar      team names and colours, the score, FIRST TO n (or the clock of a timed cut) in the clock cell, the level chip
##   banners  GOAL (centre, the scorer's colour) / FACEOFF then DROP (top) / a trick picked up, a refused shot (lower)
##   status   the trick on F: its name, uses left, the ready bar (replaces the ability plate)
##   strip    the verbs of now (with or without the puck), from the live bindings (replaces the controls panel)

const Ability := preload("ability.gd")
const WORD := {"shotgun": "SHOTGUN", "hip_check": "HIP CHECK", "shield": "SHIELD", "slow_puck": "SLOW PUCK"}
const ALL_ROWS: Array = [[[&"k_w", &"k_a", &"k_s", &"k_d"], "skate"], [&"m_left", "shoot / cross-check"], [&"m_right", "pass / check"],
	[&"k_e", "spin"], [&"k_space", "poke"], [&"k_f", "trick"], [&"k_shift", "sprint"], [&"k_ctrl", "brake"], [&"k_r", "restart"]]
const YELLOW := Color("#ffd966")
const PAPER := Color("#f5f6f8")
const GREY := Color("#8a8f99")

var tl                          # the TLHud (screen.gd, a fork, hands it over when it makes the HUD)
var names: Array = ["BLUE", "ORANGE"]
var abilities: Array = []
var ability_names: Dictionary = {}
var started := false
var strip_key := ""             # the strip's rows in force: "with|trick" etc.
var banner_seen := -1           # flow.gd's banner_start already announced
var counting := false
var dropping := false
var faceoffs := 0
var hint_seen := ""
var trick_held := false
var ended := false


func _init(skin: Dictionary, game: Dictionary) -> void:
	var tn: Array = skin.get("team_names", [])
	for i: int in mini(2, tn.size()):
		names[i] = str(tn[i]).to_upper()
	abilities = game.get("abilities", [])
	ability_names = skin.get("ability_names", {})


## One drawn frame. `hud`: hud.gd (its cards, flow, colours); b_count / b_drop: the faceoff's countdown and DROP.
func frame(hud, snap: Dictionary, ui: Dictionary, phase: String, b_count: bool, b_drop: bool) -> void:
	if tl == null:
		return
	var cards = hud.cards
	if not started:
		started = true
		tl.score_bar([{"id": "0", "name": names[0], "color": hud.col(0)}, {"id": "1", "name": names[1], "color": hud.col(1)}], {"clock": &"off"})
		if not cards.timer and cards.score_to_win > 0:
			tl.set_clock_text("FIRST TO %d" % cards.score_to_win)
		tl.move_child(hud.lay, 0)                # lane huda (QA 7 Dec): thirdjam's layer (the rings) under the kit's layer: a ring never draws over the strip
	hud.keep_top = kit_bottom(tl, hud.lay)     # lane huda (QA): the puck marker and the goal diamond stay below the bar and chip
	if bool(ui.get("paused", false)):
		return                                       # the kit holds its last picture under the pause card
	var score: Array = snap["Score"]
	tl.set_score(&"0", int(score[0]))
	tl.set_score(&"1", int(score[1]))
	if cards.timer:
		tl.set_clock_frames(int(snap.get("TimerLeft", 0)), &"down")
	tl.set_level(cards.level)
	var f: int = int(snap["Frame"])
	var hu: Dictionary = snap["Skaters"][int(snap["HumanIndex"])]
	var end: bool = phase == "win" or phase == "lose"
	# GOAL: flow.gd still decides the goal (its pause and the scorer); the kit draws it, in the scorer's colour
	var fl = hud.flow
	if fl.banner_start >= 0 and fl.banner_start != banner_seen:
		banner_seen = fl.banner_start
		var t: int = int(fl.banner_team)
		tl.banner("GOAL", {"sub": "%s SCORES  ·  %d : %d" % [names[t], int(score[0]), int(score[1])], "place": &"centre",
			"priority": 3, "frames": 110, "side": str(t)})
	elif fl.banner_start < 0:
		banner_seen = -1
	# the faceoff: FACEOFF while it counts, DROP when it drops (timed cue, off the ice)
	if b_count and not counting:
		faceoffs += 1
		var point: bool = not cards.timer and cards.score_to_win > 1 and maxi(int(score[0]), int(score[1])) == cards.score_to_win - 1
		var sub: String = "MATCH POINT" if point else ""
		if faceoffs <= 3:
			sub = (sub + "  ·  " if sub != "" else "") + "SHOOT AT THE DROP"
		tl.banner("FACEOFF", {"sub": sub, "place": &"top", "priority": 2, "frames": maxi(30, int(snap.get("FaceoffCountdown", 90)))})
	counting = b_count
	if b_drop and not dropping:
		tl.banner("DROP", {"place": &"top", "priority": 3, "frames": 30})
	dropping = b_drop
	# a refused shot (main.gd's hint line, "NO SHOT: <why>") as a lower banner, never over the ice
	var hint: String = str(ui.get("pack_hint", ""))
	if hint != "" and hint != hint_seen:
		var cut: int = hint.find(": ")
		tl.banner(hint.left(cut) if cut > 0 else hint, {"sub": hint.substr(cut + 2) if cut > 0 else "", "priority": 1, "frames": 90})
	hint_seen = hint
	# the trick on F: a status row while one is held, a lower banner when one is picked up
	var feed: Dictionary = Ability.ability_feed(hu, abilities, f, ability_names) if not abilities.is_empty() else {}
	var kind: String = _kind(hu, abilities)
	if feed.is_empty() or end:
		tl.set_status(&"trick", {})
	else:
		var ready: bool = float(feed["ready01"]) >= 0.999
		var charges: int = int(hu.get("AbilityCharges", -1))
		var row := {"label": String(ability_names.get(kind, WORD.get(kind, kind.to_upper()))).to_upper(),   # whole: the kit's row grows (1.41 polish)
			"value": "x%d" % charges if charges > 0 else ("ON" if bool(feed["live"]) else ""), "frac": float(feed["ready01"]),
			"color": YELLOW if bool(feed["live"]) else (PAPER if ready else GREY), "warn": true}   # 1.42: the meter warns as it runs out
		tl.set_status(&"trick", row)
		if not trick_held:
			tl.banner("%s ON F" % String(ability_names.get(kind, WORD.get(kind, kind.to_upper()))).to_upper(),
				{"sub": "%d USES" % charges if charges > 0 else "PRESS F", "priority": 2, "frames": 120})
	trick_held = not feed.is_empty()
	# the strip: the verbs of now, swapped in place when the puck changes hands (the kit never re-flashes it)
	var with: bool = bool(ui.get("with_puck", false))
	var key: String = "%s|%s" % [with, trick_held]
	if key != strip_key:
		strip_key = key
		var rows: Array = [[[&"k_w", &"k_a", &"k_s", &"k_d"], "skate"]]   # lane huda (QA A1): skate first, as every game's strip
		rows += [[&"m_left", "shoot"], [&"m_right", "pass"], [&"k_e", "spin"]] if with else [[&"m_left", "cross-check"], [&"m_right", "check"], [&"k_space", "poke"]]
		if trick_held:
			rows.append([&"k_f", "trick"])            # before sprint: the strip leaves out its last rows when it runs out of room
		rows.append([&"k_shift", "sprint"])
		tl.set_controls(ALL_ROWS, {"strip": true, "rows_max": 8, "strip_rows": rows})   # 1.42: the card keeps every key, the strip the rows of now
	if end and not ended and fl.banner_start < 0:
		tl.clear_banners()                           # the end card speaks now (play has stopped)
	ended = end


## The kind of trick held, as ability.gd's feed reads it (the slot's kind, else the armed one, else a live shield).
static func _kind(hu: Dictionary, abilities_: Array) -> String:
	var slot: int = int(hu.get("AbilitySlot", -1))
	if slot >= 0 and slot < abilities_.size():
		return String((abilities_[slot] as Dictionary).get("kind", ""))
	if String(hu.get("AbilityArmed", "")) != "":
		return String(hu.get("AbilityArmed", ""))
	return "shield" if int(hu.get("ShieldFrames", 0)) > 0 else ""


## The kit's bar and level chip bottom in the HUD layer's units (lane huda, QA 7 Dec): hud.gd keeps its markers below it.
static func kit_bottom(tl, lay) -> float:
	var r: Dictionary = tl.broadcast_rects()
	var px: float = 0.0
	for k: String in ["bar", "tab"]:
		if r.get(k) is Rect2 and (r[k] as Rect2).size != Vector2.ZERO:
			px = maxf(px, (r[k] as Rect2).end.y)
	var vh_px: float = lay.get_viewport_rect().size.y
	return px * lay.extent().y / vh_px if vh_px > 0.0 else 0.0
