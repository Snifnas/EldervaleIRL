# RS3.5 — anatomical shoulders, fitted boots and thorax reconstruction

Status: **experimental candidate built and quantitatively audited; production promotion blocked.** Continues RS3.4 on `rs3-rig-validation`. No runtime or backend changes.

## Geometry
- A continuous deltoid envelope follows the preserved upper-arm bone axis, tapering from humeral head toward insertion and blending into clavicle/axillary transitions. The underlying body, shirt and seam are modified, and the sleeve shell is fitted to the reshaped body. Maximum measured shoulder displacement 68.9 mm; localized field, not a fully hand-retopologized shoulder.
- Retains RS3.4 chest correction and adds an 18 mm anterior torso field. A second continuous donor-space anterior ribcage surface reconstruction moves local peaks and valleys together (max absolute shift 31.0 mm). Shirt and trim have differentiated skin clearance. Close-up visual inspection shows the paired breast-like contour materially reduced, but the shoulder seams and shirt still look angular in places.
- Replaces imported boot geometry with separately fitted cross-section meshes for each foot, covering the fitted foot and trouser cuff samples, with shaped toe box, instep, heel, outsole and open rolled cuff. Body foot alignment is lifted by a monotone field up to 41 mm without moving any skeleton bones; sole rest Y=0. Existing leather material is reused with new UVs, not an authored new texture. Added modest shell clearance after the first audit. The original boot vertices are not reused.
- New boots: 860 vertices / 1600 triangles. Underlying analytic envelope: zero sampled skin/cuff points outside either foot in the tested rest range. This is not exact continuous containment.

## Actual execution and measured results
Executed the committed JS core against the three pinned source GLBs, generated a 6,602,112-byte candidate in memory, 21,859 vertices / 38,498 triangles. The GLB is reproducible with the offline CLI; it is not checked in as a binary. Node CLI itself and native Godot were not executed here. All 65 legacy joint nodes, bind matrices, and original animation buffer bytes verified exact. All 53 animation clips, 9 phases each (477) were evaluated; all sampled positions and socket transforms finite.

| Diagnostic | Result |
| --- | --- |
| Boot/skin strict rest crossings | 0 affected boot triangles |
| Boot/skin strict midpoint crossings | 1/53 clips; Npc_Repair: 19 affected triangles |
| First RS3.5 boot iteration | 2 rest affected triangles; 53/53 midpoint clips; sum 125 affected triangles |
| Final RS3.5 boot iteration | 0 rest; 1/53 midpoint clips; sum 19 |
| Central anterior tunic/skin strict rest crossings | 0 |
| Central anterior tunic/skin midpoint crossings | 8/53 clips; sum 16 affected triangles |
| Clips with edge-strain flags | 53/53 |
| Waist panel crossing sum | 32243 (unchanged from RS3.4) |

Intersection tests are strict noncoplanar triangle-surface crossings. Boot and chest tests cover rest and clip midpoints only; no continuous contact, coplanar overlap, containment or penetration-depth guarantee. Waist and edge-strain audits retain the nine-phase method. Further motion fit, pose-dependent waist and wrist/finger work remain.

## Evidence and reproduction
- `art/rs35/rest-review.png`: actual three-view rest geometry.
- `art/rs35/anatomy-details.png`: actual close-up upper torso and boots, front/profile/three-quarter.
- `art/rs35/action-review.png`: actual eight skinned poses (idle, walk, run, sword, heavy, guard, dodge, sit).
- `art/rs35/manifest.json`: all measured results and gates.
- `node native/tools/build-rs35.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs35-review` (Node 22+). Produces GLB, complete contact sheet, rest/detail/action renders and manifest.

The screenshots are CPU flat-colour geometry diagnostics, not textured Godot captures or equipment-fit screenshots. No visual acceptance, no native import/playtest, no physical equipment validation, no companion parity, and no deployment claimed. Existing production avatar and fallback remain intact. Do not promote until these gates pass.
