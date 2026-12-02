# HF revamp — artist-authored assets only

Supersedes the original HF2 scope. The previous chamfer/masonry and roof geometry is a legacy visual fallback, not an accepted HF2 deliverable. HF1's existing actual tree, fir, fern and shrub assets are retained, but do not count as complete vegetation coverage. No new generic primitive-based prop, creature, building or character is to be counted as high-fidelity art. Terrain meshes, collision proxies, transparent glazing, particles and water simulation remain legitimate technical geometry.

## Release gate

- Use artist-authored geometry or scans with explicit redistribution rights, consistent realistic fantasy art direction and PBR textures. Retain the source URL, author, license, source identity/hash, imported triangle count, bounds, texture dimensions, engine compatibility and output hash. Reject untextured, stylistically mismatched, or visually poor models; a valid license does not establish quality.
- Start from the original artist files, not unrelated games' aggressively decimated derivatives. The six pinned CC0 derivatives under tools/hf-sources are audit evidence / offline source backups, not the intended high-detail bank. The chair derivative has no textures. Build pulls the official original 1K Poly Haven glTF packages, verifies every used file against the provider metadata, embeds all textures and records checksums. No runtime network, no paid purchase, no ripped assets.
- Never hide a legacy mesh until a validated replacement matches the precise anchor and footprint. Preserve building entrances, collision/navigation, room IDs, quest anchors, equipped item identity and trophy placement. Fit authored objects with uniform scale; do not distort proportions. Retain low-detail fallback until real coverage is proven.
- Each family needs Godot import tests, screenshot inspection (day/night when relevant), close-up geometry/material review and target-hardware performance review. Keep budgets by family, share meshes/materials, stream near/far variants and avoid expensive new captures. Do not mark HF stages complete merely because CI passes.

## Current implementation and next stages

HF1 revisit — complete species-specific tree silhouettes (oak, birch, willow, pine, saplings), professional grass, flowers, bushes, rocks and roots; replace remaining source templates. Existing maple-for-oak and fir-for-pine stand-ins are provisional.

HF2 redo — architecture is still OPEN. Shortlisted free CC0 Daniel Andersson modular building set (https://opengameart.org/content/modular-medieval-building-pack) and AnyRPG's explorable small/medium houses (https://opengameart.org/content/medieval-small-house-interior and https://opengameart.org/content/medieval-medium-house-interior). These are candidates, not visually accepted; they need individual roof, wall, window, door, timber and chimney inspection, source acquisition and adaptation to the existing room apertures. Poly Haven's modular fort (https://polyhaven.com/a/modular_fort_01) is a candidate for stone fortifications, not for cottages. Do not use a solid imported house that seals windows or moves doors. Prioritize individual modular pieces and distinct building silhouettes; retain true visible interiors. A current realistic commercial modular kit is available but not acquired; no paid assets without owner approval.

HF3 initial shared model bank — implementation now includes original-source conversion workflow, six sourced model identities and import/fit checks. Interior export v5 tags each fallback chair, barrel and chest as its own exact section; native room loader replaces only that section after the original model fits. Existing artist scans and customizable home slots are preserved. Legacy standalone chair/barrel/crate/stool placements use the shared bank. No generated model binaries are claimed as active until the bank workflow publishes them. Tagged replacements require fresh native export. This is a seed, not complete furniture/street prop coverage.

HF4 — street furniture, market stalls, fountains, wells, signs, fences, bridges, tools, food and curiosities. Preserve anchors and interaction hitboxes; use artist assets even for small background props.
HF5 — interiors: furniture, shelves, textiles, fireplaces, trophies, unique occupation-specific models, all room types and customization tiers.
HF6 — creatures, NPCs and avatars: authored rigs and animation sets, proper species and anatomy, equipment/accessory attachments, collision and animation regression tests.
HF7 — armor, weapons, tools, jewelry, clothing, quest rewards and collectibles: individually sourced art, fit to rigs, consistent physical materials.
HF8 — full visual inventory and coverage review, no unreviewed placeholders in high presets, target-machine profiling, day/night and weather consistency.

The browser desktop application is unchanged. The native exporter only patches a disposable copy of the browser source to retain exact visual ownership; the source itself is not edited.
