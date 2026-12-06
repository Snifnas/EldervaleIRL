# VA3 — Persistent investigation dossiers

## Entry point
Mobile companion → Quests → The Veiled Archive → Open private dossier.
Native → speak to the Archivist → Read private investigation dossier (read-only).

## State and privacy
The case is stored as `state.veiledArchiveV1.dossiers["jung-001"]` in the existing authenticated character save, alongside the VA2 video bookmark. No new database table, API, model inference, public feed, or external upload is introduced. The repository schema limits adventurer reads and writes to the authenticated owner; this change does not independently audit the live database or provide end-to-end encryption. Never store patient-identifying or confidential information.

Every edit checks the case's revision after a fresh cloud read and uses the existing cloud revision compare-and-swap. Conflicts preserve the current form. The native client preserves unknown save fields and can read the dossier without mutating it. A corrupt dossier is refused instead of being overwritten. Notes, assessment, claims and classification changes award zero XP/GP/QP.

## Case record
- Observations attached to each of the seven existing quest IDs (1,200 characters each).
- Up to 20 claims, each linked to an investigation, source reference/timestamp, optional HTTPS source URL and reasoning about evidence or competing explanations.
- Unclassified, Documented, Theoretical, Interpretative, Speculative and Disputed. These are player assessments, not independently verified facts. Documented requires a reference; classification changes require a reason.
- Retains the latest five classification changes per claim and total change count; editing and confirmed deletion supported.
- Independent final assessment (1,800 characters). No required disclosure or writing assessment.
- 32 KiB case limit and 500,000-byte whole-save safety limit. Editing rejects invalid input or oversized data rather than truncating it.

## Verification
VA3 reducer assertions extend the existing MC9/DR3/VA2 regression suite; includes stale revisions, account isolation, source URL restrictions, escaped user text, history, bounds and zero rewards. Playwright coverage exercises the real mobile UI in Chromium and WebKit. Godot scholarly regression includes native read-only projection, cross-client JSON round-trip and owner isolation. Native workflow explicitly checks the VA1 and VA3 markers. Full CI and live deployment remain unverified until the corresponding workflow results are available.
