extends Node
## WP-04-05: what answers the hand and the eye, read from the kernel's feedback ledger (TLFeel). Plays drills of
## data/drills.json one after another (a light hit, a heavy, a block, a parry, a clash, a wall splat, an evade with your
## whiff, a KO) and holds each contact and whiff to its class in data/feel.json: every one has a sound within 2 frames;
## a light one (a light hit, a block) no shake; a whiff its own sound and no burst, no shake; each outcome its own cue.
## A wind-up's release has a sound within 2 frames. Scripted drills, no hand: this measures the game's answers.
const DRILLS: Array = ["light_hit", "heavy_hit", "light_block", "light_parried", "clash", "bash_wall", "evade", "ko"]
const OUTCOME: Dictionary = {"hit_light": "hit_light", "hit_light_counter": "hit_big", "hit_heavy": "hit_big", "light_block": "blocked",
	"heavy_block": "blocked", "light_parried": "parry", "heavy_parried": "parry", "clash": "clash", "bash_wallsplat": "splat",
	"bash": "guardbreak", "evade": "evade", "ko": "hit_ko", "knockdown": "hit_big", "finisher": "hit_big"}
const GAP: int = 40               # frames after a drill's last contact before the next starts
var ctx
var sheet: Dictionary = {}
var drills: Dictionary = {}
var at: int = 0                    # index in DRILLS
var t0: int = 6                    # the frame the current drill was started
var last_seen: int = -1            # the frame of the drill's last contact
var rows: Array = []               # [frame, event key, class, who]
var seen_log: Dictionary = {}      # "frame|type|by" -> true
var whiffs_before: int = 0
var st_before: String = ""
var done: bool = false


func _bot_setup(c) -> void:
	ctx = c
	sheet = ctx.read_json("feel.json")
	for d: Dictionary in ctx.read_json("drills.json")["drills"]:
		drills[str(d["id"])] = d


func _bot_tick(frame: int) -> void:
	if done:
		return
	var s: Dictionary = ctx.pack_state()
	if frame == t0:
		ctx.input.tap(StringName("drill_" + DRILLS[at]))
	var d: Dictionary = drills[DRILLS[at]]
	var k: int = frame - t0
	for p: Array in d["input"]:
		if k == int(p[0]):
			ctx.input.press(StringName(p[1]))
		elif k == int(p[0]) + int(p[2]):
			ctx.input.release(StringName(p[1]))
	for e: Dictionary in s["log"]:
		var key: String = "%d|%s|%s" % [int(e["f"]), str(e["type"]), str(e["by"])]
		if seen_log.has(key) or int(e["f"]) < t0:
			continue
		seen_log[key] = true
		var ev: String = str(OUTCOME.get(str(e["type"]), ""))
		if ev != "" and (sheet["events"] as Dictionary).has(ev):
			rows.append([int(e["f"]), ev, str(sheet["events"][ev]["class"]), str(e["by"])])
		last_seen = frame
	# the bot ticks before the pack in a frame: the state it reads is the pack's of frame - 1
	var w: int = int((s["you_counts"] as Dictionary).get("whiffs", 0))
	if w > whiffs_before:
		rows.append([frame - 1, "whiff", "whiff", "you"])
	whiffs_before = w
	var st: String = str(s["you"].get("state", ""))
	if st_before == "WINDUP" and st == "ACTIVE":
		rows.append([frame - 1, "release", "press", "you"])
	st_before = st
	var tail: int = int(d.get("tail", 100))
	if (last_seen >= 0 and frame - last_seen > maxi(GAP, tail)) or k > 420:
		at += 1
		last_seen = -1
		t0 = frame + 4
		done = at >= DRILLS.size()


func _bot_done() -> bool:
	return done


func _bot_result() -> Dictionary:
	var faults: Array = []
	var sound_rows: int = 0
	var light_shakes: int = 0
	var whiff_sounds: int = 0
	var whiff_bursts: int = 0
	var whiffs: int = 0
	var worst: int = 0
	var cue_of: Dictionary = {}       # contact outcome -> the first sound cue that answered it
	for r: Array in rows:
		var f: int = int(r[0])
		var a: Dictionary = TLFeel.answers(f, 2)
		var first: int = _first_sound(f, 2)
		if first >= 0:
			sound_rows += 1
			worst = maxi(worst, first)
		else:
			faults.append("%s at %d: no sound in 2 frames" % [r[1], f])
		match str(r[2]):
			"light":
				if a.has(&"shake"):
					light_shakes += 1
					faults.append("%s at %d (light) shook" % [r[1], f])
			"whiff":
				whiffs += 1
				whiff_sounds += int(first >= 0)
				if a.has(&"burst") or a.has(&"shake"):
					whiff_bursts += 1
					faults.append("whiff at %d: a burst or a shake" % f)
		if str(r[1]) in ["hit_light", "hit_big", "blocked", "parry", "clash"] and not cue_of.has(r[1]):
			cue_of[r[1]] = _first_cue(f, 2)
	var cues: Dictionary = {}
	for k: String in cue_of:
		cues[cue_of[k]] = true
	var ok: bool = faults.is_empty() and rows.size() > 0 and whiffs > 0 and cues.size() >= 4 and cue_of.size() >= 4
	return {"ok": ok, "rows": rows.size(), "sound_rows": sound_rows, "distinct_contact_cues": cues.size(), "contact_cues": cue_of,
		"light_shakes": light_shakes, "whiff_sounds": whiff_sounds, "whiffs": whiffs, "whiff_bursts": whiff_bursts,
		"event_to_sound_max_f": worst, "faults": faults.slice(0, 12), "drills": at,
		"summary": "%d rows, %d answered by a sound in 2 frames, %d distinct contact cues, %d light shakes, %d of %d whiffs heard, %d whiff bursts" % [
			rows.size(), sound_rows, cues.size(), light_shakes, whiff_sounds, whiffs, whiff_bursts]}


func _first_sound(f: int, window: int) -> int:
	for r: Array in TLFeel.rows(f, f + window):
		if r[1] == &"sound":
			return int(r[0]) - f
	return -1


func _first_cue(f: int, window: int) -> String:
	for r: Array in TLFeel.rows(f, f + window):
		if r[1] == &"sound":
			return String(r[2])
	return ""
