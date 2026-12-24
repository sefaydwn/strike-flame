# Production asset directory

This directory is the canonical home for authored, imported game assets. Current runtime resolver conventions are documented in [Production Asset Pipeline](../../docs/PRODUCTION_ASSET_PIPELINE.md).

Expected structure:

```
production/
  maps/dust_ii.tscn
  maps/dust_ii_modules/*.glb
  characters/alpha.glb
  characters/bravo.glb
  weapons/<weapon_key>.glb
  materials/*.tres
  textures/**/*.png
  audio/**/*.ogg
  effects/*.tscn
```

No production model is claimed to exist until its actual source file is committed and imported successfully. Current primitive map/character/weapon geometry remains a fallback prototype.

## Import and scene conventions

- Use stable weapon catalog IDs as filenames (for example `weapons/ak47.glb`, `weapons/glock_18.glb`, `weapons/m4a1_s.glb`). The runtime passes these IDs directly; display labels are for HUD text only.
- Weapon scenes must have a `Node3D` root, point their muzzle along local `-Z`, and be authored at a first-person scale. Place the model around the origin; tune its final camera-relative offset in the weapon scene, not by changing gameplay hit traces.
- Character scenes must have a `Node3D` root, stand on local `Y=0`, face local `-Z`, and use a consistent human scale (roughly 1.7–1.9 m). Keep gameplay collision on the BotController/player root; imported visual meshes should not add duplicate body colliders.
- The Dust II map scene must include its own collision and navigation data, preserve the map's spawn/bomb-site metadata contract, and expose readable A Long, Short/Catwalk, Mid/Lower Mid, B Tunnels and site rotations. A decorative GLB alone is not a complete map scene.
- Prefer embedded APK resources under this directory for Android releases. The optional external PCK loader is only a mount hook; no asset downloader/installer is currently implemented.

## Asset audit

Run the diagnostic from the repository root:

```sh
godot --headless --path . --script res://scripts/assets/validate_production_assets.gd
```

It reports missing authored scene paths for Dust II, both teams and every firearm in the weapon catalog. A present file is only a completeness check; it does not certify mesh quality, rigging, materials, animations, collision, navigation or Android performance.
