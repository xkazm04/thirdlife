extends RefCounted
## V0 + V1 lint. Works on text only: no pack code is loaded or run. Comments and string contents are blanked before
## matching (positions are preserved, so every finding has a file and a line).
## No global class names are used here (see manifest.gd).

const Manifest: GDScript = preload("res://kernel/runner/manifest.gd")
const LintBase: GDScript = preload("res://kernel/runner/lint_base.gd")    # E3g: a pack's `base` lines are not its own
const Tables: GDScript = preload("res://kernel/runner/lint_tables.gd")    # WP-06-08: the fence, bypass and capability tables
const MAX_SCRIPT_LINES: int = 600
const MAX_PACK_LINES: int = 6000
const MAX_DATA_BYTES: int = 2 * 1024 * 1024
const TOP_LEVEL: Array = ["pack.json", "scripts", "data", "gen", "assets", "tests", "examples", "preview"]
## Files allowed at the pack root. item.json is the sharing card (docs/SHARING.md); preview/ holds its pictures.
const ROOT_FILES: Array = ["pack.json", "README.md", "item.json"]
const SCRIPT_DIRS: Array = ["scripts", "gen", "tests", "examples"]
const LOAD_PREFIXES: Array = ["res://kits/", "res://rigs/", "res://style/", "res://kernel/api/"]

## N4: every file of a pack is classed, wherever it sits. The same table gives a shared item its tier
## (kernel/share/item.gd): only inert files make a `data` item.
##   script  .gd: read by the fence, in any directory
##   inert   cannot carry code the engine would run: JSON, text, raster pictures
##   ignored written by the engine or the version tool beside real files; never part of a pack's content
##   other   everything else (scenes, resources, shaders, libraries, archives, unknown types): the fence cannot read
##           it and the engine may execute it, so a pack may not hold it
const INERT_EXT: Array = ["json", "md", "txt", "png", "jpg", "jpeg", "webp"]
const IGNORED_NAMES: Array = [".gitkeep", ".gdignore"]
const IGNORED_EXT: Array = ["uid", "import"]


## Blanks comments and string contents; same length as the input, newlines kept.
static func strip(src: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	var n: int = src.length()
	var i: int = 0
	var run_start: int = 0
	while i < n:
		var c: String = src[i]
		if c == "#":
			out.append(src.substr(run_start, i - run_start))
			var e: int = src.find("\n", i)
			if e < 0:
				e = n
			out.append(" ".repeat(e - i))
			i = e
			run_start = i
		elif c == "\"" or c == "'":
			var q: String = c
			if i + 2 < n and src[i + 1] == c and src[i + 2] == c:
				q = c + c + c
			out.append(src.substr(run_start, i - run_start))
			out.append(q)
			i += q.length()
			var body: PackedStringArray = PackedStringArray()
			var closed: bool = false
			while i < n:
				var d: String = src[i]
				if d == "\\" and i + 1 < n:
					body.append(" \n" if src[i + 1] == "\n" else "  ")
					i += 2
				elif d == c and (q.length() == 1 or (i + 2 < n and src[i + 1] == c and src[i + 2] == c)):
					closed = true
					break
				elif d == "\n":
					if q.length() == 1:
						break
					body.append("\n")
					i += 1
				else:
					body.append(" ")
					i += 1
			out.append("".join(body))
			if closed:
				out.append(q)
				i += q.length()
			run_start = i
		else:
			i += 1
	out.append(src.substr(run_start, n - run_start))
	return "".join(out)


static func _line_starts(text: String) -> PackedInt32Array:
	var starts: PackedInt32Array = PackedInt32Array([0])
	var at: int = text.find("\n")
	while at >= 0:
		starts.append(at + 1)
		at = text.find("\n", at + 1)
	return starts


static func _line_at(starts: PackedInt32Array, pos: int) -> int:
	return starts.bsearch(pos, false)


static func _list_files(dir: String, rel: String, out: Array) -> void:
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return
	var names: Array = Array(d.get_files())
	names.sort()
	for f: String in names:
		out.append(rel + f)
	var dirs: Array = Array(d.get_directories())
	dirs.sort()
	for s: String in dirs:
		_list_files(dir + "/" + s, rel + s + "/", out)


static func _code_lines(code: String) -> int:
	var count: int = 0
	for line: String in code.split("\n"):
		if not line.strip_edges().is_empty():
			count += 1
	return count


## Returns {manifest, checks[], errors[], composability}. Never throws; a missing pack.json is a schema error.
static func run(pack_dir: String) -> Dictionary:
	var errors: Array = []
	var checks: Array = []
	var mres: Dictionary = Manifest.read(pack_dir)
	var m: Dictionary = mres["manifest"]
	errors.append_array(mres["errors"])
	checks.append({"id": "lint.schema", "ok": mres["ok"], "detail": _detail(mres["errors"], "manifest matches tl.pack/0.1")})

	# ---- layout
	var lay: Array = []
	var top: DirAccess = DirAccess.open(pack_dir)
	if top != null:
		for f: String in top.get_files():
			# README.md: what the pack shows, for the next author (WP4 brief: every seed carries one)
			if not ROOT_FILES.has(f) and not f.begins_with("."):
				lay.append({"kind": "layout", "file": f, "message": "unexpected file at the pack root (allowed: pack.json, README.md, item.json and the directories %s)" % ", ".join(PackedStringArray(TOP_LEVEL.slice(1)))})
		for s: String in top.get_directories():
			if not TOP_LEVEL.has(s) and not s.begins_with("."):
				lay.append({"kind": "layout", "file": s + "/", "message": "unexpected directory at the pack root"})
	for need: String in ["scripts", "tests"]:
		if not DirAccess.dir_exists_absolute(pack_dir + "/" + need):
			lay.append({"kind": "layout", "file": need + "/", "message": "required directory is missing"})
	var refs: Array = []
	if typeof(m.get("entry")) == TYPE_STRING:
		refs.append(["entry", m["entry"]])
	for key: String in ["assets", "tests"]:
		if typeof(m.get(key)) == TYPE_ARRAY:
			for p: Variant in m[key]:
				if typeof(p) == TYPE_STRING:
					refs.append([key, p])
	# a slider's file must be there (optional field `params`, PACK.md amendments of 2026-11-11)
	if typeof(m.get("params")) == TYPE_ARRAY:
		for p: Variant in m["params"]:
			if typeof(p) == TYPE_DICTIONARY and typeof((p as Dictionary).get("file")) == TYPE_STRING:
				refs.append(["params", p["file"]])
	for r: Array in refs:
		if str(r[1]).contains("..") or not FileAccess.file_exists(pack_dir + "/" + str(r[1])):
			lay.append({"kind": "layout", "file": str(r[1]), "message": "listed in '%s' but the file does not exist" % str(r[0])})
	var data_files: Array = []
	_list_files(pack_dir + "/data", "data/", data_files)
	var kit_kinds: Dictionary = {}          # N5a: kit part kind -> how many times the pack uses it (layouts and TLKit.build)
	var data_bytes: int = 0
	for f: String in data_files:
		if f.get_file().begins_with("."):
			continue
		if f.get_extension() != "json":
			lay.append({"kind": "layout", "file": f, "message": "data/ holds JSON only"})
			continue
		var text: String = FileAccess.get_file_as_string(pack_dir + "/" + f)
		data_bytes += text.to_utf8_buffer().size()
		var j: JSON = JSON.new()
		if j.parse(text) != OK:
			lay.append({"kind": "layout", "file": f, "line": j.get_error_line() + 1, "message": "not valid JSON: " + j.get_error_message()})
		elif typeof(j.data) == TYPE_DICTIONARY and str((j.data as Dictionary).get("schema", "")).begins_with("tl.layout/"):
			_count_kinds(j.data, kit_kinds)       # N5a: the kit parts a layout places
	var gd_files: Array = []
	for sd: String in SCRIPT_DIRS:
		var found: Array = []
		_list_files(pack_dir + "/" + sd, sd + "/", found)
		for f: String in found:
			if f.get_extension() == "gd":
				gd_files.append(f)
			elif sd != "examples" and f.get_extension() != "uid" and not f.get_file().begins_with("."):
				lay.append({"kind": "layout", "file": f, "message": "%s/ holds GDScript only" % sd})
	# N4: every file of the pack, hidden ones too. A script outside the four script directories (assets/, data/,
	# preview/, a dot directory, the root) is read by the fence like any other; a file that is neither a script
	# nor inert is refused, because the engine could run it and this check cannot read it.
	var reach: Array = []
	var all_files: Array = []
	list_all(pack_dir, "", all_files)
	for f: String in all_files:
		var cls: String = file_class(f)
		if cls == "script":
			if not gd_files.has(f):
				gd_files.append(f)
		elif cls == "other":
			reach.append({"kind": "fence", "file": f, "message": "a file of this type can carry code and lint cannot read it (a pack holds .gd scripts, and inert files: %s)" % ", ".join(PackedStringArray(INERT_EXT))})
	var base: Dictionary = LintBase.resolve(m, lay)      # E3g: the declared base must be one of the engine's
	errors.append_array(lay)
	checks.append({"id": "lint.layout", "ok": lay.is_empty(), "detail": _detail(lay, "%d scripts, %d data files" % [gd_files.size(), data_files.size()])})

	# ---- per-file text checks
	var fence: Array = reach
	var node_re: RegEx = RegEx.create_from_string(Tables.NODE_PATH_CALLS)
	var caps_err: Array = []
	var size_err: Array = []
	var bypasses: Array = []
	var lines: Dictionary = {"scripts": 0, "gen": 0, "tests": 0}
	var kit_parts_added: int = 0
	var total_lines: int = 0; var test_lines: int = 0; var own_lines: int = 0    # 21 Nov: tests/ has its own cap; E3g: own lines
	var declared: Array = m.get("capabilities", []) if typeof(m.get("capabilities")) == TYPE_ARRAY else []
	var fence_re: Array = []
	for f: Array in Tables.FENCE:
		fence_re.append(RegEx.create_from_string(f[0]))
	var bypass_all: Array = Tables.BYPASS.duplicate()
	bypass_all.append_array(Tables.BYPASS_STYLE)
	var geometry_from: int = bypass_all.size()       # rows from here up to geometry_to are skipped under gen/
	bypass_all.append_array(Tables.BYPASS_GEOMETRY)
	var geometry_to: int = bypass_all.size()
	if declared.has("rules"):
		bypass_all.append_array(Tables.BYPASS_RULES)
	var bypass_re: Array = []
	for b: Array in bypass_all:
		bypass_re.append(RegEx.create_from_string(b[0]))
	var cap_re: Dictionary = {}
	for cap: String in Tables.CAPABILITY_USE.keys():
		cap_re[cap] = RegEx.create_from_string(Tables.CAPABILITY_USE[cap])
	var rng_new_re: RegEx = RegEx.create_from_string("\\bRandomNumberGenerator\\s*\\.\\s*new\\s*\\(")
	var rng_seeded_re: RegEx = RegEx.create_from_string("\\.\\s*(seed|state)\\s*=(?!=)")
	var load_re: RegEx = RegEx.create_from_string("(?<![\\w])(load|preload)\\s*\\(\\s*")
	# N5a: figures, never findings. A pack that reads world coordinates breaks when it is not simulated at its own
	# origin (kernel/world/BENCH.md, test 5); the count tells the Foreman how far a pack is from being movable.
	var world_re: RegEx = RegEx.create_from_string("(?<![\\w])(global_position|global_transform|to_global\\s*\\(|look_at\\s*\\()")
	var kit_build_re: RegEx = RegEx.create_from_string("TLKit\\s*\\.\\s*build\\s*\\(\\s*\"([a-z0-9_]+)\"")
	var kit_call_re: RegEx = RegEx.create_from_string("TLKit\\s*\\.\\s*build\\s*\\(")
	var world_uses: Dictionary = {"global_position": 0, "global_transform": 0, "to_global": 0, "look_at": 0}
	var kit_build_calls: int = 0
	var says_keys: bool = false; var says_levels: bool = false     # PACK.md amendment of 2026-12-07 (a game, outside tests/)
	var levels_re: RegEx = RegEx.create_from_string("\\.\\s*offer_levels\\s*\\(")
	var geo_re: RegEx = RegEx.create_from_string(Tables.GEOMETRY_RE)
	var pack_res: String = ProjectSettings.localize_path(pack_dir)
	for rel: String in gd_files:
		var src: String = FileAccess.get_file_as_string(pack_dir + "/" + rel).replace("\r\n", "\n")
		var code: String = strip(src).replace("\\\n", " \n")    # N4: a line continuation is white space to the patterns
		var starts: PackedInt32Array = _line_starts(code)
		var nlines: int = starts.size() - (1 if src.ends_with("\n") else 0)
		var top_dir: String = rel.get_slice("/", 0)
		if lines.has(top_dir):
			lines[top_dir] = int(lines[top_dir]) + _code_lines(code)
		total_lines += nlines; test_lines += nlines if top_dir == "tests" else 0
		own_lines += 0 if top_dir == "tests" else LintBase.own_lines(src, base, rel, nlines)
		if nlines > MAX_SCRIPT_LINES:
			size_err.append({"kind": "size", "file": rel, "line": MAX_SCRIPT_LINES + 1, "message": "%d lines; one script may have at most %d" % [nlines, MAX_SCRIPT_LINES]})
		for k: int in fence_re.size():
			for hit: RegExMatch in (fence_re[k] as RegEx).search_all(code):
				var hint: String = Tables.FENCE[k][2]
				fence.append({"kind": "fence", "file": rel, "line": _line_at(starts, hit.get_start()),
					"message": "'%s' is outside the fence%s" % [Tables.FENCE[k][1], "" if hint.is_empty() else ": " + hint]})
		if not rng_seeded_re.search(code):    # WP-06-08: a generator nobody seeds draws from the clock
			for hit: RegExMatch in rng_new_re.search_all(code):
				fence.append({"kind": "fence", "file": rel, "line": _line_at(starts, hit.get_start()),
					"message": "a RandomNumberGenerator that is never seeded draws from the clock: set its seed from ctx.seed in this file, or use ctx.rng"})
		for hit: RegExMatch in load_re.search_all(code):
			var problem: String = _load_problem(src, code, hit.get_end(), pack_res, hit.get_string(1))
			if not problem.is_empty():
				fence.append({"kind": "fence", "file": rel, "line": _line_at(starts, hit.get_start()),
					"message": "%s( %s" % [hit.get_string(1), problem]})
		for hit: RegExMatch in node_re.search_all(code):
			var node_problem: String = _node_path_problem(src, code, hit.get_end(), hit.get_string().begins_with("$"))
			if not node_problem.is_empty():
				fence.append({"kind": "fence", "file": rel, "line": _line_at(starts, hit.get_start()),
					"message": "node path %s (N4)" % node_problem})
		for k: int in bypass_re.size():
			if top_dir == "gen" and k >= geometry_from and k < geometry_to:
				continue      # geometry built in a generator is the `kit_parts_added` figure, not also a bypass
			for hit: RegExMatch in (bypass_re[k] as RegEx).search_all(code):
				var pos: int = hit.get_start()
				while pos < code.length() and (code[pos] == " " or code[pos] == "\t" or code[pos] == "\n"):
					pos += 1
				var label: String = bypass_all[k][2]
				if (bypass_all[k] as Array).size() > 3 and str(bypass_all[k][3]) == "match":
					label = hit.get_string().replace(" ", "").replace("\t", "").replace("\n", "") + ")"
				bypasses.append({"primitive": bypass_all[k][1], "file": rel, "line": _line_at(starts, pos), "pattern": label})
		for cap: String in cap_re.keys():
			if declared.has(cap):
				continue
			var hit: RegExMatch = (cap_re[cap] as RegEx).search(code)
			if hit != null:
				caps_err.append({"kind": "capability", "file": rel, "line": _line_at(starts, hit.get_start()),
					"message": "uses '%s' but the manifest does not declare the capability '%s'" % [hit.get_string().strip_edges(), cap]})
		if top_dir == "gen" and geo_re.search(code) != null:
			kit_parts_added += 1
		for hit: RegExMatch in world_re.search_all(code):
			var wk: String = hit.get_string(1).replace("(", "").strip_edges()
			world_uses[wk] = int(world_uses[wk]) + 1
		kit_build_calls += kit_call_re.search_all(code).size()
		if top_dir != "tests":
			says_keys = says_keys or _hud_controls_call(code)
			says_levels = says_levels or levels_re.search(code) != null
		for hit: RegExMatch in kit_build_re.search_all(src):      # the kind is a string literal: read it from the source text
			kit_kinds[hit.get_string(1)] = int(kit_kinds.get(hit.get_string(1), 0)) + 1
	size_err.append_array(LintBase.size_errors(own_lines, total_lines - test_lines, test_lines, base, MAX_PACK_LINES))
	if data_bytes > MAX_DATA_BYTES:
		size_err.append({"kind": "size", "file": "data/", "message": "%d bytes in data/; at most %d" % [data_bytes, MAX_DATA_BYTES]})
	errors.append_array(fence)
	errors.append_array(caps_err)
	errors.append_array(size_err)
	checks.append({"id": "lint.fence", "ok": fence.is_empty(), "detail": _detail(fence, "no fenced pattern in %d scripts" % gd_files.size())})
	checks.append({"id": "lint.capabilities", "ok": caps_err.is_empty(), "detail": _detail(caps_err, "every kernel capability used is declared")})
	checks.append({"id": "lint.size", "ok": size_err.is_empty(), "detail": _detail(size_err, "%d lines of GDScript%s, %d bytes of data" % [total_lines, LintBase.detail(own_lines, base), data_bytes])})
	if str(m.get("id", "")).begins_with(Tables.GAME_PREFIX):
		var game_err: Array = _game_says(str(m["id"]), says_keys, says_levels, checks)
		errors.append_array(game_err)
	return {"manifest": m, "checks": checks, "errors": errors,
		"composability": {"gdscript_lines": lines, "kit_parts_added": kit_parts_added, "bypasses": bypasses,
			"kit_parts_used": _sum(kit_kinds), "kit_kinds_used": _sorted_keys(kit_kinds), "kit_build_calls": kit_build_calls,
			"world_coordinates": _sum(world_uses), "world_coordinates_by": world_uses}}


## N5a. Every object of a layout that names a kit part (`"kind": "<part>"`), counted by kind.
static func _count_kinds(v: Variant, into: Dictionary) -> void:
	if typeof(v) == TYPE_DICTIONARY:
		var d: Dictionary = v
		if typeof(d.get("kind")) == TYPE_STRING:
			into[str(d["kind"])] = int(into.get(str(d["kind"]), 0)) + 1
		for k: Variant in d.keys():
			_count_kinds(d[k], into)
	elif typeof(v) == TYPE_ARRAY:
		for item: Variant in (v as Array):
			_count_kinds(item, into)


static func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: Variant in d.keys():
		n += int(d[k])
	return n


static func _sorted_keys(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	keys.sort()
	return keys


static func _detail(errs: Array, ok_text: String) -> String:
	if errs.is_empty():
		return ok_text
	var first: Dictionary = errs[0]
	var where: String = str(first.get("file", ""))
	if first.has("line"):
		where += ":" + str(first["line"])
	return "%d problem(s); first: %s %s" % [errs.size(), where, str(first["message"])]


## Every file under `dir`, hidden ones and dot directories included, as sorted relative paths.
static func list_all(dir: String, rel: String, out: Array) -> void:
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	d.include_navigational = false
	var names: Array = Array(d.get_files())
	names.sort()
	for f: String in names:
		out.append(rel + f)
	var dirs: Array = Array(d.get_directories())
	dirs.sort()
	for s: String in dirs:
		list_all(dir + "/" + s, rel + s + "/", out)


## "script", "inert", "ignored" or "other" (see INERT_EXT above). Decided by the file name alone.
static func file_class(rel: String) -> String:
	var fname: String = rel.get_file()
	var ext: String = fname.get_extension().to_lower() if fname.contains(".") else ""
	if IGNORED_NAMES.has(fname) or (IGNORED_EXT.has(ext) and not fname.begins_with(".")):
		return "ignored"
	if ext == "gd":
		return "script"
	if INERT_EXT.has(ext) and not fname.begins_with("."):
		return "inert"
	return "other"


## "" when the node path literal that starts at `at` stays inside the pack's own tree; otherwise the reason.
## A path that is not a literal cannot be judged by a text check and is let through (SHARE.md lists it).
static func _node_path_problem(src: String, code: String, at: int, dollar: bool = false) -> String:
	var i: int = at
	if i < code.length() and code[i] == "/":
		return "'$/...' is absolute: the pack lives under ctx.root"
	if i < code.length() and (code[i] == "&" or code[i] == "^"):
		i += 1
	if i >= code.length() or (code[i] != "\"" and code[i] != "'"):
		if dollar:
			return ""          # $Name/Child: a relative path written as names
		return "that is not a literal cannot be checked: write the path as one plain string"
	var e: int = code.find(code[i], i + 1)
	if e < 0:
		return "with an unterminated literal"
	var path: String = src.substr(i + 1, e - i - 1)
	var after: int = e + 1
	while after < code.length() and (code[after] == " " or code[after] == "\t" or code[after] == "\n"):
		after += 1
	if not dollar and after < code.length() and code[after] != ")" and code[after] != ",":
		return "built from pieces cannot be checked: write the path as one plain string"
	if path.begins_with("/"):
		return "'%s' is absolute: the pack lives under ctx.root" % path
	if path.contains(".."):
		return "'%s' climbs out with '..': the pack lives under ctx.root" % path
	return ""


## "" when the load/preload argument that starts at `at` is allowed; otherwise the reason.
static func _load_problem(src: String, code: String, at: int, pack_res: String, fn: String = "preload") -> String:
	var i: int = at
	if i < code.length() and (code[i] == "&" or code[i] == "^" or code[i] == "r"):
		i += 1
	if i >= code.length() or (code[i] != "\"" and code[i] != "'"):
		return "with a path that is not a literal: use ctx.load_script() for pack scripts"
	var q: String = code[i]
	var e: int = code.find(q, i + 1)
	if e < 0:
		return "with an unterminated literal"
	var path: String = src.substr(i + 1, e - i - 1)
	# N4: the literal must be the whole argument ("res://kits/" + anything was let through on its first half)
	var after: int = e + 1
	while after < code.length() and (code[after] == " " or code[after] == "\t" or code[after] == "\n"):
		after += 1
	if after < code.length() and code[after] != ")" and code[after] != ",":
		return "with a path built from pieces: only one plain literal can be checked"
	if path.contains(".."):
		return "of '%s': '..' is not allowed" % path
	for p: String in LOAD_PREFIXES:
		if path.begins_with(p):
			return ""
	if pack_res.begins_with("res://") and path.begins_with(pack_res + "/"):
		return ""
	if path.contains("://") or path.is_absolute_path():
		return "of '%s': only the pack itself, res://kits/, res://rigs/, res://style/ and res://kernel/api/ may be loaded" % path
	# N4: load() reads a relative path from res://, not from the pack (preload reads it beside the script)
	if fn == "load":
		return "of the relative path '%s': load() would read it from the engine's root; use ctx.load_script()" % path
	return ""


## PACK.md amendment of 2026-12-07: a game says its keys and its levels. Static: the calls are in the pack's own scripts
## (tests/ aside); lint never runs the pack, so "by frame 1" is the base's and the builder's to keep (smoke sees the run).
## Adds the `lint.game` check; returns the errors (none for a grandfathered game, which is reported in the detail).
static func _game_says(id: String, keys: bool, levels: bool, checks: Array) -> Array:
	var missing: PackedStringArray = PackedStringArray()
	if not keys:
		missing.append("TLHud.set_controls(rows)")
	if not levels:
		missing.append("ctx.offer_levels(rows, current)")
	var errs: Array = []
	var ok_text: String = "a game: calls TLHud.set_controls and ctx.offer_levels"
	if not missing.is_empty() and Tables.GAME_GRANDFATHER.has(id):
		ok_text = "grandfathered (a game before 2026-12-07), reported, not failed: no script calls %s" % " or ".join(missing)
	else:
		for call: String in missing:
			errs.append({"kind": "layout", "file": "scripts/", "message": "a game (id game.*) must call %s by frame 1 so a person sees its keys and its levels; no script outside tests/ calls it (PACK.md amendment of 2026-12-07; one level is one row)" % call})
	checks.append({"id": "lint.game", "ok": errs.is_empty(), "detail": _detail(errs, ok_text)})
	return errs


## TLHud.set_controls(rows[, {}]), not TLVehicle.set_controls(steer, throttle, ...): a call with one argument, or a
## second that is a dictionary. `code` is strip()ped (strings blank, so their commas do not count).
static func _hud_controls_call(code: String) -> bool:
	var at: int = code.find("set_controls")
	while at >= 0:
		var i: int = at + "set_controls".length()
		while i < code.length() and (code[i] == " " or code[i] == "\t" or code[i] == "\n"):
			i += 1
		var word_start: bool = at == 0 or not (code[at - 1].is_valid_identifier() or code[at - 1].is_valid_int())
		if word_start and i < code.length() and code[i] == "(":
			var depth: int = 0
			var commas: int = 0
			var second: String = ""
			i += 1
			while i < code.length():
				var c: String = code[i]
				if c == "(" or c == "[" or c == "{":
					depth += 1
				elif c == ")" or c == "]" or c == "}":
					if depth == 0:
						break
					depth -= 1
				elif c == "," and depth == 0:
					commas += 1
					if commas == 1:
						second = code.substr(i + 1, 64).strip_edges().left(1)
				i += 1
			if commas == 0 or (commas == 1 and (second == "{" or second == ")")):
				return true
		at = code.find("set_controls", at + 1)
	return false
