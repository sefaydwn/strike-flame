# Asset Credits & Provenance

All bundled third-party assets in **STRIKE FLAME** are verified **CC0 1.0 Public Domain** assets. Original models, scripts, shaders, SVG icons, and synthesized sound effects were authored directly for this repository.

## 3D Characters (CC0)
- **Quaternius — Modular Men / SWAT (`assets/characters/alpha_swat.glb`)** and **Modular Women / Soldier (`assets/characters/bravo_soldier.glb`)**
  - Source mirror: `https://github.com/trebeljahr/quaternius-showcase/tree/main/public/glb`
  - Original author: Quaternius (`https://quaternius.com`)
  - License: CC0 1.0 Universal

## PBR Textures (CC0)
- **Poly Haven** (`https://polyhaven.com/textures`), resized to 512px JPEG for mobile VRAM/APK efficiency:
  - `sandstone_wall` (`large_sandstone_blocks_01`)
  - `stucco_wall` (`beige_wall_002`)
  - `sand_bricks` (`sandstone_blocks_04`)
  - `pavers` (`concrete_pavers_03`)
  - `concrete_wall` (`concrete_wall_004`)
  - `concrete_floor` (`concrete_wall_003`)
  - `asphalt` (`asphalt_02`)
  - `wood_crate` (`rough_wood`)
  - `wood_planks` (`old_planks_02`)
  - `corrugated_metal` (`corrugated_iron`)
  - `rusty_metal` (`rusty_metal_02`)
  - `tile_floor` (`worn_tile_floor`)
  - License: CC0 1.0 Universal

## 3D Map Props (CC0)
- **Poly Haven** (`https://polyhaven.com/models`), packed into compact self-contained GLBs (with `concrete_road_barrier` decimated for mobile performance):
  - `barrel_03`, `concrete_road_barrier`, `ammo_box`, `wooden_crate_01`, `wooden_crate_02`, `cement_bag`
  - License: CC0 1.0 Universal

## UI Sound Effects (CC0)
- **Kenney — Interface Sounds** (`assets/audio/ui/*.wav`)
  - Source: `https://kenney.nl/assets/interface-sounds` (via `https://github.com/Calinou/kenney-interface-sounds`)
  - License: CC0 1.0 Universal

## Original Repository Assets
- **Weapon & Equipment GLBs (`assets/weapons/*.glb`)**: Generated with Blender 4.0 via `tools/generate_weapons.py`.
- **Weapon, Combat & Foley WAVs (`assets/audio/weapons/*.wav`, `assets/audio/combat/*.wav`)**: Synthesized via `tools/generate_sfx.py`.
- **HUD & Weapon Silhouette Icons (`assets/icons/*.svg`)**: Generated via `tools/generate_icons.py`.
