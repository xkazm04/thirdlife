extends SceneTree
## Lane H2b (25 Nov): a commentary line with no voice is said as text only, never an error. A game's skin brings its own
## commentator's bank (data/<game>_commentary.json); thirdjam recorded voices for its own 415 lines only, so every line of
## the game's own was `push_error("rink audio: no voice for commentary line ...")` in a window: G1's Arsenal threw it in
## every version (the headless checks never draw a frame, where the booth speaks). Headless:
##   godot --headless --path engine --script res://cores/rink/audio/review/voice_none_case.gd
## The sound part takes three lines on three drawn frames: a voiced one of thirdjam's bank, one with no voice, the voiced one
## again. The line with no voice leaves a "voice_none" row and no "voice" row; both voiced ones are said. Prints
## `VOICENONE ok=true|false <detail>`; the selftest also fails on any ERROR line the run prints.
## WP-04-08 (2 Dec): a voiced line whose words the skin changed (the HUD's record says "line_reworded") is shown, not
## spoken: voiced, the same line reworded, voiced again give "voice", "voice_none", "voice" rows. A skin that turns the
## skate loop off (`begin(cart, {"skate": false})`) hears no carve on a hard turn, while the default does. Prints
## `VOICEREWORDED ok=true|false <detail>`.

const Sound := preload("res://cores/rink/audio/rink_audio.gd")
const CART := "res://packs/hokej/data/hockey.regular.cartridge.json"


func _initialize() -> void:
	var cart: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CART))
	var s := Sound.new()
	var lines: Dictionary = s.voice_table.get("lines", {})
	var voiced: String = String(lines.keys()[0]) if not lines.is_empty() else ""
	var none: String = "harbour.made_up.01"                    # a game's own line: no voice was ever recorded for it
	s.begin(cart)
	s.booth(10, {"line_started": voiced}, 100, [])
	s.booth(110, {"line_started": none}, 200, [])
	s.booth(210, {"line_started": voiced}, 300, [])
	var want: Array = ["10:voice:%s" % voiced, "110:voice_none:%s" % none, "210:voice:%s" % voiced]
	var kinds: Array = _voice_rows(s)
	var ok: bool = voiced != "" and kinds == want
	s.end()
	print("VOICENONE ok=%s rows %s (want %s)" % [str(ok), ", ".join(kinds), ", ".join(want)])
	var ok2: bool = _reworded(cart, voiced)
	quit(0 if ok and ok2 else 1)


func _voice_rows(s: Object) -> Array:
	var kinds: Array = []
	for r: Array in s.rows:
		if String(r[1]) in ["voice", "voice_none"]:
			kinds.append("%d:%s:%s" % [int(r[0]), r[1], r[2]])
	return kinds


## WP-04-08: a reworded line is text only; a skin's `skate: false` silences the carve (and the two skate loops).
func _reworded(cart: Dictionary, voiced: String) -> bool:
	var s: Object = Sound.new()
	s.begin(cart)
	s.booth(10, {"line_started": voiced}, 100, [])
	s.booth(110, {"line_started": voiced, "line_reworded": true}, 200, [])
	s.booth(210, {"line_started": voiced}, 300, [])
	var want: Array = ["10:voice:%s" % voiced, "110:voice_none:%s" % voiced, "210:voice:%s" % voiced]
	var kinds: Array = _voice_rows(s)
	var on_turns: int = _turns(s)
	s.end()
	var q: Object = Sound.new()
	q.begin(cart, {"skate": false})
	var off_turns: int = _turns(q)
	q.end()
	var ok: bool = voiced != "" and kinds == want and on_turns > 0 and off_turns == 0
	print("VOICEREWORDED ok=%s rows %s (want %s); carves on a hard turn: skate on %d (want > 0), skate off %d (want 0)" % [
		str(ok), ", ".join(kinds), ", ".join(want), on_turns, off_turns])
	return ok


## Thirty frames of the human at full speed turning hard: the carve rows the sound recorded.
func _turns(s: Object) -> int:
	for f: int in range(1, 31):
		s.frame({"Frame": f, "Phase": 0, "Score": [0, 0], "Events": [], "HumanIndex": 0,
			"Skaters": [{"Team": 0, "Vel": Vector2(9.0, 0.0), "YawRate": 4.0}]})
	var n: int = 0
	for r: Array in s.rows:
		if String(r[1]) == "skate_turn":
			n += 1
	return n
