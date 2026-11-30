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
