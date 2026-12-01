# Account and journal playtest fixes
- Signed-in Windows cloud play defaults on; preview and isolated practice remain explicit alternatives. Launcher journal uses the same revision-checked save coordinator as world actions.
- NPC quest acceptance is linked to opening a quest, including other eligible offers from the same hub. Existing browser discovery predicates and prerequisites remain authoritative.
- Lore cards link to the exact authored regional quest list, including undiscovered requirements, without discovering or completing them automatically. Skills stay full-width in the journal; the persistent world HUD is unchanged.
- Equipment detail reports actual eligibility, player level and cosmetic overrides; sweep checks all owned wearable items at level 99 with regions unlocked.
- Normal creatures are tested in every region without completing boss lore. Rare, legendary and boss gates remain deliberate; error messages distinguish them.
- Defeat opens a dedicated respawn screen after the terminal snapshot is handled.
- Original transparent vector wordmark (DejaVu Serif outlined letters), system-font UI inspired by fantasy MMO typography, real 1920x1080 engine title render generated in CI with all HUD and overhead labels hidden. No claim to use Jagex's original typeface or art.
- Live production account and Windows visual testing still required. No account data was mutated by this development pass.
