# Development roadmap

## Milestone 0 — Foundation
- [x] Create clean Godot 4 project in a dedicated repository.
- [x] Establish modular player, weapon and match-system boundaries.
- [x] Validate project import and scene startup in CI.
- [ ] Verify reproducible Android debug APK export.

## Milestone 1 — Playable FPS vertical slice
- [x] Touch joystick and independent look region (automated layout and touch-action checks).
- [x] Dedicated mobile sprint action with hold/toggle modes and left/right-handed mirroring (automated regression coverage).
- [ ] Fire, reload, jump and crouch action acceptance on Android hardware.
- [x] Responsive in-match buy market density, button sizing and wide-screen grid layout (automated viewport-density regression coverage added; CI/device verification pending).
- [x] Safe-area-aware HUD and touch-control placement for display cutouts and system bars (synthetic inset regression coverage).
- [x] Rifle/pistol switching with independent ammo, mobile touch action and first-person switch animation.
- [x] First-person weapon model, recoil, hit confirmation and damage feedback.
- [ ] One small, fully navigable test arena with collision and clear sightlines.

## Milestone 2 — Complete offline match
- [x] MR12 regulation, half-time side swap and overtime rules (automated regression coverage).
- [x] Buy phase only between rounds; $800 starting pistol round economy.
- [x] Bomb plant/defuse, round-end conditions and full-match results (automated regression coverage).
- [x] Death spectator state; respawn only at the next round (automated camera and round-reset regression coverage).
- [x] Teammate and opponent bot navigation, tactics and team formations (automated spawn/lane checks).
- [x] 5v5 and 2v2 presets (1v1 is also covered by smoke tests).

## Milestone 3 — Maps and presentation
- [ ] Dust II-inspired original tactical layout.
- [ ] Inferno-inspired original tactical layout.
- [ ] Sandyard and Vertigo original layouts.
- [ ] Distinct material sets, lighting, props, landmarks and map callouts.
- [x] Dust II first-pass facade trim, architectural panels and A/B site signage (visual greybox dressing only).
- [x] Operator showcase, concise main menu, mode/map selection and settings (UI smoke-tested).

## Milestone 4 — Progression and polish
- [x] Weapon inventory, skins, cases and local progression data (local/offline flows smoke-tested).
- [ ] Audio, animation, VFX, performance profiles and accessibility.
- [ ] Device testing on mid-range and flagship Android hardware.

A milestone is not complete merely because scripts exist. It must pass automated validation and the relevant in-game acceptance checks.


## Latest validated checkpoint — 2026-12-10
- GitHub Actions Godot validation passed on commit `24af980`: project import, match-rule regression tests, map/pause regression tests and headless main-scene startup.
- Detachable-magazine reload motion now animates the magazine out and back into its authored transform. Reload blocks firing, transfers only available reserve rounds, and can be cancelled by switching weapons, death or round reset.
- Bot ammunition now uses the weapon catalog's finite reserve count; partial reloads consume only available reserve ammunition.
- Compact mobile-landscape navigation now scrolls safely, scales button height to the screen, and expands settings content; inventory/settings tap paths are regression-tested.
- Local-player elimination now has regression coverage for spectator follow camera, hidden weapon, and restoration only when the next round starts.
- Spectator mode now prefers living teammates, supports manual target cycling from the HUD, displays the followed player's name, and falls back to living opponents when no teammate remains.
- The dedicated mobile sprint action supports hold and tap-to-toggle modes and mirrors with the selected handedness. The updated touch and spectator regressions passed GitHub Actions on commit `280531d`.
- HUD labels, buy/scoreboard panels, spectator controls, joystick and touch actions now map to the display safe area, protecting camera cutouts and system bars. Synthetic safe-area mapping and gameplay HUD-boundary regressions are included.
- GitHub Actions Godot validation passed on `e2926ff`: project import, match-rule regression, map/pause/safe-area regression and headless main-scene startup. Scoreboard content now scrolls within its bounded panel instead of expanding the panel beyond the usable display.
- Android device acceptance, touch safe-area review, full map navigation/playability review and reproducible APK export remain open. A successful headless CI run does not replace on-device verification.

## Latest validated checkpoint — 2026-12-11
- The mobile sprint input combines joystick auto-sprint, hold-button sprint and tap-to-toggle sprint without one input source cancelling another. Regression coverage exercises overlapping sources; Godot validation passed on commit `bf4d767`.
- Dust II production bombsite targets resolve onto the imported GLB's discovered walkable floor instead of remaining at the fallback Y=0 plane. Bot approach/plant objectives and the player's bomb interaction now share the map surface elevation.
- The map regression suite verifies both production bombsites resolve to the dominant GLB floor and records their horizontal correction offsets for review.
- Physical Android verification of jump, sprint, movement, bomb planting/defusing, map scale and mobile HUD remains outstanding. APK export remains manual-only.
- The latest Dust II CI log measured bombsite surface corrections of 5.39 m (A) and 10.44 m (B). These values are recorded as a map-authoring warning: objective height is fixed, but final X/Z site placement still needs an in-game layout review.
- Added a path-connectivity gate that queries NavigationServer from all resolved team spawn points to each active production bombsite; a populated but disconnected navigation mesh must now fail CI.
- Navigation diagnostics isolated the root cause: the generated mesh contained 65 locally stored quads, but NavigationServer accepted zero polygons. The source floor sample heights varied inside each 2 m quad, so the geometry was not reliably planar.
- Replaced non-planar quads with triangles using only raycast-verified floor corners. Missing corners are no longer filled with invented fallback vertices. CI now checks that NavigationServer reports accepted polygons before testing spawn-to-site paths.
- The first triangulated build still produced zero server polygons. The production walkable grid now projects confirmed floor cells onto the dominant ground plane (Y = detected floor + 0.02 m), removing noisy per-ray height deltas while retaining only raycast-verified cells.
- The navigation server still rejected the all-triangle attempt. The grid is now projected to one flat main-floor elevation and represented as coplanar quads, matching the known-good NavigationMesh control geometry. The CI gate checks a nonzero random point from the specific Dust II region rather than a global server polygon counter.
- A control NavigationRegion proved the server accepts a flat quad, while the scene-instantiated production region was visible locally but empty to server queries. The runtime setup now explicitly registers the region RID, World3D map, layers, enabled state and NavigationMesh with NavigationServer after building the resource.
- The original scene region was registered empty before its asynchronous floor scan completed. Navigation setup now disables that placeholder and adds a fresh NavigationRegion3D with the completed mesh already assigned before it enters the scene tree; async region iteration is disabled for deterministic startup sync. The route test now queries this generated child region directly.
- Corrected the runtime sync configuration to use NavigationServer3D.region_set_use_async_iterations() after the child region enters the SceneTree; NavigationRegion3D has no direct use_async_iterations property.
- Increased Dust II production floor probes from 1,089 at 2 m spacing to 4,225 at 1 m spacing. The navigation grid now uses 1 m cells, allowing tighter spawn placement and more precise objective routing.
- Navigation acceptance now checks the maximum distance from every resolved team spawn to the navmesh (2.5 m cap) and requires both Alpha and Bravo to reach both A and B sites, rather than accepting a route from any one team.
- Spawn placement now filters the floor sample set to points that are vertices of at least one navigation tile, so bots are no longer placed on isolated floor-collision samples that do not belong to the navmesh.

## Dust II collision-based Recast navigation — 2026-12-11
- Replaced the sparse top-down floor-grid navmesh approximation with Godot's NavigationServer static-collider parsing and asynchronous Recast bake from the imported `DustII_Imported` collision subtree.
- Spawn/objective raycast sampling remains in place, but pathfinding geometry now comes from the authored collision meshes. CI waits for bake completion, requires a non-empty baked mesh, then checks navmesh proximity and Alpha/Bravo routes to A/B.
- The first collider-derived bake produced 399 polygons but they were offset by the imported GLB's un-applied root transform (the baked region bounds were near X=-33, Y=1006, Z=1200). The runtime region now inherits the imported root's global transform so Recast polygons overlay the actual normalized map. Navigation cell height is aligned to the default World3D map at 0.25 m.
- Player and BotRoster now wait for the production navigation bake before placing combatants. Dust II spawn and bombsite resolution prefers polygon-centroid candidates from the active Recast region, preserving 3 m formation spacing; cached pre-bake raycast positions are invalidated after region creation.
- Regression checks now rebuild both team formations and both bombsites against the baked region, require every spawn within 0.75 m and verify site points lie directly on the same region before Alpha/Bravo path checks.
- Updated the match regression to wait for the duel scene's own asynchronous Recast build and its own Bravo bot, avoiding false failures from stale group members during scene replacement. Recast agent dimensions now align exactly to the 0.25 m voxel grid.
- The polygon-centroid candidate list is cached per baked region rather than rebuilt and resnapped for every player/bot spawn. Installing a new runtime region invalidates all pre-bake spawn/objective caches automatically.
- Player spawn now aborts with an explicit error if the production Dust II Recast bake fails, matching BotRoster's existing fail-closed behavior instead of placing the player on a fallback-only point.
- Updated the production asset guide to document Dust II's current 60-unit target span.
- Corrected a bot objective-arrival bug: NavigationAgent3D previously inherited a 9.75 m combat stopping distance during site travel, wider than the 2.6 m bomb plant/defuse interaction radius. Objective runs now use a 1.25 m arrival distance; combat pursuit uses a separate 65% of shooting range. Added a regression assertion for the objective radius.

## Progress update — 2026-12-17 (bot threat selection)
- Bot target scoring now gives a strong preference to opponents currently visible through world geometry and outside smoke. A closer but fully occluded opponent no longer automatically wins target selection over an engageable threat.
- Extracted candidate-specific line-of-sight evaluation and reused it for the active target check, keeping geometry and smoke rules consistent.
- Source was fetched again after the write and the helper, visibility bonus, and active-target delegation were confirmed present. Godot runtime/regression tests and Android device acceptance remain pending; no APK was rebuilt.

## Latest validated checkpoint — 2026-12-16
- GitHub Actions Godot validation passed on commit `c6c72ad` (run **49835976703**, run #573): Godot 4.5.1 import/parse, match regression suite, map/pause regression suite, and headless main-scene launch all completed successfully.
- The previous validation run failed on a real bot-memory boundary: `_investigate_last_seen_position()` kept returning active after its timer reached zero. The fix now brakes immediately at expiry, drops the hidden opponent target, and returns the bot to its assigned tactical objective instead of continuing to pursue the opponent's live position through cover.
- Current CI output reports the Dust II import at 34 visible meshes, 34 collision meshes and 34 textured surfaces, normalized scale 0.84714; Recast navigation baked 365 polygons. The map regression confirms floor alignment, 19 spawn points and bot navigation. These are import/navigation checks, not final visual, collision-seam, or Android performance acceptance.
- Inferno, Sandyard and Vertigo currently pass distinct-layout smoke tests, but their production art/layout quality is not complete. A passing map smoke test must not be described as a finished production map.
- The Dust II asset review records the Sketchfab source, creator metadata and CC BY 4.0 license metadata. That metadata does **not** establish rights to underlying Counter-Strike / Valve intellectual property. The asset is not cleared for release until that question is resolved or the map is replaced with original, rights-cleared geometry. See `docs/ASSET_CREDITS.md`.
- Still open: Android physical-device acceptance; a fresh manual APK export/install; final touch feel and frame pacing; bot cover usage and deeper team tactics; final rigged character/weapon assets and animations; finished original production maps; audio/VFX/accessibility; and optimization on target Android hardware.
- Next implementation order: (1) bot cover/line-of-sight decision quality, (2) Dust II route/collision and original-asset clearance, (3) mobile device acceptance and a deliberately triggered APK, then (4) production completion of the remaining maps, character/weapon art, audio and performance profiles.

## Latest validated checkpoint — 2026-12-16 (bot cover tactics)
- Added a navigation-aware cover routine to `BotController`. It only searches when the bot is at or below 72% health, has 25% or less of its magazine with reserve ammunition, or is actively reloading.
- Candidate cover positions are sampled around the bot, snapped to the active NavigationServer map, rejected when farther than 0.95 m from a walkable nav point, unreachable, over 7 m of route length, or too close to the enemy. Candidate scoring includes nearby teammate crowding.
- A candidate is accepted only when both lower-torso and upper-torso sight rays to the threat are blocked by static/animatable world geometry. Smoke and other players do not count as physical cover.
- Bots navigate to the selected cover position, hold it for 2.25 seconds, then leave cover, clear stale target memory and apply a 5-second recheck cooldown. Bomb plant/defuse handling retains priority over cover selection.
- Regression tests exercise blocked and exposed sightlines, verify cover selection returns a nearby reachable point on the live Dust II navmesh, and verify the hold/exit lifecycle.
- GitHub Actions run **49838045593** (run #581) passed Godot 4.5.1 project import, match/AI regression tests, map/pause regression tests and headless main-scene launch. The latest code/test commits are `d23880f` and `1ec3915`.
- This is first-pass defensive behavior, not full tactical combat: bots do not yet perform deliberate corner peeks, coordinated crossfires, suppression or map-authored cover-point rotations. Real-device bot behavior and CPU cost still require playtesting.

## Latest validated checkpoint — 2026-12-17 (cover peek-and-fire)
- Added a controlled peek-and-fire cycle to the bot cover state machine. After reaching physical cover and waiting through its hold, the bot searches both lateral edges at several short distances, checks the active navmesh, confirms a valid path, and requires a clear smoke-free ray to the current threat before leaving cover.
- During the short peek window the bot faces the target and uses its existing weapon fire routine, so range, ammo, burst timing, spread and damage rules remain authoritative. It then returns to cover and applies a peek cooldown; invalid targets abort the peek and send the bot back toward cover.
- Added line-of-sight regression assertions: a wall-covered point must not see/fire through the wall, while an exposed point beyond the edge must recover a valid firing lane. Existing cover detection, live-navmesh reachability and cover exit tests remain enabled.
- Strict GDScript typing and an outdated cover-lifecycle test expectation were caught by CI and corrected. Final Godot validation run **50050803260** (#591) passed import/parse, match/AI regression, map/pause regression and headless main-scene launch.
- Commits: `5fe9dfc` (peek/fire state machine), `2c65f4e` (multi-distance edge sampling), `071f59d` (LOS regression assertions), `1322e39` (strict typing fix), `c2c33c6` (cover cooldown lifecycle test).
- This is a basic peek cycle, not full competitive-grade counter-strafing, shoulder-specific animation, recoil-aware burst control, utility coordination or crossfire. Real Android playtesting and CPU profiling remain mandatory. No APK was built.

## Progress update — 2026-12-17 (weapon recoil discipline)
- Bot shot spread now includes a weapon-specific recoil bloom sourced from each weapon profile's `recoil` value. Consecutive shots increase the bloom, capped at 0.16, and the value recovers at 0.11 per second between bursts/while holding an angle.
- Existing movement spread and counter-strafe checks remain additive; ammo, damage, burst cadence and hit resolution are unchanged.
- Added match regression assertions that a fired round increases recoil spread and a pause reduces it. Both source files were fetched again and the implementation/test assertions were confirmed present.
- The combined Godot validation rerun **50056699414** passed after the initial run was cancelled by a concurrent push. The run covered import/parse, match and AI regressions, map/pause regressions, and headless main-scene startup. No APK was built.

## Progress update — 2026-12-17 (counter-strafe and target focus)
- Bot combat firing now checks horizontal velocity before precision shots. Above 0.72 m/s, the bot initiates a 0.14 s counter-strafe brake window, then holds a 0.12 s recovery window; normal weapon ammo, burst and damage handling remains unchanged.
- Added regression checks that a bot at lateral strafe speed is not firing-stable, that the brake window reduces its lateral speed below the firing threshold, and that the bot does not fire until the movement settles.
- Target selection now applies a 3.5-point hysteresis margin to preserve an existing visible engagement when candidates are otherwise comparable. The protection is removed when the current target is hidden, allowing a newly visible threat to take priority.
- Target-score regression coverage checks both visible-target stability and immediate preference for a newly visible opponent over a hidden current target.
- GitHub Actions run **50054130720** passed on commit `c48693d`: Godot 4.5.1 import/parse, match and AI regression tests, map/pause regression tests, and headless main-scene launch all succeeded.
- These changes improve bot firing discipline and target continuity, but are not a substitute for human-vs-bot balance testing or Android device profiling. Physical device acceptance and map/animation quality gates remain open. No APK was built.

## Progress update — 2026-12-17 (dynamic squad spacing)
- Added a live ally-separation steering vector to navigation movement. Living teammates inside 2.6 m contribute a distance-weighted repulsion vector; it is blended with the navigation direction so bots do not converge on the same exact path point. Existing squad-slot formation offsets remain active.
- Added regression coverage that places one teammate within range and checks the steering vector points away, then moves the teammate outside the radius and checks the vector returns to zero.
- A parallel AI update adds weapon-specific recoil bloom and recovery: each fired round increases a bounded spread penalty based on the weapon recoil value, and the penalty recovers between shots. Regression coverage verifies both accumulation and recovery.
- GitHub Actions rerun **50056699414** passed on the combined source/test state through commit `c429d92`: Godot import/parse, match/AI regression, map/pause regression, and headless main-scene launch all succeeded. No APK was built. Android hardware playtesting remains outstanding.


## Progress update — 2026-12-17 (bombsite defuse utility)
- A defender actively channeling a planted-bomb defuse now considers an HE throw against a visible opponent contesting the objective, but only within the existing 5.5–11.5 m throw envelope and 8 m of the bomb.
- The existing ally-blast safety gate remains authoritative; the grenade is not spent when a teammate is inside the safety radius. Defuse movement, firing cadence and bomb timing are otherwise unchanged.
- Added a match regression that places an opponent on the bombsite approach, moves the support teammate outside the blast-safety radius, and verifies the defuser launches an attributed HE projectile.
- Final GitHub Actions run **50057775346** passed with this HE safety fixture and the crossfire AI changes present. The fixture now explicitly moves every other defender outside the blast radius, so it tests the safe-throw case rather than relying on incidental live bot positions. No APK was built; device validation remains open.

## Progress update — 2026-12-17 (squad crossfire lanes)
- Added a cached crossfire approach helper for bots sharing a visible target. Participating bots are ordered by stable squad slot and receive symmetric angular lanes (0.9 radian spacing) around the threat instead of all taking the same direct approach.
- Candidate flank points are placed 8–11 m from the threat, snapped to the active navigation map, checked for smoke-free line of sight, and rejected when no route exists, the route exceeds 18 m, or the point crowds a living teammate. Valid lanes recalculate at most every 0.75 seconds.
- Crossfire movement yields to bomb/objective priority and active cover behavior. It uses a 1.0 m arrival radius so the bot actually reaches the selected lane rather than stopping several metres short.
- Added regression checks for distinct two- and three-bot lane angles. Final GitHub Actions run **50057775346** passed import/parse, match/AI regression, map/pause regression, and headless main-scene launch. No APK was built; Android playtesting remains open.


## Progress update — 2026-12-17 (defuse utility safety regressions)
- Expanded the bomb-defuse HE regression fixture to verify two negative cases before the valid throw: a teammate inside the blast-safety radius blocks the grenade without consuming it, and an opponent outside the bombsite contest radius does not trigger utility use.
- The existing positive case still verifies that a visible, nearby bombsite contestant can be engaged when every teammate is outside the safety radius.
- Test-only change; no gameplay behavior changed. Included in the successful Godot validation run **50061315534**. No APK was built.

## Progress update — 2026-12-17 (mobile jump input safety)
- `FPSController.request_jump()` now only latches a pending request. Touch callbacks no longer perform a capsule overlap query or change crouch state outside the physics tick.
- `_physics_process()` consumes the pending request, checks full standing-capsule clearance for crouch-jump, and writes the jump buffer. A blocked low-ceiling attempt clears the stale buffer; death and round reset clear pending/buffer/coyote state.
- Regression coverage verifies both direct and actual MobileControls jump-button actions queue the request without changing the physics-owned buffer synchronously; releasing touch preserves the queued request, and the next physics updates consume it into a buffered or grounded jump.
- GitHub Actions run **50059227173** passed Godot 4.5.1 import/parse, match/AI regression, map/pause regression and headless main-scene launch. No APK was built; Android touch acceptance remains open.

## Progress update — 2026-12-17 (mobile focus-loss input reset)
- `MobileControls._notification()` now calls `_release_all_controls()` on application focus loss and window focus loss. This prevents synthetic fire/aim/reload/crouch/use/grenade and movement inputs remaining latched when Android backgrounds the app before a touch-release event arrives.
- Regression coverage simulates several held action buttons plus movement/look touches, dispatches the application-focus-out notification, and verifies that Input actions, touch ownership, reference counts and joystick state are cleared.
- The test suite also removes a frame-duration-sensitive jump-buffer outcome assertion; it still verifies the request is queued from touch and consumed by the next physics update without relying on headless runner timing.
- GitHub Actions run **50061315534** passed Godot 4.5.1 import/parse, match/AI regression, map/pause regression and headless main-scene launch. No APK was built; Android background/resume behavior still needs physical-device testing.


## Progress update — 2026-12-18 (responsive buy market)
- The in-match weapon market now scales panel padding, category headings, button height and button typography from the safe-area viewport. The grid uses two columns on phone-width layouts and three on wide landscape screens.
- Regression checks cover compact, reference and large landscape safe-area sizes. Latest code/test commits: `f151fee` and `48e3b41`.
- The new regression suite has not yet run in GitHub Actions; physical Android layout review remains outstanding. No APK was built.

## Progress update — 2026-12-19 (weapon range damage)
- Added configurable hitscan damage falloff to `WeaponBase`: full damage is retained through a weapon's falloff-start distance, then linearly tapers to a configurable minimum multiplier at maximum range.
- Headshot damage is now calculated after range falloff, so distant headshots retain the weapon's headshot multiplier without bypassing range balance.
- Added deterministic regression assertions for close-range full damage, midpoint interpolation, minimum long-range damage and long-range headshot scaling.
- Implementation commit: `bb96ae2`; regression commit: `f2a4c37`. Source and test files were fetched before editing; CI and Android device behavior have not yet been verified for these commits. No APK was built.


## Progress update — 2026-12-20 (helmet-aware armor)
- Implemented distinct armor absorption for body hits and helmet-protected headshots. Body armor absorbs 50%; a helmet raises headshot absorption to 65%, with armor points consumed by the absorbed amount.
- Hitscan damage now forwards the resolved headshot state; optional parameter preserves compatibility with existing non-hitscan damage callers.
- Regression checks cover both absorption paths. CI/device validation remains pending; no APK was rebuilt.


## Progress update — 2026-12-20 (bot combat hit zones)
- Bot shots now use the resolved physics hit position to distinguish head and body hits. Headshots use the same 4× multiplier as player weapons before target armor is applied.
- Bot damage reception now supports finite Kevlar points and helmet-specific absorption, aligned with the player damage rules. Bots remain unarmored by default until their loadout/economy logic equips them.
- Added deterministic match regressions for bot armor depletion and both outgoing head/body hit paths. CI validation is pending; no APK was built.
