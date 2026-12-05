# Freedom of Adventure (FA1–FA10)

User direction 2026-12-05: choose quests from NPCs without artificial sequence; expand handcrafted outdoor, indoor and PC adventures. Native Godot primary, mobile companion later. Adventure rather than obligation. Related Greater Alderwick AE_MASTER.md: AE15 validation/repair remains separate and mandatory.

## Roadmap
- FA1 — NPC quest selection: list all eligible independent assignments, distinguish available/in-progress/completed, allow parallel discovery, preserve authored genuine prerequisites.
- FA2 — reputation and flexible prerequisites, audit incidental linear chains vs real dependencies; no bypass of lore/boss/region gates.
- FA3 — adventure board with context (outdoors/indoors/PC), time and activity filters.
- FA4 — 50 handcrafted unique outdoor quests.
- FA5 — 50 handcrafted unique indoor quests.
- FA6 — 50 handcrafted unique computer quests.
- FA7 — secret quests and unusual adventures.
- FA8 — unique balanced rewards, equipment and physical trophies (legal reusable assets only).
- FA9 — NPC dialogue, narrative integration and reward balancing.
- FA10 — native/mobile parity, persistence, performance, regression and final Windows release validation.

## FA1 design and acceptance
Existing native/quest_rules.gd hub_target selects a preferred quest; landscape.gd _talk_to_npc has secondary assignment buttons but excludes already known quests outside mind hub. Introduce pure hub offer enumeration, deduplicate by existing quest name, retain region/personal/visibility/prerequisite checks, distinguish active, available and completed as applicable. Ordinary NPC dialog renders explicit selectable rows; preserve visiting NPC restrictions and specialized roadward, media, game dialogues. Existing discover/track command and journal remain authoritative; selection does not complete objectives, award XP or forcibly replace current tracking. Sequential book/TV/game steps and explicit prerequisites remain intact; FA2 audits which authored dependencies should be loosened. Existing name-based identifiers, discoveryEpoch 16 and cloud schema unchanged; no migration or production account writes. Preserve already accepted and completed quests, quest XP only from legitimate objectives and daily activities. Avoid duplicate tavern buttons, preserve non-quest conversation actions. No new assets.

Tests: isolated fixture for multiple independent assignments in same hub, discovered vs undiscovered, completed, explicit prerequisite, region lock, hidden personal entry, duplicate names, fallback and no state mutation; use existing native CI where possible. Verify ordinary conversation, tavern visitor and specialist routes, accepting second quest without resetting first, journal/tracking and save reload. No new per-frame work. Rollback source commit if regression; no schema migration. Do not mark runtime or Windows passed until CI evidence; final FA10 and pending AE15 release gates remain mandatory.

Status: FA1 source implemented; runtime validation pending. Added pure hub_offers in quest_rules.gd; ordinary NPC conversations now list all eligible assignments with Accept/Continue/Revisit actions and prevent duplicated tavern entries. Added synthetic gate/parallel discovery tests to existing quest_rule_cases.gd (existing CI suite). Specialist dialogues and interior curiosity preferred target remain unchanged. No engine execution in this environment. Next: verify cumulative CI, repair any failure, then FA2. Baseline main 9204c6be11d0c88f24f2defed5bbaadd4363d98c. Local container lacks Godot and GitHub DNS, connector Git writes and CI are available subject to service limitations.

## FA2 implementation
Reviewed authored Alderwick expansion objectives. Removed incidental predecessor links for 78 named standalone assignments (some already independent) and everyday errands; retained original campaign, scholar/media/game sequence, and explicit OUTSKIRTS_LINKS, including the ring witnesses. Four capstones (A Puzzle for the Ages, The Working Prototype, The Garden Gathering, The Grand Exhibition of Nothing) replace the arbitrary predecessor with any two other distinct completed assignments from the same hub. Existing accepted/completed quests are grandfathered for new reputation gates. Reputation is derived from completed quest records, with no new currency, XP, save migration or writes to user accounts. Source browser catalogue and native resolver share minHubRep site metadata; native dialogue shows reputation and locked capstone hints. Native tests verify alternative paths, deduplication, explicit gates, discovery, grandfathering and actual catalogue metadata. Browser-derived fixture regeneration and cumulative Godot/Windows/companion validation required; no runtime validation claimed. Other authored chains intentionally unchanged pending separate content review. FA3 next.
