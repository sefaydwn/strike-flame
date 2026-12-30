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

Domain runbook for converting external 3D agents/maps and integrating 3D GLB maps in Strike Flame.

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

## 3. 3D GLB Map Integration (`SandstoneMap` & `ImportedMap`)
- **Hard Rule — No Procedural Maps:** Never author procedural maps (`dust2`/`inferno`/`vertigo` were removed in `v0.11.0`). Use **only** user-supplied 3D maps via `tools/import_usdz_assets.py` (`MAPS_CONFIG`).
- Export with `export_image_format="AUTO"` so alpha PNGs stay lossless on `Cutout`, `Decal`, and `Glass` meshes while opaque atlases stay compact JPEGs.
- **RGBA Alpha Fix (`_unlit_a.png`):** Sketchfab/USDZ alpha masks often store `(0,0,0)` RGB with the real mask in channel `A`. Always extract alpha with `.convert("RGBA").split()[3]` (never `.convert("L")`) and merge onto sibling `*_rgb.jpg`.
- Nudge decals `+0.005m` along vertex normals to stop z-fighting; skip duplicate lightmap-only meshes (e.g., `LightMap_Mesh_1`). Some USDZ exports put base textures on `tex_emissive` with `diffuseColor=(0,0,0)` — inspect both shader inputs in Phase A.
- For solid geometry, `MapBuilder.load_glb_scene()` builds `StaticBody3D` trimesh colliders with **`shape.backface_collision = true`**, collision layer/mask `1`, and `set_meta("surface", ...)` for footsteps and wallbangs. Put cutouts/decals/glass/water under non-colliding `decor_root`.
- Verify every spawn (`alpha_spawns`, `bravo_spawns`) and bombsite (`site_a`, `site_b`) via `verify_point_on_floor()` (watch roof/canopy hits — re-probe with low `y_ceil` under awnings!).
- **Floor Top-Face & Capsule Clearance:** Measure GLB floor **top** face Y (not slab bottom — e.g. Nuke upper `0.0` vs `-0.15`, lower `-4.54` vs `-4.69`), place spawns `+0.03m` above top face, and require `0` obstacle triangle intersections inside a `0.45m`-radius / `0.25–1.85m` capsule.
- **Room-Bounded Floor Probes & Nav Reachability:** Probe downward from `y + 1.5` (never `y + 50`) in `verify_point_on_floor()` / `snap_to_floor()` so indoor/under-canopy spawns (Office, Nuke B, containers) never snap onto roofs; verify baked `0.125m` NavMesh paths connect every spawn to Site A/B in `tests/smoke_test.gd`.
- Extract merged wall rectangles to `assets/maps/<id>_radar.json` (match `wall_y` to each map's real floor elevation, e.g. Sakura `3.8–5.5`), bake `NavigationMesh` via `bake_navigation()`, and render a `640×360` Cycles preview to `assets/ui/map_<id>.jpg`.

## 4. Registering a New Imported Map & Weapon Props
- Add entry in `tools/import_usdz_assets.py` (`MAPS_CONFIG`), run with `--maps-only`, add coords/callouts/fill lights in `scripts/maps/imported_map.gd` (or `sandstone_map.gd`), and register in: `profile_data.gd` (`MODE_MAPS`), `main_menu.gd` (`MAP_META`), `tests/smoke_test.gd` (`ALL_MAPS`), `README.md`, and `docs/ASSET_CREDITS.md`.
- For planted/dropped tactical props (e.g., `assets/weapons/c4.glb` via `tools/generate_weapons.py --only-c4`), author an empty anchor node (like `LEDPoint`) so Godot binds effects cleanly with exact scale (`1.15`).
- Keep all map callouts (`get_callout_name()`) in Turkish; keep `assets/` mobile-lean (`<= 75 MB` ceiling for 7 GLB maps).

## 5. Import & Verify
1. `timeout 120 /home/antigravity/.local/godot/godot --headless --editor --path /home/antigravity/sefaydwn/strike-flame --import --quit`
2. Check generated sidecar textures & `.import` files are staged together with each `.glb` in git, and verify `du -sh assets/` stays `<= 75 MB`.
3. Run `tests/smoke_test.gd` to confirm bones, textured surfaces, radar walls, NavMesh polygons, callouts, stair climbing, and `SMOKE_OK:`.
