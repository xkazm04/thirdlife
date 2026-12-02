# needs: FX_ONE from 010-fx-one.sh.
# Fixture block for 355-gate-manifest.sh (never Godot): passes only when 010-fx-one.sh was sourced first, so a shard plan
# that split the pair would show here.
why=""; [ "${FX_ONE:-}" = set ] || why="FX_ONE is not set: 010-fx-one.sh was not sourced first"
verdict fx.three "$why"
