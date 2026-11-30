# Sketchfab asset review: CS_OFFICE (CS:GO Real Light version)

Source: https://sketchfab.com/3d-models/cs-office-csgo-real-light-version-4e36baec19194164acd47f7cc236d4e6

## Decision for Strike Flame

**Do not import this as the Dust II map.** This asset is a recreation/render of the CS:GO Office map, not Dust II. Strike Flame's current map target remains Dust II.

Potential future use: evaluate it only as a separate Office-map candidate or as a visual reference. Do not merge its geometry into Dust II because the layout, routes, bombsites and sightlines are for a different map.

## Public listing details

- Creator/uploader: Neo_minigan
- Listing title: CS_OFFICE (CS:GO Real Light version)
- Listing-reported geometry: approximately 986.9k triangles and 1.1M vertices
- Listing says the lighting was rendered with Corona Render and the original map was extended.
- Listing displays a downloadable-model action.
- Listing license shown in the public search result: Creative Commons Attribution (CC BY). Credit the uploader if the asset is used, and retain the source/license metadata with the downloaded files.

## Technical risks before any game integration

1. Nearly one million triangles is too heavy to accept unchanged for a mobile FPS map. It would need profiling, mesh decimation/LOD, visibility partitioning, texture atlas review and draw-call reduction.
2. Corona-rendered/baked presentation may not translate into a real-time Godot PBR scene. Verify texture resolution, material count, UVs, lightmaps and whether the download is a render-oriented scene.
3. Verify that the downloaded package actually contains usable geometry and textures, not only a presentation/export variant.
4. Review the license file bundled with the download and the original map/IP provenance before redistributing or shipping it. The Sketchfab listing credits Valve for the original map; a CC BY label on the uploaded model does not by itself establish rights to third-party source-map IP.

## Current status

- Listing reviewed; binary model has **not** been downloaded or committed.
- No model has been added to the game.
- Reconsider only after the actual downloadable archive is provided and inspected.
