# AE15 hardware acceptance (Windows, RTX 5070 laptop)

Status: not measured on target hardware. Headless/CI reports must not be interpreted as GPU performance results.

Use the last actually validated Windows preview as baseline (record exact SHA), then the new cumulative candidate. Start on mains power, same GPU selection, driver, power/fan mode, 1920x1080 or chosen fixed resolution, same renderer and graphics quality. Keep dynamic resolution disabled for the matched fixed-quality comparison; separately test adaptive mode. High, stable effects off, 60 FPS target first. No production test account writes. Use Practice for controlled scenarios, isolated account only for multiplayer/save acceptance.

F7 starts a 30-second local frame-time capture. Run each matched scenario three times; repeat after warm-up and distinguish cold streaming from warm. Do not mix different hardware, renderers, resolution, VSync or effects. Capture settings contain GPU/API/CPU, frame cap, renderer, quality, perspective and weather/time; record SHA, driver, RAM, actual temperature/power configuration and route externally. Reports: user://performance (Windows Godot app data directory).

| Scenario | Route / action |
|---|---|
| Idle legacy | Hearthcross, high quality, third person |
| Legacy streaming | Cottage -> village -> archive, walking and running |
| Rookgate | Old Alderwick to western landing, walk across and back |
| District traversal | Landing -> Scholar's Rise -> Greenfields -> creek -> Elderwood -> Watcher's Ridge, divide into repeatable 30s segments |
| Forest/foliage | Repeat a dense woodland segment in July and December season previews |
| Weather | Repeat same outdoor segment with clear day, night, rain and snow previews |
| Camera | Repeat crossing in first and third person |
| Interiors | Original inn and forge, upper-floor route, entry/exit and original cottage |
| Combat | Original legacy encounter, movement/dodge/attack; existing boss gate unchanged |
| Atlas | Open/close map, zoom districts, search, route across creek; start F7 before opening map |
| Multiplayer | Isolated test accounts, layer changes, leave/rejoin, private rooms; inspect presence, not live user's state |

Compare using node native/tools/compare-performance.mjs BEFORE.json AFTER.json. Record p50/p95/p99, stalls >50 and >100 ms, draw calls, primitives, static/video/texture memory, stream peak and queue, terrain cache counters, atlas route cost. Matched >10% frame-time regression is a failure to investigate. Targets: median <=16.67 ms, p95 <=25 ms, p99 <=50 ms at high/60 in normal traversal. These are goals, not measured FPS. No sustained stalls, memory growth, geometry loss or save corruption. Validate both stable and optional experimental render modes separately. Cumulative actual Windows package, native/transport/vault checks and CB4 render review required; no release claim merely from source changes. 
