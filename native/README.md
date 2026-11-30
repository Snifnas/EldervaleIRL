# Eldervale Native — migration test client

Open **native/project.godot** in **Godot 4.5.1 Standard**, press F5, then sign in with your existing browser account. Pull the latest validated generated-assets commit after the linked native CI run finishes. Do not copy native files onto main.

## Portable Windows preview (new CI gate)

When **all four jobs** of Native Godot validation pass, open that run's Artifacts section and download `Eldervale-Windows-Preview`. Extract the ZIP and keep `Eldervale.exe` and `Eldervale.pck` together. Launch Eldervale.exe; no Godot editor required. This unsigned preview may trigger Windows SmartScreen; verify the source commit and SHA256 checksums before using it. Do not run unexpected executables from elsewhere. The previous fully validated editor-based version remains available while the new packaging gate is pending.

## What to test

The signed-in world reads your real character. Practice progression copies a snapshot in memory, and **discards every change when you exit**. It is not a second cloud save. Do not use practice for actual real-life quest completions you want to keep. Keep using the browser/mobile companion for real progress until live-save acceptance is complete.

- Sign in and compare existing XP, coins, quests, equipment and bestiary. Refresh after completing a browser quest.
- Start Practice progression. Try discovering a quest, tracking it, completing a partial objective, a daily commission and a habit. Verify equipment and rewards.
- Visit the map, buildings and curiosities. Test cottage furnishing changes, indoor doors/floors and lore evidence board.
- Approach a habitat and press B. Try tactical and real-time combat, including retreat, food, and movement after combat. Check the boar and cursed merchant when unlocked.
- Press U for recovery; try the free settlement rest. Verify the journal, bounties, and one-time rewards.
- Press F8 for graphics. Start on High; compare Balanced if performance is poor. Try dusk, night, rain and fog. F9 opens photo mode; F10 captures a clean PNG in the Godot user data photos directory.
- Report actual FPS, visual defects, crashes, missing assets and the error text. Headless checks cannot certify appearance or feel on your hardware.

## Controls

WASD / arrows — movement; Shift — run; Q/E or right drag — camera; wheel — zoom. J quests, K skills, I inventory, L daily, M map, F talk, G inspect, H interior, B encounter, U recovery, F3 diagnostics, F8 graphics, F9 photo, F11 fullscreen, Esc return/retreat.

Real-time combat: Z attack, C heavy, G guard, V dodge, R special, T food, Y ward.

## Safety and remaining work

Production PATCH is hard-blocked. Cloud reads and per-owner encrypted local pending drafts have automated regression coverage; hosted disposable-account write acceptance is outstanding. Native-only release, complete visual acceptance, remaining gameplay parity and performance profiling are not done. This branch is a test client, not the finished release. No browser changes or production character writes are required to test it.

Graphics recovery: select **Porto** in F8 Weather for the browser's Open-Meteo city forecast (no device-location request), or Clear for a deterministic fog-free preview. F3 toggles FPS, frame time, draw calls, chunks and active creature counts. Use F11 to toggle fullscreen. Inspect a sword grip from both sides, an unhelmeted NPC, cast shadows and a guardian lair; open its tactical offer to verify the original model appears. The build remains read-only against real cloud saves.
