# SS — Companion Skin Shop & Arena Experience (SS1–SS10)
User direction 2026-12-08: dedicated icon and destination for Skin Shop and Combat Arena within More; improve skin catalogue organization and rarity clarity. Companion only; five primary tabs remain. Related [SK](SK_MASTER.md), [FC](FC_MASTER.md). Preserve existing account, gold, skin IDs, prices, XP caps, entitlements, regional combat and native compatibility. No new services, production test writes or art that misrepresents actual models.

## Passes
1. SS1: integrate entries in More with original gold/green SVGs, dedicated inline routed pages, browser history and back, scroll restoration, lazy existing wardrobe/arena mounting and disposal on navigation/profile change; preserve modal paths for other callers and native/archived source. Rotate companion cache and add focused route/menu regressions. Shop title distinct from Character. No economy changes.
2. SS2: central six-tier rarity order, colors, symbols, accessible labels, validation; retain SK7 balance.
3. SS3: catalogue cards, search, rarity, skill, combat style, ownership, affordability filters and sort; separate shop/earnable/all; distinguish unavailable and locked.
4. SS4: actual verified GLB thumbnails, consistent framing, compressed assets, lazy delivery; no fabricated art or viewer per card.
5. SS5: dedicated inspection, real rotatable preview, effective capped stats, XP, perks, acquisition and comparison with equipped skin.
6. SS6: themed purchase confirmation, authoritative balance/receipt, duplicate/conflict handling, confirmed-only celebrations and separate equip.
7. SS7: owned wardrobe, active skin, favourites, collection counts; preserve eligibility and no swap during combat.
8. SS8: dedicated arena UX, regional/boss/training categories, rewards and resume; retain FC server authority.
9. SS9: cross-links between skills, shop, quest/boss and arena, shared account state.
10. SS10: integrated polish, 320px+ layouts, keyboard/focus/reduced motion, Chromium/WebKit, PWA cache/offline, purchase/equip/XP/arena regressions, performance and release confirmation. Intermediate targeted tests; final full relevant pipeline and production verification mandatory.

## SS1 implementation contract
Existing `mobile-nav-mc4.js`, `scripts/publish-companion.mjs`, `mobile-wardrobe-sk4.mjs`, `mobile-combat-fc2.mjs` and companion tests. Use companion-only route adapters and existing purchase/RPC guards, no schema changes. Route changes must not restart encounters or commit purchases; account change invalidates prior view; delayed imports must not mount stale routes. No duplicate floating buttons. Rollback by reverting SS1 source commit and republishing with a fresh cache revision. Existing MR6 full suite failure remains separate, not waived. 
Status: planned; next SS1 source and focused verification.

SS1 source pass: integrated two More rows and inline routes, kept original modal callers and transaction/RPC logic, rotated cache. Pinned-source publisher transformations, classic script parse, module syntax smoke and navigation menu smoke passed in connector JS; full build/browser/device tests pending. Next SS2 after targeted route validation; final SS10 gate remains mandatory.

SS1 follow-up to 6042e21caa67c342c7ace69af0534a281f1481db: preserve mounted shop during pending sync, register Chromium/WebKit fixture for actual More tile placement, inline routes, browser back/forward, switching to Skills, and no account mutations. Browser run pending; no claim of release.

## SS2 source pass (2026-12-08)
SS1 CI 48044045638 and skin foundation 48044045612 failed at obsolete FC1 publisher assertion for removed floating button; updated test to assert integrated route and actual menu markup instead. Six-tier immutable definitions in shared/skins/wardrobe.mjs, badge and card border in all wardrobe/shop states, explicit tier number and distinct symbol, rarity filter and stable optional ordering, fail-closed catalogue rarity validation on publication, neutral unclassified fallback for runtime malformed entries, cache rotation. Default catalogue order maintained for established purchase workflow. No modification to gold, XP, ownership, combat, native or catalogue values. Exact SS2 pure tests executed in JS (tier validity, stable sorting/filtering, contrast, current catalogue and invalid input); UI module syntax parsed; browser fixture registered but unrun. Arena loadout rarity deferred to SS8. Final full build/device verification remains pending; next SS3 after focused checks. Rollback by reverting exact SS2 commit, republish cache. No guard exclusions or account writes.
