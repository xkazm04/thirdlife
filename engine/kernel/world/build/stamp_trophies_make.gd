extends SceneTree
## WP-08-09 (night of 2-3 Dec 2026): writes the seven trophy stamps shipped with the game,
## res://kernel/world/build/trophies/*.json (tl.stamp/1), one per house game, each granted by one play of its game
## (unlocks.json). Made as stamp_starters_make.gd makes the starters: the blocks as boxes of one shape, material (the
## crisp cel materials 1-9, never locked) and turn, then the stamp of the box (stamp_file.gd `from_region`). Blocks
## only: no pieces, zones or rules; each at most 200 blocks. The designs are the 08 week plan's (WP-08-09 step 3).
## Run by hand when a recipe changes:
##   godot --headless --path engine --script res://kernel/world/build/stamp_trophies_make.gd
## It prints one line per stamp and writes nothing else. 783 (trophy_stamps_case.gd) holds the files to the rules.

const HomeBuild := preload("res://kernel/world/build/home_build.gd")
const StampFile := preload("res://kernel/world/build/stamp_file.gd")
const B := preload("res://kernel/world/build/blocks.gd")
const OUT := "res://kernel/world/build/trophies"
# materials (blocks.gd MAT_KEYS): 1 stone, 2 stone_dark, 3 plank, 4 wood_dark, 5 roof, 6 roof_slate, 7 concrete
# turns (home_build.gd rot_facing): a ramp or roof of rot 0 rises toward -z, 1 toward -x, 2 toward +z, 3 toward +x


func _initialize() -> void:
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	for s: Dictionary in stamps():
		var b: RefCounted = HomeBuild.new(null, null, {})
		var ops := []
		for f: Array in s.blocks:
			for y in range(f[1], f[4] + 1):
				for z in range(f[2], f[5] + 1):
					for x in range(f[0], f[3] + 1):
						ops.append({"op": "place", "at": [x, y, z], "shape": f[6], "mat": f[7], "rot": f[8] if f.size() > 8 else 0})
		var r: Dictionary = b.apply(ops)
		var st: Dictionary = StampFile.from_region(b, Vector3i.ZERO, s.hi, s.name)
		if not bool(r.ok) or not bool(st.ok):
			print("TROPHY %s: BAD %s %s" % [s.name, str(r.get("reason", "")), str(st.get("reason", ""))])
			continue
		var path := dir.path_join(StampFile.slug_of(s.name) + ".json")
		var text: String = StampFile.text_of(st.stamp)
		var fa := FileAccess.open(path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
		print("TROPHY %s (%s): %s, %d blocks, %d bytes" % [s.name, s.game, str(st.stamp.size), (st.stamp.blocks as Array).size(), text.length()])
	quit(0)


## Each stamp: name, its game, the box's high corner (the low one is 0, 0, 0) and blocks [x0, y0, z0, x1, y1, z1, shape,
## mat, rot?] (inclusive boxes).
static func stamps() -> Array:
	return [
		{"name": "Goal and boards", "game": "game.hokej", "hi": Vector3i(8, 2, 2), "blocks": [   # a goal frame, a run of boards
			[0, 0, 0, 0, 1, 1, B.POST, 4], [4, 0, 0, 4, 1, 1, B.POST, 4], [0, 2, 0, 4, 2, 0, B.FENCE, 4],
			[1, 0, 1, 3, 0, 1, B.FENCE, 4], [0, 0, 2, 8, 0, 2, B.CUBE, 3]]},
		{"name": "Robot pen", "game": "game.robot_soccer", "hi": Vector3i(6, 0, 6), "blocks": [    # a fenced 7 x 7 pen, a gate
			[0, 0, 0, 0, 0, 0, B.POST, 7], [6, 0, 0, 6, 0, 0, B.POST, 7], [0, 0, 6, 0, 0, 6, B.POST, 7], [6, 0, 6, 6, 0, 6, B.POST, 7],
			[1, 0, 0, 2, 0, 0, B.FENCE, 7], [4, 0, 0, 5, 0, 0, B.FENCE, 7], [1, 0, 6, 5, 0, 6, B.FENCE, 7],
			[0, 0, 1, 0, 0, 5, B.FENCE, 7, 1], [6, 0, 1, 6, 0, 5, B.FENCE, 7, 1]]},
		{"name": "Trick rail", "game": "game.arsenal_hockey", "hi": Vector3i(8, 1, 0), "blocks": [   # a slab-topped rail, a ramp each end
			[0, 0, 0, 0, 0, 0, B.RAMP, 2, 3], [8, 0, 0, 8, 0, 0, B.RAMP, 2, 1],
			[1, 0, 0, 7, 0, 0, B.POST, 7], [1, 1, 0, 7, 1, 0, B.SLAB, 2]]},
		{"name": "Hoop wall", "game": "game.half_court", "hi": Vector3i(4, 5, 0), "blocks": [     # a 5 x 6 wall, a window as the board
			[0, 0, 0, 4, 2, 0, B.CUBE, 3], [0, 3, 0, 0, 4, 0, B.CUBE, 3], [4, 3, 0, 4, 4, 0, B.CUBE, 3],
			[1, 3, 0, 3, 4, 0, B.WINDOW, 4], [0, 5, 0, 4, 5, 0, B.CUBE, 3]]},
		{"name": "Kart ramp", "game": "game.bumper_kart_football", "hi": Vector3i(3, 1, 5), "blocks": [   # ramps up to a 4 x 4 slab deck
			[0, 0, 1, 3, 0, 4, B.CUBE, 7], [0, 1, 1, 3, 1, 4, B.SLAB, 2],
			[0, 0, 0, 3, 0, 0, B.RAMP, 2, 2], [0, 0, 5, 3, 0, 5, B.RAMP, 2, 0]]},
		{"name": "Shield rack", "game": "game.shield_wall", "hi": Vector3i(4, 2, 1), "blocks": [   # posts and fences under a roof
			[0, 0, 0, 0, 1, 1, B.POST, 4], [4, 0, 0, 4, 1, 1, B.POST, 4], [1, 0, 1, 3, 1, 1, B.FENCE, 4],
			[0, 2, 0, 4, 2, 1, B.ROOF, 5, 2]]},
		{"name": "Hangar arch", "game": "game.biplane_duel", "hi": Vector3i(8, 5, 1), "blocks": [   # an arch of roof blocks, 9 wide, 6 high
			[0, 0, 0, 0, 3, 1, B.CUBE, 1], [8, 0, 0, 8, 3, 1, B.CUBE, 1],
			[0, 4, 0, 1, 4, 1, B.ROOF, 6, 3], [7, 4, 0, 8, 4, 1, B.ROOF, 6, 1], [2, 5, 0, 6, 5, 1, B.ROOF, 6, 0]]},
	]
