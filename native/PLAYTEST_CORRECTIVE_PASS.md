# Native playtest corrective pass

- Compact original fantasy HUD, persistent 24-skill dock and clickable combat actions. Existing journal and progression remain intact.
- Default live Lisbon solar clock; migrate legacy fixed-day defaults. More frequent weather refresh, visibility-aware fog, stale sample fallback.
- Signed-in read-only world supports isolated combat rehearsals; no cloud writes or rewards. Existing practice mode retains isolated progression. Boss and safe-zone gates remain enforced.
- Creature patrols use actual walkable positions, space between actors, broader radius, and nearby target labels. No changes to canonical site/quest IDs.
- Both mouse buttons orbit the camera outside UI. UI controls retain click handling.
- Stronger physical cape response and layered shader motion; explicit reduced-motion preference still honored.
- Dark cutaway interior background, warmer local lighting, textured foundation and animated hearth material, cached cutaway nodes. No changes to navigation or floor layouts.
- Previous hidden-face material initialization regression fixed.

Windows visual QA: verify login, live clock, map open/close, HUD at 1280×720 and larger, left drag, nearby mobs and action buttons, two adjacent creature patrols, cape during run/turn, and multiple interior types. Production save boundary unchanged.
