# STRIKE FLAME

A native 3D tactical first-person shooter for Android, built with Godot 4 and GDScript.

## Project principles
- Native 3D gameplay; no HTML game and no Java/LibGDX runtime.
- Offline-first development. Online multiplayer is intentionally out of scope for the first playable milestone.
- All shipped gameplay assets are bundled locally; no runtime asset downloads.
- Original or properly licensed assets only. Counter-Strike is a gameplay/style reference, not an asset source.
- A successful CI build is not treated as proof of good gameplay; device playtesting remains mandatory.

## Current milestone
**Foundation:** project structure, input/gameplay architecture, automated Godot validation, and Android export pipeline.

## Planned systems
- Touch-first FPS controller, camera/look, weapon handling and combat feedback.
- MR12 match flow, economy, buy phase, bomb objectives, round transitions and spectator state.
- 5v5 and 2v2 bot matches.
- Four original tactical maps: Dust II-inspired, Inferno-inspired, Sandyard and Vertigo-inspired layouts.
- Main menu, map/mode selection, HUD, inventory and cosmetic systems.

## Development
Open this folder with Godot 4.5.1 or a compatible Godot 4.x release. The CI workflow validates project import and scripts. Android export requires matching Godot export templates and Android SDK tooling.

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/ASSET_POLICY.md](docs/ASSET_POLICY.md).
