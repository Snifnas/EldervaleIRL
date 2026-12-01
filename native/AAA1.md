# AAA1 — Realism production foundation

Scope: native Godot only. No changes to the browser game, quest data, gameplay geometry, existing 16-layer HD1 material bank or production lighting.

## What this provides

* Curated initial bank: six scanned/photographic model candidates and eight physical material candidates. Provider pages and licence are recorded; actual bytes must pass import validation before use. Default 2K; 1K and 4K explicit build choices. The first assets support architecture, foliage, ground and furnishings.
* Reproducible, offline-capable source cache using existing approved-host downloader, MD5 + byte-length verification, immutable original files, SHA256 provenance, self-contained GLB packaging, strict dependency paths, static geometry/texture/size limits and verified output manifest. No silent fallbacks, external file references or runtime downloads.
* Material output: independent sRGB albedo, OpenGL normal, linear AO/roughness/height/metallic RGBA; required source maps enforced. Existing optional-map defaults remain explicit in provenance. No 4K upsampling of unavailable originals by the approved selector.
* Isolated CI: fast contract tests followed by the full 2K asset bank on relevant pushes; manual 1K/2K/4K builds remain available, separate from the slow native world build. Real Godot review renders every asset and records transformed scene bounds.

## How to build

From repo root, with Python and Pillow 11.3.0:

    python native/tools/aaa_assets.py --check-catalog
    python native/tools/test-aaa-assets.py
    python native/tools/aaa_assets.py --resolution 2048
    python native/tools/aaa_assets.py --verify
    python native/tools/aaa_assets.py --offline --resolution 2048

Retain .aaa-cache and the manifest for same-source rebuilds. Refresh metadata only intentionally with --refresh. A fresh machine without cache needs internet for the build. Generated bank is ignored by Git and not automatically installed in production; obtain it via the isolated CI artifact or build locally. The review plates and scene-bounds.json are a separate artifact.

## Production contract for AAA2 onward

All geometry is metre-scale Y-up, UVs and tangent-space normals reviewed, transform applied, PBR albedo without baked direct lighting, alpha foliage with appropriate shadow/depth tests. Mesh-local bounds in this manifest are not guaranteed scene bounds; actual scene dimensions and pivots must be measured in Godot/Blender before placement. Do not silently rescale scan collections, or pass them off as LOD chains.

| Category | Target LOD0 | LOD1 target | LOD2 target |
|---|---:|---:|---:|
| Hero architecture module | 30–80k | 35% | 10% |
| Hero tree | 35–80k | 35% | 8% |
| Rock or furniture prop | 8–30k | 35% | 10% |
| Small repeatable prop | 1–8k | 40% | 12% |
| Ground-cover cluster | 0.5–5k | 40% | 10% |

These are authoring targets, not measured imported triangle counts. The more generous import ceilings admit source scans for subsequent optimization. For GPU memory planning, one 2K RGBA texture with full mip chain is approximately 21.3 MiB uncompressed; at 4K it is approximately 85.3 MiB. Use GPU-compressed textures in production and stream only active families. Never load all 4K maps for every region simultaneously.

## Benchmark: Alderwick cottage block

First vertical slice: cottage, adjacent façade, fountain and woodland edge. Fixed camera positions: street approach, window close-up, room interior, tree silhouette, fountain and ground macro. Day, dusk, rain and night; Forward+ high/ultra and representative hardware. Preserve door/quest anchors, collision, room ownership and saved state. Record frame-time p95/p99, GPU memory, draw calls and screenshot pairs. Goal 60 fps at 1080p on target hardware is an acceptance target, not a measured result. AAA2 replaces building geometry with actual openings; AAA3 supplies optimized foliage; AAA4 terrain; AAA10 interior styling. No asset may enter production until actual dimensions, silhouette, UVs, material, LOD and collision/interaction checks pass.

AAA1 is infrastructure and a curated asset bank, not a claim that the current world has already been visually upgraded. Source downloads and Godot visual acceptance are separate gates.

The isolated asset lab imports GLBs using Godot 4.5.1, creates fixed studio lighting, renders each model and each packed PBR material, and reports world-transformed AABB dimensions in metres. Framing is automatic for inspection only; it does not normalize or modify the actual asset. Art acceptance and real LOD authoring still require subsequent passes.
