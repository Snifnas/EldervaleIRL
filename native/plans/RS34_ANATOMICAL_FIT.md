# RS3.4 — chest contour correction (experimental, promotion blocked)

Continuation of RS3.3. Production avatar remains unchanged. This increment implements a localized, continuous front-chest displacement across the underlying body, linen tunic, stitching, placket and lacing. Source coordinates control the same field on each surface; up to 23 mm reduction at lateral pectoral peaks, with smooth falloff towards sternum, neckline, waist, sides and back. Original UVs, topology, bones, bind matrices, tracks and weights retained; normals recomputed. No full body scaling or deletion.

## Actual execution
The committed core was executed against all three pinned GLB sources in isolated JavaScript; the Node CLI itself was not executed. The candidate was generated in memory (6,637,808 bytes), not committed as a binary. The complete measured manifest and actual flat-material rest front/profile/three-quarter raster are in art/rs34. This is a geometric diagnostic, not a textured native-engine capture.

| Metric | RS3.4 |
|---|---:|
| Body vertices changed | 336 |
| Tunic vertices changed | 459 |
| Stitching, placket and lacing vertices changed | 281 |
| Total changed vertices | 1,076 |
| Maximum chest reduction | 23 mm |
| Vertices / triangles | 22,951 / 40,102 |
| Source joints mapped | 53 |
| Legacy joints preserved | 65 |
| Exact rest hierarchy, bind matrices, animation bytes | pass |
| Clips / sampled phases | 53 / 477 |
| All sampled deformation finite | pass |
| Clips with edge-strain violations | 53 |
| Panel affected triangle sum / worst ratio | 32,243 / 17.1342% |
| Rest affected panel triangles | 10 |

Waist-crossing measures are unchanged from RS3.3, which is expected because the chest field does not target the waist. They are strict sampled surface crossings, not proof of continuous collision freedom.

## Visual review and remaining blockers
The front and oblique views show a less pronounced paired chest contour, with a relatively flat shirt front in this diagnostic. The profile remains bulky near the shoulder/upper chest; this is not an artistic pass or a measured side-by-side raster comparison. Protruding toes, oversized shoulders, angular waist panels and wrist/finger geometry remain visible. The previous RS3.3 shoulder/boot heuristics are retained, not represented as a new finished shoe or garment. A separately authored shoe, anatomical sleeve cut, pose-specific waist fitting and actual equipment-contact tests remain necessary. Godot import, textured render, sword/shield contact, mobile parity and runtime acceptance are unverified. No production deployment or runtime integration was attempted.

## Reproduction
Node 22+: `node native/tools/build-rs34.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs34-review`.

Do not promote this candidate until native-engine and artistic gates pass.
