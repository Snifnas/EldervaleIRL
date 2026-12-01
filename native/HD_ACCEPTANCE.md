# Native HD acceptance — 12-pass review

Implementation and routine CI are not visual acceptance. Use the same validated commit on the actual PC. No hardware frame-rate figures have been recorded for HD12 yet.

## Fixed comparison protocol
- Use Godot 4.5.1 Forward+ or the validated Windows preview, the same display resolution, fullscreen mode, VSync and frame target. Warm up in Alderwick for 30 seconds; do not compare a cold launch to a warmed run.
- First use High at fixed resolution (adaptive off), Day/Clear, then repeat Ultra with identical camera and route. For realistic play repeat with adaptive on and 60/90 FPS target appropriate to the display. Cinematic is a separate photo test.
- F7 captures 30 seconds of real frame intervals and per-second counters. Record separate runs for stationary town, walking market/bridge, interior transitions and practice combat; avoid menus or focus loss. Repeat each case three times and compare median mean FPS and p95/p99, not peak FPS. F3 exposes queue and scale. Compare to HD11 using the same settings. Godot-reported video memory is not total GPU allocation; zero or unavailable is not proof of no VRAM usage.
- Suggested acceptance target for a 60 FPS profile: stable average near 60, p95 near 16.7–22 ms, no recurring traversal spikes above 50 ms; these are evaluation goals, not measured results. Investigate rather than hide stalls with resolution scaling.

## Review matrix

| Pass | Manual acceptance check |
|---|---|
| HD1 | Photograph-derived surfaces, material seams, oblique-angle detail and mip stability |
| HD2 | Faces, proportions, NPC outfits and accessories at normal and close camera |
| HD3 | Feet on slopes, grip alignment, cape/body intersection, walk/run transition |
| HD4 | Unique buildings, signs, room entrances, light at day/night, all floors |
| HD5 | Grass and shoreline motion, water surface/refraction and bridge view |
| HD6 | Dawn/dusk/night, rain/snow/fog, sun/moon shadows, reduced motion |
| HD7 | All thirteen region identities, original landmark surrounds and entrances |
| HD8 | Creature scale, patrol/turning/idle transition, no visible teleport/stutter |
| HD9 | Five weapon types, three actions, windup/impact, retreat/death and normal movement afterward |
| HD10 | Atlas at world/detail scale, search, labels, locked gates and route consistency |
| HD11 | Fountain droplets, soft smoke, cloth, original equipment finishes and dyes |
| HD12 | F7 traces, warm/cold traversal, LOD transitions, streaming queue, indoor return, renderer fallback |

Optional visual workflow must generate OpenGL and Forward+ review frames; inspect them rather than counting files as visual acceptance. Complete any corrections before marking HD acceptance complete. Production live-save acceptance and native gameplay parity are independently tracked in MIGRATION.md.
