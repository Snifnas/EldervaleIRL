# Eldervale Native — bootstrap

Import native/project.godot in Godot 4 Standard and press F6 or F5 (F5 runs the project). This is an offline engine smoke test, not yet a playable migration. No database calls or authentication are implemented.

## Safety requirements
- Keep production web main branch and deployed PWA intact.
- Reuse the current Supabase project; no new hosted project required. Use local fixtures for destructive testing.
- Existing cloud-v15.js reads and writes a full JSON state in adventurers with updated_at optimistic concurrency. Never replace that state with a partial native save. Preserve unknown fields, epochs, identity, and quest IDs; do not invoke reward/reset migrations from the native client.
- First real integration: authenticated, read-only snapshot of the existing character; do not create or adopt a guest save automatically. No service-role credentials in clients.
- Enable progression writes only after schema and RLS verification, backups, compatibility and conflict tests, and duplicate-reward prevention across clients. Do not silently overwrite a newer revision.
- Keep native changes isolated from the web client until explicitly reviewed.
