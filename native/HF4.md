# HF4 — street furniture, market and outdoor details

Status: candidate, not release accepted.

## Exact map ownership
The native exporter instruments the disposable original browser world builder to record full construction ranges for standalone benches, barrels, fences, wells, lamps, merchant stands, independent stalls/crates/food, curiosities and the bridge. Final bounds are evaluated after map expansion and skip independently owned foliage and fake shadows. Overlaps with buildings or other ranges are rejected. The browser application is unchanged. Existing colliders, interaction positions, gate state, fountain water and bridge walk height are unchanged.

The runtime replaces only verified standalone benches and barrels initially, uniformly fitted and aligned to the original footprint and floor anchor. Source triangle removal happens in the same compaction as HF2 and only for successfully built artist models. No new geometric substitute is created. During migration, incompatible assets retain their existing visuals, and the audit marks them unconverted. Other families are inventoried, not activated.

## Original CC0 bank
- bench: [painted_wooden_bench](https://polyhaven.com/a/painted_wooden_bench), Kirill Sannikov, original 2K requested.
- barrel: [wine_barrel_01](https://polyhaven.com/a/wine_barrel_01), James Ray Cock, original 2K requested.
- barrel_b: [barrel_03](https://polyhaven.com/a/barrel_03), Serhii Khromov, original 2K requested.
- crate: [wooden_crate_01](https://polyhaven.com/a/wooden_crate_01), James Ray Cock, original 2K requested.
- crate_b: [wooden_crate_02](https://polyhaven.com/a/wooden_crate_02), James Ray Cock, Jurita Burger, original 2K requested.
- picnic_table: [wooden_picnic_table](https://polyhaven.com/a/wooden_picnic_table), Ulan Cabanilla, original 2K requested.
- lantern: [wooden_lantern_01](https://polyhaven.com/a/wooden_lantern_01), James Ray Cock, original 2K requested.
- bucket: [wooden_bucket_02](https://polyhaven.com/a/wooden_bucket_02), James Ray Cock, original 2K requested.
- basket: [wicker_basket_02](https://polyhaven.com/a/wicker_basket_02), Kuutti Siitonen, original 2K requested.
- axe: [wooden_axe_03](https://polyhaven.com/a/wooden_axe_03), Ulan Cabanilla, original 2K requested.
- hammer: [wooden_hammer_01](https://polyhaven.com/a/wooden_hammer_01), James Ray Cock, original 2K requested.
- pomegranate: [food_pomegranate_01](https://polyhaven.com/a/food_pomegranate_01), Oliver Harries, original 2K requested.
- bowl: [wooden_bowl_01](https://polyhaven.com/a/wooden_bowl_01), Oliver Harries, original 2K requested.
- jug: [jug_01](https://polyhaven.com/a/jug_01), Kuutti Siitonen, original 2K requested.
- cutting_board: [wooden_cutting_board](https://polyhaven.com/a/wooden_cutting_board), Kuutti Siitonen, original 2K requested.

## Specialty source candidates
- fence: [Wooden Fence (game ready asset)](https://sketchfab.com/3d-models/wooden-fence-game-ready-asset-1514b58714ba4532af673b69804a1755), Aparicio Silva 3D, listed CC BY. PBR candidate; review single modules, slope fitting and collision
- well: [Old Medieval Water Well](https://sketchfab.com/3d-models/old-medieval-water-well-low-poly-pbr-866d8fa769844e0fa3aebb4327f4a921), Leomanish, listed CC BY. Inspect actual open basin and water level; no opaque lid or source water mesh
- stall: [Medieval Market Asset Pack](https://sketchfab.com/3d-models/medieval-market-asset-pack-006ffc4ac5f34a1782f567b07e6605f2), vmatthew, listed CC BY. 2K stall; separate individual authored goods from display scene
- fountain: [Fountain Scan](https://sketchfab.com/3d-models/fountain-scan-82b90a366f6c4580878a3a076f29a5e7), fastslug08, listed CC BY. Inspect usable isolated stone shell and real basin geometry; not yet approved
- bridge: [Modular Wooden Pier](https://polyhaven.com/a/modular_wooden_pier), Rico Cilliers, listed CC0. Already acquired HF2 stone bank; select individual deck and support modules; preserve authoritative walk height and rail collider

Specialty candidates are not installed merely because their page advertises a license. Obtain the actual source with redistribution permission, verify asset identity and textures, isolate authored pieces and visually inspect before activation. Do not substitute modern chain-link fences or inappropriate street furniture.

## Validation
HF4 acquisition workflow checks every model's original triangle count, integrity, texture dimensions, real Godot import and two-view screenshots. The actual world fixture reports every inventoried site's installed/unconverted status and verifies non-overlap with HF2. Fresh actual native export is mandatory before replacements can activate.

## Remaining
Acquire and inspect specialty originals; build fence segments along terrain without changing collision, complete stall and goods ownership, well and fountain basin-specific water adaptation, bridge deck/rails, lamps and signs, curiosity-specific art and restoration details. Nested market props and dynamically assembled features need separate exact capture, not blanket replacement. Complete visual review of actual placements and RTX 5070 profiling. HF4 remains OPEN.

## Market detail refinement
Independent leaf ownership now includes individual food, crates, baskets, benches and barrels inside larger source assemblies. Parent ranges that contain leaves remain in the inventory but cannot mask their children's triangles. The supported runtime families now include backless benches, wooden barrels, empty floor containers, lemons, onions, ceramic jugs and tabletop lanterns. Filled market crates/baskets and backed benches are deliberately withheld until compatible assets are acquired. Industrial steel barrel_03 is rejected; the closed-lid basket is replaced in the candidate bank with wicker_basket_01. The bank now requests 16 original 2K models, not 15. Individual fruit and goods retain their exact type, position, dimensions, and support surface. Other goods remain unconverted rather than reusing an incorrect fruit. HF4 ownership schema is now 2.

## Existing original pier deck
The earlier HF2 original stone workflow (run 46918088736) imported `wooden_pier.glb` and recorded the individual `modular_wooden_pier_planks` mesh, bounds (2.524 × 0.080 × 2.203 m), and material. HF4 schema 3 captures all 16 source deck-strip ranges separately from rails. Build uses only that authored plank mesh, uniformly scaled to the original width, clipped at equal-length seams and aligned to the original 0.34 m top/0.35 m walk height. All 16 source masks activate together only after complete assembly. No changes to bridge collision or navigation. The rail and support art remain open; the fixture now requires 16/16 authored deck source masks before bank publication. Engine validation pending.

## Specialty structures — schema 4
This pass captures each fountain basin assembly, structural stall (excluding exact individual goods), full non-garden curiosity assembly, fence run and 66 separate bridge rail pieces. Complete bridge sides are replaced transactionally, never per post. The new specialty runtime uses only individually selected hash-pinned CC BY originals: uniform fitting; fence panel repetition; counter support probes; wet basin surface/cavity checks; whole curiosity identity. Existing simulation and interaction anchors are retained. The well disk is preserved while a successfully installed compatible well suppresses the obsolete liner. The 22 candidate source IDs are licensed-source leads, not verified installed models; the isolated candidate review workflow must retrieve and inspect their actual geometry, and a reviewed selection must publish the original assets. No substitute is manufactured if a candidate fails. Curiosity groups, attached architecture, mosaics/gardens, special motion and market signs need dedicated final visual review. HF4 stays OPEN.

The specialty pass retains stall signs and the three-lock door puzzle's separate lock geometry. The latter uses the existing original Poly Haven castle-door leaf where its dimensions fit. Fence terrain elevations are recovered from exact post triangles, not guessed from a flat envelope. Candidate clock/orrery/vane/kite replacements require compatibility with their original moving parts. A complete stall must preserve its awning and the actual counter height.
