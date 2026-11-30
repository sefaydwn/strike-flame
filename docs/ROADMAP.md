# Development roadmap

## Milestone 0 — Foundation
- [x] Create clean Godot 4 project in a dedicated repository.
- [x] Establish modular player, weapon and match-system boundaries.
- [ ] Validate project import and scene startup in CI.
- [ ] Verify reproducible Android debug APK export.

## Milestone 1 — Playable FPS vertical slice
- [ ] Touch joystick and independent look region.
- [ ] Fire, reload, jump and crouch controls with safe-area layout.
- [x] Rifle/pistol switching with independent ammo and mobile touch action.
- [ ] First-person weapon model, recoil, hit confirmation and damage feedback.
- [ ] One small, fully navigable test arena with collision and clear sightlines.

## Milestone 2 — Complete offline match
- [ ] MR12 regulation, half-time side swap and overtime rules.
- [ ] Buy phase only between rounds; $800 starting pistol round economy.
- [ ] Bomb plant/defuse, round-end conditions and full-match results.
- [ ] Death spectator state; respawn only at the next round.
- [ ] Teammate and opponent bot navigation, tactics and team formations.
- [ ] 5v5 and 2v2 presets.

## Milestone 3 — Maps and presentation
- [ ] Dust II-inspired original tactical layout.
- [ ] Inferno-inspired original tactical layout.
- [ ] Sandyard and Vertigo original layouts.
- [ ] Distinct material sets, lighting, props, landmarks and map callouts.
- [x] Dust II first-pass facade trim, architectural panels and A/B site signage (visual greybox dressing only).
- [ ] Operator showcase, concise main menu, mode/map selection and settings.

## Milestone 4 — Progression and polish
- [ ] Weapon inventory, skins, cases and local progression data.
- [ ] Audio, animation, VFX, performance profiles and accessibility.
- [ ] Device testing on mid-range and flagship Android hardware.

A milestone is not complete merely because scripts exist. It must pass automated validation and the relevant in-game acceptance checks.
