# The style key table (challenge-2026-12-01 style-A): every section of a style file is strict, one range per key
# (engine/style/schema/keys_case.gd, headless). style.keys.shipped also runs `k.sh validate` with no arguments, which
# must check all four shipped style files. A missing STYLEKEYS line is a FAIL.
sk_names="style.keys.unknown_uniform style.keys.unknown_gd style.keys.derived style.keys.ranges style.keys.shipped"
sk_wanted=0
for sk_n in $sk_names; do if [ -z "$FILTER" ] || [[ "$sk_n" == *"$FILTER"* ]]; then sk_wanted=1; fi; done
if [ "$sk_wanted" = 1 ]; then
  sk_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  sk_engine="$(cd "$HERE/.." && pwd)"
  command -v cygpath >/dev/null 2>&1 && sk_engine="$(cygpath -m "$sk_engine")"
  sk_out="$(MSYS_NO_PATHCONV=1 timeout 120 "$sk_godot" --headless --path "$sk_engine" --script res://style/schema/keys_case.gd 2>&1 | tr -d '\015' | grep -a '^STYLEKEYS \|SCRIPT ERROR\|Parse Error')"
  sk_val=""
  if [ -z "$FILTER" ] || [[ "style.keys.shipped" == *"$FILTER"* ]]; then
    sk_val="$(TL_GODOT="$sk_godot" bash "$HERE/k.sh" validate 2>&1 | tr -d '\015')"
  fi
  for sk_n in $sk_names; do
    sk_w="${sk_n#style.keys.}"
    sk_line="$(echo "$sk_out" | grep -a "^STYLEKEYS $sk_w " | head -1)"
    sk_why=""
    if [ -z "$sk_line" ]; then sk_why="no STYLEKEYS $sk_w line (${sk_out:0:200})"
    elif [[ "$sk_line" != "STYLEKEYS $sk_w ok"* ]]; then sk_why="${sk_line#STYLEKEYS $sk_w failed }"
    elif echo "$sk_out" | grep -aq 'SCRIPT ERROR\|Parse Error'; then sk_why="script error: $(echo "$sk_out" | grep -a 'SCRIPT ERROR\|Parse Error' | head -1)"; fi
    if [ -z "$sk_why" ] && [ "$sk_w" = shipped ]; then
      for sk_f in style.json style_crisp.json style_diorama.json style_overcast.json; do
        echo "$sk_val" | grep -aq "^\[validate\] OK res://style/$sk_f (style)" || sk_why="k.sh validate does not pass $sk_f: $(echo "$sk_val" | grep -a "$sk_f\|FAIL" | head -2 | tr '\n' ' ')"
      done
    fi
    verdict "$sk_n" "$sk_why" "${sk_line#STYLEKEYS $sk_w ok }"
  done
fi
