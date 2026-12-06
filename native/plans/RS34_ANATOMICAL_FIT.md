# RS3.4 — chest contour correction (experimental)

Continuation of RS3.3. Production avatar remains unchanged. This first increment implements a localized, continuous front-chest displacement across the underlying body, linen tunic, stitching, placket and lacing. Source coordinates control the same field on each surface; up to 23 mm reduction at lateral pectoral peaks, with smooth falloff towards sternum, neckline, waist, sides and back. Original UVs, topology, bones, bind matrices, tracks and weights retained; normals recomputed. The new review adds rest front, profile and three-quarter views. No full body scaling or deletion.

## Reproduction
Node 22+: `node native/tools/build-rs34.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs34-review`.

## Acceptance
Pending measured full candidate execution and actual visual review. The previous RS3.3 shoulder, footwear, waist, wrist and actual equipment-contact issues remain open; the existing bounded shoulder/boot heuristics are retained, not represented as a new finished shoe or garment. Godot import, textured render and runtime acceptance are unverified. Do not promote this candidate on source changes alone.
