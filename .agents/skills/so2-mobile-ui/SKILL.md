---
name: so2-mobile-ui
description: >-
  Standoff 2-inspired dark slate-indigo frosted glass UI, 7-screen lobby,
  in-match HUD, 3D Cycles weapon card grids, tabular scoreboard, shader frame
  budget, and mobile touch controls for Strike Flame. Use when editing
  scripts/ui/, assets/shaders/frosted_glass.gdshader, or UI icons/cards.
---

# Standoff 2-Style Mobile Frosted UI

Domain runbook for Strike Flame's lobby (`main_menu.gd`), HUD (`hud_controller.gd`), `UITheme` (`ui_theme.gd`), and `TouchControls` (`touch_controls.gd`). Always check `AGENTS.md` line slices before viewing `main_menu.gd` or `hud_controller.gd`.

## 1. Visual System (`scripts/ui/ui_theme.gd`)
- **Palette:** Use `UITheme.SO2_*` constants (`SO2_SIDEBAR`, `SO2_PANEL`, `SO2_CARD`, `SO2_DARK_OPT`, `SO2_ACCENT`, `SO2_LINE`, `SO2_GREEN_CTA`, `SO2_GOLD`, `SO2_SILVER`), CT accent `ALPHA_COL = #59c8df`, and condensed Turkish fonts (`UITheme.get_font_bold()`, `UITheme.get_font_regular()`).
- **Language & Brand Integrity:** All labels in **Turkish**. Do not copy Standoff 2/CS2 weapon skins, branding, or item prices.
- **Economy Separation:**
  - Lobby (`main_menu.gd`): Keep `C`/`G` currency counters and Shop/Market price slots blank (`—`) until economy is designed.
  - In-Match (`hud_controller.gd` / `match_manager.gd`): Keep live tactical round buy cash (`$800`–`$16000`) fully functional.

## 2. Mobile Shader Budget (`frosted_glass.gdshader`)
- **Active HUD widgets** (top bar, HP/armor, slot strip, killfeed, touch buttons): Always use zero-shader-cost `UITheme.apply_lite_glass()`.
- **Hidden modal overlays only** (`_buy_overlay`, `_score_overlay`, `_end_overlay`, mode/missions modals): Use `UITheme.make_fullscreen_blur()` and toggle touch blocking via `_sync_modal_block()`.
- **Avoid stacking** multiple live `ShaderMaterial` blur passes simultaneously on Android `gl_compatibility`.
- **Shader warm-up:** Render the fullscreen blur once at startup in a tiny off-screen `SubViewport`, release it after two frames, and skip the GPU step in headless runs.

## 3. Zero Minimum-Size Inflation (CRITICAL for 3D Weapon Cards)
`assets/ui/cards/*.png` are `420×240` Cycles renders. Assigning them to `Button.icon` inflates row heights and breaks `1280×720` layout.
- **Rule:** Use SVG silhouettes only on `Button.icon` (`expand_icon = true`).
- **Recipe for 3D Card PNGs** (slot strip, buy cards, killer card, shop/inventory):
```gdscript
var tex_rect := TextureRect.new()
tex_rect.texture = card_tex
tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
parent_btn.add_child(tex_rect)
```
- Cache loaded card textures in a static `Dictionary` (`_card_tex_cache`) to avoid repeated disk I/O during round restarts.
- `add_panel_grain()` uses `EXPAND_IGNORE_SIZE` + `MOUSE_FILTER_IGNORE`; note that inside `PanelContainer`, Godot constrains child rects to the padded inner box rather than outer margins.

## 4. Layout & Touch Ergonomics (`1280×720`, `canvas_items`, `expand`)
- Wrap edge HUD bars with `SafeArea` (`scripts/ui/safe_area.gd`) for notch/rounded Android screens.
- Keep `TouchControls` responsive to `GameSettings.touch_button_scale` and `touch_opacity`; display grenade count badge and Turkish action verbs (`KUR`, `İMHA`, `AL`) using `UITheme.get_font_bold()`.
- Keep Scoreboard columns fixed-width for numeric stats (`DURUM`, `K`, `D`, `HS`, `PUAN`), sorted by kills, highlighting `"SEN"`, refreshing immediately from `_last_hud_state` on toggle.
- Custom `_draw` elements (`_draw_radar`, `_draw_world_markers`, `_draw_dmg_popups`) must pass `UITheme.get_font_bold()` so Turkish glyphs (`Ç Ğ İ Ö Ş Ü`) render cleanly.
- Keep hold-to-walk and auto-fire controls in `touch_controls.gd` within ergonomic thumb reach without overlapping weapon slot strip or crouch/jump buttons.

## 5. Verification
- Confirm zero inflation and clean layout via `tests/smoke_test.gd` (asserts `_slot_btns` `custom_minimum_size.y <= 64.0`, `main_menu.tscn` & `match.tscn` load without errors).
