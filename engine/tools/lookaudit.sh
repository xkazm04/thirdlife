#!/bin/bash
# Look audit (WP-02-01, night of 5 Dec 2026): what each house game's picture is made of, headless.
#   lookaudit.sh audit [--targets] [pack ...]   one smoke run per pack (120 frames, TL_LOOK_AUDIT=1); the worker prints
#                                               `[look] audit <json>` (engine/kernel/runner/look_audit.gd). Per pack:
#                                                 figures <pack> <json>
#                                                 PASS audit <pack> <figure> <value> ...   every limited figure at or under its limit
#                                                 FAIL audit <pack> <figure> <value> over <limit>
#                                               The limits are `max` of engine/tools/look/audit_baseline.json (--targets: `target`);
#                                               a figure is named by its key, a member with a dot (flat_colors.far).
#                                               Packs: a name (packs, seeds, kernel/examples) or a folder; default every folder of
#                                               engine/packs with a pack.json and the other `pack` entries of engine/boot/dungeons.json.
# Exit 0 every figure within its limit, 1 a figure over its limit, 2 a run printed no audit line or there is no Godot
# (a run that printed nothing is never a pass). Env: TL_GODOT, LOOKAUDIT_FRAMES (120).
HERE="$(cd "$(dirname "$0")" && pwd)"
E="$(cd "$HERE/.." && pwd)"
. "$HERE/lib/driver.sh"
BASE="$HERE/look/audit_baseline.json"
FRAMES="${LOOKAUDIT_FRAMES:-120}"

usage() { sed -n '2,13p' "$0"; exit 2; }
[ "$1" = audit ] || usage
shift
WHICH=max
packs=()
for a in "$@"; do
  case "$a" in --targets) WHICH=target;; --*) usage;; *) packs+=("$a");; esac
done
tl_need_godot lookaudit.sh
if [ ${#packs[@]} -eq 0 ]; then
  for f in "$E"/packs/*/pack.json; do packs+=("$(basename "$(dirname "$f")")"); done
  for p in $(grep -o '"pack": *"[^"]*"' "$E/boot/dungeons.json" | sed 's/.*"\([^"]*\)"$/\1/'); do
    case "$p" in packs/*) ;; *) packs+=("$p");; esac
  done
fi
EM="$E"; command -v cygpath >/dev/null 2>&1 && EM="$(cygpath -m "$E")"
code=0
for p in "${packs[@]}"; do
  case "$p" in */*) dir="$(tl_win_path "$E/$p")"; [ -d "$dir" ] || dir="$(tl_win_path "$p")";; *) dir="$(tl_pack "$p")";; esac
  name="$(basename "$dir")"
  line="$(env -u TL_QUIET TL_LOOK_AUDIT=1 bash "$HERE/tl.sh" smoke "--pack=$dir" "--frames=$FRAMES" 2>/dev/null | tr -d '\015' | grep -a -o '\[look\] audit .*' | tail -1)"
  if [ -z "$line" ]; then echo "FAIL audit $name no [look] audit line (smoke of $dir)"; code=2; continue; fi
  json="${line#\[look\] audit }"
  echo "figures $name $json"
  out="$(node -e '
    const [base, name, which, json] = process.argv.slice(1);
    const fig = JSON.parse(json);
    let b = {};
    try { b = JSON.parse(require("fs").readFileSync(base, "utf8")); } catch (e) { console.log("ERR baseline " + e.message); process.exit(0); }
    const known = new Set(["packs"]), rowKeys = new Set(["max", "target", "note"]);
    for (const k of Object.keys(b)) if (!known.has(k)) { console.log("ERR baseline unknown key " + k); process.exit(0); }
    const row = (b.packs || {})[name];
    if (!row) { console.log("ERR baseline has no row for " + name); process.exit(0); }
    for (const k of Object.keys(row)) if (!rowKeys.has(k)) { console.log("ERR baseline " + name + " unknown key " + k); process.exit(0); }
    const lim = row[which] || {};
    const get = (k) => k.split(".").reduce((o, p) => (o == null ? undefined : o[p]), fig);
    const over = [], ok = [];
    for (const [k, v] of Object.entries(lim)) {
      const have = get(k);
      if (typeof have !== "number") { console.log("ERR figure " + k + " unknown"); process.exit(0); }
      // a limit with a "+" floor (kit_parts, crowd): {"min": n} means at least n
      if (typeof v === "object" && v !== null && typeof v.min === "number") { (have >= v.min ? ok : over).push([k, have, "under", v.min]); continue; }
      (have <= v ? ok : over).push([k, have, "over", v]);
    }
    if (over.length) for (const [k, h, w, v] of over) console.log("FAIL " + k + " " + h + " " + w + " " + v);
    else console.log("PASS " + ok.map(([k, h]) => k + " " + h).join(" "));
  ' "$BASE" "$name" "$WHICH" "$json")"
  case "$out" in
    ERR*) echo "FAIL audit $name ${out#ERR }"; code=2;;
    PASS*) echo "PASS audit $name ${out#PASS }";;
    *) echo "$out" | sed "s/^FAIL /FAIL audit $name /"; [ $code -eq 0 ] && code=1;;
  esac
done
exit $code
