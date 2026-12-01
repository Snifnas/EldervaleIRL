# Eldervale Native HD asset contract

## HD1 source and build

The curated source-of-truth is `tools/pbr_catalog.json`. Every entry declares its material identity, stable array layer, source asset slug, physical repeat distance, licence and metal fallback. The build downloads approved HTTPS Poly Haven files only, checks upstream byte length and MD5, preserves verified originals in a content-addressed cache, and emits SHA256 provenance and output hashes. Powered by Poly Haven; assets are CC0. API access occurs in the build tool only.

The three generated sheets are imported as **16-layer Texture2DArray resources**, not conventional texture atlases. Layers are independent: repeat and mip chains cannot sample a neighbouring material. Albedo uses sRGB sampling, the normal array stores OpenGL normals, and the surface array stores linear AO/Roughness/Height/Metallic in RGBA. No height displacement is enabled yet. Default game sheets are 1024 px per layer; local 2048 px sheets target higher-end GPUs. Do not publish 2K sheets to Git without checking size limits.

`python native/tools/test-pbr.py` runs offline pipeline tests. `python native/tools/build-pbr.py --verify` verifies source identity, dimensions, import settings and output hashes. `--offline` rebuilds from cached verified source metadata and bytes; missing or corrupt originals fail explicitly. `--refresh` is an explicit update of provider metadata, not an implicit change on every build. The generated manifest records source and output hashes; archive the verified original cache alongside the manifest for long-term identical-source rebuilds. PBR QA includes the fixed world previews and the labelled 16-material sphere gallery.

## Future model authoring contract (HD2–HD8)

For each new GLB, retain the editable Blender source outside the runtime bundle and record the author, source URL, licence, original SHA256, conversion tool version, mesh name, triangle counts per LOD, dimensions in metres, material identifiers and (for rigged models) bone map and required clips. Models require explicit permission to redistribute; do not copy commercial game assets.

- Y-up, +Z character front, metre scale, applied object transforms, stable origins and no hidden cameras/lights. Export glTF 2.0 GLB with clean UVs, tangents, normals and named meshes. Preserve authored collision/navigation separately from visual replacement.
- Use `pbr_library.gd.material_for(id, tint, repeat_uv)` for new authored meshes using the shared material library. UV repeat and material assignment are artistic decisions, not inferred from arbitrary model colour. Keep distinctive skin, eyes, foliage opacity and emissive materials separate. For unique texture sets, record the same provenance and use dedicated PBR textures where justified.
- Author LOD0, LOD1 and LOD2 for hero assets; validate silhouettes at game camera distance. Add shadow and collision proxies where appropriate. Avoid dynamic mesh complexity when a static mesh suffices. New humanoid rigs require retargeting and equipment attachment review; later passes own those changes.
- New building visuals must preserve entrance positions, interior mapping, original navigation and quest NPC anchors. New creature visuals must preserve encounter IDs, scaling and gameplay hitboxes. Visual changes must not grant rewards or modify progression rules.
- Each asset family needs a fixed-camera before/after review, material close-ups, daylight/night comparison, and representative hardware profiling. A compiled shader is not artistic acceptance.

## Expansion

The first 16 photographic sets are a deliberately bounded seed, not the final 80–120 set target. To expand beyond 16, add a versioned material bank and corresponding layer mapping, update Godot loader and array import grid together, keep existing layer IDs stable, and validate VRAM usage. Avoid silently resizing or remapping shipped layers.
