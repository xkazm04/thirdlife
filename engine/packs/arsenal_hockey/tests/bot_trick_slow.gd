extends "support/scene.gd"
## Stair step 2, the tricks (scene slow_puck: held from the drop; a mate parked 14 m up and wide): F, then a tap pass to the
## mate. Held (CARTRIDGE.md: "the next pass or shot travels at magnitude x its speed for duration_frames, then wakes up";
## JamSim.cpp ApplySlowPuck): the pass leaves slowed (the core's Puck.SlowMul 0.5), runs slow for 120 frames unless a mate
## takes it first, and on waking its speed doubles (within 10 %).

const MATE: Vector2 = Vector2(12.0, 8.0)
var f_at: int = -1
var pass_at: int = -1
var slow_rows: Array = []    # [frame, SlowFrames, SlowMul, speed]


func _init() -> void:
	SCENE = "slow_puck"
	END = 360


func act(frame: int, sn: Dictionary) -> void:
	var pk: Dictionary = sn["Puck"]
	slow_rows.append([frame, int(pk.get("SlowFrames", 0)), float(pk.get("SlowMul", 1.0)), (pk["Vel"] as Vector2).length()])
	aim(MATE)
	if f_at < 0 and frame >= 30 and int(sn["Carrier"]) == me_i():
		press(&"k_f", "F")
		f_at = frame
	elif f_at > 0 and frame == f_at + 3:
		release(&"k_f")
	elif f_at > 0 and pass_at < 0 and frame >= f_at + 10:
		press(&"m_right", "pass")
		pass_at = frame
	elif pass_at > 0 and frame == pass_at + 3:
		release(&"m_right")


func judge() -> Dictionary:
	var slow_from: int = -1
	var slow_to: int = -1
	var mul: float = 1.0
	var v_before_wake: float = 0.0
	var v_after_wake: float = 0.0
	for i: int in slow_rows.size():
		var r: Array = slow_rows[i]
		if int(r[1]) > 0:
			if slow_from < 0:
				slow_from = int(r[0])
				mul = float(r[2])
			slow_to = int(r[0])
			v_before_wake = float(r[3])
			if i + 1 < slow_rows.size() and int(slow_rows[i + 1][1]) == 0:
				v_after_wake = float(slow_rows[i + 1][3])
	var length: int = slow_to - slow_from + 1 if slow_from > 0 else 0
	var ratio: float = v_after_wake / v_before_wake if v_before_wake > 0.01 else 0.0
	var caught: bool = false
	for r: Dictionary in rows:
		if pass_at > 0 and int(r["f"]) > pass_at and int(r["carrier"]) >= 0 and int(r["carrier"]) != me_i():
			caught = true
			break
	var woke: bool = length >= 118 and length <= 121 and absf(ratio - 2.0) < 0.2
	var ok: bool = done and slow_from > 0 and absf(mul - 0.5) < 1e-6 and slow_from - pass_at <= 5 and (woke or caught)
	return {"ok": ok, "summary": "F at %d, pass at %d; the puck slow (x%.2f) from frame %d for %d frames; speed %.2f -> %.2f m/s on waking (x%.2f)%s" % [f_at, pass_at, mul, slow_from, length, v_before_wake, v_after_wake, ratio, "; a mate took it" if caught else ""],
		"slow_frames": length, "wake_ratio": ratio, "mul": mul}
