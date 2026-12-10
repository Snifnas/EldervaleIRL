# Oracle of Prudence — companion roadmap

## OP1 — foundation
Verified the supplied Penguin EPUB (2010, Jeremy Robbins, ISBN 9780141966977) independently: 200 + 100 consecutive aphorisms and 112 editorial notes with reciprocal links and consecutive labels. No translation or editorial text is committed.

- shared/reading/oracle.mjs: immutable translation-independent IDs, 30 ten-entry chapters, six fifty-entry acts, 37 milestone IDs, strict edition-specific EPUB import, inert text/emphasis/note tokens, account-keyed IndexedDB local storage. Import is explicit and local, no upload. Unsupported editions fail closed. Browser must support DOMParser, IndexedDB, and raw DEFLATE DecompressionStream. Future adapters can support other editions. Render tokens via textContent, never innerHTML.
- scripts/test-oracle-op1.mjs: synthetic fixtures exercise catalogue, ZIP bounds/checksums, and note mapping; companion build runs the tests.
- No UI, production asset publishing, reward claims, lifecycle mutations, schema migrations, native runtime changes or live account writes in OP1. Actual browser import and storage roundtrip remain to be verified; personal EPUB must never become a CI fixture. Local device storage may be cleared or evicted; re-import does not affect future cloud progress.

## OP2 — questline registration
Companion-only route reading:route:oracle-of-prudence, Silent Counsellor discovery/detail, one explicit account-scoped acceptance via irlClaimHabitMC1 fresh-read/CAS; no automatic acceptance. oracleReadingV1 stores owner, acceptedAt and ordered timestamped completion records. Counts, 30 chapters and six acts derived; no duplicate counters. Canonical QF lifecycle, decision chronicle, QO discovery/active/archive projection and direct adventure detail; no reward/completion UI before later reader and atomic reward integration. Unit fixtures cover owner, duplicates, sequential progression, milestones, pause/resume, archive and economy isolation. Existing account snapshot saves preserve unknown keys. No production player writes, no native changes. Browser/production validation pending.

## Next passes
OP3 — reader and explicit local file import UI, safe token rendering, offline availability, Chromium/WebKit synthetic import and storage roundtrip tests.
OP4–OP6 — independently authored analyses 001–300.
OP7 — block, act and final syntheses.
OP8 — validated quest rewards, economy simulation and receipts.
OP9 — searchable Codex, bookmarks and private notes.
OP10 — real inventory, cosmetic/arena and cottage rewards.
OP11 — offline and companion polish.
OP12 — cumulative regression and verified deployment.
