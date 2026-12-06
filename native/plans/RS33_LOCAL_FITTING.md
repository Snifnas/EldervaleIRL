# RS3.3 — shorter waist garment, shoulder fit and boot sole alignment

**Experimental implementation; visual acceptance FAILED; promotion blocked.** Continuation of RS3.2 at b90629771d6f72a52ac3acbc9fdf0aa59ee293f3. Production master avatar, fallback, gameplay, server, save and mobile paths remain unchanged.

## Retained experiment
- Compress split side panels and hem trim in source space about y=0.99 m, retaining 48% of original vertical extent. Preserve split topology, material assignments and UVs. Recompute the same ipsilateral garment weight heuristic at the shortened coordinates.
- Local shoulder/sleeve fitting toward nearby regularized body correspondence, faded in space; no global body scale changes. 375 tunic/stitching vertices adjusted, maximum displacement 14.18 mm.
- Independent left/right boot sole correction fading toward the ankle, limited to 40 mm; no root or skeleton edits. Rest plane only; not a native ground-contact solution. Underlying body still reaches y=-27.12 mm, and exposed toe geometry is visible in the raster.
- Preserve exact legacy 65-joint hierarchy, bind matrices, animation channels and original animation buffer bytes. All 53 source joints mapped, 53 clips and 477 phases evaluated with finite transforms and positions. 22,951 vertices and 40,102 triangles, unchanged from RS3.2. Repeat build yielded identical manifest.

## Measured result
| Metric | RS3.2 | RS3.3 |
|---|---:|---:|
| Sum of affected panel triangles over 477 samples | 33,341 | 32,243 |
| Worst sampled fraction | 18.6505% | 17.1342% |
| Rest affected triangles | 9 | 10 |
| Rest body/trouser crossings | 0 | 0 |
| Clips with edge-strain violations | 53 | 53 |
| Right boot minimum rest y | -39.525 mm | 0 mm |
| Left boot minimum rest y | -40.298 mm | -0.298 mm |

Aggregate sampled crossings decreased 3.29% against RS3.2; worst ratio decreased 1.5163 percentage points. Rest torso intersections increased slightly. Separate target hit totals (unique panel triangles per target per sample, not mutually exclusive): trousers 16,148, body 15,695, torso 5,850. These strict crossing measures exclude coplanar contact, complete containment and penetration depth; torso seam contacts may be intentional. They do not prove continuous-time collision freedom.

## Rejected alternate
A stronger shoulder shrink, underlying foot lift and boot envelope expansion combined with restored original panel articulation weights yielded 32,568 aggregate affected triangles and a worse 18.9538% maximum. The diagnostic render still showed problematic toes. It was rejected in favor of the retained experiment; individual factors were not isolated.

## Evidence and gate
The 6,637,808-byte GLB was generated in memory. An attempted binary upload timed out; no candidate binary is committed on the branch. Actual CPU raster review and all-clips contact sheet are committed under art/rs33. These are flat-material skinned triangle renders, not textured Godot captures. Review reveals persistent shoulder bulk, angular waist geometry, protruding toes, wrist/finger problems and lower-body intersections. Knuckle markers are not equipment geometry. Native Godot import, native IK, actual sword/shield contact, weapon clipping, mobile parity and artistic approval remain unverified. No production deployment or runtime integration was attempted.

## Reproduce
Node 22+:
`node native/tools/build-rs33.mjs art/rs21/candidate.glb native/assets/generated/avatar.glb /path/to/CharacterCreator/output/base_body.glb /tmp/rs33-review`
The CLI checks pinned source Git blob hashes. Core was executed in isolated JavaScript; Node CLI and native engine were not executed here. The optional --baseline switch reproduces RS3.1, not RS3.2; use the existing build-rs32 CLI for RS3.2 comparisons.

## RS3.4 recommendation
Replace the boot/body interface with a properly fitted closed shoe and coherent foot skin weights; remove only deliberately covered skin for a fixed outfit using a reversible visibility contract, not destructive global body deletion. Replace the oversized sleeve/shoulder geometry with a hand-authored anatomical cut and separate shoulder/sleeve weights, then resolve waist/body collisions with pose-specific fitting. Use actual native equipment assets and Godot attachment/IK contact measurements for sword and shield, and review textured combat poses. Keep production fallback until visual and engine acceptance pass.
