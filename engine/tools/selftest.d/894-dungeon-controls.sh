# WP-10-05 (night of 5 Dec 2026): the seven dungeons without their own pause card declare their controls (TLHud.set_controls)
# and the four with levels offer them (ctx.offer_levels), so the frame's pause card (kernel 1.33, block 893) shows them.
#   dungeon.controls     each of the seven runs as a counted dungeon (boot.tscn --dungeon=<dir> --frames=30 --out=<file>,
#                        headless) and its result line names its controls and levels: controls at least 1 for all seven
#                        and at least 5 for kart, half-court, shield wall and biplane; levels 3, 3, 4, 3 for those four and
#                        none for parkour and the 3 v 3 hockey; paddle court offers its one level (lane rules R3, 7 Dec)
#   dungeon.levels_take  each of the four, opened as a person's dungeon (kernel/dungeon/dungeon.gd, headless) with the
#                        hardest level's action as its start tap, reports that level in its _pack_state() within 5 frames:
#                        the real game honors the tap on its first frame (the throwaway pack of block 893 cannot show this)
# A missing result, a missing line or a script error is a FAIL.
dc_want=0
for dc_n in dungeon.controls dungeon.levels_take; do if [ -z "$FILTER" ] || [[ "$dc_n" == *"$FILTER"* ]]; then dc_want=1; fi; done
if [ "$dc_want" = 1 ]; then
  dc_g="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  dc_e="$(cd "$HERE/.." && pwd)"
  dc_o="$OUT/dungeon_controls"; rm -rf "$dc_o"; mkdir -p "$dc_o"
  if command -v cygpath >/dev/null 2>&1; then dc_e="$(cygpath -m "$dc_e")"; dc_o="$(cygpath -m "$dc_o")"; dc_g="$(cygpath -m "$dc_g")"; fi
  dc_run() { TL_DUNGEON_PREFS="$dc_o/prefs.json" TL_HOME_BUILD_DIR="$dc_o/home" MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' timeout 600 "$dc_g" --headless --fixed-fps 60 --path "$dc_e" "$@"; }
  # pack dir | controls at least | levels
  dc_rows="packs/bumper_kart_football 5 3
packs/half_court 5 3
packs/shield_wall 5 4
packs/biplane_duel 5 3
packs/parkour 1 0
packs/hockey 1 0
seeds/seed_paddle 1 1"
  if [ -z "$FILTER" ] || [[ "dungeon.controls" == *"$FILTER"* ]]; then
    dc_ok=0; dc_why=""; dc_note=""
    while read -r dc_p dc_min dc_lv; do
      dc_t="$(basename "$dc_p")"
      dc_run res://boot/boot.tscn -- "--dungeon=$dc_e/$dc_p" --frames=30 "--out=$dc_o/$dc_t.json" > "$dc_o/$dc_t.log" 2>&1
      dc_got="$(node -e 'const fs=require("fs");try{const r=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));console.log(`${(r.controls||[]).length} ${(r.levels||[]).length} ${r.script_errors||0} ${r.level||"-"}`)}catch(e){console.log("none")}' "$dc_o/$dc_t.json")"
      if [ "$dc_got" = "none" ]; then dc_why="${dc_why:+$dc_why; }$dc_t: no result (see $dc_o/$dc_t.log)"; continue; fi
      read -r dc_c dc_l dc_err dc_name <<< "$dc_got"
      if [ "$dc_c" -lt "$dc_min" ] || [ "$dc_l" != "$dc_lv" ] || [ "$dc_err" != "0" ]; then
        dc_why="${dc_why:+$dc_why; }$dc_t: controls $dc_c (want at least $dc_min), levels $dc_l (want $dc_lv), script errors $dc_err"
      else
        dc_ok=$((dc_ok+1))
      fi
      dc_note="${dc_note:+$dc_note, }$dc_t $dc_c/$dc_l"
    done <<< "$dc_rows"
    verdict dungeon.controls "$dc_why" "$dc_ok of 7: $dc_note (controls/levels)"
  fi
  if [ -z "$FILTER" ] || [[ "dungeon.levels_take" == *"$FILTER"* ]]; then
    cat > "$dc_o/probe.gd" <<'GDSCRIPT'
extends SceneTree
# <engine dir> then rows "<pack dir>|<start tap>|<level the state must report>"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for row: String in args.slice(1):
		var p: PackedStringArray = row.split("|")
		var d = load("res://kernel/dungeon/dungeon.gd").new()
		root.add_child(d)
		var ok: bool = await d.open(args[0] + "/" + p[0], {"seed": 1, "watch": false, "start_tap": p[1]})
		for i: int in 5:
			await process_frame
		var lv: String = str(d.ctx.pack_state().get("level", "none")) if ok else "not opened"
		print("DCLEVEL %s tap=%s level=%s want=%s frame=%d %s" % [p[0], p[1], lv, p[2], int(d.frame), "OK" if lv == p[2] else "BAD"])
		d.close("leave")
		d.queue_free()
		for i: int in 2:
			await process_frame
	quit(0)
GDSCRIPT
    dc_out="$(dc_run --script "$dc_o/probe.gd" -- "$dc_e" "packs/bumper_kart_football|t_level_allstar|allstar" "packs/half_court|level_3|2" "packs/shield_wall|level_3|3" "packs/biplane_duel|level_3|2" 2>&1 | tr -d '\015')"
    echo "$dc_out" > "$dc_o/levels_take.log"
    dc_lines="$(echo "$dc_out" | grep -a '^DCLEVEL ')"
    dc_good="$(echo "$dc_lines" | grep -c ' OK$')"
    dc_why=""
    if [ -z "$dc_lines" ]; then dc_why="no DCLEVEL line: the run stopped (see $dc_o/levels_take.log)"
    elif [ "$dc_good" != "4" ]; then dc_why="$dc_good of 4: $(echo "$dc_lines" | grep -v ' OK$' | tr '\n' ';')"; fi
    echo "$dc_out" | grep -aq 'SCRIPT ERROR' && dc_why="${dc_why:+$dc_why; }script error: $(echo "$dc_out" | grep -a 'SCRIPT ERROR' | head -1)"
    verdict dungeon.levels_take "$dc_why" "4 of 4: $(echo "$dc_lines" | sed 's/^DCLEVEL //; s/ want=[^ ]*//; s/ OK$//' | tr '\n' ';')"
  fi
fi
