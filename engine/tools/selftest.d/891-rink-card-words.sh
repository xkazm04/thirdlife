# WP-10-03 (2 Dec 2026): the hockey family's cards say only true things. In the template and its three copies
# (engine/templates/rink_game, packs/hokej, arsenal_hockey, robot_soccer) the title, HOME, pause and end cards are painted
# headless onto a recording stand-in layer (an object with measure, text, box, image, nine that keeps every string; kit.gd
# loads no pictures when the layer has no image_of). Per copy, one verdict:
#   rink.card_words.<copy>  no string names a pad button or the dead rows: none matches "/ A", "/ B" (as words), "/ START", "/ VIEW",
#                           "OR A," or "kept for the next time" (no file under engine/ reads a joypad; the frame passes a
#                           paused pack arrows, Enter, Esc and a click); every row of PauseCard.ITEMS is enabled; on HOME
#                           Enter and a click both return "play"; Front.new(kit, "rookie") lights chip 0; the copy's
#                           screen.gd opens a person's HOME at rookie ("rookie" if ctx.can_pause()). The default itself
#                           needs a drawn frame in the exe and is looked at in a window, not here.
# The plan's word "START" is narrowed to "/ START": the title's footer says START as the action of Enter and a click.
rc_copies="template:templates/rink_game hokej:packs/hokej arsenal_hockey:packs/arsenal_hockey robot_soccer:packs/robot_soccer"
rc_wanted=0
for rc_c in $rc_copies; do if [ -z "$FILTER" ] || [[ "rink.card_words.${rc_c%%:*}" == *"$FILTER"* ]]; then rc_wanted=1; fi; done
if [ "$rc_wanted" = 1 ]; then
  rc_g="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  rc_e="$(cd "$HERE/.." && pwd)"
  rc_o="$OUT/rink_card_words"; rm -rf "$rc_o"; mkdir -p "$rc_o"
  if command -v cygpath >/dev/null 2>&1; then rc_e="$(cygpath -m "$rc_e")"; rc_o="$(cygpath -m "$rc_o")"; fi
  cat > "$rc_o/card_words.gd" <<'GDSCRIPT'
extends SceneTree
# One line a copy: CARDWORDS <copy> ok=true|false <detail>, then CARDWORDS DONE.

const COPIES := [["template", "res://templates/rink_game"], ["hokej", "res://packs/hokej"],
	["arsenal_hockey", "res://packs/arsenal_hockey"], ["robot_soccer", "res://packs/robot_soccer"]]
const BAD := ["/ A($|[^A-Z])", "/ B($|[^A-Z])", "/ START", "/ VIEW", "OR A,", "kept for the next time"]   # no backslash: a heredoc may eat it


class Rec:
	extends RefCounted
	var said: PackedStringArray = []
	func measure(s, _pt = 0, _face = "", _tr = 0) -> Vector2:
		return Vector2(float(str(s).length()) * 10.0, 20.0)
	func text(at, s, _pt = 0, _c = Color.WHITE, _o = {}) -> Rect2:
		said.append(str(s))
		return Rect2(at, Vector2(float(str(s).length()) * 10.0, 20.0))
	func box(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null) -> void:
		pass
	func image(_a = null, _b = null) -> void:
		pass
	func nine(_a = null, _b = null, _c = null, _d = null) -> void:
		pass


class Owner:
	extends RefCounted
	var lay


func _initialize() -> void:
	for c: Array in COPIES:
		print("CARDWORDS %s %s" % [c[0], _copy(String(c[1]))])
	print("CARDWORDS DONE")
	quit(0)


func _copy(dir: String) -> String:
	var hud: String = dir + "/scripts/hud/"
	var Kit: GDScript = load(hud + "kit.gd")
	var Front: GDScript = load(hud + "front.gd")
	var Pause: GDScript = load(hud + "pausecard.gd")
	var Flow: GDScript = load(hud + "flow.gd")
	if Kit == null or Front == null or Pause == null or Flow == null:
		return "ok=false a card script does not load"
	var lay := Rec.new()
	var kit = Kit.new(lay)
	var wrong: PackedStringArray = []
	var front = Front.new(kit, "pro", {})
	front.paint(lay, 1920.0, 1080.0)                      # the title
	front.screen_ = "home"
	front.paint(lay, 1920.0, 1080.0)                      # HOME
	var card = Pause.new(kit)
	card.open()
	card.paint(lay, 1920.0, 1080.0, 1, "PRO")            # the pause card
	card.screen_ = "leave"
	card.paint(lay, 1920.0, 1080.0, 1, "PRO")
	var own := Owner.new()
	own.lay = lay
	var flow = Flow.new(own, {})
	flow._end_card("win", 3, 1, 0, 1920.0, 1080.0)       # the end card
	for s: String in lay.said:
		for b: String in BAD:
			var re := RegEx.create_from_string(b)
			if re.search(s) != null:
				wrong.append("'%s' says /%s/" % [s.replace("\n", " "), b])
	for row: Array in Pause.ITEMS:
		if not bool(row[1]):
			wrong.append("the pause row %s is disabled" % row[0])
	var f2 = Front.new(kit, "pro", {})
	f2.screen_ = "home"
	var by_enter: String = f2.keys(PackedStringArray(["enter"]))
	f2.screen_ = "home"
	var by_click: String = f2.keys(PackedStringArray(["click"]))
	if by_enter != "play" or by_click != "play":
		wrong.append("HOME: enter -> '%s', click -> '%s' (want play, play)" % [by_enter, by_click])
	var f3 = Front.new(kit, "rookie", {})
	if int(f3.level) != 0:
		wrong.append("Front.new(kit, rookie) lights chip %d" % int(f3.level))
	if not FileAccess.get_file_as_string(hud + "screen.gd").contains("\"rookie\" if ctx.can_pause()"):
		wrong.append("screen.gd does not open a person's HOME at rookie")
	return ("ok=true %d strings painted" % lay.said.size()) if wrong.is_empty() else ("ok=false %d wrong: %s" % [wrong.size(), "; ".join(wrong)])
GDSCRIPT
  rc_out="$(MSYS_NO_PATHCONV=1 timeout 180 "$rc_g" --headless --path "$rc_e" --script "$rc_o/card_words.gd" 2>&1 | tr -d '\015')"
  for rc_c in $rc_copies; do
    rc_n="rink.card_words.${rc_c%%:*}"
    if [ -n "$FILTER" ] && [[ "$rc_n" != *"$FILTER"* ]]; then continue; fi
    rc_l="$(echo "$rc_out" | grep -a -m1 "^CARDWORDS ${rc_c%%:*} ")"
    rc_why=""
    if [ -z "$rc_l" ]; then rc_why="no CARDWORDS ${rc_c%%:*} line (the run stopped: $(echo "$rc_out" | grep -a -m1 'ERROR' | cut -c1-200))"
    elif [[ "$rc_l" != "CARDWORDS ${rc_c%%:*} ok=true"* ]]; then rc_why="${rc_l#CARDWORDS }"
    elif ! echo "$rc_out" | grep -aq '^CARDWORDS DONE'; then rc_why="no CARDWORDS DONE: the run stopped"
    elif echo "$rc_out" | grep -aq 'SCRIPT ERROR'; then rc_why="script error: $(echo "$rc_out" | grep -a -m1 'SCRIPT ERROR')"
    fi
    verdict "$rc_n" "$rc_why" "$(echo "$rc_l" | sed 's/^CARDWORDS [^ ]* ok=true //')"
  done
fi
