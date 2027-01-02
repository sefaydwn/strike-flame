#!/usr/bin/env python3
"""Generate compact, original tactical music, ambience, and VHF radio WAV assets.
Uses pure Python stdlib so builds stay reproducible with zero licensing risk.
"""
import math
import os
import random
import struct
import wave

OUT = "/home/antigravity/sefaydwn/strike-flame/assets/audio"
MAX_PEAK_LINEAR = 0.82  # <= -1.7 dBFS headroom below clipping


def _soft_limit(x: float, knee: float = 0.72) -> float:
    ax = abs(x)
    if ax <= knee:
        return x
    excess = ax - knee
    compressed = knee + (1.0 - knee) * math.tanh(excess / max(1.0 - knee, 0.01))
    return math.copysign(compressed, x)


def _normalize_and_save(
    rel_path: str,
    samples: list[float],
    sr: int,
    target_peak: float = 0.78,
    target_rms_db: float | None = None,
) -> tuple[float, int, float, float, float]:
    path = os.path.join(OUT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not samples:
        samples = [0.0]

    # DC offset removal
    mean = sum(samples) / len(samples)
    buf = [s - mean for s in samples]

    # Optional RMS targeting (useful for subtle ambience beds)
    if target_rms_db is not None:
        rms = math.sqrt(sum(s * s for s in buf) / len(buf))
        if rms > 1e-6:
            want_rms = 10.0 ** (target_rms_db / 20.0)
            gain = want_rms / rms
            buf = [s * gain for s in buf]

    # Soft limit & clamp peak ceiling <= MAX_PEAK_LINEAR
    peak_raw = max(abs(s) for s in buf)
    if target_rms_db is None and peak_raw > 1e-6:
        scale = min(target_peak, MAX_PEAK_LINEAR) / peak_raw
        buf = [_soft_limit(s * scale) for s in buf]
    else:
        buf = [_soft_limit(s) for s in buf]

    peak_after = max(abs(s) for s in buf)
    if peak_after > MAX_PEAK_LINEAR:
        clamp_scale = MAX_PEAK_LINEAR / peak_after
        buf = [s * clamp_scale for s in buf]

    pcm = bytearray()
    for s in buf:
        val = max(-1.0, min(1.0, s))
        pcm += struct.pack("<h", int(round(val * 32767.0)))

    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm)

    final_peak = max(abs(s) for s in buf)
    final_rms = math.sqrt(sum(s * s for s in buf) / len(buf))
    peak_db = 20.0 * math.log10(max(final_peak, 1e-9))
    rms_db = 20.0 * math.log10(max(final_rms, 1e-9))
    kb = os.path.getsize(path) / 1024.0
    dur = len(buf) / float(sr)
    return dur, sr, peak_db, rms_db, kb


def _make_seamless_loop(buf: list[float], fade_samples: int) -> list[float]:
    n = len(buf)
    if fade_samples <= 0 or fade_samples * 2 >= n:
        return buf
    out = list(buf)
    for i in range(fade_samples):
        t = i / float(fade_samples)
        # Equal-power crossfade tail into head for zero-click seamless loop
        head_w = math.sin(t * math.pi * 0.5)
        tail_w = math.cos(t * math.pi * 0.5)
        tail_idx = n - fade_samples + i
        blended = buf[i] * head_w + buf[tail_idx] * tail_w
        out[i] = blended
    return out[: n - fade_samples]


def _one_pole_lp(samples: list[float], cutoff_hz: float, sr: int) -> list[float]:
    dt = 1.0 / sr
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    alpha = dt / (rc + dt)
    out = [0.0] * len(samples)
    y = 0.0
    for i, x in enumerate(samples):
        y += alpha * (x - y)
        out[i] = y
    return out


def _one_pole_hp(samples: list[float], cutoff_hz: float, sr: int) -> list[float]:
    lp = _one_pole_lp(samples, cutoff_hz, sr)
    return [samples[i] - lp[i] for i in range(len(samples))]


def _bandpass(samples: list[float], low_hz: float, high_hz: float, sr: int) -> list[float]:
    return _one_pole_hp(_one_pole_lp(samples, high_hz, sr), low_hz, sr)


def _normalize_and_save_stereo(
    rel_path: str,
    left: list[float],
    right: list[float],
    sr: int,
    target_peak: float = 0.74,
    target_rms_db: float | None = None,
) -> tuple[float, int, float, float, float]:
    path = os.path.join(OUT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    n = min(len(left), len(right))
    if n <= 0:
        left, right, n = [0.0], [0.0], 1
    ml = sum(left[:n]) / n
    mr = sum(right[:n]) / n
    bl = [left[i] - ml for i in range(n)]
    br = [right[i] - mr for i in range(n)]

    if target_rms_db is not None:
        rms = math.sqrt((sum(s * s for s in bl) + sum(s * s for s in br)) / (2.0 * n))
        if rms > 1e-6:
            want_rms = 10.0 ** (target_rms_db / 20.0)
            gain = want_rms / rms
            bl = [s * gain for s in bl]
            br = [s * gain for s in br]
    peak_raw = max(max((abs(s) for s in bl), default=0.0), max((abs(s) for s in br), default=0.0))
    if target_rms_db is None and peak_raw > 1e-6:
        scale = min(target_peak, MAX_PEAK_LINEAR) / peak_raw
        bl = [_soft_limit(s * scale) for s in bl]
        br = [_soft_limit(s * scale) for s in br]
    else:
        bl = [_soft_limit(s) for s in bl]
        br = [_soft_limit(s) for s in br]
    peak_after = max(max((abs(s) for s in bl), default=0.0), max((abs(s) for s in br), default=0.0))
    if peak_after > MAX_PEAK_LINEAR:
        cs = MAX_PEAK_LINEAR / peak_after
        bl = [s * cs for s in bl]
        br = [s * cs for s in br]

    pcm = bytearray()
    for i in range(n):
        vl = max(-1.0, min(1.0, bl[i]))
        vr = max(-1.0, min(1.0, br[i]))
        pcm += struct.pack("<hh", int(round(vl * 32767.0)), int(round(vr * 32767.0)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm)
    final_peak = max(max((abs(s) for s in bl), default=0.0), max((abs(s) for s in br), default=0.0))
    final_rms = math.sqrt((sum(s * s for s in bl) + sum(s * s for s in br)) / (2.0 * n))
    peak_db = 20.0 * math.log10(max(final_peak, 1e-9))
    rms_db = 20.0 * math.log10(max(final_rms, 1e-9))
    kb = os.path.getsize(path) / 1024.0
    return n / float(sr), sr, peak_db, rms_db, kb


def _gen_lobby_theme() -> tuple[str, list[float], list[float], int, float, float | None]:
    """20.0s STEREO 24kHz dark-ambient tactical hangar soundscape (CS2 Panorama x SO2 feel)."""
    sr = 24000
    dur = 20.0
    xfade_sec = 1.2
    n = int(round((dur + xfade_sec) * sr))
    left = [0.0] * n
    right = [0.0] * n
    rng = random.Random(3101)

    # 4 brooding D-minor chord cycles (5s each = 20s exact loop)
    bar = 5.0
    sub_notes = [36.71, 29.14, 32.70, 27.50]  # D1, Bb0, C1, A0
    chords = [
        [73.42, 110.00, 146.83, 174.61],  # Dm
        [58.27, 87.31, 116.54, 146.83],   # Bb
        [65.41, 98.00, 130.81, 164.81],   # C
        [55.00, 82.41, 110.00, 130.81],   # Am
    ]
    air_l = [rng.random() * 2.0 - 1.0 for _ in range(n)]
    air_r = [rng.random() * 2.0 - 1.0 for _ in range(n)]
    air_l = _bandpass(air_l, 85.0, 420.0, sr)
    air_r = _bandpass(air_r, 85.0, 420.0, sr)

    pulse_period = 2.5
    for i in range(n):
        t = i / float(sr)
        t_mod = t % dur
        bi = int(t_mod // bar) % 4
        bt = t_mod - bi * bar
        chord_env = min(1.0, bt / 0.55) * min(1.0, (bar - bt) / 0.55)
        chord_env = 0.62 + 0.38 * chord_env

        # Deep cinematic sub-bass drone
        sf = sub_notes[bi]
        sub = (
            math.sin(2.0 * math.pi * sf * t) * 0.68
            + math.sin(2.0 * math.pi * sf * 2.0 * t) * 0.24
        ) * 0.36 * (0.82 + 0.18 * math.sin(2.0 * math.pi * t / bar))

        # Sparse muted distant cinematic bass pulse every 2.5s
        pt = t_mod % pulse_period
        p_env = min(1.0, pt / 0.032) * math.exp(-pt / 0.38)
        p_f = 48.0 + 44.0 * math.exp(-pt / 0.075)
        pulse = math.sin(2.0 * math.pi * p_f * pt) * p_env * 0.28

        # Detuned stereo dark pad (band-limited harmonics, no cheesy sine arpeggio!)
        pl = 0.0
        pr = 0.0
        for ci, cf in enumerate(chords[bi]):
            dl = 0.9955 - ci * 0.0004
            dr = 1.0045 + ci * 0.0004
            # Warm dark sawtooth harmonic blend
            wl = (
                math.sin(2.0 * math.pi * cf * dl * t) * 0.50
                + math.sin(4.0 * math.pi * cf * dl * t) * 0.26
                + math.sin(6.0 * math.pi * cf * dl * t) * 0.14
                + math.sin(8.0 * math.pi * cf * dl * t) * 0.06
            )
            wr = (
                math.sin(2.0 * math.pi * cf * dr * t) * 0.50
                + math.sin(4.0 * math.pi * cf * dr * t) * 0.26
                + math.sin(6.0 * math.pi * cf * dr * t) * 0.14
                + math.sin(8.0 * math.pi * cf * dr * t) * 0.06
            )
            w_pan = 0.11 if ci < 2 else 0.075
            pl += wl * w_pan
            pr += wr * w_pan

        # Very subtle distant dark felt-chord accent at the start of each bar
        hit_env = min(1.0, bt / 0.05) * math.exp(-bt / 1.35)
        hf = chords[bi][2] * 2.0
        felt_l = math.sin(2.0 * math.pi * hf * 0.998 * t) * hit_env * 0.032
        felt_r = math.sin(2.0 * math.pi * hf * 1.002 * t) * hit_env * 0.032

        left[i] = sub + pulse + pl * chord_env + felt_l + air_l[i] * 0.14
        right[i] = sub + pulse + pr * chord_env + felt_r + air_r[i] * 0.14

    # Heavy warm low-pass sculpting for lush dark hangar cinema feel
    left = _one_pole_lp(_one_pole_lp(left, 920.0, sr), 1250.0, sr)
    right = _one_pole_lp(_one_pole_lp(right, 920.0, sr), 1250.0, sr)
    xf = int(round(xfade_sec * sr))
    left_l = _make_seamless_loop(left, xf)
    right_l = _make_seamless_loop(right, xf)
    return "music/lobby_theme.wav", left_l, right_l, sr, 0.72, -19.5


def _gen_c4_tension() -> tuple[str, list[float], int, float, float | None]:
    sr = 24000
    dur = 10.0
    n = int(round(dur * sr))
    buf = [0.0] * n
    rng = random.Random(3102)
    air = _bandpass([rng.random() * 2.0 - 1.0 for _ in range(n)], 180.0, 1450.0, sr)

    ticks: list[float] = []
    tc = 0.0
    while tc < dur - 0.08:
        progress = tc / dur
        ticks.append(tc)
        tc += max(0.48 * (1.0 - progress * 0.68), 0.13)

    tick_idx = 0
    for i in range(n):
        t = i / float(sr)
        p = t / dur
        pulse_rate = 1.6 + p * 3.8
        pulse_mod = 0.55 + 0.45 * math.sin(2.0 * math.pi * pulse_rate * t)
        sub_f = 48.0 + p * 18.0
        sub = (math.sin(2.0 * math.pi * sub_f * t) * 0.72 + math.sin(2.0 * math.pi * sub_f * 2.0 * t) * 0.18) * (0.18 + 0.28 * p) * pulse_mod

        swell_f = 82.41 + p * 44.0
        swell = (
            math.sin(2.0 * math.pi * swell_f * t) * 0.42
            + math.sin(2.0 * math.pi * swell_f * 1.498 * t) * 0.26
            + math.sin(2.0 * math.pi * swell_f * 1.059 * t) * 0.18 * p
        ) * (0.06 + 0.16 * p * p)

        # Tight damped mechanical clock tick (no piercing high sine)
        tick_sig = 0.0
        while tick_idx + 1 < len(ticks) and t >= ticks[tick_idx + 1]:
            tick_idx += 1
        dt = t - ticks[tick_idx]
        if 0.0 <= dt < 0.045:
            tick_sig = (rng.random() * 2.0 - 1.0) * math.exp(-dt / 0.008) * (0.14 + 0.26 * p)

        env_io = min(1.0, t / 0.25) * min(1.0, (dur - t) / 0.18)
        buf[i] = (sub + swell + tick_sig + air[i] * (0.05 + 0.18 * p * p)) * env_io

    buf = _one_pole_lp(buf, 2800.0, sr)
    return "music/c4_tension.wav", buf, sr, 0.78, None


def _gen_round_start() -> tuple[str, list[float], list[float], int, float, float | None]:
    """2.2s STEREO 24kHz cinematic round-start sub impact + dark brass fifth swell."""
    sr = 24000
    dur = 2.2
    n = int(round(dur * sr))
    left = [0.0] * n
    right = [0.0] * n
    rng = random.Random(3103)
    snare = _bandpass([rng.random() * 2.0 - 1.0 for _ in range(n)], 520.0, 4200.0, sr)
    for i in range(n):
        t = i / float(sr)
        drop_f = 42.0 + 108.0 * math.exp(-t / 0.075)
        impact = math.sin(2.0 * math.pi * drop_f * t) * math.exp(-t / 0.36) * 0.65
        atk = min(1.0, t / 0.024)
        s_env = atk * math.exp(-t / 0.72)
        bl = 0.0
        br = 0.0
        for bf, gain in [(73.42, 0.32), (110.0, 0.30), (146.83, 0.24), (220.0, 0.14)]:
            bl += (math.sin(2.0 * math.pi * bf * 0.996 * t) + 0.45 * math.sin(4.0 * math.pi * bf * 0.996 * t) + 0.22 * math.sin(6.0 * math.pi * bf * 0.996 * t)) * gain
            br += (math.sin(2.0 * math.pi * bf * 1.004 * t) + 0.45 * math.sin(4.0 * math.pi * bf * 1.004 * t) + 0.22 * math.sin(6.0 * math.pi * bf * 1.004 * t)) * gain
        hit = snare[i] * math.exp(-t / 0.048) * 0.34
        end_env = min(1.0, (dur - t) / 0.22)
        left[i] = (impact + bl * s_env * 0.38 + hit) * end_env
        right[i] = (impact + br * s_env * 0.38 + hit) * end_env
    left = _one_pole_lp(_one_pole_lp(left, 1650.0, sr), 2200.0, sr)
    right = _one_pole_lp(_one_pole_lp(right, 1650.0, sr), 2200.0, sr)
    return "music/round_start.wav", left, right, sr, 0.78, None


def _gen_amb_outdoor() -> tuple[str, list[float], list[float], int, float, float | None]:
    sr = 16000
    dur = 6.0
    xfade_sec = 0.55
    n = int(round((dur + xfade_sec) * sr))
    rng_l = random.Random(3104)
    rng_r = random.Random(3105)
    rl = [rng_l.random() * 2.0 - 1.0 for _ in range(n)]
    rr = [rng_r.random() * 2.0 - 1.0 for _ in range(n)]
    wl = _one_pole_lp(_one_pole_lp(rl, 380.0, sr), 280.0, sr)
    wr = _one_pole_lp(_one_pole_lp(rr, 380.0, sr), 280.0, sr)
    al = _bandpass(rl, 480.0, 1450.0, sr)
    ar = _bandpass(rr, 480.0, 1450.0, sr)
    bl = [0.0] * n
    br = [0.0] * n
    for i in range(n):
        t = i / float(sr)
        gl = 0.72 + 0.28 * math.sin(2.0 * math.pi * (t / dur))
        gr = 0.72 + 0.28 * math.sin(2.0 * math.pi * (t / dur) + 0.7)
        bl[i] = wl[i] * 1.1 + al[i] * 0.16 * gl
        br[i] = wr[i] * 1.1 + ar[i] * 0.16 * gr
    xf = int(round(xfade_sec * sr))
    return "ambience/amb_outdoor.wav", _make_seamless_loop(bl, xf), _make_seamless_loop(br, xf), sr, 0.72, -23.0


def _gen_amb_indoor() -> tuple[str, list[float], list[float], int, float, float | None]:
    sr = 16000
    dur = 6.0
    xfade_sec = 0.50
    n = int(round((dur + xfade_sec) * sr))
    rng_l = random.Random(3106)
    rng_r = random.Random(3107)
    hl = _bandpass([rng_l.random() * 2.0 - 1.0 for _ in range(n)], 65.0, 310.0, sr)
    hr = _bandpass([rng_r.random() * 2.0 - 1.0 for _ in range(n)], 65.0, 310.0, sr)
    bl = [0.0] * n
    br = [0.0] * n
    for i in range(n):
        t = i / float(sr)
        hum = math.sin(2.0 * math.pi * 50.0 * t) * 0.022 + math.sin(2.0 * math.pi * 100.0 * t) * 0.010
        drift = 0.90 + 0.10 * math.sin(2.0 * math.pi * (t / dur))
        bl[i] = hl[i] * 0.85 * drift + hum
        br[i] = hr[i] * 0.85 * drift + hum
    xf = int(round(xfade_sec * sr))
    return "ambience/amb_indoor.wav", _make_seamless_loop(bl, xf), _make_seamless_loop(br, xf), sr, 0.72, -25.0


def _gen_radio_roger() -> tuple[str, list[float], int, float, float | None]:
    sr = 44100
    dur = 0.36
    n = int(round(dur * sr))
    rng = random.Random(2406)
    noise = _bandpass([rng.random() * 2.0 - 1.0 for _ in range(n)], 900.0, 3200.0, sr)
    buf = [0.0] * n
    for i in range(n):
        t = i / float(sr)
        sig = 0.0
        if t < 0.065:
            sig += noise[i] * 0.65 * math.sin((t / 0.065) * math.pi)
        if 0.065 <= t < 0.165:
            dt = t - 0.065
            env = min(1.0, dt / 0.006) * min(1.0, (0.100 - dt) / 0.010)
            sig += math.sin(2.0 * math.pi * 1320.0 * dt) * 0.56 * env
        if 0.175 <= t < 0.285:
            dt = t - 0.175
            env = min(1.0, dt / 0.006) * min(1.0, (0.110 - dt) / 0.014)
            sig += math.sin(2.0 * math.pi * 1760.0 * dt) * 0.60 * env
        if t >= 0.275:
            sig += noise[i] * 0.42 * math.exp(-(t - 0.275) / 0.025)
        buf[i] = sig
    buf = _bandpass(buf, 450.0, 3600.0, sr)
    return "combat/radio_roger.wav", buf, sr, 0.70, None


def _gen_radio_alert() -> tuple[str, list[float], int, float, float | None]:
    sr = 44100
    dur = 0.42
    n = int(round(dur * sr))
    rng = random.Random(2407)
    noise = _bandpass([rng.random() * 2.0 - 1.0 for _ in range(n)], 1000.0, 3400.0, sr)
    buf = [0.0] * n
    pulses = [(0.055, 0.085, 1680.0), (0.160, 0.085, 1260.0), (0.265, 0.095, 1860.0)]
    for i in range(n):
        t = i / float(sr)
        sig = 0.0
        if t < 0.058:
            sig += noise[i] * 0.68 * math.sin((t / 0.058) * math.pi)
        for start, plen, freq in pulses:
            if start <= t < start + plen:
                dt = t - start
                env = min(1.0, dt / 0.005) * min(1.0, (plen - dt) / 0.010)
                sig += (math.sin(2.0 * math.pi * freq * dt) * 0.56 + math.sin(2.0 * math.pi * freq * 2.0 * dt) * 0.12) * env
        if t >= 0.35:
            sig += noise[i] * 0.45 * math.exp(-(t - 0.35) / 0.022)
        buf[i] = sig
    buf = _bandpass(buf, 500.0, 3700.0, sr)
    return "combat/radio_alert.wav", buf, sr, 0.72, None


def main() -> None:
    total_kb = 0.0
    print("=== Tactical Stereo Audio QA Summary ===")
    for fn in [_gen_lobby_theme, _gen_round_start, _gen_amb_outdoor, _gen_amb_indoor]:
        rel, lch, rch, sr, peak_t, rms_db_t = fn()
        dur, out_sr, peak_db, rms_db, kb = _normalize_and_save_stereo(rel, lch, rch, sr, peak_t, rms_db_t)
        total_kb += kb
        print(f"OK 2ch {rel:26s} dur={dur:5.2f}s sr={out_sr:5d} peak={peak_db:6.2f} dBFS rms={rms_db:6.2f} dBFS size={kb:6.1f} KB")
    for fn in [_gen_c4_tension, _gen_radio_roger, _gen_radio_alert]:
        rel, samples, sr, peak_t, rms_db_t = fn()
        dur, out_sr, peak_db, rms_db, kb = _normalize_and_save(rel, samples, sr, peak_t, rms_db_t)
        total_kb += kb
        print(f"OK 1ch {rel:26s} dur={dur:5.2f}s sr={out_sr:5d} peak={peak_db:6.2f} dBFS rms={rms_db:6.2f} dBFS size={kb:6.1f} KB")
    print(f"TOTAL: {total_kb:.1f} KB ({total_kb / 1024.0:.2f} MB)")


if __name__ == "__main__":
    main()
