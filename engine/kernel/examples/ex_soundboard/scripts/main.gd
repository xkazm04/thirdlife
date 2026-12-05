extends Node
## The sound board (WP-04-04, night of 5 Dec 2026): every cue of the kernel's sound bank (TLAudio.cues()) on one key, for
## the owner's ear: no builder can hear. A page holds 26 cues on the letters A to Z; Tab turns the page. 1 / 2 / 3 play
## the next cues soft / mid / hard (a cue with tiers picks its takes by it), 0 plays them with no strength. A loop cue
## (marked "loop") starts on its key and stops on the next press; Space stops every loop. A "?" marks a cue whose row says
## `"heard": false` (nobody has kept it yet); "synth" a cue the kernel makes (no file).
const PER_PAGE := 26
const STRENGTHS := {0: -1.0, 1: 0.15, 2: 0.5, 3: 0.9}
var ctx
var hud: TLHud
var names: PackedStringArray = PackedStringArray()
var page: int = 0
var strength: int = 2
var looping: Dictionary = {}     # cue -> true while its loop runs
var last: String = ""
var presses: int = 0


func _pack_setup(c) -> void:
	ctx = c
	names = TLAudio.cues()
	for i: int in PER_PAGE:
		ctx.input.declare(StringName("key_%d" % i), [KEY_A + i])
	ctx.input.declare(&"page", [KEY_TAB])
	ctx.input.declare(&"quiet", [KEY_SPACE])
	for s: int in STRENGTHS:
		ctx.input.declare(StringName("strength_%d" % s), [KEY_0 + s])
	ctx.cameras.add_view(&"play", Vector3(0, 2, 6), Vector3.ZERO, 50.0)
	hud = TLHud.create()
	ctx.root.add_child(hud)
	hud.add_bound(&"left", func() -> String: return _column(0), &"left")
	hud.add_bound(&"right", func() -> String: return _column(1), &"right")
	hud.add_bound(&"head", _head, &"top")
	hud.set_plate(&"head")
	hud.set_plate(&"left")
	hud.set_plate(&"right")


func _pack_start() -> void:
	pass


func _pack_tick(_frame: int) -> void:
	if ctx.input.just_pressed(&"page"):
		page = (page + 1) % pages()
	if ctx.input.just_pressed(&"quiet"):
		for cue: String in looping.keys():
			TLAudio.stop_loop(StringName("board_" + cue), 6)
		looping.clear()
	for s: int in STRENGTHS:
		if ctx.input.just_pressed(StringName("strength_%d" % s)):
			strength = s
	for i: int in PER_PAGE:
		if ctx.input.just_pressed(StringName("key_%d" % i)):
			sound(page * PER_PAGE + i)


func sound(index: int) -> void:
	if index >= names.size():
		return
	var cue: String = names[index]
	presses += 1
	last = cue
	if bool(TLAudio.cue_info(StringName(cue)).get("loop", false)):
		if looping.has(cue):
			TLAudio.stop_loop(StringName("board_" + cue), 6)
			looping.erase(cue)
		else:
			TLAudio.loop(StringName("board_" + cue), StringName(cue))
			looping[cue] = true
		return
	var s: float = float(STRENGTHS[strength])
	TLAudio.play(StringName(cue), null, 0.0, {} if s < 0.0 else {"strength": s})


func pages() -> int:
	return maxi(1, (names.size() + PER_PAGE - 1) / PER_PAGE)


func _head() -> String:
	var tier: String = ["no strength", "soft", "mid", "hard"][strength]
	return "SOUND BOARD   page %d of %d (Tab)   %s (0 / 1 / 2 / 3)   Space: loops off\nlast: %s   ? = not yet heard by you   %d cues" % [
		page + 1, pages(), tier, last if not last.is_empty() else "-", names.size()]


func _column(half: int) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for i: int in range(half * PER_PAGE / 2, (half + 1) * PER_PAGE / 2):
		var index: int = page * PER_PAGE + i
		if index >= names.size():
			break
		var info: Dictionary = TLAudio.cue_info(StringName(names[index]))
		var marks: PackedStringArray = PackedStringArray()
		if not bool(info.get("heard", false)):
			marks.append("?")
		if info.has("synth") and not info.has("takes") and not info.has("tiers"):
			marks.append("synth")
		elif info.is_empty():
			marks.append("tone")
		if info.has("tiers"):
			marks.append("soft/mid/hard")
		if bool(info.get("loop", false)):
			marks.append("loop" + (" ON" if looping.has(names[index]) else ""))
		lines.append("%s  %s  %s" % [char(KEY_A + i), names[index], " ".join(marks)])
	return "\n".join(lines)


func _pack_state() -> Dictionary:
	return {"page": page, "strength": strength, "presses": presses, "last": last, "cues": names.size(), "loops": looping.size()}
