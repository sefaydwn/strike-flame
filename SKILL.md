# SKILL.md — Strike Flame Agent Skill Catalog

Root index for Strike Flame's **3-tier Progressive Disclosure** agent skills. This file is **not** auto-loaded into every prompt (`0` always-on tokens); agents load only the domain skill they need via `lookup_skill`.

## Why This Setup Cuts Token Usage
Always-on instruction files are paid on **every single message**. Putting full runbooks inside `AGENTS.md` or `GEMINI.md` wastes thousands of tokens per turn and degrades adherence.

| Tier | Files | Token Cost | Purpose |
| :--- | :--- | :--- | :--- |
| **Tier 0 — Lean Core** | [AGENTS.md](./AGENTS.md), [GEMINI.md](./GEMINI.md) | ~1,600–2,000 tokens (always on) | Project map, large-file line-range index, hard guardrails, token protocol, skill router. Zero duplication. |
| **Tier 1 — Skill Index** | YAML frontmatter in `.agents/skills/*/SKILL.md` | ~60 tokens/skill (~180 total) | Name + trigger description only so Gemini knows *when* to activate each skill. |
| **Tier 2 — Domain Runbooks** | `.agents/skills/<name>/SKILL.md` | Loaded on demand via `lookup_skill` | Deep checklists, exact recipes, and engine gotchas for one domain at a time. |
| **Tier 3 — Zero-Token Helpers** | [tests/smoke_test.gd](./tests/smoke_test.gd), `tools/*.py` | Execution output only (1-line pass) | Deterministic checks and Blender/OpenUSD pipelines run without reading their source into context. |

## Registered Workspace Skills

| Skill | Path | Scope & Trigger |
| :--- | :--- | :--- |
| **`godot-fps-gameplay`** | [.agents/skills/godot-fps-gameplay/SKILL.md](./.agents/skills/godot-fps-gameplay/SKILL.md) | 3Cs feel, `WeaponDB` ballistics/wallbang, `CombatBot` AI & 18-bone procedural IK, GDScript 4.5 strict typing, mobile perf hooks, headless smoke test & APK version bumps. |
| **`so2-mobile-ui`** | [.agents/skills/so2-mobile-ui/SKILL.md](./.agents/skills/so2-mobile-ui/SKILL.md) | Standoff 2-inspired dark slate-indigo glass lobby & HUD, 3D weapon card grids, zero minimum-size inflation, `frosted_glass.gdshader` budget, touch ergonomics & economy separation. |
| **`usdz-blender-pipeline`** | [.agents/skills/usdz-blender-pipeline/SKILL.md](./.agents/skills/usdz-blender-pipeline/SKILL.md) | Two-phase OpenUSD (`pxr`) + sanitized Blender 4.0.2 USDZ→GLB conversion, CS2 humanoid rigging, GLB trimesh map setup, radar JSON, navmesh baking & Cycles 3D UI cards. |

## Researched Game-Dev Practices Built In
Synthesized from Godot 4 agent-skill patterns (`AGENTS.md` standard, `awesome-gamedev-agent-skills`, Gemini CLI / Antigravity progressive disclosure guides):

1. **3Cs & Mobile FPS Feel** *(Character, Camera, Controls)*: Immediate touch swipe response plus zero-loss `aim_smoothing` (clamped pitch buffer cleared at `±84°`), gentle `~10°` target slowdown, spring-damped viewpunch recoil, and crisp ADS/scope FOV interpolation.
2. **Combat Telegraphing & Fair Hitboxes**: Spatial surface-aware footsteps (`concrete`/`sand`/`wood`/`metal`), pooled tracers/sparks/casings (`FXPool`), crouch-synchronized bot capsule height and `get_headshot_height()`, and directional knockback death falls (`+84°` back / `-86°` forward).
3. **Mobile GL Compatibility Frame & VRAM Budget**: Fixed `1280×720` (`canvas_items`, `expand`), `msaa_3d=0`, zero-shader `apply_lite_glass()` on active HUD (`make_fullscreen_blur()` only on hidden modals), `effect_detail`-scaled smoke puffs (`10/13/16`) and sparks, `512px–1024px` PBR textures, and `assets/` kept `<= 75 MB` (`~68 MB` with 7 GLB maps).
4. **Data-Driven Design & Deterministic Headless Loop**: Single source of truth in `WeaponDB`, user-supplied 3D maps only (`SandstoneMap` + `ImportedMap` — never procedural maps), automatic `_move_and_step` stair climbing, and one-command headless verification via `tests/smoke_test.gd` (mirrored by `.github/workflows/godot-validate.yml` on every push to `main`).
5. **Living Repo Memory**: Whenever a new bug pattern or pipeline pitfall is solved, add **one terse rule** to the matching Tier-2 skill—not a paragraph to `AGENTS.md`.

---
name: godot-gdscript-patterns
description: Master Godot 4 GDScript patterns including signals, scenes, state machines, and optimization. Use when building Godot games, implementing game systems, or learning GDScript best practices.
---

# Godot GDScript Patterns

Production patterns for Godot 4.x game development with GDScript, covering architecture, signals, scenes, and optimization.

## Use this skill when

- Building games with Godot 4
- Implementing game systems in GDScript
- Designing scene architecture
- Managing game state
- Optimizing GDScript performance
- Learning Godot best practices

## Do not use this skill when

- The task is unrelated to godot gdscript patterns
- You need a different domain or tool outside this scope

## Instructions

- Clarify goals, constraints, and required inputs.
- Apply relevant best practices and validate outcomes.
- Provide actionable steps and verification.
- Follow strict GDScript example style: avoid inferred assignment and declare variables, constants, parameters, and return types explicitly.
- If detailed examples are required, open `resources/implementation-playbook.md`.

## Resources

- `resources/implementation-playbook.md` for detailed patterns and examples.
