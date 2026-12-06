# RS3.1 — independent garment deformation refinement

Status: **experimental; visual and equipment acceptance FAILED; runtime promotion blocked.** RS3 baseline: 39d6d244e55184654270862563545f2eb2ceba3b.

Implemented and executed the separate RS3.1 core using the pinned RS2.1, legacy master and CC0 source weight assets. Body seam weight smoothing increased from 2 to 5 passes. Garment projection now uses a wider 20-neighbour sample with upper/lower bone-family and contralateral filtering; the skirt's hem follows its ipsilateral thigh with smooth pelvis blending. Nonrigid garment smoothing increased from 3 to 7 passes, body rest regularization from 22 to 48 and garment regularization from 16 to 32. No legacy bone names, matrices, animation bytes, production paths or save/data contracts changed. Review nodes remain isolated.

## Executed results
- 23,294 vertices; 40,726 triangles; 13 meshes; 10 embedded textures; 6,604,964-byte rigged GLB generated in memory.
- 65 donor joints, 53 mapped source joints; exact joint hierarchy, bind matrices, animation channels and animation buffer-view bytes verified by the core.
- All 53 clips and 477 phases evaluated twice with identical aggregate results; finite skinning and socket matrices.
- Rest edges >2x: 21 → 12; maximum rest stretch: 3.438641 → 2.942607. Rest edge inclusion counts differ slightly (47,922 vs 47,929).
- Sum of per-clip maxima of long edges: 6,951 → 5,015; compressed edges: 14,035 → 11,263. These are aggregate diagnostic maxima, not unique edges or collision counts.
- Dodge compressed edge maximum: 767 → 341; long-edge maximum worsened 245 → 282. All 53 clips still have violations; no blanket claim of improvement.
- Actual CPU-rasterized pose sheet: bulky shoulders persist; lower garment visibly intersects legs in guard, dodge and sit; boot sole remains approximately 4 cm below rest ground plane; wrist/finger contact with actual gear is not measured. Flat diagnostic palette, not a textured Godot screenshot. No concealment or clipping hidden in these renders.

## Reproduction
`node native/tools/build-rs31.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs31-review`
The same core ran in the connector JavaScript runtime; Node CLI itself and actual Godot importer/IK were not run. The review PNGs are downsampled indexed-colour copies of actual CPU renders; the CLI produces full RGB versions. Large binary upload exceeded the per-execution tool-call ceiling; the candidate can be regenerated from pinned sources rather than claiming the full package is already attached.

## Outstanding acceptance gates
Rest-ground fit, hand/finger and actual sword/shield grip contact, independent garment geometry/topology (especially skirt split or articulated panels), coverage/occlusion design, actual Godot import and post-IK tests, full equipped vertical slice, native/mobile parity, textures, device profiling and user visual approval. No production merge or deployment. Next pass should directly redesign the garment geometry and measure penetration, not repeatedly tune generic smoothing; continue using legacy avatar and fallback until the visual gate passes.
