# Strike Flame — Map Production Plan

Date: 2026-11-30
Engine: Godot 4.5.1
Target: Android-first 3D tactical FPS

## Quality target

The current maps are greybox prototypes made from primitive boxes. They are not Dust II quality and must not be represented as finished maps. The target is the production readability, route logic, visual density and material quality of a leading tactical FPS, using original map geometry and properly licensed/original art rather than copied Counter-Strike assets.

## Production order

Build Dust II first as the quality benchmark. Do not spend time polishing all four maps in parallel. Once Dust II passes the geometry, navigation, visual and Android performance gates, use the same pipeline for Inferno, Sandyard and Vertigo.

## Dust II gameplay blockout

The map must be designed as connected, named route spaces rather than a handful of disconnected wall boxes:

- T spawn and CT spawn with safe staging areas and readable exits.
- A Long with long-range sightline, corner/doorway timings and cover positions.
- A Short/Catwalk route with controlled elevation and a readable approach to A.
- Mid with clear mid doors, sniper sightlines and a meaningful lower-mid/short connection.
- B Tunnels with distinct upper/lower route segments and readable exits.
- A and B bombsites with plant zones, site cover, retake routes and defensive positions.
- Rotation paths must connect the sites without allowing unintended out-of-bounds shortcuts.

Create a route graph and spawn/plant metadata as data, not duplicated hard-coded coordinates spread across unrelated scripts. Preserve a single-site variant for 2v2 while keeping both sites for 5v5.

## Art and environment pipeline

1. Lock playable scale, route widths, elevation, cover and sightlines using a greybox.
2. Validate player collision, bot navigation, bomb zones, spawn safety and round flow.
3. Replace greybox surfaces with modular original architecture: plaster/stone walls, arches, door frames, stairs, balconies, roofs, windows, trim and structural supports.
4. Add a coherent PBR material set: albedo, normal and roughness where appropriate; consistent texel density; restrained decals and wear.
5. Add environmental composition: desert skyline, distant terrain, sky, sun direction, ambient fill, local bounce and optimized shadows.
6. Add readable gameplay props and cover with collision that matches visible geometry.
7. Profile on target Android hardware. Use LOD, occlusion/frustum culling, material reuse, mesh batching and conservative shadow distance where needed.

Avoid relying on hundreds of individually generated primitive nodes for the final environment. Prefer modular mesh assets and merged static geometry where appropriate.

## Required map data

Each map should expose:
- Named spawn points by team and mode.
- Named bombsite volumes and valid plant positions.
- Navigation regions/links for stairs, ramps and elevated routes.
- Obstacle/collision data matching the visible map.
- Route/landmark identifiers for bots and future radar.
- A compact 2v2 layout definition that closes or disables the unused site without breaking navigation.

## Quality gates

A map is not complete until all gates pass:

- **Layout:** routes are connected, recognizable and tactically distinct; no accidental dead ends or merged geometry.
- **Gameplay:** collision, jump/climb limits, plant zones, spawn protection and sightlines behave correctly.
- **AI:** bots can navigate every intended route, use alternate paths and do not bunch at a single waypoint.
- **Visuals:** no primitive cube/capsule placeholders in the final play space; materials, lighting, silhouettes and landmarks are coherent.
- **Mobile:** stable frame pacing on the target Android device at the selected quality profile; memory and draw calls are measured.
- **Validation:** Godot import/parse, headless scene launch, route/navigation tests and an actual device playtest.

## Current state — 2026-11-30

- Dust II, Inferno, Sandyard and Vertigo are currently procedural greybox layouts.
- Their geometry is not production quality; Dust II does not yet have the complete recognizable route network described above.
- Current navigation obstacles are coarse rectangular footprints, not a baked production navigation mesh.
- Vertigo's raised bridge and all map elevation changes need proper navigation links/regions.
- Dust II now has a first-pass three-lane greybox: A Long, Mid Doors, Catwalk and B Tunnels are named in route metadata; A/B bombsite coordinates are exposed as map data.
- Dust II wall geometry and navigation obstacle footprints are generated from the same wall list to reduce visual/collision/navigation mismatch.
- This is not yet a complete Dust II recreation: Short/Catwalk elevation, proper Mid-to-site connectors, stairs, door assets, spawn/plant volumes and production art remain incomplete.
- Regression checks now assert the named routes, both bombsite metadata entries and a minimum obstacle count. The new workflow run must pass before this change is considered validated.
- Do not claim Dust II quality or map completion until the quality gates above are verified.

## Themed fallback visual pass — 2026-12-05

Inferno, Sandyard and Vertigo now have distinct decorative environment passes and map-specific wall/floor palettes. The additions are visual-only meshes without collision, so they do not alter gameplay obstacle geometry. Regression tests require representative dressing nodes on each map. This is a first art-direction pass over the existing procedural blockouts, not production-map completion: no licensed production map package for these three maps is currently present in the repository. They still need route, navigation, collision, performance and physical Android validation.
