# VA4 — Submitted investigations and reusable templates

## Entry point
Mobile companion → Quests → Veiled Archive → Submitted investigations.
The native Archivist can display read-only summaries of the same saved investigations.

## Workflow
Submit a title, HTTPS URL, source type, scope and optional reason. A submission enters a backlog, independently of the Jung investigation. Starting an investigation creates three sequential authored objectives: The First Encounter (source comprehension), The Counterweight (independent evidence and classification), and The Recorded Judgment (critical synthesis). The source is not automatically fetched, interpreted or verified. The player supplies the scope and original observations.

| Template | Estimated minutes | Fixed Magic XP |
|---|---:|---:|
| Documentary | 105 | 150 |
| Book or selected chapters | 135 | 170 |
| Article or essay | 70 | 125 |
| Podcast | 90 | 140 |
| Lecture | 90 | 140 |

Only completed objectives earn the fixed XP. Submission, starting, retiring and viewing the backlog award nothing. No GP, QP, inventory rewards, or generic objective-material grants. The user self-reports actual work and provides a short written result; this is not automated validation of the work. Counterweight requires a source reference or a reason corroboration was unavailable, plus an evidence classification. Completed work is retained even if an unfinished investigation is retired.

## State
`state.veiledArchiveV1.submissions` holds a revision and entries, including stable IDs and ordered receipts. The existing authenticated cloud compare-and-swap flow checks the revision after a fresh read. Duplicate canonical source URLs are refused, including common YouTube variants and known tracking parameters; the original Jung sources cannot be resubmitted. URL equivalence beyond these canonicalization rules is not guaranteed. Retired entries remain to prevent repeat rewards.

Limits: 20 retained submissions, 4 active investigations, 64 KiB for the submission store, and a conservative whole-save size check. No database migration or API is required. Private notes are not end-to-end encrypted. Do not include patient identifiers or secrets. New submitted cases have their own objective records; the full editable VA3 evidence ledger remains specific to Jung at this phase. Native editing and dynamic quest journal tracking are not implemented for submitted cases.

## Verification
VA4 extends the MC9 regression suite with five templates, canonical source identity, zero submission rewards, ordered completion, owner isolation, stale revisions, replay protection, active limits and save round-trip. Browser tests exercise the mobile workflow through all three objectives. Godot tests cover owner-private summaries and JSON preservation. Isolated JavaScript assertions passed using substitutes for browser URL/TextEncoder APIs; full browser and native CI must still be checked.
