# Lane rules R2 (night of 6 Dec): a game (id game.*) says its keys and its levels (contracts/PACK.md, amendment of
# 2026-12-07). Fixtures are copies of pack_min under $OUT with a game id; lint reads the scripts (tests/ aside).
#   game_says.none        a new game with neither call FAILS lint.game, one finding per missing call
#   game_says.keys_only   set_controls alone FAILS, naming only ctx.offer_levels
#   game_says.decoys      TLVehicle's set_controls(steer, throttle) and calls inside tests/ do not count: FAILS on both
#   game_says.both        both calls PASS lint.game, and the fixture smokes clean (the calls are well-formed at run time)
#   game_says.grandfather a game from before the date (game.duel) without the calls is reported, not failed
#   game_says.rink_base   a game made from the rink-game base (Create's copy, new id) passes lint.game, and the base run
#                         as a counted dungeon names 8 controls and 3 levels in its result line by frame 30
gs_on() { [ -z "$FILTER" ] || [[ "$1" == *"$FILTER"* ]] || [[ "$FILTER" == game_says* ]]; }
# gs_pack <name> <id>: pack_min under $OUT with that id and the ui capability
gs_pack() {
  rm -rf "$OUT/$1"; cp -r "$EX/pack_min" "$OUT/$1"
  sed -i -e "s#\"id\": \"example.pack_min\"#\"id\": \"$2\"#" -e 's#"capabilities": \["physics", "camera", "input"\]#"capabilities": ["physics", "camera", "input", "ui"]#' "$OUT/$1/pack.json"
}
# gs_add <name> <file> <lines>: lines added after the nudge declaration (file under the pack)
gs_add() { awk -v add="$3" '{print} /ctx.input.declare\(&"nudge"/ {print add}' "$OUT/$1/$2" > "$OUT/$1/$2.tmp" && mv "$OUT/$1/$2.tmp" "$OUT/$1/$2"; }
GS_KEYS=$'\tvar hud: TLHud = TLHud.create()\n\tctx.root.add_child(hud)\n\thud.set_controls([[&"nudge", "nudge the balls"]])'
GS_LEVELS=$'\tctx.input.declare(&"level_normal", [])\n\tctx.offer_levels([["normal", &"level_normal"]], 0)'
GS_MSG_KEYS='must call TLHud.set_controls\(rows\) by frame 1'
GS_MSG_LEVELS='must call ctx.offer_levels\(rows, current\) by frame 1'
gs_count() { grep -oE "$2" "$(report_of "$1")" 2>/dev/null | wc -l | tr -d ' '; }

if gs_on game_says.none; then
  gs_pack gs_none game.r2_fixture_none
  check game_says.none 1 lint "--pack=$OUT/gs_none" -- '"id":"lint.game","ok":false' "$GS_MSG_KEYS" "$GS_MSG_LEVELS"
fi

if gs_on game_says.keys_only; then
  gs_pack gs_keys game.r2_fixture_keys; gs_add gs_keys scripts/main.gd "$GS_KEYS"
  check game_says.keys_only_run 1 lint "--pack=$OUT/gs_keys" -- '"id":"lint.game","ok":false' "$GS_MSG_LEVELS"
  why=""; [ "$(gs_count game_says.keys_only_run "$GS_MSG_KEYS")" = "0" ] || why="a finding names set_controls, which the pack calls"
  verdict game_says.keys_only "$why" "only ctx.offer_levels is named"
fi

if gs_on game_says.decoys; then
  gs_pack gs_decoy game.r2_fixture_decoy
  printf '\n\nfunc _drive(car) -> void:\n\tcar.set_controls(0.0, 1.0)\n\tcar.set_controls(0.2, 1.0, 0.0, false)\n' >> "$OUT/gs_decoy/scripts/main.gd"
  printf 'extends Node\n\n\nfunc _say(hud, c) -> void:\n\thud.set_controls([[&"nudge", "nudge"]])\n\tc.offer_levels([["normal", &"level_normal"]], 0)\n' > "$OUT/gs_decoy/tests/says.gd"
  check game_says.decoys 1 lint "--pack=$OUT/gs_decoy" -- '"id":"lint.game","ok":false' "$GS_MSG_KEYS" "$GS_MSG_LEVELS"
fi

if gs_on game_says.both; then
  gs_pack gs_both game.r2_fixture_both; gs_add gs_both scripts/main.gd "$GS_KEYS"$'\n'"$GS_LEVELS"
  check game_says.both 0 lint "--pack=$OUT/gs_both" -- '"id":"lint.game","ok":true,"detail":"a game: calls TLHud.set_controls and ctx.offer_levels"'
  check game_says.both_smoke 0 smoke "--pack=$OUT/gs_both" --frames=120 -- '"id":"smoke.no_script_errors","ok":true'
fi

if gs_on game_says.grandfather; then
  gs_pack gs_old game.duel
  check game_says.grandfather 0 lint "--pack=$OUT/gs_old" -- '"id":"lint.game","ok":true,"detail":"grandfathered \(a game before 2026-12-07\), reported, not failed: no script calls TLHud.set_controls\(rows\) or ctx.offer_levels\(rows, current\)"'
fi

if gs_on game_says.rink_base; then
  # Create's copy: the base's files under a new game id, declaring the base (foreman's rink-game path)
  rm -rf "$OUT/gs_rink"; cp -r "$HERE/../templates/rink_game" "$OUT/gs_rink"
  sed -i -e 's#"id": "template.rink_game"#"id": "game.r2_fixture_rink", "base": "rink_game"#' "$OUT/gs_rink/pack.json"
  check game_says.rink_base_lint 0 lint "--pack=$OUT/gs_rink" -- '"id":"lint.game","ok":true,"detail":"a game: calls TLHud.set_controls and ctx.offer_levels"'
  gs_g="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  gs_e="$(cd "$HERE/.." && pwd)"; gs_o="$OUT/game_says"; rm -rf "$gs_o"; mkdir -p "$gs_o"
  if command -v cygpath >/dev/null 2>&1; then gs_e="$(cygpath -m "$gs_e")"; gs_o="$(cygpath -m "$gs_o")"; gs_g="$(cygpath -m "$gs_g")"; fi
  TL_DUNGEON_PREFS="$gs_o/prefs.json" TL_HOME_BUILD_DIR="$gs_o/home" MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' timeout 600 "$gs_g" --headless --fixed-fps 60 --path "$gs_e" res://boot/boot.tscn -- "--dungeon=$gs_e/templates/rink_game" --frames=30 "--out=$gs_o/rink.json" > "$gs_o/rink.log" 2>&1
  gs_got="$(node -e 'const fs=require("fs");try{const r=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));console.log(`${(r.controls||[]).length} ${(r.levels||[]).map(l=>l[0]).join(",")||"-"} ${r.script_errors||0} ${r.level||"-"}`)}catch(e){console.log("none")}' "$gs_o/rink.json")"
  why=""
  if [ "$gs_got" = "none" ]; then why="no dungeon result (see $gs_o/rink.log)"
  else
    read -r gs_c gs_l gs_err gs_lv <<< "$gs_got"
    [ "$gs_c" = "8" ] && [ "$gs_l" = "rookie,pro,all-star" ] && [ "$gs_err" = "0" ] || why="controls $gs_c (want 8), levels $gs_l (want rookie,pro,all-star), script errors $gs_err"
  fi
  verdict game_says.rink_base "$why" "the base's counted dungeon: ${gs_got:-none} (controls, levels, script errors, level in force)"
fi
