extends "bot_verbs.gd"
## Stair step 4, level 0 is easy by the raiders' clumsiness, never by their absence (scripts/clumsy.gd): at level 0 both
## raiders still use every verb and stop blows (bot_verbs.gd), and their minds both fumbled a defence (late) and swung
## early (from too far) at least once.


func _init() -> void:
	level = 0
	hand_profile = "regular"


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var s: Dictionary = ctx.pack_state()
	var bad: Array = []
	for row: Array in s["raider_counts"]:
		for k: String in ["fumbled", "swung_early"]:
			if int(row[2].get(k, 0)) == 0:
				bad.append("%s never %s" % [row[0], k])
	r["ok"] = bool(r["ok"]) and bad.is_empty()
	r["summary"] = "clumsy: %s; %s" % ["PASS" if bad.is_empty() else "FAIL " + str(bad), str(r["summary"])]
	return r
