# STRIKE FLAME — AI Handoff / Project Memory

Last updated: 2026-12-17
Repository: https://github.com/sefaydwn/strike-flame
Active branch: main
Engine: Godot 4.5.1, GDScript, 3D, Android-first
Status: early foundation with integrated mobile input and procedural weapon prototype; NOT a finished game.



## Current status snapshot — 2026-12-17
- Current branch: `main`; latest crossfire code commit: `946ec187500d8996038d8d07a6111adde5d3c55`; latest regression/test-fixture commit: `e76a454bfddd6285ed4c6ef0b2fe595d9e481a54`.
- Latest Godot 4.5.1 CI run **50061315534** passed import/parse, match/AI regression, map/pause regression and headless main-scene launch.
- The latest AI correction ends last-seen pursuit at the memory timeout and disengages from a hidden opponent instead of steering toward that opponent's live position through cover.
- Dust II currently loads an imported GLB with 34 visible/collision/textured mesh surfaces and a 365-polygon Recast bake in CI. Treat this as a playable integration baseline, not a final map quality sign-off.
- Asset provenance warning: the GLB metadata records Sketchfab creator `vrchris` and CC BY 4.0, but rights to the underlying Counter-Strike / Valve IP remain unresolved. Do not claim release clearance; see `docs/ASSET_CREDITS.md`.
- CI is not Android-device acceptance. No APK build was triggered in this work session; the Android workflow remains intentionally manual.
- Current high-priority queue: Android build/install, physical gameplay and performance tests; original/licensed Dust II and remaining production maps; rigged character and weapon art/animations; deeper coordinated utility and crossfire playtesting; audio/VFX/accessibility and final optimization.

## Progress update — 2026-12-18 (responsive mobile buy market)
- The in-match weapon market now derives a density scale from the usable safe-area viewport instead of relying on fixed desktop-sized typography and button heights.
- Compact landscape layouts enforce a readable minimum density; large displays cap scaling to prevent oversized controls. Weapon buttons, category headings, grid spacing and panel padding scale together.
- The weapon grid expands to three columns on wide landscape displays while retaining two columns on phone-sized widths, reducing unnecessary vertical scrolling without squeezing phone layouts.
- Added regression assertions for compact 720×320, reference 1280×720 and large 1920×1080 safe-area sizes.
- Code and regression-test commits: `f151fee` and `48e3b41`. Source was fetched after the edits and the responsive helper, scaled button sizing and grid breakpoints were confirmed present.
- Godot CI has not yet run against these latest commits. No APK was rebuilt; Android device acceptance and visual confirmation on the S23 Ultra remain pending.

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



## Progress update — 2026-12-16 (navigation-aware bot cover)
- `scripts/ai/bot_controller.gd` now searches for nearby static cover during low-health, low-ammo and reload states. It evaluates 36 local candidate directions across three radii, snaps candidates to the active navigation map, validates a reachable path, rejects positions too close to enemies and adds a teammate-crowding penalty.
- Cover validation raycasts two body heights to the enemy and accepts only static/animatable world geometry as an occluder. Smoke and other combatants are not misclassified as physical cover.
- Bots move to the selected cover point, hold for 2.25 seconds, then disengage and return to normal tactical-objective logic. They do not yet use a peek/fire cadence from behind cover; that remains a follow-up.
- Added regression coverage for real static-wall cover vs exposed angles, cover selection on the live Dust II Recast navmesh, and hold/exit cooldown behavior.
- Validation passed on GitHub Actions run **49838045593** (#581): import/parse, match/AI tests, map/pause tests and headless main-scene launch.
- Commits: `ffc35b2` (cover behavior), `2ab0124` (initial regression), `d23880f` (strict typing), `1ec3915` (live navmesh cover selection test).
- Remaining quality gate: tune trigger frequency, hold time and navigation overhead from real Android gameplay. Add deliberate peeking/crossfire tactics only after device profiling. No APK was built during this iteration.



## Progress update — 2026-12-17 (bot cover peek-and-fire)
- BotController now attempts a short peek after taking cover. It samples both lateral edges at 1.35/1.8/2.25 m, snaps each candidate to the active navmesh, requires a short route and validates that a smoke-free physics ray from the candidate reaches the threat.
- At the peek position the bot faces the current target and calls its normal weapon-fire path; existing range, magazine, reload, burst, spread and damage handling are reused. It returns to cover after 0.7 s and applies a 2 s cooldown. If the target becomes invalid, it aborts the peek.
- Regression tests verify that static cover blocks line of sight/fire and an exposed edge restores line of sight. Existing static-cover, reachable-navmesh and cover-state tests still run.
- CI first caught a strict type inference error in the peek candidate loop and then an old lifecycle test that assumed immediate cover exit. Both were corrected; final run **50050803260** (#591) passed all steps: import/parse, match/AI regression, map/pause regression, and headless main-scene launch.
- Implementation/test commits: `5fe9dfc`, `2c65f4e`, `071f59d`, `1322e39`, `c2c33c6`.
- Remaining: validate firing cadence and peek visibility in a live match, tune side distances for Dust II geometry, add crouch/stand and counter-strafe animations, and profile AI/nav query cost on Android. No APK was built.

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
- Crouch is implemented with a shorter capsule, lowered camera, and reduced movement speed. Standing back up now performs a standing-capsule overlap query and refuses to expand when a ceiling/obstacle blocks headroom.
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


## Progress update — 2026-11-30 (MR12 + weapon + HUD)
- Replaced the previous simplistic round counter with a team-identity MR12 director: 12-round halftime side swap, first-to-13 regulation win, 12-12 overtime trigger, repeated 6-round overtime sets, 3-round side changes, 4-round/2-round-lead OT win condition, $10,000 OT economy, kill and plant rewards, and escalating loss bonuses.
- Added a regression test at tests/match_director_smoke.gd. It simulates a 12-12 regulation draw, checks buy-phase spending, enters overtime, and verifies a 4-0 overtime match win.
- Godot validation run 46375687242 passed all three steps: import/parse, MR12/overtime regression test, and headless main-scene launch.
- Added actual crouch speed/capsule/camera-height behavior and player health/death signals.
- Added procedural weapon recoil, reload movement, muzzle flash, hitscan target-parent damage resolution, and HUD hit-marker notification.
- Added HUD scene integration, ammo readout and hit marker. This is still an early HUD pass, not the final visual design.
- Android export failure root cause was still opaque in the default output. Workflow now creates a temporary Android debug keystore and supplies the documented GODOT_ANDROID_KEYSTORE_DEBUG_* environment overrides. Run 46375651009 was in progress at last check; wait for actual export and artifact upload.
- Important test boundary: regression coverage verifies match score/phase/economy transitions only. It does not yet cover bomb planting/defusing, team elimination, spectator, AI, map navmesh, or device touch input.
- Important gameplay boundary: weapon is still a procedural prototype, no original imported production weapon model/hand rig/animations or audio pack yet. The game world is still a test arena, not a completed map.


## Progress update — HUD integration and Android export diagnosis
- HUD now includes a centered team score, buy/live phase timer, player health, ammo readout, crosshair and short hit-confirmation marker. The match director is exposed through a scene group for HUD binding.
- Godot validation run 46375840455 passed after the HUD and match signal integration.
- Android workflow root cause was identified from verbose logs: the runner's Godot version reads `~/.config/godot/editor_settings-4.5.tres`, but the workflow had written `editor_settings-4.tres`. SDK/JDK paths were therefore not being loaded by Godot. Workflow corrected to write the versioned settings filename.
- Temporary debug keystore generation is now non-interactive and the documented GODOT_ANDROID_KEYSTORE_DEBUG_* environment variables are passed to export.
- New Android run 46375882987 is verifying the corrected settings path. Do not report APK success until artifact upload is confirmed.
- Match regression suite was strengthened to assert the halftime side swap, OT side swap, 12-12 overtime trigger, 4-0 OT win and 13-0 regulation win. Latest validation run 46375896711 is queued at last check.


## Progress update — bomb objective and round transition refactor
- MatchDirector now models both stable teams (ALPHA/BRAVO) independently from attacker/defender sides.
- Added bomb plant validation (only attacking team, only during live play), fuse countdown/detonation, defender defuse with/without kit timing, cancel-defuse, and bomb outcome signals.
- Added team alive counters and elimination resolution. If all attackers are eliminated after planting, the bomb can still win by detonation; if the defending team is eliminated, attackers win.
- Round transitions were changed from nested async coroutines to timer-signal scheduling. This avoids unawaited-coroutine lifecycle problems when bomb/elim events resolve rounds from _process.
- Regression suite now covers 12-12 overtime, OT side swap and 4-0 set win, regulation first-to-13, bomb defuse and elimination round reset. The latest test revision is queued/running; verify its CI result.
- Android export diagnostic: after correcting the settings filename, verbose output loaded editor_settings-4.5.tres but export still failed with a blank configuration error. Godot issue reports and the 4.5.1 workaround identify ETC2/ASTC texture import as a required Android export setting. project.godot now sets textures/vram_compression/import_etc2_astc=true. Run 46376048005 is testing this fix; confirm APK artifact before reporting success.


## Build milestone — first APK artifact generated
- Android workflow run 46376048005 completed successfully after enabling ETC2/ASTC import and writing SDK paths to the Godot 4.5.1 settings file.
- Uploaded artifact: StrikeFlame-Android-debug, 27,390,072 bytes (~26.1 MiB), artifact ID 15356163222, SHA-256 751aede1268700305f8103dfe238277540b60068f461a79cb511380d983009b3. Artifact expires 2026-12-14.
- This confirms an APK export and artifact upload, not installation or playability on a physical Android device.
- A newer Android workflow run 46376149763 was building the subsequent event-driven bomb/round-transition code at last check. Verify it and prefer its artifact if successful.
- Godot regression workflow run 46376175228 passed import/parse, full match smoke tests, and headless main-scene launch for the event-driven round system.


## Current verified Android build
- Newer APK workflow run 46376149763 completed successfully using the event-driven round-transition code and Android ETC2/ASTC setting.
- Current artifact: StrikeFlame-Android-debug, artifact ID 15356901260, size 27,390,327 bytes (~26.1 MiB), SHA-256 cc8ba58badaf5f06b165fca8f3161c0c1c1f47c36dd7d01eb3718de4aa1a5616. Artifact expires 2026-12-14.
- This is the preferred APK artifact over the earlier 46376048005 build.
- Latest validation run 46376208381 passed project import, MR12/bomb/defuse/elimination regression suite and headless main scene launch.
- Physical Android installation and gameplay remain unverified; request owner device playtest before claiming the game is playable.


## CI policy update — manual APK builds
- Android APK workflow `.github/workflows/android-apk.yml` now uses only `workflow_dispatch`; automatic `push` builds were removed to avoid consuming GitHub Actions minutes on every code commit.
- To create an APK intentionally: GitHub repository → Actions → Android debug APK → Run workflow.
- This change does not disable the separate lightweight Godot validation workflow; it only makes Android APK export manual.


## Progress update — bot round lifecycle — 2026-11-30
- Fixed the bot roster lifecycle in scripts/ai/bot_roster.gd.
- BotRoster now connects to MatchDirector.round_started and rebuilds the configured ALPHA/BRAVO bot counts at every round start. Previously eliminated bots were freed permanently and later rounds could have incomplete teams.
- Roster counts continue to respect players_per_team (one local ALPHA player is assumed): 2v2 creates one ALPHA bot and two BRAVO bots; 5v5 creates four ALPHA bots and five BRAVO bots, subject to configured spawn-point capacity.
- Previous bots are queued for deletion before the next roster is spawned; spawning waits for a physics frame so NavigationServer can process the new round state.
- Commit: d309fee36aff25d8af8e21b928d35157c3655b2e.
- Validation run 46376918178 was started for this commit. At handoff time it was still in progress; inspect its final result before treating the roster change as validated.
- Remaining AI limitations: procedural character geometry is still placeholder-quality; navigation uses a simple test region rather than map-baked navigation; bots currently pursue nearest visible opponents and do not yet execute tactical bomb-site roles, cover usage or coordinated team tactics.


## Progress update — landscape startup and main menu — 2026-11-30
- Fixed Android orientation: project.godot now sets window/handheld/orientation=0 (landscape) instead of portrait.
- Added a dedicated startup menu scene at scenes/ui/main_menu.tscn with scripts/ui/main_menu.gd. The menu shows STRIKE FLAME branding, 5v5/2v2 mode selection, map selection (Dust II, Inferno, Sandyard, Vertigo), and a Maça Gir button.
- Changed project.godot application/run/main_scene to the menu scene so the app no longer drops directly into gameplay.
- Moved the previous gameplay scene structure into scenes/game.tscn. The menu launches this scene when Maça Gir is pressed. The old scenes/main.tscn remains in the repository but is no longer the startup scene.
- The selected mode/map are stored as SceneTree metadata before loading gameplay. The current gameplay scene still needs to consume these selections and load distinct map layouts; selectors are currently menu UI and do not yet switch to completed map implementations.
- Corrected scenes/game.tscn load_steps declaration.
- Commits: 7958cebb (game scene), 61e14813 (menu script), e734486c (menu scene), 8f551c29 (startup scene + landscape orientation), 3fdac416 (game scene resource count).
- Validation run 46377362855 was still in progress at handoff update; inspect final result before claiming the full startup path passes CI.
- Device caveat: landscape behavior is configured in project settings but still needs confirmation on the user's Android device. APK workflow remains manual-only; do not build APK until deliberate test request/release checkpoint.


## Product north star and visual reference — 2026-11-30
- Owner reconfirmed the full target: premium native 3D Android tactical FPS, with quality and clarity inspired by CS2/Standoff 2 conventions but original/licensed assets and original layouts. Do not drift into a text-only menu, flat mockup, primitive placeholder art as final content, or HTML implementation.
- Non-negotiable scope: landscape startup; polished main menu with interactive 3D operator; separate map/mode selection; 5v5 and 2v2; Dust II, Inferno, Sandyard and Vertigo; visible first-person weapon/hands and animations; PBR maps/props; readable mobile HUD and touch controls; bots with tactical navigation; MR12/economy/bomb/spectator/overtime; inventory/market/skins; offline-first, online later; Android performance scaling.
- Read `docs/VISUAL_DIRECTION.md` before any visual/UI/map/asset work. It captures the generated concept board shown in the conversation: cinematic dark hangar menu, teal/cyan highlights with restrained amber, realistic operator, bright readable desert/stone gameplay, visible rifle and separated touch HUD, and an aerial tactical map with A/B sites.
- The concept image was generated and shown in the conversation, but a binary upload route to GitHub was not available through the connected GitHub actions in this session. Do not claim the JPG/PNG itself is committed. The visual direction is preserved in the repository document; place the image at `assets/reference/strike_flame_concept.jpg` when a supported binary upload route is available.
- Code change: `scripts/gameplay/match_director.gd` now reads `selected_game_mode` from SceneTree metadata during `_ready()` and sets `players_per_team` to 2 for 2v2 or 5 for 5v5 before the first round starts. This makes the menu mode choice affect initial match team sizing and BotRoster counts. It does not yet make the selected map load a distinct completed map.
- Commit for mode integration: 1348d58968300da5db318f58d31f7198148bf597. Await validation workflow; do not claim CI success until checked.
- Immediate next priorities: verify mode integration in CI; make selected map choose a real map scene (build one production-quality map before the other three); make HUD display current mode/map; replace procedural character/weapon placeholders with licensed/original production assets; continue bot navigation and objective tactics. Do not trigger Android APK builds automatically; manual workflow remains reserved for deliberate device-test checkpoints.


## Follow-up implementation — selected mode and HUD context — 2026-11-30
- MatchDirector now consumes the menu's selected mode at startup: 2v2 sets two players per team; 5v5 sets five. This is applied before the initial round signal so the deferred BotRoster reads the correct team size.
- Added a smoke regression check that creates a 2v2 MatchDirector and asserts both teams have two alive slots, then resets the SceneTree mode metadata to 5v5 for the existing match lifecycle tests.
- HUD now displays the selected mode and map in its upper-left context line. This is a context label only: the selected map is not yet loading its own geometry; do not imply that Dust II/Inferno/Sandyard/Vertigo are implemented by this label.
- Commits: mode integration 1348d589; HUD context 8619f7f9; mode regression test e6bb5ba3. Validation workflows triggered by these pushes; inspect final run results before reporting success.
- Visual target and UI/3D acceptance contract: docs/VISUAL_DIRECTION.md. Generated concept collage is visible in the conversation, but its binary file is not committed because the connected GitHub actions do not provide a binary upload-from-generated-file operation. Do not claim otherwise.


## Map selection and first multi-layout blockout — 2026-11-30
- Added `scripts/maps/tactical_map.gd` and `scenes/maps/tactical_map.tscn`; `scenes/game.tscn` now instantiates this map scene instead of the former empty square test arena.
- The map scene reads `SceneTree.selected_map` and selects distinct layout blockouts for Dust II-inspired, Inferno-inspired, Sandyard and Vertigo-inspired themes. It creates perimeter walls, lane partitions, cover, A/B visual site markers, a sky environment and directional sunlight.
- The geometry is intentionally a navigable-layout blockout made from generated box meshes/colliders. It is NOT final map art, not a faithful recreation of proprietary map layouts, and not a completed bomb-site system. Replace the blockout with detailed modular architecture, authored materials/decals/props, tested collision and baked navigation before calling any map complete.
- Player starts at the center lane; bot spawn coordinates remain from the previous test arena and need per-map spawn definitions. The current flat navigation polygon does not understand walls/cover; bot pathing can still run into geometry. Next map task must bake navigation per layout and bind team spawn points to the selected map.
- Fixed the 2v2 regression test to set metadata on the SceneTree (the same object read by MatchDirector), not on the root Viewport node.
- Commits: map script 8eb6316e; map scene 2ae1149f; game scene integration 4fd27a4f; SceneTree metadata test fix 1c221acd.
- Latest Godot validation runs triggered by these commits: 46382416562, 46382402151, 46382385175 and 4638... for the metadata test fix. At last inspection earlier runs were still marked in progress; check Actions before claiming validation passed. The connected log fetch returned NOT_FOUND for an in-progress job, so no successful test result is claimed here.

- Spawn correction: the local player start is now at `(0, 0, -20)`, a clear lane that avoids the wall/divider footprints in all four current blockout variants. The earlier `(0, 0, 5)` start intersected some central partitions.
- Godot validation run 46382455088 completed successfully after the SceneTree metadata test fix; this run includes the selectable map scene and 2v2 mode test. Later spawn-only changes were pushed in 3cc6cd9d and 3356110c; verify the newest run 46382553689 before claiming the latest spawn commit has passed.


## Map-aware bot staging — 2026-11-30
- TacticalMap now joins the `tactical_map` group and exposes `get_team_spawn_points(team, count)` with separate staging coordinates for Dust II, Inferno, Sandyard and Vertigo blockouts.
- BotRoster resolves the selected TacticalMap and requests the required team spawn positions instead of blindly using the old shared test-arena coordinates. The old exported arrays remain as a fallback if a map node is unavailable.
- This corrects bot spawn placement only. It does NOT solve obstacle-aware pathfinding: NavigationRegion3D still uses a flat rectangular polygon, so agents can still plan through walls. Per-map baked navigation is the next AI task.
- Player start remains at the shared clear lane `(0, 0, -20)`; it is clear of the current four blockout wall footprints but should become map-owned spawn data when team-side selection is implemented.
- Android APK workflow remains `workflow_dispatch` only. The connected GitHub toolset has no workflow-dispatch action, so do not claim an APK build was started. Owner can start it via Actions → Android debug APK → Run workflow.

## Map-aware navigation grid — 2026-11-30
- Replaced the single full-square navigation polygon with a map-aware tiled navigation mesh in `scripts/ai/navigation_setup.gd`.
- `TacticalMap.get_navigation_obstacles()` now exposes wall, building, bridge and cover footprints for the selected Dust II / Inferno / Sandyard / Vertigo blockout.
- The navigation setup builds 2 m walkable tiles and excludes tiles intersecting obstacle footprints expanded by 0.72 m for agent clearance. This gives bots a route graph that avoids the major static obstacles instead of planning straight through the walls.
- Commits: `f1850e96` (map obstacle data), `678b2b78` (navigation grid).
- Important limitation: this is a coarse, flat, procedural navigation grid, not a baked production navmesh. Vertigo's raised bridge/vertical traversal and fine-grained collision edges still need dedicated navigation authoring. Confirm NavigationServer connectivity and bot movement in headless/device tests before calling it validated.
- Android APK run `46383154849` (manual workflow_dispatch, run #48) was observed in progress at 2026-11-30 08:36 UTC. It was started from commit `340dc3bc`, before the navigation changes. Check its final conclusion/artifact separately; it will not contain these later navigation commits.

## User playtest correction — 2026-11-30
- User reported that the main-menu UI did not match the requested Standoff 2-style presentation and the Play button did not enter a match.
- Root cause found in `scenes/game.tscn`: the scene had no explicit root node and, more importantly, the `MatchDirector` script was declared as an external resource but never attached to a node. Thus the match state machine was never created and the bot roster could not find its director. This was not caught because the previous CI only launched the menu scene and never instantiated the game scene.
- Fixed by adding a `Game` Node3D root and a `MatchDirector` node with the declared script.
- Reworked `scripts/ui/main_menu.gd` toward a premium tactical shooter layout: sidebar navigation, top profile/currency strip, hero panel, mode/map selectors and prominent play action. This is an original UI inspired by genre conventions, not a pixel-perfect copy or use of Standoff 2 assets. The hero currently has a labelled operator-preview panel; a real 3D operator preview remains to be implemented.
- Added `1v1 Düello` mode. MatchDirector accepts 1 player per team; roster logic therefore produces one enemy bot and no friendly bot, with local player as ALPHA.
- Commits: `52035b13` (1v1 sizing), `163b2730` (game root), `4021c6cc` (menu redesign), `48dfece9` (1v1/game scene test), latest scene integration commit recorded in Actions.
- Validation now must instantiate `res://scenes/game.tscn` and assert MatchDirector exists, 1v1 mode enters BUY_PHASE, and exactly one BRAVO bot is spawned. Menu-only launch is insufficient.


## Match entry failure investigation — 2026-11-30

- Owner reported the Android app still showed “Oyun sahnesi açılamadı” after pressing the menu play button.
- Root cause found in `scripts/maps/tactical_map.gd`: two methods had the same name, `get_team_spawn_points(team, count)`. GDScript cannot parse duplicate function definitions, so the game scene's map script could fail to load and prevent the transition.
- Removed the newly inserted duplicate while preserving the existing map-specific spawn method.
- Hardened `scripts/ui/main_menu.gd`: it now preloads the game PackedScene before attempting the scene change and writes a specific load/transition error to the Godot debugger.
- Added a headless regression test that calls the menu's actual `_start_match()` path, waits for scene transition, checks the loaded Game scene, and verifies both teams have spawn data.
- Moved the local player spawn to the south staging area at z=26 so the player starts near ALPHA's Dust II spawn rather than inside the old center/CT position.
- The previous map regression threshold expected 15 blockers while the updated Dust II layout correctly returned 14; that failed assertion left the SceneTree test process alive. Lowered the threshold to 14, converted test assertions to fail fast with a nonzero exit, and added a 90-second watchdog.
- Added workflow concurrency to cancel superseded validation runs instead of allowing a backlog of stale pushes.
- Godot validation for the latest fix is queued; do not claim the device issue is conclusively resolved until CI passes and the owner tests a newly built APK. The previous APK does not contain these fixes.

## Dust II implementation progress — 2026-11-30

- Replaced the old four-wall Dust II placeholder with a first-pass three-lane greybox: A Long, Mid, Catwalk and B Tunnels.
- Added route landmark and A/B bombsite metadata APIs to TacticalMap.
- The Dust II navigation blocker list is now derived from the same wall definitions used to build the visible geometry.
- Added headless regression assertions for named route landmarks, bombsite metadata and navigation obstacle coverage.
- Current limitation: this remains primitive greybox geometry. Short/Catwalk elevation, complete route connectors, stairs, functional plant volumes, original modular architecture/PBR assets and Android visual profiling are still outstanding.
- Validation for commit b88de311 and subsequent documentation commit 8dd6610 is pending in GitHub Actions; do not report it as passing until the run completes.

## Map production direction — 2026-11-30
- Added `docs/MAP_PRODUCTION_PLAN.md` as the map quality contract and production sequence.
- Be explicit: current Dust II/Inferno/Sandyard/Vertigo are primitive greybox prototypes, not production maps.
- Build Dust II first as the quality benchmark: T/CT spawn, A Long, A Short/Catwalk, Mid, B Tunnels, both sites, clear rotations and validated sightlines.
- Validate route graph, collision, bomb volumes, spawns and bot navigation before replacing greybox with modular original PBR architecture and environment art.
- Then profile and optimize on Android. Only after Dust II passes the documented gates should the pipeline expand to the other maps.
- Preserve original geometry and licensed/original assets; do not copy proprietary Counter-Strike map assets.


## APK delivery workflow update — 2026-11-30

- Changed `.github/workflows/android-apk.yml` so changes to gameplay scripts, scenes, project configuration, assets, tests, or the workflow itself trigger a fresh Android debug APK build on `main`; manual `workflow_dispatch` remains available.
- Added workflow concurrency to cancel superseded APK builds.
- This is intended to prevent the owner from being asked to test a stale APK after each gameplay fix.
- Commit `1c007a7316a46e9d4f016c737b021a4d94d06101` triggered Android APK run `46393430232` and Godot validation run `46393430225`; both were queued at the time of this handoff update. APK artifact is not available until the Android job succeeds.


## Scene instantiation regression confirmed by CI — 2026-11-30

- The first automated APK build for commit `1c007a73` completed successfully, but the match-entry validation exposed a real scene-file error before that APK could be considered playable.
- Godot log: `Invalid scene: node MatchDirector does not specify its parent node.` The `MatchDirector` node in `scenes/game.tscn` had no `parent="."` field. This made the PackedScene fail when instantiated, although loading the resource itself returned a PackedScene object.
- Fixed the node declaration in commit `c46e32f8`.
- Hardened the menu Play path in commit `0f064192`: it now instantiates the PackedScene before calling `change_scene_to_packed`, so invalid scene structures are caught and shown as a specific menu error instead of silently failing.
- Validation and APK workflows for these changes are running. Only an APK built from the latest commit and a successful match-entry regression test should be handed to the owner for testing.


## Elimination spectator and round respawn — 2026-11-30

- Fixed the player death lifecycle in `scripts/player/fps_controller.gd`: elimination now disables movement, hides the weapon and switches the camera to a third-person follow view of the nearest living combatant (including the opposing bot in 1v1).
- On the next `round_started` signal, the local player is restored to 100 HP, velocity/crouch state/capsule height are reset, the camera returns to first person and the weapon is shown again. This prevents the local player remaining permanently dead after the round reset.
- Commit: `13e66e4e5fbbb808ec7b119fe7e4d95c5cd04f64`.
- This change is awaiting fresh Godot CI validation. It has not yet been tested on a physical Android device. Camera target switching and spawn repositioning after death remain follow-up polish.


## Mobile multi-touch input fix — 2026-11-30

- Updated `scripts/ui/mobile_controls.gd` so simultaneous fingers pressing the same action (especially FIRE) are reference-counted. Releasing one finger no longer releases the action while another finger is still holding it.
- Added an input cleanup path when the mobile controls node leaves the scene tree. Movement and combat actions are released and touch IDs cleared, preventing stuck movement/fire after a scene transition.
- Commit: `7a55e38ca0643594372c8a30dcfc8b6251d61e1b`.
- Godot validation for this change is queued as run 46498164220. The earlier spawn correction commit `1fd8376d` passed Godot validation run 46497938623; its Android APK run 46497938680 was still in progress at the time of this update.
- This is a code-level multi-touch correction, not proof that all control positions or movement feel are correct on the Galaxy S23 Ultra. Physical-device testing remains required.


## Bot line-of-sight navigation correction — 2026-11-30

- Updated `scripts/ai/bot_controller.gd`: bots now continue following their NavigationAgent path when the selected target is within engagement distance but is occluded by a wall/cover. Previously they stopped and repeatedly failed their raycast, leaving them stuck behind obstacles.
- Added a target ancestry check to determine whether the ray reaches the intended opponent before entering the stationary firing behavior.
- Commit: `2396457e3b1fac7065a90b90f813357d586e3325`.
- CI is triggered by this change. This should reduce wall-stuck behavior, but it does not fix the coarse navigation mesh, tactical positioning, bot clumping, or prove gameplay on device.

## Progress update — mobile weapon handling and Dust II presentation (2026-11-30)
- Added a secondary procedural pistol viewmodel alongside the rifle. Rifle and pistol have independent magazine/reserve ammo, fire rates, damage and reload timing.
- Added weapon switching through the new mobile SW control and the desktop weapon_switch action; ammo HUD refreshes on swap. The pistol is still procedural placeholder geometry, not a final authored asset.
- Added regression assertions that instantiate the match scene, verify rifle default, switch to pistol, validate the 12-round magazine, then switch back.
- HUD now identifies the active weapon beside magazine/reserve ammo; ammo display refreshes on initial player setup and weapon swap.
- Added a first visual dressing pass to Dust II: facade plinths, cornices, roof caps, pilasters, inset panels and A/B site signs. These are non-colliding decorations; the map remains a greybox and is not production-ready.
- Latest Godot validation run: 46499754265 (in progress at last check). Latest Android debug APK run: 46499753758 (in progress at last check). Confirm both before reporting.
- Next work: verify weapon-switch regression and Android export; implement weapon-specific HUD state and animation, then complete Dust II route geometry/navigation and map collision QA. Do not start polishing all four maps in parallel.


## Progress update — 2026-12-05 (combat feedback)
- Added `kill_awarded(team, reward)` to MatchDirector. It emits after a valid live-round kill reward is applied, so UI can react without polling economy values.
- HUD now listens for team kill rewards and displays a timed team-coloured elimination/reward banner.
- HUD now implements `show_headshot_marker(dealt_damage)`, showing a distinct timed headshot message and reusing the hit marker.
- FPSController connects both primary and secondary weapons to the headshot callback. This closes the previous gap where the weapon signal existed but the HUD had no dedicated receiver.
- Changes committed in `fb31ef57` (match event) and `e4f695f5` (HUD integration).
- GitHub Actions runs triggered for the HUD commit: Godot validation run 47483543696 and Android debug APK run 47483543704. Both were pending/in progress at the last check; verify results before claiming validation or APK availability.
- No local Godot runtime or Android device playtest was performed in this session. Headshot hitbox height heuristic still requires in-game calibration.


## Progress update — 2026-12-05 (team match statistics)
- Added match-lifetime team kill/death counters to MatchDirector (alpha_kills, bravo_kills, alpha_deaths, bravo_deaths).
- Added record_elimination(killer_team, victim_team): counts each eliminated player/bot, awards kill money only for valid opposing-team kills, and emits the existing kill reward event. Player and bot death paths now use this single accounting method instead of awarding a kill separately.
- Expanded the scoreboard to show team score, alive count, K/D totals and money. Statistics persist across rounds for the current match.
- Commits: e9764fd6 (match stats), 8b9785fc (local player elimination), da0b2657 (bot elimination), b25e6130 (scoreboard).
- Source files were fetched again after commits and confirmed to contain the new stats path. No Godot validation result for this latest set of commits has been confirmed yet; Android export/device playtest also remains unverified.


## Progress update — 2026-12-05 (individual scoreboard)
- Weapon hitscan now passes the attacking character node into damage callbacks; player and bot death handlers pass both killer and victim to MatchDirector.
- MatchDirector stores per-combatant name/team/kills/deaths and returns rows sorted by kills, then deaths. BotRoster registers each spawned bot; the local Alpha player registers at spawn. The scoreboard now lists individual combatants and their K/D alongside team scores, alive counts and economy.
- Relevant commits: `2a69dd2e` (individual scoreboard rows), `d6ae9d03` (register roster), `1a97dcf6` (register bots), `cd5fa77d` (register local player), `a5266c59` (formatting compatibility).
- The last observed Godot validation run imported/parsed the project successfully, but its regression-test phase was cancelled by a newer push. A fresh validation for the final commit is required. The latest Android export run was cancelled before artifact creation; no APK is verified.


## Progress update — 2026-12-05 (grenade attribution and roster completeness)
- Scoreboard rows now include every spawned bot and the local player, including 0/0 records before their first elimination. Individual K/D is sorted by kills then deaths.
- Hitscan and player-thrown HE/molotov damage carry the attacker node through `apply_damage`, so grenade eliminations can be credited to the correct player. Friendly-fire filtering remains in place for hitscan and explosive radius damage.
- Final source files re-fetched and checked for registration, attacker attribution, and individual scoreboard rendering. No fresh successful validation run exists: the previous validation was cancelled by later pushes. The Android workflow was cancelled and produced no artifact. Do not claim an APK is available.


## Progress update — 2026-12-05 (map-aware bot tactics)
- BotController now reads the selected TacticalMap bombsite positions and MatchDirector attack/defend state. Squad slots alternate between A and B so bots do not all choose the same site.
- Attackers route toward their assigned bombsite; defenders hold the corresponding approach. Once the bomb is planted, defenders route toward the bomb position while attackers take offset positions around it.
- Target scoring now adds a site-distance bias and retains the existing teammate-focus penalty. When an opponent is far away, bots advance toward their assigned objective rather than dragging the entire team across the map.
- This is a first tactical movement layer only. Bots still do not make/plant the bomb, execute a coordinated retake protocol, call utility, or use map-specific route graphs. Current maps remain blockouts.
- Commit: `f3e5e4c3`.
- Godot validation run `47484023652` completed successfully: project import/parse, match-rules regression tests, map/pause regression tests and headless main-scene launch all passed. Android debug APK run `47484023733` was in progress at last inspection during Android SDK package installation; no artifact confirmed yet.

## Progress update — 2026-12-05 (bot bomb roles and headless validation)
- BotController now supports autonomous bomb-site planting by a single attacking bot and timed defusing by defending bots. The carrier waits until it reaches its assigned site and is not actively engaging a visible opponent; defenders navigate to the planted bomb and begin a defuse interaction inside the interaction radius.
- Corrected carrier selection: exactly one living bot per attacking team is the carrier across both A/B lanes. The lowest living squad slot carries; if it is eliminated, the next living bot takes over. Other squad members retain their A/B escort/approach roles.
- Replaced a static AssetPipeline singleton reference in BotController's model loader with a runtime node lookup and method call. This allows the bot script to compile in the headless SceneTree regression runner where autoload singleton names are not registered as GDScript globals.
- Extended tests/match_director_smoke.gd to explicitly select 5v5 before match entry, verify four Alpha bots and five Bravo bots spawn, enforce exactly one carrier across A/B, verify carrier handoff after elimination, and exercise the bot's real autonomous plant and defender defuse paths.
- Godot validation run 47488812578 completed successfully: project import/parse, match rules + bot carrier/plant/defuse regression, map/pause regression, and headless main-scene launch all passed.
- Android workflow run 47488812597 is currently exporting the same gameplay source revision; check its final result and artifact list. The previously verified APK artifact from run 47484023733 predates these bot-role fixes. Do not hand that older APK out as containing this latest code. A fresh APK should be deliberately built after the current development checkpoint.
- Physical Android playtest remains unverified. Bots still need real-device navigation/combat tuning, per-map navigation and site validation, and full tactical coordination/utility use.

## Progress update — 2026-12-05 (distinct map selection restored)
- Fixed TacticalMap selection normalization so Dust II, Inferno, Sandyard and Vertigo remain distinct instead of every non-Office selection collapsing to Dust II.
- Production GLB loading is now restricted to maps with a verified packaged scene (currently Dust II). Inferno, Sandyard and Vertigo correctly build their own map-specific fallback layouts rather than accidentally reusing the Dust II production model.
- Wired the existing Inferno/Sandyard/Vertigo layout functions into scene construction and added map-specific route markers/landmark metadata. Their collision/navigation obstacle data already had map-specific entries and now matches the selected layout family more closely.
- Expanded tests/map_pause_smoke.gd to instantiate Dust II, Inferno, Sandyard, Vertigo and Office, assert the selected map name, verify distinct layout geometry and route metadata, and ensure unsupported maps do not claim the Dust II production asset.
- Godot validation run 47489033578 completed successfully, including the expanded map regression suite and headless main-scene launch.
- Important art-quality boundary: only Dust II currently has a verified imported production GLB. Inferno, Sandyard and Vertigo remain procedural blockouts and are not production-ready maps. Vertigo's elevated bridge still needs proper multilevel navigation links and device playtesting.
- Android debug APK run 47489033579 is building the map-selection fix; verify its artifact before saying this map correction is in an APK.

## Progress update — 2026-12-05 (single-site duel and 2v2 rules)
- TacticalMap reads selected_game_mode and exposes only bombsite A for 1v1 and 2v2. The B-site marker is omitted and get_bombsite_positions() returns only A in these modes; 5v5 retains A and B.
- BotController assigns all bots to A in 1v1/2v2. 5v5 continues alternating A/B by squad slot, with one attacking carrier across the team.
- Match regression tests now assert 1v1 and 2v2 each expose one active site, hide the B marker, and ensure the duel bot uses site A. The full Godot validation run 47489212494 passed all checks.
- This is an objective/site-selection restriction, not yet a physically trimmed map perimeter. The unused B area remains part of the underlying map geometry; a later map-layout pass can close or crop that area per mode.
- Android debug APK run 47489212504 completed successfully and uploaded `StrikeFlame-Android-debug`, artifact ID `15919966892`, size 29,014,893 bytes (~27.7 MiB), SHA-256 `aac48dda352dc8cc82b4c8be13165af67d3075f8e477ed80239ab26169912faf`, expires 2026-12-19. This APK contains the distinct map-selection and single-site duel/2v2 changes. Physical Android install/playtest is still unverified.

## Progress update — 2026-12-05 (2v2 bot single-site coordination test)
- Extended the match regression suite to instantiate two BRAVO BotController instances under 2v2 metadata and assert that both receive the active A-site role.
- Godot validation run 47489386403 passed import/parse, match rules (including autonomous plant/defuse, carrier handoff and 2v2 bot site assignment), map/pause regression and headless main-scene launch.
- Android debug APK run 47489386426 completed successfully. Artifact `StrikeFlame-Android-debug` ID `15919624040`, size 29,015,452 bytes (~27.7 MiB), SHA-256 `86a4277fe7c036eea0b7bafdf151358ff6cf5b43a2d23a41a4d058c6d7fd3635`, expires 2026-12-19. This APK contains the same gameplay source as run 47489212504 plus the latest 2v2 bot regression coverage.

## Progress update — 2026-12-05 (main menu map selection and vector brand mark)
- Main menu map picker now exposes all four requested maps: Dust II, Inferno, Sandyard and Vertigo. The old Office option is no longer shown in the player-facing map selector; Office remains only as an internal fallback/test scene.
- Added an original, lightweight vector emblem at `assets/ui/strike_flame_mark.svg` and replaced the plain “SF” header placeholder with the emblem plus STRIKE FLAME wordmark. A fallback text mark remains if the SVG texture fails to load.
- Extended map/pause smoke tests to assert that the emblem texture loads, all four map choices exist, and selecting Inferno updates the menu's selected map.
- Godot validation run 47489667230 passed import/parse, match rules, map/settings/touch/pause tests, and headless main-scene launch.
- Android debug APK run 47489667194 is building this UI change; verify the artifact after upload. The previous verified APK remains run 47489386426 / artifact 15919624040 and does not include the new vector emblem or four-map UI picker.

## Progress update — 2026-12-05 (5v5 default mode)
- Changed the main menu default from 1v1 Duel to `5v5 Rekabetçi` to match the current primary game target. 1v1 remains available as an additional mode; 2v2 and 5v5 remain selectable.
- Added a regression assertion that the menu starts in 5v5 by default. Godot validation run 47489801915 passed all stages, including map/menu tests and headless main-scene launch.
- Android debug APK run 47489801921 is building the default-mode update; verify the uploaded artifact before marking this build checkpoint complete.

## Progress update — 2026-12-05 (dynamic tactical map preview)
- Added `scripts/ui/map_preview.gd` (`MapPreview`), a lightweight CanvasItem tactical diagram with distinct Dust II, Inferno, Sandyard, Vertigo and Office layouts. It displays A/B markers in 5v5 and A-only in 1v1/2v2.
- Integrated the preview panel into the home page. Changing the selected map redraws its route layout; changing mode toggles the active-site display. This is a schematic preview, not a screenshot or a claim of production map art.
- Regression tests verify preview initialization, Inferno selection refresh and the 2v2 single-site preview state.
- Godot validation run 47490021040 passed all checks.
- Android debug APK run 47490020998 completed successfully. Artifact `StrikeFlame-Android-debug` ID `15920520568`, size 29,030,047 bytes (~27.7 MiB), SHA-256 `4842eb6ca46094f3ee576668dc448797781dcc390aed060864550ce0d6108c57`, expires 2026-12-19. This is the latest verified Android export and includes the tactical map preview.

## Progress update — 2026-12-05 (bot HE utility)
- BotController now carries one HE grenade per spawned round. It considers throwing only against a visible opponent at medium range and skips the throw if a friendly is within 7 m of the predicted impact point.
- The bot uses the existing GrenadeProjectile implementation, passes `throwing_actor` and `throwing_team` for kill attribution, and the projectile's existing team filter prevents friendly-fire damage.
- Match regression now exercises the bot throw helper, verifies projectile ownership, verifies opponent damage and confirms the throwing teammate is not damaged.
- Godot validation run 47490408153 completed successfully: import/parse, match rules including HE utility, map/settings/touch/pause regression and headless main-scene launch all passed.
- Android debug APK run 47490408165 is building this bot-utility source; verify the uploaded artifact before calling it included in a package.

## Progress update — 2026-12-05 (verified bot HE APK)
- The bot HE regression run is green: Godot validation `47490408153` passed project import, match rules (plant/defuse, carrier handoff, HE ownership/damage/friendly-fire), map/menu/settings tests and headless launch.
- Android debug APK run `47490408165` completed successfully. Artifact `StrikeFlame-Android-debug` ID `15919924048`, size 29,031,865 bytes (~27.7 MiB), SHA-256 `31e39e0627b995518a6a757c362b419110488e407cfb0eb19925ffa6b5b91516`, expires 2026-12-19. It includes the one-HE-per-round bot utility.

## Progress update — 2026-12-05 (side-aware bot weapon loadouts)
- BotController now applies combat stats from WeaponCatalog instead of every bot using one fixed rifle profile.
- BotRoster chooses side-aware weapons at each round spawn: attackers/defenders receive the matching pistol on pistol rounds; later rounds select an AWP role for the lead bot when the team economy allows, scoped/rifle roles for the rest, or lower-cost rifles/SMGs/pistols according to team funds.
- The match regression asserts pistol-round team-side selection, catalog damage/magazine application, and economy-tier AWP/rifle selection.
- Godot validation run 47490707746 completed successfully, including all match, map/menu and headless launch tests.
- Android debug APK run 47490707749 is building this loadout change; verify artifact upload before claiming it is packaged.

## Progress update — 2026-12-05 (verified bot loadout APK)
- Godot validation `47490707746` passed all stages, including the side-aware pistol, catalog-profile and economy-tier weapon-selection assertions.
- Android debug APK run `47490707749` completed successfully and uploaded artifact `StrikeFlame-Android-debug` ID `15920118063`, size 29,033,928 bytes (~27.7 MiB), SHA-256 `be2ffeb51d4de0053cab8c363ee0828b6f55121fa5d81d004849742ae409a9a8`, expires 2026-12-19. This is the latest verified export and includes side-aware bot loadouts.

## Progress update — 2026-12-05 (menu interactions, offline career profile, Dust II spawn safety)
- Dust II production GLB and visual layout were left unchanged. Its wrapper now adds an invisible StaticBody3D catch floor below the normalized play area; `model_loaded` also reports `safety_floor_ready` and the map smoke test asserts the hidden floor exists.
- FPSController now raycasts downward at the chosen team spawn and places the player capsule just above the actual collision surface. If the imported map query misses, the hidden catch floor remains the fallback.
- Added `ProfileData` autoload with `user://strike_flame_profile.cfg` persistence for nickname, level/XP, matches, wins/losses, kills/deaths, local credits/gold, owned cosmetics and equipped item. MatchDirector records local player career totals when a match ends.
- Lobby profile opens editable nickname and career-stat page. Friend rows and Find Friends open the local friends page/detail. Currency buttons open the store; event/pass/shop cards open their respective pages; left rail Events and Chat now navigate to dedicated screens.
- Offline store purchases deduct local credits and add cosmetics to inventory; inventory equip persists; case opening spends local credits and grants an unowned cosmetic. No online friends, chat, payment, season pass or server event backend is claimed.
- Regression tests cover profile/friends/event pages, local store purchase, inventory equip, case cost, and Dust II safety-floor presence. Godot validation run `47491612910` passed all stages, but it ran before the final store/case and friend-row commits (`f202663` through `8794eb5`). A fresh validation is still required for the latest HEAD.
- Latest Android export attempt `47491612992` was cancelled during SDK package installation by subsequent pushes; no APK is confirmed for these latest menu/profile/spawn changes. Do not distribute an older APK as if it contains them.
- Reference research: YouTube video “Critical Ops - NEW MENU & UI UPDATE” (Kurai, 2018) and official Critical Ops patch notes were reviewed. They inform menu navigation, social/profile and match-history patterns; the screenshot's older hub composition remains the layout target.

## Follow-up — 2026-12-05 (lobby click targets and spawn probe refinement)
- Lobby player name is now the profile/stats click target (rather than adding an extra row that crowded the profile panel); level and XP progress appear below it. Profile panel height was increased slightly and the friends list shifted down to preserve spacing.
- Each visible friend row is now a button opening that local friend detail. Promo cards use full-card buttons; their child layout fills the card.
- The Dust II downward spawn ray now starts 3 m above the spawn point to reduce the chance of snapping onto overhead geometry.
- Additional menu regression assertions cover chat and Commander Pass navigation. These latest commits are on `main`; the last confirmed green validation (`47491612910`) predates the final friend-row/profile layout and 3 m ray-origin refinements. The latest Android run (`47491612992`) was cancelled; no current APK artifact is verified.

## Lobby development — 2026-12-05 (reference-hub refinement)
- Expanded the existing right-side game-mode popup to include functional map choices for Dust II, Inferno, Sandyard and Vertigo. Selecting either mode or map updates the lobby selection text and the tactical preview; default remains 5v5 on Dust II. The popup has a close action.
- Corrected active navigation highlighting so the OYNA rail item maps to ANA SAYFA correctly. Friend header now accurately shows 0/8 online in the offline build.
- Lobby profile avatar and nickname are clickable profile entry points. Saving a nickname refreshes the visible lobby name. Friend status uses a real line break.
- Added an atmospheric blue-grey shader backdrop with central light falloff/vignette and subtle texture, preserving the reference composition and green PLAY button. The central operator remains the existing original 3D display scene.
- Added regression coverage for map/mode picker selections, profile nickname persistence/header refresh, clickable avatar and shader initialization.
- Last green Godot validation `47491780866` passed before these most recent lobby refinements. The latest commits did not return a new workflow run via the GitHub run lookup; therefore these new changes are committed but not yet verified by a fresh CI run or Android APK. Do not mark the homepage 1:1 complete until fresh validation, a visual device/screenshot review, and the remaining real-service limitations are addressed.
- The reference layout is implemented as an approximation, not a pixel-identical clone: no real online friends/chat, live event feed, monetized store, or Commander Pass service exists in this offline build. Local profile, local credits, local cosmetic purchase/equip and local case rewards are functional.

## Dust II floor-height and bot navigation update — 2026-12-05
- Full-map collision sampling found 167 upward-facing production floor samples in the dominant height band at `Y=2.50`. The earlier test's `Y<=1.05` assumption was incorrect: GLB normalization was based on the model's lowest decorative/underbody extent, not the playable floor plane.
- Spawn placement now selects the nearest point from that discovered floor band, excluding the catch floor. Cached per-lane positions are shared by the local player and BotRoster.
- NavigationSetup waits until physics colliders are registered, obtains the sampled floor grid, and creates bot navigation polygons only in cells with at least three discovered floor corners. The production navigation plane now matches the actual Dust II floor instead of the old `Y=0.02` greybox plane. Non-production maps retain their existing fallback navigation generation.
- Updated regression checks compare both team formations to the discovered floor band and instantiate NavigationRegion3D to assert its production floor height and nonzero walkable polygon count.
- These changes still require the new CI run. Physical Android playtest is still required before marking the fall-through defect fully resolved.

## Dust II spawn formation and floor-grid correction — 2026-12-05
- Floor discovery grid now uses fixed `x_index/z_index` loops for every 2 m sample, including cells with no hit. This keeps each Vector2i key aligned to its true `(-32 + index*2)` world coordinate; previously incrementing indices only on hits could shift the production bot navigation grid.
- Production spawn allocator now enforces at least 3 m separation where possible and retries at 1.8 m before choosing a point. Both teams' cached formations consist of distinct samples from the discovered floor band.
- Local Alpha player reserves spawn slot 0. BotRoster requests Alpha slots 1–4, and it maps Alpha/Bravo to the correct physical spawn sides after halftime. The no-map emergency fallback continues using every fallback bot slot.
- Expanded Dust II tests assert five distinct spawn positions per side, at least 1.7 m horizontal spacing, four Alpha bot slots after the reserved human slot, and exact correspondence between every floor sample's grid key and its real world X/Z coordinate. The existing test still checks Y=2.50 floor alignment and nonzero bot navigation polygons.
- Prior green run `47494740223` validated map floor discovery but predated unique spawn spacing and corrected grid indices. The Android attempt `47494740161` was cancelled during export and produced no APK. A fresh Godot PR run and Android APK are required for this exact HEAD.

## Final Dust II spawn hardening — 2026-12-05
- Fixed the 33×33 production floor scan to enumerate x/z grid indices independently of collision hits. Empty cells no longer shift later Vector2i keys; the bot NavigationMesh now uses the exact world-aligned sample lattice.
- Spawn allocation now respects the minimum distance on both passes (3.0 m, then 1.8 m). If a future asset lacks enough samples, a deterministic farthest-clearance fallback is used rather than silently assigning the first floor sample to multiple bots.
- BotRoster reserves Alpha spawn slot 0 for the local player; Alpha bots request slots 1–4. Bravo starts at slot 0. Team side selection reverses correctly at halftime, and the emergency fallback bot arrays still return all requested bots when no map is available.
- Tests now assert five distinct spawn slots per team, at least 1.7 m between each team's spawn points, non-overlap between the local Alpha player and the first Alpha bot, and the BotRoster's T/CT side reversal after halftime. Every floor grid sample is also checked against its expected world X/Z coordinate.
- Latest source changes after the previous green run `47495128719` require a new CI run. The Android export `47494740161` was cancelled during export and contains neither the later spacing fix nor the grid/halftime assertions; no current APK has been verified yet.

## Latest spawn validation — 2026-12-05
- Godot validation run `47495359769` passed import/parse, match rules, Dust II map/spawn/navigation tests, main-menu tests and headless main-scene launch.
- The 1,089-ray scan still finds 167 production floor samples at `Y=2.50`. The corrected 33×33 cell-index grid matches the real probe coordinates. Spawn allocation logs show five distinct points on each side; the Alpha human uses slot 0 and the four Alpha bots start at slots 1–4. Tests assert team spacing >=1.7 m, Alpha human/bot separation, correct Bravo side and halftime T/CT swaps.
- BotRoster fallback remains complete if the map lookup is unavailable. When the map exists, bots use the halftime-aware physical spawn side and the human-reserved Alpha slot.
- Added a debug-only per-bot spawn log (team, T/CT role, squad slot and actual global position) to help diagnose device-only placement issues from Android logcat.
- The most recent Android attempt (`47494740161`) was cancelled during the export step and yielded no APK artifact. The spawn-grid, unique formation, halftime and bot log changes have not yet been exported. A fresh Android workflow is expected after merging the source log update.
- The in-device S23 Ultra playtest is still outstanding; treat the code correction as CI-validated, not yet device-confirmed.

## Android spawn trace follow-up — 2026-12-05
- Added a debug-only BotRoster log showing actual spawned bot team, T/CT role, squad slot and global position. This is intended to compare Android logcat output with the floor-resolved coordinates from TacticalMap during the S23 Ultra playtest.
- The preceding PR validation `47495359769` passed all map/spawn/navigation/menu tests. This PR contains the actual BotRoster source change and should trigger Android debug APK export after merge.

## Mobile HUD visual pass — 2026-12-05
- Reduced the on-screen action set from 10 circles to 8: fire, jump, aim, reload, crouch, weapon switch, contextual use, and grenade throw. Removed the separate RUN control; pushing the movement stick beyond 88% now activates sprint. Removed the separate grenade-cycle control to reduce clutter; grenade cycling remains available through the existing keyboard binding for desktop testing.
- Repositioned and reduced touch targets to separate action clusters, translated labels to Turkish, and applied distinct action colors (red fire, blue jump, cyan aim, amber reload, violet crouch, green weapon switch/use, orange grenade). Added layered dark backing, accent rings, inner highlight and text shadow for contrast on bright Dust II textures.
- Scaled both imported bot character assets and procedural fallback characters to 84% without changing collision capsules, navigation, or the map. This brings visible body height closer to the map's authored proportions while preserving gameplay collision.
- Pending: Godot CI parse/regression and Android device visual check. No claim of final visual approval until the S23 Ultra screenshot is reviewed.

## Map-specific visual dressing pass — 2026-12-05
- Added separate non-colliding architectural visual passes for Inferno, Sandyard and Vertigo. Inferno receives warm plaster/terracotta palette, apartment window recesses/sills, arch stone framing, Banana awning/supports, lamps and site props. Sandyard receives sun-bleached market storefront/awning/shutters, warehouse steel roof fascia/ribs/loading frames, courtyard coping, crates and A/B signage. Vertigo receives concrete/steel/glass palette, tower window bays/floor bands, bridge safety markings/caps, underside girders and rooftop HVAC props.
- Added distinct fallback floor and wall tints per map. Gameplay collision and navigation obstacle source lists were intentionally not changed by the visual dressing; decoration meshes have no collision.
- Expanded map smoke test to require a representative visual-dressing node for Inferno, Sandyard, Vertigo and Office.
- These are a themed greybox art pass, not finished production maps. No matching licensed production map asset for Inferno/Sandyard/Vertigo currently exists in the repository; their route topology, collision, navigation and Android performance still need full quality gates and device review.
- Pending CI validation and Android export for this branch.

## Per-map sky and ambient lighting — 2026-12-05
- Added distinct procedural sky top/horizon, ground horizon, ambient color and sun-energy profiles for Inferno, Sandyard and Vertigo. Dust II and Office retain their neutral desert profile.
- Map smoke tests inspect each instantiated WorldEnvironment and assert the expected sky profile.
- Final sun angle, exposure, shadow quality and Android frame pacing still require on-device review.

## Bot defuse decision refinement — 2026-12-05
- Lead defender (squad slot 0) now uses the configured defuse-kit duration; other defenders use the standard defuse duration.
- Bots only start a defuse when the remaining bomb fuse exceeds the required channel time by a small safety margin. This prevents a bot from spending the final seconds in a defuse animation/state that cannot finish in time.
- The change uses MatchDirector's existing authoritative begin_defuse validation and timer; it does not bypass team/round checks. Pending CI and Android export.

## Career result accounting fix — 2026-12-05
- Fixed local career result accounting: MatchDirector emits lowercase team identifiers (alpha/bravo), so the old uppercase comparison could mark an Alpha victory as a loss. The comparison now normalizes the team string before checking.
- Added a match regression assertion that completing a 13–0 Alpha match increments ProfileData wins and matches played.
- Pending CI validation and Android export.

## Android fullscreen and aspect adaptation — 2026-12-05
- Set the project window mode to fullscreen and stretch aspect to `expand`, retaining `canvas_items` scaling. This avoids fixed 16:9 letterboxing on wider Android screens while preserving UI proportions and revealing additional horizontal viewport space rather than distorting the scene.
- GameSettings explicitly requests fullscreen on Android at startup as a second safeguard.
- Needs fresh Android APK export and device verification on a 19.5:9-class phone; check HUD/touch-control edge placement and system bars on device.


## Bomb carrier lane election fix — 2026-12-06
- Found a tactical regression in the current BotController: _is_site_carrier() elected the lowest living squad slot across the entire team. Since A/B assignments alternate by slot, only the A-lane lead could ever plant; the B-lane bots all returned false even after reaching B.
- Carrier election now considers only living teammates assigned to the same site. In 5v5 this allows one carrier for A and one for B; in 2v2/1v1 all bots remain assigned to A, preserving single-site behavior. If a lane's carrier dies, the next living bot on that lane takes over.
- Commit: 6863d4c263792eec616db9d25d88b04b68861ccc.
- Prior commit 2c210a1a has a successful Godot validation run 47488319671 and Android APK run 47488319670; artifact StrikeFlame-Android-debug (29,010,998 bytes, SHA-256 9faa75e5759cec1fabea9f32f36ac8348fe4d53037a6178123ca01ecc3c8c106) is available until 2026-12-19. It predates this carrier fix.
- The carrier-election fix requires a fresh Godot validation. Android export remains manual by project policy and should not be started unless an owner-requested test build is needed.


## Progress update — 2026-12-07 (A/B bomb carrier regression)
- Inspected the live repository and latest Godot validation logs before editing.
- The previous validation failure was a stale regression assertion: implementation had intentionally assigned one living carrier per active site lane, but the test still expected only one carrier across both A and B.
- Updated tests/match_director_smoke.gd to require exactly one carrier per active site and to verify replacement only within the eliminated carrier's lane.
- Clarified the matching BotController comment; no gameplay behavior was changed in this correction.
- Commits: 53dfc2a1 (regression test), 7ee7e765 (AI comment).
- Validation run 47759187621 is queued for commit 7ee7e765. Android APK was not rebuilt; this change is a regression-test alignment, not an APK deliverable.


## Coordinated attacker escort formations — 2026-12-08
- Attackers now elect the living carrier within each active A/B lane and move non-carrier lane mates toward distinct formation offsets around that carrier instead of sending every bot to the exact bombsite waypoint.
- This creates a moving escort group while preserving independent A/B lanes, carrier succession after elimination, and single-site behavior in 1v1/2v2.
- Defenders now approach the planted bomb using smaller formation offsets, reducing the tendency to converge on the exact same point during retakes.
- Added a regression assertion that a non-carrier attacker receives an escort objective offset from its lane carrier.
- Commits: `de1f07a` (AI behavior), `5f747bd` (regression test).
- Godot validation is pending for the latest commits. No Android APK rebuild was requested or started; the S23 Ultra device playtest remains outstanding.


## Coordinated bomb retake roles — 2026-12-09
- Fixed defender retake behavior after a bomb plant: previously every defender approached the same 2.2 m ring and could repeatedly contend for the single MatchDirector defuse channel.
- The lowest living defender squad slot now takes the direct bomb position and owns the defuse attempt. Other defenders hold their individual 5.2 m perimeter offsets, preserving cover around the objective rather than stacking on the bomb.
- If the designated defuser is eliminated, the next lowest living defender automatically becomes the defuser and advances to the bomb. The existing MatchDirector remains authoritative for fuse/defuse timing and team validation.
- Added regression coverage for perimeter positioning, preventing a support bot from starting a competing defuse, and automatic role succession after the lead defender is removed.
- Commits: `b1644dc` (AI retake roles), `dff8f1c` (regression test).
- Godot validation has been triggered by the source/test commits; inspect the latest run before claiming success. No Android APK build was started because this logic change does not require a new device package. S23 Ultra playtest remains outstanding.


## CI cost guardrail correction — 2026-12-09
- Repository inspection found the live `.github/workflows/android-apk.yml` had regressed to automatic `push` builds, despite the documented manual-only APK policy.
- Removed the push/path trigger and restored `workflow_dispatch` only. Gameplay commits no longer trigger expensive Android SDK/template/APK jobs; intentional builds must be started from Actions.
- Commit: `e7c28a9`.


## 2026-12-09 development update
- Repository re-inspected at `main`; latest Godot validation run `48239751788` completed successfully for commit `de137a5786cb85341b4d016656131e303eea2993`.
- Android debug APK workflow run `48239671860` completed successfully for commit `dff8f1c7c19a0d129fa27c90fe8a2c8f41b8f6e4`. This confirms that earlier revision's export job succeeded; it does not prove the latest main revision has a newly generated APK.
- Crouch collision safety: `FPSController._toggle_crouch()` now checks a duplicated standing-height capsule against the physics world before standing. If overhead geometry blocks the expanded capsule, the player remains crouched; collision and camera height are not changed.
- Implementation commits: `feb69e83ff88442e46bd29977188bc22b4ca1901` (standing-capsule clearance) and `37dd8c1ef9aedbc57002181e7c69ad23d433203a` (run the overlap query from `_physics_process`, where physics-space queries are valid).
- Pending: confirm the latest Godot validation workflow for the crouch-clearance commits. No APK rebuild was requested or triggered.


## Mobile lobby usability pass — 2026-12-09
- Expanded the left navigation rail touch targets from 62 px to 76 px and changed icon-only entries to show their section names, so Inventory and Settings are discoverable and easier to tap on a landscape phone.
- Wrapped the lobby page content in a vertical ScrollContainer with horizontal scrolling disabled. Long Settings sections can now be reached by scrolling instead of being clipped below the visible page area.
- Preserved the existing navigation callbacks and offline page implementations; this is a usability/layout change, not a claim that online services are implemented.
- Commit: 829eb71880ceb0dd6624adf473f7ac12d82a433d.
- Godot validation run 48254146965 was in progress at the time of this note. Confirm its final result before treating this change as validated. Android APK was intentionally not rebuilt; the project policy keeps APK exports manual-only, and a physical S23 Ultra UI check is still required.

## Production bombsite floor alignment — 2026-12-11
- CI logs showed the normalized Dust II GLB's dominant walkable floor at approximately Y=2.0 while authored A/B bombsite targets remained at Y=0.0.
- `TacticalMap.get_bombsite_positions()` now resolves each active production-map objective to the nearest sampled walkable GLB surface, preserving authored X/Z intent and avoiding the hidden catch floor.
- Regression checks require both 5v5 bombsites to resolve to the discovered floor height and expose horizontal correction offsets. Inspect the Godot validation log for actual offset values; unusually large corrections mean the authored coordinates still need rework.
- This does not replace an in-game Dust II plant/retake playtest. Do not export an APK unless explicitly requested.

## Dust II navigation route acceptance — 2026-12-11
- CI validated the GLB-ground alignment change. The measured X/Z surface corrections are 5.39 m for A and 10.44 m for B, so the authored objective coordinates are not yet trustworthy enough to label the sites finalized.
- Added a production navigation acceptance check: each active bombsite must have a NavigationServer path from at least one resolved team spawn. This supplements the earlier non-empty-polygon test.
- If the new check fails, inspect the sampled-floor grid and the imported map's real walkable lanes before changing site coordinates. No automated path failure should be papered over by weakening the assertion.

## Dust II navmesh planar-face repair — 2026-12-11
- Control experiment proved NavigationServer accepts a known flat quad, while the generated GLB mesh had 65 local polygons but zero server-side polygons.
- Root cause: sampled floor vertex heights vary within the 2 m tiles. Submitting each tile as a single non-planar quad caused the navigation server to discard the mesh.
- Updated the builder to emit two triangles for a fully sampled cell, or one triangle from exactly three verified corners. No polygon is constructed using an unverified fallback corner.
- CI asserts the NavigationServer has accepted polygons before checking A/B site route connectivity. If a path still fails, the remaining issue is actual gaps/connectivity in the sampled production floor, not an empty server mesh.

## Dust II flat ground navigation projection — 2026-12-11
- Triangulation alone did not cause NavigationServer to accept the sampled floor polygons; the server-side polygon count remained zero.
- The current build keeps the sampled X/Z walkability mask but projects confirmed cells to the dominant production floor height plus 0.02 m. This is a deliberate single-ground-plane navigation approximation for the main Dust II play surface; it does not claim to represent elevated walkways or stairs.
- CI must show a nonzero server polygon count and successful routes from actual spawn points to active bombsites before this change is accepted.

## Dust II flat-quad navigation build — 2026-12-11
- Triangulation and a flat projection did not cause NavigationServer to expose the generated region as navigable.
- The latest implementation retains the fixed dominant-floor Y and returns to coplanar 4-vertex quads, matching the known-good control region's polygon shape. Floor-raycast occupancy still gates tile inclusion; cells with fewer than three verified corners remain excluded.
- CI waits for this exact region to return a nonzero random navigation point before route tests. A global polygon count is not used because it can include unrelated regions.

## Explicit NavigationServer region registration — 2026-12-11
- CI control experiment confirmed that a manually created NavigationRegion on the World3D map returns navigation points, but the scene-instantiated production region returned zero.
- The runtime setup now explicitly assigns its region RID to the active World3D navigation map and sends navigation layers, enabled state and the generated NavigationMesh through NavigationServer3D.
- CI remains strict: it waits for a nonzero random point from this exact region and then requires paths from real spawns to the active bombsites.

## Preconfigured runtime NavigationRegion — 2026-12-11
- Explicitly sending a NavigationMesh to the original scene region did not make it navigable. Its empty RID was created before the async floor scan finished, and the region remained empty in NavigationServer.
- The setup now disables that placeholder region and creates a new child NavigationRegion3D with the finished mesh, navigation layers and enabled state assigned before SceneTree insertion. Async iterations are disabled on this small static region so it synchronizes predictably.
- The map regression test queries the generated child region itself, then tests paths from all resolved team spawn points to A and B.
- Godot parse/runtime logs showed `use_async_iterations` is a NavigationServer region setting, not a NavigationRegion3D property. The setup now calls `NavigationServer3D.region_set_use_async_iterations(region_rid, false)` after the child region has entered the SceneTree.

## Dust II 1 m navigation sampling — 2026-12-11
- Latest successful route test still reported a 10.77 m spawn-to-navmesh snap distance. Paths existed, but their origin points were too far from the actual team spawn coordinates.
- Increased GLB collision floor probes to a 65×65 grid (4,225 rays) at 1 m spacing and the NavigationMesh grid cell size to 1 m. Scan min/step are stored as map metadata so tests validate the actual coordinate mapping.
- Regression test now caps every Alpha/Bravo spawn's navmesh snap at 2.5 m and independently verifies that each team can reach both A and B. This intentionally raises the quality bar above the earlier any-spawn route check.

## Spawn-to-navmesh placement filtering — 2026-12-11
- At the 1 m scan resolution, 471 floor hits were discovered but some resolved spawns still snapped far away from the actual navigation polygons (CI max snap 27.16 m).
- The map now builds a second candidate list containing only floor samples that belong to at least one navigation tile (at least 3 of its 4 corners are raycast-verified). Production team spawns and bombsites are resolved against this connected-tile candidate list first.
- A fallback to all verified floor hits remains only for assets where no connected candidates exist, and it emits a warning. CI keeps the 2.5 m maximum spawn-to-navmesh assertion and per-team route tests.

## Collision-derived Dust II navigation bake — 2026-12-11
- The 1 m raycast grid showed the actual collision floor as several disconnected islands; Alpha-to-A route validation failed even when spawn snap distances reached 0.20 m. Do not patch this by filling arbitrary gaps.
- Replaced the production navigation-grid approximation with Godot 4.5 `NavigationServer3D.parse_source_geometry_data()` and `bake_from_source_geometry_data_async()`, using `PARSED_GEOMETRY_STATIC_COLLIDERS` on the imported `DustII_Imported` subtree only. The hidden safety floor is outside that subtree and therefore is not baked.
- The runtime region is created only after the async Recast bake callback returns. Spawn/objective surface sampling remains independent for real ground placement.
- Regression test waits up to 240 physics frames for the bake result, requires a nonempty production bake, checks all ten team spawns are within 2.5 m of the active region and requires Alpha and Bravo to reach both bombsites. Device performance and map-route playtests remain pending.

## Align baked navmesh to imported map transform — 2026-12-11
- Static-collider Recast bake succeeded and generated 399 polygons, but region bounds were in the source's unnormalized local coordinate space (roughly X=-33, Y=1006, Z=1200), causing spawn snap distances above 1.5 km.
- The generated sibling NavigationRegion now receives `source_root.global_transform` after entering the SceneTree, so baked local vertices are transformed onto the normalized GLB play-space. Non-production maps keep the navigation node's own global transform.
- Recast cell_height is aligned to the default navigation map's 0.25 m, and agent_max_climb is set to 0.5 m to avoid precision-loss warnings.

## Recast-aligned spawn and objective placement — 2026-12-11
- Static-collider baking is now complete before Player and BotRoster request production Dust II spawns. They wait up to 240 physics frames for the `navigation_setup` node to finish, and BotRoster refuses to create bots when production baking fails.
- The active generated region is registered in `production_navigation_region`. TacticalMap uses baked polygon centroids transformed through the region's global transform and re-snapped through `region_get_closest_point()`, then chooses candidates that keep reserved team slots at least 3 m apart (1.8 m last resort).
- Added `clear_production_spawn_cache()` for the transition from early collision-only resolution to the real Recast region; tests refresh formations/objectives after bake.
- The earlier Recast build produced 365 polygons at correct normalized coordinates; one Bravo spawn was still 8.20 m from the baked mesh. This resolver now places all team members and A/B objectives directly on active polygons, then rechecks ≤0.75 m spawn snap and Alpha/Bravo routes.
- Match smoke test now waits for the 1v1 scene's navigation bake and filters Bravo bots by ancestry under the current duel root; it no longer races the asynchronous spawn wait or checks stale group members. Recast agent radius/height are set to exact voxel multiples (0.5 m / 2.0 m) to remove quantization warnings.
- Recast polygon-centroid spawn candidates are memoized after the first build. NavigationRegion installation automatically clears the map's pre-bake spawn/objective caches; no caller needs to remember a manual reset.
- Player spawn now refuses the production map if Recast bake fails or times out, matching BotRoster. Do not silently spawn the player at the raycast fallback on a production navigation failure.
- Canonical Dust II wrapper target span is 60 units; the asset pipeline guide was corrected from the obsolete 68-unit claim.

## Bot objective arrival distance — 2026-12-11
- AI audit found `NavigationAgent3D.target_desired_distance` was always set to `shoot_distance * 0.75` (9.75 m at default range), including objective runs. Bomb plant/defuse requires proximity ≤2.6 m, so a carrier could stop outside interaction range even with a valid path.
- Added `OBJECTIVE_ARRIVAL_DISTANCE = 1.25` and apply it to assigned-site / bomb objectives. Combat approach has a separate 65%-of-shoot-range stop distance (minimum 3.5 m). Added match smoke coverage asserting objective runs set the close arrival radius.

## Progress update — 2026-12-17 (counter-strafe and target focus)
- BotController now gates precision fire on horizontal movement stability (COUNTER_STRAFE_TRIGGER_SPEED = 0.72 m/s). A moving bot begins a 0.14 s brake window and a 0.12 s stabilization hold; _combat_strafe() applies braking during both phases. The existing weapon firing path still owns range, line of sight, spread, ammo, burst cadence and damage. Residual movement below the firing threshold adds a bounded spread penalty (maximum 0.08 radians); stationary bots receive no movement penalty.
- Regression coverage sets a bot to lateral strafe speed, verifies it is initially unstable, starts the counter-strafe, advances the movement controller, and checks that speed falls below the firing threshold.
- Target scoring now adds a 3.5-point switch penalty only while the current target remains visible. An occluded current target receives no hysteresis protection, so a newly visible opponent can be selected immediately.
- Regression coverage checks both visible-engagement stability and hidden-target replacement.
- GitHub Actions validation passed on commit `c48693d` (run **50054130720**): project import/parse, match and AI regression tests, map/pause regression tests, and headless main-scene launch all succeeded. No APK was built, and Android hardware acceptance remains outstanding.

## Progress update — 2026-12-17 (dynamic squad spacing and recoil)
- Added `_get_ally_separation_vector()` to `BotController`. It ignores self, invalid/non-3D nodes, and dead teammates; allies inside `ALLY_SEPARATION_RADIUS = 2.6` contribute a distance-weighted repulsion vector. The vector is blended into navigation movement, alongside existing per-slot formation offsets.
- Regression test isolates two Alpha bots, verifies the nearby teammate produces a steering vector away from that ally, verifies a teammate beyond the radius produces no separation vector, and restores all original team positions.
- Parallel weapon handling now imports recoil from the weapon profile, adds bounded recoil bloom on each shot, and recovers it over time. Regression coverage checks recoil accumulation and recovery.
- GitHub Actions rerun **50056699414** passed on the combined source/test state through commit `c429d92`: Godot import/parse, match/AI regression, map/pause regression, and headless main-scene launch all succeeded. No APK was built; Android hardware acceptance remains outstanding.

## Progress update — 2026-12-17 (squad crossfire lanes)
- `BotController._get_crossfire_approach_position()` now creates a distinct flank approach when at least one living teammate is targeting the same threat. Focused bots are ordered by `squad_slot` and assigned centered angular lanes via `_crossfire_lane_angle()` (0.9 radians per lane).
- Lane candidates use a target-relative radius clamped to 8–11 m, snap to the active navigation map, require smoke-free LOS from the candidate, and must have a route of at most 18 m. Candidates within 2.4 m of a living teammate are rejected. A valid/empty result is cached per target for 0.75 s to limit path queries.
- The movement branch selects the crossfire point when available, sets the arrival radius to 1.0 m, and leaves objective-priority/cover state logic intact. One-point nav paths are accepted for a bot already occupying its selected lane.
- Added match regressions for symmetric two-bot flank angles and ordered three-bot flank/center assignments. Final Godot Actions run **50057775346** passed import/parse, match/AI regression, map/pause regression and headless main-scene launch. No APK was built; Android device playtesting remains outstanding.

## Progress update — 2026-12-17 (mobile jump input safety)
- Root cause addressed: a touch event can invoke `request_jump()` between physics ticks, while crouch-jump clearance calls `PhysicsDirectSpaceState3D.intersect_shape()`. That query must be performed from the physics update, not directly from the input callback.
- `request_jump()` now sets `_jump_request_pending` only. `_physics_process()` consumes it, verifies standing-capsule clearance when crouched, performs the stand transition when safe, and starts `JUMP_BUFFER_SECONDS`. A blocked low-ceiling request clears the buffer; death and round reset clear pending, buffer and coyote timers.
- Regression tests cover the public player request and MobileControls jump-button path, confirming that neither mutates the physics-owned buffer synchronously, touch release does not discard the queued request, and following physics ticks consume it into a buffered or grounded jump.
- GitHub Actions run **50059227173** passed import/parse, match/AI regressions, map/pause regressions and headless main-scene launch. No APK was built. Android physical testing is still required to verify jump height, touch hit area and feel.

## Progress update — 2026-12-17 (mobile focus-loss input reset)
- `MobileControls._notification()` now releases every synthetic action on `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_WM_WINDOW_FOCUS_OUT`. This covers Android app backgrounding and window focus changes that can interrupt the finger lifecycle before a matching screen-touch release arrives.
- Regression coverage simulates held fire, aim, reload, crouch, use and grenade actions, plus active joystick/look touch ownership. It dispatches the app-focus-out notification and verifies all actions, touch IDs, action reference counts and joystick state are reset.
- The test no longer assumes a 0.16 s jump buffer must remain positive after two headless frames; it verifies the queued request was consumed, without coupling the result to CI frame duration.
- GitHub Actions run **50061315534** passed import/parse, match/AI regression, map/pause regression and headless main-scene launch. No APK was built; physical Android background/resume behavior remains untested.

## Progress update — 2026-12-19 (weapon range damage)
- Added configurable hitscan damage falloff to `WeaponBase`: full damage is retained through a weapon's falloff-start distance, then linearly tapers to a configurable minimum multiplier at maximum range.
- Headshot damage is now calculated after range falloff, so distant headshots retain the weapon's headshot multiplier without bypassing range balance.
- Added deterministic regression assertions for close-range full damage, midpoint interpolation, minimum long-range damage and long-range headshot scaling.
- Implementation commit: `bb96ae2`; regression commit: `f2a4c37`. Source and test files were fetched before editing; CI and Android device behavior have not yet been verified for these commits. No APK was built.


## Progress update — 2026-12-20 (helmet-aware armor)
- Player damage now distinguishes body hits from headshots when applying armor. Standard armor absorbs 50% of incoming damage; a purchased helmet absorbs 65% of headshot damage. Both consume the finite armor-point pool, and the minimum one-point health damage remains intact.
- Hitscan weapon damage now passes the resolved headshot flag into the player damage handler. Existing bot damage callers remain compatible because the new argument is optional.
- Added deterministic match regression assertions for torso armor and helmet-protected headshots.
- Commits: `89e529c` (player damage), `9709736` (regression checks), `e9e495a` (hitscan headshot propagation).
- Godot CI has not yet validated this change; no APK was built. This is code-level progression, not device acceptance.


## Progress update — 2026-12-20 (bot hit zones and armor parity)
- Fixed the helmet regression expectation: a 40-damage headshot with 65% absorption removes 26 armor points and 14 health, so the correct resulting health is 86, not 74.
- Bot hitscan resolution now classifies the actual collision point as a headshot and applies the same 4× headshot multiplier as the player's weapons. The result is passed to the target damage handler.
- Bots now support finite armor points and helmet-aware absorption using the same 50% body / 65% helmet-headshot ratios as the player. Existing three-argument `apply_damage` callers remain compatible.
- Added regression coverage for bot body armor, helmet headshots, depleted armor caps, bot-to-player headshots and bot body shots.
- Godot validation is triggered by the single combined commit; results are pending. No APK was built, and Android device behavior remains unverified.
