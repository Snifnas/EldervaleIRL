# LV1 — Confirmed level-up events
Native only. No XP formula, save format, catalogue, browser client or audio change.

- `level_up_director.gd` is a scene-independent presentation event producer. A batch contains every skill that crossed a level in the confirmed transaction; each event carries old/new level, actual XP delta, next-level progress, crossed milestones, tier, actual newly granted mastery cape (if present), source, practice flag and stable event ID.
- World cloud mutations publish after the authoritative returned snapshot matches the requested candidate. Local practice and practice combat publish after the validated revision is applied. Launcher journal uses the same contract. Rehearsals, generic snapshot refresh, login and conflict recovery do not publish. A successful in-flight retry may publish once; duplicate revisions within a director lifetime are suppressed with a bounded 256-entry history.
- Future LV2/LV3/LV4 subscribers connect to `level_up_director.levels_earned`; no effects, timers, audio or UI are added in LV1. Consumers should coordinate each batch as a single celebration; use event IDs if queuing/deduplicating presentation.
- Manual QA: complete a quest/daily/habit that crosses a threshold; repeat a command; refresh/relaunch; fail a save; practice combat; verify multiple skills and level 99. Only confirmed new crossings emit.
- Regression fixture is part of the existing native rules suite.
