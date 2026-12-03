extends RefCounted
## WP-08-05 (night of 2-3 Dec 2026): what a course stamp does, read out before it is placed. A stamp's rules run in
## the Home it is placed in (teleports, launches, messages, triggers), so while a stamp with rules is current the stamp
## tool shows a side card (rules_tool_card.gd's, the Rules tool's look) titled "What this course does": each rule as a
## sentence (rules_check.gd `describe`, the zones by their names), the first LINES of them and "+N more". For every
## stamp with rules, your own, a starter or one received. Static; no class_name.

const Check := preload("res://kernel/world/build/rules_check.gd")
const TITLE := "What this course does"
const LINES := 8


## The card for stamp `d` ({"title", "lines", "keys"}), or {} when it has no rules.
static func card_of(d: Dictionary) -> Dictionary:
	var rules: Array = d.get("rules", [])
	if rules.is_empty():
		return {}
	var names := {}
	for z: Variant in d.get("zones", []):
		if z is Dictionary and (z as Dictionary).has("name") and (z as Dictionary).has("id"):
			names[int(z.id)] = str(z.name)
	var lines := []
	for r: Variant in rules.slice(0, LINES):
		lines.append(Check.describe(r, names) if r is Dictionary else "?")
	if rules.size() > LINES:
		lines.append("+%d more" % (rules.size() - LINES))
	return {"title": TITLE, "lines": lines, "keys": "%d zones, %d rules run in your Home once placed; one undo takes the stamp back" % [
		(d.get("zones", []) as Array).size(), rules.size()]}
