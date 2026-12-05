# Native world authoring (AE13)

Use Node.js 20+ (already used in native CI); no dependencies or credentials.

```sh
node native/tools/ae13-author.mjs inventory
node native/tools/ae13-author.mjs validate
node native/tools/ae13-author.mjs test
node native/tools/ae13-author.mjs draft draft_new_quarter ./world-authoring-draft
node native/tools/ae13-author.mjs validate ./world-authoring-draft
```

Draft creates a **new** directory outside native/, copies seven manifests and writes DRAFT.json with example records for sectors, portals, roads, districts, plots, buildings, residents, discoveries and future regions. It disables the copied liveRelease policy; it cannot edit the current game. Template fields containing null or empty text must be replaced with actual surveyed values before use. Draft validation does not deploy. The runtime reads only checked-in native/data paths.

| Content | Authoritative file | Required relationship |
|---|---|---|
| Sector | ae_sectors.json | Preserve exact legacy sector and rules; new sectors reserved |
| Portal / road | ae_roads.json | Stable node IDs, layer, exact polyline endpoints, connected graph |
| District / plot | ae_districts.json | Nonoverlapping bounds, road links, surveyed footprint and access |
| Building | ae_buildings.json | ae7:<plot>, approved architecture and furnishing IDs |
| Complete originals | ae7b_precincts.json | Reviewed source-scale geometry, exact plot and frontage |
| Resident | ae_residents.json | ae9:<id>, one occupied plot, authored name/role/intro/color |
| Discovery | ae_discoveries.json | ae10:<id>, in-bounds survey anchor, approved thread and two approved props |
| Hint | ae_discoveries.json hints | Existing resident ID -> existing discovery ID |

All files have schema 1. Preserve existing stable IDs; baseline file is a regression fixture, not a way to bypass rules. Runtime caps: 12 districts, 40 plots/building records, 48 residents (6 active actors), 32 discoveries. Existing source asset banks and explicit approved prop/furniture lists apply. No asset downloads or procedural placeholders. Existing geometry tests remain authoritative; static validation is not a survey of terrain, room entrances, actual artist bounds, visual quality or progression. A new arbitrary terrain sector, deck layer, asset family, story thread, boss or questline needs its own review and appropriate runtime support. Supported annex content can be extended in data without editing NPC/discovery controller code.

Workflow: make a documented plan, inventory vacant plots, generate an inactive draft, author real records with source/provenance, run validate and tests, review manifest diffs, then integrate only approved data into native/data. Run real Godot fixtures, validate Windows package, check user-visible result/performance. Keep original IDs and progression, do not edit production account state. The online candidate has its own explicit policy and fails closed on invalid catalogues or geometry.
