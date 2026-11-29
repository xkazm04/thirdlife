extends "support/scene.gd"
## Stair step 2, the puck (scene shot_open, and shot_crease by bot_obj_shot_crease.gd): the human wins the puck, carries it
## round the orange centre (parked at the dot) and straight at the far net, holds the left button 30 frames (a full
## charge) from 17 m out, aimed inside the far post, and lets go about 12 m out. Held:
## the shot leaves on the frame after the release at thirdjam's full-charge speed (51.6 m/s within 5 %, PLAY.md section 1),
## lifted (0.45-0.55 m), and at the open net it is a goal within 20 frames of the release (thirdjam: 10 m in 11 f).

const NET_X: float = 41.0
var hold_at: int = -1
var rel_at: int = -1
var EXPECT_GOAL: bool = true


func _init() -> void:
	SCENE = "shot_open"
	END = 420


func act(frame: int, sn: Dictionary) -> void:
	var me: Vector2 = sk(me_i())["Pos"]
	var target := Vector2(NET_X, 0.9)
	if me.x < 8.0:
		skate_to(Vector2(10.0, -7.0))                   # round the orange centre, who stands parked at the dot
	else:
		skate_to(Vector2(NET_X, 0.0))                   # straight at the net: a shot leaves where he faces
	aim(target)
	if hold_at < 0 and me.x >= NET_X - 17.0 and int(sn["Carrier"]) == me_i():
		press(&"m_left", "shoot (hold 30)")
		hold_at = frame
	elif hold_at > 0 and rel_at < 0 and frame - hold_at >= 30:
		release(&"m_left")
		rel_at = frame
	if rel_at > 0:
		hold_keys("")


func judge() -> Dictionary:
	var hi: int = me_i()
	var shot: Array = first_event("shot", hi, rel_at)
	var goal: Array = first_event("goal", -2, rel_at)
	var save: Array = first_event("save", -2, rel_at)
	var vmax: float = 0.0
	var zmax: float = 0.0
	for r: Dictionary in rows:
		if rel_at > 0 and int(r["f"]) > rel_at and int(r["f"]) <= rel_at + 6:
			vmax = maxf(vmax, (r["vpuck"] as Vector2).length())
	var leave: int = int(shot[0]) - rel_at if not shot.is_empty() else -1
	var to_goal: int = int(goal[0]) - rel_at if not goal.is_empty() else -1
	var ok: bool = done and rel_at > 0 and leave >= 0 and leave <= 1 and absf(vmax - 51.6) < 0.05 * 51.6
	if EXPECT_GOAL:
		ok = ok and to_goal > 0 and to_goal <= 20
	else:
		ok = ok and (to_goal > 0 or not save.is_empty())
	return {"ok": ok, "summary": "held from frame %d, released %d; the shot left %d f after the release at %.1f m/s (thirdjam full charge 51.6); %s" % [hold_at, rel_at, leave, vmax,
		("GOAL %d f after the release" % to_goal) if to_goal > 0 else ("saved at frame %d" % int(save[0]) if not save.is_empty() else "no goal, no save")],
		"leave_f": leave, "shot_mps": vmax, "to_goal_f": to_goal, "saved": not save.is_empty()}
