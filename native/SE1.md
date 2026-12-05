# SE1 — Living Seasons

Native-only presentation pass. No exported assets, original geometry, texture atlas, transforms, player saves, collisions, weather feed or web companion modified.

- Lisbon calendar, cached for 60 seconds; continuous artistic seasonal curve, no network requests. Explicit preview: `Eldervale.exe -- --season-date=2026-10-25` (or use `set_season_preview` on the source nature node; empty string restores live date).
- Existing oak/sapling and shrub canopy cards retain original geometry/UV0. UV2 stores deterministic card ranks. Stable per-tree seed, degenerate whole cards in vertex shader before raster/shadow passes. Pines retain their needles; bark and other materials unaffected. Summer bypasses the seasonal color and shedding branch.
- Ground litter: existing authored botanical geometry, at most three instanced patches per oak, one batch per streamed cell, nearby only. Zero visible instances in summer/classic. Local falling leaf emitter capped at 18 leaves, high/ultra/cinematic only, honors reduced motion and actual nearby oak crowns. No individual attached-leaf nodes, no per-leaf physics/collisions, no mesh regeneration per date.
- Optimization: update only seasonal material uniforms on date change, reuse existing MultiMesh buffers and LODs, retain the original streaming scheduler, bound particle search to 750 ms and adjacent cells. Vertex-degenerate shed cards before rasterization (no fragment alpha dithering or transparent blending).
- Smoke assertions: summer identity state, autumn/winter progression, leap/calendar boundary, material separation, deterministic whole-card ranks. Near and far cards have different authored shapes and counts; coverage is matched statistically, not a literal one-to-one LOD correspondence.
- Manual release gate: inspect August, October, Dec 5 and January in identical views; verify bark, shadows, rain, wind, snow, classic/ultra and near/far transitions. Compare original August screenshot, p95/p99 frame times and draw calls against baseline on RTX 5070. Headless checks cannot certify GPU visuals or frame times.

## Final optimization pass

- Lazy seasonal litter allocation (none during summer/classic); existing streamed cells become eligible on a date or quality change, and river surfaces are excluded. Shared wetness material updated only when wetness changes meaningfully.
- Stop local falling leaves indoors, in reduced motion, and outside their valid season/presets. Avoid repeated emitter property writes while disabled. Avoid unnecessary autumn patch calculations on nonseasonal materials/summer.
- Calendar polling is constant-time per frame and expensive work occurs only after the deadline/date changes. No tree asset or streaming radius changes.
