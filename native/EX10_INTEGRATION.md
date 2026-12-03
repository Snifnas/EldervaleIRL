# EX10 — Exploration integration and optimization
This is the consolidation pass for EX1–EX9. It is not a new progression system.
## Changes
- Install the resolved discovery layout once with a four-metre spatial collision index and an eight-metre discovery index. Navigation is invalidated on installation. Small radius queries inspect only nearby cells; large-radius queries fall back to a bounded scan. Collision keeps the same conservative EX7 obstacle radii.
- Prioritize nearest discovery groups; ordinary movement constructs at most one discovery group or NPC in a frame. Deferred discovery work drains on subsequent updates, even without crossing another cell. Explicit refresh retains the synchronous path. Distance hysteresis and fail-closed asset handling remain intact.
- Existing PC10 animation rate throttling now includes rare traveller and deer actors. Rare actor cloth quality follows the existing settings. Eligibility and current conditions are rechecked before an interaction is offered.
- Discovery atlas category, gold outline diamond symbols, and a concise survey summary. Only recorded accessible locations are exposed. Rare encounter visuals and the atlas are cleared on account changes.
- Recheck outdoor gate state before forced exit from an invalidated chamber, verify arrival walkability, and request outdoor terrain streaming at the actual exit. Retain normal navigation, gait, audio and camera behavior. No new save schema, browser changes or asset downloads.
## Verification
Smoke assertions compare the indexed collision predicate with the direct reference across a 25×25 grid around each authored site and compare local lookup results to the reference scan. They exercise streaming budget, pending drain, markers, and prior EX1–EX9 integration cases. Regional exploration assertions round-trip confirmed discoveries and rare observations through the existing save serializer. EX10_INTEGRATION_OK is the test success marker, not a claim that the test has run.
Static source review and GitHub read-back are complete. Full Godot validation, graphical acceptance in both camera modes, actual scene placement, live multiplayer passage testing and performance profiling on the user's Windows RTX 5070 laptop are required before declaring the entire EX series runtime-verified. No measured FPS improvement is claimed.
## Manual acceptance
1. Inspect previously discovered sites, then cross a dense group of undiscovered sites and return. Verify no duplicate props, clipping or missing interactions.
2. Open the atlas Discoveries filter and journal; compare against the current account and unlocked regions. Switch accounts and verify no previous markers or rare actors.
3. Solve/record all three chambers; traverse both passages both ways, checking exits, terrain, camera, audio and reload position.
4. Trigger all three EX9 conditions, inspect each, change conditions, leave and return. Verify the journal record remains and duplicate observations do not change the economy.
5. Use existing performance capture while walking near discoveries, entering/exiting corridors and viewing rare actors on balanced/high/cinematic. Compare median and p95/p99 frame times, draw calls, video/static memory and streaming peaks against the preceding build.
