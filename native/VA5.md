# VA5 — The Knowledge Graph

## Entry point
Mobile companion → Quests → Veiled Archive → Knowledge graph.
Native Archivist → private dossier → Knowledge graph summary.

The graph derives nodes from the curated Jung investigation, its seven objectives, three reference sources, the VA3 evidence ledger, and VA4 submissions and completed objective records. Six suggested concepts are labelled as topics for investigation, not verified claims. Personal concepts can be created, revised and removed; explicit connections require a relationship and written reason. Recorded reference relationships are read-only and visually distinct from personal connections.

The mobile view renders a static, accessible SVG neighborhood of up to eight neighbors with a complete connection list, searchable node directory and pagination. No force simulation, animation loop, external graph library, or AI inference. Source links open externally; original investigation records remain available. Deleted claims are hidden from the graph; their orphaned personal connections can be removed. Deleting a personal concept removes its associated personal links.

## Persistence and bounds
`state.veiledArchiveV1.graph` stores a revision, up to 40 personal concepts and 80 explicit links. Derived nodes are rebuilt from their original records instead of duplicated in storage. The graph store is bounded to 32 KiB and the entire save is checked against the existing conservative transport limit. Edits use fresh cloud reads and revision-guarded writes; stale edits, duplicate links, self-links, missing references and invalid records are refused. No XP, GP, QP or items are granted. The graph is account-private, not end-to-end encrypted.

## Verification
VA5 regression assertions cover derived nodes and relationships, owner isolation, concept uniqueness, explicit connection validation, stale revisions, orphaned links, JSON persistence and reward neutrality. The graph module is approximately 14 KiB of JavaScript and remains below the 32 KiB module budget. Chromium/WebKit interaction coverage and native read-only summary tests are included. Isolated JavaScript tests passed using substitutes for browser URL/TextEncoder APIs. Full CI is separate. The native source-audit manifest pins the exact reviewed companion files; the hash guard is unchanged.
