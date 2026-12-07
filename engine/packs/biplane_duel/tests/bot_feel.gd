extends Node
## WP-04-11: what answers the hand and the eye, read from the kernel's feedback ledger (TLFeel). Scripted scenes of the
## drills (no hand: this measures the game's answers): the gym (guns, a roll, a loop, the boost), Vesper on 2 hull ahead
## (a hit, shot down, the crash), head on (a ram), the ground (a skid). Every event of the feel sheet (data/feel.json)
## and every shot of yours has a sound within 2 frames; an engine loop runs from the first frame.
const PLAN: Array = [[2, "tap", "drill_gym"], [10, "hold", "fire", 50], [80, "tap", "roll"], [150, "tap", "loop"], [280, "hold", "boost", 60],
	[360, "tap", "drill_down"], [366, "hold", "fire", 40], [600, "tap", "drill_ram"], [700, "tap", "drill_ground"], [704, "hold", "down", 24]]
const END: int = 820
var ctx
var sheet: Dictionary = {}
var rows: Array = []          # [frame, kind, class]
var seen: Dictionary = {}
var shots_before: int = 0
var loop_at_start: bool = false


func _bot_setup(c) -> void:
	ctx = c
	sheet = ctx.read_json("feel.json")


func _bot_tick(frame: int) -> void:
	for p: Array in PLAN:
		if int(p[0]) == frame:
			if p[1] == "tap":
				ctx.input.tap(StringName(p[2]))
			else:
				ctx.input.press(StringName(p[2]))
		elif p[1] == "hold" and frame == int(p[0]) + int(p[3]):
			ctx.input.release(StringName(p[2]))
	if frame == 3:
		for r: Array in TLFeel.rows(0, 1):
			loop_at_start = loop_at_start or r[1] == &"loop"
	var s: Dictionary = ctx.pack_state()
	for e: Dictionary in s["events"]:
		var key: String = "%d|%s|%s|%s" % [int(e["f"]), str(e["type"]), str(e["by"]), str(e.get("on", ""))]
		if seen.has(key):
			continue
		seen[key] = true
		var ev: String = str(e["type"])
		if (sheet["events"] as Dictionary).has(ev):
			rows.append([int(e["f"]), ev, str(sheet["events"][ev]["class"])])
	# the bot ticks before the pack in a frame: the state it reads is the pack's of frame - 1
	var shots: int = int(s["you"]["counts"]["shots"])
	for k: int in shots - shots_before:
		rows.append([frame - 1, "shot", "press"])
	shots_before = shots


func _bot_done() -> bool:
	return ctx.frame >= END


func _bot_result() -> Dictionary:
	var faults: Array = []
	var sound_rows: int = 0
	var worst: int = 0
	var kinds: Dictionary = {}
	for r: Array in rows:
		kinds[r[1]] = int(kinds.get(r[1], 0)) + 1
		var first: int = -1
		for l: Array in TLFeel.rows(int(r[0]), int(r[0]) + 2):
			if l[1] == &"sound":
				first = int(l[0]) - int(r[0])
				break
		if first >= 0:
			sound_rows += 1
			worst = maxi(worst, first)
		elif faults.size() < 12:
			faults.append("%s at %d: no sound in 2 frames" % [r[1], r[0]])
	var need: Array = ["shot", "hit", "shot_down", "crash", "ram", "skid", "roll", "loop"]
	var missing: Array = need.filter(func(k: String) -> bool: return not kinds.has(k))
	var ok: bool = faults.is_empty() and missing.is_empty() and loop_at_start and TLFeel.count(&"loop") >= 3
	return {"ok": ok, "rows": rows.size(), "sound_rows": sound_rows, "kinds": kinds, "missing": missing,
		"loop_rows": TLFeel.count(&"loop"), "loop_from_frame_1": loop_at_start, "event_to_sound_max_f": worst, "faults": faults,
		"summary": "%d rows, %d answered by a sound in 2 frames, loops %d (from frame 1: %s), missing %s" % [rows.size(), sound_rows,
			TLFeel.count(&"loop"), loop_at_start, str(missing)]}
