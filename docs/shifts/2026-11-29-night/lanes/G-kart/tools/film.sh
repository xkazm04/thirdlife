#!/bin/bash
# G-kart: the round film: tests/bot_round_film.gd (a one-minute 3 v 3 round, p1 through the regular hand at pro) in a
# window with Godot's movie writer, then an mp4 (960 px, crf 30). Raw avi stays under .tl/ and is deleted once cut.
#   bash slot.sh 1 kart -- bash film.sh <out.mp4> [frames] [seed]
W=C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-kart
G="${TL_GODOT:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
out="$1"; nfr="${2:-4500}"; seed="${3:-1}"; raw=$W/.tl/kart/film; mkdir -p $raw; avi=$raw/round.avi; rm -f $avi
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$G" --position 0,1440 --resolution 960x540 --fixed-fps 60 --write-movie "$avi" \
  --path $W/engine --quit-after "$nfr" res://kernel/host/host.tscn -- worker --mode=bot --pack=$W/engine/packs/bumper_kart_football \
  --test=tests/bot_round_film.gd --frames="$nfr" --seed="$seed" --report=$raw/report.json > $raw/godot.log 2>&1
ffmpeg -y -loglevel error -i "$avi" -vf scale=960:-2 -threads 2 -c:v libx264 -crf 30 -preset veryfast -pix_fmt yuv420p -an "$out" && rm -f "$avi"
ls -la "$out"; tail -c 400 $raw/report.json
