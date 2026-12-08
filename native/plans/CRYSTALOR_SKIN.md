# Crystalor — full skin integration

Source supplied 2026-12-08: Crystalor.zip, containing Crystalor.glb and macOS metadata. GLB v2, 152,012,756 bytes, SHA-256 33e83c3de103cee8e8378d8897af94564dd32150874da00f436f012f671a9e1c; Tripo node/material names; 2,801,942 vertices, 4,958,090 triangles, one mesh/material, three embedded 2048x2048 JPEGs (normal/basecolor/metallic-roughness), no skeleton, weights or animations. Local bounds height 0.981384m before scaling. User supplied source, no separate distribution license evidenced. Keep original private. Baseline inspected 9ea25bcb1feed73ea79c8ccccf8a9e8d0fe91ebb; native validation pending and level-up CI running. Follow [SK_MASTER.md](SK_MASTER.md), [AI_MASTER.md](AI_MASTER.md), [SS_MASTER.md](SS_MASTER.md).

## Proposed product definition (not enabled)
- Stable ID crystalor; display Crystalor; epic; 2400 gp in Skin Shop, comparable to Sakura Revolver and Skyborn Vanguard. Proposed +6% defence, +4% HP, +15% Mining XP, +10% Smithing XP; no passive initially, no stacked effects. Fixed combat kit remains provisional until geometry and grip reviewed; no invented weapon/shield. No ownership grant or account writes.
- Native primary, companion shop/wardrobe/arena parity, real model preview, explicit price and effective bonuses, persistent legitimate selection. Never sell a missing/broken asset or approve a static model as animated.

## Passes
1. Source audit and optimization: retain materials, UV seams, texture quality, silhouettes; use canonical asset_optimize or process-skin tooling where available. Companion <=250k triangles (target 110k); native 50k/22k/9k LOD, 2K textures. Verify byte hashes, geometry and four-angle render; record any alternative optimizer and caveats.
2. Transfer optimized derivative via established verified pipeline; private WIF runner still blocked, do not publish raw source. Confirm distribution rights and verify complete asset/thumbnail before any live catalogue reference. Use exact source SHA and independent transfer checks; no fake art.
3. Rig/weight and bind native skeleton, normalize player scale, identify and separate actual weapons/shields, transfer required movement/combat animations, review hand contacts, clipping and floor contact. Validate SK2/AI5 and remote/first-person paths; no procedural fake rig approval.
4. Register mirrored shared and native catalogues; actual preview and thumbnail, shop purchase/entitlement, arena, wardrobe and XP/combat reducers using legitimate authority. Balance against current catalog and preserve SK5 gating; no production test writes or double bonuses.
5. Verify rules, reward and DB fixtures, companion build/browser tests, native headless and Windows build, rendered animation and RTX 5070 frame pacing; final CI and release gate. Rollback by disabling sale/activation while preserving ownership and original source.

## Status
Source audit completed locally; no optimized artifact, rig, binary upload, shop registration or release verified yet. Direct git checkout unavailable (DNS), connector can write text, private WIF and native SK5 still unresolved. Next: local optimized candidate or authorized intake, then rig and verify. Record actual output hashes and commits as work proceeds.
