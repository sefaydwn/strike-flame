# Asset credits and provenance

This file records third-party assets integrated into the project. An entry is not a release approval: retain source evidence and resolve all underlying intellectual-property rights before shipping.

## Dust II map GLB — release hold

- **Local file:** `assets/production/maps/de_dust2_-_cs_map.glb`
- **Source title in GLB metadata:** `de_dust2 - CS map`
- **Creator recorded in metadata:** vrchris
- **Source page:** https://sketchfab.com/3d-models/de-dust2-cs-map-056008d59eb849a29c0ab6884c0c3d87
- **License recorded in GLB metadata:** CC BY 4.0 — https://creativecommons.org/licenses/by/4.0/
- **Attribution basis:** attribution must identify the model title, creator, source URL and license; identify project modifications where the asset is adapted.
- **Project modifications/integration:** imported as a GLB; normalized by the Dust II production wrapper to the project's 60-unit play-space; static collision is generated from imported meshes; runtime Recast navigation is baked from the imported collision subtree.
- **Evidence file:** `incoming_maps/DUST_II_ASSET_REVIEW.md` records the GLB metadata, embedded texture inventory and file-integrity inspection.

### Rights status: NOT CLEARED FOR RELEASE

The CC BY 4.0 metadata is a license statement for the Sketchfab uploader's contribution; it does not independently establish that the uploader controls or can sublicense rights in the underlying Counter-Strike / Valve map design, names, trade dress or other protected material. The review document explicitly leaves that distribution question open.

Do not treat this asset as cleared for a public or commercial release. Before release, either obtain a documented rights review/permission that covers the underlying content or replace it with a genuinely original, independently authored Dust II-inspired layout and assets. Do not remove this warning based only on the uploader's CC metadata.

## Future entries

For every newly added third-party asset, record its local path, exact source URL, author, license, required attribution, modifications and any limitations. If provenance or redistribution rights cannot be established, keep the asset out of release builds.
