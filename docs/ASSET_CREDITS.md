# Asset Credits & Provenance

All bundled third-party assets in **STRIKE FLAME** are verified **CC0 1.0 Public Domain** assets. Original models, scripts, shaders, SVG icons, and synthesized sound effects were authored directly for this repository.

## 3D Characters (CC0)
- **Grab3D — Rigged Tactical Soldier (`assets/characters/alpha_swat.glb`)** and **Rigged Female Soldier (`assets/characters/bravo_soldier.glb`)**
  - Source URLs:
    - `https://grab3d.com/dl/soldier-rigged/soldier-rigged.glb`
    - `https://grab3d.com/dl/female-soldier-rigged/female-soldier-rigged.glb`
  - Mobile optimization via `tools/optimize_characters.py`: decimated above Armature modifier in REST pose (`~12,500 tris`, 24 bones, `walk`/`run` animations preserved, vertex groups & UVs intact), Base Color resized to `1024px` JPEG, Normal & ORM resized to `512px` JPEG.
  - License: CC0 1.0 Universal

## Fonts
- **DejaVu Sans Condensed** (`assets/fonts/condensed_bold.ttf`, `assets/fonts/condensed_regular.ttf`)
  - Bundled from system `/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed*.ttf` for crisp condensed Turkish glyph support.
  - License: Bitstream Vera / DejaVu Fonts License (permissive free redistribution).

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
- **3D UI Weapon & Crate Cards (`assets/ui/cards/*.png`)**: Rendered in Blender 4.0 Cycles CPU via `tools/render_ui_cards.py`.
- **Lobby Backdrop, Grain & Pass Banner (`assets/ui/lobby_bg.jpg`, `panel_grain.png`, `banner_pass.jpg`)**: Generated procedurally via `tools/generate_ui_textures.py`.
- **Weapon, Combat & Foley WAVs (`assets/audio/weapons/*.wav`, `assets/audio/combat/*.wav`)**: Synthesized via `tools/generate_sfx.py`.
- **HUD, Navigation & Weapon Silhouette Icons (`assets/icons/*.svg`)**: Generated via `tools/generate_icons.py`.
