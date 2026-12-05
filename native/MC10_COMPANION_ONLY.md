# MC10 — Companion-only public web release

The native Godot game is the only supported 3D client. The root browser source is kept as an archive and source-export fixture for Godot; it is not publicly deployed. The legacy local build-world script remains for reproducibility. Production Vercel runs build-companion, publishes an explicit companion asset allowlist, forces companion mode on all devices and removes legacy boot loaders and model/vendor directories. Existing PWA identity, local progress keys and cloud sync are preserved. The new cache namespace removes cached older 3D assets on activation. Previous immutable Vercel deployment URLs are not deleted by this change.

The previous production failure was a stale MC8 assertion for the v78 service worker after MC9.1 moved to v79. Keep actual functional tests, validate cache namespace shape, and add desktop companion-only browser regression. No third-party build dependency installation is needed for the companion.
