#!/bin/bash
# Kernel self-test: bash engine/tools/selftest.sh [--block=NNN[,NNN]] [--failed] [name-filter] (or tl.sh selftest ...).
# One PASS/FAIL line per case; exit code 0 only when every case passed, 2 when the filter selected no case (could not run).
#   --block=NNN[,NNN]  source only these blocks (number, or file name) and the blocks their "# needs: ... from NNN-x.sh" lines name
#   --failed           source the blocks the last run's record names as failed (and what they need)
#   --blocks=a.sh,b.sh the same as --block (whole blocks by file name)
#   --shard=i/n        source only shard i of n (selftest.plan.mjs: "# needs:" groups stay together, "# window: yes" blocks go to shard 1)
#   --list             print the plan (with --shard: one "shard i/n:" line per shard), start nothing, exit 0
#   --write-manifest   rewrite the case list's rows (and weights) of the blocks that ran; refuses a name filter
# The case list (WP-06-01): a run with no name filter fails when the cases its blocks ran differ from the committed list
# (selftest.manifest.tsv: "block<TAB>case"): selftest.manifest.missing / .unlisted / .duplicate / .empty, else PASS selftest.manifest.
# TL_SELFTEST_MANIFEST and TL_SELFTEST_WEIGHTS name other files (default: next to this script, or inside TL_SELFTEST_BLOCKS).
# Each block runs with TL_SELFTEST_BLOCK set to its file name; $OUT/cases.tsv and $OUT/blocks.tsv record what ran.
# "[plan] N blocks" comes first, "[block] <file>" before each block and "[block] <file> done: ..." after it (the seconds there
# are information for a person, never judged). A top-level run that ran a case updates the record (TL_SELFTEST_LAST, default
# .tl/selftest-last.txt): one "<passed|failed> <block>" line per block that ran a case; a whole run rewrites it.
# No case reads the wall clock. Reports stay in $TL_SELFTEST_DIR (default: a temporary directory).
# TL_SELFTEST_BLOCKS names another block directory (the devx tests' fixtures; devx/test/selftest-runner.test.mjs).
# Add cases in engine/tools/selftest.d/NNN-<lane-or-topic>.sh. Pick an unused number; C sort order is run order.
# Start with a short description and close all shell constructs in the file. Names starting with _ are skipped.
# Blocks share check, verdict, field, number, report_of and $HERE $TL $EX $OUT $FILTER.
# check filters by case-name substring. Guard work outside check with the same test, e.g.
#   if [ -z "$FILTER" ] || [[ "lane.case" == *"$FILTER"* ]]; then ...; fi
# See selftest.d/README.md for examples. Never edit selftest.sh to add tests.
HERE="$(cd "$(dirname "$0")" && pwd)"
TL="$HERE/tl.sh"
. "$HERE/lib/driver.sh"; TL_GODOT="$(tl_godot)" && export TL_GODOT   # one Godot for every block (lib/driver.sh)
EX="$HERE/../kernel/examples"
OUT="${TL_SELFTEST_DIR:-${TMPDIR:-${TEMP:-/tmp}}/tl_selftest_$$}"
mkdir -p "$OUT"
FILTER=""; selftest_pick=""; selftest_failed=0; selftest_shard=""; selftest_list=0; selftest_write=0
selftest_usage="usage: bash engine/tools/selftest.sh [--block=NNN[,NNN] | --blocks=a.sh,b.sh | --failed | --shard=i/n] [--list] [--write-manifest] [name-filter]"
for selftest_arg in "$@"; do
  case "$selftest_arg" in
    --block=*|--blocks=*) selftest_pick="${selftest_pick:+$selftest_pick,}${selftest_arg#--block*=}";;
    --failed) selftest_failed=1;;
    --shard=*) selftest_shard="${selftest_arg#--shard=}"
       [[ "$selftest_shard" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] && [ "${BASH_REMATCH[1]}" -le "${BASH_REMATCH[2]}" ] \
         || { echo "selftest: --shard=$selftest_shard is not i/n with 1 <= i <= n"; echo "$selftest_usage"; exit 2; };;
    --list) selftest_list=1;;
    --write-manifest) selftest_write=1;;
    --*) echo "selftest: unknown option $selftest_arg (a name filter never starts with --)"; echo "$selftest_usage"; exit 2;;
    *) [ -z "$FILTER" ] || { echo "selftest: one name filter at most ('$FILTER', then '$selftest_arg')"; exit 2; }
       FILTER="$selftest_arg";;
  esac
done
if [ -n "$selftest_shard" ] && { [ -n "$selftest_pick" ] || [ "$selftest_failed" -eq 1 ]; }; then
  echo "selftest: --shard picks its own blocks; it does not combine with --block or --failed"; exit 2
fi
if [ "$selftest_write" -eq 1 ] && [ -n "$FILTER" ]; then
  echo "selftest: --write-manifest refuses a name filter ('$FILTER'): only whole blocks are written"; exit 2
fi
pass=0; fail=0
selftest_outabs="$(cd "$OUT" && pwd)"; selftest_cases="$selftest_outabs/cases.tsv"; selftest_btsv="$selftest_outabs/blocks.tsv"

report_of() { echo "$OUT/$1.json"; }

# check <name> <expected exit> <verb and args...> [-- <ERE the report must match>...]
check() {
  local name="$1" want="$2"; shift 2
  if [ -n "$FILTER" ] && [[ "$name" != *"$FILTER"* ]]; then return; fi
  local args=() pats=() in_pats=0
  for a in "$@"; do
    if [ "$a" = "--" ]; then in_pats=1; elif [ $in_pats -eq 1 ]; then pats+=("$a"); else args+=("$a"); fi
  done
  local rep; rep="$(report_of "$name")"; rm -f "$rep"
  local last; last="$(TL_QUIET=1 bash "$TL" "${args[@]}" "--report=$rep")"; local got=$?
  local why=""
  [ "$got" != "$want" ] && why="exit code $got, expected $want"
  if [ ! -s "$rep" ]; then
    why="${why:+$why; }no report file"
  else
    [ "$(tr -d '\r\n' < "$rep")" != "$(echo "$last" | tr -d '\r\n')" ] && why="${why:+$why; }the last stdout line is not the report"
    grep -q '"schema":"tl.verify/1"' "$rep" || why="${why:+$why; }schema missing"
    local agree=0
    case "$got" in
      0) grep -q '"ok":true,"outcome":"passed"' "$rep" && agree=1;;
      1) grep -q '"ok":false,"outcome":"failed"' "$rep" && agree=1;;
      2) grep -q '"ok":false,"outcome":"not_run"' "$rep" && agree=1;;
      3) grep -q '"ok":false,"outcome":"watchdog"' "$rep" && agree=1;;
    esac
    [ $agree -eq 0 ] && why="${why:+$why; }outcome does not agree with exit code $got"
    for p in "${pats[@]}"; do
      grep -Eq -- "$p" "$rep" || why="${why:+$why; }report lacks /$p/"
    done
  fi
  verdict "$name" "$why"
}

verdict() {
  if [ -n "$FILTER" ] && [[ "$1" != *"$FILTER"* ]]; then return; fi
  if [ -z "$2" ]; then echo "PASS $1${3:+  ($3)}"; pass=$((pass+1)); else echo "FAIL $1: $2"; fail=$((fail+1)); fi
  [[ "$1" == selftest.* ]] || printf '%s\t%s\n' "${TL_SELFTEST_BLOCK:-?}" "$1" >> "$selftest_cases"   # the case list's record
}

field() { grep -o "\"$2\":\"[^\"]*\"" "$(report_of "$1")" 2>/dev/null | head -1 | cut -d'"' -f4; }
number() { grep -o "\"$2\":[-0-9.e]*" "$(report_of "$1")" 2>/dev/null | head -1 | cut -d: -f2; }

selftest_dir="${TL_SELFTEST_BLOCKS:-$HERE/selftest.d}"
if [ -n "${TL_SELFTEST_BLOCKS:-}" ]; then selftest_listdir="$selftest_dir"; else selftest_listdir="$HERE"; fi
selftest_manifest="${TL_SELFTEST_MANIFEST:-$selftest_listdir/selftest.manifest.tsv}"
selftest_weights="${TL_SELFTEST_WEIGHTS:-$selftest_listdir/selftest.weights.tsv}"
selftest_w() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }   # a path node can open
selftest_plan() { node "$(selftest_w "$HERE/selftest.plan.mjs")" "$@"; }
selftest_last="${TL_SELFTEST_LAST:-$(cd "$HERE/../.." && pwd)/.tl/selftest-last.txt}"
# Only the outermost run keeps the record: blocks that run selftest.sh nested (350, 360, 523) fail on purpose.
selftest_nested="${TL_SELFTEST_OUTER:-}"; export TL_SELFTEST_OUTER=$$
# Sort the glob in the C locale while preserving the caller's locale for the tests.
mapfile -d '' -t selftest_paths < <(export LC_ALL=C; printf '%s\0' "$selftest_dir"/*.sh)
selftest_blocks=(); declare -A selftest_has=()
for selftest_block in "${selftest_paths[@]}"; do
  [[ -f "$selftest_block" && ${selftest_block##*/} != _* ]] || continue
  selftest_blocks+=("${selftest_block##*/}"); selftest_has[${selftest_block##*/}]=1
done

# --failed: the record's failed blocks join the picks (exact file names).
if [ "$selftest_failed" -eq 1 ]; then
  [ -f "$selftest_last" ] || { echo "selftest: no last-run record at $selftest_last (run the selftest once)"; exit 2; }
  selftest_n=0
  while read -r selftest_st selftest_name; do
    [ "$selftest_st" = failed ] || continue
    selftest_pick="${selftest_pick:+$selftest_pick,}$selftest_name"; selftest_n=$((selftest_n + 1))
  done < <(tr -d '\r' < "$selftest_last")
  [ "$selftest_n" -gt 0 ] || { echo "selftest: the last run had no failed block ($selftest_last)"; exit 2; }
fi
# --block: each pick names one or more blocks by number (020), file name (020-b.sh) or name without .sh; then what they need.
declare -A selftest_sel=()
if [ -n "$selftest_pick" ]; then
  IFS=, read -r -a selftest_picks <<< "$selftest_pick"
  for selftest_p in "${selftest_picks[@]}"; do
    [ -n "$selftest_p" ] || continue
    selftest_n=0
    for selftest_name in "${selftest_blocks[@]}"; do
      if [ "$selftest_name" = "$selftest_p" ] || [ "$selftest_name" = "$selftest_p.sh" ] || [ "${selftest_name%%-*}" = "$selftest_p" ]; then
        selftest_sel[$selftest_name]=1; selftest_n=$((selftest_n + 1))
      fi
    done
    [ "$selftest_n" -gt 0 ] || { echo "selftest: no block matches $selftest_p (in $selftest_dir)"; exit 2; }
  done
  selftest_grew=1
  while [ "$selftest_grew" -eq 1 ]; do
    selftest_grew=0
    for selftest_name in "${!selftest_sel[@]}"; do
      for selftest_need in $(grep '^# needs:' "$selftest_dir/$selftest_name" | grep -o '[0-9][0-9][0-9]-[A-Za-z0-9_-]*\.sh'); do
        [ -n "${selftest_has[$selftest_need]:-}" ] || { echo "selftest: $selftest_name needs $selftest_need, which is not in $selftest_dir"; exit 2; }
        [ -n "${selftest_sel[$selftest_need]:-}" ] || { selftest_sel[$selftest_need]=1; selftest_grew=1; }
      done
    done
  done
fi
selftest_run=()
for selftest_name in "${selftest_blocks[@]}"; do
  [ -z "$selftest_pick" ] || [ -n "${selftest_sel[$selftest_name]:-}" ] && selftest_run+=("$selftest_name")
done

# --shard: the blocks of shard i of n (selftest.plan.mjs over the same directory and the weights file).
if [ -n "$selftest_shard" ]; then
  mapfile -t selftest_run < <(selftest_plan shard "$(selftest_w "$selftest_dir")" "$(selftest_w "$selftest_weights")" "${selftest_shard%/*}" "${selftest_shard#*/}" | tr -d '\r')
  [ "${#selftest_run[@]}" -gt 0 ] || { echo "selftest: shard $selftest_shard has no block (or node could not plan it)"; exit 2; }
fi
if [ "$selftest_list" -eq 1 ]; then
  if [ -n "$selftest_shard" ]; then
    selftest_plan list "$(selftest_w "$selftest_dir")" "$(selftest_w "$selftest_weights")" "${selftest_shard#*/}" | tr -d '\r' || exit 2
  else
    echo "[plan] ${#selftest_run[@]} blocks"; printf 'block %s\n' "${selftest_run[@]}"
  fi
  exit 0
fi

echo "[plan] ${#selftest_run[@]} blocks${selftest_shard:+ (shard $selftest_shard)}${FILTER:+, cases matching '$FILTER'}"
rm -f "$selftest_cases" "$selftest_btsv"
declare -A selftest_status=()
for selftest_name in "${selftest_run[@]}"; do
  echo "[block] $selftest_name"
  selftest_p0=$pass; selftest_f0=$fail; selftest_t0=$SECONDS
  export TL_SELFTEST_BLOCK="$selftest_name"
  if ! bash -n "$selftest_dir/$selftest_name"; then
    FILTER="" verdict "selftest.d.$selftest_name" "does not parse"
  else
    source "$selftest_dir/$selftest_name"
  fi
  unset TL_SELFTEST_BLOCK
  selftest_dp=$((pass - selftest_p0)); selftest_df=$((fail - selftest_f0))
  printf '%s\t%s\t%s\n' "$selftest_name" "$((selftest_dp + selftest_df))" "$((SECONDS - selftest_t0))" >> "$selftest_btsv"
  echo "[block] $selftest_name done: $selftest_dp passed, $selftest_df failed ($((SECONDS - selftest_t0)) s, info only, never judged)"
  if [ "$selftest_df" -gt 0 ]; then selftest_status[$selftest_name]=failed
  elif [ "$selftest_dp" -gt 0 ]; then selftest_status[$selftest_name]=passed; fi
done
# A run that found no block is never a pass (docs/GATE-HONESTY.md).
[ "${#selftest_blocks[@]}" -gt 0 ] || FILTER="" verdict selftest.blocks "no block found in $selftest_dir"

# The case list's law (WP-06-01), over the blocks that ran, when no name filter is set. --write-manifest writes their rows first.
if [ -z "$FILTER" ] && [ "${#selftest_run[@]}" -gt 0 ]; then
  touch "$selftest_cases" "$selftest_btsv"
  selftest_again="bash engine/tools/selftest.sh${selftest_shard:+ --shard=$selftest_shard}${selftest_pick:+ --block=$selftest_pick} --write-manifest"
  if [ "$selftest_write" -eq 1 ]; then
    selftest_plan write "$(selftest_w "$selftest_manifest")" "$(selftest_w "$selftest_weights")" "$(selftest_w "$selftest_outabs")" "$(selftest_w "$selftest_dir")" | tr -d '\r'
  fi
  selftest_law="$(selftest_plan law "$(selftest_w "$selftest_dir")" "$(selftest_w "$selftest_manifest")" "$(selftest_w "$selftest_outabs")" "$selftest_again" | tr -d '\r')"
  [ -n "$selftest_law" ] || selftest_law="selftest.manifest"$'\x1f'"node could not judge the case list (selftest.plan.mjs law printed nothing)"
  while IFS=$'\x1f' read -r selftest_vn selftest_vwhy selftest_vnote; do
    verdict "$selftest_vn" "$selftest_vwhy" "$selftest_vnote"
  done <<< "$selftest_law"
elif [ -n "$FILTER" ]; then
  echo "selftest: manifest not checked (name filter)"
fi

# The record: a whole run rewrites it; a filtered or picked run updates only the blocks that ran a case.
if [ -z "$selftest_nested" ] && [ $((pass + fail)) -gt 0 ]; then
  declare -A selftest_rec=()
  if [ -n "$FILTER$selftest_pick$selftest_shard" ] && [ -f "$selftest_last" ]; then
    while read -r selftest_st selftest_name; do
      case "$selftest_st" in passed|failed) [ -n "${selftest_has[$selftest_name]:-}" ] && selftest_rec[$selftest_name]=$selftest_st;; esac
    done < <(tr -d '\r' < "$selftest_last")
  fi
  for selftest_name in "${!selftest_status[@]}"; do selftest_rec[$selftest_name]=${selftest_status[$selftest_name]}; done
  mkdir -p "$(dirname "$selftest_last")"
  { echo "# selftest.sh last-run record (plain text): one '<passed|failed> <block>' line per block that ran a case"
    for selftest_name in "${!selftest_rec[@]}"; do echo "${selftest_rec[$selftest_name]} $selftest_name"; done | LC_ALL=C sort -k2
  } > "$selftest_last"
fi

echo "selftest: $pass passed, $fail failed (${selftest_shard:+shard $selftest_shard; }reports in $OUT)"
[ "$fail" -eq 0 ] || [ -n "$selftest_nested" ] || echo "selftest: rerun only the failed blocks: bash engine/tools/selftest.sh --failed"
# A filter that selected no case ran nothing: found 0 is never a pass, it is "could not run" (exit 2, GATE-HONESTY.md).
if [ $((pass + fail)) -eq 0 ]; then
  echo "selftest: no case matches the filter '$FILTER'"
  exit 2
fi
[ $fail -eq 0 ]
