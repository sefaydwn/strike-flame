# AGENTS.md — Strike Flame

Universal project context, architecture map, and hard guardrails for any coding agent working in `sefaydwn/strike-flame`.

## Project Snapshot
- **Game:** STRIKE FLAME (`v0.29.0`) — offline tactical 3D mobile FPS (CS2 / Standoff 2 feel).
- **Engine:** Godot `4.5.1` (`/home/antigravity/.local/godot/godot`), `gl_compatibility`, GDScript 2.0.
- **Target:** Android `1280×720` (`canvas_items`, `expand`, `msaa_3d=0`).
- **Modes:** `5v5` (Competitive), `2v2` (Wingman single-site), `tdm` (Deathmatch), `arms_race` (13-weapon ladder), `training` (Poligon — locked `\$16000`, infinite ammo, passive targets).
- **Maps (user-supplied GLB only):** `5v5`: `sandstone` *(default)*, `sakura`; `2v2`: `dust2_short`, `stornig`; `tdm`/`arms_race`: `sandstone`/`sakura`/`dust2_short`/`stornig`; `training`: `polygon`.
- **Operators:** User-supplied CS2 PBR rigs — CT `SAS` (`alpha_swat.glb`, 82 bones, 18,451 tris), T `PHOENIX` (`bravo_soldier.glb`, 72 bones, 17,715 tris), runtime scale `0.90`.

## Fast Verification Commands
- **Full smoke test (<10s, quiet 1-line pass):**
  `timeout 60 /home/antigravity/.local/godot/godot --headless --path /home/antigravity/sefaydwn/strike-flame --script res://tests/smoke_test.gd`
- **Quick scene boot (<3s):**
  `timeout 30 /home/antigravity/.local/godot/godot --headless --path /home/antigravity/sefaydwn/strike-flame scenes/main_menu.tscn --quit-after 3`
  (swap `scenes/match.tscn` for match scene).
- **Reimport assets (after adding/replacing GLB/PNG/JPG/WAV):**
  `timeout 120 /home/antigravity/.local/godot/godot --headless --editor --path /home/antigravity/sefaydwn/strike-flame --import --quit`
- **Known harmless headless notices** on `match.tscn`: dummy-renderer `Parameter "material" is null` and ObjectDB exit leak warning.
- **CI:** `.github/workflows/godot-validate.yml` runs automatically on push to `main`; `.github/workflows/android-apk.yml` is `workflow_dispatch` only.

## Architecture & Signal Flow
- **Autoloads (`scripts/autoload/`):**
  - `WeaponDB` (`weapon_db.gd`): Single source of truth for all weapon/gear stats, spray patterns, icons, GLB paths, and prices. Never hardcode weapon stats elsewhere.
  - `GameSettings` (`game_settings.gd`): User graphics/audio/touch/crosshair settings; emits `settings_changed` consumed by `MapBuilder`, `FXPool`, `GrenadeEntity`, `PlayerController`, and `TouchControls`.
  - `ProfileData` (`profile_data.gd`): Persisted `selected_mode`, `selected_map`, `MODE_MAPS` category map, `get_maps_for_mode()`, `ensure_valid_selection()`, loadout, and stats.
  - `AudioManager` (`audio_manager.gd`): Pooled 2D/3D spatial SFX and surface-aware footsteps (`concrete`, `sand`, `wood`, `metal`).
- **Match Loop (`scripts/gameplay/match_manager.gd`):**
  - State machine: `TEAM_SELECT -> BUY -> LIVE -> ROUND_END -> MATCH_END` (`training` skips `TEAM_SELECT` straight to `LIVE`).
  - Spawns `PlayerController`, `CombatBot`s (`select_player_team(0|1|-1)` enforces strict equal teams), `SandstoneMap` or `ImportedMap`, `FXPool`, `BombEntity` (`c4.glb` w/ `LEDPoint`), `DroppedWeapon`, `GrenadeEntity`, `FireZone`. Uses `snap_to_floor(pos)` for C4/dropped gear.
  - Emits `hud_updated`, `killfeed_event`, `round_banner`, `match_over` to `HUDController`.
- **Scenes (`scenes/`):** `main_menu.tscn` (7-screen lobby + 3D operator stage), `match.tscn`.
- **Key Folders:** `assets/` (`audio`, `characters`, `fonts`, `icons`, `maps`, `props`, `shaders`, `textures`, `ui`, `weapons`), `scripts/` (`ai`, `autoload`, `gameplay`, `maps`, `player`, `ui`), `tools/` (Python/Blender asset pipelines), `tests/` (`smoke_test.gd`), `docs/` (`ASSET_CREDITS.md`).

## Large-File Slice Index (NEVER Read Whole Files)
Use `view_file(StartLine, EndLine)` targeting the exact block you need:
- `scripts/ui/main_menu.gd` (`~2,360L`):
  - `L149-215`: `_ready`, `_process`, input, sliders
  - `L216-420`: 3D stage, SAS/Phoenix spawn & arm pose, showcase weapon
  - `L421-610`: UI root, sidebar, `_show_page`, currency/card helpers
  - `L611-935`: Home page & summary
  - `L936-1205`: Inventory grid & detail panel
  - `L1206-1340`: Shop grid & cards
  - `L1341-1465`: Market page
  - `L1466-1590`: Clan page
  - `L1591-1950`: Settings tabs, crosshair preview & row builders
  - `L1951-2060`: Chat page
  - `L2061-2360`: Dynamic Mode/Map & Missions overlays, toast
- `scripts/ui/hud_controller.gd` (`~1,800L`):
  - `L240-455`: Top bar, HP/armor bars, 3D-card slot strip, grenade pill
  - `L456-625`: Killfeed, radio UI, spectator bar, round banner, defuse UI
  - `L626-865`: Buy menu (`HIZLI SET`, tabs, 3D card grid, defusekit filter)
  - `L866-1085`: Tabular 2-team scoreboard (`CT • SAS` / `T • PHOENIX`) & match-end panel
  - `L1086-1190`: Team selection modal (`_build_team_select_overlay`, `_show_team_select`)
  - `L1191-1445`: Flash, toggles, signal handlers (`_on_hud_updated`, `_on_killfeed`, `_on_match_over`)
  - `L1446-1800`: `_process`, `_draw` radar (team-aware), vignette, 3D world markers, damage popups
- `scripts/player/player_controller.gd` (`~960L`): `_move_and_step(delta, 0.48)` auto stair climb, `set_team()`, smooth eye offset, crouch-aware headshot, wallbang.
- `scripts/ai/combat_bot.gd` (`~896L`): `passive_target`, `_move_and_step`, NavMesh clamping, 3-whisker avoidance, stuck recovery, site C4 planting, directional death fall (`84.0`/`-86.0`).
- `scripts/maps/map_builder.gd` (`790L`): `load_glb_scene()`, `load_radar_json()`, `bake_navigation()`, `apply_visual_settings()`, `single_site`/`has_bombsites`.
- Map files: `sandstone_map.gd` (`~65L`), `imported_map.gd` (`~320L`).

## Game Design Invariants & Hard Anti-Patterns
1. **Language:** Keep all player-facing UI, map callouts, and user replies in **Turkish**.
2. **IP & Economy Separation:** Never copy Standoff 2 or CS2 weapon skins, item prices, or branding. Keep lobby currencies (`C`, `G`) and Shop/Market prices blank (`—`) in `main_menu.gd`. Keep in-match tactical round buy cash (`\$800`–`\$16000`) functional in `match_manager.gd` / `hud_controller.gd`.
3. **No `:=` on `Variant`:** Godot 4.5 headless parsing fails on `:=` from `Dictionary.get()`, untyped `Array[i]`, `JSON.parse_string()`, or `intersect_ray()` fields. Always write explicit types (`var v: float = ...`).
4. **No `420×240` Card PNGs on `Button.icon`:** Causes huge minimum-size inflation. Place `assets/ui/cards/*.png` in child `TextureRect` (`EXPAND_IGNORE_SIZE`, `STRETCH_KEEP_ASPECT_CENTERED`); use SVGs only on `Button.icon` (`expand_icon = true`).
5. **Preserve CS2 Operator Textures:** Never flatten or overwrite PBR materials on `alpha_swat.glb` or `bravo_soldier.glb`; maintain scale `0.90`.
6. **Shader Budget:** Use `UITheme.apply_lite_glass()` on active HUD widgets; reserve `UITheme.make_fullscreen_blur()` strictly for hidden modal overlays (`_team_overlay`, `_buy_overlay`, `_score_overlay`, `_pause_menu`).
7. **Docs Hygiene:** Do **not** recreate `docs/ASSET_POLICY.md` (intentionally deleted by repository owner). Record asset provenance in `docs/ASSET_CREDITS.md`.
8. **Asset Size:** Keep `assets/` mobile-lean (`~50 MB` with 5 GLB maps, ceiling `<= 75 MB`, `512px–768px` map textures, `export_image_format="AUTO"`).
9. **No Procedural Maps:** Never author procedural maps (`dust2`/`inferno`/`vertigo` were removed in `v0.11.0`). Use **only** user-supplied 3D GLB maps.
