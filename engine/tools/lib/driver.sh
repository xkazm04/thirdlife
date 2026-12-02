# engine/tools/lib/driver.sh: what every operator driver of engine/tools needs and once had its own copy of.
# Sourced (never run) by tl.sh, world.sh, view.sh, proc.sh, ui.sh, item.sh, export.sh, look.sh, k.sh, rink.sh, selftest.sh.
# Safe under `set -euo pipefail`. Tests: devx/test/tools-driver.test.mjs.
#
#   tl_godot              prints the Godot console exe, in devx/lib/ctx.mjs resolveGodot's order: TL_GODOT, then the "godot" of
#                         .tl/local.json (TL_LOCAL_JSON names another file), then the one fallback (TL_GODOT_FALLBACK names
#                         another), then godot4 / godot on PATH; returns 1 and prints nothing when there is none.
#                         TL_GODOT always wins as it is given (the nested fake-Godot selftests rely on it).
#   tl_find_godot         sets G to that exe as a Windows path (cygpath -m), or to "" when there is none
#   tl_need_godot <tool>  the same, and when there is none: prints one "NOT RUN <tool>: no Godot found ..." line and exits 2
#                         (call it in the script's own shell, not inside $(...), so that the exit ends the script)
#   tl_win_path <path>    /c/x or a relative path -> C:/x (relative to $PWD); res://... and `none` are left alone
#   tl_path_arg <arg> <--key>...   --key=<path> -> --key=$(tl_win_path <path>) for the keys given; any other arg as it is
#   tl_pack <name|dir>    a pack directory: a bare name is looked up in $E/{seeds,kernel/examples,kernel/world/packs,packs}
#                         ($E: the driver's engine directory), else the name as a path (tl_win_path)
#   tl_window_lock / tl_window_unlock   one test window at a time on this machine (below)

TL_DRIVER_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TL_LOCK_PID=$$

tl_godot() {
  local c j
  if [ -n "${TL_GODOT:-}" ]; then printf '%s\n' "$TL_GODOT"; return 0; fi
  j="${TL_LOCAL_JSON:-$TL_DRIVER_ROOT/.tl/local.json}"
  if [ -f "$j" ]; then
    # the "godot" string of the JSON object; \\ and \/ unescaped as JSON.parse does
    c="$(tr -d '\r\n' < "$j" | sed -n 's/.*"godot"[[:space:]]*:[[:space:]]*"\(\([^"\\]\|\\.\)*\)".*/\1/p' | sed 's/\\\//\//g; s/\\\\/\\/g')"
    if [ -n "$c" ] && [ -e "$c" ]; then printf '%s\n' "$c"; return 0; fi
  fi
  c="${TL_GODOT_FALLBACK:-C:/Users/kazda/kiro/gtai-spike/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
  if [ -e "$c" ]; then printf '%s\n' "$c"; return 0; fi
  for j in godot4 godot; do
    c="$(type -P "$j" 2>/dev/null)" || continue
    # the form `where` gives resolveGodot on Windows
    if command -v cygpath >/dev/null 2>&1; then cygpath -w "$c"; else printf '%s\n' "$c"; fi
    return 0
  done
  return 1
}

tl_find_godot() {
  G="$(tl_godot)" || G=""
  if [ -n "$G" ] && command -v cygpath >/dev/null 2>&1; then G="$(cygpath -m "$G")"; fi
  return 0
}

tl_need_godot() {
  tl_find_godot
  if [ -z "$G" ]; then
    echo "NOT RUN ${1:-engine/tools}: no Godot found: set TL_GODOT or .tl/local.json (tl doctor)"; exit 2
  fi
  return 0
}

tl_win_path() {
  local v="$1"
  case "$v" in res://*|none) printf '%s\n' "$v"; return 0;; esac
  if command -v cygpath >/dev/null 2>&1; then
    case "$v" in /*|[A-Za-z]:*) cygpath -m "$v";; *) cygpath -m "$PWD/$v";; esac
  else
    printf '%s\n' "$v"
  fi
}

tl_path_arg() {
  local a="$1" k; shift
  for k in "$@"; do
    case "$a" in "$k="*) printf '%s=%s\n' "$k" "$(tl_win_path "${a#*=}")"; return 0;; esac
  done
  printf '%s\n' "$a"
}

tl_pack() {
  local v="$1" e="${E:-}" base
  case "$v" in res://*) printf '%s\n' "$v"; return 0;; esac
  if [ ! -d "$v" ] && [ -n "$e" ]; then
    for base in seeds kernel/examples kernel/world/packs packs; do
      if [ -d "$e/$base/$v" ]; then printf '%s\n' "$e/$base/$v"; return 0; fi
    done
  fi
  tl_win_path "$v"
}

# P11: one test window at a time on this machine. Two windows on the same spot of the screen throttle each other to
# about 270 ms a frame (P5, P6 re-runs), so a windowed run waits for a lock under the system's temporary folder that
# holds the holder's process id; the lock of a holder that is gone is taken over. TL_WINDOW_LOCK=off skips it.
# P14: the one lock of every test window (world.sh, view.sh, ui.sh, k.sh, look.sh clip, proc.sh, tl perf's windowed
# scenarios: devx/lib/perf/scenarios.mjs withWindowLock). Its `pid` holds a Git Bash process id, or `win:<id>` when a
# node process holds it. A person's window (world.sh visit, ui.sh open, tl.sh play) takes no lock.
tl_lock_alive() {
  case "$1" in
    win:*) tasklist //FI "PID eq ${1#win:}" //NH 2>/dev/null | grep -q " ${1#win:} ";;
    *) kill -0 "$1" 2>/dev/null;;
  esac
}
tl_window_lock() {
  [ -z "${TL_WINDOW_LOG:-}" ] || echo "${TL_SELFTEST_BLOCK:-?}" >> "$TL_WINDOW_LOG"   # which selftest block opened a window (WP-06-01)
  [ "${TL_WINDOW_LOCK:-on}" = off ] && return 0
  [ -n "${TL_LOCK_HELD:-}" ] && return 0
  local d="${TEMP:-${TMP:-/tmp}}" waited=0 holder
  command -v cygpath >/dev/null 2>&1 && d="$(cygpath -u "$d")"
  TL_LOCK_DIR="$d/thirdlife_window.lock"
  while ! mkdir "$TL_LOCK_DIR" 2>/dev/null; do
    holder="$(cat "$TL_LOCK_DIR/pid" 2>/dev/null || true)"
    if [ -n "$holder" ] && ! tl_lock_alive "$holder"; then
      echo "[lock] the holder ($holder) is gone: the window lock is taken over" >&2
      rm -rf "$TL_LOCK_DIR"; continue
    fi
    [ $waited -eq 0 ] && echo "[lock] another test window is open (process ${holder:-?}): waiting for it" >&2
    sleep 2; waited=$((waited + 2))
  done
  echo "$TL_LOCK_PID" > "$TL_LOCK_DIR/pid"; TL_LOCK_HELD=1
  echo "[lock] window lock taken by $TL_LOCK_PID after ${waited}s" >&2
  trap tl_window_unlock EXIT
}
tl_window_unlock() { [ -n "${TL_LOCK_HELD:-}" ] && rm -rf "$TL_LOCK_DIR"; TL_LOCK_HELD=""; return 0; }
