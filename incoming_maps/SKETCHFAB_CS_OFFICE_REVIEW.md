# Primary map asset: CS_OFFICE (CS:GO Real Light version)

Source: https://sketchfab.com/3d-models/cs-office-csgo-real-light-version-4e36baec19194164acd47f7cc236d4e6

## Project decision

**Approved as the primary map direction for Strike Flame.** Dust II is no longer the target. The game map key and production scene path are now Office / `assets/production/maps/office.tscn`.

Creator/uploader: Neo_minigan. The public Sketchfab listing reports approximately 986.9k triangles and 1.1M vertices, and identifies the displayed license as Creative Commons Attribution (CC BY). The listing says the scene was lit with Corona Render and that the original map was extended. It also credits Valve for the original map. Source listing: https://sketchfab.com/3d-models/cs-office-csgo-real-light-version-4e36baec19194164acd47f7cc236d4e6

## Integration requirements

1. Obtain the actual downloadable archive from the creator's Sketchfab download action. The official Download API requires an authenticated Sketchfab user; do not attempt to bypass its authentication.
2. Inspect the archive, textures, UVs, material count, mesh hierarchy, scale, normals, and any license/attribution files.
3. Check rights to the underlying Valve map separately. A CC BY label on the uploader's model does not itself prove that the uploader can license all third-party source-map IP.
4. Build `assets/production/maps/office.tscn` as the gameplay wrapper. It must include collision, navigation, spawn points, objective areas, and route metadata; the imported GLB is visual geometry only until those are authored.
5. Optimize for Galaxy S23 Ultra and lower-end Android: LODs, visibility partitioning, mesh/material consolidation, texture downscaling/ASTC, baked lighting and bounded shadows. Do not ship the source model at its reported polygon count without profiling.
6. Preserve author/source attribution in the game credits and asset metadata if use is cleared.

## Current status

- Project direction changed to Office.
- Tactical map script now selects Office and attempts to load the Office production wrapper.
- An Office-style procedural fallback is present, but it is only a temporary greybox and is not the Sketchfab map.
- The binary Sketchfab model has not yet been downloaded or committed.
- Actual map integration, collision/navigation authoring, optimization and Android profiling remain pending.
