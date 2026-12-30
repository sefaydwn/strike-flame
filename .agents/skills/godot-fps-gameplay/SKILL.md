---
name: godot-fps-gameplay
description: >-
  Tactical 3D mobile FPS gameplay, GDScript 4.5 strict typing, 3Cs feel,
  WeaponDB ballistics and wallbang, CombatBot AI and 18-bone procedural
  Skeleton3D posing, mobile GL Compatibility optimization, and headless
  smoke/APK verification for Strike Flame. Use when editing scripts/player/,
  scripts/ai/, scripts/gameplay/, scripts/autoload/, tests/, or
  export_presets.cfg.
---

# Godot 4.5 Tactical Mobile FPS Gameplay

Domain runbook for Strike Flame gameplay, AI, ballistics, and verification. Check `AGENTS.md` for line-range slices before reading large files.

## 1. Strict GDScript 4.5 Typing
- **Never use `:=` on `Variant`:** `Dictionary.get()`, untyped `Array[i]`, `JSON.parse_string()`, and `PhysicsRayQueryParameters3D` hit dict lookups fail headless parsing with `:=`. Always write explicit types (`var dmg: int = int(w.get("damage", 24))`).
- **Node/Scene Safety:** Keep `class_name` on reusable scripts, check `is_instance_valid(node)` after `await`/timers, and avoid autoload static refs inside standalone `SceneTree -s` scripts (use `root.get_node_or_null("...")` or `load("res://...").new()`).
- **Godot 4 Only:** `@export`, `@onready`, `Callable`, typed signals, `CharacterBody3D` movement inside `_physics_process(delta)`.

## 2. 3Cs & Weapon Ballistics (`scripts/player/player_controller.gd`, `scripts/autoload/weapon_db.gd`)
- **Single Source of Truth:** All weapon damage, falloff, fire rate, spray arrays, ammo, icon, GLB, and price live in `WeaponDB.WEAPONS`. Never hardcode weapon balance numbers in HUD or bot scripts.
- **Zero-Loss Touch Look (`apply_look_delta` + `_process`):** Preserve 100% swipe distance via `_smooth_look_buf` scaled by `GameSettings.aim_smoothing`. When `head.rotation.x` clamps at `±84°`, **zero `_smooth_look_buf.y`** immediately so reversing drag never feels stuck. Reset `_smooth_look_buf` on round start.
- **Fair Headshots & Wallbang:** Query `actor.get_headshot_height()` (fallback `1.38`) for both direct rays and wood/metal wallbang exit rays so crouched silhouettes match hitboxes accurately.
- **Weapon Feel:** Pair shots with `weapon_rig.add_sway()`, spring-damped `_view_punch`, camera shake cap (`<= 6.0`), pooled tracers/holes/sparks (`FXPool`), and surface-aware audio (`AudioManager.play_surface_impact`).

## 3. `CombatBot` AI & 18-Bone Procedural Rig (`scripts/ai/combat_bot.gd`)
- **Rig Contract:** Both `alpha_swat.glb` (CT SAS) and `bravo_soldier.glb` (T Phoenix) share scale `0.90` and skeleton space `+X=Left`, `+Y=Up`, `+Z=Forward` with 18 cached bones:
  `Hips`, `Spine02`, `Spine01`, `Spine`, `neck`, `Head`, `RightArm`, `RightForeArm`, `RightHand`, `LeftArm`, `LeftForeArm`, `LeftHand`, `LeftUpLeg`, `LeftLeg`, `LeftFoot`, `RightUpLeg`, `RightLeg`, `RightFoot`.
- **Crouch Sync:** Whenever `_crouch_blend` moves, keep three values aligned:
  1. `_visual_root.position.y = -0.34 * _crouch_blend + bob`
  2. `_cap_shape.height = 1.76 - 0.34 * _crouch_blend` and `_col_shape.position.y = target_h * 0.5` (skip write if delta `<= 0.005`)
  3. Muzzle height `1.24 - 0.32 * _crouch_blend` and `get_headshot_height() = 1.38 - 0.34 * _crouch_blend`.
- **Directional Death Fall:** Forward is `-global_basis.z`. Godot right-handed `R_x(+θ)` rotates `+Y` head toward `+Z` (back). Use `+84.0` when `fall_back` is true (shot from front) and `-86.0` when shot from behind.
- **Clean Respawn (`reset_bot`):** Kill `_death_tween`/`_flinch_tween`, hide `_muzzle_flash`, reset `_crouch_blend`, `_cap_shape.height = 1.76`, `_col_shape.position.y = 0.88`, `_visual_root`, and `_skeleton.reset_bone_poses()`.
- **Auto Stair-Stepping & Smooth Navigation (`_move_and_step`):** Both `PlayerController` and `CombatBot` use `floor_snap_length=0.38`, `floor_max_angle=47°`, and `_move_and_step(delta, 0.48)` (`PhysicsServer3D.body_test_motion` up + forward wall-slide + down tread probe) so stairs climb cleanly without jumping. Bots clamp targets onto baked `NavMesh`, use 3 staggered whisker rays (`0°`, `±38°`), recover from `0.65s` stalls with lateral unstick slides, prioritize site planting (`1.2s` crouched) when carrying C4, and recover dropped C4.
- **Equal Team Balance & Training Mode (`MatchManager`):** `5v5`, `2v2`, and `tdm` start in `TEAM_SELECT` and enforce strict equal teams via `select_player_team(0|1|-1)` (max diff `1`). Never assume `player.team == 0`; always branch spawns, economy, HUD dots, and win checks on `player.team` / `attacking_team`. Use `MatchManager.snap_to_floor(pos)` for planted/dropped C4 and dropped weapons. `training` skips `TEAM_SELECT`, locks `money = 16000`, gives infinite reserve ammo, and spawns 5 `passive_target` bots that respawn in `1.3s`.

## 4. Mobile GL Compatibility Performance & Live Settings
- Connect visual/FX tuning to `GameSettings.settings_changed` or read cached `GameSettings` levels:
  - `FXPool._fx_level()` scales impact spark count, dust puffs (`lv >= 1`), shell casings (`lv >= 1`), and explosion puffs.
  - `GrenadeEntity` scales smoke puffs (`10 / 13 / 16`) with compensating quad sizes (`1.18 / 1.08 / 1.0`) so smoke stays visually opaque on Low.
  - `MapBuilder.apply_visual_settings()` toggles sun shadows/distance (`32m / 50m`), fog, `OmniLight3D`, `CPUParticles3D`, and texture anisotropy across cached and embedded GLB materials.
- **Hot-Path Zero-Allocation:** Never call `load()`, `StandardMaterial3D.new()`, or unpooled node creation every frame inside `_process`/`_physics_process`; pool VFX in `FXPool` and stagger `CombatBot` LOS/whisker raycasts across frames.
- **Regression Coverage:** Pair every gameplay, spawn, hitbox, or navigation fix with a deterministic assertion in `tests/smoke_test.gd`.

## 5. Verification & Release Checklist
1. Run quiet smoke test:
   `timeout 60 /home/antigravity/.local/godot/godot --headless --path /home/antigravity/sefaydwn/strike-flame --script res://tests/smoke_test.gd`
   Require 1-line `SMOKE_OK:` and exit `0`.
2. For gameplay/UI milestones shipping a new APK, bump `version/code` (+1) and `version/name` in `export_presets.cfg`, push to `main`, confirm `godot-validate.yml` is green, then run `gh workflow run android-apk.yml -R sefaydwn/strike-flame --ref main`.
