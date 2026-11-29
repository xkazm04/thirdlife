extends "support/scene.gd"
## Stair step 2, the tricks (scene shield: held from the drop; three orange bots play and come for him): the human, the puck
## on his blade, presses F and carries it away from them (they come from behind). Held (CARTRIDGE.md: "for duration_frames checks and lifts on the holder
## fail (the body still bumps)"): ShieldFrames runs 360 frames from F; orange tries at least one check or lift on him while
## he carries, and
## none fells him or strips the puck (a lift "miss", not "clean") while it runs. A poke still takes the puck: by design.
## bot_trick_shield_none.gd plays the same stand with no trick (the control: what the three do to him without it).

var f_at: int = -1
var shield_frames: int = 0
var KEY_F: bool = true


func _init() -> void:
	SCENE = "shield"
	END = 420


func act(frame: int, sn: Dictionary) -> void:
	var me: Dictionary = sn["Skaters"][me_i()]
	aim(Vector2(-41.0, 0.0))
	skate_to(Vector2(-30.0, 0.0))                       # he carries it away from them: they come from behind (no poke works from behind)
	if int(me["ShieldFrames"]) > 0:
		shield_frames += 1
	if KEY_F and f_at < 0 and frame >= 12:
		press(&"k_f", "F")
		f_at = frame
	elif f_at > 0 and frame == f_at + 3:
		release(&"k_f")


func downs_in(f0: int, f1: int) -> int:
	var n: int = 0
	var hi: int = me_i()
	var was: bool = false
	for r: Dictionary in rows:
		var d: bool = (r["down"] as Array).has(hi)
		if d and not was and int(r["f"]) >= f0 and int(r["f"]) < f1:
			n += 1
		was = d
	return n


func judge() -> Dictionary:
	var hi: int = me_i()
	var f0: int = f_at if f_at > 0 else 12
	var downs: int = downs_in(f0, f0 + 360)
	var checks: int = 0
	var lifts: int = 0
	var landed: int = 0          # a lift that stripped him while the shield ran
	for e: Array in events:
		var f: int = int(e[0])
		if f >= f0 and f < f0 + 360 and int(e[2]) != hi:
			var before: Dictionary = row_at(f - 1)
			var on_him: bool = not before.is_empty() and int(before["carrier"]) == hi   # he had the puck the frame before
			if String(e[1]) == "check" and on_him:
				checks += 1
			elif String(e[1]) == "lift" and on_him:
				lifts += 1
				if String(e[3]) == "clean":
					landed += 1
	var ok: bool = done
	if KEY_F:
		ok = ok and shield_frames >= 355 and shield_frames <= 361 and downs == 0 and landed == 0 and lifts + checks >= 1
	var head: String = "no trick (the control)"
	if KEY_F:
		head = "F at frame %d, shield up %d frames" % [f_at, shield_frames]
	return {"ok": ok, "summary": "%s; in the 360 frames from frame %d: %d checks and %d lifts by orange (%d clean lifts), %d knockdowns of him" % [head, f0, checks, lifts, landed, downs],
		"downs": downs, "checks": checks, "lifts": lifts, "clean_lifts": landed, "shield_frames": shield_frames}
