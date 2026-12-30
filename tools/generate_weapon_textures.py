"""Generate crisp tileable 512x512 PBR weapon textures (Albedo, Normal, Roughness)
in assets/textures/weapons/ using only Python stdlib + Pillow.

Run:
  python3 tools/generate_weapon_textures.py
"""
import math
import os
import random
from PIL import Image, ImageFilter

REPO = "/home/antigravity/sefaydwn/strike-flame"
OUT = os.path.join(REPO, "assets", "textures", "weapons")
SZ = 512


def make_noise_field(seed, grid_n, size=SZ):
    """Tileable smooth value noise field via Pillow bicubic upscaling."""
    rng = random.Random(seed)
    base = Image.new("L", (grid_n, grid_n))
    px = base.load()
    for y in range(grid_n):
        for x in range(grid_n):
            px[x, y] = rng.randint(0, 255)
    # Pad by wrapping edges so upscaled field tiles seamlessly
    pad = Image.new("L", (grid_n + 2, grid_n + 2))
    ppx = pad.load()
    for y in range(grid_n + 2):
        for x in range(grid_n + 2):
            ppx[x, y] = px[(x - 1) % grid_n, (y - 1) % grid_n]
    up = pad.resize((size + int(size * 2 / grid_n), size + int(size * 2 / grid_n)), Image.BICUBIC)
    off = int(size / grid_n)
    return up.crop((off, off, off + size, off + size))


def make_streaks(seed, nx, ny, size=SZ):
    """Anisotropic horizontal brushed metal or wood fiber streaks (tileable)."""
    rng = random.Random(seed)
    base = Image.new("L", (nx, ny))
    px = base.load()
    for y in range(ny):
        row_bias = rng.randint(-30, 30)
        for x in range(nx):
            px[x, y] = max(0, min(255, 128 + row_bias + rng.randint(-72, 72)))
    return base.resize((size, size), Image.BICUBIC)


def height_to_normal(h_img, strength=2.4):
    """Convert seamless 8-bit heightfield image to OpenGL tangent-space normal map."""
    w, h = h_img.size
    src = h_img.load()
    out = Image.new("RGB", (w, h))
    dst = out.load()
    for y in range(h):
        ym = (y - 1) % h
        yp = (y + 1) % h
        for x in range(w):
            xm = (x - 1) % w
            xp = (x + 1) % w
            dx = (src[xp, y] - src[xm, y]) * (strength / 255.0)
            dy = (src[x, yp] - src[x, ym]) * (strength / 255.0)
            nx = -dx
            ny = dy  # OpenGL +Y up
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            dst[x, y] = (
                max(0, min(255, int(round((nx * inv * 0.5 + 0.5) * 255.0)))),
                max(0, min(255, int(round((ny * inv * 0.5 + 0.5) * 255.0)))),
                max(0, min(255, int(round((nz * inv * 0.5 + 0.5) * 255.0)))),
            )
    return out


def save_triplet(name, albedo_img, height_img, rough_img, normal_strength=2.2):
    os.makedirs(OUT, exist_ok=True)
    p_a = os.path.join(OUT, f"{name}_albedo.jpg")
    p_n = os.path.join(OUT, f"{name}_normal.jpg")
    p_r = os.path.join(OUT, f"{name}_roughness.jpg")
    albedo_img.convert("RGB").save(p_a, quality=88, optimize=True)
    height_to_normal(height_img, normal_strength).save(p_n, quality=90, optimize=True)
    rough_img.convert("L").save(p_r, quality=86, optimize=True)
    tot = (os.path.getsize(p_a) + os.path.getsize(p_n) + os.path.getsize(p_r)) / 1024.0
    print(f"  {name:14s}: {tot:6.1f} KB")


def build_metal_set(name, base_rgb, seed, brush_amp, pit_amp, rough_min, rough_max, nrm_strength):
    n_macro = make_noise_field(seed, 10).load()
    n_micro = make_noise_field(seed + 11, 96).load()
    n_pit = make_noise_field(seed + 23, 180).load()
    st_h = make_streaks(seed + 37, 24, 220).load()

    alb = Image.new("RGB", (SZ, SZ))
    hgt = Image.new("L", (SZ, SZ))
    rgh = Image.new("L", (SZ, SZ))
    ap, hp, rp = alb.load(), hgt.load(), rgh.load()
    br, bg, bb = base_rgb
    for y in range(SZ):
        for x in range(SZ):
            mac = (n_macro[x, y] / 255.0) - 0.5
            mic = (n_micro[x, y] / 255.0) - 0.5
            pit = (n_pit[x, y] / 255.0) - 0.5
            strk = (st_h[x, y] / 255.0) - 0.5
            hval = 0.5 + strk * brush_amp + pit * pit_amp + mic * 0.14
            # Slight cool/warm machining mottling + micro wear
            lum = 1.0 + mac * 0.14 + strk * (brush_amp * 0.35) + mic * 0.08
            wear = 0.08 if (n_macro[x, y] > 175 and n_micro[x, y] > 165) else 0.0
            r = max(0, min(255, int(round((br * lum + wear * 26)))))
            g = max(0, min(255, int(round((bg * lum + wear * 28)))))
            b = max(0, min(255, int(round((bb * lum + wear * 32)))))
            ap[x, y] = (r, g, b)
            hp[x, y] = max(0, min(255, int(round(hval * 255.0))))
            rf = rough_min + (rough_max - rough_min) * (0.5 - strk * 0.45 + mac * 0.4 + pit * 0.25 - wear * 1.4)
            rp[x, y] = max(0, min(255, int(round(rf * 255.0))))
    save_triplet(name, alb, hgt, rgh, nrm_strength)


def build_polymer():
    n_mac = make_noise_field(301, 10).load()
    n_peb = make_noise_field(317, 160).load()
    alb = Image.new("RGB", (SZ, SZ))
    hgt = Image.new("L", (SZ, SZ))
    rgh = Image.new("L", (SZ, SZ))
    ap, hp, rp = alb.load(), hgt.load(), rgh.load()
    for y in range(SZ):
        for x in range(SZ):
            mac = (n_mac[x, y] / 255.0) - 0.5
            peb = n_peb[x, y] / 255.0
            # Fine diamond/pebble tactical stipple
            di = abs(math.sin((x + y) * 0.3927) * math.sin((x - y) * 0.3927))
            hv = peb * 0.55 + di * 0.45
            lum = 0.88 + hv * 0.22 + mac * 0.10
            ap[x, y] = (
                max(0, min(255, int(round(46 * lum)))),
                max(0, min(255, int(round(50 * lum)))),
                max(0, min(255, int(round(56 * lum)))),
            )
            hp[x, y] = max(0, min(255, int(round(hv * 255.0))))
            rf = 0.56 + (1.0 - di) * 0.18 + mac * 0.10 + (0.5 - peb) * 0.08
            rp[x, y] = max(0, min(255, int(round(rf * 255.0))))
    save_triplet("polymer", alb, hgt, rgh, normal_strength=2.8)


def build_walnut_wood():
    n_warp = make_noise_field(401, 8).load()
    n_fine = make_streaks(419, 16, 256).load()
    n_pore = make_noise_field(433, 180).load()
    alb = Image.new("RGB", (SZ, SZ))
    hgt = Image.new("L", (SZ, SZ))
    rgh = Image.new("L", (SZ, SZ))
    ap, hp, rp = alb.load(), hgt.load(), rgh.load()
    for y in range(SZ):
        for x in range(SZ):
            u = x / float(SZ)
            v = y / float(SZ)
            warp = (n_warp[x, y] / 255.0 - 0.5) * 2.4
            ring = math.sin((v * 7.0 + warp * 0.55 + math.sin(u * math.tau * 1.0) * 0.25) * math.tau)
            ring = 0.5 + 0.5 * ring
            # Layered AK laminate wood tonal bands
            lam = 0.5 + 0.5 * math.sin(v * math.tau * 3.0 + warp * 0.35)
            fib = n_fine[x, y] / 255.0
            pore = 1.0 if n_pore[x, y] < 38 else 0.0
            t = ring * 0.58 + fib * 0.28 + lam * 0.14
            # Rich reddish-brown Russian AK walnut laminate
            r = 74 + t * 88 - pore * 18
            g = 34 + t * 44 - pore * 10
            b = 14 + t * 20 - pore * 5
            ap[x, y] = (
                max(0, min(255, int(round(r)))),
                max(0, min(255, int(round(g)))),
                max(0, min(255, int(round(b)))),
            )
            hv = 0.48 + ring * 0.24 + fib * 0.22 - pore * 0.32
            hp[x, y] = max(0, min(255, int(round(hv * 255.0))))
            rf = 0.38 + (1.0 - t) * 0.18 + pore * 0.26
            rp[x, y] = max(0, min(255, int(round(rf * 255.0))))
    save_triplet("walnut_wood", alb, hgt, rgh, normal_strength=2.2)


def build_olive_chassis():
    n_mac = make_noise_field(501, 10).load()
    n_gr = make_noise_field(517, 140).load()
    alb = Image.new("RGB", (SZ, SZ))
    hgt = Image.new("L", (SZ, SZ))
    rgh = Image.new("L", (SZ, SZ))
    ap, hp, rp = alb.load(), hgt.load(), rgh.load()
    for y in range(SZ):
        for x in range(SZ):
            mac = (n_mac[x, y] / 255.0) - 0.5
            gr = (n_gr[x, y] / 255.0) - 0.5
            lum = 0.96 + mac * 0.14 + gr * 0.12
            ap[x, y] = (
                max(0, min(255, int(round(78 * lum)))),
                max(0, min(255, int(round(94 * lum)))),
                max(0, min(255, int(round(58 * lum)))),
            )
            hp[x, y] = max(0, min(255, int(round((0.5 + gr * 0.38 + mac * 0.12) * 255.0))))
            rf = 0.54 + mac * 0.14 + gr * 0.10
            rp[x, y] = max(0, min(255, int(round(rf * 255.0))))
    save_triplet("olive_chassis", alb, hgt, rgh, normal_strength=1.9)


def main():
    print(f"Generating 512x512 PBR weapon textures into {OUT}...")
    build_metal_set("gunmetal", (84, 92, 104), 101, 0.30, 0.20, 0.24, 0.42, 2.0)
    build_metal_set("dark_steel", (46, 51, 58), 151, 0.20, 0.24, 0.30, 0.48, 2.2)
    build_metal_set("chrome_steel", (188, 194, 202), 211, 0.36, 0.10, 0.13, 0.26, 1.5)
    build_polymer()
    build_walnut_wood()
    build_olive_chassis()
    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) / 1024.0
    print(f"DONE: {len(os.listdir(OUT))} files, total={total:.1f} KB")


if __name__ == "__main__":
    main()
