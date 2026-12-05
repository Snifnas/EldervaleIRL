# AE9 — Greater Alderwick population infrastructure
Status: planned 2026-12-05; based on AE8 main b75e789. AE8 and CB4 acceptance remain outstanding. Native-only, €0, Practice-only until AE4 release.

## Implementation
- Six building-linked residents with explicit immutable ae9:* identities, original names/roles/dialogue, no quest hubs or reward grants. Bind to resolved AE7 building/CB2 precinct IDs; never infer identity from display name or coordinates. Existing NPCs, quest and discovery keys remain untouched. No live save or database changes.
- Resolve outdoor workplace and short daily routines deterministically from the actual adopted plot frontage and access geometry. Screen all candidates and path segments with the authoritative annex layer pose (terrain, structures, vegetation). Keep residents off doorways, road centerlines and each other; reject invalid assignments rather than spawn in blocked terrain.
- 16 m cell index, local neighborhood lookup, hard actor cap, one build per frame, distance hysteresis and bounded animation work. Use existing modular avatar/wardrobe and animation LOD. Pause when inside a room, on decks, in modal/photo mode, or outside Practice; no cross-layer interaction. Nearby dialogue is local flavor only; no discovery or quest mutation. Preserve all legacy discovery state, NPC routines and gate behavior.
- Add native fixture for deterministic IDs, plot association, routine and route validity, spatial query, no legacy unlock, bounded active population and no account writes. Register in native CI. Verify actual CI and Windows build when available; hardware visual/performance acceptance remains AE15. No claim of release readiness from static checks.

Next AE10 exploration/story after AE9 implementation; carry outstanding acceptance gates forward.
