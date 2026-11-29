extends "drill_bot.gd"
## Stair step 3: a contact's frame timeline, written and held. Runs a drill (drill_bot.gd), records both fighters'
## visible states every frame, and reads off: the attacker's wind-up (frames from his WINDUP's first frame to the
## contact), the hit-stop (frames both stand frozen), the defender's reaction and its length (frames after the hit-stop
## until he can act), the attacker's frames until he can act, and the advantage (defender's minus attacker's). Passes
## when every figure equals data/timelines.json for the drill (the timeline written down) and the contact happened with
## both fighters changed. A changed number is a design change: change timelines.json with it, and say why.
var trace: Array = []                  ## [k, you visible, rival visible, you can act, rival can act]
var want: Dictionary = {}


func _bot_setup(c) -> void:
	super._bot_setup(c)
	var all: Dictionary = ctx.read_json("timelines.json")["drills"]
	want = all.get(drill_id, {})


func _bot_tick(frame: int) -> void:
	super._bot_tick(frame)
	var s: Dictionary = ctx.pack_state()
	var k: int = frame - t0
	if k >= 0 and s["drill"] != "":
		trace.append([k, str(s["you"]["st"]), str(s["rival"]["st"]), _free(s["you"]), _free(s["rival"])])


static func _free(f: Dictionary) -> bool:
	var st: String = str(f["st"])
	return st == "IDLE" or st == "BLOCK" or (st == "RECOVERY" and int(f["t"]) >= int(f["len"]) - 4)


## The timeline from the trace; `att` is "you" or "rival" (index 1 or 2).
func measure() -> Dictionary:
	var att: int = 1 if str(want.get("attacker", "you")) == "you" else 2
	var dfn: int = 3 - att
	var wind_start: int = -1
	var contact: int = -1
	for r: Array in trace:
		if wind_start < 0 and str(r[att]) == "WINDUP":
			wind_start = int(r[0])
		if contact < 0 and str(r[att]) == "HITSTOP" and str(r[dfn]) == "HITSTOP":
			contact = int(r[0])
	if contact < 0:
		return {"contact": false}
	var stop: int = 0
	var i: int = 0
	while i < trace.size() and int(trace[i][0]) < contact:
		i += 1
	while i < trace.size() and str(trace[i][dfn]) == "HITSTOP":
		stop += 1
		i += 1
	var after: int = contact + stop
	var react: String = str(trace[i][dfn]) if i < trace.size() else "?"
	var def_free: int = -1
	var att_free: int = -1
	for j in range(i, trace.size()):
		var r: Array = trace[j]
		if def_free < 0 and bool(r[2 + dfn]):
			def_free = int(r[0]) - after
		if att_free < 0 and bool(r[2 + att]):
			att_free = int(r[0]) - after
	return {"contact": true, "windup": contact - wind_start if wind_start >= 0 else -1, "hitstop": stop, "reaction": react,
		"defender_free": def_free, "attacker_free": att_free, "advantage": def_free - att_free if def_free >= 0 and att_free >= 0 else 999}


func _bot_result() -> Dictionary:
	var base: Dictionary = super._bot_result()
	var m: Dictionary = measure()
	var bad: Array = []
	if want.is_empty():
		bad.append("no timeline written for %s in timelines.json" % drill_id)
	for k: String in want:
		if k == "attacker" or k == "about":
			continue
		var same: bool = m.has(k) and (str(m[k]) == str(want[k]) or ((m[k] is int or m[k] is float) and (want[k] is int or want[k] is float) and float(m[k]) == float(want[k])))
		if not same:
			bad.append("%s %s (written %s)" % [k, str(m.get(k, "?")), str(want[k])])
	var ok: bool = bool(base["ok"]) and bad.is_empty()
	base["ok"] = ok
	base["timeline"] = m
	base["summary"] = "timeline %s: %s; %s" % [drill_id, JSON.stringify(m), "as written" if bad.is_empty() else "DIFFERS: " + ", ".join(bad)]
	return base
