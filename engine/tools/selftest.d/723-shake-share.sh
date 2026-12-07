# WP-04-09 (night of 6 Dec 2026, lane sound): ctx.cameras.shake_share, a shake as a share of the frame height at the
# subject (engine/kernel/feel/shake_share_case.gd, headless): cases shake.share, shake.subject, shake.old.

sh_cases="shake.share shake.subject shake.old"
if [ -z "$FILTER" ] || [[ "$sh_cases" == *"$FILTER"* ]] || [[ "$FILTER" == shake.* ]]; then
  sh_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  sh_engine="$(cd "$HERE/.." && pwd)"; command -v cygpath >/dev/null 2>&1 && sh_engine="$(cygpath -m "$sh_engine")"
  sh_out="$(MSYS_NO_PATHCONV=1 timeout 300 "$sh_godot" --headless --fixed-fps 60 --path "$sh_engine" \
    --script res://kernel/feel/shake_share_case.gd 2>&1 | tr -d '\015' | grep -a '^SHAKE \|SCRIPT ERROR')"
  for sh_case in share subject old; do
    if [ -z "$FILTER" ] || [[ "shake.$sh_case" == *"$FILTER"* ]]; then
      sh_line="$(echo "$sh_out" | grep -a "^SHAKE $sh_case " | head -1)"
      why=""
      if [ -z "$sh_line" ]; then why="no SHAKE $sh_case line (${sh_out:0:200})"
      elif echo "$sh_out" | grep -aq 'SCRIPT ERROR'; then why="script error: $(echo "$sh_out" | grep -a 'SCRIPT ERROR' | head -1)"
      elif [[ "$sh_line" != "SHAKE $sh_case ok=true"* ]]; then why="${sh_line:0:300}"; fi
      verdict "shake.$sh_case" "$why" "${sh_line#SHAKE $sh_case ok=true }"
    fi
  done
fi
