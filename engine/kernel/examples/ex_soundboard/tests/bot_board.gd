extends Node
## The board's smoke (selftest sound.board_smoke): presses every key of every page once, at mid strength, starts and
## stops the loops, and checks that every cue of TLAudio.cues() was played or looped once (TLAudio.events).
const STEP := 4
var ctx
var state: Dictionary = {}
var plan: Array = []      # [frame, action]
var done_at: int = -1


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(frame: int) -> void:
	state = ctx.pack_state()
	if frame == 2:
		var pages: int = (int(state["cues"]) + 25) / 26
		var f: int = 6
		for p: int in pages:
			for i: int in 26:
				plan.append([f, StringName("key_%d" % i)])
				f += STEP
			plan.append([f, &"page"])
			f += STEP
		plan.append([f, &"quiet"])
		done_at = f + 10
	for step: Array in plan:
		if int(step[0]) == frame:
			ctx.input.tap(step[1])


func _bot_done() -> bool:
	return done_at > 0 and ctx.frame >= done_at


func _bot_result() -> Dictionary:
	var heard: Dictionary = {}
	for e: Dictionary in TLAudio.events:
		heard[str(e["preset"])] = true
	var missing: PackedStringArray = PackedStringArray()
	for cue: String in TLAudio.cues():
		if not heard.has(cue):
			missing.append(cue)
	return {"ok": missing.is_empty() and int(state.get("loops", -1)) == 0 and int(state.get("presses", 0)) == TLAudio.cues().size(),
		"cues": TLAudio.cues().size(), "presses": int(state.get("presses", 0)), "missing": missing,
		"summary": "%d cues, %d presses, %d never sounded" % [TLAudio.cues().size(), int(state.get("presses", 0)), missing.size()]}
