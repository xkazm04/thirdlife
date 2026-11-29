extends "support/scene.gd"
## Stair step 2, the tricks (scene shotgun: held from the drop, three orange skaters parked on the line to the far net, 7.5,
## 11.5 and 15.5 m ahead): the human, the puck on his blade, aims at the far net and presses F. Held (thirdjam's own
## Jam.Core.Abilities scene, JamAbilityTests.cpp:216-242): the shot leaves on F's frame or the next at 1.5x a plain tap
## shot (35.7 m/s x 1.5 = 53.6 within 2 %), and all three on its path go down (knockdown events, cause shotgun).

var f_at: int = -1


func _init() -> void:
	SCENE = "shotgun"
	END = 240


func act(frame: int, sn: Dictionary) -> void:
	aim(Vector2(41.0, 0.0))
	if f_at < 0 and frame >= 30 and int(sn["Carrier"]) == me_i():
		press(&"k_f", "F")
		f_at = frame
	elif f_at > 0 and frame == f_at + 3:
		release(&"k_f")


func judge() -> Dictionary:
	var hi: int = me_i()
	var shot: Array = first_event("shot", hi, f_at)
	var vmax: float = 0.0
	if not shot.is_empty():
		for r: Dictionary in rows:
			if int(r["f"]) >= int(shot[0]) and int(r["f"]) <= int(shot[0]) + 3:
				vmax = maxf(vmax, (r["vpuck"] as Vector2).length())
	var downs: int = count_events("knockdown", -2, "shotgun")
	var leave: int = int(shot[0]) - f_at if not shot.is_empty() else -1
	var ok: bool = done and f_at > 0 and leave >= 0 and leave <= 1 and absf(vmax - 53.55) < 0.02 * 53.55 and downs == 3
	return {"ok": ok, "summary": "F at frame %d; the shot left %d f later at %.1f m/s (1.5 x 35.7 = 53.6); knockdowns by the shotgun: %d of 3" % [f_at, leave, vmax, downs],
		"leave_f": leave, "shot_mps": vmax, "downs": downs}
