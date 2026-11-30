# STRIKE FLAME — AI Handoff / Project Memory

Last updated: 2026-11-30
Repository: https://github.com/sefaydwn/strike-flame
Active branch: main
Engine: Godot 4.5.1, GDScript, 3D, Android-first
Status: early foundation with integrated mobile input and procedural weapon prototype; NOT a finished game.

## Resume protocol
1. Read this file first, then inspect the live repository tree and recent Actions runs.
2. Read current source files before editing; this file is persistent context, not a substitute for source inspection.
3. Work only in this repository and main branch unless the owner explicitly changes that.
4. Commit actual implementation. Never claim a feature, test, or APK is complete unless verified.
5. On CI failure, inspect the job log, fix the root cause, and verify a new run. Headless success is not Android-device playtest success.

## Product requirements
- Real, polished, playable 3D mobile tactical FPS; not HTML or a UI mockup.
- Android APK delivery. Owner works from Samsung Galaxy S23 Ultra and has no regular PC workflow; GitHub Actions artifacts are important.
- Godot 4 + GDScript. Offline-first; online multiplayer postponed until offline gameplay is solid.
- All game assets must ship locally in the APK; no runtime downloads.
- CS2 / Standoff 2-inspired quality and conventions, but original layouts and original/properly licensed assets only.
- Main menu: clean premium layout, interactive rotatable 3D operator; map/mode selection separate; inventory/market/skins/cases.
- HUD: radar, score, timer, ammo, money, readable action icons and touch controls.
- First-person weapon visibly held in hands; no final cube placeholders.
- Touch: left joystick, right look, fire, jump, crouch, reload, weapon switch, buy. No overlap, blocked movement, or trapped menus.
- Bots and teammates need navigation/combat behavior; death transitions to spectator until round end.
- Maps requested: Dust II, Inferno, Sandyard, Vertigo. Finish one real map before expanding. 2v2 can use one site from a 5v5 map.
- Modes: 5v5 and 2v2.
- Match: MR12, first to 13, side switch after 12, $800 starting cash, pistol rounds each half, buy phase, bomb plant/defuse, economy, spectator and result screens. Never end after one round. Overtime needs explicit rules/tests.
- Performance: Android quality profiles, scalable resolution, efficient geometry/materials and stable frame pacing.

## Communication expectations
- Turkish, direct and concise. Do not ask unnecessary questions.
- Work autonomously and report only real changes.
- Distinguish code/CI verification from actual device gameplay.
- Use relevant connected plugins for repository work and mention plugin check/use in replies.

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
- Godot headless import and main-scene launch passed in runs 46374176939 and 46375095921. The latter includes the mobile HUD and rifle scene.
- Added AI_HANDOFF.md as persistent project memory.
- Added scripts/ui/mobile_controls.gd and scenes/ui/mobile_controls.tscn; integrated into scenes/main.tscn.
- Mobile HUD implements left virtual joystick, right-side camera look, and FIRE/JUMP/RELOAD/CROUCH touch buttons. Buttons feed Input actions; player exposes apply_touch_look().
- Crouch currently has an InputMap action/button only; crouch movement is not implemented.
- Added a procedural first-person rifle prototype at scenes/weapons/rifle_viewmodel.tscn and attached it under the player camera.
- WeaponBase now has magazine/reserve ammo, fire cooldown, reload, hitscan ray query and apply_damage() hit callback. This is prototype geometry/code, not a production-quality imported weapon model or complete weapon feedback system.
- The Android export workflow originally failed because setup-android@v3 requested obsolete sdkmanager package tools. It was changed to use the runner's preinstalled SDK and explicit packages.
- A second APK attempt got past SDK setup, Godot import and template install, but export still failed with generic Android preset configuration errors. Inspection of Godot 4.5 docs showed the required NDK r28b (28.1.13356709) and CMake 3.10.2.4988404 were not installed. The latest workflow change now adds both; verify its new run before making any APK claim.
- No verified APK artifact yet.
- Existing match director remains a scaffold, not production MR12. It needs complete halftime, economy/loss bonuses, bomb win conditions, overtime, spectator and tests.
- Current arena remains a basic test space. No final maps, operator assets, or production art/audio have been added.

## Immediate queue
1. Check latest Godot validation after the rifle viewmodel changes; fix any parser/runtime errors.
2. Verify the newest Android workflow after NDK/CMake install; inspect logs and confirm APK artifact upload.
3. Add weapon firing animation, muzzle flash, recoil, ammo HUD and hit-marker feedback; replace prototype geometry with licensed/original model when available.
4. Implement crouch, weapon switching, buy control and spectator state.
5. Refactor/test full MR12 lifecycle, side mapping, economy, bomb, spectator and overtime.
6. Build one complete tactical map with clear geometry, materials, collision, lighting and navigation.
7. Add bot navigation/combat/team behavior.
8. Build premium menu, map/mode selection, inventory/market and full HUD.
9. Add asset provenance, then optimize and test on S23 Ultra.

## Asset policy
Record every third-party asset's source URL, author, license, attribution requirement and local path in docs/ASSET_CREDITS.md. Prefer original, CC0 or permissive assets. Never include unclear-rights assets. Greybox is temporary internal prototype only.

## Playable milestone gate
Do not call a milestone playable until Godot import/parse and main-scene launch pass; Android APK exports and installs; touch movement/look/jump/fire work on device; collision, weapon viewmodel, hit feedback and round lifecycle work; and an actual device playtest confirms rendering and controls.


## CI note — 2026-11-30 latest
- Godot 4.5.1 documentation confirms Android export requires Platform-Tools, Build-Tools 35, Platform 35, CMake 3.10.2.4988404 and NDK 28.1.13356709. The workflow now requests these explicit packages.
- One intermediate workflow revision failed because a shell line-continuation backslash was escaped twice and sdkmanager interpreted a literal backslash as a package name. The current workflow revision replaces that command with a single-line sdkmanager invocation.
- Current validation run: 46375219639 (in progress at last check).
- Current Android export run: 46375219635 (in progress at last check). Verify completion and inspect artifact list before reporting APK status.
