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


def _soft_limit(x: float, knee: float = 0.86) -> float:
    ax = abs(x)
    if ax <= knee:
        return x
    excess = ax - knee
    compressed = knee + (1.0 - knee) * math.tanh(excess / max(1.0 - knee, 0.01))
    return math.copysign(compressed, x)


def save_wav(
    rel_path: str,
    samples: list[float],
    peak: float = 0.90,
    target_rms_db: float | None = None,
    drive_cap: float = 1.25,
) -> None:
    path = os.path.join(OUT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not samples:
        samples = [0.0]
    # Remove any DC offset
    mean = sum(samples) / len(samples)
    centered = [s - mean for s in samples]
    # Short 4ms fade-out tail prevents click on loop/stop
    fade_n = min(len(centered), int(SR * 0.004))
    for i in range(fade_n):
        centered[-1 - i] *= i / max(fade_n, 1)
    m = max((abs(s) for s in centered), default=1e-6)
    if m < 1e-6:
        scale = 1.0
    elif target_rms_db is not None:
        rms = math.sqrt(sum(s * s for s in centered) / len(centered))
        target_rms = 10.0 ** (target_rms_db / 20.0)
        scale = target_rms / max(rms, 1e-6)
        max_allowed = (peak * drive_cap) / m
        scale = min(scale, max_allowed)
    else:
        scale = peak / m
    data = bytearray()
    for s in centered:
        v = _soft_limit(s * scale, 0.72 if drive_cap > 1.8 else 0.86)
        v = max(-peak, min(peak, v * peak))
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


def biquad_bp(buf: list[float], center_hz: float, q: float = 2.0) -> list[float]:
    w0 = 2.0 * math.pi * max(25.0, min(center_hz, SR * 0.45)) / SR
    cos_w0 = math.cos(w0)
    alpha = math.sin(w0) / (2.0 * max(q, 0.1))
    a0 = 1.0 + alpha
    b0 = alpha / a0
    b2 = -alpha / a0
    a1 = (-2.0 * cos_w0) / a0
    a2 = (1.0 - alpha) / a0
    out = [0.0] * len(buf)
    x1 = x2 = y1 = y2 = 0.0
    for i, x0 in enumerate(buf):
        y0 = b0 * x0 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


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
            out[i] = math.exp(-t / max(decay_s, 0.0005))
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


def add_courtyard_tail(buf: list[float], taps: list[tuple[float, float, float]]) -> list[float]:
    out = list(buf)
    for delay_s, gain, lp_hz in taps:
        d = int(delay_s * SR)
        if d <= 0 or d >= len(buf):
            continue
        ref = one_pole_lp(buf, lp_hz)
        for i in range(d, len(out)):
            out[i] += ref[i - d] * gain
    return out


def make_mech_transient(
    dur: float,
    modes: list[tuple[float, float, float]],
    noise_band: tuple[float, float],
    decay_ms: float,
    seed: int,
    noise_gain: float = 0.72,
    snap_gain: float = 0.65,
) -> list[float]:
    """Physically motivated metallic/polymer impact via impulse-excited inharmonic resonators."""
    buf = make_buf(dur)
    n = len(buf)
    raw = white_noise(dur, seed)
    # 1. Very short sharp mechanical impact snap (no pitch-swept sine blip!)
    snap_band = bandpass(raw, noise_band[0], noise_band[1])
    snap_env = env_exp(n, 0.00025, max(decay_ms * 0.00065, 0.0025))
    mix_into(buf, [snap_band[i] * snap_env[i] for i in range(n)], snap_gain)
    # 2. Body friction / housing clack filtered noise
    body_env = env_exp(n, 0.0005, max(decay_ms * 0.001, 0.005))
    mix_into(buf, [snap_band[i] * body_env[i] for i in range(n)], noise_gain * 0.55)
    # 3. Tight resonant steel/polymer modes excited by a sharp noise impulse
    exc = [raw[i] * math.exp(-i / (SR * 0.0014)) for i in range(n)]
    for freq_hz, q, gain in modes:
        res = biquad_bp(exc, freq_hz, q)
        dec_s = max(decay_ms * 0.0012 * (1200.0 / max(freq_hz, 300.0)), 0.004)
        e = env_exp(n, 0.0002, dec_s)
        mix_into(buf, [res[i] * e[i] for i in range(n)], gain)
    return buf


def make_slide_friction(dur: float, low_hz: float, high_hz: float, seed: int, peak_pos: float = 0.45) -> list[float]:
    """Controlled metal-on-metal or polymer sliding scrape."""
    n = int(SR * dur)
    nz = bandpass(white_noise(dur, seed), low_hz, high_hz)
    out = [0.0] * n
    rng = random.Random(seed + 7)
    mod = 1.0
    for i in range(n):
        frac = i / max(n - 1, 1)
        if i % 48 == 0:
            mod = 0.68 + rng.random() * 0.58
        if frac < peak_pos:
            env = 0.28 + 0.72 * ((frac / max(peak_pos, 0.05)) ** 0.85)
        else:
            env = ((1.0 - frac) / max(1.0 - peak_pos, 0.05)) ** 1.5
        out[i] = nz[i] * env * mod
    return out


def make_metallic_click(dur: float, f1: float, f2: float, seed: int, noise_gain: float = 0.5) -> list[float]:
    hi: float = max(f1, f2, 400.0)
    lo: float = max(min(f1, f2), 250.0)
    modes: list[tuple[float, float, float]] = [
        (lo, 6.5, 0.52),
        ((lo + hi) * 0.52, 8.5, 0.44),
        (hi * 1.15, 9.5, 0.30),
    ]
    return make_mech_transient(dur, modes, (max(600.0, lo * 0.8), min(9800.0, hi * 2.8)), dur * 95.0, seed, noise_gain=noise_gain, snap_gain=0.80)


def make_gunshot(
    dur: float,
    seed: int,
    crack_hz: tuple[float, float],
    body_hz: tuple[float, float],
    thump_hz: float,
    thump_decay: float,
    body_decay: float,
    mech_modes: list[tuple[float, float, float]],
    crack_gain: float = 1.0,
    body_gain: float = 1.0,
    thump_gain: float = 0.9,
    tail_wet: float = 0.28,
    mech_delay: float = 0.022,
    mech_gain: float = 0.35,
    suppressed: bool = False,
) -> list[float]:
    buf = make_buf(dur)
    n = len(buf)

    # 1. Razor-sharp supersonic muzzle crack (fast 0.2ms attack preserves crest factor)
    n1 = bandpass(white_noise(dur, seed), crack_hz[0], crack_hz[1])
    e1 = env_exp(n, 0.0002, 0.0085 if suppressed else 0.016)
    mix_into(buf, [n1[i] * e1[i] for i in range(n)], crack_gain)

    # 2. Caliber-tuned broadband gunpowder blast body
    n2 = bandpass(white_noise(dur, seed + 17), body_hz[0], body_hz[1])
    e2 = env_exp(n, 0.0006, body_decay)
    mix_into(buf, [n2[i] * e2[i] for i in range(n)], body_gain)

    # 3. Tight damped low-end chest thump (filtered noise burst + short membrane impulse, zero synth laser sweep)
    lo_nz = one_pole_lp(white_noise(dur, seed + 29), thump_hz * 1.45)
    lo_bp = biquad_bp(lo_nz, thump_hz, 1.35)
    e3 = env_exp(n, 0.0008, min(thump_decay, 0.036 if suppressed else 0.055))
    mix_into(buf, [lo_bp[i] * e3[i] for i in range(n)], thump_gain * 1.4)
    # Subtle short fundamental punch (decays cleanly under 28ms so it never reads as a kick drum)
    mem_len = min(n, int(SR * 0.045))
    mem = [math.sin(2.0 * math.pi * thump_hz * (i / SR)) * math.exp(-(i / SR) / min(thump_decay * 0.55, 0.022)) for i in range(mem_len)]
    mix_into(buf, mem, thump_gain * (0.28 if suppressed else 0.45))

    # 4. Caliber-matched mechanical bolt/action transient
    if mech_gain > 0.0:
        mech = make_mech_transient(0.065, mech_modes, (1800.0, 7200.0), 11.0, seed + 41, noise_gain=0.65, snap_gain=0.55)
        mix_into(buf, mech, mech_gain, mech_delay)

    # 5. Diffused multi-tap courtyard reflection tail (natural spatial air without metallic ringing)
    if tail_wet > 0.0:
        taps = [
            (0.042, tail_wet * 0.46, 2600.0 if not suppressed else 1500.0),
            (0.089, tail_wet * 0.34, 1850.0 if not suppressed else 1150.0),
            (0.153, tail_wet * 0.22, 1300.0 if not suppressed else 900.0),
            (0.241, tail_wet * 0.14, 920.0),
        ]
        buf = add_courtyard_tail(buf, taps)
        # Blend subtle filtered late air tail for larger rifles/snipers
        if not suppressed and dur >= 0.45:
            air_n = bandpass(white_noise(dur, seed + 73), 240.0, 1450.0)
            air_e = env_exp(n, 0.015, min(dur * 0.28, 0.22))
            mix_into(buf, [air_n[i] * air_e[i] for i in range(n)], tail_wet * 0.20, 0.028)

    return buf


def generate_all() -> None:
    # --- Weapons (calibrated RMS bands, peak <= -0.8 dBFS, <1ms start) ---
    # Rifles / Shotgun / Heavy: -15.5 to -12.5 dB RMS
    save_wav("weapons/ak47.wav", make_gunshot(
        0.50, 101, (1450, 8200), (190, 2100), 115.0, 0.036, 0.082,
        [(1320, 7.0, 0.45), (2750, 8.5, 0.35), (4100, 9.0, 0.22)],
        crack_gain=1.35, body_gain=1.25, thump_gain=1.05, tail_wet=0.34, mech_delay=0.026, mech_gain=0.42
    ), peak=0.90, target_rms_db=-13.8, drive_cap=2.8)

    save_wav("weapons/m4a4.wav", make_gunshot(
        0.42, 102, (2100, 9800), (300, 2900), 145.0, 0.028, 0.060,
        [(1680, 7.5, 0.42), (3280, 9.0, 0.34), (4950, 10.0, 0.20)],
        crack_gain=1.42, body_gain=1.08, thump_gain=0.88, tail_wet=0.28, mech_delay=0.022, mech_gain=0.44
    ), peak=0.90, target_rms_db=-14.2, drive_cap=2.8)

    save_wav("weapons/famas.wav", make_gunshot(
        0.36, 110, (2250, 10200), (360, 3100), 158.0, 0.026, 0.054,
        [(1920, 8.0, 0.40), (3620, 9.5, 0.32), (5400, 10.5, 0.20)],
        crack_gain=1.38, body_gain=1.04, thump_gain=0.82, tail_wet=0.25, mech_delay=0.020, mech_gain=0.46
    ), peak=0.90, target_rms_db=-14.4, drive_cap=2.8)

    save_wav("weapons/awp.wav", make_gunshot(
        1.08, 104, (920, 7400), (110, 1650), 82.0, 0.052, 0.195,
        [(980, 6.0, 0.40), (2180, 7.5, 0.32), (3650, 8.0, 0.20)],
        crack_gain=1.55, body_gain=1.48, thump_gain=1.35, tail_wet=0.52, mech_delay=0.032, mech_gain=0.28
    ), peak=0.91, target_rms_db=-12.8, drive_cap=2.8)

    save_wav("weapons/ssg08.wav", make_gunshot(
        0.78, 112, (1380, 9200), (185, 2400), 118.0, 0.038, 0.125,
        [(1420, 7.2, 0.42), (2880, 8.5, 0.30), (4450, 9.0, 0.20)],
        crack_gain=1.50, body_gain=1.24, thump_gain=1.02, tail_wet=0.44, mech_delay=0.028, mech_gain=0.38
    ), peak=0.90, target_rms_db=-13.8, drive_cap=2.8)

    save_wav("weapons/nova.wav", make_gunshot(
        0.68, 109, (840, 6600), (95, 1750), 90.0, 0.048, 0.150,
        [(1120, 6.5, 0.42), (2350, 7.5, 0.28), (3800, 8.0, 0.18)],
        crack_gain=1.30, body_gain=1.52, thump_gain=1.28, tail_wet=0.42, mech_delay=0.030, mech_gain=0.25
    ), peak=0.91, target_rms_db=-13.2, drive_cap=2.8)

    save_wav("weapons/desert_eagle.wav", make_gunshot(
        0.60, 105, (1280, 8900), (165, 2300), 112.0, 0.042, 0.105,
        [(1540, 7.5, 0.44), (3120, 9.0, 0.34), (4780, 9.5, 0.22)],
        crack_gain=1.42, body_gain=1.38, thump_gain=1.18, tail_wet=0.38, mech_delay=0.024, mech_gain=0.46
    ), peak=0.90, target_rms_db=-13.6, drive_cap=2.8)

    # Pistols / SMGs: -16.5 to -14.5 dB RMS
    save_wav("weapons/glock_18.wav", make_gunshot(
        0.29, 106, (2300, 9800), (420, 3100), 195.0, 0.022, 0.040,
        [(2150, 8.0, 0.45), (3920, 9.5, 0.32), (5600, 10.0, 0.18)],
        crack_gain=1.18, body_gain=0.88, thump_gain=0.68, tail_wet=0.18, mech_delay=0.018, mech_gain=0.52
    ), peak=0.88, target_rms_db=-15.4, drive_cap=2.8)

    save_wav("weapons/mp9.wav", make_gunshot(
        0.25, 108, (2400, 9600), (390, 3200), 210.0, 0.020, 0.036,
        [(2280, 8.5, 0.42), (4150, 9.5, 0.30), (5950, 11.0, 0.18)],
        crack_gain=1.12, body_gain=0.92, thump_gain=0.66, tail_wet=0.15, mech_delay=0.016, mech_gain=0.54
    ), peak=0.88, target_rms_db=-15.6, drive_cap=2.8)

    save_wav("weapons/p90.wav", make_gunshot(
        0.22, 111, (2700, 10600), (480, 3600), 235.0, 0.018, 0.030,
        [(2520, 8.5, 0.40), (4550, 10.0, 0.30), (6300, 11.0, 0.20)],
        crack_gain=1.24, body_gain=0.85, thump_gain=0.58, tail_wet=0.13, mech_delay=0.015, mech_gain=0.58
    ), peak=0.88, target_rms_db=-15.8, drive_cap=2.8)

    # Suppressed: -18.5 to -16.5 dB RMS (authentic air-puff + crisp mechanical bolt snap)
    save_wav("weapons/m4a1_s.wav", make_gunshot(
        0.25, 103, (2800, 9200), (520, 3400), 165.0, 0.020, 0.034,
        [(1820, 8.0, 0.55), (3420, 9.5, 0.40), (5120, 10.5, 0.26)],
        crack_gain=0.85, body_gain=0.72, thump_gain=0.52, tail_wet=0.09, mech_delay=0.012, mech_gain=0.82, suppressed=True
    ), peak=0.84, target_rms_db=-17.0, drive_cap=2.8)

    save_wav("weapons/usp_s.wav", make_gunshot(
        0.21, 107, (3200, 10200), (680, 3900), 210.0, 0.016, 0.024,
        [(2450, 8.5, 0.56), (4320, 10.0, 0.42), (6100, 11.0, 0.28)],
        crack_gain=0.80, body_gain=0.62, thump_gain=0.40, tail_wet=0.06, mech_delay=0.010, mech_gain=0.88, suppressed=True
    ), peak=0.82, target_rms_db=-17.6, drive_cap=2.8)

    # Knife swing & hit
    k_swing = make_buf(0.22)
    kn = bandpass(white_noise(0.22, 201), 650, 3400)
    for i in range(len(k_swing)):
        t = i / SR
        w = math.sin(math.pi * min(1.0, t / 0.19)) ** 1.8
        k_swing[i] = kn[i] * w
    save_wav("weapons/knife_swing.wav", k_swing, peak=0.65, target_rms_db=-19.0)

    k_hit = make_buf(0.18)
    mix_into(k_hit, make_mech_transient(0.14, [(420, 3.0, 0.5), (1680, 6.0, 0.3)], (900, 4800), 26.0, 202, noise_gain=0.95, snap_gain=0.85), 1.0)
    save_wav("weapons/knife_hit.wav", k_hit, peak=0.84, target_rms_db=-15.5)

    # --- Weapon-family mechanical reload & handling foley (0ms start, crisp steel/polymer) ---
    # 1. Rifle (AK-47 / M4 / FAMAS): heavy latch + magwell slide + two-stage bolt carrier rack
    mag_out = make_buf(0.24)
    mix_into(mag_out, make_mech_transient(0.065, [(1180, 7.0, 0.55), (2620, 9.0, 0.42), (4350, 10.0, 0.25)], (1600, 6800), 9.0, 301, 0.72, 0.85), 0.95, 0.0)
    mix_into(mag_out, make_slide_friction(0.14, 900, 3400, 302, 0.35), 0.62, 0.025)
    mix_into(mag_out, make_mech_transient(0.055, [(820, 5.5, 0.35), (1940, 7.5, 0.25)], (1200, 4500), 10.0, 303, 0.55, 0.45), 0.55, 0.145)
    save_wav("weapons/mag_out.wav", mag_out, peak=0.78, target_rms_db=-18.5)

    mag_in = make_buf(0.22)
    mix_into(mag_in, make_slide_friction(0.095, 850, 3200, 304, 0.65), 0.58, 0.0)
    mix_into(mag_in, make_mech_transient(0.08, [(540, 4.5, 0.68), (1460, 7.5, 0.50), (3180, 9.5, 0.35)], (1200, 6200), 12.0, 305, 0.80, 0.92), 1.0, 0.070)
    mix_into(mag_in, make_mech_transient(0.045, [(2450, 10.0, 0.50), (4680, 11.0, 0.35)], (2200, 7800), 6.0, 306, 0.55, 0.72), 0.75, 0.105)
    save_wav("weapons/mag_in.wav", mag_in, peak=0.84, target_rms_db=-17.5)

    bolt_rack = make_buf(0.36)
    mix_into(bolt_rack, make_mech_transient(0.06, [(1650, 8.0, 0.55), (3420, 9.5, 0.42)], (1900, 7600), 8.0, 307, 0.75, 0.88), 0.90, 0.0)
    mix_into(bolt_rack, make_slide_friction(0.11, 1300, 4800, 308, 0.5), 0.72, 0.025)
    mix_into(bolt_rack, make_mech_transient(0.095, [(740, 5.0, 0.65), (1880, 8.0, 0.58), (3760, 10.0, 0.42), (5600, 11.0, 0.22)], (1500, 8200), 13.0, 309, 0.92, 1.0), 1.05, 0.145)
    mix_into(bolt_rack, make_slide_friction(0.07, 1500, 5200, 310, 0.3), 0.45, 0.165)
    save_wav("weapons/bolt_rack.wav", bolt_rack, peak=0.86, target_rms_db=-17.0)

    # 2. Pistol (Glock-18 / USP-S / Desert Eagle): crisp light mag release + compact snap + slide drop
    p_out = make_buf(0.18)
    mix_into(p_out, make_mech_transient(0.045, [(2450, 9.0, 0.52), (4420, 10.5, 0.38)], (2400, 8600), 6.0, 311, 0.68, 0.85), 0.92, 0.0)
    mix_into(p_out, make_slide_friction(0.09, 1500, 5200, 312, 0.30), 0.56, 0.020)
    save_wav("weapons/pistol_mag_out.wav", p_out, peak=0.74, target_rms_db=-19.2)

    p_in = make_buf(0.17)
    mix_into(p_in, make_slide_friction(0.07, 1400, 4800, 313, 0.72), 0.52, 0.0)
    mix_into(p_in, make_mech_transient(0.06, [(920, 5.5, 0.55), (2280, 9.0, 0.48), (4650, 10.5, 0.34)], (1800, 8400), 8.5, 314, 0.78, 0.95), 0.96, 0.055)
    save_wav("weapons/pistol_mag_in.wav", p_in, peak=0.80, target_rms_db=-18.0)

    p_slide = make_buf(0.20)
    mix_into(p_slide, make_mech_transient(0.05, [(2100, 8.5, 0.55), (3980, 10.0, 0.44), (6200, 11.0, 0.25)], (2200, 9200), 7.0, 315, 0.82, 0.95), 0.96, 0.0)
    mix_into(p_slide, make_slide_friction(0.055, 1900, 6200, 316, 0.4), 0.48, 0.015)
    mix_into(p_slide, make_mech_transient(0.065, [(1150, 6.0, 0.58), (2950, 9.5, 0.50), (5400, 11.0, 0.28)], (2000, 8800), 9.0, 317, 0.85, 0.92), 1.0, 0.065)
    save_wav("weapons/pistol_slide.wav", p_slide, peak=0.82, target_rms_db=-17.5)

    # 3. SMG (MP9 / P90): tight polymer/stamped-steel compact handling
    smg_out = make_buf(0.20)
    mix_into(smg_out, make_mech_transient(0.05, [(1680, 6.5, 0.50), (3280, 8.0, 0.36)], (1800, 6800), 7.5, 318, 0.72, 0.82), 0.90, 0.0)
    mix_into(smg_out, make_slide_friction(0.11, 1100, 4200, 319, 0.40), 0.58, 0.018)
    save_wav("weapons/smg_mag_out.wav", smg_out, peak=0.76, target_rms_db=-19.0)

    smg_in = make_buf(0.19)
    mix_into(smg_in, make_slide_friction(0.08, 1200, 4400, 320, 0.68), 0.55, 0.0)
    mix_into(smg_in, make_mech_transient(0.07, [(690, 4.5, 0.58), (1950, 7.5, 0.46), (3840, 9.0, 0.32)], (1600, 7600), 10.0, 321, 0.80, 0.90), 0.98, 0.058)
    save_wav("weapons/smg_mag_in.wav", smg_in, peak=0.82, target_rms_db=-18.0)

    smg_bolt = make_buf(0.26)
    mix_into(smg_bolt, make_mech_transient(0.05, [(1980, 8.0, 0.52), (3760, 9.5, 0.38)], (2100, 8000), 6.5, 322, 0.72, 0.88), 0.90, 0.0)
    mix_into(smg_bolt, make_slide_friction(0.085, 1650, 5600, 323, 0.45), 0.66, 0.018)
    mix_into(smg_bolt, make_mech_transient(0.075, [(1020, 5.5, 0.56), (2640, 9.0, 0.48), (4920, 10.5, 0.30)], (1850, 8600), 10.0, 324, 0.88, 0.96), 1.0, 0.105)
    save_wav("weapons/smg_bolt.wav", smg_bolt, peak=0.84, target_rms_db=-17.4)

    # 4. Sniper (AWP / SSG 08): heavy wide box-mag + 4-beat bolt-action cycle (0ms start!)
    sn_out = make_buf(0.28)
    mix_into(sn_out, make_mech_transient(0.075, [(780, 6.0, 0.62), (1780, 8.0, 0.48), (3240, 9.5, 0.28)], (1200, 5800), 12.0, 325, 0.78, 0.88), 0.96, 0.0)
    mix_into(sn_out, make_slide_friction(0.16, 700, 2900, 326, 0.42), 0.66, 0.032)
    save_wav("weapons/sniper_mag_out.wav", sn_out, peak=0.82, target_rms_db=-17.8)

    sn_in = make_buf(0.26)
    mix_into(sn_in, make_slide_friction(0.11, 720, 2800, 327, 0.70), 0.62, 0.0)
    mix_into(sn_in, make_mech_transient(0.095, [(420, 4.5, 0.72), (1180, 7.0, 0.56), (2650, 9.0, 0.40)], (950, 5400), 15.0, 328, 0.85, 0.96), 1.04, 0.085)
    mix_into(sn_in, make_mech_transient(0.055, [(2050, 10.0, 0.50), (3920, 11.0, 0.34)], (1900, 7000), 8.0, 329, 0.60, 0.72), 0.78, 0.130)
    save_wav("weapons/sniper_mag_in.wav", sn_in, peak=0.86, target_rms_db=-17.0)

    # 4-beat sniper bolt cycle: lift handle -> pull back -> push forward -> lock down (0ms start!)
    awp_bolt = make_buf(0.54)
    mix_into(awp_bolt, make_mech_transient(0.055, [(1520, 8.5, 0.52), (3180, 10.0, 0.36)], (1700, 6800), 8.0, 330, 0.72, 0.84), 0.86, 0.0)
    mix_into(awp_bolt, make_slide_friction(0.11, 1150, 4200, 331, 0.50), 0.68, 0.048)
    mix_into(awp_bolt, make_mech_transient(0.065, [(1080, 6.5, 0.56), (2420, 9.0, 0.42)], (1400, 6400), 10.0, 332, 0.80, 0.90), 0.95, 0.165)
    mix_into(awp_bolt, make_slide_friction(0.105, 1300, 4600, 333, 0.45), 0.64, 0.245)
    mix_into(awp_bolt, make_mech_transient(0.085, [(680, 5.0, 0.66), (1780, 8.0, 0.56), (3450, 10.0, 0.40)], (1400, 7400), 12.0, 334, 0.90, 1.0), 1.05, 0.355)
    save_wav("weapons/awp_bolt.wav", awp_bolt, peak=0.86, target_rms_db=-16.8)

    # 5. Shotgun (Nova): distinct plastic-hull shell insert + heavy double-stroke rack-clack pump
    shell_in = make_buf(0.18)
    mix_into(shell_in, make_slide_friction(0.065, 950, 3600, 335, 0.55), 0.52, 0.0)
    mix_into(shell_in, make_mech_transient(0.05, [(640, 4.0, 0.55), (1760, 7.0, 0.38)], (1300, 5200), 7.5, 336, 0.70, 0.78), 0.86, 0.032)
    mix_into(shell_in, make_mech_transient(0.045, [(2680, 9.5, 0.56), (4820, 11.0, 0.36)], (2300, 8200), 6.0, 337, 0.62, 0.88), 0.92, 0.082)
    save_wav("weapons/shell_insert.wav", shell_in, peak=0.80, target_rms_db=-18.4)

    pump = make_buf(0.40)
    mix_into(pump, make_slide_friction(0.12, 850, 3500, 338, 0.45), 0.78, 0.0)
    mix_into(pump, make_mech_transient(0.075, [(680, 4.8, 0.68), (1680, 7.5, 0.52), (3120, 9.0, 0.36)], (1200, 6200), 11.0, 339, 0.88, 0.96), 1.0, 0.090)
    mix_into(pump, make_slide_friction(0.11, 980, 3800, 340, 0.50), 0.72, 0.185)
    mix_into(pump, make_mech_transient(0.085, [(540, 4.5, 0.74), (1520, 7.5, 0.58), (3380, 9.5, 0.40)], (1150, 6800), 13.0, 341, 0.92, 1.02), 1.08, 0.275)
    save_wav("weapons/shotgun_pump.wav", pump, peak=0.88, target_rms_db=-16.2)

    # 6. Handling: draw, drop, scope zoom detent, crisp dry-fire pin
    w_draw = make_buf(0.19)
    mix_into(w_draw, make_slide_friction(0.12, 600, 2600, 342, 0.42), 0.58, 0.0)
    mix_into(w_draw, make_mech_transient(0.05, [(1850, 8.0, 0.42), (3680, 9.5, 0.30)], (1800, 6800), 7.0, 343, 0.52, 0.68), 0.72, 0.085)
    save_wav("weapons/weapon_draw.wav", w_draw, peak=0.72, target_rms_db=-20.0)

    w_drop = make_buf(0.28)
    mix_into(w_drop, make_mech_transient(0.09, [(480, 4.0, 0.70), (1290, 6.5, 0.48), (2750, 8.5, 0.28)], (850, 4800), 14.0, 344, 0.85, 0.90), 0.95, 0.0)
    mix_into(w_drop, make_mech_transient(0.06, [(720, 5.0, 0.42), (1860, 7.5, 0.30)], (1100, 4600), 9.0, 345, 0.58, 0.58), 0.55, 0.115)
    save_wav("weapons/weapon_drop.wav", w_drop, peak=0.78, target_rms_db=-18.8)

    scope_zoom = make_buf(0.09)
    mix_into(scope_zoom, make_mech_transient(0.035, [(2950, 11.0, 0.55), (5120, 12.0, 0.40)], (2600, 9400), 4.5, 346, 0.45, 0.78), 0.85, 0.0)
    mix_into(scope_zoom, make_mech_transient(0.025, [(3820, 12.0, 0.36)], (3200, 9800), 3.5, 347, 0.32, 0.52), 0.55, 0.028)
    save_wav("weapons/scope_zoom.wav", scope_zoom, peak=0.68, target_rms_db=-20.5)

    dry = make_mech_transient(0.065, [(2880, 10.5, 0.62), (5180, 11.5, 0.42)], (2400, 9600), 5.0, 348, 0.48, 0.92)
    save_wav("weapons/dry_fire.wav", dry, peak=0.68, target_rms_db=-20.2)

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
