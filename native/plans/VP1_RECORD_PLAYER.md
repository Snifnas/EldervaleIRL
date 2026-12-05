# VP1 — Cottage record player and production archive

Status: VP1A–C source implemented; runtime, rendered and Windows release validation pending.

## Goal and scope
Native Godot only. A furnished cottage turntable plays the player's own MP3 exports from completed production quests, including pre-existing completions. Preserve original XP, rewards, quest state, existing cottage furnishings, live account and mobile companion.

## Passes
1. VP1A: derive eligibility from actual quest catalog and account completion; stable quest keys (The Dusty Groove, The Velvet Current, The Midnight Session, Master of Resonance, The Lost Transmission, The Sound of a Small World, The Midnight Concert, The Four-Note Curse). Allow multiple MP3s per quest (notably the three-track project). No quest mutation.
2. VP1B: local account-scoped persistent import, explicit filename-derived display names, MP3 size/decoding validation, safe deletion and duplicate handling. No public media, no GitHub uploads, no service secrets. Local storage first to avoid ongoing cloud costs; cross-device private sync is a separate pass and must not be implied.
3. VP1C: authored wood/brass record player and reachable cottage ground-floor interaction, with collision-safe placement. Use existing room/modal lifecycle; play/pause/stop, progress, track list and import controls; rotate record only during playback. Suspend/resume score without overriding pre-existing pause, obey music/master volume; release audio on leaving room or signing out. No per-frame network or disk work.
4. VP1D: disposable Godot fixture for eligible/completed vs locked quests, invalid/oversize MP3, account isolation, duplicate/delete, room exit, score interaction and import persistence; inspect rendered cottage, run native CI and Windows export. No production account writes. Verify final build before calling released.

## Files
native/plans/INDEX.md, this plan, native/record_player.gd, native/interior.gd, native/landscape.gd; native/tests fixture and CI registration if needed. Inspect existing audio and home rules first. Original procedural geometry only, no third-party art. Roll back by reverting feature files; imported local MP3s remain user-owned; no database changes.

## Risks and next action
Concurrent AE15 main changes: use CAS commits and reconcile latest HEAD. Runtime availability and private cross-device upload are not yet verified. Source pass adds account-local MP3 archive, completion-derived eligibility, runtime file picker, record model, indoor interaction and world-score pause/resume. Local-only by design; no remote upload or sync. Next: verify room placement and parse/runtime, add disposable fixture, run final CI and Windows release. No tests have been run yet.

## VP1D verification handoff
- Source commit 0ff1cd17ea935b0ffad3e0c0f654498cbddd75db was pushed to main; native run 47525994176 pending at inspection.
- Analytic inspection of the current player-home ground-floor source plan identified a clear end-wall site at (2.0, 4.45), approach (2.0, 3.5); initial side-only search was insufficient and has been corrected. The footprint now follows orientation. This is not rendered acceptance.
- Added disposable record_player_cases.gd and native CI gate, generating a synthetic two-second MP3 in /tmp using ffmpeg. Test covers catalog completion, no mutation, locked imports, valid imports, malformed input, account isolation, duplicates, playback, stop and deletion. Runtime result is not yet available; Windows export and visual acceptance remain outstanding.
