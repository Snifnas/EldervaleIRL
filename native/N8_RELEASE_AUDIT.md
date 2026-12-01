# N8 release-readiness audit

Reviewed baseline: browser main `91205b8f9e6ac835a879ce305372c98698e1bccc`, native `ed1dae493e0a45c99c20a89c50560bf01a3154e9`. N7 correction run [46542087695](https://github.com/Snifnas/EldervaleIRL/actions/runs/46542087695) passed. This audit is a source/checklist reconciliation, not a new end-to-end playtest. **Decision: NO GO for native-only production. GO for isolated preview testing after green CI.**

| Domain | Implemented evidence | Remaining acceptance / gap |
|---|---|---|
| Source inventory | source-audit.json; check-source-audit.mjs; generated browser catalogue | Re-audit on any browser drift; build-time assets need visual review |
| Authentication | main.gd; session_vault.gd; Windows separate-process vault fixture | Actual hosted login, refresh, restart, sign-out; account creation/recovery remain browser-dependent |
| Save safety | save_transport.gd; state store, durable journal, command session; isolated PostgREST CAS/RLS tests | Production writes deliberately blocked; shared monotonic revision/idempotency design, hosted disposable-account acceptance, crash recovery and UI pending/conflict handling |
| Quests/daily/habits | P2 original browser oracle and practice UI; N3 journal | Actual cross-client writes and historical repair reconciliation; verify Lisbon rollover and no duplicate rewards |
| Manuscripts | Browser private PDF workflow documented in PARITY_PLAN.md | Native upload/view not accepted; enforce ownership, 10 MiB limit, private storage and metadata consistency before cutover |
| Inventory/economy | P3 reducers, original item atlas, fitting and practice transactions | All equipment slots visually accepted; live transactions and legacy instance preservation |
| Lore/world | P4 evidence, cottage, restoration, original source placements; N4 atlas/minimap | Full faction/cipher/ending UI and dynamic interaction parity not certified; verify all regional gates and indoor secrets |
| Combat | P5 original 52 species, 455 profiles, victory oracles, fixed-step live/tactical practice | Real persisted ledger, rare/legacy cases, boss gates, loot and recovery across clients; visual contact acceptance |
| Graphics/performance | HD1–12, N1 integrated regressions, HD_ACCEPTANCE.md | Actual GPU review and measured frame times; no guaranteed FPS |
| Audio | N6 original score and native ambience/cues | Audible timing, spatial mix and optional external tracks not fully accepted |
| Multiplayer | N5 loopback protocol fixture and remote avatar smoke | Hosted two-account browser/native interoperability, private-room withdrawal and reconnect |
| Packaging | N7 installed executable smoke, checksums, side-by-side installer | Unsigned preview; real Windows launch, rollback and user-data retention |
| Mobile | Existing browser companion unchanged | Alternating native/mobile real progress impossible until safe production mutation contract is accepted |

## N8 changes
- Fail closed at the lowest REST transport layer for every non-GET method except fixture PATCH. Existing owner-bound command validation remains intact.
- Exercise a complete production-shaped command against the public patch gate and non-network low-level mutation rejection. Never use a real player account.
- Require explicit terminal success markers for rules and world smoke; add bounded execution time and early Windows installer syntax validation. Existing tests remain mandatory.

## Release sequence
1. Keep browser/mobile authoritative. Test the latest green portable preview with a copy in practice mode; practice changes are discarded.
2. Agree shared server revision/idempotency protocol and backup/rollback plan before changing production. Use isolated fixture then dedicated hosted disposable accounts; no actual player writes during testing.
3. Finish manuscript and outstanding native UI/repair gaps. Run cross-client progression, equipment, lore, combat, reconnect and duplicate/lost-ack tests with before/after state comparison.
4. Execute HD_ACCEPTANCE.md and N5 two-account checklist on actual hardware. Record build SHA, renderer, settings, results and unresolved issues.
5. Require all migration checklist items verified, no critical save-loss/privacy defects, and explicit release approval. Retain browser fallback and mobile companion.

N8 automated validation is pending at commit time. No production schema, account, deployment or browser changes.
