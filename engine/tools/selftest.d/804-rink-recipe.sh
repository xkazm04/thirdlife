# Rink recipe (challenge-2026-12-01 cores-A): the GDExtension and the lab (rinklab) are built by one recipe, native/tools/jam_build.py.
#   rink.recipe.one_source_list  jam_build.py --sources lists JamCore's 16 sources (17 with Private/JamPassFate.cpp); neither SConstruct spells them
#   rink.recipe.one_tree         the DLL build (its SConstruct, dry run) and rink.sh lab-build-thirdlife make one tree, .tl/rink-thirdlife-core/thirdjam
#   rink.recipe.rules_schema     rinklab-thirdlife refuses a rules sidecar with no schema in the game's words (RinkGlue::LoadRules)
#   rink.recipe.hokej_check      GUARD: the house game's measured check line is the one recorded before the recipe (but `seconds`)
#   rink.recipe.parity           GUARD: rink.sh balance-thirdlife --parity and rink.sh balance equal lab/balance.baseline.json
#   rink.recipe.stale_lab        TL_RINK_PATCHES with a new switch: check-cartridge rebuilds the lab from that patch set before it measures
#   rink.recipe.concurrent       two check-cartridge runs against a stale lab: one rebuild (the build lock + stamp), both measure, sconsign intact
#   rink.recipe.bad_patch        a patch that does not apply: rink.sh build thirdlife and lab-build-thirdlife FAIL naming it; the lab exe is not rewritten
#   rink.recipe.bin_untouched    GUARD: no file under engine/cores/rink/bin changed while this block ran (no tracked DLL is rebuilt)
# MSVC + scons, no Godot. The balance runs use --jobs 2 (the machine budget of 2 Dec: k=2). A missing compiler or godot-cpp is a FAIL that names it, never a pass. Lab rebuilds and two balance runs: minutes.
rr_cases="rink.recipe.one_source_list rink.recipe.one_tree rink.recipe.rules_schema rink.recipe.hokej_check rink.recipe.parity rink.recipe.stale_lab rink.recipe.concurrent rink.recipe.bad_patch rink.recipe.bin_untouched"
if [ -z "$FILTER" ] || [[ "$rr_cases" == *"$FILTER"* ]]; then
  rr_on() { [ -z "$FILTER" ] || [[ "$1" == *"$FILTER"* ]]; }
  rr_w() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
  rr_root="$(cd "$HERE/../.." && pwd)"
  rr_rink="$rr_root/engine/cores/rink"
  rr_sh="$HERE/rink.sh"
  rr_exe="$rr_rink/lab/bin/rinklab-thirdlife.exe"
  rr_cart="$(rr_w "$rr_rink/native/content/Cartridges/hockey.regular.cartridge.json")"
  rr_dir="$OUT/rink-recipe"
  rm -rf "$rr_dir"; mkdir -p "$rr_dir"
  rr_bin_before="$(cd "$rr_rink/bin" && sha1sum ./* 2>/dev/null)"
  # three patch sets beside the real one: + a no-op switch (0099), + a comment (0097, a lab made stale), + a patch that does not apply
  rr_set() { mkdir -p "$rr_dir/$1" && cp "$rr_rink/native/patches-thirdlife/"*.patch "$rr_dir/$1/"; }
  rr_set p-noop; rr_set p-stale; rr_set p-bad
  # (context on both sides of a hunk: patch anchors a hunk with context on one side only at the file's start or end)
  printf -- '--- a/thirdjam/Public/JamCartridge.h\n+++ b/thirdjam/Public/JamCartridge.h\n@@ -723,2 +723,3 @@\n \tconst std::string K(Key ? Key : "");\n+\tif (K == "selftest_noop") { return true; }   // 0099 (selftest)\n \t// one line per patch, below\n' > "$rr_dir/p-noop/0099-selftest.patch"
  printf -- '--- a/thirdjam/Public/JamCartridge.h\n+++ b/thirdjam/Public/JamCartridge.h\n@@ -723,2 +723,3 @@\n \tconst std::string K(Key ? Key : "");\n+\t// 0097 (selftest): a lab made stale on purpose\n \t// one line per patch, below\n' > "$rr_dir/p-stale/0097-selftest.patch"
  # (its removed line must match exactly: patch's fuzz forgives a wrong context line, never a wrong removed one)
  printf -- '--- a/thirdjam/Public/JamCartridge.h\n+++ b/thirdjam/Public/JamCartridge.h\n@@ -1,2 +1,2 @@\n \tconst std::string K(Key ? Key : "");\n-\t// one line per patch, ABOVE (a line thirdjam does not have)\n+\t// one line per patch, below\n' > "$rr_dir/p-bad/0099-selftest.patch"
  printf '{"schema":"tl.rink.rules/1","rules":{"selftest_noop":1}}\n' > "$rr_dir/noop.rules.json"
  printf '{"schema":"tl.rink.rules/1","rules":{"net_carry_wall":true}}\n' > "$rr_dir/ok.rules.json"
  rr_dirty=""   # set when a case built the lab from a patch set that is not native/patches-thirdlife

  if rr_on rink.recipe.one_source_list; then
    why=""; note=""
    for rr_t in thirdjam thirdjam-t5; do
      [ -d "$rr_rink/native/$rr_t" ] || continue
      rr_n="$(python -I "$rr_rink/native/tools/jam_build.py" --sources "$(rr_w "$rr_rink/native/$rr_t")" 2>&1 | tr -d '\015' | grep -c '\.cpp$' || true)"
      rr_want=16; [ -f "$rr_rink/native/$rr_t/Private/JamPassFate.cpp" ] && rr_want=17
      [ "$rr_n" = "$rr_want" ] || why="${why:+$why; }jam_build.py --sources $rr_t lists ${rr_n:-0} sources, want $rr_want"
      note="${note:+$note, }$rr_t $rr_n"
    done
    for rr_s in native/SConstruct lab/SConstruct; do
      rr_c="$(grep -c 'Private/JamSim.cpp' "$rr_rink/$rr_s" || true)"
      [ "$rr_c" = 0 ] || why="${why:+$why; }$rr_s spells the source list itself ($rr_c x Private/JamSim.cpp)"
    done
    verdict rink.recipe.one_source_list "$why" "sources: $note; both SConstructs read jam_build.py"
  fi

  if rr_on rink.recipe.one_tree; then
    why=""; note=""
    rm -rf "$rr_root/.tl/rink-thirdlife"   # the lab's second tree of before the recipe
    rr_lab="$(TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" lab-build-thirdlife 2>&1 | tr -d '\015')"
    rr_lt="$(echo "$rr_lab" | grep -m1 '^PASS  thirdlife tree:' || true)"
    [ -n "$rr_lt" ] || why="lab-build-thirdlife printed no tree line: $(echo "$rr_lab" | tail -2 | tr '\n' ' ')"
    echo "$rr_lab" | grep -q '^PASS  rink lab-build-thirdlife' || why="${why:+$why; }lab-build-thirdlife did not pass: $(echo "$rr_lab" | grep -m1 'FAIL\|NOT RUN')"
    if [ ! -f "$rr_root/.tl/godot-cpp/SConstruct" ] || [ ! -f "$rr_root/.tl/rink-api/extension_api.json" ]; then
      why="${why:+$why; }the DLL side needs godot-cpp and the api dump (bash engine/tools/rink.sh build)"
    else
      # the DLL build's own SConstruct, as a dry run (scons -n): it makes its tree and compiles nothing, so no tracked DLL is written
      rr_dll="$(timeout 600 scons -n -Q -C "$rr_rink/native" platform=windows target=template_debug tree=thirdlife \
        custom_api_file="$(rr_w "$rr_root/.tl/rink-api/extension_api.json")" 2>&1 | tr -d '\015')" || why="${why:+$why; }the DLL SConstruct dry run failed: $(echo "$rr_dll" | grep -m1 '\*\*\*')"
      rr_dt="$(echo "$rr_dll" | grep -m1 'thirdlife tree:' || true)"
      [ "${rr_dt##* (}" = "${rr_lt##* (}" ] || why="${why:+$why; }two trees: the DLL's '${rr_dt:-none}' vs the lab's '${rr_lt:-none}'"
    fi
    [[ "$rr_lt" == *"(.tl/rink-thirdlife-core/thirdjam)" ]] || why="${why:+$why; }the lab's tree is not .tl/rink-thirdlife-core/thirdjam: ${rr_lt:-none}"
    [ ! -e "$rr_root/.tl/rink-thirdlife/src" ] || why="${why:+$why; }.tl/rink-thirdlife/src was made (a second tree)"
    [ -z "$(git -C "$rr_root" ls-files engine/cores/rink/lab/thirdlife-tree.sh)" ] || why="${why:+$why; }lab/thirdlife-tree.sh is still tracked"
    verdict rink.recipe.one_tree "$why" "${rr_lt#PASS  }"
  fi

  if rr_on rink.recipe.rules_schema; then
    why=""; note=""
    TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" lab-build-thirdlife >/dev/null 2>&1 || why="rink.sh lab-build-thirdlife failed"
    mkdir -p "$rr_dir/content" && cp -r "$rr_rink/native/content/"* "$rr_dir/content/"
    cp "$rr_rink/native/content/Cartridges/hockey.regular.cartridge.json" "$rr_dir/content/Cartridges/tlx.cartridge.json"
    printf '{"rules":{"net_carry_wall":true}}\n' > "$rr_dir/content/Cartridges/tlx.rules.json"
    rr_o="$(timeout 300 "$rr_exe" match "$(rr_w "$rr_dir/content")" -cartridge=tlx -seeds=1-1 -difficulty=pro -player=regular 2>&1 | tr -d '\015'; echo "RRRC ${PIPESTATUS[0]}")"
    rr_rc="$(echo "$rr_o" | sed -n 's/^RRRC //p' | tail -1)"
    rr_words='rules file: no schema (want "tl.rink.rules/1")'
    grep -qF 'rules file: no schema (want \"tl.rink.rules/1\")' "$rr_rink/native/glue/rink_rules.cpp" || why="${why:+$why; }RinkGlue::LoadRules no longer says: $rr_words"
    [ "${rr_rc:-0}" != 0 ] || why="${why:+$why; }the lab played a match on a rules file the game refuses (exit 0)"
    echo "$rr_o" | grep -qF "$rr_words" || why="${why:+$why; }the lab did not say '$rr_words': $(echo "$rr_o" | grep -m1 'FAIL' || echo none)"
    verdict rink.recipe.rules_schema "$why" "exit ${rr_rc:-?}: $(echo "$rr_o" | grep -m1 '^FAIL rinklab' | cut -c1-100)"
  fi

  if rr_on rink.recipe.hokej_check; then
    why=""; note=""
    # recorded on 1 Dec 2026 at 39cfd13d (before the recipe): the line's sha1 without "seconds", and the files it measured
    rr_want="be846d4a92cf17292f28720deaa26121b39101c0"
    rr_hk="$rr_root/engine/packs/hokej/data"
    rr_in="$(cat "$rr_hk/hockey.thirdlife.cartridge.json" "$rr_hk/hockey.thirdlife.rules.json" | tr -d '\015' | sha1sum | cut -c1-12)"
    rr_l="$(TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" check-cartridge "$(rr_w "$rr_hk/hockey.thirdlife.cartridge.json")" --rules "$(rr_w "$rr_hk/hockey.thirdlife.rules.json")" \
      --defects --toys --json-only --no-cache 2>/dev/null | tr -d '\015' | tail -1)"
    rr_got="$(echo "$rr_l" | sed 's/,"seconds":[0-9.]*//' | sha1sum | cut -c1-40)"
    if [ "$rr_in" != "47bddd41fff7" ]; then why="the house files changed since the line was recorded (inputs $rr_in): re-record rr_want in this block"
    elif [ "$rr_got" != "$rr_want" ]; then why="the line moved ($rr_got, want $rr_want): $(echo "$rr_l" | cut -c1-160)"; fi
    verdict rink.recipe.hokej_check "$why" "line $rr_got"
  fi

  if rr_on rink.recipe.parity; then
    why=""; note=""
    rr_p="$(TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" balance-thirdlife --parity --jobs 2 2>&1 | tr -d '\015' | grep -m1 '^PASS  balance\|^FAIL  balance\|^NOT RUN' || true)"
    rr_b="$(TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" balance --jobs 2 2>&1 | tr -d '\015' | grep -m1 '^PASS  balance\|^FAIL  balance\|^NOT RUN' || true)"
    [[ "$rr_p" == "PASS  balance:"* ]] || why="balance-thirdlife --parity: ${rr_p:-no line (the run stopped)}"
    [[ "$rr_b" == "PASS  balance:"* ]] || why="${why:+$why; }balance: ${rr_b:-no line (the run stopped)}"
    verdict rink.recipe.parity "$why" "$(echo "$rr_p" | cut -c8-90)"
  fi

  if rr_on rink.recipe.stale_lab; then
    why=""; note=""; rr_dirty=1
    rr_l="$(TL_RINK_PATCHES="$(rr_w "$rr_dir/p-noop")" TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" check-cartridge "$rr_cart" --rules "$(rr_w "$rr_dir/noop.rules.json")" \
      --seeds 1 --plan-seeds 0 --no-cache --json-only 2>/dev/null | tr -d '\015'; echo "RRRC ${PIPESTATUS[0]}")"
    rr_rc="$(echo "$rr_l" | sed -n 's/^RRRC //p' | tail -1)"; rr_j="$(echo "$rr_l" | grep '^{' | tail -1)"
    [[ "$rr_j" == *'"ok":true'* && "$rr_j" == *'"ran":true'* ]] || why="the check did not measure on the new patch set (exit ${rr_rc:-?}): $(echo "$rr_l" | grep -v '^RRRC' | grep -o '"problems":\[[^]]*\]\|"why":"[^"]*"\|^NOT RUN.*\|^FAIL.*' | head -1 | cut -c1-200)"
    [ "$rr_rc" = 0 ] || why="${why:-exit $rr_rc}"
    verdict rink.recipe.stale_lab "$why" "$(echo "$rr_j" | cut -c1-60)"
  fi

  if rr_on rink.recipe.concurrent; then
    why=""; note=""; rr_dirty=1
    rr_log="$rr_root/.tl/rink-lab-build.log"
    rr_n0="$(cat "$rr_log" 2>/dev/null | wc -l)"
    for rr_k in a b; do
      ( TL_RINK_PATCHES="$(rr_w "$rr_dir/p-stale")" TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" check-cartridge "$rr_cart" --rules "$(rr_w "$rr_dir/ok.rules.json")" \
          --seeds 1 --plan-seeds 0 --no-cache --json-only > "$rr_dir/conc.$rr_k.txt" 2>&1; echo $? > "$rr_dir/conc.$rr_k.rc" ) &
    done
    wait
    rr_n1="$(cat "$rr_log" 2>/dev/null | wc -l)"
    [ $((rr_n1 - rr_n0)) = 1 ] || why="$((rr_n1 - rr_n0)) lab rebuilds for two concurrent checks, want 1"
    for rr_k in a b; do
      rr_j="$(tr -d '\015' < "$rr_dir/conc.$rr_k.txt" | grep '^{' | tail -1)"
      [[ "$rr_j" == *'"ok":true'* && "$rr_j" == *'"ran":true'* ]] || why="${why:+$why; }run $rr_k did not measure (exit $(cat "$rr_dir/conc.$rr_k.rc")): $(tr -d '\015' < "$rr_dir/conc.$rr_k.txt" | tail -1 | cut -c1-120)"
    done
    # sconsign intact: a dry run of the same lab build reads the build state and finds nothing to do
    rr_d="$(timeout 600 scons -n -Q -C "$rr_rink/lab" variant=thirdlife patches="$(rr_w "$rr_dir/p-stale")" 2>&1 | tr -d '\015')" || why="${why:+$why; }the lab's dry run failed: $(echo "$rr_d" | grep -m1 '\*\*\*')"
    echo "$rr_d" | grep -q 'is up to date' && ! echo "$rr_d" | grep -q '^cl \|^link ' || why="${why:+$why; }after the two runs the lab is not up to date for scons: $(echo "$rr_d" | grep -m1 '^cl \|^link \|\*\*\*' | cut -c1-100)"
    verdict rink.recipe.concurrent "$why" "$((rr_n1 - rr_n0)) rebuild(s); both runs measured"
  fi

  if rr_on rink.recipe.bad_patch; then
    why=""; note=""; rr_dirty=1
    rr_s0="$(sha1sum "$rr_exe" 2>/dev/null | cut -c1-40)"
    # target selftest_none: godot-cpp refuses it, so even a patch set that applied could never write a DLL from this case
    rr_bo="$(TL_RINK_PATCHES="$(rr_w "$rr_dir/p-bad")" timeout 1800 bash "$rr_sh" build thirdlife selftest_none 2>&1 | tr -d '\015'; echo "RRRC ${PIPESTATUS[0]}")"
    rr_lo="$(TL_RINK_PATCHES="$(rr_w "$rr_dir/p-bad")" TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" lab-build-thirdlife 2>&1 | tr -d '\015'; echo "RRRC ${PIPESTATUS[0]}")"
    for rr_k in build:"$rr_bo" lab-build-thirdlife:"$rr_lo"; do
      rr_c="${rr_k%%:*}"; rr_t="${rr_k#*:}"
      rr_rc="$(echo "$rr_t" | sed -n 's/^RRRC //p' | tail -1)"
      [ "${rr_rc:-0}" != 0 ] || why="${why:+$why; }rink.sh $rr_c passed on a patch that does not apply"
      echo "$rr_t" | grep -q 'FAIL.*0099-selftest.patch' || why="${why:+$why; }rink.sh $rr_c did not name 0099: $(echo "$rr_t" | grep -m1 'PASS\|FAIL' | cut -c1-100)"
    done
    [ "$(sha1sum "$rr_exe" 2>/dev/null | cut -c1-40)" = "$rr_s0" ] || why="${why:+$why; }rinklab-thirdlife.exe was rewritten from a half-patched tree"
    verdict rink.recipe.bad_patch "$why" "$(echo "$rr_lo" | grep -m1 'FAIL' | cut -c1-100)"
  fi

  # leave the lab and the tree built from native/patches-thirdlife again
  [ -z "$rr_dirty" ] || TL_RINK_WARM=0 timeout 1800 bash "$rr_sh" lab-build-thirdlife >/dev/null 2>&1 || true

  if rr_on rink.recipe.bin_untouched; then
    why=""
    rr_bin_after="$(cd "$rr_rink/bin" && sha1sum ./* 2>/dev/null)"
    [ "$rr_bin_after" = "$rr_bin_before" ] || why="engine/cores/rink/bin changed: $(diff <(echo "$rr_bin_before") <(echo "$rr_bin_after") | grep '^[<>]' | head -2 | tr '\n' ' ')"
    verdict rink.recipe.bin_untouched "$why" "$(echo "$rr_bin_after" | wc -l) files, the same bytes"
  fi
fi
