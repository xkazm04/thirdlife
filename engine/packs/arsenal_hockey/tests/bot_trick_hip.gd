extends "support/scene.gd"
## Stair step 2, the tricks (scene hip_check: held from the drop; an orange skater parked 3.7 m ahead): the faceoff stands
## the two centres face to face 1.8 m apart; the human pushes off straight at him (W) and presses F 0.45 m before their
## bodies meet (1.25 m apart), closing at a few metres a second. Held (CARTRIDGE.md game.abilities hip_check; JamSim.cpp:2387-2415, 2730-2732): the check
## lands from a standstill (no closing speed needed), he goes down within 20 frames, and he is pushed at least 2.5 m. The
## control is bot_trick_hip_plain.gd: the same approach and contact with no trick and no key, which must not fell him.

var f_at: int = -1
var KEY: StringName = &"k_f"
var EXPECT_DOWN: bool = true
var rival: int = -1
var rival_at := Vector2.ZERO
var closing_at_press: float = 0.0
var trail: Array = []


func _init() -> void:
	SCENE = "hip_check"
	END = 300


func act(frame: int, sn: Dictionary) -> void:
	var hi: int = me_i()
	if rival < 0:
		var best: float = 1e9
		for i: int in (sn["Skaters"] as Array).size():
			if int(sn["Skaters"][i]["Team"]) != int(sn["Skaters"][hi]["Team"]):
				var d: float = (sn["Skaters"][i]["Pos"] as Vector2).distance_to(sn["Skaters"][hi]["Pos"])
				if d < best:
					best = d
					rival = i
	var rp: Vector2 = sn["Skaters"][rival]["Pos"]
	var mp: Vector2 = sn["Skaters"][hi]["Pos"]
	var sp: float = (sn["Skaters"][hi]["Vel"] as Vector2).length()
	aim(rp)
	if frame % 10 == 0:
		trail.append("%d d%.2f v%.2f me(%.1f,%.1f) keys %s" % [frame, mp.distance_to(rp), sp, mp.x, mp.y, str(ctx.pack_state()["raw"].get("Down", []))])
	prepare(frame, sn)
	# the faceoff stood the two centres face to face, 1.8 m apart, the lens behind him: W runs him straight at the man
	if frame >= 10 and (f_at < 0 or frame < f_at + 14):
		hold_keys("W")
	else:
		hold_keys("")
	if f_at < 0 and frame >= 10 and ready_to_hit(sn) and mp.distance_to(rp) < 1.25:
		rival_at = rp
		closing_at_press = (sn["Skaters"][hi]["Vel"] as Vector2).dot((rp - mp).normalized())
		if KEY != &"":
			press(KEY, String(KEY))
		f_at = frame
	elif f_at > 0 and frame == f_at + 3 and KEY != &"":
		release(KEY)


## Before the press (the plain check's scene gets rid of the puck first). Override.
func prepare(_frame: int, _sn: Dictionary) -> void:
	pass


func ready_to_hit(_sn: Dictionary) -> bool:
	return true


func judge() -> Dictionary:
	var down_at: int = -1
	var push: float = 0.0
	for r: Dictionary in rows:
		if f_at > 0 and int(r["f"]) > f_at and down_at < 0 and (r["down"] as Array).has(rival):
			down_at = int(r["f"])
	if f_at > 0:
		push = (snap()["Skaters"][rival]["Pos"] as Vector2).distance_to(rival_at)
	var up_at: int = -1
	if down_at > 0:
		for r: Dictionary in rows:
			if int(r["f"]) > down_at and not (r["down"] as Array).has(rival):
				up_at = int(r["f"])
				break
	var ok: bool = done and f_at > 0
	if EXPECT_DOWN:
		ok = ok and down_at > 0 and down_at - f_at <= 20 and push >= 2.5
	else:
		ok = ok and down_at < 0
	var what: String = "he stays up"
	if down_at > 0:
		what = "down %d f after the press, up again after %d f" % [down_at - f_at, up_at - down_at if up_at > 0 else -1]
	var close: float = closing_at_press
	return {"ok": ok, "summary": "%s at frame %d on skater %d, closing at %.2f m/s; %s; moved %.2f m" % [String(KEY), f_at, rival, close, what, push],
		"down_after_f": down_at - f_at if down_at > 0 else -1, "down_frames": up_at - down_at if up_at > 0 and down_at > 0 else -1, "push_m": push, "trail": trail}
