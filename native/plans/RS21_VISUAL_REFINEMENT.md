# RS2.1 — textured humanoid candidate

Status: static visual-refinement pass delivered; full RS1 production acceptance not met. Candidate isolated in art/rs21, branch rs2-humanoid-candidate; no native, companion, save, item or production avatar runtime edits.

## Actual assets and changes
- Review revision: 2645d5d9f72aaae13b5af9353cb0f3f5a01b66cf; candidate.glb is the actual unrigged asset. Full body and head comparison images show RS2 left and RS2.1 right under identical orthographic cameras and CPU lighting; no AI concept illustration.
- Replace the old hair cap, simple eyes and eyebrows with adapted CC0 MakeHuman-derived authored meshes and texture atlases. Fit to the previous RS2 anatomy with 14,234 matched UV coordinates and local spatial correspondence. Regrade source skin atlas and add subtle lower-face pigment; source skin detail is not newly hand-painted.
- Fit authored leather boots. Remodel existing tunic/trousers with slack and folds, new lower tunic panel, contrasting trim, laced placket, leather belt and brass buckle. Correct visible skirt and belt penetration after iterative front/oblique/rear render review.
- Body triangles 26,756 -> 24,200 (-2,556, 9.55%), inside RS1 15–25k body target. Position-welded anatomical body edge audit: zero boundary edges, zero nonmanifold edges before and after. Entire dressed candidate 40,726 triangles (up from 37,231), 23,294 exported vertices, 13 meshes, 10 embedded textures, 1,625,560 bytes. No mobile LOD yet. No rig, animation or inverse bind data.
- Export checks performed: GLB headers/chunk sizes, accessor counts, finite attributes, index bounds, nondegenerate triangles, texture signatures and topology. CPU renders show colour textures and alpha masks; normal maps are embedded but not sampled by review renderer. No Godot, Three.js or device render, no measured frame rate.

## Provenance
Previous RS2 mesh at f45344dd0ad4947f7f9c07ec7e099be7204209f7. Additional graphical data from https://github.com/kblood/CharacterCreator/tree/852e48f316b90a0937234886630e4fb4cdfd1f78/output (base_body.glb, hair_short02.glb, clothing_boots.glb). The upstream LICENSE-NOTES.md at that revision explicitly marks the corresponding CC0-derived outputs CC0-1.0. No upstream GPL implementation code copied, and no Jagex asset used. Full blob provenance and counts in art/rs21/manifest.json.

## Visual review / RS1 gate
Subjective static assessment: anatomy 3/5; silhouette 3/5; geometry/detail 3/5; material separation 4/5; style coherence 3/5. Hairline and brow/eye alpha edges still slightly hard; tunic remains a simple starter garment, belt sits slightly proud at the sides. No obvious belt/skirt intersections in the inspected static views; deformation not tested. No claim of professional RS3 equivalence. Gear identity, motion/fit and native/mobile parity remain untested; no valid total out of 40. Comparison is to prior RS2 candidate, not the live Quaternius avatar. User approval, 150-pixel review (provided), actual legacy A/B, engine renders, animation/attachment checks, equipped vertical slice and device profiling remain distinct gates. Mobile LOD and proper ORM/engine material evaluation outstanding.

## Rebuild
Use the pinned sources in manifest. In an isolated scratch folder install authoring-only packages with npm install --no-save --no-package-lock pako@2.1.0 jpeg-js@0.4.4. Set RS21_DEPS to that folder. From repository root run node native/tools/build-rs21.mjs art/rs2/candidate.glb /path/to/CharacterCreator/output /path/to/output. The CLI pins the source Git blob hashes. Core was executed in the connector JS environment with pako 2.1.0 and jpeg-js source; the standalone Node wrapper was added for reproducibility but was not executed in this session. No runtime dependency installation.

## Next
Do not overwrite the live MASTER avatar. RS3 should transfer the existing skeleton, fit weights and sockets, compare the real production avatar, run all 53 clips and representative armour combinations, then generate same-source mobile LOD and run native and companion visual/performance review. Keep fallback. Full RS1 acceptance requires at least 32/40 with no category below 3 and user visual approval.
