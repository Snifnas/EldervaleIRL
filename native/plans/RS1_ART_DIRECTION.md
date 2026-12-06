# RS1 — RuneScape-inspired art direction and reference index
Status: research and specification delivered, 2026-12-06. Visual production starts in RS2. This is a reference-only index, not a collection of licensed production models.

## Target
Modern RuneScape (RS3), particularly the 2026 avatar refresh and the December 2 armour remaster. Aim for grounded stylised fantasy: expressive, sculpted silhouettes, recognisable gear tiers, intentional colour and readable shapes at gameplay distance. Not OSRS block geometry, generic low-poly kits, photoreal scans, or a full engine migration. Original Eldervale motifs, proportions, equipment designs and materials must be developed independently; no Jagex model, texture, animation, logo or screenshot ships with the game. A publicly accessible viewer is not an asset licence. Reference links are external; do not bulk-download, trace, reconstruct exact RS3 items or supply copyrighted assets to generation tools without appropriate rights. Review each new asset's source, licence and attribution before inclusion.

## Curated reference index (external links; 20 entries)
| ID | Source | Study purpose | Priority |
| --- | --- | --- | --- |
| A01 | [December 2026 return overview](https://rs.runescape.com/news/19750-everything-you-need-to-know-about-returning-to-runescape) | Modern avatar and world coherence | P0 |
| A02 | [December 2 patch notes](https://rs.runescape.com/news/19751-december-2nd-mega-patch-notes) | Confirm which designs actually launched; classic metal sets | P0 |
| A03 | [November 12 remaster art preview](https://rs.runescape.com/news/19703-remastered-journey-preview-round-up) | Six metal-set illustrations, progression, surfaces, environment before/after | P0 |
| A04 | [2026 art direction announcement](https://rs.runescape.com/news/19038-a-new-era-for-runescape-begins-january-19-2026) | Grounded costumes and cohesive world identity | P0 |
| A05 | [Official Steam screenshots](https://store.steampowered.com/app/1343400/RuneScape/) | In-game camera scale, class silhouettes, mixed outfits; some older imagery | P1 |
| A06 | [Official Jagex RS portfolio](https://jagex.artstation.com/albums/739317) | Studio-authored character and environment examples | P0 |
| A07 | [Ceremonial Guard armour](https://jagex.artstation.com/projects/xY9o92?album_id=739317) | Plate volumes, ornament hierarchy, ceremonial tailoring | P0 |
| A08 | [Closure NPC](https://jagex.artstation.com/projects/g81q1P?album_id=739317) | Narrative character identity, clothing and accessories | P1 |
| A09 | [Davendale concept art](https://jagex.artstation.com/projects/xY9oKm?album_id=739317) | Village visual identity and composition | P1 |
| A10 | [Fort Forinthry](https://jagex.artstation.com/projects/QXLan8?album_id=739317) | Construction kits and believable medieval architecture | P1 |
| A11 | [Woodcutter's Grove](https://jagex.artstation.com/projects/obyxBk?album_id=739317) | Vegetation masses, path edges, skilling environment | P1 |
| A12 | [Studio concept art portfolio](https://jagex.artstation.com/albums/2009751) | Original concept development and colour scripts | P1 |
| A13 | [Necromancy official showcase](https://rs.runescape.com/necromancy) | Archetype silhouettes, selective emissives, robe layering | P1 |
| A14 | [Melee armour reference index](https://runescape.wiki/w/Armour/Melee_armour) | Taxonomy and tier sequence; use only as navigation | P1 |
| A15 | [Masterwork armour](https://runescape.wiki/w/Masterwork_melee_armour) | Elite equipment visual hierarchy | P1 |
| A16 | [Elder rune equipment](https://runescape.wiki/w/Elder_rune_equipment) | Mid-to-high tier differentiation | P1 |
| A17 | [Sirenic armour](https://runescape.wiki/w/Sirenic_armour) | Ranged silhouette vs plate | P1 |
| A18 | [Tectonic armour](https://runescape.wiki/w/Tectonic_armour) | Magic silhouette vs plate | P1 |
| A19 | [RuneApps model viewer documentation](https://pc.runeapps.org/modelviewer_about) | Technical feasibility of viewing models; reference only, no export/import in this project absent rights | P2 |
| A20 | [Jagex fan content policy](https://legal.jagex.com/docs/policies/fan-content-policy) | Rights gate, particularly game/software restrictions | P0 |

Wiki search listings were available but direct page retrieval was blocked; A14–A18 are supplemental navigation, not verified visual plates. ArtStation project landing pages were retrieved; not every portfolio image was individually audited. The November preview, official patch and official return overview take precedence over older screenshots. No claim is made to have collected millions of images or measured the original game meshes.

## Current Eldervale audit
The supplied companion screenshot shows a narrow grey armoured humanoid, hemispherical shoulders, abrupt material changes on legs, flat kite shield with large triangular facets, straight basic blade and gold crossguard, and a geometric pendant. At thumbnail size much of its body reads as one dark mass. Visible issues are style and form, not simply insufficient resolution. The screenshot does not establish native renderer parity or the exact cause of the leg patches. Native AAA5.md documents the current licensed Quaternius skinned base, preserved bind matrices and incremental shader/mesh refinements; those are not an anatomical replacement. Preserve the existing rig and data compatibility until the replacement passes the tests below. Native Godot is the primary target; companion should use the same authored mesh family at lower detail.

| Domain | Current screenshot / existing docs | Target |
| --- | --- | --- |
| Anatomy | Generic narrow, segmented figure; hidden face | Credible joints, coherent body mass, natural hands, stable silhouette in neutral pose |
| Armour | Rounded primitive-looking shoulders and discontinuous coverage | Sculpted breastplate, overlapping lames, fitted elbow/knee pieces, visible padded or leather underlayer |
| Shield | Broad flat triangular facets | Original shaped rim, central boss, bevels, believable thickness and rear grip |
| Sword | Uniform blade, simple crossguard | Authored blade taper, fuller or ridge, grip and pommel with correct hand alignment |
| Materials | Mostly grey and dark; abrupt transitions | Deliberate warm/cool contrast, edge wear, metal vs cloth vs leather legibility, no mirror finish |
| Accessories | Pendant reads as basic geometry | Authored pendant, plausible suspension and size, individual original motifs |
| Presentation | Dark preview; character relatively small | Full-body framing with neutral key/fill/rim, consistent camera and shadow; test gameplay framing separately |

## Art bible v1 (proposed original direction)
- Anatomy: target approximately 7–7.5 head heights as an initial artist heuristic, not a measurement of RS3. Shoulder width and limb volume should support believable motion, not spherical appendages. Use an original head with readable brows, nose, jaw, ear forms and distinct hair masses. Avoid doll-like or hyperreal faces.
- Shape grammar: large primary forms (body mass, helm, shoulders, skirt), medium forms (plate breaks, straps, blade profile), then small detail (rivets, engravings). A set must be identifiable without textures. Avoid random spikes, floating plates, noisy tiny greebles, or identical silhouettes recoloured by rarity.
- Progression: starter equipment simple, lightly weathered and functional; intermediate equipment more fitted, articulated and individually profiled; elite equipment unique construction, intentional asymmetry where functional, controlled ornament and distinctive motifs. Rarity cannot be represented solely by emissive colour. Maintain the existing gameplay item IDs, rarity and stats unchanged.
- Distinct equipment families: forged plate (structured metal masses); ranger (layered hide, cloth, leather, compact profile); scholar/mage (tailored robes, panels and clasps, flowing hem); skilling/civilian (belts, tools, tailored fabrics); relics (one coherent focal motif). Every original motif should connect to Eldervale lore.
- Palette proposals, not colour samples taken from RS3: iron #727D82, warm steel edge #B4B9B7, bronze #99714C, dark leather #49362A, linen #B3A58A, forest cloth #425A46, original accent teal #4C8384, antique trim #B49A60. Keep the brightest values for focal edges and small accents. Texture colour is separate from preview lighting.
- Surface treatment: hand-authored/baked colour and shape accents combined with PBR; plausible material boundaries, restrained wear at contacts and edges, grain scale consistent across assets. Starting roughness targets metal 0.30–0.55, leather 0.55–0.80, cloth 0.75–0.95; tune against reference under calibrated light, not claims about RS3 shaders. Avoid uniformly glossy metal, black crush and excessive bloom.
- Environment (RS10–11): sculpted tree silhouettes, varied canopies, textured path transitions, regional architecture with actual structural thickness, weathered timber and plaster, restrained reflections. Preserve the walkable world, lore and location identities. Do not copy Gielinor layouts.
- Preview: consistent neutral studio lighting and background, full body with margin, front/three-quarter/profile/back, fixed FOV, no depth of field hiding flaws. Render idle, locomotion, combat and mixed-equipment combinations in-engine. Same silhouette on companion; no distinct primitive substitute unless legacy fallback explicitly indicated.

## Production contract for RS2–RS8
Source of truth: original Blender-authored or rights-cleared meshes; export glTF/GLB with metres, Y-up export, applied scale, named surfaces, non-destructive source, UVs and documented licence. Skeleton compatibility is a measured task, not assumed. Inspect existing bind pose, bone names, transforms, animations and attachment sockets before changing any runtime contract. Preserve separate slots and appearance override semantics. Use LODs from the same source, not a separately designed mobile avatar. Keep authoritative item, reward, XP, cosmetic, save, multiplayer and Supabase contracts unchanged. No engine change in this phase.

Provisional budgets to validate on the user's RTX 5070 and actual companion device: base body 15–25k triangles at native LOD0, full visible equipped character 40–70k triangles at LOD0, companion full character 12–25k, distant LOD 4–12k; 2K atlases at most where justified, 1K companion or device-tested variants, packed ORM maps, shared materials where practical. These are starting ceilings, not measured performance or guaranteed frame rates. Use compression compatible with both clients and visual A/B before lowering texture sizes. Rigged equipment needs motion-fit tests. Retain fallback until successful replacement.

## Vertical slice and review gate
First build one original neutral humanoid in RS2; then the same humanoid with a single complete original iron/steel-style adventurer outfit (helm, torso, legs, gloves, boots, sword, shield and pendant). Avoid mass-generating other sets before acceptance. Use original front, side, rear and three-quarter concept sheets, matching silhouette and garment seams. If AI generation is used, check the tool/output rights, consistency, topology, UVs, rigging and attachment fit; do not treat a textured AI mesh as production-ready. No third-party reference textures baked into shipped meshes.

Review protocol: compare the existing avatar and new candidate side by side at identical camera, scale and light. Capture neutral full body, head detail, rear/profile, 150-pixel thumbnail, in-world daytime and nighttime, combat pose, and native/mobile matching outfit. Score each 0–5: anatomy, silhouette, geometry, material separation, gear identity, fit/animation, native/mobile parity, and style coherence. Acceptance threshold: at least 32/40 and no category below 3; independently require no obvious clipping in basic motion, no missing attachment, no save/entitlement changes, no unlicensed asset, and performance profiling. These are proposed gates; actual screenshots and user visual approval remain mandatory. A shader-only upgrade cannot count as RS2. Do not label any later phase complete merely because a build succeeds.

## Handoff
RS2: inspect exact existing rig/import/preview pipeline; create an original production-quality body/head and hair using the above brief. Deliver a source asset and actual native and companion review renders. RS3: rigging and animation compatibility. RS4–RS8: original fitted gear, weapons, materials, cloth, and parity. RS9–RS12: NPCs, environments, atmosphere, performance and final audit. RS1 does not alter runtime code, assets, production data or build pipelines.
