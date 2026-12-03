# The determinism fence's open doors, shut (WP-06-08). bad.fence (020) holds the two new fenced lines: `x.randomize()` and a
# RandomNumberGenerator.new() that is never seeded. Here:
#   state.types_warned    a _pack_state() that holds a Vector2i and a Color runs (smoke passes) and its report warns about each
#   fence.kernel_fallback neither kernel API file falls back to an unseeded generator when it has no pack context
# The house games meet the new check through the packs gate's lint units.
check state.types_warned 0 smoke "--pack=$EX/bad_state_types" --frames=60 -- \
  '_pack_state\(\)\.cell holds a Vector2i: the state hash reads only its type' '_pack_state\(\)\.tint holds a Color: the state hash reads only its type'

if [ -z "$FILTER" ] || [[ "fence.kernel_fallback" == *"$FILTER"* ]]; then
  why=""
  for fr_f in "$HERE/../kernel/api/tl_fracture.gd" "$HERE/../kernel/api/tl_spawner.gd"; do
    grep -q 'else RandomNumberGenerator.new()' "$fr_f" && why="${why:+$why; }${fr_f##*/} still falls back to an unseeded generator"
    grep -q 'without a pack context: fixed seed' "$fr_f" || why="${why:+$why; }${fr_f##*/} does not say it uses a fixed seed"
  done
  verdict fence.kernel_fallback "$why" "tl_fracture.gd and tl_spawner.gd: a fixed seed without a pack context, said once"
fi
