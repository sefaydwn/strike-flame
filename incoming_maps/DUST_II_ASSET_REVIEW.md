# Dust II GLB intake review

## Source and file integrity

- File: `de_dust2_-_cs_map.glb`
- Format: binary glTF 2.0 (`glTF` magic, version 2)
- File size: 1,502,884 bytes
- Source model title: `de_dust2 - CS map`
- Author recorded in GLB metadata: vrchris
- Source: https://sketchfab.com/3d-models/de-dust2-cs-map-056008d59eb849a29c0ab6884c0c3d87
- License recorded in GLB metadata: CC-BY-4.0
- Generator: Sketchfab-12.67.0

The file header and chunk lengths were checked and match the complete file size. The GLB contains its binary payload and embedded PNG images; no external URI dependency was found in the inspected JSON chunk.

## Geometry inventory

- 36 nodes
- 34 meshes / 34 primitives
- 12,408 position vertices
- 9,294 triangles (from primitive index counts)
- 34 materials
- 34 textures and 34 embedded PNG images
- 136 accessors and 37 buffer views
- No cameras or animation tracks

The reported scene-space bounds are X: -2560..1920, Y: -416..192, Z: -1536..3776 (extent 4480 x 608 x 5312). These values are raw imported units, not yet confirmed as metres. Root transforms, orientation, floor height and player scale must be calibrated in Godot before gameplay integration.

## Suitability and work remaining

This is a compact geometry payload for its apparent map footprint, but 34 materials/textures can still produce avoidable draw calls and texture memory on Android. Inspect actual image dimensions and formats in Godot; consolidate materials and resize/compress textures only after checking visual quality.

The model metadata identifies the source and CC BY 4.0 attribution. Preserve the author and source attribution in the shipped credits. The license statement in the model does not independently establish rights to any underlying Counter-Strike / Valve intellectual property; distribution review remains required.

This inspection confirms file integrity and basic GLB structure only. It does not yet confirm Dust II route topology, collision, navigation, bombsite boundaries, spawn safety, or Android frame pacing. A playable wrapper is still required at `res://assets/production/maps/dust_ii.tscn`.
