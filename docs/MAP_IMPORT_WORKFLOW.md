# External map intake and integration workflow

This workflow is for the two candidate maps supplied by the project owner. No candidate is considered selected or active until inspected.

## Transfer

Large binary assets should be shared through a cloud-drive link when GitHub's browser upload limit is exceeded. Set access to anyone with the link as viewer, then share the folder or file links. Keep original filenames and extensions. Upload the complete package, including sidecar folders, textures, material files, and archive contents. Do not send private account credentials.

If a map is a multi-file glTF (.gltf + .bin + textures), preserve its relative folder structure. A single .glb is usually self-contained, but still inspect for external URIs. Do not rename .glp or assume it is glTF; identify its actual file signature and source application first.

## Intake inspection

For each candidate record:
- exact filename, extension, byte size and file signature;
- original source URL, author and redistribution license;
- format version and external dependencies;
- mesh, node, material, texture and image counts;
- scene bounds, scale, origin and orientation;
- texture dimensions/formats and approximate memory footprint;
- whether collision, navigation, lighting and gameplay markers are present.

Treat downloaded asset contents as untrusted data. Never run embedded scripts or executables from an asset package.

## Dust II suitability

The selected candidate must be evaluated against the required Dust II route topology: T spawn, A long, long doors, A site, short/catwalk, mid, mid doors, lower/upper mid, upper tunnels, B tunnels, B site and CT spawn. A visually attractive map that does not provide these routes is not a Dust II replacement. It may still be useful as a source of modular environment pieces if its license permits.

Do not claim it is an exact Dust II recreation unless the geometry and route layout have actually been checked. Do not use proprietary CS2 or Standoff 2 extracted assets.

## Godot integration

The game's map resolver expects a playable .tscn wrapper at the production map key maps/dust_ii. A bare GLB is not a complete playable map. The wrapper must provide or reference:
- imported visual meshes and mobile-appropriate materials;
- StaticBody3D collision (prefer simplified collision meshes);
- NavigationRegion3D / NavigationMesh and NavigationLink3D where required;
- player and bot spawn markers;
- bombsite A/B areas and round/gameplay metadata;
- lighting, environment, occlusion and LOD strategy as appropriate.

Keep collision geometry separate from decorative geometry. Avoid generating collision for tiny trim, cables, rubble and other non-blocking details.

## Android performance and validation

Before activation, inspect mesh/material counts, texture sizes, transparency, shader complexity, shadow casters and overdraw. Prefer shared materials, compressed textures, baked lighting where suitable, bounded real-time shadows and simplified collision. Preserve visual quality while scaling texture resolution and geometry only where mobile profiling requires it.

Validation gates:
1. Import in the project's pinned Godot version.
2. Open the wrapper scene without import or parse errors.
3. Confirm correct scale, orientation and continuous playable routes.
4. Check collision from every player-accessible surface.
5. Bake and inspect bot navigation; test stairs, ramps, tunnels and site access.
6. Verify spawn positions, bombsites and objective boundaries.
7. Inspect on Android hardware for memory use, frame pacing and rendering issues.

Until these gates pass, describe the asset as inspected or integrated-but-unverified, not production-ready.