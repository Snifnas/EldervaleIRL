# I11.8 — Integration review and hardening

Reviewed I11.1–I11.7 sources and checked the existing exported catalogue: 72 unique ordered route entries, 27 through the account checkpoint, 45 remaining. No actual episode or reward progression is modified by this update.

- Normal quest tracking, auto-adopt if no other quest is tracked, explicit toggle, quest-site atlas marker, doorway guidance, HUD episode identifier and finale untracking. Existing other tracked quest retained. Remove obsolete outdoor NPC fallback so failed site installation cannot create an orphan quest keeper.
- Save boundary checks for changed media records: account ownership, route/version, checkpoint, sequential append-only viewing, no removal or rewrite of previous episode records, valid theory journal and earned cosmetic preferences. Unknown existing extension keys preserved. Unchanged malformed media data does not block unrelated legacy actions. This is native client validation, not a server-authoritative anti-cheat mechanism.
- Original theory links remain bounded by the first prediction's viewing frontier.
- Reuse projector PCM across world instances, avoid redundant exterior lighting updates, bound animation clocks and avoid repeated cosmetic entitlement lookups.
- Added integrated regression checks for tracking, acceptance, completion, save retry and lost acknowledgement, rollback, invalid episode/cosmetic, serialization, finale and audio cache. Earlier I11 fixtures retained.

GitHub combined status on I11.7 returned a successful Vercel check only; the available workflow-run lookup returned no PR runs. No Godot executable in this working environment. Godot parse/compile, GPU appearance, cloud round-trip and frame-rate measurements remain unverified. No browser/mobile files, database schema or production account writes. Native release acceptance still requires the existing Godot CI and manual walkthrough.
