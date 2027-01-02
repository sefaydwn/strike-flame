# GEMINI.md — Token Discipline & Skill Router

Pairs with [AGENTS.md](./AGENTS.md) (do not duplicate rules across both files). Follow strictly every turn to save context tokens and maximize shipped work.

## Token-Efficiency Protocol
1. **Slice-Only Reads:** For files `>250` lines, check the line index in `AGENTS.md` or locate symbols via `rg -n`, then call `view_file` with `StartLine`/`EndLine` (`<= 180` lines). Never read `main_menu.gd` or `hud_controller.gd` whole.
2. **Bounded Shell Output:** Batch related checks into one `run_command` call. Always cap stdout (`git status -s`, `git diff --stat`, `rg -n -m 40`, `gh ... --limit 3`, `| tail -40`).
3. **Reuse `tests/smoke_test.gd`:** Verify edits with the 1-line quiet smoke test in `AGENTS.md` instead of writing temporary verification scripts. Do not run Blender renders or heavy screenshots unless creating/changing visual assets.
4. **Edit Precisely:** Use `replace_file_content` with tight contiguous chunks; never rewrite whole files for local edits.
5. **Lean Delegation:** Do 1–3 targeted lookups directly. Spawn a `research` subagent only for broad multi-file diff reviews before milestone commits. Never poll running subagents or background tasks.
6. **Fresh Context Hygiene:** Prefer pointing directly to file paths and line numbers instead of pasting large code snippets back into chat.

## Skill Router (Progressive Disclosure)
Do **not** preload skills eagerly. Call `lookup_skill` **only** when your task enters that domain:

| Skill | Activate when editing / doing... |
| :--- | :--- |
| `godot-fps-gameplay` | `scripts/player/`, `scripts/ai/`, `scripts/gameplay/`, `scripts/autoload/`, `tests/`, `export_presets.cfg` — 3Cs feel, ballistics, wallbang, `CombatBot` AI/IK, mobile perf, APK bump. |
| `so2-mobile-ui` | `scripts/ui/`, `assets/shaders/`, `assets/icons/`, `assets/ui/` — SO2 slate-indigo glass lobby/HUD, 3D weapon cards, scoreboard, touch ergonomics, non-inflation rules. |
| `usdz-blender-pipeline` | `tools/*.py`, `scripts/maps/`, `assets/characters/`, `assets/maps/` — OpenUSD/Blender USDZ→GLB conversion, humanoid bones, trimesh maps, radar JSON, navmesh, Cycles cards. |
| `strike-flame-qa` | Before reading large scripts (`>250L`), refactoring/linting GDScript, or pushing — `gd_index.py` symbol/line-range lookup, `preflight_check.py` static lint & smoke runner. |
| `godot-mobile-performance` | Android freezes/stutters, TDM soak tests, CPU/GPU/physics profiling, resource leaks, lifecycle cleanup, frame-time regressions. |
| `godot-audio-systems` | Weapon/reload SFX, event-to-sample mapping, AudioManager, audio buses, pooling, concurrency, clipping, sound QA. |
| `godot-map-validation` | Imported GLB map spawns, team orientation, collision/bounds, radar transforms, navmesh, bombsites, map/mode regression checks. |

See [SKILL.md](./SKILL.md) for the full skill catalog and game-dev methodology.

## Communication & Delivery
- **Language:** Reply concisely in **Turkish**.
- **Links & Escaping:** Use clickable `[basename](file:///abs/path)` links for files/symbols; escape literal `$` outside backticks as `\$` (e.g., `\$800`).
- **Git & CI:** Keep `git` and `gh` in separate commands.
  1. `git fetch origin main` (rebase cleanly if remote advanced) → `git push origin main`.
  2. `godot-validate.yml` runs automatically on push; confirm its status after pushing.
  3. Trigger `gh workflow run android-apk.yml -R sefaydwn/strike-flame --ref main` **only** when gameplay/UI/asset/export changes affect the APK (skip for docs/rules/skills/ignore-only commits).

## UI Direction Note (Kullanıcı Yönergesi)
- **Hedef:** Arayüz profesyonel bir **CS2 Mobile** uyarlaması gibi (blur/frosted glass) veya **Standoff 2** gibi hissettirmeli; "yapay zeka yapımı" görünümden kaçın.
- **Sıra:** Envanter → Market/Shop → Clan → Ayarlar → HUD/Buy menüsü; her ekran ortak `UITheme` dilini (Obsidian-Graphite, `SO2_*`) ve blur katmanlarını kullanmalı.
- **Kural:** Aktif HUD'da `apply_lite_glass`, blur yalnızca gizli modallarda (`make_fullscreen_blur`). Her ekran için gerçek `1280×720` ekran görüntüsü alıp gözle doğrula.
- **Durum (v0.31.0):** Gerçek CC0 silah/UI/müzik ses yenilemesi, `SFX` Compressor+EQ6 profilleri, canlı 3D lobi sahnesi (nefes/kamera/metal podyum), 54px birleşik üst bar + 5 yuvalı parti şeridi, `ARKADAŞLAR & PARTİ` çekmecesi, `PROFİL & KARİYER` modalı, 4 sekmeli Klan Merkezi, 3 sekmeli Sohbet ve 11 yeni ayarlı detaylı Ayarlar stüdyosu eklendi.
