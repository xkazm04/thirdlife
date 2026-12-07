extends RefCounted
## What the player sees and hears. The HUD (day of 7 Dec 2026, the broadcast kit of kernel API 1.41; 1.42: the strip
## keeps the keys of now, the pause card all of them): the score bar top
## centre (YOU | round wins | round clock | round wins | the rival, both healths as the side meters, the round in the
## tab, the taunt stars won (else CHAMPION from rung 3) in the chip), your STAMINA and POSTURE as status rows, the key strip, one banner at a time
## for the big moments (PARRY, GUARD BREAK, WALL SPLAT, CLASH, COUNTER, K.O.; ROUND n, the round and match results in
## the centre while play waits) and for the cues that teach; on the world, over the rival: his health and posture bars
## and the word of what he is about to do (HEAVY, BASH, the red UNBLOCKABLE, OPEN). Also the charged heavy's red flash,
## effects, sounds and shake, and the cameras. Drawing only: nothing here is read by the rules or the state hash.

const TITLE_MAX: int = 30                ## a lower banner's title in glyphs; a longer cue becomes TIP over its line
const SUB_MAX: int = 78                  ## its sub line in glyphs (at 1280x720)

var g
var hud: TLHud
var banner_left: int = 0
var cue_left: int = 0
var rally_told: bool = false             ## RALLY explained once a match (round 8)
var _rival_name: String = ""            ## the rival the score bar names
var _keys: String = ""                  ## the strip's context now: "fight" or "end" (kit 1.42)
var _last: Dictionary = {}              ## the last banner asked: a cue in the same moment becomes its sub line
var _last_f: int = -1
var _tag_body = null                    ## the body the tag (and its bars) stands over
var tag_left: int = 0                   ## frames the tag over the rival still shows
var tag_st: String = ""                 ## the state the tag lasts through ("" = by time)
var cam_pos: Vector3 = Vector3.ZERO
var cam_look: Vector3 = Vector3.ZERO
var views: Array = [&"duel", &"side", &"arena"]
var view_i: int = 0
var side_sign: float = 1.0
var cam_side: float = 1.0                ## the play camera's shoulder: 1 right, -1 left (round 10: it swings at the wall)
var flames: Array = []                 ## [node, frames left]
var ko_left: int = 0                    ## frames the KO camera still holds
var ko_body = null                     ## the fighter who fell
var ko_prev: StringName = &"duel"


func setup(main) -> void:
	g = main
	hud = TLHud.create()
	g.ctx.root.add_child(hud)
	_bar_sides()
	hud.font_size = 26
	hud.add_tag(&"tag", g.rival.body, "", Vector3(0, 2.45, 0))   # what he is about to do, over his head (E4)
	_tag_body = g.rival.body
	hud.set_plate(&"tag", true)
	controls()
	var c: Dictionary = g.tune["camera"]
	g.ctx.cameras.add_view(&"duel", Vector3(0, 3, 9), Vector3(0, 1, 0), float(c["fov"]))
	g.ctx.cameras.add_view(&"side", Vector3(8, 2, 0), Vector3(0, 1, 0), 50.0)
	g.ctx.cameras.add_view(&"arena", Vector3(0, 15, 15), Vector3(0, 0, 0), 55.0)
	g.ctx.cameras.add_view(&"ko", Vector3(4, 1.2, 0), Vector3(0, 0.7, 0), 44.0)
	g.ctx.cameras.activate(&"duel")


# the move row forward, left, back, right: its cap reads W A S D
const FIGHT_ROWS := [[[&"up", &"left", &"down", &"right"], "move"], [&"light", "light"], [&"heavy", "heavy"],
	[&"block", "block"], [&"roll", "roll"], [&"bash", "bash"], [&"taunt", "taunt"]]


## The keys (kit 1.42): the exe's pause card lists every one; the strip the keys of now: the fighting keys, and at the
## match's end the keys that go on (again; the next rival after a win). Called again when that changes.
func controls() -> void:
	var end: bool = g.phase == "match_end"
	_keys = "end" if end else "fight"
	var all: Array = FIGHT_ROWS.duplicate()
	all.append_array([[&"view", "camera"], [&"restart", "restart"], [&"next", "next rival, after a win"]])
	var now: Array = FIGHT_ROWS
	if end:
		now = [[&"restart", "again"]]
		if g.match_rules != null and g.match_rules.winner == "you" and int(g.rung) < 5:
			now.append([&"next", "next rival"])
	hud.set_controls(all, {"strip": true, "rows_max": 8, "strip_rows": now})


## The bar's two sides; again when the rival changes (the next rival). Names fit the bar's 8 glyphs ("THE " goes).
func _bar_sides() -> void:
	_rival_name = str(g.rival.name)
	hud.score_bar([{"id": "you", "name": "YOU", "color": &"cabin_trim"}, {"id": "rival", "name": _rival_name.trim_prefix("THE "), "color": &"curb_red"}],
		{"clock": &"up"})


## Colours carry the meaning (E3): red is a threat you cannot block, gold a win of timing (a parry), the accent a
## call to act; "" is the theme's paper.
func banner(text: String, frames: int = 50, color: String = "") -> void:
	if text == "":
		hud.clear_banners()
		_last = {}
		return
	var lines: PackedStringArray = text.split("\n", false)
	var title: String = lines[0]
	var opts: Dictionary = {"place": &"lower", "priority": 2, "frames": 0 if frames >= 100000 else frames}
	if title.begins_with("ROUND ") or title.begins_with("TIME") or title.begins_with("K.O.") or title.begins_with("YOU BEAT") or title.ends_with(" WINS"):
		opts["place"] = &"centre"                # play waits: the round's start and its end, the match's end
		opts["priority"] = 4 if lines.size() > 1 or title.contains("ROUND TO") or title.contains("DRAW") else 3
	elif title == "FIGHT!":
		opts["place"] = &"top"
	if lines.size() > 1:
		opts["sub"] = "   ".join(lines.slice(1)).strip_edges()
	if color != "":
		opts["color"] = StringName(color)
	_last = {"title": title, "opts": opts}
	_last_f = int(g.ctx.frame)
	hud.banner(title, opts)
	banner_left = frames


## A cue that teaches: a lower banner, its part before ":" the title and the rest the sub line. Asked in the same frame
## as a centre banner (the round's start: the rival's name and line; its end: why), it becomes that banner's sub line.
func cue(text: String, frames: int = 100, color: String = "") -> void:
	var t: String = say(text)
	if not _last.is_empty() and _last_f == int(g.ctx.frame) and _last["opts"]["place"] == &"centre" and not (_last["opts"] as Dictionary).has("sub"):
		var o: Dictionary = (_last["opts"] as Dictionary).duplicate()
		o["sub"] = "   ".join(t.split("\n", false))
		hud.clear_banners()
		hud.banner(str(_last["title"]), o)
		_last = {"title": _last["title"], "opts": o}
		return
	var lines: PackedStringArray = t.split("\n", false)
	var title: String = lines[0]
	var sub: String = "   ".join(lines.slice(1))
	if sub == "":                              # one sentence: its head is the title ("RED = UNBLOCKABLE: roll, or ...")
		var best: int = -1
		for mark: String in [": ", "! ", ". ", " - "]:
			var at: int = title.find(mark)
			if at > 0 and (best < 0 or at < best):
				best = at
		if best > 0 and best <= TITLE_MAX:
			var keep: int = best + (1 if title[best] == "!" else 0)
			sub = title.substr(best + 2).strip_edges()
			title = title.left(keep)
	if title.length() > TITLE_MAX:             # still long: a plain TIP over the whole line
		sub = (title + "   " + sub).strip_edges()
		title = "TIP"
	if sub.length() > SUB_MAX:                 # the lower banner holds about 80 glyphs: end at the last whole sentence that fits
		var end: int = sub.left(SUB_MAX).rfind(". ")
		sub = sub.left(end + 1) if end > 0 else sub.left(SUB_MAX)
	var opts: Dictionary = {"place": &"lower", "priority": 1, "frames": frames}   # low: the rival's face stays clear (round 9)
	if sub != "":
		opts["sub"] = sub
	if color != "":
		opts["color"] = StringName(color)
	hud.banner(title, opts)
	cue_left = frames


## The rival's pronoun (round 12): cue lines are written for "he"; a rival with "she" in rivals.json reads as she.
func say(text: String) -> String:
	if g.rival == null or not bool(g.rival.cfg.get("she", false)):
		return text
	var t: String = " " + text
	for pair: Array in [[" his ", " her "], [" His ", " Her "], [" him", " her"], [" he ", " she "], [" He ", " She "], ["\nHe ", "\nShe "], ["\nHis ", "\nHer "]]:
		t = t.replace(pair[0], pair[1])
	return t.substr(1)


## A word over the rival's head while he does it (For Honor's indicator sits on the attacker): HEAVY, BASH, the red
## UNBLOCKABLE, OPEN in the Wall's breath. Kept through `st` (his state) or for `frames`.
func tag(text: String, color: String, frames: int, st: String = "") -> void:
	if g.rival == null or g.rival.body == null:
		return
	hud.add_tag(&"tag", g.rival.body, text, Vector3(0, 2.45, 0))
	_tag_body = g.rival.body
	hud.set_color(&"tag", color)
	tag_left = frames
	tag_st = st


func _tag_tick() -> void:
	if tag_left <= 0:
		return
	tag_left -= 1
	if tag_left == 0 or (tag_st != "" and g.rival.st != tag_st and g.rival.st != "ACTIVE"):
		tag_left = 0
		hud.set_text(&"tag", "")


## Every frame (also in a hit-stop): the HUD and the camera.
func tick() -> void:
	var you = g.you
	var rv = g.rival
	if str(rv.name) != _rival_name:
		_bar_sides()
	if _keys != ("end" if g.phase == "match_end" else "fight"):
		controls()
	var w: Dictionary = g.wins
	hud.set_score(&"you", int(w["you"]))
	hud.set_score(&"rival", int(w["rival"]))
	hud.set_clock_text(g.round_rules.clock_text() if g.round_rules != null else "")
	hud.set_period("ROUND %d" % g.round_no)
	if you.stars > 0 or rv.stars > 0:                 # the taunt stars won (Roboto has no star glyph)
		hud.set_level("STARS %d:%d" % [you.stars, rv.stars])
	else:
		hud.set_level("CHAMPION" if g.rung >= 3 else "")
	hud.set_meter(&"you", clampf(you.hp / maxf(you.hp_max, 1.0), 0.0, 1.0))
	hud.set_meter(&"rival", clampf(rv.hp / maxf(rv.hp_max, 1.0), 0.0, 1.0))
	var st_label: String = "TIRED" if you.exhausted else ("RALLY" if you.rally() else "STAMINA")
	var stamina: Dictionary = {"label": st_label, "value": str(int(you.stamina)), "frac": clampf(you.stamina / 100.0, 0.0, 1.0)}
	if you.exhausted or you.rally():
		stamina["color"] = &"hazard_red" if you.exhausted else &"yellow"   # TIRED and RALLY keep their own colour
	else:
		stamina["warn"] = true                  # it runs out: green, yellow under 30 %, red under 10 % (kit 1.42)
	hud.set_status(&"stamina", stamina)
	hud.set_status(&"posture", {"label": "BROKEN" if you.st == "BROKEN" else "POSTURE", "value": str(int(you.posture)),
		"frac": clampf(you.posture / 100.0, 0.0, 1.0), "color": &"hazard_red" if you.st == "BROKEN" else &"yellow"})
	if rv.body != null and rv.body != _tag_body and tag_left <= 0:
		_tag_body = rv.body                     # a new round builds a new body: the tag follows it (the kit reads its transform)
		hud.add_tag(&"tag", rv.body, "", Vector3(0, 2.45, 0))
	if rv.body == null or not rv.body.is_inside_tree() or rv.body != _tag_body:
		hud.set_tag_bars(&"tag", [])
	else:
		hud.set_tag_bars(&"tag", [[clampf(rv.hp / maxf(rv.hp_max, 1.0), 0.0, 1.0), &"curb_red"],
			[clampf(rv.posture / 100.0, 0.0, 1.0), &"hazard_red" if rv.st == "BROKEN" else &"yellow"]])
	if banner_left > 0:
		banner_left -= 1
	if cue_left > 0:
		cue_left -= 1
	_glint(rv)
	_tag_tick()
	if not rally_told and g.phase == "fight" and you.rally():
		rally_told = true                       # the HUD word RALLY, told the first time it is yours
		cue("RALLY: under 35 % health your stamina comes back faster. Press him!", 120, "yellow")
	for i in range(flames.size() - 1, -1, -1):
		flames[i][1] -= 1
		if flames[i][1] <= 0:
			if is_instance_valid(flames[i][0]):
				(flames[i][0] as Node).queue_free()
			flames.remove_at(i)
	_camera()
	_ko_camera()


## The glint (Sekiro's, For Honor's indicator): a flash on the rival's weapon 16 frames before a light or heavy lands,
## the moment a person who reacts to it (about 15 frames) presses block in time to parry. Drawing only.
func _glint(rv) -> void:
	if rv.st != "WINDUP" or not (rv.mv in ["light", "heavy"]) or rv.windup - rv.mf != 16 or rv.tip == null or g.feel.stop_left(rv) > 0:
		return
	var root: Node3D = g.ctx.root
	TLVfx.burst(&"goal_flash", rv.tip.global_position, root, {"scale": 0.35, "color": Color(1.0, 1.0, 0.92)})
	TLVfx.burst(&"sparks", rv.tip.global_position, root, {"scale": 0.6, "color": Color(1.0, 1.0, 0.9)})
	TLAudio.play(&"beep", root.to_global(rv.pos()), -10.0)


func next_view() -> void:
	view_i = (view_i + 1) % views.size()
	g.ctx.cameras.activate(views[view_i])


func _camera() -> void:
	var c: Dictionary = g.tune["camera"]
	var p: Vector3 = g.you.pos()
	var r: Vector3 = g.rival.pos()
	var fwd: Vector3 = Vector3(r.x - p.x, 0.0, r.z - p.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, -1)
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	# a two-shot (round 2 of N2's loop): the camera stands `angle` degrees off the line between the duellists, behind your
	# right shoulder, far enough back that both bodies, the gap between them and his wind-up are always on screen (the
	# old over-the-shoulder view put your head over his weapon in half the frames)
	var gap: float = Vector2(r.x - p.x, r.z - p.z).length()
	var pivot: Vector3 = p.lerp(r, float(c["look_at"]))
	var back: float = float(c["dist"]) + gap * float(c["dist_k"])
	# at the ring wall (round 10): swing round the pair to the shoulder that stays inside the ring, then a lower angle,
	# and only last pull in and look down; the camera never goes over the stands, and it never looks straight down
	var want: Vector3 = Vector3.ZERO
	var picked: bool = false
	for deg: float in [float(c["angle"]) * cam_side, -float(c["angle"]) * cam_side, 20.0 * cam_side, -20.0 * cam_side]:
		var a: float = deg_to_rad(deg)
		var w: Vector3 = pivot + (-fwd * cos(a) + right * sin(a)) * back + Vector3.UP * float(c["up"])
		if Vector2(w.x, w.z).length() <= float(c["max_r"]):
			want = w
			picked = true
			if deg == -float(c["angle"]) * cam_side:
				cam_side = -cam_side                    # stay on the new shoulder until that one meets the wall
			break
	if not picked:
		var a2: float = deg_to_rad(float(c["angle"]) * cam_side)
		want = pivot + (-fwd * cos(a2) + right * sin(a2)) * back + Vector3.UP * float(c["up"])
	var flat: float = Vector2(want.x, want.z).length()
	if flat > float(c["max_r"]):                    # the last resort: pull in, look down a little steeper
		var over: float = flat - float(c["max_r"])
		want = Vector3(want.x * float(c["max_r"]) / flat, want.y + over * float(c["rise_k"]), want.z * float(c["max_r"]) / flat)
	var look: Vector3 = pivot + Vector3.UP * float(c["look_up"])
	var k: float = float(c["follow"])
	if cam_pos == Vector3.ZERO:
		cam_pos = want
		cam_look = look
	cam_pos = cam_pos.lerp(want, k)
	cam_look = cam_look.lerp(look, k)
	var root: Node3D = g.ctx.root
	g.ctx.cameras.add_view(&"duel", root.to_global(cam_pos), root.to_global(cam_look), float(c["fov"]))
	var mid: Vector3 = p.lerp(r, 0.5)
	var off: Vector3 = right * (4.2 + gap * 0.7) * side_sign
	if (mid + off).length() > (mid - off).length() + 2.5:
		side_sign = -side_sign                       # the side that looks out of the ring, so the wall never cuts the view
		off = -off
	var side_pos: Vector3 = mid + off + Vector3.UP * 1.6
	if Vector2(side_pos.x, side_pos.z).length() > 7.6:
		var k2: float = 7.6 / Vector2(side_pos.x, side_pos.z).length()
		side_pos = Vector3(side_pos.x * k2, side_pos.y + 0.8, side_pos.z * k2)
	g.ctx.cameras.add_view(&"side", root.to_global(side_pos), root.to_global(mid + Vector3.UP * 1.05), 48.0)


func snap_camera() -> void:
	cam_pos = Vector3.ZERO
	cam_side = 1.0
	if ko_left > 0 or g.ctx.cameras.active == g.ctx.cameras.view(&"ko"):
		ko_left = 0
		g.ctx.cameras.activate(ko_prev)


## The blow that ends a round lands like one (plays-twice items 19 and 28): the longest hit-stop, then a low camera cut
## beside the fallen fighter, the winner over him, dust where he hits the sand, the crowd's roar; back to the play view
## when the next round starts.
func ko_moment(loser) -> void:
	var c: Dictionary = g.tune["ko"]
	if int(c["frames"]) <= 0:
		return                                        # (tuning: the KO moment off, as before round 5)
	ko_body = loser
	ko_left = int(c["frames"])
	ko_prev = views[view_i]
	g.ctx.cameras.activate(&"ko")
	TLAudio.play(&"cheer")
	TLAudio.play(&"horn", g.ctx.root.to_global(loser.pos()), 2.0)


func _ko_camera() -> void:
	if ko_left <= 0 or ko_body == null:
		return
	ko_left -= 1
	var c: Dictionary = g.tune["ko"]
	var l: Vector3 = ko_body.pos()
	var w: Vector3 = ko_body.foe.pos()
	var line: Vector3 = Vector3(w.x - l.x, 0.0, w.z - l.z)
	line = line.normalized() if line.length() > 0.01 else Vector3(0, 0, -1)
	var side := Vector3(-line.z, 0.0, line.x)
	if (l + side * 3.0).length() > (l - side * 3.0).length():
		side = -side                                  # look out of the ring, never into the wall
	var at: Vector3 = l - line * 0.6 + side * float(c["dist"]) + Vector3.UP * float(c["up"])
	var look: Vector3 = l.lerp(w, 0.45) + Vector3.UP * float(c["look_up"])
	var root: Node3D = g.ctx.root
	g.ctx.cameras.add_view(&"ko", root.to_global(at), root.to_global(look), 44.0)
	if ko_left == int(c["frames"]) - 24:              # he meets the sand
		TLVfx.burst(&"dust", root.to_global(l), root, {"scale": 2.2})
		g.ctx.cameras.shake(0.12, 12)


## The tick's events from both fighters: juice and cues.
func on_event(f, e: Array) -> void:
	var name: String = str(e[0])
	var data = e[1]
	var root: Node3D = g.ctx.root
	var mid: Vector3 = f.pos().lerp(f.foe.pos(), 0.5) + Vector3.UP * 1.3
	var is_you: bool = f.id == "you"
	match name:
		"hit":
			var big: bool = str(data["mv"]) != "light"
			TLVfx.burst(&"sparks", root.to_global(f.foe.pos() + Vector3.UP * 1.3), root, {"scale": 1.4 if big else 0.9})
			TLAudio.play(&"hit_metal", root.to_global(mid), 2.0 if big else -2.0)
			g.ctx.cameras.shake(0.14 if big else 0.06, 12 if big else 8)
			var kind: String = str(data["kind"])
			if kind.begins_with("finisher"):
				banner("FINISHER!", 60)
			elif kind.begins_with("knockdown"):
				banner("KNOCKDOWN", 50)
			elif bool(data["counter"]) and is_you:
				banner("COUNTER!", 40)
			if kind == "ko":
				banner("K.O.", 120)
				TLAudio.play(&"cheer")
		"blocked":
			TLVfx.burst(&"sparks", root.to_global(f.pos() + f.forward() * 0.4 + Vector3.UP * 1.3), root, {"scale": 0.6, "color": Color(1, 1, 0.85)})
			TLAudio.play(&"hit_metal", root.to_global(mid), -6.0)
			if is_you and bool(data["heavy"]) == false:
				pass
			if not is_you and bool(data["heavy"]) and g.round_no == 1:
				cue("You hit his guard with a heavy: he bounces off - get out or block.")
			if is_you and bool(data["heavy"]) and g.round_no <= 2:
				cue("You blocked his HEAVY: he is open - LIGHT now!")
		"parry":
			TLVfx.burst(&"goal_flash", root.to_global(mid), root, {"color": Color(1.0, 0.85, 0.3), "scale": 0.8})
			TLAudio.play(&"hit_metal", root.to_global(mid), 4.0)
			g.ctx.cameras.shake(0.1, 10)
			banner("PARRY!" if is_you else "PARRIED", 45, "yellow" if is_you else "hazard_red")
			if is_you:
				cue("Parried his light: a HEAVY is guaranteed." if str(data["mv"]) == "light_parried" else "Parried his heavy: a LIGHT is guaranteed.", 90)
		"clash":
			TLVfx.burst(&"sparks", root.to_global(mid), root, {"scale": 2.0, "color": Color(1.0, 0.95, 0.7)})
			TLAudio.play(&"hit_metal", root.to_global(mid), 6.0)
			g.ctx.cameras.shake(0.12, 12)
			banner("CLASH!", 40)
		"guardbreak":
			TLVfx.burst(&"dust", root.to_global(f.foe.pos() + Vector3.UP * 0.2), root, {"scale": 1.0})
			TLAudio.play(&"hit_wood", root.to_global(mid), 2.0)
			g.ctx.cameras.shake(0.1, 10)
			if is_you:
				banner("GUARD BREAK!", 40)
		"splat":
			var at: Vector3 = f.foe.pos() + (f.foe.pos() - f.pos()).normalized() * 0.4 + Vector3.UP * 1.0
			TLVfx.burst(&"debris", root.to_global(at), root, {"scale": 1.2})
			TLVfx.burst(&"dust", root.to_global(at), root, {"scale": 1.6})
			TLAudio.play(&"hit_stone", root.to_global(at), 6.0)
			g.ctx.cameras.shake(0.26, 18)
			banner("WALL SPLAT!", 55)
			TLAudio.play(&"cheer")
		"charged_flash":
			var hand = f.rig.socket(&"hand_r") if f.rig != null else null
			if hand != null:
				TLVfx.burst(&"goal_flash", hand.global_position, root, {"scale": 0.7, "color": Color(1.0, 0.12, 0.08)})
				TLVfx.burst(&"sparks", hand.global_position, root, {"scale": 2.2, "color": Color(1.0, 0.15, 0.1)})
				g.feel.trail(f, 1.0, f.windup - f.mf + f.active + 10, "hazard_red", 0.42)   # the unblockable's arc is drawn red
				var fl: Node3D = TLVfx.attach(&"nitro_flame", hand, {"color": Color(1.0, 0.2, 0.1), "scale": 0.6})
				if fl != null:
					flames.append([fl, f.windup - f.mf + 6])
			TLAudio.play(&"horn", root.to_global(f.pos()), -4.0)
			if not is_you:
				cue("RED = UNBLOCKABLE: roll, or hit him first.", 80, "hazard_red")
				tag("UNBLOCKABLE", "hazard_red", f.windup - f.mf + 4, "WINDUP")
		"phase2":
			banner("%s ROARS" % f.name, 70, "hazard_red")
			TLAudio.play(&"horn", root.to_global(f.pos()), 4.0)
			TLVfx.burst(&"dust", root.to_global(f.pos()), root, {"scale": 2.0})
			g.ctx.cameras.shake(0.18, 20)
			if str(data) != "":
				cue(str(data), 150)
		"breathe":
			if not is_you and not bool(f.cfg["rhythm"].get("breath_counters", false)):
				tag("OPEN", "flag_b", 90)               # the Wall's breath: he only weathers it (rivals.json rhythm)
		"tell":
			TLVfx.burst(&"sparks", root.to_global(f.pos() + Vector3.UP * 1.9), root, {"scale": 0.7, "color": Color(0.6, 0.9, 1.0)})
			TLAudio.play(&"beep", root.to_global(f.pos()), -6.0)
		"star":
			banner("STAR!", 40)                     # the kit's Roboto has no star glyph
			TLAudio.play(&"cheer")
		"broken":
			banner("POSTURE BROKEN" if f.id != "you" else "YOUR GUARD IS BROKEN", 50, "yellow" if f.id != "you" else "hazard_red")
			if f.id != "you":
				cue("He is BROKEN: a HEAVY now is a finisher.", 90)
		"exhausted":
			if is_you:
				cue("Out of stamina: you are slow, a bash floors you. Back off.", 90)
		"evade":
			TLVfx.burst(&"dust", root.to_global(f.pos()), root, {"scale": 0.7})
		"whiff":
			if not is_you and g.round_no == 1 and g.rung <= 0:
				cue("He missed: hit him while he recovers.", 70)
		"windup":
			if str(data) != "bash":                       # the blade's arc by weight: a light is a thin quick flick, a heavy a broad slow sweep
				g.feel.trail(f, 0.0 if str(data) == "light" else 1.0, f.windup + f.active + 10)
			if not is_you and str(data) == "heavy":
				tag("HEAVY", "yellow", f.windup + 4, "WINDUP")
			elif not is_you and str(data) == "bash":
				tag("BASH", "orange", f.windup + 4, "WINDUP")
			if not is_you and str(data) == "bash" and g.round_no == 1:
				cue("Shoulder dip = BASH coming: roll or hit him first.", 60)
