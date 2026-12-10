# Oracle of Prudence — companion roadmap

## OP1 — foundation
Verified the supplied Penguin EPUB (2010, Jeremy Robbins, ISBN 9780141966977) independently: 200 + 100 consecutive aphorisms and 112 editorial notes with reciprocal links and consecutive labels. No translation or editorial text is committed.

- shared/reading/oracle.mjs: immutable translation-independent IDs, 30 ten-entry chapters, six fifty-entry acts, 37 milestone IDs, strict edition-specific EPUB import, inert text/emphasis/note tokens, account-keyed IndexedDB local storage. Import is explicit and local, no upload. Unsupported editions fail closed. Browser must support DOMParser, IndexedDB, and raw DEFLATE DecompressionStream. Future adapters can support other editions. Render tokens via textContent, never innerHTML.
- scripts/test-oracle-op1.mjs: synthetic fixtures exercise catalogue, ZIP bounds/checksums, and note mapping; companion build runs the tests.
- No UI, production asset publishing, reward claims, lifecycle mutations, schema migrations, native runtime changes or live account writes in OP1. Actual browser import and storage roundtrip remain to be verified; personal EPUB must never become a CI fixture. Local device storage may be cleared or evicted; re-import does not affect future cloud progress.

## OP2 — questline registration
Companion-only route reading:route:oracle-of-prudence, Silent Counsellor discovery/detail, one explicit account-scoped acceptance via irlClaimHabitMC1 fresh-read/CAS; no automatic acceptance. oracleReadingV1 stores owner, acceptedAt and ordered timestamped completion records. Counts, 30 chapters and six acts derived; no duplicate counters. Canonical QF lifecycle, decision chronicle, QO discovery/active/archive projection and direct adventure detail; no reward/completion UI before later reader and atomic reward integration. Unit fixtures cover owner, duplicates, sequential progression, milestones, pause/resume, archive and economy isolation. Existing account snapshot saves preserve unknown keys. No production player writes, no native changes. Browser/production validation pending.

## OP3 — immersive reader
The exact supplied EPUB was re-inspected: 26 ZIP members, 200 + 100 consecutive aphorisms, 112 endnotes, matching manifest IDs, ISBN, backlink structure and permitted markup. Companion reader uses a dedicated viewport-filling accessible dialog, direct active and archive links, local edition import/remove, previous/next and jump 1–300, quest objective shortcut, per-account local page and font/spacing/theme preferences, semantic emphasis and expandable inline editorial notes, inert text-only rendering. Modules precached in the companion service worker; original book remains local IndexedDB, not in cloud snapshot or public assets. Offline reading requires the app shell and a known account session; fresh offline authentication is not promised. Reading position never advances progress or awards XP. Synthetic Chromium/WebKit browser regression added to workflow, including failed replacement, storage, owner changes, and unchanged economy. Cumulative build at 2affce453518f50bf2117bb853435b0642052a1a passed its build step; final browser suite and latest deployment pending. No live player or native runtime changes.

## OP4 — original commentary 001–100
All 100 analyses independently authored against the supplied Penguin EPUB, original order and stable IDs. 17,643 words across interpretation, critical perspective, applied example, takeaway and optional reflection (156–201 words each), plus two tags and original titles per entry. Four 25-entry modules plus applied examples; immutable indexed catalogue and reader integration, safe textContent rendering, typography linked to reader settings and offline precache. Unavailable entries 101–300 are clearly labelled; no fake analysis or runtime AI. Unit tests validate IDs, all six fields, uniqueness, tags, lengths and unavailable boundary. Existing Chromium/WebKit test extended for commentary mapping and boundary. OP3 cumulative CI 48581529705 completed successfully. OP4 cumulative browser CI 48585245820 succeeded. No rewards or live account writes; native unchanged.

## OP5 — original commentary 101–200
Reopened the supplied Penguin EPUB and read all 100 corresponding aphorisms in their original order. Four 25-entry modules contain original interpretations, critical perspectives, practical examples, takeaways, optional reflections and two thematic tags per entry. OP5 adds 20,350 words (184–231 per entry); cumulative OP4–OP5 commentary is 37,993 words. Verified all 200 stable IDs and required fields, no duplicate commentary fields, all lengths within 150–350 words. Reader catalogue and offline precache expanded; cache revision rotated. Cumulative tests now verify 100/101 and 200/201 transitions, and the explicit unavailable state for 201–300. OP4 full browser CI succeeded; OP5 CI and deployment verification pending. No source translation published, rewards enabled, live character data altered or native changes.

## Next passes
OP6 — independently authored analyses 201–300 and final editorial consistency review.
OP7 — block, act and final syntheses.
OP8 — validated quest rewards, economy simulation and receipts.
OP9 — searchable Codex, bookmarks and private notes.
OP10 — real inventory, cosmetic/arena and cottage rewards.
OP11 — offline and companion polish.
OP12 — cumulative regression and verified deployment.
