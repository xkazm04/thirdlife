extends "support/pilot.gd"
## Stair step 4, the bots use every verb: a regular hand at level 1 for a whole match; both raiders and your mate must
## each have used light, heavy and bash and stopped a blow (a block or a parry), and the raiders' minds must have chosen
## each defence they own. The result lists every raider's counts and choices (scripts/brain.gd choices).
const VERBS: Array = ["light", "heavy", "bash"]


func _init() -> void:
	level = 1
	hand_profile = "regular"


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var s: Dictionary = ctx.pack_state()
	var bad: Array = []
	var rows: Array = s["raider_counts"].duplicate(true)
	rows.append(["mate", s["mate_counts"], {}])
	for row: Array in rows:
		var c: Dictionary = row[1]
		for v: String in VERBS:
			if int(c.get(v, 0)) == 0:
				bad.append("%s never used %s" % [row[0], v])
		if int(c.get("blocks", 0)) + int(c.get("parries", 0)) == 0:
			bad.append("%s never stopped a blow" % row[0])
	r["ok"] = bool(r["ok"]) and bad.is_empty()
	r["summary"] = "verbs: %s; raiders %s; mate %s" % ["PASS" if bad.is_empty() else "FAIL " + str(bad), str(s["raider_counts"]), str(s["mate_counts"])]
	return r
