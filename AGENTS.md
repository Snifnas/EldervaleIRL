# Eldervale IRL repository instructions

## Mandatory durable integration plans

Whenever an implementation or integration plan is created, expanded, reordered, or changed, create or update its **detailed canonical Markdown plan in this repository and commit/push it to main**. Do this before proceeding with implementation, not merely in a chat answer. The current conversation is not a source of truth. This applies to every feature, subsystem, redesign, migration, asset integration, and multi-step roadmap.

- Read `native/plans/INDEX.md` and the referenced plan on current main before starting or resuming; reconcile actual Git HEAD, other concurrent commits, and CI evidence. Continue the next incomplete step, not a guessed step number.
- Record goals, scope, constraints, architecture, existing systems to preserve, stable IDs/data migrations, detailed numbered implementation passes, dependencies, exact files/assets and provenance, test/acceptance criteria, performance/security risks, rollback strategy, status, blockers and next action.
- When a user changes a plan, explicitly record what changed and why; update the canonical plan and index. Commit the plan itself before new work; record exact implementation commits, commands, actual test results, remaining checks, and next step in the same or subsequent implementation commit. Distinguish planned, implemented, verified and released. Never mark failed, skipped or unrun tests as successful.
- Keep a single authoritative plan per feature (existing masterplans may remain canonical). Link related plans; do not duplicate or silently supersede their sequence. New plans live in `native/plans/`, including repository-wide work so the plan index is centralized.
- Use compare-and-swap updates to main; re-read and reconcile if HEAD changes. Do not overwrite another chat's work.
- Intermediate phases can proceed without waiting on all CI approvals; the final integrated build must pass the specified validation and release gates. Never silently enable reserved gameplay, write test data to production accounts, or bypass a failing required check.
- User constraints: native Godot is the primary game; web is the companion; zero-cost legally reusable art assets only; preserve existing accounts, quest progress, and frame pacing on RTX 5070 laptop. No paid assets or unauthorized copies.

For a new chat: read the index, open the active canonical plan and its detailed subplans, inspect the latest implementation and CI, then continue the next incomplete step. A chat summary or memory is helpful, but not a replacement for the committed plan.


## Mandatory end-to-end equipment integration (user directive, 2026-12-07)

Every user-supplied equipment asset is a request for fully functional equipment in BOTH native Godot and the mobile companion, unless the user explicitly narrows scope. Do not stop at an upload, loader, manifest, candidate preview or plan. Follow the canonical equipment acceptance contract in [MA_MASTER.md](native/plans/MA_MASTER.md). Preserve existing item identity, stats, ownership and acquisition when replacing art. For genuinely new items use balanced stats, requirements, rarity and legitimate acquisition consistent with existing progression; never silently grant items or write test data to production accounts. Process, optimize, fit, bind/skin, mask covered geometry, make an actual-model inventory icon, register both renderers, verify equip/unequip, persistence and animation/visual/performance checks, and complete final validation. Intermediate safe fallbacks are allowed, but clearly label missing functionality and blockers; no claims of playable/completed status until verified. Reuse this workflow for every later equipment addition, without requiring the user to request each step separately.
