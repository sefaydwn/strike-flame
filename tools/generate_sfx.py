#!/usr/bin/env python3
"""Generate punchy layered tactical FPS sound effects (16-bit 44.1kHz mono WAV).
Pure Python stdlib so it runs anywhere with zero copyright/licensing issues.
"""
import math
import os
import random
import struct
import wave

SR = 44100
OUT = "/home/antigravity/sefaydwn/strike-flame/assets/audio"


def save_wav(rel_path: str, samples: list[float], peak: float = 0.92) -> None:
    path = os.path.join(OUT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    m = max((abs(s) for s in samples), default=1e-6)
    scale = (peak / m) if m > 1e-6 else 1.0
    data = bytearray()
    for s in samples:
        v = math.tanh(s * scale * 1.15) * 0.94
        iv = max(-32767, min(32767, int(v * 32767.0)))
        data += struct.pack("<h", iv)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(data)


def make_buf(duration: float) -> list[float]:
    return [0.0] * int(SR * duration)


def one_pole_lp(buf: list[float], cutoff: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(cutoff, 20.0))
    dt = 1.0 / SR
    a = dt / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out


def one_pole_hp(buf: list[float], cutoff: float) -> list[float]:
    lp = one_pole_lp(buf, cutoff)
    return [buf[i] - lp[i] for i in range(len(buf))]


def bandpass(buf: list[float], low: float, high: float) -> list[float]:
    return one_pole_lp(one_pole_hp(buf, low), high)


def mix_into(dst: list[float], src: list[float], gain: float = 1.0, offset_s: float = 0.0) -> None:
    off = int(offset_s * SR)
    n = len(dst)
    for i, s in enumerate(src):
        idx = off + i
        if 0 <= idx < n:
            dst[idx] += s * gain


def white_noise(duration: float, seed: int = 1) -> list[float]:
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(int(SR * duration))]


def env_exp(n: int, attack_s: float, decay_s: float) -> list[float]:
    a_n = max(1, int(attack_s * SR))
    out = [0.0] * n
    for i in range(n):
        if i < a_n:
            out[i] = i / a_n
        else:
            t = (i - a_n) / SR
            out[i] = math.exp(-t / max(decay_s, 0.001))
    return out


def pitch_sweep(duration: float, f0: float, f1: float, decay_s: float, drive: float = 1.0) -> list[float]:
    n = int(SR * duration)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        frac = min(1.0, t / max(decay_s * 1.4, 0.001))
        freq = f0 * ((f1 / f0) ** frac)
        phase += 2.0 * math.pi * freq / SR
        env = math.exp(-t / max(decay_s, 0.001))
        out[i] = math.tanh(math.sin(phase) * drive) * env
    return out


def add_slapback(buf: list[float], delay_s: float, feedback: float, wet: float, lp_hz: float = 2200.0) -> list[float]:
    d = int(delay_s * SR)
    echo = [0.0] * len(buf)
    for i in range(len(buf)):
        if i >= d:
            echo[i] = buf[i - d] + echo[i - d] * feedback
    echo = one_pole_lp(echo, lp_hz)
    return [buf[i] + echo[i] * wet for i in range(len(buf))]


def make_gunshot(
    dur: float,
    seed: int,
    crack_hz: tuple[float, float],
    body_hz: tuple[float, float],
    sub_f0: float,
    sub_f1: float,
    sub_decay: float,
    body_decay: float,
    crack_gain: float = 1.0,
    body_gain: float = 1.0,
    sub_gain: float = 1.0,
    tail_wet: float = 0.28,
    tail_delay: float = 0.085,
    mech_delay: float = 0.025,
    mech_gain: float = 0.35,
    suppressed: bool = False,
) -> list[float]:
    buf = make_buf(dur)
    n = len(buf)

    # 1. Sharp crack transient (supersonic snap / bolt)
    n1 = bandpass(white_noise(dur, seed), crack_hz[0], crack_hz[1])
    e1 = env_exp(n, 0.0005, 0.012 if suppressed else 0.022)
    mix_into(buf, [n1[i] * e1[i] for i in range(n)], crack_gain)

    # 2. Gunpowder blast body
    n2 = bandpass(white_noise(dur, seed + 17), body_hz[0], body_hz[1])
    e2 = env_exp(n, 0.001, body_decay)
    mix_into(buf, [n2[i] * e2[i] for i in range(n)], body_gain)

    # 3. Chest punch low-end sweep
    sub = pitch_sweep(dur, sub_f0, sub_f1, sub_decay, drive=2.2 if not suppressed else 1.1)
    mix_into(buf, sub, sub_gain)

    # 4. Metallic receiver bolt rattle
    if mech_gain > 0.0:
        mn = bandpass(white_noise(0.06, seed + 41), 2200, 6200)
        me = env_exp(len(mn), 0.001, 0.012)
        mix_into(buf, [mn[i] * me[i] for i in range(len(mn))], mech_gain, mech_delay)
        ping = pitch_sweep(0.05, 1650, 920, 0.014, drive=1.0)
        mix_into(buf, ping, mech_gain * 0.45, mech_delay + 0.008)

    # 5. Subtle desert courtyard slapback reverb tail
    if tail_wet > 0.0:
        buf = add_slapback(buf, tail_delay, 0.34, tail_wet, 1900.0 if not suppressed else 1400.0)
        if not suppressed:
            buf = add_slapback(buf, tail_delay * 1.9, 0.22, tail_wet * 0.45, 1100.0)

    # Short soft clip for punch
    buf = [math.tanh(s * (1.8 if not suppressed else 1.25)) for s in buf]
    return buf


def make_metallic_click(dur: float, f1: float, f2: float, seed: int, noise_gain: float = 0.5) -> list[float]:
    buf = make_buf(dur)
    n = len(buf)
    mix_into(buf, pitch_sweep(dur, f1, f2, dur * 0.32, 1.5), 0.85)
    nz = bandpass(white_noise(dur, seed), 1800, 7500)
    ev = env_exp(n, 0.0005, dur * 0.22)
    mix_into(buf, [nz[i] * ev[i] for i in range(n)], noise_gain)
    return buf


def generate_all() -> None:
    # --- Weapons ---
    # AK-47: heavy, raw, throaty 7.62mm bark
    save_wav("weapons/ak47.wav", make_gunshot(
        0.48, 101, (1400, 7800), (190, 1900), 210, 46, 0.075, 0.088,
        crack_gain=1.25, body_gain=1.35, sub_gain=1.15, tail_wet=0.34, tail_delay=0.095, mech_gain=0.42
    ))
    # M4A4: crisp bright 5.56mm snap
    save_wav("weapons/m4a4.wav", make_gunshot(
        0.40, 102, (2000, 9500), (300, 2600), 260, 58, 0.055, 0.062,
        crack_gain=1.35, body_gain=1.15, sub_gain=0.9, tail_wet=0.28, tail_delay=0.08, mech_gain=0.45
    ))
    # M4A1-S: crisp suppressed thwip-snap
    save_wav("weapons/m4a1_s.wav", make_gunshot(
        0.24, 103, (2600, 8800), (500, 3200), 190, 72, 0.032, 0.038,
        crack_gain=0.9, body_gain=0.75, sub_gain=0.48, tail_wet=0.10, tail_delay=0.05, mech_gain=0.65, suppressed=True
    ))
    # AWP: earth-shaking sniper cannon + echo
    awp = make_gunshot(
        1.05, 104, (900, 6800), (110, 1500), 165, 30, 0.19, 0.24,
        crack_gain=1.45, body_gain=1.6, sub_gain=1.55, tail_wet=0.52, tail_delay=0.135, mech_gain=0.3
    )
    save_wav("weapons/awp.wav", awp)
    # Desert Eagle: booming heavy .50 AE blast
    save_wav("weapons/desert_eagle.wav", make_gunshot(
        0.58, 105, (1200, 8500), (160, 2100), 220, 42, 0.095, 0.115,
        crack_gain=1.35, body_gain=1.45, sub_gain=1.25, tail_wet=0.40, tail_delay=0.105, mech_gain=0.45
    ))
    # Glock-18: light snappy 9mm pop
    save_wav("weapons/glock_18.wav", make_gunshot(
        0.28, 106, (2200, 9200), (420, 2800), 300, 85, 0.038, 0.042,
        crack_gain=1.1, body_gain=0.9, sub_gain=0.65, tail_wet=0.18, tail_delay=0.07, mech_gain=0.50
    ))
    # USP-S: sleek silenced pistol pfft-clack
    save_wav("weapons/usp_s.wav", make_gunshot(
        0.20, 107, (3000, 9500), (650, 3400), 240, 92, 0.024, 0.026,
        crack_gain=0.85, body_gain=0.65, sub_gain=0.38, tail_wet=0.06, tail_delay=0.04, mech_gain=0.72, suppressed=True
    ))
    # MP9: rapid tight SMG punch
    save_wav("weapons/mp9.wav", make_gunshot(
        0.24, 108, (2300, 9000), (380, 2900), 320, 88, 0.032, 0.036,
        crack_gain=1.05, body_gain=0.95, sub_gain=0.65, tail_wet=0.15, tail_delay=0.06, mech_gain=0.55
    ))
    # Nova: massive shotgun boom
    save_wav("weapons/nova.wav", make_gunshot(
        0.66, 109, (800, 6200), (95, 1650), 175, 34, 0.14, 0.175,
        crack_gain=1.25, body_gain=1.6, sub_gain=1.45, tail_wet=0.44, tail_delay=0.115, mech_gain=0.25
    ))
    # FAMAS: high-tempo tight bullpup 5.56mm bark
    save_wav("weapons/famas.wav", make_gunshot(
        0.34, 110, (2150, 9600), (340, 2900), 285, 66, 0.048, 0.056,
        crack_gain=1.28, body_gain=1.08, sub_gain=0.82, tail_wet=0.26, tail_delay=0.075, mech_gain=0.52
    ))
    # P90: snappy rapid 5.7mm crack
    save_wav("weapons/p90.wav", make_gunshot(
        0.21, 111, (2650, 9800), (460, 3200), 360, 96, 0.026, 0.032,
        crack_gain=1.18, body_gain=0.88, sub_gain=0.55, tail_wet=0.13, tail_delay=0.055, mech_gain=0.62
    ))
    # SSG 08 (Scout): sharp crisp lightweight sniper snap
    save_wav("weapons/ssg08.wav", make_gunshot(
        0.74, 112, (1350, 8800), (185, 2200), 220, 44, 0.12, 0.145,
        crack_gain=1.42, body_gain=1.32, sub_gain=1.05, tail_wet=0.46, tail_delay=0.115, mech_gain=0.40
    ))
    # Knife swing & hit
    k_swing = make_buf(0.22)
    kn = bandpass(white_noise(0.22, 201), 650, 3200)
    for i in range(len(k_swing)):
        t = i / SR
        w = math.sin(math.pi * min(1.0, t / 0.19)) ** 1.8
        k_swing[i] = kn[i] * w
    save_wav("weapons/knife_swing.wav", k_swing, 0.65)
    k_hit = make_buf(0.18)
    mix_into(k_hit, pitch_sweep(0.12, 160, 48, 0.04, 2.0), 1.0)
    khn = bandpass(white_noise(0.12, 202), 1400, 5200)
    khe = env_exp(len(khn), 0.001, 0.025)
    mix_into(k_hit, [khn[i] * khe[i] for i in range(len(khn))], 0.85)
    save_wav("weapons/knife_hit.wav", k_hit, 0.85)

    # --- Mechanical reload & bolt sounds ---
    save_wav("weapons/mag_out.wav", make_metallic_click(0.16, 1200, 420, 301, 0.75), 0.78)
    save_wav("weapons/mag_in.wav", make_metallic_click(0.14, 880, 310, 302, 0.65), 0.85)
    bolt = make_buf(0.32)
    mix_into(bolt, make_metallic_click(0.11, 2100, 920, 303, 0.85), 0.9, 0.0)
    mix_into(bolt, make_metallic_click(0.13, 2500, 620, 304, 0.95), 1.0, 0.11)
    save_wav("weapons/bolt_rack.wav", bolt, 0.86)
    save_wav("weapons/dry_fire.wav", make_metallic_click(0.06, 3200, 1400, 305, 0.4), 0.65)
    # AWP bolt cycle
    awp_bolt = make_buf(0.55)
    mix_into(awp_bolt, make_metallic_click(0.10, 1800, 740, 306, 0.7), 0.85, 0.02)
    mix_into(awp_bolt, make_metallic_click(0.14, 2400, 980, 307, 0.9), 0.95, 0.16)
    mix_into(awp_bolt, make_metallic_click(0.12, 1600, 560, 308, 0.8), 1.0, 0.34)
    save_wav("weapons/awp_bolt.wav", awp_bolt, 0.84)
    # Shotgun pump
    pump = make_buf(0.38)
    mix_into(pump, make_metallic_click(0.12, 1450, 520, 309, 0.95), 0.95, 0.0)
    mix_into(pump, make_metallic_click(0.13, 1950, 610, 310, 1.0), 1.0, 0.16)
    save_wav("weapons/shotgun_pump.wav", pump, 0.88)

    # --- Combat Feedback ---
    # Iconic CS-style metallic helmet HEADSHOT DINK!
    hs = make_buf(0.32)
    n = len(hs)
    for i in range(n):
        t = i / SR
        ping = (
            math.sin(2 * math.pi * 2480 * t) * math.exp(-t / 0.065) * 0.7
            + math.sin(2 * math.pi * 3720 * t) * math.exp(-t / 0.048) * 0.5
            + math.sin(2 * math.pi * 5180 * t) * math.exp(-t / 0.032) * 0.32
        )
        crunch = math.sin(2 * math.pi * 195 * t) * math.exp(-t / 0.028) * 0.55
        hs[i] = ping + crunch
    hsn = bandpass(white_noise(0.10, 401), 2200, 9000)
    hse = env_exp(len(hsn), 0.0004, 0.015)
    mix_into(hs, [hsn[i] * hse[i] for i in range(len(hsn))], 0.75)
    save_wav("combat/headshot_dink.wav", hs, 0.94)

    # Body hitmarker crisp tick + low thud
    hm = make_buf(0.11)
    mix_into(hm, pitch_sweep(0.08, 1200, 420, 0.018, 1.3), 0.55)
    mix_into(hm, pitch_sweep(0.09, 180, 65, 0.032, 1.8), 0.75)
    save_wav("combat/hit_body.wav", hm, 0.78)

    # Kill confirm rising crisp double-tone
    kc = make_buf(0.28)
    for i in range(len(kc)):
        t = i / SR
        s1 = math.sin(2 * math.pi * 780 * t) * math.exp(-t / 0.08) * 0.5
        s2 = (math.sin(2 * math.pi * 1170 * (t - 0.045)) * math.exp(-(t - 0.045) / 0.11) * 0.6) if t >= 0.045 else 0.0
        kc[i] = s1 + s2
    save_wav("combat/kill_confirm.wav", kc, 0.72)

    # Hurt thump (player taking damage)
    hurt = make_buf(0.22)
    mix_into(hurt, pitch_sweep(0.18, 130, 38, 0.065, 2.1), 1.0)
    hun = bandpass(white_noise(0.10, 402), 500, 2600)
    hue = env_exp(len(hun), 0.001, 0.025)
    mix_into(hurt, [hun[i] * hue[i] for i in range(len(hun))], 0.55)
    save_wav("combat/player_hurt.wav", hurt, 0.85)

    # --- Footsteps (sandstone/concrete grit variations) ---
    for idx in range(4):
        fs = make_buf(0.16)
        nz = bandpass(white_noise(0.16, 500 + idx), 260 + idx * 40, 1950 + idx * 120)
        ev = env_exp(len(nz), 0.008, 0.032 + idx * 0.003)
        mix_into(fs, [nz[i] * ev[i] for i in range(len(nz))], 0.8)
        mix_into(fs, pitch_sweep(0.09, 115 + idx * 10, 48, 0.025, 1.2), 0.55)
        save_wav(f"combat/footstep_{idx}.wav", fs, 0.58)

    # Land thud
    land = make_buf(0.22)
    mix_into(land, pitch_sweep(0.18, 110, 36, 0.06, 1.5), 0.9)
    ln = bandpass(white_noise(0.14, 520), 200, 1400)
    le = env_exp(len(ln), 0.004, 0.04)
    mix_into(land, [ln[i] * le[i] for i in range(len(ln))], 0.7)
    save_wav("combat/land_thud.wav", land, 0.72)

    # --- Grenades & C4 ---
    save_wav("combat/grenade_bounce.wav", make_metallic_click(0.10, 1550, 720, 601, 0.55), 0.60)
    save_wav("combat/grenade_pin.wav", make_metallic_click(0.12, 3400, 1800, 602, 0.45), 0.65)

    exp_buf = make_buf(1.55)
    en1 = one_pole_lp(white_noise(1.55, 610), 420)
    ee1 = env_exp(len(en1), 0.003, 0.42)
    mix_into(exp_buf, [en1[i] * ee1[i] for i in range(len(en1))], 1.35)
    en2 = bandpass(white_noise(0.9, 611), 650, 4200)
    ee2 = env_exp(len(en2), 0.002, 0.16)
    mix_into(exp_buf, [en2[i] * ee2[i] for i in range(len(en2))], 0.95)
    mix_into(exp_buf, pitch_sweep(1.1, 135, 22, 0.34, 2.6), 1.35)
    exp_buf = add_slapback(exp_buf, 0.19, 0.32, 0.35, 850.0)
    save_wav("combat/explosion.wav", exp_buf, 0.96)

    # Flashbang ring (gentle high ring + muffled pop)
    fl = make_buf(1.4)
    mix_into(fl, make_gunshot(0.35, 620, (1200, 5000), (200, 1800), 180, 45, 0.06, 0.08, 0.8, 0.7, 0.6, 0.15, 0.06, 0.0, 0.0), 0.85)
    for i in range(len(fl)):
        t = i / SR
        fl[i] += math.sin(2 * math.pi * 4120 * t) * math.exp(-t / 0.55) * 0.22 * min(1.0, t / 0.04)
    save_wav("combat/flashbang.wav", fl, 0.82)

    # Smoke hiss
    sm = make_buf(1.6)
    sn = bandpass(white_noise(1.6, 630), 1400, 6200)
    for i in range(len(sm)):
        t = i / SR
        env = min(1.0, t / 0.08) * math.exp(-max(0.0, t - 0.15) / 0.52)
        sm[i] = sn[i] * env
    save_wav("combat/smoke_pop.wav", sm, 0.72)

    # C4 Beep
    beep = make_buf(0.11)
    for i in range(len(beep)):
        t = i / SR
        env = min(1.0, t / 0.003) * (1.0 if t < 0.075 else max(0.0, 1.0 - (t - 0.075) / 0.03))
        beep[i] = (math.sin(2 * math.pi * 2880 * t) + 0.3 * math.sin(2 * math.pi * 5760 * t)) * env
    save_wav("combat/c4_beep.wav", beep, 0.72)

    # C4 Planted double-beep
    pl = make_buf(0.45)
    mix_into(pl, beep, 0.8, 0.0)
    mix_into(pl, beep, 0.9, 0.14)
    mix_into(pl, make_metallic_click(0.10, 1400, 600, 640, 0.4), 0.5, 0.28)
    save_wav("combat/c4_plant.wav", pl, 0.80)

    # Round win / loss stingers (subtle modern tactical brass/synth chords)
    win = make_buf(0.95)
    for f, off, dur_f in [(392.0, 0.0, 0.7), (493.88, 0.09, 0.75), (587.33, 0.18, 0.77)]:
        for i in range(int(dur_f * SR)):
            t = i / SR
            idx = int(off * SR) + i
            if idx < len(win):
                ev = min(1.0, t / 0.025) * math.exp(-t / 0.34)
                win[idx] += (math.sin(2 * math.pi * f * t) + 0.25 * math.sin(4 * math.pi * f * t)) * ev * 0.38
    save_wav("combat/round_win.wav", win, 0.74)

    lose = make_buf(0.95)
    for f, off, dur_f in [(261.63, 0.0, 0.6), (233.08, 0.18, 0.75)]:
        for i in range(int(dur_f * SR)):
            t = i / SR
            idx = int(off * SR) + i
            if idx < len(lose):
                ev = min(1.0, t / 0.03) * math.exp(-t / 0.38)
                lose[idx] += (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(3 * math.pi * f * t)) * ev * 0.42
    save_wav("combat/round_lose.wav", lose, 0.72)

    # --- Molotov break + fire crackle + smoke extinguish steam hiss ---
    mb = make_buf(0.85)
    # Glass shatter shards
    for s_idx in range(5):
        sh = bandpass(white_noise(0.18, 700 + s_idx), 3200 + s_idx * 450, 9500)
        se = env_exp(len(sh), 0.0008, 0.025 + s_idx * 0.006)
        mix_into(mb, [sh[i] * se[i] for i in range(len(sh))], 0.72, s_idx * 0.018)
    # Whoosh ignition flare
    ign = bandpass(white_noise(0.75, 710), 220, 2100)
    for i in range(len(ign)):
        t = i / SR
        ign[i] *= min(1.0, t / 0.07) * math.exp(-max(0.0, t - 0.08) / 0.28)
    mix_into(mb, ign, 1.15, 0.02)
    mix_into(mb, pitch_sweep(0.28, 165, 58, 0.09, 1.6), 0.85, 0.01)
    save_wav("combat/molotov_break.wav", mb, 0.90)

    burn = make_buf(1.4)
    brn = bandpass(white_noise(1.4, 720), 180, 1450)
    rng_b = random.Random(721)
    for i in range(len(burn)):
        t = i / SR
        fade = min(1.0, t / 0.08) * min(1.0, (1.4 - t) / 0.14)
        crackle = 1.0 + (1.8 if rng_b.random() < 0.002 else 0.0)
        burn[i] = brn[i] * fade * crackle * 0.55
    save_wav("combat/molotov_burn.wav", burn, 0.65)

    ext = make_buf(0.95)
    en_s = bandpass(white_noise(0.95, 730), 2200, 7800)
    for i in range(len(ext)):
        t = i / SR
        ext[i] = en_s[i] * min(1.0, t / 0.03) * math.exp(-t / 0.28)
    save_wav("combat/smoke_extinguish.wav", ext, 0.78)

    # --- Surface-aware footsteps (sand, metal, wood, tile) ---
    for surf, seed_s, lo, hi, p0, p1, pk in [
        ("sand", 801, 450, 3200, 95, 42, 0.48),
        ("metal", 802, 1200, 6400, 340, 185, 0.62),
        ("wood", 803, 180, 1450, 165, 68, 0.60),
        ("tile", 804, 650, 3800, 220, 95, 0.56),
    ]:
        sf = make_buf(0.16)
        nz = bandpass(white_noise(0.16, seed_s), lo, hi)
        ev = env_exp(len(nz), 0.006 if surf != "sand" else 0.018, 0.028 if surf != "sand" else 0.048)
        mix_into(sf, [nz[i] * ev[i] for i in range(len(nz))], 0.85)
        mix_into(sf, pitch_sweep(0.11, p0, p1, 0.025, 1.3), 0.65 if surf != "metal" else 0.52)
        if surf == "metal":
            for i in range(len(sf)):
                t = i / SR
                sf[i] += math.sin(2 * math.pi * 620 * t) * math.exp(-t / 0.045) * 0.25
        save_wav(f"combat/step_{surf}.wav", sf, pk)

    # --- Surface-aware bullet impacts ---
    im_m = make_buf(0.22)
    mix_into(im_m, make_metallic_click(0.16, 2650, 1180, 821, 0.72), 0.9)
    for i in range(len(im_m)):
        t = i / SR
        im_m[i] += math.sin(2 * math.pi * 1950 * t) * math.exp(-t / 0.055) * 0.35
    save_wav("combat/impact_metal.wav", im_m, 0.76)

    im_w = make_buf(0.16)
    mix_into(im_w, pitch_sweep(0.11, 210, 72, 0.032, 1.6), 0.85)
    wn = bandpass(white_noise(0.12, 822), 380, 2200)
    we = env_exp(len(wn), 0.001, 0.022)
    mix_into(im_w, [wn[i] * we[i] for i in range(len(wn))], 0.75)
    save_wav("combat/impact_wood.wav", im_w, 0.72)

    im_st = make_buf(0.16)
    sn_i = bandpass(white_noise(0.14, 823), 900, 4800)
    se_i = env_exp(len(sn_i), 0.001, 0.026)
    mix_into(im_st, [sn_i[i] * se_i[i] for i in range(len(sn_i))], 0.82)
    mix_into(im_st, pitch_sweep(0.08, 150, 52, 0.022, 1.5), 0.65)
    save_wav("combat/impact_stone.wav", im_st, 0.70)

    # --- C4 drop & pickup cues ---
    c4d = make_buf(0.24)
    mix_into(c4d, pitch_sweep(0.16, 145, 52, 0.045, 1.4), 0.9)
    mix_into(c4d, make_metallic_click(0.10, 980, 420, 840, 0.5), 0.55, 0.03)
    save_wav("combat/c4_drop.wav", c4d, 0.74)

    c4p = make_buf(0.26)
    for i in range(len(c4p)):
        t = i / SR
        c4p[i] = (math.sin(2 * math.pi * 660 * t) * math.exp(-t / 0.07) * 0.45 +
                  (math.sin(2 * math.pi * 990 * (t - 0.055)) * math.exp(-(t - 0.055) / 0.09) * 0.55 if t >= 0.055 else 0.0))
    save_wav("combat/c4_pickup.wav", c4p, 0.72)

    # --- Kill-streak stingers (2K / 3K / 4K / ACE) ---
    for name, notes, dur_tot in [
        ("kill_double", [(523.25, 0.0, 0.34), (659.25, 0.08, 0.42)], 0.56),
        ("kill_triple", [(523.25, 0.0, 0.32), (659.25, 0.075, 0.34), (783.99, 0.15, 0.48)], 0.72),
        ("kill_quad", [(440.0, 0.0, 0.40), (554.37, 0.07, 0.40), (659.25, 0.14, 0.44), (880.0, 0.21, 0.56)], 0.88),
        ("kill_ace", [(523.25, 0.0, 0.52), (659.25, 0.08, 0.52), (783.99, 0.16, 0.56), (1046.5, 0.25, 0.88)], 1.24),
    ]:
        sb = make_buf(dur_tot)
        for freq, off, dlen in notes:
            for i in range(int(dlen * SR)):
                t = i / SR
                idx = int(off * SR) + i
                if idx < len(sb):
                    ev = min(1.0, t / 0.014) * math.exp(-t / (dlen * 0.48))
                    sb[idx] += (
                        math.sin(2 * math.pi * freq * t) * 0.52
                        + math.sin(2 * math.pi * freq * 2.0 * t) * 0.22
                        + math.sin(2 * math.pi * freq * 0.5 * t) * 0.20
                    ) * ev
        save_wav(f"combat/{name}.wav", add_slapback(sb, 0.11, 0.24, 0.22, 3200.0), 0.76)

    # --- C4 defuse start wire-snip + defused unlock chime ---
    cds = make_buf(0.32)
    mix_into(cds, make_metallic_click(0.09, 3200, 1100, 860, 0.65), 0.85, 0.0)
    for i in range(int(0.14 * SR)):
        t = i / SR
        cds[int(0.08 * SR) + i] += math.sin(2 * math.pi * (1450.0 + 700.0 * (t / 0.14)) * t) * min(1.0, t / 0.01) * math.exp(-t / 0.065) * 0.5
    save_wav("combat/c4_defuse_start.wav", cds, 0.76)

    cdf = make_buf(0.75)
    for freq, off, dlen in [(587.33, 0.0, 0.34), (783.99, 0.11, 0.38), (1174.66, 0.22, 0.50)]:
        for i in range(int(dlen * SR)):
            t = i / SR
            idx = int(off * SR) + i
            if idx < len(cdf):
                cdf[idx] += (math.sin(2 * math.pi * freq * t) + 0.2 * math.sin(4 * math.pi * freq * t)) * min(1.0, t / 0.015) * math.exp(-t / 0.24) * 0.44
    save_wav("combat/c4_defused.wav", cdf, 0.76)

    print("Generated all layered FPS SFX into", OUT)


if __name__ == "__main__":
    generate_all()
