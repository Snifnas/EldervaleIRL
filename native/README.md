# Eldervale Native v0.1

Open native/project.godot in Godot 4 Standard and press F5. Sign in using the same cloud email and password as the web game. This client only calls the password authentication endpoint and reads your own adventurers row. No character creation, mutation, reset, reward migration or local save. Access token is held in memory; disconnect clears local credentials without revoking your browser session. Refresh manually; sign in again when expired. The offline landscape preview ends the native session and is an early terrain renderer experiment, not yet Alderwick or a playable world.

## Save safety
- Reuse existing Supabase; no new hosted project.
- RLS live policies checked: authenticated owners can select their own row; the existing browser retains its insert/update privileges. Native read-only is enforced by client behavior, not a separately scoped database role.
- Browser writes full JSON state with updated_at optimistic concurrency. Preserve unknown fields and migrations; never overwrite a stale or partial state.
- Before enabling native progression writes: backup, schema validation, conflict and reward-idempotency tests, and server-side authorization review.
- Keep native-godot isolated from web main.

## Manual smoke test
1. F5; confirm login screen appears.
2. Wrong password: show error, no character created.
3. Correct existing credentials: compare XP, coins, equipment with browser.
4. Complete a quest in browser, wait for Cloud saved, refresh native; compare values.
5. Disconnect, confirm no character data displayed; test landscape preview and return.
6. Confirm browser progress remains intact.

No local Godot runtime or authenticated user credentials available in the authoring environment; runtime acceptance is pending.
