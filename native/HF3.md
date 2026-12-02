# HF3 — professional shared furniture and objects

Status: candidate, not release accepted.

## Bank
- chair: [painted_wooden_chair_01](https://polyhaven.com/a/painted_wooden_chair_01), Kuutti Siitonen, CC0, original 2K requested.
- cask: [wine_barrel_01](https://polyhaven.com/a/wine_barrel_01), James Ray Cock, CC0, original 2K requested.
- chest: [treasure_chest](https://polyhaven.com/a/treasure_chest), Rico Cilliers, CC0, original 2K requested.
- crate_a: [wooden_crate_01](https://polyhaven.com/a/wooden_crate_01), James Ray Cock, CC0, original 2K requested.
- crate_b: [wooden_crate_02](https://polyhaven.com/a/wooden_crate_02), James Ray Cock, Jurita Burger, CC0, original 2K requested.
- stool: [wooden_stool_01](https://polyhaven.com/a/wooden_stool_01), Kuutti Siitonen, CC0, original 2K requested.
- chair_b: [painted_wooden_chair_02](https://polyhaven.com/a/painted_wooden_chair_02), Kirill Sannikov, CC0, original 2K requested.
- bench: [painted_wooden_bench](https://polyhaven.com/a/painted_wooden_bench), Kirill Sannikov, CC0, original 2K requested.
- table: [wooden_table_02](https://polyhaven.com/a/wooden_table_02), Fran Calvente, CC0, original 2K requested.
- table_b: [painted_wooden_table](https://polyhaven.com/a/painted_wooden_table), Kirill Sannikov, CC0, original 2K requested.
- round_table: [round_wooden_table_01](https://polyhaven.com/a/round_wooden_table_01), Ulan Cabanilla, CC0, original 2K requested.
- shelf: [wooden_bookshelf_worn](https://polyhaven.com/a/wooden_bookshelf_worn), Ulan Cabanilla, CC0, original 2K requested.
- shelf_b: [painted_wooden_shelves](https://polyhaven.com/a/painted_wooden_shelves), Kirill Sannikov, CC0, original 2K requested.
- cabinet: [GothicCabinet_01](https://polyhaven.com/a/GothicCabinet_01), Kirill Sannikov, CC0, original 2K requested.
- bed: [GothicBed_01](https://polyhaven.com/a/GothicBed_01), Kirill Sannikov, CC0, original 2K requested.
- basket: [wicker_basket_01](https://polyhaven.com/a/wicker_basket_01), Kuutti Siitonen, CC0, original 2K requested.
- bucket: [wooden_bucket_01](https://polyhaven.com/a/wooden_bucket_01), James Ray Cock, CC0, original 2K requested.
- bowl: [wooden_bowl_02](https://polyhaven.com/a/wooden_bowl_02), Kuutti Siitonen, CC0, original 2K requested.
- lantern: [wooden_lantern_01](https://polyhaven.com/a/wooden_lantern_01), James Ray Cock, CC0, original 2K requested.

Existing five original GLBs stay active until the all-model acquisition/import/render workflow succeeds. The original treasure chest is no longer rejected by the old 100k derivative limit. No generic geometry is supplied as a substitute.

## Integration
- Existing exact chair/cask/chest tags plus bench and table-base tags. Tabletop details are independent from the table structure. Preserve the player-home upgrade slot partition and all original interaction and navigation coordinates.
- Uniform fitting, floor contact, footprint and tabletop-height checks. Only remove the exact owned children after successful model fitting. Preserve authored original scans and report every failed tagged replacement instead of counting it as converted.
- Shared standalone chair, barrel, crate, stool, bench, round table and shelf paths prefer the licensed bank. The bed, cabinet, basket, bucket, bowl and lantern are bank candidates for later precise scene integrations; availability is not proof of installation.
- Test all 19 assets for import, original triangle count, provenance and textures, exact owned replacement and idempotence; render each in two views. A successful gallery still needs human inspection.

## Remaining gate
Fresh native export plus every room/floor/tier tag audit, fit correction with alternate original models where necessary, source furniture coverage beyond tagged sections, visual review including actual interiors, no visible legacy HF3 furniture and RTX 5070 frame/memory review. Keep HF2 and HF3 open until their gates pass; specialized interior furniture is HF5.

The acquisition workflow now produces `hf3-world-audit.json` from a fresh actual export, covering 83 current room floors plus 12 cottage variants (95 files), with exact per-item outcomes and separate existing-scan counts. Unowned and failed-fit rows explicitly block HF3 acceptance; report success only establishes valid audit accounting.
