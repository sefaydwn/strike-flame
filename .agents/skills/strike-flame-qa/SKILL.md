---
name: strike-flame-qa
description: >-
  Token-saving GDScript symbol/line-range navigation, pre-commit static lint,
  Godot 4.5 clean-code refactoring patterns, and smoke/CI preflight checks for
  Strike Flame. Use before reading large scripts (>250 lines), when
  refactoring/debugging GDScript, or before committing and pushing changes.
---

# Strike Flame Code Quality, Token-Saver Navigation & Preflight QA

Zero-token helper workflow and GDScript 4.5 quality rules to avoid full-file reads and catch regressions before booting Godot or pushing to CI.

## 1. Zero-Token Code Navigation (`scripts/gd_index.py`)
Never guess line numbers or read `main_menu.gd` / `hud_controller.gd` / `player_controller.gd` / `combat_bot.gd` whole.
- Outline all `class_name`, `signal`, `enum`, and `func` line ranges in one file:
  `python3 .agents/skills/strike-flame-qa/scripts/gd_index.py scripts/ui/hud_controller.gd`
- Locate a symbol across `scripts/` and `tests/` (capped at 40 hits):
  `python3 .agents/skills/strike-flame-qa/scripts/gd_index.py --find select_player_team`
- List `.gd` file line counts to spot large files needing sliced `view_file`:
  `python3 .agents/skills/strike-flame-qa/scripts/gd_index.py --summary`
- Then call `view_file(StartLine, EndLine)` for only the exact function slice.

## 2. Sub-Second Static Preflight & Smoke Runner (`scripts/preflight_check.py`)
Run before every commit (zero-token summary output):
- Static checks only (<0.3s):
  `python3 .agents/skills/strike-flame-qa/scripts/preflight_check.py`
- Static checks + headless Godot smoke test (<10s):
  `python3 .agents/skills/strike-flame-qa/scripts/preflight_check.py --smoke`

Checks enforced automatically:
1. Unwrapped `:=` on `Variant` (`dict.get(...)`, `node.get_meta(...)`, `JSON.parse_string(...)`, `dict["key"]` without `as` / `int()` / `float()` / `str()`).
2. `assets/ui/cards/` PNG assigned to `.icon =` (prevents `420×240` layout inflation).
3. Missing or orphaned `.import` sidecars under `assets/` and `assets/` size `<= 75 MB`.
4. Forbidden `docs/ASSET_POLICY.md` absence check and `export_presets.cfg` version readout.

## 3. Godot 4.5 Clean-Code & Refactoring Guardrails
- **Explicit Types Everywhere:** Annotate variables, function parameters, and return types; never rely on `:=` when the RHS is `Variant`.
- **Signal-Down / Call-Up Decoupling:** Keep `MatchManager -> HUDController` and `GameSettings -> consumers` strictly signal-driven; do not couple UI nodes back into gameplay state loops.
- **Hot-Path Zero-Allocation:** Avoid per-frame `load()`, `ShaderMaterial.new()`, `StandardMaterial3D.new()`, or unpooled node instantiation inside `_process` / `_physics_process`. Reuse pools (`FXPool`, `_card_tex_cache`) and check `is_instance_valid(node)` after any `await` or timer callback.
- **Minimal Blast Radius on Large Scripts:** Extract pure helpers locally before rewriting call sites; preserve existing Turkish copy, comments, and `tests/smoke_test.gd` contracts.
- **Lock Every Fix With a Test:** Any gameplay, spawn, hitbox, UI layout, or navigation bugfix should add a deterministic check to `tests/smoke_test.gd`.

## 4. Release & CI Discipline
1. Keep `git` and `gh` in separate shell commands.
2. Push to `main` and confirm `godot-validate.yml` passes (`gh run list --workflow godot-validate.yml -R sefaydwn/strike-flame --limit 3`).
3. Trigger `gh workflow run android-apk.yml -R sefaydwn/strike-flame --ref main` **only** when gameplay, UI, asset, or `export_presets.cfg` changes affect the APK (skip for docs/rules/skills/ignore-only commits).
