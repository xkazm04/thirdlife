extends "support/scene.gd"
## Stair step 2, the puck (scene carry_pass): the human wins the puck at the drop, carries it 60 frames up the ice, then
## taps a pass (the right button, 3 frames) at a mate parked 14 m up and wide. Held: the puck stays on his blade through
## the carry and he reaches the carrier's top speed (thirdjam's 10.12 m/s, PLAY.md section 1); the pass leaves on the frame
## after the release (thirdjam's button resolver: a press shorter than the hold is a tap, decided on the release); the
## mate carries it within 90 frames of flight (a 15 m tap flies 63 f in thirdjam).

const MATE: Vector2 = Vector2(12.0, 8.0)
const CARRY_END: int = 200
var pass_at: int = -1


func _init() -> void:
	SCENE = "carry_pass"
	END = 420


func act(frame: int, sn: Dictionary) -> void:
	var hi: int = int(sn["HumanIndex"])
	if frame < CARRY_END:
		skate_to(Vector2(40.0, 0.0))
		aim(Vector2(40.0, 0.0))
	elif frame == CARRY_END:
		hold_keys("")
		aim(MATE)
		press(&"m_right", "pass")
		pass_at = frame
	elif frame == CARRY_END + 3:
		release(&"m_right")
	else:
		aim(MATE)


func judge() -> Dictionary:
	var hi: int = me_i()
	var kept: int = 0
	var carried_from: int = -1
	var vmax: float = 0.0
	for r: Dictionary in rows:
		var f: int = int(r["f"])
		if f >= 2 and f < CARRY_END:
			if int(r["carrier"]) == hi:
				kept += 1
				if carried_from < 0:
					carried_from = f
				vmax = maxf(vmax, (r["vme"] as Vector2).length())
	var pass_ev: Array = first_event("pass", hi, pass_at)
	var mate: int = -1
	var caught: int = -1
	for r: Dictionary in rows:
		if int(r["f"]) > pass_at and int(r["carrier"]) >= 0 and int(r["carrier"]) != hi:
			mate = int(r["carrier"])
			caught = int(r["f"])
			break
	var leave_f: int = int(pass_ev[0]) - (pass_at + 3) if not pass_ev.is_empty() else -1
	var flight: int = caught - int(pass_ev[0]) if caught > 0 and not pass_ev.is_empty() else -1
	var mate_team_ok: bool = mate >= 0 and int(snap()["Skaters"][mate]["Team"]) == int(snap()["Skaters"][hi]["Team"])
	var ok: bool = done and carried_from >= 0 and carried_from <= 10 and kept == CARRY_END - carried_from and absf(vmax - 10.12) < 0.3 \
		and leave_f >= 0 and leave_f <= 1 and mate_team_ok and flight > 0 and flight <= 90
	return {"ok": ok, "summary": "the puck on his blade from frame %d, kept %d of %d frames, top %.2f m/s (thirdjam's carrier 10.12); the pass left %d f after the release, the mate (skater %d) carried it after %d f of flight" % [carried_from, kept, CARRY_END - carried_from, vmax, leave_f, mate, flight],
		"kept": kept, "carrier_top": vmax, "pass_leave_f": leave_f, "flight_f": flight}
