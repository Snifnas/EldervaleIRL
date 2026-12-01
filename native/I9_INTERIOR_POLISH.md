# I9 — native hearth, home material and audio polish

- Replace bounded warm emissive hearth geometry with crossed procedural flame layers, a coal bed, logs and sparse GPU sparks; unknown or merged sources retain a toned-down fallback. No furniture placement, collision, doors or home upgrade data changed.
- Add material classification for hearth stone, timber and fabrics, subtle wood/stone ageing, warmer less harsh home light and modest fill. Existing photo PBR textures remain in use.
- Room/floor transitions reset old spatial audio and footsteps immediately, update the listener after teleport, and resample next frame. One spatial hearth loop tracks the closest visible authored fire with hysteresis; no outdoor wildlife indoors. Continuous wind/rain targets crossfade rather than restart.
- Test geometry count and anchor policy headlessly. Manual checks: cottage upgrade variants, stairs, camera cutaway, fire at close range and night, reduced motion, repeated entry/exit, rain, volume sliders and headphones. GPU rendering and perceived sound quality require local validation.
