#!/bin/bash
# House look sheet (WP-02-02, night of 5 Dec 2026): every dungeon at its play camera, HUD off, two frames each, on one
# contact sheet with a stats file and a band verdict per game. Rows: engine/tools/look/house.json
# ({pack, cam, test, frames: [a, b], seed, kind: cel|hall, band?: [lo, hi], why?}; "board" is the reference still).
#   looksheet.sh sheet <out dir> [pack ...]   captures (tl.sh capture, 1280x720, --hud=off) shot_NN.png, then writes
#                                             <out>/sheet.jpg (4 tiles a row), sheet.txt (which tile is which) and stats.json.
#                                             A pack filter (folder names) captures only those rows.
#                                             Lines: PASS shot <pack> f<frame> | FAIL shot ..., PASS sheet <path>,
#                                             PASS band <pack> luma 0.xx sat 0.xx | FAIL band ... (kind hall: no band).
#   looksheet.sh stats <image ...>            the same figures for any image: stats <img> yavg .. ylow .. yhigh .. satavg .. huemed ..
# Band of a kind-cel row without `band`: the mean of its two shots against the board, luma 0.85..1.15 and saturation 0.80
# or more; `band: [lo, hi]` replaces the luma band (with a `why`). Figures: ffmpeg signalstats on the image scaled to 640
# wide (area), yuvj444p: YAVG, YLOW, YHIGH, SATAVG, HUEMED.
# Exit 0 all shots and bands, 1 a band failed, 2 a capture failed or ffmpeg or Godot is missing.
# Env: TL_GODOT, LOOKSHEET_RES (1280x720).
HERE="$(cd "$(dirname "$0")" && pwd)"
E="$(cd "$HERE/.." && pwd)"
ROOT="$(cd "$E/.." && pwd)"
. "$HERE/lib/driver.sh"
RES="${LOOKSHEET_RES:-1280x720}"
HOUSE="$HERE/look/house.json"
w() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
usage() { sed -n '2,16p' "$0"; exit 2; }
command -v ffmpeg >/dev/null 2>&1 || { echo "NOT RUN looksheet.sh: no ffmpeg"; exit 2; }

stats_of() {   # one image -> "yavg .. ylow .. yhigh .. satavg .. huemed .."
  ffmpeg -hide_banner -nostats -threads 2 -i "$1" -vf "scale=640:-2:flags=area,format=yuvj444p,signalstats,metadata=print:file=-" \
    -frames:v 1 -f null - 2>/dev/null | tr -d '\015' | awk -F= '
      /signalstats.YAVG=/ {y=$2} /signalstats.YLOW=/ {lo=$2} /signalstats.YHIGH=/ {hi=$2} /signalstats.SATAVG=/ {s=$2} /signalstats.HUEMED=/ {h=$2}
      END { if (y == "") exit 1; printf "yavg %.1f ylow %d yhigh %d satavg %.1f huemed %d\n", y, lo, hi, s, h }'
}

case "$1" in
  stats)
    shift; [ $# -ge 1 ] || usage; code=0
    for img in "$@"; do
      if s="$(stats_of "$img")"; then echo "stats $img $s"; else echo "FAIL stats $img (ffmpeg read nothing)"; code=2; fi
    done
    exit $code;;
  sheet) shift;;
  *) usage;;
esac
[ $# -ge 1 ] || usage
OUT="$1"; shift
case "$OUT" in /*|?:*) ;; *) OUT="$ROOT/$OUT";; esac
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"; OUTW="$(w "$OUT")"
tl_need_godot looksheet.sh
tl_window_lock 2>/dev/null   # one test window at a time on this machine (lib/driver.sh); released on exit
rm -f "$OUT"/shot_*.png "$OUT"/sheet.jpg "$OUT"/sheet.txt "$OUT"/stats.json
# rows as "pack cam test seed kind frame_a frame_b band_lo band_hi" (band "-" when absent)
rows="$(node -e '
  const h = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
  const keys = new Set(["pack", "cam", "test", "frames", "seed", "kind", "band", "why"]);
  for (const k of Object.keys(h)) if (!["board", "rows"].includes(k)) { console.error("house.json: unknown key " + k); process.exit(3); }
  console.log("board " + h.board);
  for (const r of h.rows) {
    for (const k of Object.keys(r)) if (!keys.has(k)) { console.error("house.json: unknown key " + k + " in " + r.pack); process.exit(3); }
    const b = r.band || ["-", "-"];
    console.log([r.pack, r.cam, r.test, r.seed, r.kind, r.frames[0], r.frames[1], b[0], b[1]].join(" "));
  }' "$(w "$HOUSE")")" || { echo "NOT RUN looksheet.sh: house.json does not read"; exit 2; }
board="$ROOT/$(echo "$rows" | head -1 | cut -d' ' -f2-)"
bstats="$(stats_of "$board")" || { echo "NOT RUN looksheet.sh: the board $board does not read"; exit 2; }
by="$(echo "$bstats" | awk '{print $2}')"; bs="$(echo "$bstats" | awk '{print $8}')"
echo "board $board $bstats"
code=0; n=0; txt=""; json_shots=""; json_games=""
while read -r -u 3 pack cam test seed kind fa fb blo bhi; do
  name="$(basename "$pack")"
  if [ $# -gt 0 ]; then keep=0; for f in "$@"; do [ "$f" = "$name" ] && keep=1; done; [ $keep = 1 ] || continue; fi
  ys=(); ss=()
  for fr in $fa $fb; do
    n=$((n + 1)); nn="$(printf '%02d' $n)"; png="$OUTW/shot_$nn.png"
    rep="$(TL_QUIET=1 bash "$HERE/tl.sh" capture "--pack=$(w "$E/$pack")" "--cam=$cam" "--test=$test" "--seed=$seed" "--frame=$fr" \
      "--res=$RES" --hud=off "--out=$png" 2>/dev/null | tail -1)"
    if [ -f "$OUT/shot_$nn.png" ] && s="$(stats_of "$OUT/shot_$nn.png")"; then
      echo "PASS shot $name f$fr ($s)"
      ys+=("$(echo "$s" | awk '{print $2}')"); ss+=("$(echo "$s" | awk '{print $8}')")
      json_shots+="${json_shots:+,}{\"tile\":$n,\"pack\":\"$name\",\"frame\":$fr,\"file\":\"shot_$nn.png\",$(echo "$s" | awk '{printf "\"yavg\":%s,\"ylow\":%s,\"yhigh\":%s,\"satavg\":%s,\"huemed\":%s", $2, $4, $6, $8, $10}')}"
    else
      echo "FAIL shot $name f$fr (no image: $(echo "$rep" | grep -o '"detail":"[^"]*"' | tail -1))"; code=2
      ffmpeg -hide_banner -loglevel error -y -f lavfi -i "color=c=black:s=$RES" -frames:v 1 "$OUT/shot_$nn.png"
    fi
    txt+="tile $nn: $name cam $cam frame $fr ($kind)"$'\n'
  done
  if [ ${#ys[@]} -eq 2 ]; then
    v="$(awk -v a="${ys[0]}" -v b="${ys[1]}" -v c="${ss[0]}" -v d="${ss[1]}" -v by="$by" -v bs="$bs" -v lo="$blo" -v hi="$bhi" -v kind="$kind" 'BEGIN {
      l = (a + b) / 2 / by; s = (c + d) / 2 / bs
      if (lo == "-") { lo = 0.85; hi = 1.15 }
      ok = (kind == "hall") ? "none" : ((l >= lo && l <= hi && s >= 0.80) ? "pass" : "fail")
      printf "%.2f %.2f %s %.2f %.2f\n", l, s, ok, lo, hi }')"
    read -r lr sr ok lo hi <<<"$v"
    case "$ok" in
      pass) echo "PASS band $name luma $lr sat $sr (band $lo..$hi, sat >= 0.80)";;
      fail) echo "FAIL band $name luma $lr sat $sr (band $lo..$hi, sat >= 0.80)"; [ $code -eq 0 ] && code=1;;
      none) echo "INFO band $name luma $lr sat $sr (kind hall: no band)";;
    esac
    json_games+="${json_games:+,}{\"pack\":\"$name\",\"kind\":\"$kind\",\"luma_ratio\":$lr,\"sat_ratio\":$sr,\"band\":\"$ok\"}"
  fi
done 3<<<"$(echo "$rows" | tail -n +2)"
[ $n -ge 1 ] || { echo "NOT RUN looksheet.sh: no row matched"; exit 2; }
tiles_rows=$(( (n + 3) / 4 ))
if ffmpeg -hide_banner -loglevel error -y -threads 2 -framerate 1 -i "$OUT/shot_%02d.png" -vf "scale=640:360,tile=4x$tiles_rows" \
    -frames:v 1 -q:v 3 "$OUT/sheet.jpg" && [ -f "$OUT/sheet.jpg" ]; then
  echo "PASS sheet $OUT/sheet.jpg"
else
  echo "FAIL sheet $OUT/sheet.jpg (ffmpeg wrote nothing)"; code=2
fi
printf '%s' "$txt" > "$OUT/sheet.txt"
printf '{"board":{"file":"%s","yavg":%s,"satavg":%s},"res":"%s","shots":[%s],"games":[%s]}\n' \
  "$(echo "$rows" | head -1 | cut -d' ' -f2-)" "$by" "$bs" "$RES" "$json_shots" "$json_games" > "$OUT/stats.json"
exit $code
