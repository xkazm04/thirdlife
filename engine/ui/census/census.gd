extends RefCounted
## WP-10-01 (2 Dec 2026): the screen census. Pure and static: `scan(root)` reads what a built 2D screen shows (every
## visible text with its size in window pixels and its rectangle, every button a person can press and whether it takes
## keyboard focus, the focus owner); `judge(scan, view)` turns that into five lists against a window of size `view`.
## Read by ui/census/census_case.gd (selftest ui.census). Nothing here draws, waits or reads pixels.
##
## The rules (plan 10, targets T1 and T2):
##   small        a text whose drawn size is under 16 px at 720 lines (24 at 1080): px < 16 * view.y / 720 - 0.5
##   unfocusable  a visible, enabled button a mouse can press that cannot take keyboard focus (focus_mode not ALL)
##   outside      a text whose rectangle is not inside the window grown by 1 px
##   overlap      two texts, neither an ancestor of the other, whose rectangles share more than a quarter of the smaller
##   no_focus     the screen opened with no control a person acts on holding the focus (a page that holds the focus
##                itself, with nothing to press or type in it, counts as none). WP-10-04: a screen with nothing at all a
##                person acts on (a wait: the dungeon's load card) has nothing to focus and is not counted


## What `root` shows: {texts: [{path, text, px, rect}], buttons: [{path, focusable}], focus: path or "", acts: the number
## of visible controls a person acts on}.
static func scan(root: Node) -> Dictionary:
	var texts: Array = []
	var buttons: Array = []
	var stack: Array = [root]
	var acts: int = 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		var kids: Array = n.get_children()
		kids.reverse()
		stack.append_array(kids)
		if not (n is Control):
			continue
		var c: Control = n as Control
		var t: String = _text_of(c)
		if not t.strip_edges().is_empty():
			var size_key: String = "normal_font_size" if c is RichTextLabel else "font_size"
			var xf: Transform2D = c.get_global_transform()
			var px: float = float(c.get_theme_font_size(size_key)) * xf.get_scale().y
			var r: Rect2 = xf * Rect2(Vector2.ZERO, c.size.max(c.get_minimum_size()))
			texts.append({"path": _path(root, c), "text": t, "px": px, "rect": r})
		if _acts(c):
			acts += 1
		if c is BaseButton and not (c as BaseButton).disabled and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			buttons.append({"path": _path(root, c), "focusable": c.focus_mode == Control.FOCUS_ALL})
	var owner: Control = root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	var focus: String = ""
	if owner != null and _acts(owner) and owner.is_visible_in_tree() and (owner == root or root.is_ancestor_of(owner)):
		focus = _path(root, owner)
	return {"texts": texts, "buttons": buttons, "focus": focus, "acts": acts}


## The five lists for a window of size `view` (each entry a short string: the node's path and, for texts, its words).
static func judge(s: Dictionary, view: Vector2) -> Dictionary:
	var floor_px: float = 16.0 * view.y / 720.0 - 0.5
	var win: Rect2 = Rect2(Vector2.ZERO, view).grow(1.0)
	var small: Array = []
	var outside: Array = []
	var overlap: Array = []
	var unfocusable: Array = []
	var texts: Array = s["texts"]
	for t: Dictionary in texts:
		if float(t["px"]) < floor_px:
			small.append("%s %.1fpx '%s'" % [t["path"], float(t["px"]), _short(str(t["text"]))])
		if not win.encloses(t["rect"] as Rect2):
			outside.append("%s %s '%s'" % [t["path"], _rect_words(t["rect"]), _short(str(t["text"]))])
	for i: int in texts.size():
		for j: int in range(i + 1, texts.size()):
			var a: Dictionary = texts[i]
			var b: Dictionary = texts[j]
			var pa: String = str(a["path"])
			var pb: String = str(b["path"])
			if pa == pb or pb.begins_with(pa + "/") or pa.begins_with(pb + "/"):
				continue
			var ra: Rect2 = a["rect"]
			var rb: Rect2 = b["rect"]
			var smaller: float = minf(ra.get_area(), rb.get_area())
			if smaller > 0.0 and ra.intersection(rb).get_area() > 0.25 * smaller:
				overlap.append("%s x %s '%s' / '%s'" % [pa, pb, _short(str(a["text"])), _short(str(b["text"]))])
	for b: Dictionary in s["buttons"]:
		if not bool(b["focusable"]):
			unfocusable.append(str(b["path"]))
	return {"small": small, "unfocusable": unfocusable, "outside": outside, "overlap": overlap,
		"no_focus": [] if not str(s["focus"]).is_empty() or int(s.get("acts", 1)) == 0 else ["no focus"]}


## The words a person reads on a control (a line edit's text, else its placeholder).
static func _text_of(c: Control) -> String:
	if c is Label:
		return (c as Label).text
	if c is Button:
		return (c as Button).text
	if c is LineEdit:
		return (c as LineEdit).text if not (c as LineEdit).text.is_empty() else (c as LineEdit).placeholder_text
	if c is RichTextLabel:
		return (c as RichTextLabel).get_parsed_text()
	return ""


## A control a person acts on: something to press, type in, slide or pick from.
static func _acts(c: Control) -> bool:
	return c is BaseButton or c is LineEdit or c is TextEdit or c is Range or c is ItemList or c is Tree or c is TabBar


static func _path(root: Node, n: Node) -> String:
	return str(root.get_path_to(n)) if n != root else "."


static func _short(t: String) -> String:
	var one: String = t.replace("\n", " ").strip_edges()
	return one if one.length() <= 40 else one.left(39) + "…"


static func _rect_words(r: Rect2) -> String:
	return "[%d,%d %dx%d]" % [roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)]
