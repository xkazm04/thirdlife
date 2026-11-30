extends "bot_verbs.gd"
## Stair step 4, level 0 is easy by the raiders' clumsiness, never by their absence (scripts/clumsy.gd): at level 0 both
## raiders still use every verb and stop blows (bot_verbs.gd), every raider was clumsy at least once, and the match shows
## every kind: a seen defence fumbled (late), a read block fumbled, a swing from too far. (Step 4 asked each raider for
## both kinds; with the step-5 pilot the Wall's strings start in reach, so per raider it asks one kind, per match all three.)


func _init() -> void:
	level = 0
	hand_profile = "regular"


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var s: Dictionary = ctx.pack_state()
	var bad: Array = []
	var kinds: Dictionary = {}
	for row: Array in s["raider_counts"]:
		var n: int = 0
		for k: String in ["fumbled", "fumbled_read", "swung_early"]:
			n += int(row[2].get(k, 0))
			kinds[k] = int(kinds.get(k, 0)) + int(row[2].get(k, 0))
		if n == 0:
			bad.append("%s was never clumsy" % row[0])
	for k: String in kinds:
		if int(kinds[k]) == 0:
			bad.append("nobody %s" % k)
	r["ok"] = bool(r["ok"]) and bad.is_empty()
	r["summary"] = "clumsy: %s; %s" % ["PASS" if bad.is_empty() else "FAIL " + str(bad), str(r["summary"])]
	return r
