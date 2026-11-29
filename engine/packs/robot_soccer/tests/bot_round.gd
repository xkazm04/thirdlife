extends Node
## The header's round word on the clock (lane G-robot, stair step 5: the playtester's window run, 29 Nov). The base's take is
## a first-to-n idea (1 + the leader's goals): on robot soccer's 3:00 clock the header read ROUND 2, ROUND 3.. after each
## goal and the MATCH card came back up mid-match. One match on the clock is one round; a tie at the horn plays on to a
## golden goal, and the header says so.
## Headless, as tests/bot_header.gd: the game's cartridge (data/match.json) played bot against bot by the core, every
## snapshot fed to the pack's own hud.gd through a recording layer. Each play frame:
##   - the header's period word is ROUND 1 while the clock runs (and on the end card), GOLDEN GOAL at 0:00 while play goes on;
##   - the MATCH card is up only in the opening (never after a goal);
##   - goals were scored or a golden goal was played (the check saw what it guards: seed 1, 6 goals; seed 3, 0:0 and 52 s of golden goal).

const FRAMES: int = 14000

var ctx
var Hud
var R
var core
var hud
var lay
var done: bool = false
var n: int = 0
var goals: int = 0
var last_total: int = 0
var round_frames: int = 0
var golden_frames: int = 0
var card_after_goal: int = 0
var fails: Array = []


class Rec:
	extends RefCounted
	func clear() -> void: pass
	func extent() -> Vector2: return Vector2(1920, 1080)
	func measure(s: String, pt: float, _face: String = "bold", _tr: int = 0) -> Vector2: return Vector2(s.length() * pt * 0.6, pt * 4.0 / 3.0 * 1.17)
	func box(_p: Vector2, _s: Vector2, _f: Color, _r: float = 0.0, _e: Color = Color(), _ew: float = 0.0, _a: float = 0.0) -> void: pass
	func text(p: Vector2, s: String, pt: float, _c: Color, _o: Dictionary = {}) -> Rect2: return Rect2(p, measure(s, pt))
	func ring(_r: Rect2, _c: Color, _b: float = 0.0, _e: float = 0.0, _ec: Color = Color()) -> void: pass
	func chevron(_p: Vector2, _s: float, _c: Color, _e: Color = Color(), _ew: float = 0.0, _a: float = 0.0, _al: Vector2 = Vector2()) -> void: pass
	func polygon(_p: PackedVector2Array, _c: Color) -> void: pass
	func line(_a: Vector2, _b: Vector2, _c: Color, _w: float = 1.0) -> void: pass
	func image(_t: Texture2D, _r: Rect2, _c: Color = Color.WHITE) -> void: pass
	func minimap(_p: Vector2, _s: Vector2, _f: Vector2, _d: Array) -> void: pass
	func project(w: Vector3) -> Vector3: return Vector3(960.0 + w.x * 20.0, 540.0 + w.z * 20.0, 30.0)
	func camera_local(w: Vector3) -> Vector3: return Vector3(w.x, w.z, -30.0)
	func eye() -> Vector3: return Vector3(0, 30, 0)
	func ground_ring(c: Vector3, r: float, _n: float = 0.5) -> Rect2: return Rect2(Vector2(960.0 + (c.x - r) * 20.0, 540.0 + (c.z - r) * 20.0), Vector2(r, r) * 40.0)


func _bot_setup(c) -> void:
	ctx = c
	Hud = ctx.load_script("scripts/hud/hud.gd")
	R = ctx.load_script("scripts/hud/rules.gd")


func _bot_tick(frame: int) -> void:
	if done:
		return
	if frame == 0:
		var m: Dictionary = ctx.read_json("match.json")
		var cart_file: String = String(m.get("cartridge", "robot.soccer.cartridge.json"))
		var game: Dictionary = (ctx.read_json(cart_file) as Dictionary)["game"]
		if String((game.get("rules", {}) as Dictionary).get("mode", "")) != "timer":
			fails.append("the cartridge is not on a clock")
		core = ctx.cores.open("rink", cart_file)
		core.set_difficulty("pro")
		core.set_human_mode("playerbot")
		core.reset(ctx.seed)
		lay = Rec.new()
		hud = Hud.new(lay, game, "pro", ctx.seed, (ctx.read_json("hud_barks.json") as Dictionary)["lines"], ctx.read_json("skin.json"))
		return
	for i: int in 8:
		var going: bool = core.step()
		_feed(core.snapshot())
		if not going or n >= FRAMES:
			done = true
			return


func _feed(snap: Dictionary) -> void:
	n += 1
	hud.frame(snap, {"with_puck": false, "held": {}, "press": false, "saucer": false, "braced": false, "paused": false, "stamina01": 1.0})
	var sc: Dictionary = hud.shown
	var total: int = int(snap["Score"][0]) + int(snap["Score"][1])
	if total > last_total:
		goals += total - last_total
		last_total = total
	if sc.has("match_card") and goals > 0:
		card_after_goal += 1
		if fails.size() < 6: fails.append("frame %d: the MATCH card is up after %d goals ('%s')" % [n, goals, String(sc["match_card"])])
	if not sc.has("period"):
		return
	var left: int = int(snap.get("TimerLeft", 0))
	var over: bool = R.phase_of(snap) == "win" or R.phase_of(snap) == "lose"
	var golden: bool = left <= 0 and not over          # 0:00 and still playing: a tie at the horn
	var want: String = "GOLDEN GOAL" if golden else "ROUND 1"
	var said: String = String(sc["period"])
	if said == "GOLDEN GOAL" and golden:
		golden_frames += 1
	elif said == "ROUND 1" and not golden:
		round_frames += 1
	elif fails.size() < 6:
		fails.append("frame %d: the header says '%s' after %d goals with %d frames left (want %s)" % [n, said, goals, left, want])


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	return {"ok": done and fails.is_empty() and (goals >= 1 or golden_frames > 600) and round_frames > 1000,
		"summary": "%d goals in %d frames; the header said ROUND 1 on %d frames, GOLDEN GOAL on %d, the MATCH card after a goal on %d%s" % [
			goals, n, round_frames, golden_frames, card_after_goal, "" if fails.is_empty() else "; FAILS: " + "; ".join(fails)],
		"frames": n}
