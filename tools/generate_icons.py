#!/usr/bin/env python3
"""Generate crisp minimalist vector SVG icons for HUD touch controls,
weapon silhouettes, killfeed badges, and brand emblem.
"""
import os

OUT = "/home/antigravity/sefaydwn/strike-flame/assets/icons"
os.makedirs(OUT, exist_ok=True)


def write(name: str, body: str, vb: str = "0 0 64 64") -> None:
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" width="128" height="128">{body}</svg>\n'
    with open(os.path.join(OUT, f"{name}.svg"), "w", encoding="utf-8") as f:
        f.write(svg)


# --- Touch Controls (clean white strokes for dynamic tinting) ---
write("fire", '<circle cx="32" cy="32" r="21" fill="none" stroke="#fff" stroke-width="3.5"/>'
      '<circle cx="32" cy="32" r="5" fill="#fff"/>'
      '<path d="M32 6v10M32 48v10M6 32h10M48 32h10" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/>')

write("aim", '<circle cx="32" cy="32" r="18" fill="none" stroke="#fff" stroke-width="3"/>'
      '<path d="M32 10v44M10 32h44" stroke="#fff" stroke-width="2" stroke-opacity="0.65"/>'
      '<circle cx="32" cy="32" r="3" fill="#fff"/>')

write("reload", '<path d="M49 26A18 18 0 1 0 47 41" fill="none" stroke="#fff" stroke-width="4.5" stroke-linecap="round"/>'
      '<path d="M51 14v13H38" fill="none" stroke="#fff" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>')

write("jump", '<path d="M32 48V18M19 30l13-13 13 13" fill="none" stroke="#fff" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M16 52h32" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-opacity="0.55"/>')

write("crouch", '<circle cx="32" cy="18" r="6" fill="#fff"/>'
      '<path d="M22 30l10-4 11 8-6 10h11M28 38l-10 12h12" fill="none" stroke="#fff" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>')

write("grenade", '<ellipse cx="32" cy="36" rx="14" ry="17" fill="#fff" fill-opacity="0.2" stroke="#fff" stroke-width="3.5"/>'
      '<path d="M26 19v-6h12v6M38 14h8l3 9M21 31h22M20 40h24M32 19v34" fill="none" stroke="#fff" stroke-width="2.5" stroke-linecap="round"/>')

write("use", '<rect x="14" y="16" width="36" height="32" rx="6" fill="none" stroke="#fff" stroke-width="3.5"/>'
      '<path d="M23 26h18M23 34h18M23 41h10" stroke="#fff" stroke-width="3" stroke-linecap="round"/>'
      '<circle cx="41" cy="40" r="3" fill="#fff"/>')

write("inspect", '<path d="M10 32s9-14 22-14 22 14 22 14-9 14-22 14-22-14-22-14z" fill="none" stroke="#fff" stroke-width="3.5"/>'
      '<circle cx="32" cy="32" r="6.5" fill="#fff"/>')

write("buy", '<path d="M12 18h6l5 22h23l4-16H21" fill="none" stroke="#fff" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round"/>'
      '<circle cx="25" cy="48" r="3.5" fill="#fff"/><circle cx="43" cy="48" r="3.5" fill="#fff"/>')

write("pause", '<rect x="19" y="14" width="9" height="36" rx="2.5" fill="#fff"/>'
      '<rect x="36" y="14" width="9" height="36" rx="2.5" fill="#fff"/>')

write("scoreboard", '<path d="M14 18h36M14 32h36M14 46h24" stroke="#fff" stroke-width="4.5" stroke-linecap="round"/>')

write("switch_wpn", '<path d="M12 24h36l-8-8M52 40H16l8 8" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')

write("headshot", '<circle cx="32" cy="32" r="19" fill="none" stroke="#ffcf56" stroke-width="3.5"/>'
      '<path d="M32 6v14M32 44v14M6 32h14M44 32h14" stroke="#ffcf56" stroke-width="3.5" stroke-linecap="round"/>'
      '<circle cx="32" cy="32" r="5" fill="#ff5442"/>')

write("skull", '<path d="M32 10c-12 0-20 8-20 19 0 7 4 13 9 16v8h22v-8c5-3 9-9 9-16 0-11-8-19-20-19z" fill="#fff"/>'
      '<circle cx="24" cy="29" r="4.5" fill="#101820"/><circle cx="40" cy="29" r="4.5" fill="#101820"/>'
      '<path d="M29 38h6l-3-5z" fill="#101820"/>')

write("armor", '<path d="M32 8L12 16v15c0 13 8.5 22 20 25 11.5-3 20-12 20-25V16L32 8z" fill="#fff" fill-opacity="0.22" stroke="#fff" stroke-width="3.8" stroke-linejoin="round"/>')

write("helmet", '<path d="M14 38a18 18 0 0 1 36 0v6H14v-6z" fill="#fff" fill-opacity="0.22" stroke="#fff" stroke-width="3.5"/>'
      '<path d="M12 38h40M30 22h16v6H30z" fill="none" stroke="#fff" stroke-width="3"/>')

write("defuse", '<path d="M16 46l18-18M28 16l20 20M38 14l-6 6M50 26l-6 6" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>'
      '<circle cx="16" cy="46" r="5" fill="#46d6e6"/>')

# --- Weapon Silhouettes (wide 128x48 viewBox) ---
write("w_ak47", '<path d="M8 22h18l4-4h44v4h30v4H72v4H58l-3 14h-7l4-14H40l-4 10h-6l3-10H24l-14 6-2-2z" fill="#fff"/>', "0 0 128 48")
write("w_m4a1_s", '<path d="M8 21h22l4-5h34v3h30v-2h22v8H98v-2H64v3H54l-2 13h-6l2-13H40l-3 10h-6l2-10H22l-12 5-2-2z" fill="#fff"/>', "0 0 128 48")
write("w_m4a4", '<path d="M8 21h22l4-5h36v4h28v3h10v2H98v2H64v2H54l-2 14h-6l2-14H40l-3 10h-6l2-10H22l-12 5-2-2z" fill="#fff"/>', "0 0 128 48")
write("w_awp", '<path d="M6 26h26l8-6h8l2-6h26l2 6h4v2h38v-2h6v6h-6v-2H78v3H52v11h-6V27H34l-14 7-14-1z" fill="#fff"/>', "0 0 128 48")
write("w_desert_eagle", '<path d="M30 14h58l4 5-2 6H56l-5 17H36l5-17H30z" fill="#fff"/>', "0 0 128 48")
write("w_glock_18", '<path d="M38 15h46v8H58l-4 17H40l4-17h-6z" fill="#fff"/>', "0 0 128 48")
write("w_usp_s", '<path d="M24 16h44v3h32v6H68v-1H48l-4 16H30l4-16h-10z" fill="#fff"/>', "0 0 128 48")
write("w_mp9", '<path d="M34 15h46l6 8h10v3H80v4H58v12h-7V30h-8l-3 10h-6l3-10H26v-4h8z" fill="#fff"/>', "0 0 128 48")
write("w_nova", '<path d="M8 25h26l8-6h68v5H78v4H56v-2H42l-16 8H8z" fill="#fff"/>', "0 0 128 48")
write("w_knife", '<path d="M22 33l20-4 12 4 46-17c-8-2-26-2-42 6l-10-4-4 5-22 4z" fill="#fff"/>', "0 0 128 48")
write("w_c4", '<rect x="36" y="10" width="56" height="28" rx="4" fill="#fff" fill-opacity="0.25" stroke="#fff" stroke-width="3"/>'
      '<rect x="52" y="15" width="24" height="10" rx="2" fill="#3cd3e6"/>'
      '<circle cx="80" cy="30" r="3" fill="#ff4d3d"/>', "0 0 128 48")
write("w_he", '<ellipse cx="64" cy="27" rx="11" ry="13" fill="#fff"/><path d="M58 14v-5h12v5M70 10h7l3 7" stroke="#fff" stroke-width="3" fill="none"/>', "0 0 128 48")
write("w_flash", '<rect x="55" y="13" width="18" height="24" rx="5" fill="#fff"/><path d="M59 13V8h10v5M64 3v3M46 24h5M77 24h5" stroke="#fff" stroke-width="3" stroke-linecap="round"/>', "0 0 128 48")
write("w_smoke", '<rect x="55" y="14" width="18" height="24" rx="4" fill="#fff"/><path d="M59 14V9h10v5" stroke="#fff" stroke-width="3"/><circle cx="78" cy="14" r="4" fill="#9cc4d4" fill-opacity="0.7"/>', "0 0 128 48")
write("w_molotov", '<path d="M58 14h12v7l6 8v10a4 4 0 0 1-4 4H56a4 4 0 0 1-4-4V29l6-8z" fill="#fff" fill-opacity="0.88"/>'
      '<path d="M64 14c0-4 3-7 7-9-1 4 2 6 3 9-2 2-6 3-10 0z" fill="#ff7a1f"/>'
      '<circle cx="67" cy="10" r="2.2" fill="#ffe066"/>', "0 0 128 48")
write("c4_icon", '<rect x="10" y="18" width="44" height="30" rx="5" fill="#ff9f2e" fill-opacity="0.25" stroke="#ffab38" stroke-width="3.5"/>'
      '<rect x="20" y="25" width="24" height="10" rx="2" fill="#3cd3e6"/>'
      '<circle cx="44" cy="40" r="3" fill="#ff4d3d"/>')
write("w_famas", '<path d="M10 22h18l6-7h34v4h30v4H72v3H54l-2 12h-6l2-12H36l-3 10h-6l2-10H10z" fill="#fff"/><rect x="34" y="12" width="28" height="3" fill="#fff"/>', "0 0 128 48")
write("w_p90", '<path d="M22 18h54l8 5v11H66l-2 5h-8l1-5H36l-3 7h-8l3-7H22z" fill="#fff"/><rect x="34" y="12" width="38" height="5" rx="1.5" fill="#9fe7f5"/>', "0 0 128 48")
write("w_ssg08", '<path d="M6 25h24l10-5h12l2-5h20l2 5h4v2h42v3H76v3H52l-2 11h-6l2-11H34l-14 6-14-1z" fill="#fff"/>', "0 0 128 48")

write("radio", '<path d="M16 44V26a16 16 0 0 1 32 0v18" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>'
      '<rect x="10" y="28" width="10" height="18" rx="4" fill="#fff"/><rect x="44" y="28" width="10" height="18" rx="4" fill="#fff"/>'
      '<path d="M44 46c-2 6-8 8-14 8" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/>')

write("case_box", '<rect x="10" y="18" width="44" height="32" rx="5" fill="#fff" fill-opacity="0.2" stroke="#fff" stroke-width="3.5"/>'
      '<path d="M10 30h44M26 18v-5h12v5M28 30v7h8v-7" fill="none" stroke="#fff" stroke-width="3.5" stroke-linejoin="round"/>')

# Brand wordmark emblem (sharp geometric flame/crosshair shard)
write("brand_mark", '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#3cd3e6"/><stop offset="100%" stop-color="#ff9b2f"/></linearGradient></defs>'
      '<polygon points="32,4 58,20 52,50 32,60 12,50 6,20" fill="#0d151d" stroke="url(#g)" stroke-width="3.5"/>'
      '<path d="M32 14l11 16-7 2 5 18-17-19 7-2-6-15z" fill="url(#g)"/>'
      '<circle cx="32" cy="31" r="2.6" fill="#0d151d"/>')

# --- Standoff 2-style Sidebar Navigation & Utility Icons ---
write("nav_play", '<polygon points="18,12 52,32 18,52" fill="#fff" stroke="#fff" stroke-width="3" stroke-linejoin="round"/>')

write("nav_inv", '<rect x="10" y="18" width="44" height="32" rx="4" fill="none" stroke="#fff" stroke-width="4"/>'
      '<path d="M22 18v-5h20v5M10 30h44M28 30v7h8v-7" fill="none" stroke="#fff" stroke-width="3.5" stroke-linejoin="round"/>')

write("nav_shop", '<path d="M12 18h6l5 22h23l5-16H20" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
      '<circle cx="26" cy="49" r="3.8" fill="#fff"/><circle cx="43" cy="49" r="3.8" fill="#fff"/>')

write("nav_market", '<path d="M12 46l12-14 10 8 18-22" fill="none" stroke="#fff" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M40 18h12v12" fill="none" stroke="#fff" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M10 52h44" stroke="#fff" stroke-width="3.5" stroke-linecap="round" stroke-opacity="0.55"/>')

write("nav_clan", '<path d="M32 8L12 16v14c0 13 8.5 22 20 26 11.5-4 20-13 20-26V16L32 8z" fill="none" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>'
      '<path d="M32 20l4 8 9 1-6.5 6 1.5 9-8-4.5L24 44l1.5-9L19 29l9-1z" fill="#fff"/>')

write("nav_settings", '<circle cx="32" cy="32" r="9" fill="none" stroke="#fff" stroke-width="4.2"/>'
      '<path d="M32 8v7M32 49v7M8 32h7M49 32h7M15 15l5 5M44 44l5 5M49 15l-5 5M20 44l-5 5" stroke="#fff" stroke-width="5" stroke-linecap="round"/>')

write("nav_chat", '<path d="M12 14h40a4 4 0 0 1 4 4v24a4 4 0 0 1-4 4H26l-12 9v-9h-2a4 4 0 0 1-4-4V18a4 4 0 0 1 4-4z" fill="none" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>'
      '<circle cx="23" cy="30" r="2.8" fill="#fff"/><circle cx="32" cy="30" r="2.8" fill="#fff"/><circle cx="41" cy="30" r="2.8" fill="#fff"/>')

write("icon_friends", '<circle cx="24" cy="22" r="8" fill="#fff"/>'
      '<path d="M10 48c0-9 6-15 14-15s14 6 14 15" fill="#fff"/>'
      '<circle cx="44" cy="24" r="6" fill="#fff" fill-opacity="0.72"/>'
      '<path d="M39 36c6 0 13 4 14 12H39" fill="#fff" fill-opacity="0.72"/>')

write("icon_add_friend", '<circle cx="25" cy="22" r="9" fill="none" stroke="#fff" stroke-width="4"/>'
      '<path d="M9 50c0-10 7-16 16-16s16 6 16 16" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>'
      '<path d="M49 18v16M41 26h16" stroke="#fff" stroke-width="4" stroke-linecap="round"/>')

write("icon_search", '<circle cx="28" cy="28" r="15" fill="none" stroke="#fff" stroke-width="4.5"/>'
      '<path d="M39 39l13 13" stroke="#fff" stroke-width="4.8" stroke-linecap="round"/>')

write("icon_filter", '<path d="M10 16h44L36 35v14l-8 5V35L10 16z" fill="none" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>')

write("icon_trophy", '<path d="M18 12h28v16c0 8-6 14-14 14s-14-6-14-14V12z" fill="none" stroke="#fff" stroke-width="4"/>'
      '<path d="M18 16h-7v6c0 5 3 8 7 8M46 16h7v6c0 5-3 8-7 8M32 42v9M22 52h20" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>')

write("icon_missions", '<rect x="14" y="10" width="36" height="44" rx="4" fill="none" stroke="#fff" stroke-width="4"/>'
      '<path d="M22 24h20M22 33h20M22 42h12" stroke="#fff" stroke-width="3.8" stroke-linecap="round"/>'
      '<path d="M25 10V6h14v4" fill="none" stroke="#fff" stroke-width="3.8"/>')

write("icon_operator", '<circle cx="32" cy="19" r="9" fill="none" stroke="#fff" stroke-width="4"/>'
      '<path d="M14 52c0-11 8-18 18-18s18 7 18 18" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>'
      '<path d="M22 19h20" stroke="#fff" stroke-width="3"/>')

write("icon_currency_c", '<polygon points="32,6 54,19 54,45 32,58 10,45 10,19" fill="#9fb2c8" fill-opacity="0.25" stroke="#d9e4f0" stroke-width="4"/>'
      '<text x="32" y="42" font-family="DejaVu Sans" font-size="28" font-weight="bold" text-anchor="middle" fill="#f3f8fc">C</text>')

write("icon_currency_g", '<polygon points="32,6 54,19 54,45 32,58 10,45 10,19" fill="#f0b643" fill-opacity="0.26" stroke="#f5c962" stroke-width="4"/>'
      '<text x="32" y="42" font-family="DejaVu Sans" font-size="28" font-weight="bold" text-anchor="middle" fill="#ffe29a">G</text>')

write("icon_check", '<path d="M14 33l12 12 24-26" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>')

print("Generated", len(os.listdir(OUT)), "crisp SVG icons in", OUT)
