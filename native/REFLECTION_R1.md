# R1.1 – Architectural reflection diagnosis

Baseline: main 057aa3b9 (December 1, 2026). Scope: instrumentation only, not the R1.2–R1.7 replacement. The screenshot of Your cottage shows brown opaque-looking panes.

## Verified by source inspection

- The previous recurring mirrored SubViewport was replaced with a 620-cell baked atlas. The current atlas format is 192×96 per tile, 20 columns, 31 rows (3840×2976).
- The baker groups vertical tag-14 triangles by 4 m XZ cell and cardinal normal. It picks a representative sample, offsets it by 0.32 m and casts untextured static geometry rays. Hit colour uses the first vertex colour, not PBR, texture or live lighting. Near hit distances are not stored.
- Runtime reverses Three's triangle winding and reconstructs normals. The direction agrees mathematically with the baker; longest-edge tie ordering can differ and needs auditing on actual assets.
- Tag-14 faces with abs(normal.y) < 0.30 are separated into ArchitecturalGlass; this also admits thin vertical box edges and interior-facing surfaces. Existing smoke checks only loaded pane atlas UV bounds.
- Shader samples a direction-only panorama; it cannot correct close-object parallax or reflect moving off-screen actors. Both RADIANCE and EMISSION contribute to the appearance. These are architectural limitations, not proof of the specific brown colour.
- Hypotheses requiring evidence: capture origin inside/near opaque wall, wrong atlas key, flat baked colours, incorrect normals, geometry covering glass, or lighting/exposure. Do not select one solely from screenshot.

## Reproduce

From repository root, with Python 3 and Pillow:

    python native/tools/audit-window-reflections.py --self-test
    python native/tools/audit-window-reflections.py --output native/previews/r1-atlas-audit.json

Report includes all runtime/bake keys, missing and stale keys, representative capture origins, sample offsets, outward hemisphere coverage, colour variation, cottage tile IDs and suspiciously flat candidates. Flatness is a heuristic; a sky or wall can legitimately be uniform. No assets are modified.

For actual rendered evidence, launch the same native build with one optional argument after Godot's user-argument separator:

    godot --path native -- --window-reflection-debug=normal
    godot --path native -- --window-reflection-debug=coverage
    godot --path native -- --window-reflection-debug=atlas
    godot --path native -- --window-reflection-debug=direction
    godot --path native -- --window-reflection-debug=scenery

The exported executable also accepts `-- --window-reflection-debug=atlas`. No argument = unchanged gameplay. Capture the same cottage façade and adjacent building, head-on and oblique, in both Forward+ and Compatibility. Use daytime clear weather first, then night. Debug views isolate material channels but still pass through scene exposure/tonemapping.

| View | Expected | Interpretation |
|---|---|---|
| normal | stable axis-dependent RGB | unexpected subdivisions or normals suggest box faces/winding |
| coverage | grayscale; magenta missing key | black = sky/uncovered, white = baked geometry |
| atlas | raw directional RGB; magenta missing key | flat brown here implicates bake/sample rather than final lighting |
| direction | smooth change as camera moves | static or discontinuous direction suggests geometry/view mapping |
| scenery | atlas blended with sky, before production lighting | if this has detail but final shading does not, investigate exposure/RADIANCE/EMISSION |

If the panes do not change even in normal mode, suspect an opaque mesh covering the glass or an incorrect material assignment. Do not increase reflectance until the actual visible surface is identified.

## Next phase acceptance

Record evidence before R1.2: inspect cottage keys, compare atlas RGB against final and scenery views, verify facing surfaces, measure close-hit distances in a future controlled rebake if required. Preserve frame-time baseline (F3 diagnostics) at the same camera position. No live cameras, no asset rebake, no browser changes in R1.1.

The optional CI visual-review workflow now captures all six channels plus an oblique final view at the actual exported cottage in both renderers. Review the PNG artifacts together with the atlas JSON report. These fixtures have not been GPU-validated locally.

## R1.2 – Architectural glass material and geometry

- Preserved exported window positions, mullions, frames, stone shells and collision. The authored window boxes already sit in front of their backing and behind their mullions; cutting openings in solid world chunks would require a separate native geometry redesign. The glass remains an opaque depth-writing optical proxy with a dark virtual backing, not real transparent interiors.
- Restored the original triangle edge ordering for deterministic baked atlas lookup, including ties. Broad optical faces and thin vertical rims now carry separate flags; rim geometry remains intact and no opaque wall triangles are removed. Back-face culling suppresses the reverse side of the thin boxes.
- Replaced double lighting with one explicit unshaded composition using a dielectric Schlick term with an artistic visibility floor, stable glass surface variation, neutralised baked pigments, sky sheen, dark backing and restrained night glow. The unshaded proxy deliberately bypasses SSR/PBR lighting until the hybrid planar engine is added. Linear/display-space handling and tile-local seam interpolation are explicit.
- R1.1 diagnostics remain; extra launch option `-- --window-reflection-debug=faces` shows optical faces green and rims orange. The existing atlas remains a static direction-only approximation and may still contain flat scenery.
- Added deterministic geometry tests and a tiny real OpenGL fixture that renders raw, day, night and face classification outputs, plus existing optional actual cottage visual frames. No extra production render passes or live cameras are allocated.
- R1.1 CI was still running when this pass started. Root-cause atlas statistics and actual cottage appearance are not yet verified. R1.3 adds true perspective-correct live reflections; R1.5 replaces the crude bake.

## R1.3 – Planar reflection engine

- One lazy 384×256 HDR shared-world SubViewport on Forward+ High/Ultra/Cinematic, with a provisional 200 ms cadence. Reduced motion, lower profiles, headless and Compatibility use existing baked fallback. R1.4 owns frame-budget adaptation, prioritisation hysteresis and any multi-slot expansion.
- Cache optical triangle representatives at chunk load. Select a nearby front-facing visible sample using projected-area proxy, distance and screen-centre score. A capture covers its local coplanar facade; distinct planes never borrow the same image.
- Reflect the camera eye across the plane; construct a right-handed camera basis and an off-axis frustum. Its near plane lies 2.5 cm beyond the pane, clipping the house behind it. Derive plane-to-texture coordinates from Camera3D.unproject_position to avoid renderer matrix/Y ambiguity. Invalid projection falls back safely.
- Exclude architectural glass layer from the secondary camera; share live world geometry including actors. Secondary environment disables expensive effects; no main environment mutation. Use a single render target, no CPU readbacks. Publish only after frame_post_draw and invalidate on interior entry, profile change, and teardown. Fade stale captures as the camera moves.
- Live light replaces the baked incident term (not added, not multiplied by daylight twice). Shader rejects non-coplanar and rim fragments and fades at capture boundaries. Launch option `-- --window-reflection-debug=planar` shows live contribution in grayscale.
- Added headless reflection math regressions. Real GPU validation remains outstanding; inspect orientation, clipping, capture colour space, frame-time cost and shared-world render target behaviour before claiming visual success. This is intentionally a bounded first engine, not the completed adaptive scheduler or the static atlas replacement.

The optional Forward+ visual workflow additionally checks actual capture pixels against a known blue target, a red behind-plane blocker and excluded yellow glass-layer geometry, then verifies shutdown. Test readbacks are not part of gameplay.

## R1.4 – Adaptive capture scheduler

- One in-flight capture, two lazily allocated reusable buffers. The published texture and plane metadata remain paired while the inactive buffer renders. No recurring allocations or gameplay readbacks. Distinct planes still use baked fallback.
- High/Ultra/Cinematic ceilings of 384/480/576 pixels wide, 3:2 aspect; pressure reduces resolution to 2/3 or 192 pixels. Cadence varies from 180 ms moving to 500 ms idle, rising to 350/850 or 700/1400 ms under sustained pressure. These are starting settings, not measured FPS claims.
- Frame pressure is measured against the chosen FPS target, with asymmetric slowdown/recovery hysteresis. Avoid competing with urgent geometry or recent heavy streaming; pause for menus, loss of focus, interiors, reduced motion, and unsupported profiles/renderers. Photo mode remains available.
- Prioritize local coplanar samples with a 35% retention bonus, rejecting opposite normals or different planes. F3/F7 include scheduler metrics; capture latency is wall-clock submission-to-post-draw, not isolated GPU timing.
- Added pure policy regressions. Prior CI remained pending/cancelled during implementation; renderer and frame-pacing validation are still required. Multiple simultaneous facade captures are deliberately deferred: one active render is the conservative initial budget given prior stutter.

The optional GPU fixture now also checks that a second capture leaves the published texture intact until post-draw, reuses the bounded two-slot pool, and cannot publish after cancellation. Pressure measurement includes clamped long frames rather than silently ignoring them.

## R1.5 – Textured local environment fallback

- Replace the primary distant-window fallback with actual native-world local environment renders: up to four reusable façade views, square 116° perspective, 256/384/512/768/1024 px by quality. Classic and Balanced now receive textured captures too, including Compatibility. No offline asset download or rebake is required.
- Capture from 0.36 m outside the optical plane and exclude the architectural glass layer. Cache matching uses plane normal, signed distance and local extent; rank visible façades by projected-area proxy, distance and centre weighting. Refresh after lighting change, quality change or 22 seconds. Evict views outside the current desired set.
- Apply box-projected parallax against a 10 m proxy volume and project into the cached outward-facing camera. Blend near the image and spatial boundaries; choose the best matching cached view; planar capture overrides it where valid. The old atlas remains only for uncached, out-of-cone or distant surfaces. This is a wide-angle environment cache, not a full six-face offline cubemap; geometric proxy parallax is approximate.
- Coordinate environment and planar updates so only one secondary render is submitted at a time. No gameplay readbacks. Cache slots clear on interior transitions or suspension. New debug mode `environment` displays local environment contribution. Metrics include active slots and capture count.
- Added pure cache mapping tests and extended the real Forward+ fixture with a known reflected colour target and shutdown check. R1.1 failed at Windows export, R1.2 was cancelled and R1.3/R1.4 were queued/in progress at the start; actual GPU visual quality and frame pacing are still unverified.

Review follow-up: suspend new environment renders during urgent streaming; preserve already published views during a menu/focus pause, but invalidate them when entering an interior. The GPU fixture checks pause preservation in addition to shutdown.

## R1.6 – Atmospheric glass integration

- Use actual sun/moon directions, light colours, cloud, fog, snow, wetness, wind and rain from native atmosphere. Fallback celestial highlights are cloud-masked and suppressed when a real capture supplies light. Secondary captures copy ordinary fog but not volumetric effects; existing exposure remains owned by the main view.
- World-anchored antique waviness, wet film, anti-aliased droplets and running rivulets bend reflected directions and planar UVs subtly. The animation clock freezes in reduced-motion mode. Snow adds a restrained frost layer. Night windows have stable per-location occupancy variation and amber interior backing, not actual transparent rooms or emitted world lights.
- Capture climate signatures fade obsolete captures smoothly and request refresh when daylight/weather changes substantially. Avoid duplicate lighting and keep old atlas only as fallback. New `wet` and `glow` debug views.
- Added climate signature, fog-copy and wet/dry pixel regressions. R1.3 CI failed at Windows export; R1.4 cancelled and R1.5 still running at start. GPU appearance and actual performance have not yet been verified. R1.7 will validate the combined path.

Review follow-up: fine water and antique grain fade with pixel footprint; the night fixture explicitly samples a lit location rather than relying on an arbitrary occupancy hash.

## R1.7 – Integration and validation

- Inspected R1.3 CI job 142975156987: import, rules, smoke and actual OpenGL glass test passed. The latter printed R1_GLASS_RENDER_OK. Windows export generated the executable and pack but package-manifest rejected the licenses directory created by its own workflow. Keep both OFL files and credits as explicit flat, required and hashed package entries; update installer allowlist and add synthetic package contract regression. The optional title screenshot separately timed out (124); disable secondary captures for that static render only.
- Move bounded software Vulkan planar/environment fixture into standard CI before packaging. Optional full scene review now explicitly drives live captures while game process is frozen, and records all debug channels plus rain and night at cottage. Native gameplay captures remain enabled by default.
- No local Godot GPU/runtime available; final acceptance requires latest CI passing, review actual cottage images and measure F7 frame times on target Windows hardware. Do not equate committed code with validated rendering quality.
