#!/bin/bash
# The ear instrument, part 1 (WP-04-02, night of 5 Dec 2026): a pack's sound for N frames of one of its bots, as a wav.
#   record.sh <pack dir> <out.wav> [frames=3600] [test=the manifest's first bot] [seed=1]
# The bot plays in a 480x270 window at --position 0,1440 through Godot's movie writer (fixed 60 frames a second: the
# sound goes into the movie, not to the sound card, so a slow machine is slow and never wrong), then ffmpeg keeps the
# sound alone as 16-bit wav and the movie (MJPEG, large) is deleted. KEEP_MP4=1: the window is 1280x720 and
# <out>.mp4 (picture and sound) is written too, for a person's before and after. One test window at a time
# (lib/driver.sh tl_window_lock). No gain, no normalising: the wav is what the engine put out. Read it with mix.py.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; TOOLS="$(cd "$HERE/.." && pwd)"
. "$TOOLS/lib/driver.sh"
E="$(cd "$TOOLS/.." && pwd)"; command -v cygpath >/dev/null 2>&1 && E="$(cygpath -m "$E")"
pack="$1"; out="$2"; n="${3:-3600}"; test="${4:-}"; seed="${5:-1}"
[ -n "$pack" ] && [ -n "$out" ] || { echo "usage: record.sh <pack dir> <out.wav> [frames=3600] [test] [seed=1]"; exit 2; }
pack="$(tl_win_path "$pack")"; out="$(tl_win_path "$out")"
[ -f "$pack/pack.json" ] || { echo "FAIL record: no pack.json in $pack"; exit 2; }
if [ -z "$test" ]; then
  test="$(node -e "const m=require(process.argv[1]);process.stdout.write((m.tests||[])[0]||'')" "$pack/pack.json")"
fi
[ -n "$test" ] || { echo "FAIL record: the pack has no bot test; name one"; exit 2; }
G="$(tl_godot)" || { echo "FAIL record: no Godot (tl doctor)"; exit 2; }
res="480x270"; [ -n "${KEEP_MP4:-}" ] && res="1280x720"
mkdir -p "$(dirname "$out")"
avi="${out%.wav}.avi"; rm -f "$avi" "$out"
tl_window_lock
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' timeout 1800 "$G" --position 0,1440 --resolution "$res" --rendering-driver d3d12 --fixed-fps 60 \
  --write-movie "$avi" --path "$E" --quit-after "$n" res://kernel/host/host.tscn -- worker --mode=bot "--pack=$pack" "--test=$test" \
  "--frames=$n" "--seed=$seed" "--report=${avi%.avi}.report.json" > "${avi%.avi}.log" 2>&1 || true
tl_window_unlock
[ -f "$avi" ] || { echo "FAIL record: no movie (see ${avi%.avi}.log)"; exit 1; }
ffmpeg -hide_banner -loglevel error -threads 2 -y -i "$avi" -vn -c:a pcm_s16le "$out"
if [ -n "${KEEP_MP4:-}" ]; then
  ffmpeg -hide_banner -loglevel error -threads 2 -y -i "$avi" -c:v libx264 -preset veryfast -crf 26 -pix_fmt yuv420p -c:a aac -b:a 160k "${out%.wav}.mp4"
fi
rm -f "$avi"
echo "PASS record $(basename "$pack") $test $n frames -> $out"
