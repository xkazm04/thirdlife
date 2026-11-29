extends Node
## A staged scene of the stair (G-arsenal, 29-30 Nov 2026): the test presses the key-less action scene_<SCENE> on frame 0
## (scripts/main.gd _stage: data/scenes.json's cartridge, its skaters where its spawns put them, the opening faceoff stepped
## through), then plays the scene through the pack's keys and cursor (a perfect hand: every key on the frame it is decided)
## and records, every frame, the human, the puck and the core's events. A scene test overrides act() and judge().

var SCENE: String = ""
var END: int = 600

var ctx
var done: bool = false
var rows: Array = []          # per frame: {f, me, vme, carrier, puck, vpuck, down: [i...]}
var events: Array = []        # [frame, name, who, kind, strength]
var steps: Array = []         # what the hand pressed: [frame, what]
var _steer_acc: float = 0.0
var DEBUG_FROM: int = 0
var DEBUG_TO: int = 0
const SKATE: Dictionary = {"W": &"k_w", "A": &"k_a", "S": &"k_s", "D": &"k_d"}


func _bot_setup(c) -> void:
	ctx = c


func snap() -> Dictionary:
	var sn: Variant = ctx.root.get_meta(&"rink_snap", {})
	return sn if sn is Dictionary else {}


func me_i() -> int:
	return int(snap().get("HumanIndex", 0))


func sk(i: int) -> Dictionary:
	return snap()["Skaters"][i]


## Skate towards a point on the ice: the eight keys in the camera's frame (W away from the lens), as hokej's hands steer.
func skate_to(p: Vector2, sprint: bool = false) -> void:
	var to: Vector2 = p - (sk(me_i())["Pos"] as Vector2)
	var keys: String = ""
	if to.length() > 0.5:
		var cy: float = deg_to_rad(float(ctx.pack_state()["cam_yaw"]))
		var w: Vector2 = to.normalized()
		var a: float = atan2(w.dot(Vector2(-sin(cy), cos(cy))), w.dot(Vector2(cos(cy), sin(cy))))
		# a person's tap-steering: between the two nearest of the eight ways, each held for its share of the frames
		var lo: float = floorf(a / (PI / 4.0)) * (PI / 4.0)
		var share: float = (a - lo) / (PI / 4.0)
		_steer_acc += share
		var a8: float = lo
		if _steer_acc >= 1.0:
			_steer_acc -= 1.0
			a8 = lo + PI / 4.0
		keys = ("W" if cos(a8) > 0.3 else "") + ("S" if cos(a8) < -0.3 else "") + ("D" if sin(a8) > 0.3 else "") + ("A" if sin(a8) < -0.3 else "")
	hold_keys(keys)
	if sprint:
		ctx.input.press(&"k_shift")
	else:
		ctx.input.release(&"k_shift")


func hold_keys(keys: String) -> void:
	for k: String in SKATE:
		if keys.contains(k):
			ctx.input.press(SKATE[k])
		else:
			ctx.input.release(SKATE[k])


func aim(p: Vector2) -> void:
	ctx.input.set_aim(&"aim", Vector3(p.x, 0.0, p.y), Vector2(640.0 + p.x, 360.0 + p.y))


func press(a: StringName, what: String = "") -> void:
	if not ctx.input.pressed(a):
		steps.append([int(ctx.frame), what if what != "" else String(a)])
	ctx.input.press(a)


func release(a: StringName) -> void:
	ctx.input.release(a)


func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.press(StringName("scene_" + SCENE))
		return
	if frame == 1:
		ctx.input.release(StringName("scene_" + SCENE))
	var sn: Dictionary = snap()
	if sn.is_empty() or not sn.has("Skaters"):
		return
	var hi: int = int(sn["HumanIndex"])
	var downs: Array = []
	for i: int in (sn["Skaters"] as Array).size():
		if bool(sn["Skaters"][i]["IsDown"]):
			downs.append(i)
	rows.append({"f": frame, "me": sn["Skaters"][hi]["Pos"], "vme": sn["Skaters"][hi]["Vel"], "carrier": int(sn["Carrier"]),
		"puck": sn["Puck"]["Pos"], "vpuck": sn["Puck"]["Vel"], "down": downs, "phase": int(sn["Phase"]),
		"charge": int(sn["Skaters"][hi]["ChargeFrames"]), "yaw": float(sn["Skaters"][hi]["Yaw"]), "blade": sn["Skaters"][hi]["BladePos"], "aimed": bool(sn["Skaters"][hi]["bStickAimed"]), "keys": ",".join(PackedStringArray((ctx.pack_state()["raw"] as Dictionary).get("Down", [])))})
	for e: Dictionary in sn.get("Events", []):
		events.append([frame, String(e.get("Name", "")), int(e.get("Who", -1)), String(e.get("Kind", "")), float(e.get("Strength", 0.0))])
	if frame >= END:
		ctx.input.release_all()
		done = true
		return
	act(frame, sn)


## The scene's hand. Override.
func act(_frame: int, _sn: Dictionary) -> void:
	pass


## The scene's verdict: {"ok": bool, "summary": String, ...}. Override.
func judge() -> Dictionary:
	return {"ok": false, "summary": "no judge"}


func first_event(name: String, who: int = -2, after: int = 0, kind: String = "") -> Array:
	for e: Array in events:
		if String(e[1]) == name and (who == -2 or int(e[2]) == who) and int(e[0]) >= after and (kind == "" or String(e[3]) == kind):
			return e
	return []


func count_events(name: String, who: int = -2, kind: String = "") -> int:
	var n: int = 0
	for e: Array in events:
		if String(e[1]) == name and (who == -2 or int(e[2]) == who) and (kind == "" or String(e[3]) == kind):
			n += 1
	return n


func row_at(f: int) -> Dictionary:
	for r: Dictionary in rows:
		if int(r["f"]) == f:
			return r
	return {}


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var r: Dictionary = judge()
	r["scene"] = SCENE
	r["steps"] = steps
	r["events"] = events.slice(0, 80)
	r["frames"] = int(ctx.frame)
	if DEBUG_TO > 0:
		r["debug"] = rows.filter(func(x: Dictionary) -> bool: return int(x["f"]) >= DEBUG_FROM and int(x["f"]) <= DEBUG_TO).map(func(x: Dictionary) -> String: return "%d c%d %s v%.1f car%d yaw%.0f puckrel(%.2f,%.2f) blade-me(%.2f,%.2f) aimed%s" % [int(x["f"]), int(x["charge"]), String(x["keys"]), (x["vme"] as Vector2).length(), int(x["carrier"]), rad_to_deg(float(x["yaw"])), ((x["puck"] as Vector2) - (x["me"] as Vector2)).x, ((x["puck"] as Vector2) - (x["me"] as Vector2)).y, ((x["blade"] as Vector2) - (x["me"] as Vector2)).x, ((x["blade"] as Vector2) - (x["me"] as Vector2)).y, str(x["aimed"])])
	return r
