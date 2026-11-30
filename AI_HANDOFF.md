# STRIKE FLAME — AI Handoff / Project Memory

Last updated: 2026-11-30
Repository: https://github.com/sefaydwn/strike-flame
Active branch: main
Engine: Godot 4.5.1, GDScript, 3D, Android-first
Project status: early foundation; NOT a finished game.

## How to resume
1. Read this file first.
2. Inspect the current repository tree and latest GitHub Actions runs before changing code.
3. Read the scripts/scenes relevant to the next task; this file is a guide, not a substitute for checking current code.
4. Work only in this repository and the main branch unless the owner explicitly changes that instruction.
5. Commit real changes. Do not claim a feature is complete until code, scene integration, and CI validation support that claim.
6. If a workflow fails, inspect its job logs, fix the root cause, and rerun/trigger it. A successful headless scene launch does not prove Android export or real-device playability.

## Product vision and non-negotiable requirements
- A genuine, playable, polished 3D mobile tactical FPS; not an HTML game, UI mockup, or text-only prototype.
- Android APK is the delivery target. The owner develops from a Samsung Galaxy S23 Ultra and has no regular PC workflow; GitHub Actions artifacts must provide APK builds.
- Use Godot 4 + GDScript. Keep the project modular and offline-first. Online multiplayer is explicitly postponed until offline gameplay is solid.
- All required game assets should ship locally in the APK. No runtime asset downloads.
- Visual target: premium tactical-FPS presentation inspired by CS2 / Standoff 2 conventions, but use original or properly licensed assets and original map layouts; do not copy proprietary game assets.
- Main menu: restrained, polished, interactive 3D operator presentation; map/mode selection on a separate screen; inventory/market/skins/cases.
- In-match HUD: radar, score, timer, ammo, money, clear touch controls with recognizable icons.
- Player must see a proper first-person weapon model in hands; no cube placeholder characters/weapons in final.
- Responsive left joystick, right look region, fire, jump, crouch, reload, weapon switch and buy controls. Controls must not overlap or block movement/menu exit.
- Bots and teammates need navigation and meaningful combat behavior. Death must lead to spectator mode until round end; no stuck dead player.
- Maps requested: Dust II, Inferno, Sandyard, Vertigo. First complete one high-quality tactical map, then adapt and build the others. 2v2 mode can restrict 5v5 maps to one site.
- Modes: 5v5 and 2v2.
- Match rules: CS-like MR12, first to 13 rounds, side switch after 12 rounds, $800 starting economy, pistol rounds at the start of each half, buy phase before live round, round result and match result screens, bomb plant/defuse, economy, spectator/death handling. Never return to home after one round. Overtime must be designed and tested separately.
- Performance: Android device profiles, scalable resolution/quality, efficient geometry/materials, stable frame pacing.

## Owner communication preferences
- Turkish, direct and concise. Avoid unnecessary confirmation questions.
- Make progress autonomously and report only work actually performed.
- Do not say “done”, “tested”, “APK ready”, or “professional assets included” unless verified.
- Explicitly distinguish headless CI success from actual Android device gameplay verification.
- User asks that useful connected plugins be checked/used where relevant and that the response mention plugin check/use. Use GitHub integration for repository work.

## Repository architecture (current and intended)
- `scenes/`: entry point, player, maps, UI, weapons.
- `scripts/player/`: movement, camera, health.
- `scripts/weapons/`: weapon data, firing, reload, recoil, viewmodel.
- `scripts/gameplay/`: match director, round state, bomb, economy, spectator.
- `scripts/ai/`: navigation, perception, combat, team tactics.
- `scripts/ui/`: menu, HUD, touch controls, radar, shop.
- `assets/`: original/licensed models, materials, textures, audio, animations.
- `.github/workflows/`: headless validation and Android APK export.

## Verified baseline at handoff
- Repository exists and default branch is main.
- Godot project and test arena exist.
- Godot headless import + main-scene launch passed in Actions run 46374176939.
- Android APK workflow run 46374223318 FAILED before Godot export. Root cause from job log: android-actions/setup-android@v3 called sdkmanager with obsolete package name `tools`; sdkmanager returned “Failed to find package 'tools'”.
- No APK artifact has been verified or produced yet.
- The repository currently has basic FPS controller, simple weapon base, initial match director, debug crosshair HUD, test arena and Android export preset. These are foundations, not complete features.
- Existing match director is incomplete: it needs a full round lifecycle, side/team mapping, round-end delay, half-time logic, economy/loss bonuses, bomb win conditions, overtime, and test coverage. Do not assume it is production-ready.
- Existing player controller currently reads keyboard InputMap and mouse/touch drag for looking, but there is no integrated, verified mobile joystick/button HUD yet.

## Immediate work queue
1. Fix Android workflow by removing the broken setup-android action invocation that requests deprecated sdkmanager package `tools`. Use the Android SDK preinstalled on GitHub-hosted Ubuntu runners (`/usr/local/lib/android/sdk`) and install only explicit packages needed for export. Verify workflow result.
2. Add and integrate mobile touch controls; validate GDScript and scene launch in CI.
3. Add a proper visible first-person weapon viewmodel and fire/reload feedback.
4. Refactor match director into a tested MR12 state machine.
5. Build the first real playable map with clear geometry, collision, materials, lighting and navigation; then expand to the other maps.
6. Add bot navigation/combat/team behavior and spectator flow.
7. Build polished menu, map/mode selection, inventory/market and HUD.
8. Add licensed asset provenance and optimize Android rendering.
9. Verify Android APK artifact; then owner must test on the S23 Ultra and report device-specific issues.

## Asset policy
Every third-party asset must have a recorded source URL, author, license, attribution requirement, and local path in `docs/ASSET_CREDITS.md`. Prefer original assets or CC0 / permissive assets. Do not commit assets with unclear rights. Placeholder geometry is permitted only for internal prototype stages and must be clearly labeled.

## Current release gate
Do not call a milestone “playable” until all are true:
- Godot import/parse passes.
- Main gameplay scene launches without runtime errors.
- Player can move, look, jump and fire using touch on Android.
- Collision, weapon viewmodel, hit feedback and round lifecycle work.
- Android debug APK exports and installs.
- Actual device playtest confirms controls and rendering.
