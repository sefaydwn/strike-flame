# Asset Credits & Provenance

All bundled third-party assets in **STRIKE FLAME** are verified **CC0 1.0 Public Domain** assets. Original models, scripts, shaders, SVG icons, and synthesized sound effects were authored directly for this repository.

## User-Provided 3D Assets (Workspace Uploads — v0.10.0)
- **Counter-Terrorist SAS (`assets/characters/alpha_swat.glb`)** — Converted from user-supplied `CTM_SAS__CS2_Agent_Model-8i46c2.usdz` via `tools/import_usdz_assets.py` (82 bones, 6 meshes, 18,451 tris, 1024px BaseColor, 512px Normal & packed ORM, canonical humanoid joint names).
- **Terrorist Phoenix (`assets/characters/bravo_soldier.glb`)** — Converted from user-supplied `PHOENIX__CS2_Agent_Model-wix5zi.usdz` via `tools/import_usdz_assets.py` (72 bones, 5 meshes, 17,715 tris, 1024px BaseColor, 512px Normal & packed ORM, canonical humanoid joint names).
- **Sandstone 3D Map (`assets/maps/sandstone.glb`, `assets/maps/sandstone_radar.json`, `assets/ui/map_sandstone.jpg`)** — Converted from user-supplied `Sendstone_new-00vexd.usdz` via `tools/import_usdz_assets.py` (8 textured meshes, 65,389 tris, preserved alpha cutouts/decals, 233 merged radar wall rects, Cycles CPU preview render).
- *Note: These three assets were supplied directly by the repository owner in this workspace. Prior v0.9.0 Grab3D CC0 character sidecars were replaced. Verify redistribution licensing before any public store release.*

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
