#!/usr/bin/env python3
"""Generate original Standoff 2-inspired atmospheric UI textures using Pillow:
- lobby_bg.jpg (1280x720): deep slate-indigo tactical studio backdrop w/ radial glow,
  subtle hex/grid mesh, soft bokeh particles, vignette, and film grain.
- panel_grain.png (256x256): seamless brushed/noise surface overlay for frosted glass panels.
- banner_pass.jpg (560x180): original dark crystalline tactical pass banner (no third-party text).
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

OUT = "/home/antigravity/sefaydwn/strike-flame/assets/ui"
os.makedirs(OUT, exist_ok=True)
random.seed(4207)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def clamp_byte(v: float) -> int:
    return 0 if v < 0 else (255 if v > 255 else int(v))


def gen_lobby_bg() -> None:
    w, h = 1280, 720
    img = Image.new("RGB", (w, h))
    px = img.load()
    # Deep slate-indigo gradient (#1b1c36 -> #2b244e -> #121526) w/ studio center glow
    for y in range(h):
        ny = y / float(h - 1)
        for x in range(w):
            nx = x / float(w - 1)
            # Diagonal-vertical base blend
            t_v = ny * 0.72 + nx * 0.18
            if t_v < 0.48:
                u = t_v / 0.48
                r = lerp(24.0, 46.0, u)
                g = lerp(26.0, 38.0, u)
                b = lerp(52.0, 84.0, u)
            else:
                u = (t_v - 0.48) / 0.52
                r = lerp(46.0, 16.0, u)
                g = lerp(38.0, 20.0, u)
                b = lerp(84.0, 36.0, u)

            # Soft center spotlight behind the 3D operator
            dx = (nx - 0.48) * 1.45
            dy = (ny - 0.42) * 1.25
            d2 = dx * dx + dy * dy
            glow = math.exp(-d2 * 3.1)
            r += glow * 34.0
            g += glow * 32.0
            b += glow * 62.0

            # Subtle cool rim glow left & warm indigo sheen top-right
            dx2 = (nx - 0.86) * 1.6
            dy2 = (ny - 0.18) * 1.8
            g2 = math.exp(-(dx2 * dx2 + dy2 * dy2) * 2.8)
            r += g2 * 18.0
            g += g2 * 24.0
            b += g2 * 44.0

            # Crisp vignette around screen borders
            vx = (nx - 0.5) * 2.0
            vy = (ny - 0.5) * 2.0
            vig = max(0.0, min(1.0, (vx * vx * 0.58 + vy * vy * 0.72) * 0.52))
            mul = 1.0 - vig * 0.52
            r *= mul
            g *= mul
            b *= mul

            px[x, y] = (clamp_byte(r), clamp_byte(g), clamp_byte(b))

    # Subtle geometric tactical grid & diagonal architectural light beams
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    # Soft studio floor haze strip
    for i in range(60):
        yy = int(h * 0.62 + i * 4.5)
        alpha = int(max(0, 22 - abs(i - 22) * 0.9))
        od.line([(0, yy), (w, yy)], fill=(120, 145, 210, alpha), width=2)

    # Diagonal translucent light shafts
    shafts = [
        [(180, 0), (420, 0), (620, h), (330, h)],
        [(700, 0), (880, 0), (1090, h), (870, h)],
        [(980, 0), (1060, 0), (1250, h), (1140, h)],
    ]
    for poly in shafts:
        od.polygon(poly, fill=(140, 165, 235, 10))

    # Subtle tactical hex-inspired grid lines
    step = 64
    for gx in range(0, w + step, step):
        od.line([(gx, 0), (gx, h)], fill=(160, 185, 240, 9), width=1)
    for gy in range(0, h + step, step):
        od.line([(0, gy), (w, gy)], fill=(160, 185, 240, 9), width=1)
    for gx in range(0, w, step):
        for gy in range(0, h, step):
            od.ellipse([gx - 1, gy - 1, gx + 1, gy + 1], fill=(190, 210, 255, 16))

    # Subtle geometric shard silhouettes far in background
    shards = [
        [(0, 480), (220, 390), (310, 720), (0, 720)],
        [(1280, 360), (990, 460), (1080, 720), (1280, 720)],
        [(430, 0), (540, 95), (690, 0)],
    ]
    for s in shards:
        od.polygon(s, fill=(18, 22, 42, 46), outline=(142, 164, 212, 18))

    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=1.2))
    img = Image.alpha_composite(img.convert("RGBA"), overlay)

    # Soft bokeh dust specks
    bokeh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bokeh)
    for _ in range(52):
        bx = random.randint(40, w - 40)
        by = random.randint(30, h - 30)
        br = random.randint(2, 10)
        al = random.randint(10, 32)
        col = random.choice([(141, 164, 208, al), (195, 215, 255, al), (125, 110, 210, al)])
        bd.ellipse([bx - br, by - br, bx + br, by + br], fill=col)
    bokeh = bokeh.filter(ImageFilter.GaussianBlur(radius=2.5))
    img = Image.alpha_composite(img, bokeh).convert("RGB")

    # Fine film grain so gradients never band on mobile screens
    gpx = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b = gpx[x, y]
            n = random.randint(-3, 3)
            gpx[x, y] = (clamp_byte(r + n), clamp_byte(g + n), clamp_byte(b + n))

    img.save(os.path.join(OUT, "lobby_bg.jpg"), "JPEG", quality=90, optimize=True)


def gen_panel_grain() -> None:
    sz = 256
    img = Image.new("RGBA", (sz, sz), (255, 255, 255, 0))
    px = img.load()
    # Seamless subtle horizontal brushed grain + fine micro-noise
    row_bias = [random.randint(-6, 6) for _ in range(sz)]
    for y in range(sz):
        rb = row_bias[y]
        for x in range(sz):
            wave = math.sin(x * (2.0 * math.pi / sz) * 3.0 + y * 0.17) * 3.0
            n = random.randint(-7, 7) + rb * 0.6 + wave
            if n >= 0:
                px[x, y] = (235, 242, 255, clamp_byte(n * 1.15))
            else:
                px[x, y] = (8, 10, 18, clamp_byte(-n * 1.25))
    img.save(os.path.join(OUT, "panel_grain.png"), "PNG", optimize=True)


def gen_banner_pass() -> None:
    w, h = 560, 180
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        ny = y / float(h - 1)
        for x in range(w):
            nx = x / float(w - 1)
            r = lerp(22.0, 56.0, nx * 0.7 + ny * 0.3)
            g = lerp(28.0, 62.0, nx * 0.5 + ny * 0.2)
            b = lerp(52.0, 114.0, nx * 0.8 + (1.0 - ny) * 0.2)
            px[x, y] = (clamp_byte(r), clamp_byte(g), clamp_byte(b))

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    # Original crystalline facets on the right half
    facets = [
        ([(310, 0), (430, 0), (380, 115), (275, 82)], (141, 164, 208, 70)),
        ([(430, 0), (560, 0), (560, 95), (380, 115)], (110, 195, 240, 56)),
        ([(380, 115), (560, 95), (560, 180), (435, 180)], (44, 62, 112, 95)),
        ([(275, 82), (380, 115), (435, 180), (240, 180)], (72, 96, 160, 64)),
        ([(355, 24), (470, 56), (410, 148)], (215, 232, 255, 42)),
        ([(490, 28), (545, 76), (468, 128)], (255, 185, 92, 48)),
    ]
    for poly, col in facets:
        d.polygon(poly, fill=col, outline=(220, 235, 255, 75))
    # Subtle slanted tactical stripes along bottom-left
    for i in range(6):
        xx = i * 26 - 20
        d.polygon([(xx, h), (xx + 12, h), (xx + 44, h - 42), (xx + 32, h - 42)], fill=(141, 164, 208, 22))
    # Glowing accent rim line along left edge
    d.rectangle([0, 0, 5, h], fill=(141, 164, 208, 230))
    d.line([(0, 0), (w, 0)], fill=(205, 222, 255, 90), width=2)
    img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")
    img.save(os.path.join(OUT, "banner_pass.jpg"), "JPEG", quality=90, optimize=True)


if __name__ == "__main__":
    gen_lobby_bg()
    gen_panel_grain()
    gen_banner_pass()
    print("Generated UI textures in", OUT)
