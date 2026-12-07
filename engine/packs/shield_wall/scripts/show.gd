extends RefCounted
## What the player sees and hears: the house broadcast HUD (kernel 1.41: the score bar with rounds won, the round clock,
## the level and each side's health share; your health and stamina as status rows; the keys as a strip; your lock's
## health and posture bars and the tell tag over him), banners for the big moments (PARRY, GUARD BREAK, WALL SPLAT,
## CLASH, COUNTER, K.O.) with the teaching cue as their sub line, the charged heavy's red flash, effects, sounds and
## shake, and the cameras. Drawing only: nothing here is read
## by the rules or the state hash.

var g
var hud: TLHud
var banner_left: int = 0
var cue_left: int = 0
var hint_left: int = 0
var shown: Dictionary = {"banner": "", "cue": "", "banners": 0, "cues": 0}   ## what the screen says now (the playtester reads it)
var rally_told: bool = false             ## RALLY explained once a match (round 8)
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
var tag_who = null                      ## the fighter the tag rides on (the one about to strike)
var flank_told: int = 0                 ## frames until the BEHIND YOU cue may show again
var sound                               ## scripts/sound.gd: what the fight sounds like (data/feel.json, WP-04-05)
var ticks: int = 0                      ## HUD ticks (a cue in the same tick as a word joins it)
var last_word: Dictionary = {}          ## the last lower banner this HUD asked for: {text, opts, tick, prio}
var lock_on = null                      ## the fighter the lock's bars ride on
var you_down_said: bool = false          ## the YOU ARE DOWN banner was asked for since you fell


func setup(main) -> void:
	g = main
	sound = g.ctx.load_script("scripts/sound.gd").new()
	sound.setup(g)
	hud = TLHud.create()
	g.ctx.root.add_child(hud)
	# the house broadcast HUD (kernel 1.41, lane huda 7 Dec): one score bar at the top centre (rounds won, the round's
	# clock, the round and the level, each side's health share as its meter), the keys in a strip, the big moments as
	# banners (one at a time), your health and stamina in the status rows; over the fighters only your lock's bars and the
	# tell tag. The old labels (the two side panels, the round line, the key line, every name over a head) are gone.
	hud.score_bar([{"id": "crew", "name": "CREW", "color": "pine"}, {"id": "raiders", "name": "RAIDERS", "color": "hazard_red"}],
		{"clock": &"up"})                         # scores pushed from main's wins (a restart makes a new match TLRules)
	hud.font_size = 26
	hud.add_tag(&"tag", g.rival.body, "", Vector3(0, 2.45, 0))   # what he is about to do, over his head (E4)
	hud.set_plate(&"tag", true)
	var c: Dictionary = g.tune["camera"]
	g.ctx.cameras.add_view(&"duel", Vector3(0, 3, 9), Vector3(0, 1, 0), float(c["fov"]))
	g.ctx.cameras.add_view(&"side", Vector3(8, 2, 0), Vector3(0, 1, 0), 50.0)
	g.ctx.cameras.add_view(&"arena", Vector3(0, 15, 15), Vector3(0, 0, 0), 55.0)
	g.ctx.cameras.add_view(&"ko", Vector3(4, 1.2, 0), Vector3(0, 0.7, 0), 44.0)
	g.ctx.cameras.activate(&"duel")
	hint_left = int(g.tune["hand_hint"]) if g.tune.has("hand_hint") else 1500


## A banner (E3: red is a threat you cannot block, gold a win of timing, the accent a call to act). The first line is the
## kit banner's title, the rest its sub line. `place`: lower (a moment in the fight), top (FIGHT, a fighter down),
## centre (the round's start and end: play is stopped). A newer word in the fight replaces the shown one at once, as
## the old single label did. `shown` keeps the old text and counts (the playtester and the state read them).
func banner(text: String, frames: int = 50, color: String = "", place: StringName = &"lower", priority: int = 2, sub: String = "", title: String = "") -> void:
	shown["banner"] = text
	banner_left = frames
	if text == "":
		hud.clear_banners()
		last_word = {}
		return
	shown["banners"] = int(shown["banners"]) + 1
	TLFeel.note(&"word", text)
	var lines: PackedStringArray = (title if title != "" else text).split("
")
	var opts: Dictionary = {"place": place, "priority": priority, "frames": frames}
	var s: String = sub if sub != "" else "  ·  ".join(lines.slice(1))
	if s != "":
		opts["sub"] = s
	if color != "":
		opts["color"] = color
	if not last_word.is_empty() and int(last_word["prio"]) <= priority and place == &"lower" and _word_up():
		hud.clear_banner()                          # one word at a time, the newest wins (the old label's way)
	hud.banner(lines[0], opts)
	last_word = {"text": lines[0], "opts": opts, "tick": ticks, "prio": priority} if place == &"lower" else {}


func _word_up() -> bool:
	return String(hud.broadcast_state().get("banner", "")) == String(last_word.get("text", "")).to_upper() or String(hud.broadcast_state().get("banner", "")) == String(last_word.get("text", ""))


## A teaching line: a lower banner, its short head as the title and the sentence as the sub. A cue in the same tick as a
## word of the fight becomes that word's sub line. `draw` false: kept in `shown` only (the round's end card says it).
func cue(text: String, frames: int = 100, color: String = "", head: String = "TIP", draw: bool = true) -> void:
	shown["cue"] = text
	if text != "":
		shown["cues"] = int(shown["cues"]) + 1
	cue_left = frames
	if text == "" or not draw:
		return
	if not last_word.is_empty() and int(last_word["tick"]) == ticks and _word_up():
		var o: Dictionary = (last_word["opts"] as Dictionary).duplicate()
		o["sub"] = say(text)
		o["frames"] = maxi(int(o["frames"]), frames)
		hud.clear_banner()
		hud.banner(String(last_word["text"]), o)
		return
	var opts: Dictionary = {"sub": say(text), "priority": 1, "frames": frames}
	if color != "":
		opts["color"] = color
	hud.banner(head, opts)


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
func tag(text: String, color: String, frames: int, st: String = "", who = null) -> void:
	if who == null:
		who = g.rival
	if who == null or who.body == null:
		return
	tag_who = who
	hud.add_tag(&"tag", who.body, text, Vector3(0, 2.65, 0))
	hud.set_color(&"tag", color)
	tag_left = frames
	tag_st = st


func _tag_tick() -> void:
	if tag_left <= 0:
		return
	tag_left -= 1
	if tag_left == 0 or tag_who == null or (tag_st != "" and tag_who.st != tag_st and tag_who.st != "ACTIVE"):
		tag_left = 0
		hud.set_text(&"tag", "")


## Every frame (also in a hit-stop): the HUD and the camera.
func tick() -> void:
	ticks += 1
	sound.tick()
	var you = g.you
	_bar()
	_lock_bars()
	if banner_left > 0:
		banner_left -= 1
		if banner_left == 0:
			shown["banner"] = ""
	if cue_left > 0:
		cue_left -= 1
		if cue_left == 0:
			shown["cue"] = ""
	_you_down()
	if hint_left > 0:
		hint_left -= 1                          # the strip shows the keys (it fades by itself); this keeps the screen's "keys" read
	for f in g.fighters:
		if f.side != "crew" and f.in_play and f.foe == you:
			_glint(f)
	_flank()
	_tag_tick()
	if not rally_told and g.phase == "fight" and you.rally():
		rally_told = true                       # the HUD word RALLY, told the first time it is yours
		cue("RALLY: under 35 % health your stamina comes back faster. Press him!", 120, "yellow", "RALLY")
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


## QA S3 (7 Dec): while you lie at 0 health in the fight, a lower banner says so and what happens next, however the
## fall came; it holds until you are up or a bigger banner (the round's end) takes the screen. The kit's banner only:
## `shown` and the state hash keep what the KO event wrote.
func _you_down() -> void:
	var up: bool = String(hud.broadcast_state().get("banner", "")) == "YOU ARE DOWN"
	if g.you.st != "KO" or g.phase != "fight":
		if up and g.you.st != "KO":
			hud.clear_banner()
		you_down_said = false
		return
	you_down_said = true
	if up or int(hud.broadcast_state().get("queued", 0)) > 3:
		return
	hud.banner("YOU ARE DOWN", {"sub": _down_next(), "place": &"lower", "priority": 3, "frames": 0, "color": "hazard_red"})


func _down_next() -> String:
	var m = g.mate
	if m != null and m.in_play and m.st != "KO":
		return "%s FIGHTS ON  ·  YOU ARE BACK NEXT ROUND" % String(m.name).to_upper()
	return "THE ROUND GOES TO THE RAIDERS"


## The score bar's live parts: the round's clock, the round, the level, each side's health share; the status rows: your
## health (yellow under RALLY) and stamina (red when exhausted, BROKEN when your guard is).
func _bar() -> void:
	hud.set_score(&"crew", int(g.wins["crew"]))
	hud.set_score(&"raiders", int(g.wins["raiders"]))
	var rr = g.round_rules                     # QA S1: M:SS like every other game (left on a timed round, else played)
	if rr == null:
		hud.set_clock_frames(0, &"up")
	elif int(rr.period_frames) > 0:
		hud.set_clock_frames(maxi(0, int(rr.period_frames) - int(rr.clock_frames)), &"down")
	else:
		hud.set_clock_frames(int(rr.total_frames), &"up")
	hud.set_period("GYM" if g.gym else "ROUND %d" % g.round_no)
	hud.set_level("LEVEL %d" % (g.level + 1))   # QA S2: one number for the level: LEVEL n here, "n · <name>" on the card, "LEVEL n · <name>" on the ROUND banner
	hud.set_meter(&"crew", g._side_share("crew"))
	hud.set_meter(&"raiders", g._side_share("raiders"))
	var you = g.you
	hud.set_status(&"hp", {"label": "HEALTH", "value": str(ceili(you.hp)), "frac": you.hp / maxf(you.hp_max, 1.0),
		"color": "yellow" if you.rally() else "line_white"})
	hud.set_status(&"stamina", {"label": "BROKEN" if you.st == "BROKEN" else ("EXHAUST" if you.exhausted else "STAMINA"),
		"value": str(ceili(you.stamina)), "frac": you.stamina / 100.0, "color": "hazard_red" if you.exhausted or you.st == "BROKEN" else "line_white"})


## Over your lock (For Honor's target bar): his health and his posture (full = broken), no text; over nobody else.
func _lock_bars() -> void:
	var f = g.you.foe
	if f == null or not f.in_play or f.body == null:
		if lock_on != null:
			hud.set_tag_bars(&"lock", [])
			lock_on = null
		return
	if f != lock_on:
		hud.add_tag(&"lock", f.body, "", Vector3(0, 2.15, 0))
		lock_on = f
	var pmax: float = maxf(1.0, float(f.tune["posture"]["max"]))
	hud.set_tag_bars(&"lock", [[clampf(f.hp / maxf(f.hp_max, 1.0), 0.0, 1.0), "line_white"], [clampf(f.posture / pmax, 0.0, 1.0), "yellow"]])


## A raider winding up a blow at you that is not your lock: For Honor's off-screen indicator, as a cue.
func _flank() -> void:
	if flank_told > 0:
		flank_told -= 1
		return
	for f in g.fighters:
		if f.side != "crew" and f.in_play and f.foe == g.you and f != g.you.foe and f.st == "WINDUP" and f.mf == 1:
			var behind: bool = g.you.forward().dot(g.you.dir_to(f)) < 0.2
			cue(("BEHIND YOU: %s" if behind else "%s swings at you") % f.name + "  (TAB to face him, or step away)", 70, "hazard_red", "BEHIND YOU" if behind else "FLANKED")
			flank_told = 120
			return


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


func _ko_camera() -> void:
	if ko_left <= 0 or ko_body == null:
		return
	ko_left -= 1
	var c: Dictionary = g.tune["ko"]
	var l: Vector3 = ko_body.pos()
	var w: Vector3 = ko_body.last_by.pos() if ko_body.last_by != null else ko_body.pos() + Vector3(0, 0, -1)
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
		sound.shake("ko_fall", root.to_global(l), 1.0, 12)


## The tick's events from both fighters: juice and cues.
func on_event(f, e: Array) -> void:
	var name: String = str(e[0])
	var data = e[1]
	var root: Node3D = g.ctx.root
	var other = f.foe if f.foe != null else f
	var mid: Vector3 = f.pos().lerp(other.pos(), 0.5) + Vector3.UP * 1.3
	var is_you: bool = f.id == "you"
	var enemy: bool = f.side != "crew"
	var on_you: bool = enemy and f.foe == g.you
	var mine: bool = is_you or on_you                  # the big words are for your own fight; the mate's is heard, not shouted
	var shake_k: float = 1.0 if mine else 0.35
	sound.on_event(f, e)                           # every sound of an event is the feel sheet's (data/feel.json)
	match name:
		"hit":
			var big: bool = str(data["mv"]) != "light"
			TLVfx.burst(&"sparks", root.to_global(other.pos() + Vector3.UP * 1.3), root, {"scale": 1.4 if big else 0.9})
			if big:                                    # a light hit does not shake (GAME-QUALITY 2: juice on everything)
				sound.shake("hit_big", root.to_global(mid), shake_k, 12)
			var kind: String = str(data["kind"])
			if not mine and kind != "ko":
				pass
			elif kind.begins_with("finisher"):
				banner("FINISHER!", 60)
			elif kind.begins_with("knockdown"):
				banner("KNOCKDOWN", 50)
			elif bool(data["counter"]) and is_you:
				banner("COUNTER!", 40)
			if kind == "ko":
				if other == g.you:                     # QA S3: say what happens next
					banner("YOU ARE DOWN", 120, "hazard_red", &"lower", 3, _down_next())   # what `shown` says (120 frames)
					if String(hud.broadcast_state().get("banner", "")) == "YOU ARE DOWN":
						hud.clear_banner()             # the kit holds its own copy while you lie there (_you_down)
					_you_down()
				else:
					banner("%s IS DOWN" % other.name, 120, "yellow" if enemy == false else "hazard_red", &"top", 3)
		"blocked":
			TLVfx.burst(&"sparks", root.to_global(f.pos() + f.forward() * 0.4 + Vector3.UP * 1.3), root, {"scale": 0.6, "color": Color(1, 1, 0.85)})
			if is_you and bool(data["heavy"]) == false:
				pass
			if enemy and f.foe == g.you and bool(data["heavy"]) and g.round_no == 1:
				cue("You hit his guard with a heavy: he bounces off - get out or block.", 100, "", "BLOCKED")
			if is_you and bool(data["heavy"]) and g.round_no <= 2:
				cue("You blocked his HEAVY: he is open - LIGHT now!", 100, "", "PUNISH")
		"parry":
			TLVfx.burst(&"goal_flash", root.to_global(mid), root, {"color": Color(1.0, 0.85, 0.3), "scale": 0.8})
			sound.shake("parry", root.to_global(mid), 1.0, 10)
			if is_you or f.foe == g.you:
				banner("PARRY!" if is_you else "PARRIED", 45, "yellow" if is_you else "hazard_red")
			if is_you:
				cue("Parried his light: a HEAVY is guaranteed." if str(data["mv"]) == "light_parried" else "Parried his heavy: a LIGHT is guaranteed.", 90)
		"clash":
			TLVfx.burst(&"sparks", root.to_global(mid), root, {"scale": 2.0, "color": Color(1.0, 0.95, 0.7)})
			sound.shake("clash", root.to_global(mid), shake_k, 12)
			if mine:
				banner("CLASH!", 40)
		"guardbreak":
			TLVfx.burst(&"dust", root.to_global(other.pos() + Vector3.UP * 0.2), root, {"scale": 1.0})
			sound.shake("guardbreak", root.to_global(mid), 1.0, 10)
			if is_you:
				banner("GUARD BREAK!", 40)
		"splat":
			var at: Vector3 = other.pos() + (other.pos() - f.pos()).normalized() * 0.4 + Vector3.UP * 1.0
			TLVfx.burst(&"debris", root.to_global(at), root, {"scale": 1.2})
			TLVfx.burst(&"dust", root.to_global(at), root, {"scale": 1.6})
			sound.shake("splat", root.to_global(at), shake_k, 18)
			if mine:
				banner("WALL SPLAT!", 55)
		"charged_flash":
			var hand = f.rig.socket(&"hand_r") if f.rig != null else null
			if hand != null:
				TLVfx.burst(&"goal_flash", hand.global_position, root, {"scale": 0.7, "color": Color(1.0, 0.12, 0.08)})
				TLVfx.burst(&"sparks", hand.global_position, root, {"scale": 2.2, "color": Color(1.0, 0.15, 0.1)})
				g.feel.trail(f, 1.0, f.windup - f.mf + f.active + 10, "hazard_red", 0.42)   # the unblockable's arc is drawn red
				var fl: Node3D = TLVfx.attach(&"nitro_flame", hand, {"color": Color(1.0, 0.2, 0.1), "scale": 0.6})
				if fl != null:
					flames.append([fl, f.windup - f.mf + 6])
			if on_you:
				cue("RED = UNBLOCKABLE: roll, or hit him first.", 80, "hazard_red", "UNBLOCKABLE")
				tag("UNBLOCKABLE", "hazard_red", f.windup - f.mf + 4, "WINDUP", f)
		"phase2":
			banner("%s ROARS" % f.name, 70, "hazard_red", &"top", 3)
			TLVfx.burst(&"dust", root.to_global(f.pos()), root, {"scale": 2.0})
			sound.shake("phase2", root.to_global(f.pos()), 1.0, 20)
			if str(data) != "":
				cue(str(data), 150, "hazard_red", "PHASE TWO")
		"breathe":
			if enemy and f.cfg.has("rhythm") and not bool(f.cfg["rhythm"].get("breath_counters", false)):
				tag("OPEN", "flag_b", 90, "", f)               # the Wall's breath: he only weathers it (rivals.json rhythm)
		"tell":
			TLVfx.burst(&"sparks", root.to_global(f.pos() + Vector3.UP * 1.9), root, {"scale": 0.7, "color": Color(0.6, 0.9, 1.0)})
		"star":
			if is_you:
				banner("★ STAR!", 40)
		"broken":
			if f == g.you or f == g.you.foe:
				banner("POSTURE BROKEN" if f.id != "you" else "YOUR GUARD IS BROKEN", 50, "yellow" if f.id != "you" else "hazard_red")
			if f == g.you.foe:
				cue("He is BROKEN: a HEAVY now is a finisher.", 90, "", "FINISH HIM")
		"exhausted":
			if is_you:
				cue("Out of stamina: you are slow, a bash floors you. Back off.", 90, "hazard_red", "EXHAUSTED")
		"evade":
			TLVfx.burst(&"dust", root.to_global(f.pos()), root, {"scale": 0.7})
		"whiff":
			if on_you and g.round_no == 1 and g.level <= 0:
				cue("He missed: hit him while he recovers.", 70, "", "PUNISH")
		"windup":
			if str(data) != "bash":                       # the blade's arc by weight: a light is a thin quick flick, a heavy a broad slow sweep
				g.feel.trail(f, 0.0 if str(data) == "light" else 1.0, f.windup + f.active + 10)
			if on_you and str(data) == "heavy":
				tag("HEAVY", "yellow", f.windup + 4, "WINDUP", f)
			elif on_you and str(data) == "bash":
				tag("BASH", "orange", f.windup + 4, "WINDUP", f)
			if on_you and str(data) == "bash" and g.round_no == 1:
				cue("Shoulder dip = BASH coming: roll or hit him first.", 60, "orange", "BASH")
