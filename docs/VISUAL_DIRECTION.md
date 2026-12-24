# Strike Flame — Visual Direction & Quality Contract

This document is the visual acceptance reference for every future UI, map, character, weapon and HUD pass. Read it together with `AI_HANDOFF.md` before making visual changes.

## North star

A premium, original, Android-first 3D tactical FPS. The target is the production feel of leading tactical shooters, not a literal copy of Counter-Strike assets or branding. The game must look intentional, readable and coherent at phone resolution.

## Reference composition

The concept board generated on 2026-11-30 and shown in the project conversation defines the intended direction:
- Main menu: dark industrial hangar, cinematic teal/cyan practical lights, a realistic fully equipped operator holding a rifle, restrained warm amber accents, strong STRIKE FLAME wordmark, clean left-side navigation and a clear primary play action.
- Match HUD: bright readable desert/stone combat lane, first-person rifle and hands visible in the lower center, compact minimap, centered team score and timer, legible ammunition/health/armor, separated touch controls with generous safe spacing.
- Map language: Mediterranean/desert architecture with distinct lanes, courtyards, rooftops, cover, elevation changes and clearly communicated A/B bomb sites. Strong silhouettes and readable sightlines; no overlapping or merged geometry.
- Palette: deep navy/charcoal foundations, cyan/teal interaction highlights, restrained amber for economy/attention, natural sand/stone/olive world materials. Avoid excessive neon and clutter.

## UI acceptance criteria

- Landscape-first layout; safe-area aware and tested at phone aspect ratios.
- Main menu is a real scene, not a static mockup. The operator should eventually be a rotatable 3D character with a proper animation/lighting setup.
- Mode and map selection must affect the actual match, not merely change labels.
- Navigation is compact and hierarchical: Play, Inventory, Market, Settings. Keep map/mode selection in the play flow.
- Every interactive element has a clear icon/label, pressed/disabled states and touch feedback.
- No fullscreen overlay may trap the player; every modal has a visible close/back action.
- HUD controls must never overlap critical information or each other. Respect thumb zones and screen edges.
- Typography must remain legible on a 6.8-inch phone; avoid tiny labels and excessive text.

## 3D art acceptance criteria

- No primitive cubes/capsules as final character, weapon, prop or environment art.
- Real PBR materials, coherent texel density, baked/efficient lighting where suitable, collision that matches visible geometry, and intentional silhouettes.
- First-person weapon and hands must be visible, aligned to camera, animated and not detached/floating.
- Maps need distinct architectural themes, strong landmarks, plausible scale, clean collision, baked navigation and clear combat routes.
- Temporary greybox is allowed only during blockout and must be replaced before a quality milestone is called complete.
- All imported assets must have a recorded source, author, license and attribution in `docs/ASSET_CREDITS.md`.

## Gameplay acceptance criteria

- Movement, look, fire, reload, jump, crouch, weapon switching and buy interaction all work on device.
- 2v2 and 5v5 create the correct team roster and round rules.
- Bots navigate the selected map, spread across tactical routes, use cover and bomb objectives, and do not bunch up or stand idle.
- Death, spectator, round reset, economy, bomb outcomes, halftime and overtime work end-to-end.
- No online feature is allowed to delay completion of a reliable offline match.

## Quality gates

Do not mark a feature complete because it parses or appears in a menu. Require:
1. Correct scene/data integration.
2. Godot import and headless validation.
3. Regression tests for affected gameplay rules.
4. Android export at deliberate checkpoints.
5. Real-device verification for touch, rendering, layout, performance and playability.

## Image asset status

The generated cinematic concept collage is present in the conversation as the visual target. The current GitHub connector supports text/blob operations but does not expose a binary upload handoff from the generated image file in this session. Therefore this document records the exact visual direction without pretending that a PNG/JPG has been committed. Add the original high-resolution concept image under `assets/reference/strike_flame_concept.jpg` when a binary upload route is available; keep it as reference-only and do not package it into the Android APK.

## Additional reference — Critical Ops-style lobby composition (2026-12-05)
The owner supplied a landscape lobby screenshot and requested a close layout/color/placement match. This is a second, more specific reference for the main menu hub. Keep the original STRIKE FLAME identity and original operator artwork; do not copy Critical Ops logos, exact character artwork, event art or monetization marks.

- Narrow near-black vertical icon rail on the far left.
- Profile/avatar and player progress at the upper-left of the content area; friends list directly below it in a muted slate panel.
- Large central operator presentation with a dark desaturated blue/steel background.
- Top-right credits/currency readout.
- Right-side stacked promotional cards: blue event card, two compact event/pass tiles, then magenta shop card.
- Bottom-right dark game-mode selector directly above a large bright green PLAY button.
- Match the screenshot's proportions and alignment on landscape phones/tablets. Keep controls touch-friendly and preserve the established 3D operator requirement.
