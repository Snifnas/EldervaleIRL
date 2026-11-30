# Native migration checklist
Status: IN PROGRESS. The browser remains the production game. No new Supabase project; no destructive migration.
Mark complete only when functional parity is tested against current browser main, native release and existing cloud accounts. Read-only data or mock UI does not count as complete.
- [x] Native account authentication and read-only cloud snapshot.
- [ ] Remembered session: Windows DPAPI storage, token rotation, expiry, disconnect; verify restart on Windows with real account.
- [ ] Character and exact equipped art across all slots, animation and cloth quality.
- [ ] All regions, terrain, architecture, NPCs, interiors, map, exploration and discoveries.
- [ ] All quest chains, prerequisites, NPC dialogue, daily tasks, habits, manuscripts, shared reward rules.
- [ ] Safe shared cloud writes and conflict handling; test browser/native alternating actions, account ownership, duplicate rewards, concurrent changes and reconnect.
- [ ] Equipment mutations, inventory, shops, crafting, relics, collections, cottage.
- [ ] All combat creatures, boss gates, loot, bounties, effects, animation, history.
- [ ] Soundtrack, sound effects, music discovery and audio controls.
- [ ] Full lore campaign, chronicle, achievement and adventure history parity.
- [ ] Windows playable build, performance and local playtest; automated regression suite and parity audit against latest main.
- [ ] Release approval: all preceding boxes verified, no unresolved save-loss or critical gameplay bugs.

## v0.7 progress (partial, not parity)
- Animation-derived walk/run foot contacts, separate grass/dirt/wood samples; runtime calibration and phase wrap checks. Local audible synchronization still needs player verification.
- Five accessible indoor previews with distinct furnished layouts, collision, cutaway walls and reversible entrance transitions. Shop transactions, housing ownership/actions, indoor NPCs and full region coverage remain pending.

## v0.8 map parity work
- Export from the production browser world generator at its final placement stage, preserving static geometry, collision shapes, terrain, river, all 13 region boundaries, final room/NPC positions and all authored curiosity records. Export generated files from the exact main commit and record counts/source hash. No hand-picked subset.
- Native streams spatial chunks, uses original map dimensions and progression gates, and offers a full atlas with zoom, region selection, marker filters, waypoint snapping, and curiosity inspection. Local inspections do not write discovery rewards.
- Source export v2: 56 buildings / 83 original floor meshes and plans / 1,140 indoor interaction points, with zero unreachable source-plan spots; 54,347 vegetation/scenery instances from 86 source templates. All 27 authored outdoor curiosities placed, 85 people, 335 quest sites, 395 map objects, 13 regions. Exact deterministic placements; photographic/scanned material overrides are not exported.
- Native floor interactions, door toggles, stair transitions, cutaway geometry and floor atlas; outdoor atlas marker filtering and collision/region-aware routing. Native effects for source fountains, market awnings, bunting, clocks, orreries, kites, vanes, chimney smoke and locked gate barriers. These effects use the original placement records, not exact browser shaders.
- Outstanding map/gameplay parity: account-specific building/lore restoration, housing upgrades, indoor NPC activity, encounter/combat state, full weather/seasonal/lighting and art pipeline, browser discovery rewards (still read-only). Local Windows playtest and GPU/performance review required; do not mark whole migration complete.

## v0.9 foundation and full migration plan
- See [PARITY_PLAN.md](PARITY_PLAN.md) and [source-audit.json](source-audit.json): source-pinned file inventory, dependency-ordered feature migration, exact state/reward invariants and release acceptance criteria. No production writes or SQL changes.
- Browser-authoritative gameplay catalogue and offline fixtures are generated from the real bootstrap; Godot pure rules for daily selection (including pinned/legacy boards and Lisbon day), level thresholds, reward estimates, wearable eligibility and regional progression. Save contract preflight/classification is offline only; not a production save implementation. Journal displays current board and original quest reward metadata read-only.
- Next blocker: safe central state store, durable per-owner drafts, real CAS write integration and disposable-account verification before turning on quest, habit or discovery mutations. Do not mark the game ready for native-only play yet.

## P1 state lifecycle (implementation, validation pending)
- Central confirmed-state store with deep-copy snapshots, owner/row validation, exact CAS request construction, single-flight immutable draft IDs, durable-save/clear callbacks, and explicit uncertain-response/restart/conflict classification. Authenticated GET now checks row owner and revision; stale snapshots are cleared on failed refresh.
- Deterministic fixtures cover duplicate submission, owner mismatch, failed durable storage, zero-row PATCH, lost acknowledgement, restart, cleanup failure and concurrent cloud changes. Existing Godot rules CI runs the fixtures.
- No production PATCH is wired. Actual encrypted draft storage, domain reducers, secure reconnect and disposable-account RLS/concurrency tests remain release blockers. No boxes marked complete.

- Added Windows-only encrypted immutable draft journal (DPAPI-wrapped random keys, AES-CBC with HMAC-SHA256, atomic publication under a directory lock, owner/command-scoped removal). Large-draft roundtrip, wrong-owner access, duplicate and tamper rejection are in Windows CI. No production draft is created yet. A stale lock after a process crash is intentionally fail-closed; recovery UX and actual transport integration remain pending. Retry attempts now have separate IDs to reject delayed callbacks.

## P1 authenticated transport (isolated integration, CI pending)
- Owner-bound HTTP adapter reconstructs CAS filters and requests one complete returned row; refuses non-loopback PATCH before any network call. Coordinator connects the durable-journal interface, central store, fresh preflight GET, bounded single-flight attempt and GET reconciliation. No automatic replay. Production main remains GET-only until acceptance.
- Added separate disposable PostgreSQL/PostgREST CI service seeded with the browser's real adventurers schema and ownership policies (fixture auth.uid and signed test JWT). Tests perform real REST writes, a competing stale client, lost acknowledgement, cross-account reads/writes and a production endpoint block. No hosted database changes or player-account credentials.
- The isolated CI gate must pass before live disposable-account verification. Browser has no server command ledger; conflicting newer saves still require explicit review. Windows encrypted-journal tests and stale-lock recovery remain separate release checks.

- Initial local PostgreSQL/PostgREST CI run 46386082928: actual REST/RLS job passed. The Windows job detected an encrypted large-draft roundtrip failure; hardened JSON-semantic comparison across integer/float parser boundaries, non-JSON type validation and reason-only fixture diagnostics. Windows retest required. Conflicting snapshots are now hidden from the coordinator UI rather than presented as fresh state.

## P1 native login integration and live-schema audit (validation pending)
- Run 46386615711: Windows DPAPI plus encrypted large-draft/tamper/account-isolation tests passed; isolated PostgREST CAS/RLS tests passed. Original Windows roundtrip failure corrected by JSON-semantic comparison.
- Read-only live metadata audit confirmed owner SELECT/INSERT/UPDATE policies, 512 KiB JSONB constraint, discoveryEpoch=16 and rewardEpoch=18 constraints. No player data queried. Isolated fixture now also applies original source discovery/reward migrations and immutable username trigger; preflight refuses incomplete rewardRepairEpoch and historical marker changes.
- Native login and refresh now use the same owner-bound REST adapter and recovery coordinator; foreign-owner pending journals prevent sign-in, confirmed state alone is shown, expired authentication preserves encrypted drafts, manual disconnect is blocked for unresolved commands. Production PATCH remains hard-blocked; no gameplay command is staged by UI.
- Added actual simultaneous REST CAS race and migration-constraint rejection tests. CI checks the triggering revision and skips publishing stale generated assets when another commit has advanced the branch. Real hosted disposable-account verification and user Windows playtest are still pending.

- Run 46387020067 identified a real wire-format issue: Godot parses integer JSON numbers into floats and originally emitted `16.0`, rejected by production's text-based migration marker constraints. Added recursive browser-compatible integral-number normalization to the REST body, draft encoding and preflight, with explicit regression fixtures. Re-run the expanded local database gate before enabling any production writes.

## P2 quest and reward foundation (implementation, CI pending)
- P1 local full validation run 46387207483 passed (Linux/Godot, Windows DPAPI, actual concurrent CAS/RLS and live-schema constraints). Hosted disposable-account and real Windows acceptance remain open; production PATCH still blocked.
- Ported browser quest knowledge, visibility, chain availability, prerequisites, lore chapter/reputation/town gates, relic gates, tracking, idle adoption, next-chain selection and full-state discovery/tracking reducers. No XP from discovery or tracking.
- Ported reward-specific v65/v66 equipped scaling, sets, socket families, skill outfits, automatic best-tool tie-break and XP/material/clue effects. Updated catalogue generation to v2 and added browser-runtime oracle fixtures for every quest in four profiles plus discovery/tracking state and every skill's gear bonus in three profiles. No manual replacement quest catalogue.
- This is an offline foundation; actual objective, daily and habit reward commands, diary/repair reconciliation, manuscript integration and playable UI still need to be completed. No new checklist boxes marked complete.

- Implemented offline domain commands for quest objectives (partial credit, explicit completion, cap, next-chain, completion bonus, bound gear and Masterwork Seal), daily board pinning and preferences, daily completion/rare fragment, assigned Iron Discipline habit and lifetime crests, original XP/GP and level capes, seeded loot, material carry, relic objective attunement and pity, region unlocks, achievement diary and exact history timestamps. Commands accept no arbitrary XP and reject stale steps/days and repeated completed actions. Only complete candidate snapshots are returned; no UI writes.
- Browser oracle v3 drives the actual original action/habit form submit handlers under a fixed clock/RNG and suppresses unrelated render-time migration/repair code. Compare full JSON before/after for split objectives including Maple, daily tasks, rare drops, habits and gathering. Validation pending; remaining render-time repairs/lore, manuscripts, live disposable-account test and native UI wiring are not implemented by this pass.

- P2 first predicate/gear oracle run 46388101058 passed all three jobs. Added isolated in-memory practice progression from the start screen (fresh synthetic character or deep copy of a signed-in snapshot), original hub quest selection, NPC discovery, journal tracking and objective forms, daily preferences/completion, assigned habit forms, and curiosity milestones. Practice state is visibly marked, has separate revision checks, never reaches cloud transport and is discarded on exit. Production mode stays read-only. Added a smoke test for journal-to-world command routing and stale-revision rejection; visual usability and actual Windows playtest pending.

## P3 economy and equipment reducers (CI pending)
- P2 practice UI run 46389128012 passed Linux build/smoke, Windows vault and local CAS. Native practice remains isolated from real saves.
- Added pure equipment, protected sale, regional buying/discounts, gathering preference, legacy forging, relic crafting/upgrade transfer, sockets/returns, salvage, loadouts, outfits, cosmetic aliases and dye commands. Expanded effect caps to all browser v65 effects; no virtual XP. Browser oracle v4 exercises original browser handlers and v65 engine for every relic recipe plus inventory/cosmetic transactions, comparing complete JSON and effects. Production transport still blocked. Food/combat, cottage, native item art and full equipment UI remain open.

- P3 native economy journal: searchable, paginated bank/collection/merchant stock, toolbelt and gathering selection, legacy and relic workshop, item dossier, loadouts, skill outfits, cosmetics/dyes and an on-demand rotatable fitting preview. Merchant NPCs open their regional stock. All changes remain in the isolated practice session. Native avatar now applies appearance aliases and dye colors and uses authored designs for additional weapon/tool attachments. Some item geometry still uses existing approximations (e.g. staff silhouette); complete unique item meshes/icons and all accessory slots remain a visual acceptance blocker. Added UI smoke coverage for inventory-to-avatar command routing.

- P3 transaction run 46391004946 passed all jobs, including 168 full-state economy comparisons (151 actual source relic recipes). Added 64 px atlas export of all 994 original browser item SVG artworks, checked every tile for nontransparent pixels, with native bank/collection/merchant/workshop icon lookup. Catalogue v5; validation pending. Existing 3D geometry is still only partial parity and not represented as a complete model library.

## P3 cottage economy and P4 chronicle foundation (CI pending)
- Added source-defined cottage ownership, all 18 furniture purchases and free owned-style changes, four trophy mounts and quest/diary/region/item/lore/habit eligibility. Native Cottage tab and Alden entry use the same practice transaction boundary. No furnishing XP. Interior GLB variations are not yet dynamic; management does not yet update the rendered furnishings.
- Added exact 227-record evidence gating, regional investigation predicates (four main records + review before boss), faction reputation, letters, ciphers, traveller accounts and permanent ending command gates; native chronicle now displays only recovered evidence and accessible regional text. Added home and investigation/evidence browser oracles across fresh, partial and resolved states. Full visual evidence graph, illustrated memory screens, faction reward sync and remaining dynamic world/lore UI still pending. No production writes.

- P4 correction: run 46392275031 passed cottage transactions and transport/Windows checks but failed evidence parity because GDScript bool() cannot convert object-valued historical milestone records. Added explicit browser truthiness semantics for discovery and boss predicates, legacy-record regression and diagnostic missing/extra clue IDs. Added spoiler-safe native evidence board (pan/zoom, region selector, selection, discovered cross-links only). Latest validation pending.

- P4 indoor interaction routing: guarded cottage entrance, original per-floor hidden-detail milestones, no XP, quest-station discovery, journal and trophy interactions, and current-act-only traveller spawns with account recovery. Floor plan copies prevent accidental persistent mutation of original door state. Production writes remain disabled.

- P4 original cottage geometry export: source-only instrumentation separates rug, lamp, bed, hearth, table and shelf batches; export four style tiers per original floor without changing the source collision layout. Catalogue v7. Native selection wiring and validation still pending.

- P4 dynamic cottage runtime: loads the original base floor plus only required style tier GLBs, independently toggles six source-authored furnishing mesh groups and refreshes the current room on snapshot changes without moving the player or altering collision. Added smoke regression for independent rug and lamp swaps. Dynamic trophy geometry and general indoor NPC animation remain pending. Validation pending.

- P4 state-driven regional restorations: source exporter captures original browser monument triangles at the source placement, including each regional secondary decoration and Alderwick final-choice variant. Native world reveals them after regional records and guardian victory; culls by proximity. Catalogue v8; added fresh-character spoiler/geometry smoke assertions. Validation pending.

## P5 combat rules foundation (CI pending)
- Added source-defined combat stats, weapon classes, accuracy/damage, incoming mitigation, attack telegraphs, phase thresholds, shields, heavy interruptions, parries, exposure, status effects and relic procs as pure Godot rules. Browser runtime fixture export covers 455 enemy/difficulty/rarity combinations (52 original enemies, five modes, rare wildlife variants), six turns each, and two stats profiles. No combat writes or arbitrary skill XP. Remaining: actual encounter controller, 30 Hz world AI, original site placement, models/animations, persistent reward ledger, food and boss-gate integration.

- P5 placement: execute original browser placeRegions against the original world bounds, collision, river, paths, safe settlements and region functions; export stable encounter IDs, exact coordinates, compact/rare flags and safe zones. Export asserts all 52 original base species/bosses and safe valid positions. Corrected combat stats oracle to pass browser's skill-name level callback rather than XP values. No runtime spawns yet; CI pending.

- P5 persistence: independent v59 combat domain implements combat state, encounter IDs, boss eligibility, victory ledger, first/rare rewards, wildlife cooldown, cleared curses, difficulty seals, daily loot limits, mastery, consumables, bounties, regional seals, material crafting and peaceful legend observations. No generic grant-victory command and no XP. Added 52 browser-runtime first-victory full-state oracles and duplicate-victory/boss-gate checks. Not yet wired to actual encounters; legacy migration and extended rare/rematch/legend oracles remain open. CI pending.
