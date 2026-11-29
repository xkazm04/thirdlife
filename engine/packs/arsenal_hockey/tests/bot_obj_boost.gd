extends "support/scene.gd"
## Stair step 2, the boost (scene boost): one speed pickup appears on his line 12-24 m behind him; the human (carrying the
## puck) skates back over it (S: the direction of the moment he pressed it). Held: the boost is his on the frame he crosses it (Boosts[me] "speed"), his top speed passes what
## no unboosted skater reaches (1.3 x 12.65 m/s; the boost is x1.5), a trick is in his hands on the same frame (AbilitySlot, one of the cartridge's four)
## and the HUD plate names it (hud/ability.gd ability_feed, the words the corner plate draws: "F: <TRICK> READY"); then F
## answers within 3 frames (the trick fires, arms or raises the shield).

var Ability = null          # scripts/hud/ability.gd: the words the corner plate draws
var took: int = -1
var slot_at: int = -1
var plate: String = ""
var f_at: int = -1
var f_answer: int = -1
var vmax_after: float = 0.0
var trick: String = ""
var seen: Array = []


func _init() -> void:
	SCENE = "boost"
	END = 600


func act(frame: int, sn: Dictionary) -> void:
	var hi: int = me_i()
	var me: Dictionary = sn["Skaters"][hi]
	var boost: String = String((sn.get("Boosts", []) as Array)[hi]) if hi < (sn.get("Boosts", []) as Array).size() else ""
	if took < 0 and boost != "":
		took = frame
	if slot_at < 0 and int(me["AbilitySlot"]) >= 0:
		slot_at = frame
		var cart: Dictionary = ctx.read_json(String((ctx.read_json("scenes.json") as Dictionary)["scenes"][SCENE]["cartridge"]))
		var abl: Array = cart["game"].get("abilities", [])
		trick = String(abl[int(me["AbilitySlot"])]["kind"])
		if Ability == null:
			Ability = ctx.load_script("scripts/hud/ability.gd")
		plate = String(Ability.ability_feed(me, abl, int(sn["Frame"])).get("text", ""))
	if took > 0:
		vmax_after = maxf(vmax_after, (me["Vel"] as Vector2).length())
	var pk: Array = sn.get("Pickups", [])
	if frame % 60 == 0:
		seen.append("%d:%d@%s me %s boost %s" % [frame, pk.size(), str(pk[0]["Pos"]) if pk.size() > 0 else "-", str(me["Pos"]), str(sn.get("Boosts", []))])
	if took < 0:
		hold_keys("" if pk.is_empty() else "S")         # wait for it to appear, then skate back over it (S keeps its direction)
		aim(Vector2(-41.0, 0.0))
	elif frame < took + 100:
		hold_keys("S")
		aim(Vector2(-41.0, 0.0))
	elif f_at < 0:
		hold_keys("")
		press(&"k_f", "F")
		f_at = frame
	elif frame == f_at + 3:
		release(&"k_f")
	if f_at > 0 and f_answer < 0 and frame > f_at and (bool(me["bAbilityThisFrame"]) or String(me["AbilityArmed"]) != "" or int(me["ShieldFrames"]) > 0):
		f_answer = frame - f_at - 1


func judge() -> Dictionary:
	var ok: bool = done and took > 0 and slot_at == took and plate.begins_with("F: ") and vmax_after > 1.3 * 12.65 and f_answer >= 0 and f_answer <= 3
	return {"ok": ok, "summary": "boost taken at frame %d; a trick (%s) in his hands at frame %d; the plate: '%s'; top speed after %.2f m/s (no skater without a boost passes 12.65 free, 14.55 sprinting); F at %d answered after %d f" % [took, trick, slot_at, plate, vmax_after, f_at, f_answer],
		"seen": seen, "took": took, "trick": trick, "plate": plate, "top_after": vmax_after, "f_answer": f_answer}
