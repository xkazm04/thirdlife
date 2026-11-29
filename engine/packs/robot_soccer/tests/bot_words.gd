extends Node
## Robot soccer's words (lane G-robot): every line the commentator and the robots can say is read through the skin's
## "words" (data/skin.json), and no hockey word is left in any of them (puck, ice, skate, stick, boards, rink, hockey,
## faceoff, goalie). The HUD's verb labels are the robot words (scripts/hud/rules.gd LABEL). Passes with none left.

const HOCKEY: Array = ["puck", "pucks", "ice", "skate", "skates", "skating", "skater", "skaters", "stick", "sticks", "boards", "rink", "hockey", "faceoff", "goalie",
	"backcheck", "forecheck", "buzzer", "one-timer", "blue line", "glove", "gloves", "intermission", "intermissions", "line change", "stickhandling", "blade", "blades"]   # step 5: the playtester's film read "Your backcheck arrives right after the buzzer"

var ctx
var result: Dictionary = {}


func _bot_setup(c) -> void:
	ctx = c


func _bot_tick(_frame: int) -> void:
	if not result.is_empty():
		return
	var Skin = ctx.load_script("scripts/hud/skin.gd")
	var Lines = ctx.load_script("scripts/hud/commentary_lines.gd")
	var Rules = ctx.load_script("scripts/hud/rules.gd")
	var s: Dictionary = Skin.of(ctx)
	var texts: Array = []
	for r: Variant in Skin.bark_rows(ctx, s):
		texts.append(String((r as Array)[4]))
	for row: Array in Lines.LINES:                       # the commentator's builtin rows, as captions.gd shows them
		texts.append(Skin.say(Skin.team_words(String(row[6]), s["team_names"], s["team_plural"])))
	var re := RegEx.create_from_string("(?i)\b(" + "|".join(PackedStringArray(HOCKEY)) + ")\b")
	var left: Array = []
	for t: String in texts:
		if re.search(t) != null:
			left.append(t)
	var labels: Array = (Rules.LABEL as Dictionary).values()
	var bad_labels: Array = labels.filter(func(l: Variant) -> bool: return ["SHOOT", "CROSS-CHECK", "CHECK", "POKE", "DEKE", "SKATE", "SPRINT"].has(String(l)))
	result = {"ok": left.is_empty() and bad_labels.is_empty() and texts.size() > 1500, "summary": "%d lines read, %d with a hockey word left%s; labels %s" % [texts.size(), left.size(), (" first: " + String(left[0])) if not left.is_empty() else "", str(labels)],
		"frames": 1, "metrics": {"left": left.slice(0, 20)}}


func _bot_done() -> bool:
	return not result.is_empty()


func _bot_result() -> Dictionary:
	return result
