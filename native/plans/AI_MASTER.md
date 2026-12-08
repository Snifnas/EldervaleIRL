# AI — Automatic asset ingestion (AI1–AI8)

User requests automated transfer and integration of chat-uploaded GLBs without manual GitHub uploads. Native remains primary; companion previews and existing skin/equipment contracts are preserved. No new hosting subscription, no production account changes, no automatic approval of unrigged assets. Related: [SK_MASTER.md](SK_MASTER.md), [MA_MASTER.md](MA_MASTER.md).

## AI1 — Prove binary transport
- Test exact user attachment `sakura-revolver 3d model.glb`, 40,360,548 bytes, SHA-256 67800b422b143d63e3ee01992c41d600ae639a8671f8eb998b933f706e63f276. Local 2K derivative is 31,000,148 bytes, SHA-256 d259222c602c959a6fcd9eb690039a4d2e1c649e7e12598bffdd2dc0af38615d; do not confuse source and derivative.
- Try fal attachment import with exact host-supplied reference, only if accepted. No model generation or paid processing. Fal CDN may be publicly accessible: avoid recording URLs or credentials in the public repository. Verify byte count and ideally full SHA-256 using an independent downloader. If transport fails, record exact error, evaluate private Google Drive or alternative supported binary ingress; do not invent URLs or claim byte integrity from size alone.
- Acceptance: upload through attachment reference, remote availability, exact byte count and independent SHA-256 verification. Record limits, privacy and retention uncertainty. If unavailable, explicitly block AI2 rather than assume transport. No persistent workflow or game mutation in AI1; rollback is simply no release or staging commitment.

## Remaining phases
1. AI2: trusted ingestion workflow with a narrow source allowlist, bounded download and checksum, queue, idempotency, least privilege and concurrency-safe commits; do not expose credentials or unrestricted URLs.
2. AI3: pinned GLB validation, texture/geometry reduction and LODs, provenance, resource budgets.
3. AI4: stable catalogue IDs, shop/quest requirements, native and companion assets, audited changes; preserve existing entitlements.
4. AI5: rigging, weapon attachment and retargeting quality gates, unapproved static candidates remain non-playable.
5. AI6: legitimate active-skin effects, combat and skill XP reward authority, no stacking, duplicate grants or production test writes; coordinate SK plans.
6. AI7: explicitly chain validation and release workflows, final native/companion acceptance, rollback without deleting purchases.
7. AI8: full Sakura Revolver end-to-end acceptance using actual source and approved art; no claim of release until tests pass.

Baseline main 27f56545a60f45168dcd84513f674044d9792659. AI1 planned; next action test host attachment transfer.


## AI1 — Verified result
- Fal attachment import rejected at initiate: HTTP 403 balance_exhausted, upload disabled until credits added; no upload, no generation, no retry. Reject as zero-cost default.
- Google Drive connector accepted original chat attachment directly as file reference, created a private binary file (model/gltf-binary, owner-only permissions, not shared). File ID intentionally omitted from public repository; no public sharing link or credentials exposed in commits. Drive metadata size 40360548 and SHA-256 67800b422b143d63e3ee01992c41d600ae639a8671f8eb998b933f706e63f276 match original. Streamed raw download through authenticated connector returned the same size and actual mounted binary. Local sha256sum matched original; cmp -s exit 0, byte-for-byte identical. No manual upload, no additional charge incurred during test, no production data changes.
- AI1 attachment-to-private-staging and independent round-trip acceptance PASSED. No GitHub runner authenticated download yet; AI2 must establish a narrowly scoped Drive staging folder and runner credential/access method, validate private retrieval and checksum without public-link sharing, and then perform queued processing. Do not assert full integration, upload to GitHub or deployment at this stage. Free-tier storage/CI quotas still apply. Keep temporary raw sources private; define retention/cleanup in AI2. Existing Sakura skin candidate remains unchanged.
- Plan creation commit 5c140a8770a47394e31c204fdc5de926e1ed6f95. Next AI2. No runtime/game code changed; CI not required for transport-only verification.
