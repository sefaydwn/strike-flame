---
name: usdz-blender-pipeline
description: >-
  Two-phase OpenUSD (pxr) and Blender 4.0.2 USDZ-to-GLB asset pipeline, CS2
  humanoid bone mapping, GLB trimesh map setup, radar JSON extraction,
  NavigationMesh baking, and Cycles 3D UI card rendering for Strike Flame. Use
  when importing 3D models or editing tools/*.py, scripts/maps/,
  assets/characters/, or assets/maps/.
---

# USDZ / Blender 4.0.2 3D Asset & Map Pipeline

Domain runbook for converting external 3D agents/maps and maintaining procedural maps in Strike Flame.

## 1. Two-Phase USDZ → GLB Conversion (`tools/import_usdz_assets.py`)
Blender 4.0.2 on this VM lacks `bpy.ops.wm.usd_import`, and inheriting pyenv variables crashes Blender's bundled `_ctypes` module (even when exiting `0`!).
- **Phase A (OpenUSD extraction):** Run with `PYTHONPATH=/tmp/usd_ro` (`usd-core` + PIL) to extract geometry, skeletons, weights, and resized textures into `/tmp/usdz_build/`. If `/tmp/usd_ro` was cleared after a cold boot, install `usd-core` there with `pip install --target=/tmp/usd_ro usd-core`.
- **Phase B (Sanitized Blender export):** Launch `/usr/bin/blender --background --python-exit-code 1` with **all `PYTHON*` and `PYENV*` env vars stripped** and `PATH=/usr/local/bin:/usr/bin:/bin`.

## 2. Humanoid Character Rig Checklist (`alpha_swat.glb` / `bravo_soldier.glb`)
- Convert bind-space vertices (`+X` fwd, `+Y` up, `-Z` left) via `(-z, -x, y)` to Blender Z-up → glTF Y-up (`+X` left, `+Y` up, `+Z` fwd).
- Pack realistic PBR maps: `1024px` BaseColor + `512px` Normal & ORM JPEGs. Never flatten materials.
- Preserve all 18 canonical bone names expected by `CombatBot` (`Hips`, `Spine02`, `Spine01`, `Spine`, `neck`, `Head`, arms/forearms/hands, uplegs/legs/feet).
- Use runtime scale `0.90` in both `main_menu.gd` and `combat_bot.gd` (~1.80m target height for 2.00m CS2 rigs).
- Delete obsolete sidecar textures from replaced GLBs before reimporting so orphan files do not bloat the APK.

## 3. 3D GLB Map Integration (`scripts/maps/sandstone_map.gd` pattern)
- Export with `export_image_format="AUTO"` so alpha PNGs stay lossless on `Cutout` and `Decal` meshes while opaque atlases stay compact JPEGs.
- Nudge decals `+0.004m` along vertex normals to stop z-fighting; skip duplicate lightmap-only meshes (e.g., `LightMap_Mesh_1`).
- Some Sketchfab USDZ exports put base textures on `tex_emissive` with `diffuseColor=(0,0,0)` — inspect shader inputs in Phase A before assuming albedo is missing.
- For solid geometry (`Solid_*`), build `StaticBody3D` trimesh colliders with **`shape.backface_collision = true`**, collision layer/mask `1`, and `set_meta("surface", "sand"|"stone"|"wood"|"metal")` for footsteps and wallbangs. Put cutouts/decals under non-colliding `decor_root`.
- Verify every spawn (`alpha_spawns`, `bravo_spawns`) and bombsite (`site_a`, `site_b`) via ray/cylinder clearance checks before hardcoding coordinates.
- Extract merged wall rectangles to `assets/maps/<id>_radar.json`, bake `NavigationMesh` via `bake_navigation()`, and render a `640×360` Cycles preview to `assets/ui/map_<id>.jpg`.

## 4. Procedural Maps & Registering a New Map
- Subclass `MapBuilder` (`scripts/maps/map_builder.gd`); reuse `make_pbr()`, `make_textured_solid()` (`"fabric"`, `"painted_metal"`), and `add_building()`/`add_awning()`/`add_crate_cover()`. Call `apply_visual_settings()` after `bake_navigation()`.
- Register every map in: `profile_data.gd` (allowed list + default), `match_manager.gd` (instantiation branch), `main_menu.gd` (`MAP_META` + mode overlay loop), `README.md`, and `docs/ASSET_CREDITS.md`.
- Keep all map callouts (`get_callout_name()`) in Turkish; keep `assets/` mobile-lean (`~31 MB` baseline).

## 5. Import & Verify
1. `timeout 90 /home/antigravity/.local/godot/godot --headless --editor --path /home/antigravity/sefaydwn/strike-flame --import --quit`
2. Check generated sidecar textures & `.import` files are staged together with each `.glb` in git.
3. Run `tests/smoke_test.gd` to confirm bones, textured surfaces, radar walls, callouts, and `SMOKE_OK:`.
