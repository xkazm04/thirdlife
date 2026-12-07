extends Node
## Hokej: thirdjam's whole match in our engine (K3 shell, round 3; docs/design/DIRECTIONS.md). [base README: scripts/main.gd §1]

const Cam := preload("cam.gd")
const Human := preload("human_input.gd")
const View := preload("match_view.gd")
const Screen := preload("hud/screen.gd")   # lane K5: thirdjam's HUD (scripts/hud/)
const Toys := preload("rink_toys.gd")      # lane E1b: the cartridge's zones, obstacles and pickups drawn (scripts/rink_toys.gd)
const RobotView := preload("robot_view.gd")   # robot soccer (lane G-robot): robots on wheels and a ball (data/view.json robots)

var ctx
var cart: Dictionary
var gym: Dictionary
var match_cfg: Dictionary
var cart_file: String = "hockey.regular.cartridge.json"
var view_cfg: Dictionary
var replay_base: Dictionary = {}   # the replay mode's skater: a real snapshot entry, its place and motion set from the log
var rink                 # thirdjam's core (RinkCore): set_raw_input / step / snapshot / state_hash
var mode: String = "match"
var cam                  # thirdjam's follow camera (scripts/cam.gd)
var view                 # the figures: thirdjam's pawn and K2's figure a skater, or the stand-ins (scripts/match_view.gd)
var rink_c: Dictionary   # FJamCameraRink {L, W, R}
var follow: Camera3D
var snap: Dictionary = {}
var last_raw: Dictionary = {}
var last_in: Dictionary = {}
var over: bool = false
var replay: Array = []
var replay_i: int = -1
var sound                # thirdjam's sound, the core's own part (ctx.cores.part; lane K6)
var arena                # thirdjam's hall, the core's own part (ctx.cores.part; lane K6)
var react                # the hall answering the game: lamps, net, caps, crowd (arena.reactions; lane K6 round 3)
var pitch_gen            # WP-02-07: gen/pitch.gd (robot soccer): the pitch, its stadium and the crowd's cheer
var pitch_node: Node3D
var screen               # lane K5: the HUD (scripts/hud/screen.gd)
var toys                 # lane E1b: what the cartridge puts on the ice (scripts/rink_toys.gd)
var refused: String = "" # D27 item 8: why the core did not open (a cartridge or rules file it refused); "" = it opened


# D27 item 8 (S4: main's exe refused data/harbour.rules.json, "unknown rule bot_ability_share", then the base went on with a
# null core and the exe crashed): the core did not open. The game says so in plain words in the middle of the screen,
# with the files it read, and stops; the core's own reason is the error line ctx.cores.open printed just before.
func _refuse() -> void:
	var side: String = cart_file.trim_suffix(".cartridge.json") + ".rules.json"
	refused = "The rink core refused this game's rules (data/%s, or its rules file data/%s), so the game cannot start. The reason is the error line just before this one in the log." % [cart_file, side]
	push_error("rink_game: %s" % refused)
	ctx.cameras.add_view(&"refused", Vector3(0, 6, 12), Vector3.ZERO, 60.0)   # a view of its own, so the screen (and its HUD) is up
	ctx.cameras.activate(&"refused")
	var hud := TLHud.create()
	ctx.root.add_child(hud)
	hud.add_label(&"refused", "THIS GAME CANNOT START\n" + refused.replace(", so the game cannot start. ", ".\n"), "center")
	hud.set_align(&"refused", "center")
	hud.set_plate(&"refused", true)


func _pack_setup(c) -> void:
	ctx = c
	match_cfg = ctx.read_json("match.json")
	cart_file = String(match_cfg.get("cartridge", "hockey.regular.cartridge.json"))   # the cut (data/match.json; a rules sidecar opens the variant core)
	cart = ctx.read_json(cart_file)
	gym = ctx.read_json("gym.json")
	view_cfg = ctx.read_json("view.json")
	var kh: Variant = ctx.read_json("kick_hint.json")   # WP-01-04: the kick hint's numbers (house estimates)
	kick_hint_cfg = kh if kh is Dictionary else {}
	var g: Dictionary = cart["game"]
	var rk: Dictionary = g["rink"]
	var rink_gen = ctx.load_script("gen/tj_rink.gd")
	var robots: bool = bool(view_cfg.get("robots", false))
	arena = null if robots else ctx.cores.part("rink", "arena")   # robot soccer plays outdoors: no hockey hall
	var marks: Dictionary = _arena_marks()
	# E5 (25 Nov): the hall's own goals stand where a 90 x 45 rink has its goal lines. [base README: scripts/main.gd §2]
	var hall_goals: bool = not marks.is_empty() and absf(float(rk["length_m"]) - 90.0) < 0.01 and absf(float(rk["width_m"]) - 45.0) < 0.01
	if hall_goals:
		marks["arena_goals"] = true                # lane K6 round 3: thirdjam's own goals and nets from the hall (the net shakes on a goal)
	if robots:
		pitch_gen = ctx.load_script("gen/pitch.gd")
		pitch_node = pitch_gen.build(ctx.root, rk)   # robot soccer: the walled football pitch in its stadium (WP-02-07)
	else:
		rink_gen.build(ctx.root, rk, {} if arena != null else gym.get("hall", {}), marks)   # no dark box inside thirdjam's hall
	if arena != null:
		arena.build(ctx.root, {"rink": rk, "goals": hall_goals})
		react = arena.reactions(ctx.root, rk)      # lane K6 round 3
	toys = Toys.new(ctx.root, cart)                # lane E1b: game.rink.zones / obstacles and game.pickups, from the cartridge and the bus
	rink_c = {"L": float(rk["length_m"]), "W": float(rk["width_m"]), "R": maxf(0.0, float(rk["corner_radius_m"]))}   # FJamCameraRink::FromFrame cpp:127-134
	rink = ctx.cores.open("rink", cart_file)
	if rink == null:
		_refuse()                                  # D27 item 8: a refused cartridge or rules file is said, not crashed on
		return
	rink.set_difficulty(String(match_cfg["difficulty"]))
	rink.set_human_mode("raw")                     # the person's devices; thirdjam's game-mode rules in the core's glue (GAMEMODE.md)
	rink.reset(ctx.seed)
	snap = rink.snapshot()
	var sound_part = ctx.cores.part("rink", "audio")
	if sound_part != null:
		sound = sound_part.new()
		sound.begin(cart, {"skate": bool(view_cfg.get("skate_sound", true))})   # WP-04-08: a skin whose players do not skate
	view = (RobotView if robots else View).new(ctx.root, ctx.load_script("gen/robot_build.gd") if robots else rink_gen, snap, float(g["puck"]["radius_m"]), cart, ctx.cores.view_script("rink", "skater_pawn"), ctx.cores.view_script("rink", "skater_show"), ctx.cores.view_script("rink", "hit_read"), ctx.cores.view_script("rink", "boost_look"), bool(view_cfg.get("figures", true)))
	# JamControls::ButtonContext's numbers (InputMapping.cpp:474-486): UJamSim::CarrierReachM = ... [base README: scripts/main.gd §3]
	Human.declare(ctx.input)
	ctx.input.declare_aim(&"aim", 0.0, 200.0)      # the cursor on the ice z = 0 (CursorAimRink, HokejGameMode.cpp:741-754)
	ctx.input.declare(&"gym", [])                  # proof only, no key
	ctx.input.declare(&"contact", [])              # proof only, no key (robot soccer's contact gym)
	ctx.input.declare(&"replay", [])               # proof only, no key
	cam = Cam.new(Cam.settings(g["camera"]))
	_camera_step()                                 # PossessHuman -> PushPresentation: the camera's first frame (cpp:1003-1009)
	follow = ctx.cameras.add_view(&"follow", Vector3.ZERO, Vector3(1, 0, 0), float(cam.C["FovDeg"]))
	follow.keep_aspect = Camera3D.KEEP_WIDTH       # FieldOfView is horizontal in Unreal (h:36-38)
	_draw()
	view.reset_interpolation()                     # the first frame is drawn where it is, not slid into from the origin
	follow.reset_physics_interpolation()
	ctx.cameras.screen_fade(1.0)                   # the match opens black (thirdjam's light hold, below)
	_top_camera(float(rk["length_m"]), float(rk["width_m"]))
	ctx.cameras.activate(&"follow")
	ctx.cameras.set_subject(&"follow", view.bodies[int(snap["HumanIndex"])])


## WP-01-04, R1 (robot soccer, night of 2 Dec): a carried ball stops on the goal line (the rules sidecar's net_carry_wall), so
## the screen teaches the kick once. While the human carries the ball within near_m of the rivals' goal line between the posts
## for `frames` frames, the hint line reads `text` until he kicks, or until he leaves once it has shown hold_frames (a robot is
## stripped at the line within about 10 frames: two whole rookie matches by the newcomer hand without the kick showed it for 9 to 12 frames, too short to read);
## at most max_a_match times a match (data/kick_hint.json;
## house estimates, to tune by hand). Team 0 attacks +x (AttackGoalX, JamSim.cpp:907-910); the goal line is L/2 - 4 m
## (JamCartridge.h:43). The count is in the meta "kick_hints" for the pack's tests. A restart (R) starts the count again.
var kick_hint_cfg: Dictionary = {}
var kick_near: int = 0
var kick_shown: bool = false
var kick_hints: int = 0
var kick_frame_was: int = 0
var kick_shown_at: int = 0
func _kick_hint(f: int) -> void:
	if kick_hint_cfg.is_empty() or mode != "match" or not snap.has("Puck"):
		return
	if f < kick_frame_was:
		kick_hints = 0                             # the core restarted (R): a new match
	kick_frame_was = f
	var hi: int = int(snap["HumanIndex"])
	var me: Dictionary = snap["Skaters"][hi]
	var rk: Dictionary = cart["game"]["rink"]
	var gl: float = float(rk["length_m"]) * 0.5 - 4.0
	var side: float = 1.0 if int(me["Team"]) == 0 else -1.0
	var p: Vector2 = me["Pos"]
	var at_line: bool = int(snap["Carrier"]) == hi and int(snap["Phase"]) == 0 and p.x * side >= gl - float(kick_hint_cfg["near_m"]) and absf(p.y) <= float(rk["goal_width_m"]) * 0.5
	kick_near = kick_near + 1 if at_line else 0
	if kick_shown and (bool(me.get("bShotThisFrame", false)) or (not at_line and f - kick_shown_at >= int(kick_hint_cfg.get("hold_frames", 0)))):
		kick_shown = false
		kick_near = 0
	elif not kick_shown and kick_near >= int(kick_hint_cfg["frames"]) and kick_hints < int(kick_hint_cfg["max_a_match"]):
		kick_shown = true
		kick_shown_at = f
		kick_hints += 1
	ctx.root.set_meta(&"rink_hint", String(kick_hint_cfg["text"]) if kick_shown else "")
	ctx.root.set_meta(&"kick_hints", kick_hints)


## The "top" view (the Foreman's critic and a person's overview): straight down on the rink, high ... [base README: scripts/main.gd §4]
const TOP_FOV: float = 60.0
const TOP_CUT_M: float = 4.0
func _top_camera(length: float, width: float) -> void:
	var t: float = tan(deg_to_rad(TOP_FOV * 0.5))
	var aspect: float = maxf(0.5, float(ctx.cameras.aspect()))
	var h: float = maxf((length * 0.5 + 1.0) * 1.06 / (t * aspect), (width * 0.5 + 1.0) * 1.06 / t)
	var top_cam: Camera3D = ctx.cameras.add_view(&"top", Vector3(0, h, 0.01), Vector3.ZERO, TOP_FOV)
	if top_cam != null:
		top_cam.near = maxf(0.05, h - TOP_CUT_M)


## With thirdjam's hall: the colours of RinkActor's markings sections 2 and 3 (arena.json ... [base README: scripts/main.gd §5]
func _arena_marks() -> Dictionary:
	if arena == null:
		return {}
	var t: Dictionary = arena.table()
	var mats: Array = ((t.get("rink_surfaces", {}) as Dictionary).get("Markings", {}) as Dictionary).get("materials", [])
	if mats.size() < 4:
		push_error("hokej: arena.json has no four Markings materials; the rink draws its own palette")
		return {}
	var out: Dictionary = {}
	for k: Array in [["red", 2], ["pale", 3]]:
		var c: Array = (((t["materials"] as Dictionary).get(String(mats[k[1]]), {}) as Dictionary).get("vectors", {}) as Dictionary).get("Color", [])
		if c.size() < 3:
			push_error("hokej: arena.json material %s has no Color" % String(mats[k[1]]))
			return {}
		out[k[0]] = Color(float(c[0]), float(c[1]), float(c[2]))
	return out


func _pack_start() -> void:
	pass


func _pack_tick(frame: int) -> void:
	if refused != "":
		return                                      # D27 item 8: nothing plays on a core that did not open
	var inp = ctx.input
	if frame == 0 and arena != null:
		arena.light(ctx.root)                       # thirdjam's rig light and post (lane K6)
	elif frame == 0 and gym.get("hall", {}).has("light"):
		TLStyleHall.apply(ctx.root, gym["hall"]["light"])   # the style's roof light (visual only; nothing headless)
	elif frame == 0 and pitch_node != null:
		TLStyleMood.apply(ctx.root, "noon", {"clouds": 0.0, "reach": 110.0})   # WP-02-07: noon, no cloud over the pitch (drawing only)
	_light_hold(frame)
	Screen.start_level(ctx, rink)                  # lane K5: the level HOME chose (frame 0), or the pause card's LEVEL row later (lane huda, 7 Dec: a new match at it), from the input record (key-less action)
	if frame == 0 and inp.pressed(&"replay"):
		mode = "replay"
		replay = (ctx.read_json("tj_trace_regular_pro.json") as Dictionary)["rows"]
		cam = Cam.new(cam.C)                       # thirdjam's first logged frame starts its filter
		replay_base = (snap["Skaters"][0] as Dictionary).duplicate()
		view.show_only(0)
	elif frame == 0 and (inp.pressed(&"gym") or inp.pressed(&"contact")):
		# the gym (the control rules' tests): the same core, the other nine parked (RinkCore.set_bot_mode, ... [base README: scripts/main.gd §6]
		mode = "gym"
		if gym.has("cartridge"):                    # robot soccer: the gym's own cut (the same game, the human spawned clear of the ball at the centre spot)
			var g2 = ctx.cores.open("rink", String(gym["cartridge"]))
			if g2 != null:
				rink = g2
				rink.set_difficulty(String(match_cfg["difficulty"]))
				rink.set_human_mode("raw")
				rink.reset(ctx.seed)
		rink.set_bot_mode("parked")
		rink.restart()
		while int(rink.snapshot()["Phase"]) != 0 and rink.get_frame() < 600:
			rink.set_raw_input({})
			rink.step()
		snap = rink.snapshot()
		cam = Cam.new(cam.C)
		_camera_step()
		if inp.pressed(&"contact") and view.has_method(&"draw_ball"):
			mode = "contact"                       # robot soccer's contact gym (tests/bot_contact.gd): the parked robots drawn too
		else:
			view.show_only(int(snap["HumanIndex"]))
	if mode == "replay":
		_replay_tick()
		return
	var s: Dictionary = snap["Skaters"][snap["HumanIndex"]]
	var cam_yaw: float = deg_to_rad(cam.last_yaw_out) if cam.init else float(s["Yaw"])   # ReadHumanInput's camera yaw (cpp:943-946)
	cam_yaw = Vector2(cam_yaw, 0.0).x               # single precision (FRotator's yaw is a float): a record holds it exactly
	var aim_ok: bool = inp.aim_valid(&"aim")
	var a: Vector3 = inp.aim(&"aim")
	last_raw = Human.raw(inp, cam_yaw, aim_ok, inp.aim_pixel(&"aim"), Vector2(a.x, a.z))
	var frame_was: int = int(snap["Frame"])
	rink.set_raw_input(last_raw)                    # R restarts inside (RestartMatch, GAMEMODE.md row 14); signals 1-4 too
	if not over:
		over = not rink.step()
	last_in = rink.last_human_input()
	view.set_human_input(last_in)                   # for the hit read (HokejGameMode.cpp:1706)
	if int(rink.get_frame()) < frame_was:           # the core restarted (R): a new match on the same seed
		over = false                                # (the show resets itself when the frame goes back: skater_show.step_sim)
	snap = rink.snapshot()
	_kick_hint(int(rink.get_frame()))               # WP-01-04 (robot soccer): KICK IT IN on the hint line at the rivals' goal line
	toys.frame(snap)                                # lane E1b: pickups put down and taken on the sim's frame (the bus), also under a hit-stop
	if sound != null:
		sound.frame(snap)                          # lane K6: a held picture still sounds (before the hit-stop return)
	if react != null:
		react.frame(snap)                          # lane K6 round 3: the hall answers on the sim's frame (RinkActor's bus frame), also under a hit-stop
	if pitch_node != null:
		pitch_gen.react(pitch_node, snap)          # WP-02-07: the crowds rise after a goal (drawing only)
	if _draw_figures():
		return                                      # a hit-stop holds the presentation frame: no camera step, no HUD (HokejGameMode.cpp:1710)
	_camera_step()
	_present()


## AHokejGameMode::TickLightHold (HokejGameMode.cpp:632-678): the picture is held black until the ... [base README: scripts/main.gd §7]
const LIGHT_SETTLE: int = 3
const LIGHT_FADE_FRAMES: int = 21   # 0.35 s at 60 Hz
func _light_hold(frame: int) -> void:
	if frame < LIGHT_SETTLE:
		ctx.cameras.screen_fade(1.0)
	elif frame < LIGHT_SETTLE + LIGHT_FADE_FRAMES:
		ctx.cameras.screen_fade(1.0 - float(frame - LIGHT_SETTLE + 1) / float(LIGHT_FADE_FRAMES))
	elif frame == LIGHT_SETTLE + LIGHT_FADE_FRAMES:
		ctx.cameras.screen_fade(0.0)


## The proof mode of round 2: one row of thirdjam's JAMCAM log a tick (one StepSimFrame there, its ... [base README: scripts/main.gd §8]
func _replay_tick() -> void:
	replay_i = mini(replay_i + 1, replay.size() - 1)
	var r: Array = replay[replay_i]
	var p := Vector2(float(r[1]), float(r[2]))
	var yaw: float = deg_to_rad(float(r[3]))
	# the skater: a real snapshot entry (every key the pawn reads), its place, motion and blade from the log
	var prev: Dictionary = snap["Skaters"][0] if replay_i > 0 else {"Pos": p, "Yaw": yaw}
	var sk: Dictionary = replay_base.duplicate()
	sk.merge({"Index": 0, "Team": 0, "Pos": p, "PrevPos": prev["Pos"], "Yaw": yaw, "PrevYaw": prev["Yaw"], "Vel": (p - (prev["Pos"] as Vector2)) / View.DT,
		"YawRate": wrapf(yaw - float(prev["Yaw"]), -PI, PI) / View.DT, "BladePos": p + Vector2(cos(yaw), sin(yaw)) * 1.0, "bHasPuck": false, "bAtFaceoff": false,
		"bSprinting": false, "Stamina": 0, "bBraking": false}, true)
	snap = {"Frame": int(r[0]), "HumanIndex": 0, "Carrier": -1, "Puck": {"Pos": Vector2(1000, 1000), "Z": 0.0, "LastTouch": -1, "PrevPos": Vector2(1000, 1000)},
		"Skaters": [sk]}
	_camera_step()
	_draw()


func _camera_step() -> void:
	cam.C["KeepAspect"] = minf(ctx.cameras.aspect(), 16.0 / 9.0)   # lane huda (QA): wider windows frame as 16:9 and widen sideways (_view_fov); StepSimFrame reads the viewport's size every frame (CameraFollow.cpp:1226-1230)
	var s: Dictionary = snap["Skaters"][snap["HumanIndex"]]
	# GetFarNetWorldCm (HUDFeed.cpp:8-12) with F.AttackSign = human team 0 ? +1 : -1 and NetInsetM 4 (HokejGameMode.cpp:1616-1617)
	var sign_: float = 1.0 if int(s.get("Team", 0)) == 0 else -1.0
	var net := Vector2(sign_ * (float(rink_c["L"]) * 0.5 - 4.0), 0.0)
	cam.step({"pos": s["Pos"], "yaw": rad_to_deg(float(s["Yaw"])), "rink": rink_c, "net": net})


## The figures and the puck of this sim frame (the match: the show, the pawns, the puck; ... [base README: scripts/main.gd §9]
func _draw_figures() -> bool:
	if mode == "match":
		var held: bool = view.draw(snap)
		_probe()
		return held
	var me: int = int(snap["HumanIndex"])
	if mode == "contact":
		for i: int in (snap["Skaters"] as Array).size():
			view.draw_skater(i, snap["Skaters"][i], int(snap["Frame"]))
	else:
		view.draw_skater(me, snap["Skaters"][me], int(snap["Frame"]))
	if view.has_method(&"draw_ball") and (mode == "gym" or mode == "contact"):
		view.draw_ball(snap)                       # robot soccer: the gym keeps the ball (stair step 2's scenes)
	_probe()
	return false


## Robot soccer: the visual checks' points of every robot and the ball, each drawn frame (tests read the meta; not hashed).
func _probe() -> void:
	if not view.has_method(&"probe") or not ctx.root.has_meta(&"robot_probe_on"):
		return                                     # only a test that asks for them pays for them (the frame budget)
	var pr_all: Array = []
	var sk: Array = snap.get("Skaters", [])
	for i: int in view.bodies.size():
		var pr: Dictionary = view.probe(i)
		if i < sk.size():                          # the sim's contact read-outs, for the contact timelines (tests/bot_contact.gd)
			var k: Dictionary = sk[i]
			pr["sim"] = {"team": int(k["Team"]), "pos": k["Pos"], "vel": k["Vel"], "knock": int(k.get("KnockFrames", 0)), "stumble": int(k.get("StumbleFrames", 0)),
				"cw": int(k.get("CheckWindupLeft", 0)), "lw": int(k.get("LiftWindupLeft", 0)), "check": bool(k.get("bCheckThisFrame", false)),
				"lift": bool(k.get("bLiftThisFrame", false)), "poke": bool(k.get("bPokeThisFrame", false)), "poke_res": int(k.get("PokeResult", 0)),
				"has": bool(k.get("bHasPuck", false)), "sprint": bool(k.get("bSprinting", false))}
		pr_all.append(pr)
	ctx.root.set_meta(&"robot_probe", pr_all)
	var evs: Array = []
	for ev: Dictionary in snap.get("Events", []):
		evs.append([String(ev["Name"]), int(ev.get("Who", -1)), String(ev.get("Kind", "")), float(ev.get("Strength", 0.0))])
	ctx.root.set_meta(&"robot_events", evs)
	ctx.root.set_meta(&"robot_ball", view.puck.position)


func _draw() -> void:
	_draw_figures()
	_present()


## The camera's view and the HUD (PushPresentation, HokejGameMode.cpp:1710).
func _present() -> void:
	var pose: Dictionary = cam.pose
	var cp: Vector2 = pose["pos"]
	var pr: float = deg_to_rad(float(pose["pitch"]))
	var yr: float = deg_to_rad(float(pose["yaw"]))
	var eye := Vector3(cp.x, float(pose["height"]), cp.y)
	var fwd := Vector3(cos(pr) * cos(yr), sin(pr), cos(pr) * sin(yr))   # FRotator(pitch, yaw, 0)'s forward, z up -> y up
	ctx.cameras.add_view(&"follow", eye, eye + fwd, _view_fov())
	if view.has_method(&"probe") and ctx.root.has_meta(&"robot_probe_on"):
		ctx.root.set_meta(&"robot_cam", eye)       # robot soccer: where the camera stands (the visual checks; not hashed)
		ctx.root.set_meta(&"robot_cam_view", [fwd, float(cam.C["FovDeg"])])   # and where it looks (the framing check, step 5)
	if mode == "match":
		# the YOU chevron and tag on the figure's head socket (HumanHeadWorld, HUDWidget.cpp:1089-1121): the full point to K5's HUD
		screen = Screen.frame_of(screen, ctx, snap, null, last_in, last_raw, view.head_world(int(snap["HumanIndex"])))   # lane K5: the HUD, one call a drawn frame (possession for the buttons: from the glue's snapshot Controls, K5 round 2)
		if sound != null and screen != null:       # lane K6 round 3: the voice of the line the caption shows, MS_bark for a bark said
			sound.booth(int(snap["Frame"]), screen.view.shown, int(screen.view.captions.last_end), screen.view.barks.said)


func _pack_state() -> Dictionary:
	if refused != "":
		return {"state": "refused", "refused": refused}
	var me: int = int(snap["HumanIndex"])
	var s: Dictionary = snap["Skaters"][me]
	var p: Vector2 = s["Pos"]
	var v: Vector2 = s["Vel"]
	var pose: Dictionary = cam.pose
	var cp: Vector2 = pose["pos"]
	var mv: Vector2 = last_in.get("Move", Vector2.ZERO)
	var st: Vector2 = last_in.get("Stick", Vector2.ZERO)
	var ax: Vector2 = last_raw.get("Axis", Vector2.ZERO)
	var out: Dictionary = {"mode": mode, "frame": int(snap["Frame"]), "replay_i": replay_i, "human": me,
		"x": p.x, "y": p.y, "vx": v.x, "vy": v.y, "speed": v.length(), "yaw_deg": rad_to_deg(float(s["Yaw"])),
		"sprinting": bool(s["bSprinting"]), "stamina": int(s["Stamina"]),
		"cam_x": cp.x, "cam_y": cp.y, "cam_h": float(pose["height"]), "cam_pitch": float(pose["pitch"]), "cam_yaw": float(pose["yaw"]),
		"cam_boards_w": cam.last_boards_weight,
		"axis_x": ax.x, "axis_y": ax.y, "move_x": mv.x, "move_y": mv.y,
		"aiming": st != Vector2.ZERO, "stick_x": st.x, "stick_y": st.y,
		"in": _in_state(last_in), "raw": _in_state(last_raw)}
	if mode != "replay":
		var pk: Dictionary = snap["Puck"]
		out["rink"] = ctx.cores.state()["rink"]     # the core's own hash, frame and score: the run's state_hash covers the match
		out["phase"] = int(snap["Phase"])
		out["over"] = over
		out["carrier"] = int(snap["Carrier"])
		out["puck_x"] = (pk["Pos"] as Vector2).x
		out["puck_y"] = (pk["Pos"] as Vector2).y
		out["puck_z"] = float(pk["Z"])
		out["team"] = int(s["Team"])
		out["faceoff"] = int(snap["FaceoffCountdown"])
		out["intent"] = int((snap.get("Controls", {}) as Dictionary).get("IntentKind", 0))   # the team signal the brain reads (1-4)
	return out


## A frame's FJamInput or raw devices as plain values (bools as 0 / 1, vectors and the camera yaw as integers x EXACT).
const EXACT: float = 1125899906842624.0   # 2^50
static func _in_state(i: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for k: String in i:
		var v: Variant = i[k]
		if v is Vector2:
			o[k] = [int((v as Vector2).x * EXACT), int((v as Vector2).y * EXACT)]   # x 2^50: the single-precision value exactly (a report rounds floats)
		elif v is bool:
			o[k] = 1 if v else 0
		elif v is PackedStringArray:
			o[k] = Array(v)
		elif v is float and k == "CameraYaw":
			o[k] = int(float(v) * EXACT)
		else:
			o[k] = v
	return o


## Lane huda (QA 7 Dec): wider than 16:9 the follow camera keeps the 16:9 picture's height and widens sideways (its
## field of view is horizontal, KEEP_WIDTH: left alone it would close in at 21:9 and sit the player on the key strip).
## Headless the aspect is 16:9, so the core's camera state and every hash are unchanged.
func _view_fov() -> float:
	var hfov: float = float(cam.C["FovDeg"])
	var a: float = float(ctx.cameras.aspect())
	if a <= 16.0 / 9.0 + 0.001:
		return hfov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(hfov) * 0.5) * a / (16.0 / 9.0)))
