extends Node
## WP-04-01: the ledger holds exactly the rows the example's calls made, at their frames, headless too; `answers`,
## `first_answer` and `count` read them. The rows are compared with a literal list, so every run must give the same.

const WANT: Array = [
	[10, &"sound", &"beep", -3.0],
	[12, &"loop", &"res://cores/rink/audio/crowd/CRD_Bed_b_lp3000.ogg", -12.0],
	[14, &"voice", &"res://cores/rink/audio/vo/VO_Commentator_ability_hip_check_01.ogg", -2.0],
	[20, &"shake", &"", 0.1],
	[22, &"shake", &"", 0.05],
	[30, &"burst", &"sparks", 0.5],
	[32, &"squash", &"", 0.2],
	[34, &"trail", &"", 0.2],
	[40, &"stop", &"", 6.0],
	[50, &"word", &"ROUND", 1.0],
	[50, &"hold", &"bump", 3.0],
	[50, &"lens", &"zoom", 0.5],
	[60, &"sound", &"hit_metal", 0.0],
	[60, &"shake", &"", 0.2],
]
var ctx
var result: Dictionary = {}


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	if frame < 72 or not result.is_empty():
		return
	var rows: Array = TLFeel.rows()
	var failed: Array = []
	if rows.size() != WANT.size():
		failed.append("rows %d, want %d" % [rows.size(), WANT.size()])
	for i: int in mini(rows.size(), WANT.size()):
		if not _same(rows[i], WANT[i]):
			failed.append("row %d %s, want %s" % [i, str(rows[i]), str(WANT[i])])
	for c: Array in [[60, 2, "shake=1 sound=1"], [20, 2, "shake=2"], [41, 5, ""], [30, 4, "burst=1 squash=1 trail=1"]]:
		var got: String = _flat(TLFeel.answers(int(c[0]), int(c[1])))
		if got != String(c[2]):
			failed.append("answers(%d, %d) '%s', want '%s'" % [c[0], c[1], got, c[2]])
	if TLFeel.first_answer(55) != 5:
		failed.append("first_answer(55) %d" % TLFeel.first_answer(55))
	if TLFeel.first_answer(41, 8) != -1:
		failed.append("first_answer(41, 8) %d" % TLFeel.first_answer(41, 8))
	if TLFeel.first_answer(50) != 0:
		failed.append("first_answer(50) %d" % TLFeel.first_answer(50))
	if TLFeel.count(&"shake") != 3 or TLFeel.count(&"sound", "beep") != 1 or TLFeel.count(&"sound") != 2:
		failed.append("count shake %d, sound beep %d, sound %d" % [TLFeel.count(&"shake"), TLFeel.count(&"sound", "beep"), TLFeel.count(&"sound")])
	if TLFeel.rows(30, 40).size() != 4:
		failed.append("rows(30, 40) %d" % TLFeel.rows(30, 40).size())
	result = {"ok": failed.is_empty(), "row_count": rows.size(), "failed": failed,
		"channels": TLFeel.CHANNELS.size(), "summary": "%d ledger rows, %d faults" % [rows.size(), failed.size()]}


func _same(got: Array, want: Array) -> bool:
	return got.size() == 4 and int(got[0]) == int(want[0]) and StringName(got[1]) == StringName(want[1]) \
		and StringName(got[2]) == StringName(want[2]) and absf(float(got[3]) - float(want[3])) < 1e-4


func _flat(d: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in d:
		parts.append("%s=%d" % [String(k), int(d[k])])
	parts.sort()
	return " ".join(parts)


func _bot_done() -> bool:
	return not result.is_empty()


func _bot_result() -> Dictionary:
	return result if not result.is_empty() else {"ok": false, "summary": "the bot never read the ledger"}
