# needs: A_VAR from 010-a.sh.
# Fixture block for devx/test/selftest-runner.test.mjs (never Godot): passes only when 010-a.sh was sourced first.
why=""; [ "${A_VAR:-}" = "from-a" ] || why="A_VAR is not set: 010-a.sh was not sourced first"
verdict c.uses_a "$why"
