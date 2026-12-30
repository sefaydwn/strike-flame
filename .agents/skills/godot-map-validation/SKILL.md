---
name: godot-map-validation
description: >-
  Validate imported GLB maps in Godot FPS projects: team spawn placement,
  map bounds, collision coverage, navigation, bombsites, radar transforms,
  team-side orientation, and map/mode configuration. Use for map bugs,
  wrong spawns, out-of-bounds movement, or objective/navigation defects.
---

# Godot Imported Map Validation

Never guess map coordinates from map names or generic templates. Validate against the actual imported geometry and source references.

## Inspection sequence
1. Identify the exact map scene/script, GLB resource, import settings, scale, root transform, and any radar/minimap metadata.
2. Establish coordinate conventions: forward axis, team-side orientation, world origin, scale, floor height, and radar-to-world transform.
3. Inspect geometry and walkable surfaces before proposing spawn or objective coordinates. Use user screenshots/reference markers when available; if absent, report the missing evidence rather than inventing placements.
4. Check every spawn marker against floor height, collision, walls, cover, map bounds, and team separation. Verify player capsule clearance and initial facing direction.
5. Validate CT/T spawn sets independently for every supported map and mode. Do not assume one global pair of coordinates is correct for all imported maps.
6. Validate bombsite centers, plant radius, defuse access, navigation mesh coverage, chokepoints, and bot reachability. Ensure non-objective modes do not inherit stale objective state.
7. Add deterministic assertions for spawn bounds, team counts, valid floor positions, site reachability, and map selection. Use screenshots or runtime inspection for visual geometry that headless tests cannot establish.

## Regression checklist
- Test both teams, all spawn slots, and all supported modes.
- Check no spawn overlaps geometry, places a player outside collision bounds, or traps the player.
- Confirm navmesh and collision correspond to the rendered GLB, not merely its radar image.
- Re-test after GLB replacement, scale/root-transform changes, or map-builder edits.
- Report which maps were actually checked. Never say “all maps fixed” after editing only one.
