extends RefCounted
## Kernel 1.41 polish: the broadcast kit's rows and fits (tl_hud_broadcast.gd holds the state and the layout): the
## controls' rows checked and resolved from the live bindings, the strip fitted (never a key left out silently), the
## status column's width. Static functions; loaded by path; no class_name.

const FITS := [[14.0, 14.0, 28.0], [8.0, 8.0, 22.0]]   # strip: [cap padding, gap, cap min]: as drawn, then tight


## set_controls' rows (and its strip_rows) checked: [[actions, is_list, word]], or null after an error.
static func parse_rows(rows: Array, input, who: String) -> Variant:
	var keep: Array = []
	for r: Variant in rows:
		if not (r is Array) or (r as Array).size() != 2 or not ((r as Array)[1] is String):
			push_error("TLHud.%s: a row is [action or [actions], word]: %s" % [who, str(r)])
			return null
		var list: bool = (r as Array)[0] is Array
		var names: Array[StringName] = []
		for a: Variant in ((r as Array)[0] as Array if list else [(r as Array)[0]]):
			if not (a is StringName or a is String) or (input != null and not input.declared().has(String(a))):
				push_error("TLHud.%s: '%s' is not a declared action (ctx.input.declare)" % [who, str(a)])
				return null
			names.append(StringName(a))
		keep.append([names, list, str((r as Array)[1])])
	return keep


## Key names in their compact standard form (polish item 9): the four arrow keys of one row read "ARROWS" (the house
## faces have no arrow glyphs), Escape reads "Esc"; "W A S D" stays.
static func _compact(caps: PackedStringArray, is_list: bool) -> String:
	if is_list and caps.size() == 4 and caps.has("Left") and caps.has("Right") and caps.has("Up") and caps.has("Down"):
		return "ARROWS"
	var out := PackedStringArray()
	for c: String in caps:
		out.append({"Escape": "Esc"}.get(c, c))
	return (" " if is_list else " / ").join(out)


## Parsed rows as a person reads them now, [[cap, word]] (TLHud.controls).
static func resolve_rows(parsed: Array, input) -> Array:
	var out: Array = []
	for r: Array in parsed:
		var caps: PackedStringArray = PackedStringArray()
		for a: StringName in (r[0] as Array):
			var c: PackedStringArray = input.caps_of(a) if input != null else PackedStringArray()
			if bool(r[1]):
				if not c.is_empty():
					caps.append(c[0])
			else:
				caps.append_array(c)
		if not caps.is_empty():
			out.append([_compact(caps, bool(r[1])), str(r[2])])
	return out


## The strip's rows: one line as drawn, one line tight, then two and three lines tight in `max_w`, then two and three
## lines up to `room` (the status column); a row is left out only after that, and is listed in "dropped". Esc (the
## dungeon's row) is a fixed first cap that never drops (QA K1). Items: [cap, word, cap_w, word_w, x, line].
static func strip_fit(bc, rows: Array, max_w: float, room: float = 0.0) -> Dictionary:
	var order: Array = []
	for r: Array in rows:
		if str(r[0]).to_upper() == "ESC":
			order.push_front(r)
		else:
			order.append(r)
	var tries: Array = [[1, FITS[0], max_w], [1, FITS[1], max_w], [2, FITS[1], max_w], [3, FITS[1], max_w]]
	if room > max_w:
		tries += [[2, FITS[1], room], [3, FITS[1], room]]
	var last: Dictionary = {}
	for t: Array in tries:
		last = _fit_try(bc, order, int(t[0]), t[1], float(t[2]))
		if (last["dropped"] as Array).is_empty():
			return last
	return last


static func _fit_try(bc, rows: Array, lines: int, f: Array, w_max: float) -> Dictionary:
	var items: Array = []
	var line := 0
	var x := 8.0
	var widest := 0.0
	var dropped: Array = []
	for r: Array in rows:
		var cap := str(r[0]).to_upper()
		var cw: float = maxf(float(f[2]), bc._measure(cap, "cap").x + float(f[0]))
		var ww: float = bc._measure(str(r[1]), "word").x + 2.0          # QA K2: a fixed gap after the drawn word
		var fixed: bool = cap == "ESC"
		var add: float = (float(f[1]) if x > 8.0 else 0.0) + cw + 6.0 + ww
		if x + add + 8.0 > w_max and x > 8.0 and line + 1 < lines:
			line += 1
			x = 8.0
			add = cw + 6.0 + ww
		if x + add + 8.0 > w_max and not fixed:
			dropped.append([str(r[0]), str(r[1])])
			continue
		items.append([cap, str(r[1]), cw, ww, x + (float(f[1]) if x > 8.0 else 0.0), line])
		x += add
		widest = maxf(widest, x)
	return {"items": items, "w": widest + 8.0, "lines": line + 1, "dropped": dropped}


## One width for the status column: the widest row's label whole, its bar and its value, 168 to 320.
static func status_width(bc) -> float:
	var need := 0.0
	for id: String in bc.status:
		var r: Dictionary = bc.status[id]
		var n: float = 8.0 + bc._measure(r["label"], "status_label").x + 8.0 + bc._digits_width(r["value"], "status_value") + 8.0
		if r.has("frac"):
			n += 56.0 + 8.0
		need = maxf(need, n)
	return clampf(ceilf(need), 168.0, 320.0)                # STATUS_SIZE.x, STATUS_MAX_W of the kit
