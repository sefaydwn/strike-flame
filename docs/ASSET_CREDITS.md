# Asset Credits & Provenance

All bundled third-party assets in **STRIKE FLAME** are verified **CC0 1.0 Public Domain** assets. Original models, scripts, shaders, SVG icons, and synthesized sound effects were authored directly for this repository.

## User-Provided 3D Assets (Workspace Uploads — v0.10.0–v0.11.0)
- **Counter-Terrorist SAS (`assets/characters/alpha_swat.glb`)** — Converted from user-supplied `CTM_SAS__CS2_Agent_Model-8i46c2.usdz` via `tools/import_usdz_assets.py` (82 bones, 6 meshes, 18,451 tris, 1024px BaseColor, 512px Normal & packed ORM, canonical humanoid joint names).
- **Terrorist Phoenix (`assets/characters/bravo_soldier.glb`)** — Converted from user-supplied `PHOENIX__CS2_Agent_Model-wix5zi.usdz` via `tools/import_usdz_assets.py` (72 bones, 5 meshes, 17,715 tris, 1024px BaseColor, 512px Normal & packed ORM, canonical humanoid joint names).
- **5 User-Supplied 3D Maps (`assets/maps/*.glb`, `assets/maps/*_radar.json`, `assets/ui/map_*.jpg`)** — Converted via `tools/import_usdz_assets.py` (RGBA `_unlit_a.png` alpha fix, trimesh colliders, radar JSON extraction, Cycles CPU previews):
  - `5v5`: `sandstone` (`Sendstone_new-00vexd.usdz`, 65,389 tris), `sakura` (`(5v5)Sakura-n6znd0.usdz`, 85,237 tris).
  - `2v2`: `dust2_short` (`(2v2)Dust2-short-ihp7ev.usdz`, 24,742 tris), `stornig` (`(2v2)Stornig_5x5-4242aa.usdz`, 89,429 tris).
  - `training`: `polygon` (`(ANTREMAN)Polygon-kkl4na.usdz`, 7,445 tris).
  - Self-authored procedural maps (`dust2`, `inferno`, `vertigo`) and their landmark props were removed in `v0.11.0`.
  - Low-quality imported maps (`office`, `nuke`) were removed in `v0.23.0`.
- **Derived First-Person Arms (`assets/characters/fps_arms_ct.glb`, `assets/characters/fps_arms_t.glb`)** — Clean arm/glove rigs extracted from the user-supplied SAS and Phoenix models above via `tools/extract_fps_arms.py` (torso removed, original CS2 PBR materials preserved, 512px JPEG textures, `~431–506 KB` each).
- **Procedural Weapon PBR Textures (`assets/textures/weapons/*.jpg`)** — Original tileable 512px Albedo/Normal/Roughness texture triplets (`gunmetal`, `dark_steel`, `chrome_steel`, `polymer`, `walnut_wood`, `olive_chassis`) generated directly by `tools/generate_weapon_textures.py` for the rebuilt sculpted weapon GLBs (`tools/generate_weapons.py`).
- *Note: These character and map assets were supplied directly by the repository owner in this workspace. Verify redistribution licensing before any public store release.*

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

## UI Sound Effects (Original Procedural — v0.31.0)
- **Tactile Glass & Carbon UI SFX** (`assets/audio/ui/*.wav`)
  - Generated via `tools/generate_sfx.py` (`generate_ui_sfx()`) to replace earlier Kenney chimes with tight (`24–185ms`) CS2/Standoff 2-style damped clicks, glides, and confirms.
  - Original repository assets (zero external licensing risk).

## CC0 Weapon Fire Audio
- **Owner-supplied CC0 recordings & derived 12-weapon WAV suite** (`assets/audio/weapons/cc0/*.mp3` → processed into `assets/audio/weapons/*.wav` by `tools/generate_sfx.py`):
  - Source archive: `military_sfx_pack_v0.4.zip` (provided by the project owner, CC0 1.0 Universal, notice at `assets/audio/weapons/cc0/CC0_SOURCE.txt`).
  - Decoded via PyAV, leading encoder silence trimmed (`<1ms` onset), caliber pitch-shifted, EQ-sculpted, layered with mechanical bolt transients & diffused courtyard tails across all 12 weapons (`ak47`, `m4a4`, `famas`, `m4a1_s`, `usp_s`, `awp`, `ssg08`, `desert_eagle`, `glock_18`, `mp9`, `p90`, `nova`).

## Original Repository Assets
- **Weapon & Equipment GLBs (`assets/weapons/*.glb`)**: Generated with Blender 4.0 via `tools/generate_weapons.py`.
- **3D UI Weapon & Crate Cards (`assets/ui/cards/*.png`)**: Rendered in Blender 4.0 Cycles CPU via `tools/render_ui_cards.py`.
- **Lobby Backdrop, Grain & Pass Banner (`assets/ui/lobby_bg.jpg`, `panel_grain.png`, `banner_pass.jpg`)**: Generated procedurally via `tools/generate_ui_textures.py`.
- **Combat, Reload, Impact & Foley WAVs** (`assets/audio/weapons/*.wav` mechanical foley, `assets/audio/combat/*.wav`): Synthesized via `tools/generate_sfx.py` (ballistic/metallic resonator `headshot_dink`, `hit_body`, `kill_confirm`, dark filtered chord stingers).
- **Stereo Tactical Soundtrack, Ambience & Radio WAVs** (`assets/audio/music/*.wav`, `assets/audio/ambience/*.wav`, `assets/audio/combat/radio_*.wav`): Original stereo/mono WAVs (`lobby_theme` 20s stereo dark-ambient 24kHz, `round_start` 2.2s stereo, `c4_tension`, stereo `amb_outdoor`/`amb_indoor`, `radio_roger`, `radio_alert`) synthesized via pure-Python `tools/generate_music_ambience.py`.
- **HUD, Navigation & Weapon Silhouette Icons (`assets/icons/*.svg`)**: Generated via `tools/generate_icons.py`.
