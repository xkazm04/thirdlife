LANDABLE: WP-02-05 the venue kit (lane look, night of 6 Dec)

Kernel API 1.39 (KERNEL_API, API.md section 37), the number the Director gave.

What: new engine/kits/tl_kit_venue.gd (class TLKitVenue): paint helpers line, arc (zone/line layers at 0.003 / 0.006
m), rect, stripes, disc into a caller's TLMesh, palette keys only; seats() (the stands' seat arithmetic); cheer().
Three kit parts in TLKit.PARTS + TLKitParts.make branches: crowd (same params as stands plus fill and seed; six
MultiMesh coat groups of one 36-triangle seated figure; tl_hash and tl_places metas; no body), awning (striped
canopy, valance, steel posts with bodies), bunting (pennants along +X, no body).

Acceptance
- k.sh selftest: 129 passed, 0 failed (122 before + part crowd 20160 tris, part awning 148, part bunting 264 + four
  venue cases): venue.paint.layers (zones at 0.003, lines at 0.006), venue.crowd.on_seats (176 figures on 258 seats,
  0 off a seat, checked against the stands mesh's own seat vertices), venue.crowd.no_body (0), venue.cheer (0.000 /
  0.220).
- The kit's own part loop: defaults and random params, twice, equal hashes, for all three parts.
- kit.selftest gate step: PASS 129/129 (+7).
- k.sh validate: 9 files, 0 failed. k.sh docs: KIT.md tables regenerated (41 parts). tl assets scan + check: PASS all
  six (41 kit parts re-derived, hashes equal; kit.awning, kit.bunting, kit.crowd rows added to assets/manifest.json).
- tl arch: PASS (api-v1 one class more: TLKitVenue; module walls: the kit references only itself and the style).
- Fast tier: PASS 6/6 steps.
- Red first: not run as a separate red. The run with the cases before the class waited 10 minutes for a slot (the
  Director's full tier held three of four) and I dropped it to write the class.

Stills (stills/): wp0205-before.jpg (a small kit venue: two stands, two masts, the style's noon, cloud shadows off
through TLStyleMood), wp0205-after.jpg (same camera: crowd on both stands, awning, bunting, painted pitch with stripes,
lines, centre circle and spot), wp0205-after-cheer.jpg (the crowd at cheer amount 1, frame 9). The default crowd: 20160
triangles, six draw calls (budget 40000 and six).

Changed: tl_kit_venue.gd (+uid), tl_kit.gd (+13), tl_kit_parts.gd (+10, 562 lines), kits_lab/tools/selftest.gd (the
venue cases; the convention counts a MultiMeshInstance3D as a mesh), KIT.md (hand-written Venue section + regenerated
tables; kept CRLF as in the index), assets/manifest.json, API.md, manifest.gd, docs/generated.
Behaviour: no existing part changed; no pack uses the parts yet, so no state hash moves (assets procedural hashes equal).
Next: WP-02-07 robot soccer's stadium (drafted), then WP-02-06.
