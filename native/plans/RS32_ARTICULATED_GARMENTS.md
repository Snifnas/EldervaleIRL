# RS3.2 — split lower tunic and sampled garment intersections

**Experimental; visual acceptance FAILED; promotion blocked.** Continuation of RS3.1 commit c8df218cc4a80bb694e3fed3e5c6e70b5f16d32f. No production paths, legacy skeleton, bind matrices, animation bytes, equipment contracts, saves, mobile or server data changed.

## Implemented
- Trimmed the upper linen tunic to the belt region (source-space y >= 0.976 m), with triangle clipping and interpolated authored UVs.
- Split the original lower tunic and hem trim into separate side panels with front/rear openings; no source-space triangle crosses the center slit. The hem gap widens towards the bottom. Retained existing material assignments and UV mapping.
- Each panel blends pelvis to its ipsilateral thigh (up to 94% thigh influence), with independent weight smoothing and rest-space clearance correction against the fitted trousers. This is a geometric fitting heuristic, not cloth simulation.
- Added identical strict triangle-surface intersection tests for the RS3.1 baseline and RS3.2: 5 cm broad-phase spatial grid; segment/triangle narrow phase; report unique affected panel triangles per pose, ratios, pairs by target (trousers/body/upper tunic). Strict crossings exclude coplanar/tangent contact, complete containment and penetration depth. Upper-tunic contacts can include intended seam overlap. Samples do not establish continuous-time collision freedom.

## Executed comparison
| Metric | RS3.1 baseline | RS3.2 |
|---|---:|---:|
| Vertices | 23,294 | 22,951 |
| Triangles | 40,726 | 40,102 |
| Lower panel triangles (including trim) | 1,280 | 1,319 |
| Rest affected panel triangles | 31 | 9 |
| Sum of affected panel triangles across 477 animation samples | 62,390 | 33,341 |
| Worst sampled fraction of panel triangles affected | 28.4375% | 18.6505% |
| Guard maximum affected panel triangles | 260 | 126 |
| Dodge maximum affected panel triangles | 364 | 236 |
| Sword maximum affected panel triangles | 205 | 125 |
| Npc_Sit maximum affected panel triangles | 317 | 217 |
| Animation samples with at least one counted crossing | 477 | 477 |
| Clips with edge-strain violations | 53 | 53 |

Aggregate affected-triangle counts improved 46.56%, despite the slightly higher panel triangle count; the normalized aggregate rate fell from approximately 10.22% to 5.30%. This is not a reduction in penetration depth, and it is not a count of distinct triangles across time. Some target-specific maxima worsened (Dodge affected body-contact panel triangles 146 -> 158; Npc_Sit 98 -> 133). Rest crossings with trousers/body were zero in both variants; remaining nine are torso crossings.

53 source joints mapped to 65 legacy joints; exact legacy hierarchy, inverse bind matrices, channel targets and animation buffers verified. All 53 clips, 477 phases, finite skinning and joint transforms. Repeated RS3.2 build yielded an identical manifest. The generated GLB was 6,637,808 bytes in memory, not uploaded.

Actual CPU-rasterized RGB review and all-clips contact sheet are in art/rs32. Visual review: front/rear split is evident, but shoulder bulk, boot/foot fit, visible angular panels, dynamic lower-body intersections, and finger/gear fit remain unacceptable. The pictures are diagnostic flat-material CPU renders, not textured Godot screenshots. Do not equate socket markers to equipment contact.

## Reproduce
Node 22+:
`node native/tools/build-rs32.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs32-review`
Append `--baseline` and use a separate output directory for the baseline. The CLI checks source Git blob hashes. Core executed twice in JS runtime; Node CLI, engine importer, native IK and real equipment fitting not run here. Baseline and candidate manifests are committed under art/rs32.

## Next gate: RS3.3
Target anatomical shoulder fit and remaining lower-body collisions, not another global smoothing pass. Design shorter layered side panels or a fitted waist garment that does not bridge moving thighs; measure body/trouser contacts separately and account for intended seam contacts. Correct ground/boot fit without changing the root or bone hierarchy. Add actual sword/shield fitting and hand contact in Godot, then equipped visual acceptance. Until those checks and mobile parity pass, keep the production legacy avatar and fallback unchanged.
