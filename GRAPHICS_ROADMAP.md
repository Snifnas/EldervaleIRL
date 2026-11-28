# Eldervale IRL graphics roadmap

Milestone labels are the original requested roadmap labels, not the current deployed build numbers.

- **v38:** Introduce detailed modular armour and equipment.
- **v39:** Replace Alderwick's buildings with professionally textured architecture.
- **v40:** Introduce realistic vegetation, rocks and environmental props.
- **v41:** Upgrade character animations and atmospheric effects.

Current follow-up: extend the modular adventurer model to every NPC, preserve individual identities and role-specific clothing, and reuse the fitted equipment system. Keep gameplay, saves and progression intact. Do not mark the architecture, vegetation or atmospheric milestones complete merely because a build number has advanced.

## Implementation status

- v38: Modular player, fitted equipment and individual NPC appearance profiles implemented; visual polish remains ongoing.
- v39: First architectural pass implemented (explicit materials, procedural relief texture atlas, roof and facade detailing, interior flooring and framing). Full visual validation and imported professionally authored texture/model assets are still outstanding; do not mark complete solely from this pass.
- v40 and v41: Still planned.

Development preference: proactively implement fixes and upgrades directly, selecting appropriate external resources and services when useful, licensed, accessible and within the project's existing cost/security constraints. No need to ask the player to write or apply code.

- v39 follow-up: Poly Haven CC0 photographs and displacement maps imported at build time (six atlas slots), differentiated upper storeys and entrances. Local procedural fallback retained. Replaced intermittent full-scene reflection pass with continuous sky reflection and separated static world shadows from dynamic actor contact shadows. Device-side frame-time and visual testing remain outstanding.

- v40 (build 45): Implemented all four environment passes: biome-aware deterministic dressing, 549 existing tree/shrub/rock replacements, 4,128 new decorations, five Poly Haven CC0 photographic materials, pooled instancing, distance LOD, wind, seasonal tints and hand-placed village/farm props. Optional scanned hero props have separate import and runtime budgets with procedural fallback. Placement, geometry and instance-budget tests passed; visual WebGL/FPS validation on device remains outstanding. Original quest positions, interiors, collider geometry and Classic renderer are unchanged. v41 remains the next roadmap milestone.

- v41 (build 46): Integrated cinematic colour grading, depth contact shading, selective bloom, edge smoothing and Ultra screen-space sun shafts; layered sky, approximate moon phase, stars, weather-darkened clouds, wet surfaces, low mist and continuous river-bed/ripple shader; gentle hills outside the village; acceleration, longer animation blends, bounded foot-height corrections, additive breathing/role gestures and cape sway; frame-continuous wildlife, fountains, smoke, flags, mill sails and tavern embers. Added Ultra and adaptive resolution. Scene/geometry regression checks passed; 15 simulated graphics/weather cases and 600 additive pose iterations passed. Standalone sky, particle and first-pass cinematic shaders compiled in a software OpenGL ES context; full integrated WebGL visual performance remains unverified. These are bounded approximations rather than a full volumetric renderer, new motion-captured NPC task library or fully transparent refracting river. Quest and save logic unchanged.

- Build 48: Rebuilt Alderstone cave with natural rock geometry, photographic rock material, rubble, recessed floor and wall, moss, roots, torches and prospector props; three timber bench variants, layered flowers, dense segmented grass with wind; removed 19,346 baked legacy grass triangles; 15,905 grass clumps in the validated placement plan; new direction-space layered cloud shader; improved contact shading, worn ground and brushed metal; 48 original synthesized footfall samples across eight surface types with existing mute/volume preferences, cave and smithy sound cues. Geometry/placement and mocked audio tests passed. Actual live browser shader compilation, auditory quality and FPS are not yet verified. No changes to quest positions, room footprints or collision boundaries.
