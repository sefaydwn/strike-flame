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
