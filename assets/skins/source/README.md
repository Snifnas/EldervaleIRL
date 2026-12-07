# Full skin preview source intake

Upload the validated GLB to `assets/skins/source/<skin-id>.glb`. Register its stable ID, name, rarity, acquisition and `companionSource: {sha256, bytes, yaw}` in shared/skins/catalog-v1.json and mirror native/data/skins-v1.json. For companion shop exclusives use `companionShop: true` and `unlock: {type: "shop", priceGP: integer, label: ...}`. Quest/boss unlocks never qualify. The build verifies SHA-256, bounds triangle counts and publishes actual GLBs; no native rig or ownership grant is implied. Source files are not precached.
