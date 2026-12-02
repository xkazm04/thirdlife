#!/usr/bin/env bash
# Third Life rink core (engine/cores/rink): build, trace and prove against thirdjam's Unreal build.
#
#   engine/tools/rink.sh build [tree] [target]       godot-cpp (fetched into .tl/godot-cpp at a pinned commit) + the extension
#                                                    + the CLI; tree = thirdjam (HEAD, default) | thirdjam-t5 | all (HEAD debug + release,
#                                                    t5 debug); target = template_debug (default) | template_release
#   engine/tools/rink.sh trace <tree> <args...>      thirdjam's tournament commandlet run natively (rinkcli), its LogJamAI lines on stdout
#   engine/tools/rink.sh gdtrace <tree> <args...>    the same commandlet run inside Godot through the RinkCore extension (headless;
#                                                    thirdjam = the engine project, thirdjam-t5 = a scratch project in .tl/rink-t5-proj)
#   engine/tools/rink.sh ue <name> <args...>         the Unreal build's commandlet (one process; .tl/ue/<name>.txt = its LogJamAI lines)
#   engine/tools/rink.sh compare <a.txt> <b.txt>     PASS when equal line for line; else the first differing line (frame) and the count
#
# Args are thirdjam's: -cartridge=hockey.regular -seeds=1-10 -mode=playerbot -difficulty=pro [-player=regular -playersprint] -trace=1
# Env: TL_GODOT (Godot console exe; else .tl/local.json, as tl doctor), TL_UE (UnrealEditor-Cmd.exe), TL_THIRDJAM_RUN (the runnable
# Unreal project dir), TL_THIRDJAM_CONTENT (Content dir holding Cartridges/ for the native runs).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
NATIVE="$ROOT/engine/cores/rink/native"
BIN="$ROOT/engine/cores/rink/bin"
TL="$ROOT/.tl"
GODOT_CPP_COMMIT="7fd5c4bc3efda6487fd6e6486c50016faa622f92"   # godot-cpp master, 19 Nov 2026 (api 4.3..4.8)
UE="${TL_UE:-C:/Program Files/Epic Games/UE_5.9/Engine/Binaries/Win64/UnrealEditor-Cmd.exe}"
TJ_RUN="${TL_THIRDJAM_RUN:-C:/Users/kazda/kiro/third-life/.claude/worktrees/n23-teardown/.tl/tj-run/Game}"

. "$ROOT/engine/tools/lib/driver.sh"
godot_exe() { tl_godot || true; }   # TL_GODOT, .tl/local.json, the fallback, PATH (lib/driver.sh, as tl doctor finds it)

JAM_BUILD="$NATIVE/tools/jam_build.py"   # the one build recipe: JamCore's sources and the thirdlife tree, for the DLL and the lab alike
PATCHES="${TL_RINK_PATCHES:-$NATIVE/patches-thirdlife}"
winp() { cygpath -m "$1" 2>/dev/null || echo "$1"; }

# The build lock (cores-A, 1 Dec): every lab build and every thirdlife DLL build holds it, so concurrent checks (the Foreman's) never run
# scons in one objdir at once or remake the patched tree under a compile. A directory under .tl (mkdir is atomic, as world.sh's window
# lock); a holder that is gone is taken over.
RINK_LOCK="$TL/rink-build.lock"
rink_lock() {
  local waited=0 holder
  mkdir -p "$TL"
  while ! mkdir "$RINK_LOCK" 2>/dev/null; do
    holder="$(cat "$RINK_LOCK/pid" 2>/dev/null || true)"
    if [ -n "$holder" ] && ! tl_lock_alive "$holder"; then rm -rf "$RINK_LOCK"; continue; fi
    if [ "$waited" -ge 1800 ]; then echo "NOT RUN  rink $cmd: the build lock is held by process ${holder:-?} ($RINK_LOCK)"; return 2; fi
    sleep 2; waited=$((waited + 2))
  done
  echo $$ > "$RINK_LOCK/pid"; RINK_LOCK_HELD=1
  trap rink_unlock EXIT
}
rink_unlock() { [ -z "${RINK_LOCK_HELD:-}" ] || rm -rf "$RINK_LOCK"; RINK_LOCK_HELD=""; return 0; }
# the thirdlife tree (.tl/rink-thirdlife-core/thirdjam: native/thirdjam + $PATCHES), the one both builds compile; prints its line
thirdlife_tree() { python -I "$JAM_BUILD" --tree "$(winp "$PATCHES")" | tr -d '\r'; }
# lab_build [thirdlife]: rinklab.exe, or rinklab-thirdlife.exe from the thirdlife tree, under the lock. No scons call when the stamp of what
# the lab compiles (jam_build.py --lab-stamp: thirdjam, the shim, the rules reader, the lab's files, the patches) and the exe are the last
# build's. A real build adds a line to .tl/rink-lab-build.log. Sets LAB_WAS and LAB_NOW (the exe's sha1 before and after).
lab_build() {
  local v="${1:-}" exe objdir want args=()
  exe="$ROOT/engine/cores/rink/lab/bin/rinklab${v:+-$v}.exe"; objdir="$TL/rink-lab-obj${v:+-$v}"
  command -v scons >/dev/null 2>&1 || { echo "NOT RUN  rink lab-build${v:+-$v}: scons not found (pip install scons)"; return 2; }
  rink_lock || return $?
  LAB_WAS="$(sha1sum "$exe" 2>/dev/null | cut -c1-40)"; LAB_NOW="$LAB_WAS"
  if [ -n "$v" ]; then
    thirdlife_tree || { want=$?; rink_unlock; return $want; }
    args=(variant="$v" patches="$(winp "$PATCHES")")
  fi
  want="$(python -I "$JAM_BUILD" --lab-stamp "${v:--}" "$(winp "$PATCHES")" | tr -d '\r')" || { rink_unlock; echo "FAIL  rink lab-build${v:+-$v}: no stamp"; return 1; }
  if [ -n "$LAB_WAS" ] && [ "$want $LAB_WAS" = "$(cat "$objdir/build.stamp" 2>/dev/null)" ]; then
    rink_unlock; echo "PASS  rink lab-build${v:+-$v}: engine/cores/rink/lab/bin/rinklab${v:+-$v}.exe is up to date"; return 0
  fi
  rm -f "$objdir/build.stamp"
  scons -C "$ROOT/engine/cores/rink/lab" "${args[@]}" -j"$(nproc)" -Q >/dev/null || { rink_unlock; echo "FAIL  rink lab-build${v:+-$v}"; return 1; }
  LAB_NOW="$(sha1sum "$exe" | cut -c1-40)"
  mkdir -p "$objdir"; echo "$want $LAB_NOW" > "$objdir/build.stamp"
  echo "built ${v:-reference} $want" >> "$TL/rink-lab-build.log"
  rink_unlock
  echo "PASS  rink lab-build${v:+-$v}: engine/cores/rink/lab/bin/rinklab${v:+-$v}.exe"
}

content_for() {   # the cartridges the tree was written against
  if [ -n "${TL_THIRDJAM_CONTENT:-}" ]; then echo "$TL_THIRDJAM_CONTENT"; return; fi
  if [ "$1" = "thirdjam-t5" ]; then echo "$NATIVE/content-t5"; else echo "$NATIVE/content"; fi
}

cmd="${1:-}"; shift || true
case "$cmd" in
  build)
    tree="${1:-thirdjam}"; target="${2:-template_debug}"
    if [ "$tree" = all ]; then
      "$0" build thirdjam template_debug && "$0" build thirdjam template_release && "$0" build thirdjam-t5 template_debug || exit $?
      # round 5: the thirdlife core (thirdjam + native/patches-thirdlife, lane K8) when its patches are there
      if ls "${TL_RINK_PATCHES:-$NATIVE/patches-thirdlife}"/*.patch >/dev/null 2>&1; then
        "$0" build thirdlife template_debug && "$0" build thirdlife template_release || exit $?
      else
        echo "NOT BUILT  rink build thirdlife: no patches in native/patches-thirdlife (the variant waits for lane K8)"
      fi
      exit 0
    fi
    mkdir -p "$TL"
    if [ "$tree" = thirdlife ]; then   # the patched tree first, under the lock: a patch that does not apply fails here, before anything is fetched
      rink_lock || exit $?
      thirdlife_tree || exit $?
    fi
    if [ ! -d "$TL/godot-cpp/.git" ]; then
      git clone --quiet https://github.com/godotengine/godot-cpp "$TL/godot-cpp" || { echo "NOT RUN  rink build: godot-cpp could not be fetched"; exit 2; }
    fi
    if [ "$(git -C "$TL/godot-cpp" rev-parse HEAD)" != "$GODOT_CPP_COMMIT" ]; then
      git -C "$TL/godot-cpp" fetch --quiet origin "$GODOT_CPP_COMMIT" || git -C "$TL/godot-cpp" fetch --quiet --unshallow origin || true
      git -C "$TL/godot-cpp" checkout --quiet "$GODOT_CPP_COMMIT" || { echo "NOT RUN  rink build: godot-cpp $GODOT_CPP_COMMIT not available"; exit 2; }
    fi
    G="$(godot_exe)"
    [ -n "$G" ] || { echo "NOT RUN  rink build: no Godot console exe (tl doctor)"; exit 2; }
    API="$TL/rink-api/extension_api.json"
    if [ ! -f "$API" ]; then mkdir -p "$TL/rink-api"; (cd "$TL/rink-api" && "$G" --headless --dump-extension-api >/dev/null 2>&1); fi
    (cd "$NATIVE" && scons -j"$(nproc)" platform=windows target="$target" custom_api_file="$(cygpath -m "$API" 2>/dev/null || echo "$API")" tree="$tree" cli=yes ${TL_RINK_PATCHES:+patches="$(cygpath -m "$TL_RINK_PATCHES" 2>/dev/null || echo "$TL_RINK_PATCHES")"})       || { echo "FAIL  rink build $tree $target"; exit 1; }
    # Godot 4.7.2 segfaults at exit when a filesystem scan discovers a GDExtension for the first time (any extension, a hello
    # world too); listing it in .godot/extension_list.cfg before the first import loads it at startup instead.
    if [ "$tree" = thirdjam ]; then
      mkdir -p "$ROOT/engine/.godot"
      grep -qx "res://cores/rink/rink_core.gdextension" "$ROOT/engine/.godot/extension_list.cfg" 2>/dev/null         || echo "res://cores/rink/rink_core.gdextension" >> "$ROOT/engine/.godot/extension_list.cfg"
    fi
    # round 5: the thirdlife core's .gdextension is written beside its library (never before it: a .gdextension without its library
    # errors on every engine start); the kernel opens RinkCoreThirdlife for a cartridge with a rules sidecar (TLCores.open, 1.29).
    if [ "$tree" = thirdlife ]; then
      printf '[configuration]
entry_symbol = "rink_core_thirdlife_init"
compatibility_minimum = "4.7"

[libraries]
windows.debug.x86_64 = "res://cores/rink/bin/rink_core_thirdlife.windows.template_debug.x86_64.dll"
windows.release.x86_64 = "res://cores/rink/bin/rink_core_thirdlife.windows.template_release.x86_64.dll"
' > "$ROOT/engine/cores/rink/rink_core_thirdlife.gdextension"
      mkdir -p "$ROOT/engine/.godot"
      grep -qx "res://cores/rink/rink_core_thirdlife.gdextension" "$ROOT/engine/.godot/extension_list.cfg" 2>/dev/null         || echo "res://cores/rink/rink_core_thirdlife.gdextension" >> "$ROOT/engine/.godot/extension_list.cfg"
    fi
    echo "PASS  rink build $tree $target"
    ;;
  tests)   # round 5: thirdjam's own tests (Jam.*, Bar.*) and our re-typed JamGame button rules (TL.Controls.*) natively; args = name filters
    G="$(godot_exe)"; API="$TL/rink-api/extension_api.json"
    [ -f "$API" ] || { echo "NOT RUN  rink tests: run bash engine/tools/rink.sh build first (no extension api dump)"; exit 2; }
    (cd "$NATIVE" && scons -j"$(nproc)" platform=windows target=template_debug custom_api_file="$(cygpath -m "$API" 2>/dev/null || echo "$API")" tree=thirdjam tests=yes skip_tests=VisualSwapTests.cpp) >"$TL/rink-tests-build.log" 2>&1 || { echo "FAIL  rink tests: the build failed ($TL/rink-tests-build.log)"; exit 1; }
    out="$("$BIN/rinktest-thirdjam.exe" "$(cygpath -m "$NATIVE/content" 2>/dev/null || echo "$NATIVE/content")" "$@" 2>&1 | tr -d '\r' || true)"
    echo "$out" | grep '^FAIL' || true
    last="$(echo "$out" | grep '^RINKTEST' | tail -1 || true)"
    p="$(echo "$last" | sed -n 's/.*passed=\([0-9]*\).*/\1/p')"; t="$(echo "$last" | sed -n 's/.*total=\([0-9]*\).*/\1/p')"
    if [ -n "$t" ] && [ "$t" -gt 0 ] && [ "$p" = "$t" ]; then echo "PASS  rink tests: $p of $t"; exit 0; fi
    echo "FAIL  rink tests: ${last:-no RINKTEST line (the run stopped)}"; exit 1
    ;;
  trace)
    tree="${1:-thirdjam}"; shift || true
    "$BIN/rinkcli-$tree.exe" "$(content_for "$tree")" "$@" | grep "LogJamAI: Display:" | sed 's/^.*LogJamAI: Display: //' | tr -d '\r'
    ;;
  gdtrace)
    tree="${1:-thirdjam}"; shift || true
    G="$(godot_exe)"
    out="$TL/gdtrace.$$.txt"
    if [ "$tree" = thirdjam ]; then
      proj="$ROOT/engine"; script="res://cores/rink/tools/rink_trace.gd"
    else
      proj="$TL/rink-t5-proj"; script="res://tools/rink_trace.gd"
      mkdir -p "$proj/bin" "$proj/tools" "$proj/.godot"
      cp "$BIN/rink_core_t5.windows.template_debug.x86_64.dll" "$proj/bin/"
      cp "$ROOT/engine/cores/rink/tools/rink_trace.gd" "$proj/tools/"
      printf 'config_version=5

[application]
config/name="rink-t5-proof"
' > "$proj/project.godot"
      printf '[configuration]
entry_symbol = "rink_core_init"
compatibility_minimum = "4.7"

[libraries]
windows.debug.x86_64 = "res://bin/rink_core_t5.windows.template_debug.x86_64.dll"
' > "$proj/rink_core_t5.gdextension"
      echo "res://rink_core_t5.gdextension" > "$proj/.godot/extension_list.cfg"
    fi
    "$G" --headless --path "$proj" --script "$script" -- "--content=$(cygpath -m "$(content_for "$tree")" 2>/dev/null || content_for "$tree")"       "--out=$(cygpath -m "$out" 2>/dev/null || echo "$out")" "$@" >/dev/null 2>&1 || true
    tr -d '' < "$out" 2>/dev/null; rm -f "$out"
    ;;
  ue)
    name="$1"; shift
    mkdir -p "$TL/ue"
    "$UE" "$TJ_RUN/ThirdJam.uproject" -run=JamTournament "$@" -nullrhi -Multiprocess -unattended -stdout -abslog="$(cygpath -m "$TL/ue/$name.log" 2>/dev/null || echo "$TL/ue/$name.log")" > "$TL/ue/$name.stdout" 2>&1 || true
    grep "LogJamAI: Display:" "$TL/ue/$name.stdout" | sed 's/^.*LogJamAI: Display: //' | tr -d '\r' > "$TL/ue/$name.txt"
    rm -f "$TL/ue/$name.stdout"
    echo "ue $name: $(wc -l < "$TL/ue/$name.txt") lines"
    ;;
  compare)
    a="$1"; b="$2"
    na=$(wc -l < "$a"); nb=$(wc -l < "$b")
    if [ "$na" -eq 0 ]; then echo "FAIL  compare: $a is empty (a stopped run)"; exit 1; fi
    if cmp -s "$a" "$b"; then echo "PASS  compare: $na of $na lines identical ($(basename "$a") = $(basename "$b"))"; exit 0; fi
    ln=$(cmp "$a" "$b" 2>&1 | sed -n 's/.*line \([0-9]*\).*/\1/p' || true)
    nd=$(diff "$a" "$b" 2>/dev/null | grep -c '^<' || true)
    fr=$(sed -n "${ln:-1}p" "$a" | sed -n 's/^TRACE f=\([0-9]*\).*/\1/p')
    echo "FAIL  compare: $na vs $nb lines; $nd lines of $(basename "$a") differ; first difference at line ${ln:-?}${fr:+ (frame $fr)}: $(sed -n "${ln:-1}p" "$a" | cut -c1-100)"
    exit 1
    ;;
  # ---- lane K4 (reference): the lab runner and the balance harness (engine/cores/rink/lab; measurement only) ----
  #   engine/tools/rink.sh lab-build                 rinklab.exe: thirdjam's JamCore (native/thirdjam, unchanged) + the lab's input filter and probes
  #                                                  (MSVC through SCons; godot-cpp is not needed)
  #   engine/tools/rink.sh balance [--update]        the ladder, five ablations and the tempo probes against lab/balance.baseline.json
  #   engine/tools/rink.sh lab <match|gym> <args>    rinklab.exe with the content dir filled in (e.g. lab match -seeds=1-10 -difficulty=pro -player=good -remove=pass)
  lab-build)
    lab_build || exit $?
    # H1b: a new lab measures the house and base cartridges once now, so a job's first check reads the cache (check-warm)
    [ "${TL_RINK_WARM:-1}" = 0 ] || [ "$LAB_WAS" = "$LAB_NOW" ] || "$0" check-warm
    ;;
  lab)   # the lab is built first, always (lab_build: a no-op when nothing it compiles changed), so it never measures stale code
    lab_build >/dev/null || { echo "NOT RUN  rink lab: rinklab.exe could not be built"; exit 2; }
    mode="${1:-match}"; shift || true
    "$ROOT/engine/cores/rink/lab/bin/rinklab.exe" "$mode" "$(cygpath -m "$NATIVE/content" 2>/dev/null || echo "$NATIVE/content")" "$@" | grep -E '^({|TRACE )'
    ;;
  balance)
    lab_build || { echo "NOT RUN  rink balance: rinklab.exe could not be built"; exit 2; }
    node "$ROOT/engine/cores/rink/lab/balance.mjs" "$@"
    ;;
  # ---- lane K8 (balance): the thirdlife variant of the lab (native/thirdjam + native/patches-thirdlife, built from a copy; measurement only) ----
  #   engine/tools/rink.sh lab-build-thirdlife            rinklab-thirdlife.exe: the thirdlife core's own patched tree (native/tools/jam_build.py,
  #                                                       TL_RINK_PATCHES as rink.sh build thirdlife) + the lab
  #   engine/tools/rink.sh lab-thirdlife <match|gym> ...  rinklab-thirdlife.exe with the content dir filled in (-cartridge=hockey.thirdlife -plan=regular ...)
  #   engine/tools/rink.sh balance-thirdlife --parity     hockey.regular on the patched tree against the REFERENCE baseline: every switch off = thirdjam, hash for hash
  #   engine/tools/rink.sh balance-thirdlife [--update]   hockey.thirdlife against lab/balance.thirdlife.baseline.json (its own change detector)
  lab-build-thirdlife)
    lab_build thirdlife || exit $?
    [ "${TL_RINK_WARM:-1}" = 0 ] || [ "$LAB_WAS" = "$LAB_NOW" ] || "$0" check-warm
    ;;
  lab-thirdlife)
    "$0" lab-build-thirdlife >/dev/null || { echo "NOT RUN  rink lab-thirdlife: rinklab-thirdlife.exe could not be built"; exit 2; }
    mode="${1:-match}"; shift || true
    "$ROOT/engine/cores/rink/lab/bin/rinklab-thirdlife.exe" "$mode" "$(cygpath -m "$NATIVE/content" 2>/dev/null || echo "$NATIVE/content")" "$@" | grep -E '^({|TRACE )'
    ;;
  balance-thirdlife)
    "$0" lab-build-thirdlife || { echo "NOT RUN  rink balance-thirdlife: rinklab-thirdlife.exe could not be built"; exit 2; }
    if [ "${1:-}" = "--parity" ]; then
      shift
      node "$ROOT/engine/cores/rink/lab/balance.mjs" --exe engine/cores/rink/lab/bin/rinklab-thirdlife.exe --cartridge hockey.regular "$@"
    else
      node "$ROOT/engine/cores/rink/lab/balance.mjs" --exe engine/cores/rink/lab/bin/rinklab-thirdlife.exe --cartridge hockey.thirdlife         --baseline engine/cores/rink/lab/balance.thirdlife.baseline.json "$@"
    fi
    ;;
  # ---- lane E2 (cartridge): a measured check of a cartridge before a person plays it ----
  #   engine/tools/rink.sh check-cartridge <file.cartridge.json> [--rules <file.rules.json>] [--seeds N] [--plan-seeds M] [--json-only]
  #   thirdjam's validator, then the lab plays it headless (thirdjam's regular playtester with sprint, N seeds a level, and the planning
  #   hand, M seeds a level, at rookie / pro / all_star) and says what a person will meet; a tl.rink.check/1 JSON line last
  #   [--against <before.cartridge.json> [--against-rules <file>]] (cores-B): also plays the cartridge before a change through the same
  #   lab and pairs the two seed by seed: per level what moved and whether it could be noise (`against` in the JSON line)
  #   An option the check does not read is NOT RUN (exit 2), never ignored.
  check-cartridge)
    # the lab is built first, always (a no-op when nothing it compiles changed): a patch or lab change is never measured by an older exe
    if [ -n "${TL_RINKLAB_EXE:-}" ]; then :   # a stand-in lab (the Foreman's tests): nothing to build
    elif [[ " $* " == *" --rules "* ]]; then
      cc_b="$(lab_build thirdlife)" || { echo "NOT RUN  rink check-cartridge: rinklab-thirdlife.exe could not be built ($(echo "$cc_b" | grep -m1 'FAIL\|NOT' | cut -c1-200))"; exit 2; }
    else
      cc_b="$(lab_build)" || { echo "NOT RUN  rink check-cartridge: rinklab.exe could not be built ($(echo "$cc_b" | grep -m1 'FAIL\|NOT' | cut -c1-200))"; exit 2; }
    fi
    node "$ROOT/engine/cores/rink/lab/check_cartridge.mjs" "$@"
    ;;
  # ---- H1b of 25 Nov: the check's cache warmed ----
  #   engine/tools/rink.sh check-warm    the measured check, as the Foreman runs it (--defects), of the house game's cartridge
  #   (packs/hokej) and every base's (templates/*/data/*.cartridge.json), each with its rules file when it has one, so their
  #   results are in .tl/check-cartridge-cache/ before a job asks: a job's first lint then waits seconds, not minutes.
  #   lab-build and lab-build-thirdlife run it when the exe they built is new (TL_RINK_WARM=0 skips it).
  check-warm)
    export TL_RINK_WARM=0
    cw_n=0; cw_cached=0; cw_bad=""
    for cw_f in "$ROOT"/engine/packs/hokej/data/hockey.thirdlife.cartridge.json "$ROOT"/engine/templates/*/data/*.cartridge.json; do
      [ -f "$cw_f" ] || continue
      cw_r="${cw_f%.cartridge.json}.rules.json"
      cw_p="$(cygpath -m "$cw_f" 2>/dev/null || echo "$cw_f")"
      if [ -f "$cw_r" ]; then cw_line="$("$0" check-cartridge "$cw_p" --rules "$(cygpath -m "$cw_r" 2>/dev/null || echo "$cw_r")" --defects --toys --json-only | tail -1)"
      else cw_line="$("$0" check-cartridge "$cw_p" --defects --toys --json-only | tail -1)"; fi
      cw_n=$((cw_n + 1))
      case "$cw_line" in
        *'"cached":true'*) cw_cached=$((cw_cached + 1)) ;;
        *'"ran":true'*) ;;
        *) cw_bad="$cw_bad ${cw_f#$ROOT/}" ;;
      esac
    done
    [ "$cw_n" -gt 0 ] || { echo "NOT RUN  rink check-warm: no house or base cartridge found"; exit 2; }
    [ -z "$cw_bad" ] || { echo "FAIL  rink check-warm: not measured:$cw_bad"; exit 1; }
    echo "PASS  rink check-warm: $cw_n cartridge(s) in the cache ($((cw_n - cw_cached)) measured now, $cw_cached already there)"
    ;;
  *)
    sed -n '2,15p' "$0"; exit 2 ;;
esac
