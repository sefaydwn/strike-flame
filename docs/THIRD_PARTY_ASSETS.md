# Third-party asset acquisition

## Quaternius humanoid character models

The project now includes a small downloader for two real GLB character models. Run it from the repository root:

```sh
sh tools/fetch_cc0_assets.sh
```

It installs the files directly at the canonical paths consumed by `AssetPipeline`:

| Game team | Installed file | Upstream model |
|---|---|---|
| ALPHA | `assets/production/characters/alpha.glb` | Quaternius Ultimate Modular Men Pack — `Swat.glb` |
| BRAVO | `assets/production/characters/bravo.glb` | Quaternius Ultimate Modular Women Pack — `Soldier.glb` |

The upstream model files are hosted in the Quaternius Showcase repository:
- [SWAT model](https://github.com/trebeljahr/quaternius-showcase/blob/main/public/glb/modular_men/Swat.glb)
- [Soldier model](https://github.com/trebeljahr/quaternius-showcase/blob/main/public/glb/modular_women/Soldier.glb)
- [Quaternius pack license manifest](https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md)
- [Quaternius Ultimate Modular Men Pack](https://quaternius.com/packs/ultimatemodularcharacters.html)
- [Quaternius Ultimate Modular Women Pack](https://quaternius.com/packs/ultimatemodularwomen.html)

The showcase's model-specific license manifest identifies both packs as CC0-1.0 and links to their upstream Quaternius pack pages. The manifest says it was checked against Quaternius on 2026-10-10. Re-check the source page and the license text included with any future pack before shipping.

## Important integration status

The installer is committed, but the binary GLB files are not stored in this repository yet. The script must be run in a clone of this repository with network access. After downloading, reopen/reimport the Godot project so the GLB import pipeline runs.

These are stylized, rigged third-party character assets, not realistic AAA tactical operators. They are a first real-asset integration step and must be reviewed in Godot for proportions, team readability, skeleton compatibility, animation retargeting, materials and Android performance before being called final.

No weapon or Dust II environment models are installed by this script. Weapon models require a separate source selection because the available Quaternius gun pack is sci-fi-styled rather than a close match for CS2's real-world weapon silhouettes. Dust II architecture must remain purpose-built around the requested route layout.
