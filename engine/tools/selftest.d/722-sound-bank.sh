# WP-04-03 / 04 (night of 5 Dec 2026, lane sound): the sound bank behind TLAudio (engine/kernel/feel/sound_bank.gd,
# engine/kernel/data/sounds.json, engine/kernel/audio/) through its headless case script (sound_bank_case.gd): cases
# sound.bank_table, _takes, _gap, _loop, _fallback, _record, _files; then the sound board example (lint, bot).
# The case script prints expected errors for the refused rows of the table case.

sb_cases="sound.bank_table sound.bank_takes sound.bank_gap sound.bank_loop sound.bank_fallback sound.bank_record sound.bank_files"
if [ -z "$FILTER" ] || [[ "$sb_cases" == *"$FILTER"* ]] || [[ "$FILTER" == sound.bank* ]]; then
  sb_godot="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  sb_engine="$(cd "$HERE/.." && pwd)"; command -v cygpath >/dev/null 2>&1 && sb_engine="$(cygpath -m "$sb_engine")"
  sb_out="$(MSYS_NO_PATHCONV=1 timeout 300 "$sb_godot" --headless --fixed-fps 60 --path "$sb_engine" \
    --script res://kernel/feel/sound_bank_case.gd 2>&1 | tr -d '\015' | grep -a '^BANK \|SCRIPT ERROR')"
  for sb_case in table takes gap loop fallback record files; do
    if [ -z "$FILTER" ] || [[ "sound.bank_$sb_case" == *"$FILTER"* ]]; then
      sb_line="$(echo "$sb_out" | grep -a "^BANK $sb_case " | head -1)"
      why=""
      if [ -z "$sb_line" ]; then why="no BANK $sb_case line (${sb_out:0:200})"
      elif echo "$sb_out" | grep -aq 'SCRIPT ERROR'; then why="script error: $(echo "$sb_out" | grep -a 'SCRIPT ERROR' | head -1)"
      elif [[ "$sb_line" != "BANK $sb_case ok=true"* ]]; then why="${sb_line:0:300}"; fi
      verdict "sound.bank_$sb_case" "$why" "${sb_line#BANK $sb_case ok=true }"
    fi
  done
fi
board_pack="$EX/ex_soundboard"
check sound.board_lint 0 lint "--pack=$board_pack" -- '"id":"lint.fence","ok":true' '"bypasses":\[\]'
check sound.board_smoke 0 bot "--pack=$board_pack" --frames=600 -- '"id":"bot.ok","ok":true' '"id":"bot.completed","ok":true' '"missing":\[\]'
