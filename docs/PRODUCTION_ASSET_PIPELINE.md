# Production Asset Pipeline

Strike Flame uses authored, imported assets for final visuals. Runtime GDScript is reserved for gameplay systems, procedural variation, interaction, and fallback prototypes.

## Runtime resolver

`scripts/assets/asset_pipeline.gd` is registered as the `AssetPipeline` autoload. It resolves optional authored scenes by stable asset key and caches loaded PackedScenes. The game remains bootable while optional character/weapon assets are absent. Dust II is different: its production wrapper is only selected when the canonical map GLB is present, otherwise TacticalMap uses its prototype fallback.

## Canonical asset paths

All authored resources live below `res://assets/production/`.

| Asset | Canonical source | Resolver key |
|---|---|---|
| CS:GO Office map scene | `.tscn` wrapper with imported `.glb` meshes | `maps/office` |
| Dust II map scene | `maps/dust_ii.tscn` wrapper + `maps/de_dust2_-_cs_map.glb` | `maps/dust_ii` |
| ALPHA character | Rigged `.glb` or `.tscn` | `characters/alpha` |
| BRAVO character | Rigged `.glb` or `.tscn` | `characters/bravo` |
| Weapon viewmodels | Per-weapon `.glb` or `.tscn` | `weapons/<weapon_key>` |

The Dust II wrapper normalizes the imported map to a 60-unit horizontal play-space, centers it, aligns its lowest mesh bounds to ground level, and generates static triangle collision from imported mesh instances. This is an initial automatic collision pass; it still requires an in-engine review for walkable surfaces, collision seams, stairs, navigation, spawn placement, and Android performance.

For a map, prefer a `.tscn` wrapper that instances one or more imported GLB modules and owns gameplay collision, NavigationRegion3D, NavigationLink3D, bombsite volumes, spawn markers and route metadata. Do not rely on visual mesh names alone to define gameplay.

Weapon keys are lower-case with spaces and hyphens replaced by underscores. Examples: `ak_47`, `m4a1_s`, `awp`, `usp_s`.

## Optional PCK

An optional resource pack can be mounted from `user://content/strike_flame_assets.pck` at startup. The preferred shipping path for the first Android release is to include the production resources in the APK so the game has no download dependency. A separately delivered PCK is an optional content-update path and must be copied into that location by an explicit, verified installer/update flow before it can be mounted.

Godot's `.pck` is a resource pack, not Unreal Engine's `.pak`. It packages imported Godot resources; it does not reduce GPU work by itself.

## Asset quality requirements

### Environment
- Original modular architecture with consistent real-world scale and texel density.
- PBR albedo, normal and roughness maps where useful; avoid noisy materials that shimmer on mobile.
- Separate collision meshes or authored collision shapes matching visible geometry.
- Baked/static lighting where practical; tightly bounded real-time shadows.
- LODs, occlusion/frustum culling, mesh merging and material reuse based on Android profiling.
- Navigation meshes and explicit links for stairs, ramps and elevated connectors.

### Characters
- Two clearly distinguishable team silhouettes with human proportions.
- Rigged skeleton with locomotion, idle, firing, reload, hit, death and weapon-handling animations.
- Consistent root orientation, scale (human height approximately 1.8 m), and forward axis.
- Separate first-person arms/gloves from third-person full-body rigs where needed.
- Keep collision capsules independent of render mesh.

### Weapons
- Distinct authored model per catalog weapon, not a shared box-based rifle.
- Correct scale, origin, grip alignment and muzzle direction.
- Separate first-person viewmodel and third-person world model when needed.
- Standardize detachable magazine mesh nodes as `Magazine`; the runtime reload sequence animates this node out and back into its authored transform.
- Models without a detachable magazine use the generic weapon-handling reload motion; bolt/slide-specific authored animation hooks remain asset-specific follow-up work.
- Muzzle socket, shell-ejection socket and optional optic attachment points.
- Texture atlases/material reuse and mobile-friendly polygon budgets.

### Audio and effects
- Original or properly licensed weapon reports, reloads, footsteps, impacts and ambience.
- Distance attenuation and team/gameplay readability.
- Lightweight hit feedback, muzzle flash, tracers and impact decals; avoid expensive overdraw.

## Licensing and source control

Use original assets or assets with explicit redistribution rights. Record author, source URL, license, attribution and modifications. Do not extract proprietary CS2 or Standoff 2 models, maps, textures, sounds, animations or UI. Commit source models and textures when practical; keep generated import cache out of Git.

## Validation gates

An asset is not considered integrated merely because it exists in the repository. Verify import success, scene instantiation, scale/origin, collision, navigation, animation, draw calls, memory, and frame pacing on the target Android device. The Dust II wrapper and resolver now point at the canonical GLB path, but runtime import and in-game validation are still pending.
