# STRIKE FLAME — AI Handoff / Project Memory

Last updated: 2026-11-30
Repository: https://github.com/sefaydwn/strike-flame
Active branch: main
Engine: Godot 4.5.1, GDScript, 3D, Android-first
Status: early playable-foundation work; NOT a finished game.

## Resume protocol
1. Read this file first, then inspect the live repository tree and recent Actions runs.
2. Read the current versions of the scripts/scenes being changed. This file is persistent context, not a replacement for source inspection.
3. Work only in this repository and the main branch unless the owner explicitly changes that.
4. Commit actual implementation. Never claim a feature, test, or APK is complete unless verified.
5. On CI failure, inspect the job log, fix the root cause, and verify a new run. Headless success is not Android-device playtest success.

## Product requirements
- Real, polished, playable 3D mobile tactical FPS; not HTML, not a UI mockup.
- Android APK delivery. Owner works from a Samsung Galaxy S23 Ultra and has no regular PC workflow, so GitHub Actions artifacts are important.
- Godot 4 + GDScript. Offline-first; online multiplayer is postponed until offline play is solid.
- All game assets must ship locally in the APK; no runtime downloads.
- CS2 / Standoff 2-inspired quality and conventions, but original layouts and original or properly licensed assets only.
- Main menu: clean premium layout, interactive rotatable 3D operator; map/mode selection separate; inventory/market/skins/cases.
- HUD: radar, score, timer, ammo, money, readable action icons and touch controls.
- First-person gun model visibly held in hands; no final cube placeholders.
- Touch: left joystick, right look area, fire, jump, crouch, reload, weapon switch, buy. No overlap, blocked movement, or trapped menus.
- Bot navigation, combat and teammate behavior; death transitions to spectator until round end.
- Maps requested: Dust II, Inferno, Sandyard, Vertigo. Finish one real map before expanding. 2v2 can use one bomb site from a 5v5 map.
- Modes: 5v5 and 2v2.
- Match: CS-style MR12, first to 13, side switch after 12, $800 starting cash, pistol rounds at each half start, buy phase, bomb plant/defuse, economy, spectator and result screens. Never end match after one round. Overtime needs explicit rules and tests.
- Performance: Android quality profiles, scalable resolution, efficient geometry/materials and stable frame pacing.

## Communication expectations
- Turkish, direct and concise. Do not ask unnecessary questions.
- Work autonomously and report only real changes.
- Distinguish code/CI verification from actual device gameplay.
- Use relevant connected plugins for repository work and mention plugin check/use in the reply.

## Architecture
- scenes/: entry, player, maps, UI, weapons.
- scripts/player/: movement, camera, health.
- scripts/weapons/: weapon data, fire, reload, recoil, viewmodel.
- scripts/gameplay/: match director, round state, bomb, economy, spectator.
- scripts/ai/: navigation, perception, combat, team tactics.
- scripts/ui/: menu, HUD, touch controls, radar, shop.
- assets/: original/licensed models, materials, textures, audio, animations.
- .github/workflows/: Godot validation and Android APK export.

## Verified baseline and recent work
- Default branch: main.
- Initial Godot headless import + main-scene launch passed in Actions run 46374176939.
- Initial Android workflow run 46374223318 failed before Godot export. Log root cause: setup-android@v3 invoked obsolete sdkmanager package tools, which is no longer published.
- Added this file to preserve project memory.
- Added scripts/ui/mobile_controls.gd and scenes/ui/mobile_controls.tscn; integrated the overlay into scenes/main.tscn.
- Mobile HUD currently implements a left virtual joystick, right-side camera look, and drawn FIRE/JUMP/RELOAD/CROUCH touch buttons. It feeds Input actions; the player exposes apply_touch_look().
- Added crouch InputMap action. Crouch currently has a button/action only; actual crouch movement is not implemented yet.
- Important: mobile controls are newly added and not yet validated on a physical Android device. CI validation is currently running after these changes.
- Android workflow has been changed to use the runner's preinstalled SDK and explicit packages. Its corrected run is queued; do not claim APK export until an artifact exists.
- Existing weapon base is minimal; no production first-person weapon viewmodel/fire/reload system yet.
- Existing match director is a scaffold, not a production MR12 implementation. It still needs complete half-time, economy, bomb, overtime, spectator and test logic.
- Current arena is a basic test space, not a final map. No production 3D map/character/weapon assets are included yet.

## Immediate queue
1. Confirm latest Godot validation and fix any parser/runtime issues in the mobile controls.
2. Fix Android SDK workflow and verify the APK artifact is actually uploaded.
3. Implement weapon viewmodel, firing/reload, ammo, recoil and hit feedback.
4. Refactor/test MR12 match lifecycle, team sides, economy, bomb outcomes, spectator and overtime.
5. Build one complete tactical map with coherent geometry, materials, collision, lighting and navigation.
6. Add bot navigation/combat/team behavior.
7. Build premium menu, map/mode selection, inventory/market and complete HUD.
8. Add original/licensed assets and an asset-credit ledger.
9. Optimize and verify on the S23 Ultra; collect owner playtest feedback.

## Asset policy
Record each third-party asset's source URL, author, license, attribution requirement and local path in docs/ASSET_CREDITS.md. Prefer original, CC0 or permissively licensed assets. Never include assets with unclear rights. Greybox is allowed only as an explicitly temporary internal prototype.

## Playable milestone gate
Do not label a milestone playable until Godot import/parse and main-scene launch pass; Android APK exports and installs; touch movement/look/jump/fire work on device; collision, weapon viewmodel, hit feedback and round lifecycle work; and an actual device playtest confirms rendering and controls.
