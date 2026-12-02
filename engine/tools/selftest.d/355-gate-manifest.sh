# The suite's committed case list and its shards (WP-06-01): the real runner, nested on the fixture blocks of _fixture_manifest/
# (they only call verdict: no Godot, no window). An unfiltered run fails when the cases it ran differ from the list; a shard runs,
# counts and checks only its own blocks; a "# needs:" pair stays together and a "# window: yes" block goes to shard 1.
# needs: nothing from earlier blocks.

gm_fx="$HERE/selftest.d/_fixture_manifest"
# gm_run <dir name> <manifest file> [selftest.sh args...]: the nested run's output (stdout and stderr) in gm_out, its exit in gm_code.
gm_run() {
  local d="$OUT/gate.manifest.$1" m="$2"; shift 2
  rm -rf "$d"; mkdir -p "$d"
  gm_out="$(TL_SELFTEST_BLOCKS="$gm_fx" TL_SELFTEST_MANIFEST="$m" TL_SELFTEST_WEIGHTS="$gm_fx/selftest.weights.tsv" \
    TL_SELFTEST_DIR="$d/out" TL_SELFTEST_LAST="$d/last.txt" TL_GODOT="$d/no_godot.exe" TL_WINDOW_LOG="" TL_FX_DUP="${TL_FX_DUP:-}" \
    bash "$HERE/selftest.sh" "$@" 2>&1)"; gm_code=$?
  gm_out="${gm_out//$'\r'/}"
}
gm_has() { printf '%s\n' "$gm_out" | grep -q -- "$1"; }

if [ -z "$FILTER" ] || [[ "gate.manifest_ok" == *"$FILTER"* ]]; then
  gm_run ok "$gm_fx/selftest.manifest.tsv"
  why=""
  [ "$gm_code" -eq 0 ] || why="nested run exited $gm_code, expected 0"
  gm_has '^PASS selftest.manifest  (5 cases of 4 blocks as listed)' || why="${why:+$why; }no 'PASS selftest.manifest  (5 cases of 4 blocks as listed)'"
  gm_has '^selftest: 6 passed, 0 failed' || why="${why:+$why; }trailer is not 'selftest: 6 passed, 0 failed'"
  verdict gate.manifest_ok "$why" "the fixture's 5 cases as listed: exit $gm_code"
fi

if [ -z "$FILTER" ] || [[ "gate.manifest_missing" == *"$FILTER"* ]]; then
  gm_m="$OUT/gate.manifest.missing.tsv"
  { cat "$gm_fx/selftest.manifest.tsv"; printf '010-fx-one.sh\tfx.gone\n'; } > "$gm_m"
  gm_run missing "$gm_m"
  why=""
  [ "$gm_code" -eq 1 ] || why="nested run exited $gm_code, expected 1"
  gm_has '^FAIL selftest.manifest.missing: .*fx.gone' || why="${why:+$why; }no 'FAIL selftest.manifest.missing' naming fx.gone"
  gm_has '^PASS selftest.manifest ' && why="${why:+$why; }PASS selftest.manifest printed for a listed case that never ran"
  verdict gate.manifest_missing "$why" "a listed case that did not run: exit $gm_code"
fi

if [ -z "$FILTER" ] || [[ "gate.manifest_unlisted" == *"$FILTER"* ]]; then
  gm_m="$OUT/gate.manifest.unlisted.tsv"
  grep -v 'fx.four' "$gm_fx/selftest.manifest.tsv" > "$gm_m"
  gm_run unlisted "$gm_m"
  why=""
  [ "$gm_code" -eq 1 ] || why="nested run exited $gm_code, expected 1"
  gm_has '^FAIL selftest.manifest.unlisted: .*fx.four.*--write-manifest' || why="${why:+$why; }no 'FAIL selftest.manifest.unlisted' naming fx.four and --write-manifest"
  verdict gate.manifest_unlisted "$why" "a case that ran and is not listed: exit $gm_code"
fi

if [ -z "$FILTER" ] || [[ "gate.manifest_duplicate" == *"$FILTER"* ]]; then
  TL_FX_DUP=1 gm_run duplicate "$gm_fx/selftest.manifest.tsv"
  why=""
  [ "$gm_code" -eq 1 ] || why="nested run exited $gm_code, expected 1"
  gm_has '^FAIL selftest.manifest.duplicate: .*fx.one' || why="${why:+$why; }no 'FAIL selftest.manifest.duplicate' naming fx.one"
  verdict gate.manifest_duplicate "$why" "a case name that ran twice: exit $gm_code"
fi

if [ -z "$FILTER" ] || [[ "gate.shard_union" == *"$FILTER"* ]]; then
  why=""
  for gm_n in 2 3; do
    gm_run "union$gm_n" "$gm_fx/selftest.manifest.tsv" --list --shard=1/$gm_n
    [ "$gm_code" -eq 0 ] || why="${why:+$why; }--list --shard=1/$gm_n exited $gm_code"
    gm_has '^\[block\]' && why="${why:+$why; }--list sourced a block"
    gm_lines="$(printf '%s\n' "$gm_out" | grep -c "^shard [0-9]*/$gm_n:")"
    [ "$gm_lines" -eq "$gm_n" ] || why="${why:+$why; }--list printed $gm_lines shard lines for $gm_n shards"
    for gm_b in 010-fx-one.sh 020-fx-two.sh 030-fx-win.sh 040-fx-heavy.sh; do
      gm_in="$(printf '%s\n' "$gm_out" | grep "^shard [0-9]*/$gm_n:" | grep -c " $gm_b\( \|\$\)")"
      [ "$gm_in" -eq 1 ] || why="${why:+$why; }$gm_b is in $gm_in of $gm_n shards"
    done
    gm_s1="$(printf '%s\n' "$gm_out" | grep -o "^shard [0-9]*/$gm_n:.* 010-fx-one.sh" | cut -d/ -f1)"
    gm_s2="$(printf '%s\n' "$gm_out" | grep -o "^shard [0-9]*/$gm_n:.* 020-fx-two.sh" | cut -d/ -f1)"
    [ -n "$gm_s1" ] && [ "$gm_s1" = "$gm_s2" ] || why="${why:+$why; }the needs pair 010/020 is split ($gm_s1, $gm_s2)"
    printf '%s\n' "$gm_out" | grep "^shard 1/$gm_n:" | grep -q ' 030-fx-win.sh' || why="${why:+$why; }the windowed block is not in shard 1/$gm_n"
  done
  verdict gate.shard_union "$why" "2 and 3 shards: every block in one shard, the needs pair together, the window in shard 1"
fi

if [ -z "$FILTER" ] || [[ "gate.shard_trailer" == *"$FILTER"* ]]; then
  gm_run trailer "$gm_fx/selftest.manifest.tsv" --shard=2/2
  why=""
  [ "$gm_code" -eq 0 ] || why="nested --shard=2/2 exited $gm_code, expected 0"
  gm_has '^selftest: 2 passed, 0 failed (shard 2/2;' || why="${why:+$why; }trailer is not 'selftest: 2 passed, 0 failed (shard 2/2;'"
  gm_has '^PASS fx.five' || why="${why:+$why; }fx.five (shard 2/2) did not run"
  gm_has '^PASS fx.one' && why="${why:+$why; }fx.one of shard 1/2 ran in shard 2/2"
  gm_has '^PASS selftest.manifest  (1 cases of 1 blocks as listed)' || why="${why:+$why; }the shard did not check only its own block"
  verdict gate.shard_trailer "$why" "shard 2/2 ran, counted and checked its one block: exit $gm_code"
fi
