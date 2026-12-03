# challenge-2026-12-01 packs-B (the critic's GUARD): `tl ladder` runs a cell the house manifest leaves out in a copy staged
# at .tl/ladder/<pack>/run-<pid>/<pack> and removed after the run (devx/lib/ladder/cells.mjs; WP-05-01). ladder.stage_same_hash: one in-manifest hockey cell on seed 1,
# run in place and once forced through the staging (--stage): the same state_hash, wins and goals, so a staged figure is
# the house game's figure. Two whole hockey matches, one Godot at a time (--par 1). Each tl ladder run writes
# .tl/ladder/hockey/last.json (the base of --against last): the block copies it aside first and puts it back byte for byte
# afterwards (or deletes it when there was none), whatever the runs did, so a selftest never replaces a real ladder record.
if [ -z "$FILTER" ] || [[ "ladder.stage_same_hash" == *"$FILTER"* ]]; then
  lad_repo="$(cd "$HERE/../.." && pwd)"
  lad_run() { (cd "$lad_repo" && node devx/bin/tl.mjs ladder --pack engine/packs/hockey --cells rookie_idle --seeds 1 --par 1 "$@" 2>/dev/null | tail -1); }
  lad_last="$lad_repo/.tl/ladder/hockey/last.json"; lad_keep="$OUT/ladder_hockey_last.keep"; rm -f "$lad_keep"
  [ -f "$lad_last" ] && cp -p "$lad_last" "$lad_keep"
  lad_in="$(lad_run)"; lad_st="$(lad_run --stage)"
  if [ -f "$lad_keep" ]; then cp -p "$lad_keep" "$lad_last" && rm -f "$lad_keep"; else rm -f "$lad_last"; fi
  lad_out="$(node -e '
    const [a, b] = process.argv.slice(1).map((s) => { try { return JSON.parse(s); } catch { return null; } });
    const why = [];
    if (!a || a.exit !== 0) why.push("in place: no passing tl ladder verdict");
    if (!b || b.exit !== 0) why.push("staged: no passing tl ladder verdict");
    if (!why.length) {
      const x = a.cells?.[0], y = b.cells?.[0];
      if (a.staged) why.push("the in-place run was staged");
      if (!b.staged || !/^\.tl\/ladder\/hockey\//.test(b.staged)) why.push("the --stage run did not run under .tl/ladder/hockey");
      if (!x || !y || x.completed !== 1 || y.completed !== 1) why.push("a run did not complete");
      else {
        // since WP-05-01 a cell carries runs: [{seed, won, gf, ga, frames, hash}] (the hash: the first 16 of state_hash)
        const hx = x.runs?.[0]?.hash, hy = y.runs?.[0]?.hash;
        if (!hx || hx !== hy) why.push(`state_hash ${hx} in place, ${hy} staged`);
        if (x.wins !== y.wins || x.gf !== y.gf || x.ga !== y.ga) why.push(`won/goals ${x.wins} ${x.gf}:${x.ga} in place, ${y.wins} ${y.gf}:${y.ga} staged`);
      }
    }
    console.log(why.length ? "FAIL " + why.join("; ") : `OK hash ${a.cells[0].runs[0].hash},${a.cells[0].gf}:${a.cells[0].ga}`);
  ' "$lad_in" "$lad_st")"
  case "$lad_out" in
    OK*) verdict ladder.stage_same_hash "" "${lad_out#OK }";;
    *) verdict ladder.stage_same_hash "${lad_out#FAIL }";;
  esac
fi
