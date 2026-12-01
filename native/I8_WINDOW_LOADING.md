# I8 — Live window reflections and title loading handoff

- Exterior glass now samples directional views baked from the exported streets, terrain and vegetation. Open-sky directions use the active environment. Forward+ can also reflect on-screen actors through the main renderer's SSR. The former 10 Hz reflection camera was removed. Rebuild the street atlas after changing exported scenery with `blender -b --python native/tools/bake-window-reflections.py` from the repository root.
- Title score continues through construction and the first-view loading stage, fading at 100%; initial world score selection is held until the fade finishes. Standalone world startup is unchanged.
- Inspect a facade while walking laterally and turning, in daylight, rain and at night. Check that adjacent panes show continuous scenery and that approaching a window introduces no periodic render spikes.
