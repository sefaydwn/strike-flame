# AGENTS.md — Strike Flame

Universal project context, architecture map, and hard guardrails for any coding agent working in `sefaydwn/strike-flame`.

## Project Snapshot
- **Game:** STRIKE FLAME (`v0.10.0+`) — offline tactical 3D mobile FPS (CS2 / Standoff 2 feel).
- **Engine:** Godot `4.5.1` (`/home/antigravity/.local/godot/godot`), `gl_compatibility`, GDScript 2.0.
- **Target:** Android `1280×720` (`canvas_items`, `expand`, `msaa_3d=0`).
- **Modes:** `5v5` (Competitive), `2v2` (Wingman), `tdm` (Deathmatch).
- **Maps:** `sandstone` *(default GLB trimesh)*, `dust2`, `inferno`, `vertigo`.
- **Operators:** User-supplied CS2 PBR rigs — CT `SAS` (`alpha_swat.glb`, 82 bones, 18,451 tris), T `PHOENIX` (`bravo_soldier.glb`, 72 bones, 17,715 tris), runtime scale `0.90`.

## Fast Verification Commands
- **Full smoke test (<4s, quiet 1-line pass):**
  `timeout 45 /home/antigravity/.local/godot/godot --headless --path /home/antigravity/sefaydwn/strike-flame --script res://tests/smoke_test.gd`
- **Quick scene boot (<3s):**
  `timeout 30 /home/antigravity/.local/godot/godot --headless --path /home/antigravity/sefaydwn/strike-flame scenes/main_menu.tscn --quit-after 3`
  (swap `scenes/match.tscn` for match scene).
- **Reimport assets (after adding/replacing GLB/PNG/JPG/WAV):**
  `timeout 90 /home/antigravity/.local/godot/godot --headless --editor --path /home/antigravity/sefaydwn/strike-flame --import --quit`
- **Known harmless headless notices** on `match.tscn`: dummy-renderer `Parameter "material" is null` and ObjectDB exit leak warning.
- **CI:** `.github/workflows/godot-validate.yml` runs automatically on push to `main`; `.github/workflows/android-apk.yml` is `workflow_dispatch` only.

## Architecture & Signal Flow
- **Autoloads (`scripts/autoload/`):**
  - `WeaponDB` (`weapon_db.gd`): Single source of truth for all weapon/gear stats, spray patterns, icons, GLB paths, and prices. Never hardcode weapon stats elsewhere.
  - `GameSettings` (`game_settings.gd`): User graphics/audio/touch/crosshair settings; emits `settings_changed` consumed by `MapBuilder`, `FXPool`, `GrenadeEntity`, `PlayerController`, and `TouchControls`.
  - `ProfileData` (`profile_data.gd`): Persisted `selected_mode`, `selected_map` (default `"sandstone"`), loadout, and match stats.
  - `AudioManager` (`audio_manager.gd`): Pooled 2D/3D spatial SFX and surface-aware footsteps (`concrete`, `sand`, `wood`, `metal`).
- **Match Loop (`scripts/gameplay/match_manager.gd`):**
  - State machine: `BUY_FREEZE -> LIVE -> BOMB_PLANTED -> ROUND_END -> MATCH_END`.
  - Spawns `PlayerController`, `CombatBot`s, map subclass (`SandstoneMap`/`Dust2Map`/`InfernoMap`/`VertigoMap`), `FXPool`, `BombEntity`, `DroppedWeapon`, `GrenadeEntity`, `FireZone`.
  - Emits `hud_updated`, `killfeed_event`, `round_banner`, `match_over` to `HUDController`.
- **Scenes (`scenes/`):** `main_menu.tscn` (7-screen lobby + 3D operator stage), `match.tscn`.
- **Key Folders:** `assets/` (`audio`, `characters`, `fonts`, `icons`, `maps`, `props`, `shaders`, `textures`, `ui`, `weapons`), `scripts/` (`ai`, `autoload`, `gameplay`, `maps`, `player`, `ui`), `tools/` (Python/Blender asset pipelines), `tests/` (`smoke_test.gd`), `docs/` (`ASSET_CREDITS.md`).

## Large-File Slice Index (NEVER Read Whole Files)
Use `view_file(StartLine, EndLine)` targeting the exact block you need:
- `scripts/ui/main_menu.gd` (`2,337L`):
  - `L149-209`: `_ready`, `_process`, input, sliders
  - `L210-413`: 3D stage, SAS/Phoenix spawn & arm pose, showcase weapon
  - `L414-603`: UI root, sidebar, `_show_page`, currency/card helpers
  - `L604-925`: Home page & summary
  - `L926-1198`: Inventory grid & detail panel
  - `L1199-1335`: Shop grid & cards
  - `L1336-1460`: Market page
  - `L1461-1585`: Clan page
  - `L1586-1946`: Settings tabs, crosshair preview & row builders
  - `L1947-2056`: Chat page
  - `L2057-2337`: Mode/Map & Missions overlays, toast
- `scripts/ui/hud_controller.gd` (`1,670L`):
  - `L237-445`: Top bar, HP/armor bars, 3D-card slot strip, grenade pill
  - `L446-618`: Killfeed, radio UI, spectator bar, round banner, defuse UI
  - `L619-851`: Buy menu (`HIZLI SET`, tabs, 3D card grid)
  - `L852-1073`: Tabular 2-team scoreboard & match-end panel
  - `L1074-1319`: Flash, toggles, signal handlers (`_on_hud_updated`, `_on_killfeed`, `_on_match_over`)
  - `L1320-1670`: `_process`, `_draw` radar, vignette, 3D world markers, damage popups
- `scripts/player/player_controller.gd` (`886L`):
  - `L70-227`: `_ready`, round reset, weapon slots, gear & grenades
  - `L228-335`: Jump, crouch, clearance, scope, inspect, reload
  - `L336-406`: Touch look, `aim_smoothing`, aim-assist slowdown, gyro
  - `L407-622`: Grenade throw, C4/pickup action, `_process`, `_physics_process`
  - `L623-809`: Firing, raycast, crouch-aware headshot, wood/metal wallbang
  - `L810-886`: `apply_damage` & spectator controls
- `scripts/ai/combat_bot.gd` (`696L`):
  - `L59-239`: Collider, `get_headshot_height()`, `reset_bot()`, 18-bone rig cache
  - `L240-282`: Visible 3D weapon prop
  - `L283-386`: Procedural walk/run gait, combat/defuse crouch & capsule sync, rifle IK
  - `L387-573`: NavAgent movement, smoke-aware LOS, bomb objective, grenades
  - `L574-696`: Firing, `apply_damage`, directional death fall (`84.0` back / `-86.0` forward)
- `scripts/maps/map_builder.gd` (`701L`):
  - `L34-148`: Roots, `make_pbr()`, `make_textured_solid()`, `apply_visual_settings()`
  - `L149-581`: Radar rects, walls, ramps, stairs, arches, buildings, railings, awnings, props
  - `L597-701`: Sky/sun, dust motes, `bake_navigation()`, spawn/callout/radar accessors
- Smaller map files: `sandstone_map.gd` (`134L`), `dust2_map.gd` (`288L`), `inferno_map.gd` (`228L`), `vertigo_map.gd` (`225L`).

## Game Design Invariants & Hard Anti-Patterns
1. **Language:** Keep all player-facing UI, map callouts, and user replies in **Turkish**.
2. **IP & Economy Separation:** Never copy Standoff 2 or CS2 weapon skins, item prices, or branding. Keep lobby currencies (`C`, `G`) and Shop/Market prices blank (`—`) in `main_menu.gd`. Keep in-match tactical round buy cash (`$800`–`$16000`) functional in `match_manager.gd` / `hud_controller.gd`.
3. **No `:=` on `Variant`:** Godot 4.5 headless parsing fails on `:=` from `Dictionary.get()`, untyped `Array[i]`, `JSON.parse_string()`, or `intersect_ray()` fields. Always write explicit types (`var v: float = ...`).
4. **No `420×240` Card PNGs on `Button.icon`:** Causes huge minimum-size inflation. Place `assets/ui/cards/*.png` in child `TextureRect` (`EXPAND_IGNORE_SIZE`, `STRETCH_KEEP_ASPECT_CENTERED`); use SVGs only on `Button.icon` (`expand_icon = true`).
5. **Preserve CS2 Operator Textures:** Never flatten or overwrite PBR materials on `alpha_swat.glb` or `bravo_soldier.glb`; maintain scale `0.90`.
6. **Shader Budget:** Use `UITheme.apply_lite_glass()` on active HUD widgets; reserve `UITheme.make_fullscreen_blur()` strictly for hidden modal overlays.
7. **Docs Hygiene:** Do **not** recreate `docs/ASSET_POLICY.md` (intentionally deleted by repository owner). Record asset provenance in `docs/ASSET_CREDITS.md`.
8. **Asset Size:** Keep `assets/` mobile-lean (`~31 MB` currently; `512px–1024px` textures, `export_image_format="AUTO"`).
