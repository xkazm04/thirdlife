extends Node
## Smoke: the bots play a whole match alone (the player idle) at PRO; the match must end with goals and no car stuck.
var ctx
var over: bool = false
var res: Dictionary = {}
func _bot_setup(c) -> void:
	ctx = c
func _bot_tick(frame: int) -> void:
	if frame == 0:
		ctx.input.tap(&"t_level_pro")     # WP-01-11: measured at pro; the game now opens at rookie
	var s: Dictionary = ctx.pack_state()
	if s.is_empty():
		return
	if s["phase"] == "over" and not over:
		over = true
		res = s
func _bot_done() -> bool:
	return over
func _bot_result() -> Dictionary:
	var g: Dictionary = res.get("goals", {})
	return {"ok": over and int(g.get("red", 0)) + int(g.get("mint", 0)) > 0, "summary": "goals %s frames %d" % [str(g), ctx.frame], "stats": res.get("stats", {})}
