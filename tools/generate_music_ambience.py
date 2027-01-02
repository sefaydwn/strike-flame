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


def _gen_lobby_theme() -> tuple[str, list[float], int, float, float | None]:
    sr = 22050
    bpm = 100.0
    beat = 60.0 / bpm
    bar = beat * 4.0  # 2.4s
    dur = bar * 4.0  # 9.6s exact 4-bar loop
    xfade_sec = 0.25
    total_sec = dur + xfade_sec
    n = int(round(total_sec * sr))
    buf = [0.0] * n

    # D minor tactical progression: D2 -> Bb1 -> C2 -> A1
    bass_notes = [73.42, 58.27, 65.41, 55.00]
    pad_chords = [
        [146.83, 174.61, 220.00],  # Dm
        [116.54, 146.83, 174.61],  # Bb
        [130.81, 164.81, 196.00],  # C
        [110.00, 130.81, 164.81],  # Am
    ]
    arp_patterns = [
        [293.66, 349.23, 440.00, 349.23, 293.66, 440.00, 523.25, 440.00],
        [233.08, 293.66, 349.23, 293.66, 233.08, 349.23, 440.00, 349.23],
        [261.63, 329.63, 392.00, 329.63, 261.63, 392.00, 440.00, 392.00],
        [220.00, 261.63, 329.63, 261.63, 220.00, 329.63, 392.00, 329.63],
    ]
    rng = random.Random(2401)
    eighth = beat * 0.5

    for i in range(n):
        t = i / float(sr)
        t_mod = t % dur
        bar_idx = int(t_mod // bar) % 4
        bar_t = t_mod - bar_idx * bar

        # Warm sub-bass with subtle octave harmonic
        bf = bass_notes[bar_idx]
        bass_env = 0.72 + 0.28 * math.cos(2.0 * math.pi * (t_mod / beat))
        bass = (
            math.sin(2.0 * math.pi * bf * t) * 0.68
            + math.sin(2.0 * math.pi * bf * 2.0 * t) * 0.20
            + math.sin(2.0 * math.pi * bf * 0.5 * t) * 0.14
        ) * 0.34 * bass_env

        # Slow dark atmospheric pad
        chord = pad_chords[bar_idx]
        pad_sw = 0.75 + 0.25 * math.sin(2.0 * math.pi * (bar_t / bar) - 0.5)
        pad = 0.0
        for cf in chord:
            pad += (
                math.sin(2.0 * math.pi * cf * t)
                + 0.22 * math.sin(2.0 * math.pi * (cf * 1.003) * t)
                + 0.10 * math.sin(2.0 * math.pi * (cf * 2.0) * t)
            )
        pad = pad * (0.048 * pad_sw)

        # Muted tactical eighth-note synth arp
        step_idx = int(bar_t // eighth) % 8
        step_t = bar_t - step_idx * eighth
        af = arp_patterns[bar_idx][step_idx]
        arp_env = min(1.0, step_t / 0.012) * math.exp(-step_t / 0.11)
        arp = (
            math.sin(2.0 * math.pi * af * t) * 0.72
            + math.sin(2.0 * math.pi * af * 2.0 * t) * 0.18
        ) * 0.13 * arp_env

        # Subtle low heartbeat kick on beat 1 and beat 3
        beat_in_bar = bar_t % (beat * 2.0)
        kick_env = math.exp(-beat_in_bar / 0.09)
        kick_f = 48.0 + 78.0 * math.exp(-beat_in_bar / 0.025)
        kick = math.sin(2.0 * math.pi * kick_f * beat_in_bar) * 0.26 * kick_env

        # Whisper-quiet shaker pulse on off-beat eighths
        sh_t = (bar_t + eighth * 0.5) % beat
        shaker = (rng.random() * 2.0 - 1.0) * math.exp(-sh_t / 0.022) * 0.032

        buf[i] = bass + pad + arp + kick + shaker

    buf = _one_pole_lp(buf, 4200.0, sr)
    looped = _make_seamless_loop(buf, int(round(xfade_sec * sr)))
    return "music/lobby_theme.wav", looped, sr, 0.72, None


def _gen_c4_tension() -> tuple[str, list[float], int, float, float | None]:
    sr = 22050
    dur = 10.0
    n = int(round(dur * sr))
    buf = [0.0] * n
    rng = random.Random(2402)

    # Accelerating tactical tick timestamps from t=0 to t=10s
    ticks: list[float] = []
    tc = 0.0
    while tc < dur - 0.08:
        progress = tc / dur
        ticks.append(tc)
        step = 0.50 * (1.0 - progress * 0.68)
        tc += max(step, 0.13)

    tick_idx = 0
    for i in range(n):
        t = i / float(sr)
        p = t / dur  # 0 -> 1 urgency

        # Escalating sub-bass pulse
        pulse_rate = 1.6 + p * 3.8
        pulse_mod = 0.55 + 0.45 * math.sin(2.0 * math.pi * pulse_rate * t)
        sub_f = 55.0 + p * 18.0
        sub = (
            math.sin(2.0 * math.pi * sub_f * t) * 0.68
            + math.sin(2.0 * math.pi * sub_f * 2.0 * t) * 0.18
        ) * (0.16 + 0.24 * p) * pulse_mod

        # Rising dark minor-second tension swell
        swell_f = 110.0 + p * 75.0
        swell = (
            math.sin(2.0 * math.pi * swell_f * t) * 0.50
            + math.sin(2.0 * math.pi * (swell_f * 1.498) * t) * 0.30
            + math.sin(2.0 * math.pi * (swell_f * 1.059) * t) * 0.20 * p
        ) * (0.04 + 0.14 * p * p)

        # Crisp escalating percussive ticks
        tick_sig = 0.0
        while tick_idx + 1 < len(ticks) and t >= ticks[tick_idx + 1]:
            tick_idx += 1
        dt = t - ticks[tick_idx]
        if 0.0 <= dt < 0.09:
            tf = 920.0 + p * 780.0
            tick_sig = (
                math.sin(2.0 * math.pi * tf * dt) * 0.65
                + (rng.random() * 2.0 - 1.0) * 0.22
            ) * math.exp(-dt / 0.018) * (0.16 + 0.26 * p)

        # Brief tail fade-in / fade-out
        env_io = min(1.0, t / 0.25) * min(1.0, (dur - t) / 0.18)
        buf[i] = (sub + swell + tick_sig) * env_io

    buf = _one_pole_lp(buf, 5200.0, sr)
    return "music/c4_tension.wav", buf, sr, 0.78, None


def _gen_round_start() -> tuple[str, list[float], int, float, float | None]:
    sr = 22050
    dur = 2.1
    n = int(round(dur * sr))
    buf = [0.0] * n
    rng = random.Random(2403)

    for i in range(n):
        t = i / float(sr)

        # Punchy low sub-drop impact
        drop_f = 46.0 + 115.0 * math.exp(-t / 0.085)
        impact = math.sin(2.0 * math.pi * drop_f * t) * math.exp(-t / 0.34) * 0.62

        # Tactical brass fifth stab (D3 + A3 + D4)
        atk = min(1.0, t / 0.018)
        stab_env = atk * math.exp(-t / 0.62)
        brass = (
            math.sin(2.0 * math.pi * 146.83 * t) * 0.40
            + math.sin(2.0 * math.pi * 220.00 * t) * 0.34
            + math.sin(2.0 * math.pi * 293.66 * t) * 0.24
            + math.sin(2.0 * math.pi * 440.00 * t) * 0.10
        ) * 0.42 * stab_env

        # Subtle metallic transient + shimmer tail
        hit_n = (rng.random() * 2.0 - 1.0) * math.exp(-t / 0.032) * 0.14
        shim = math.sin(2.0 * math.pi * 880.0 * t + 0.5 * math.sin(2.0 * math.pi * 6.0 * t)) * min(1.0, t / 0.06) * math.exp(-t / 0.85) * 0.06

        # Smooth end taper
        end_env = min(1.0, (dur - t) / 0.20)
        buf[i] = (impact + brass + hit_n + shim) * end_env

    buf = _one_pole_lp(buf, 6000.0, sr)
    return "music/round_start.wav", buf, sr, 0.78, None


def _gen_amb_outdoor() -> tuple[str, list[float], int, float, float | None]:
    sr = 16000
    dur = 5.0
    xfade_sec = 0.45
    n = int(round((dur + xfade_sec) * sr))
    rng = random.Random(2404)
    raw = [rng.random() * 2.0 - 1.0 for _ in range(n)]
    low_wind = _one_pole_lp(_one_pole_lp(raw, 420.0, sr), 320.0, sr)
    air = _bandpass(raw, 450.0, 1450.0, sr)
    buf = [0.0] * n
    for i in range(n):
        t = i / float(sr)
        gust = 0.72 + 0.28 * math.sin(2.0 * math.pi * (t / dur))
        gust2 = 0.82 + 0.18 * math.cos(2.0 * math.pi * (2.0 * t / dur) + 0.8)
        buf[i] = low_wind[i] * 1.15 * gust + air[i] * 0.18 * gust2
    looped = _make_seamless_loop(buf, int(round(xfade_sec * sr)))
    return "ambience/amb_outdoor.wav", looped, sr, 0.78, -22.0


def _gen_amb_indoor() -> tuple[str, list[float], int, float, float | None]:
    sr = 16000
    dur = 5.0
    xfade_sec = 0.40
    n = int(round((dur + xfade_sec) * sr))
    rng = random.Random(2405)
    raw = [rng.random() * 2.0 - 1.0 for _ in range(n)]
    hvac = _bandpass(raw, 70.0, 340.0, sr)
    buf = [0.0] * n
    for i in range(n):
        t = i / float(sr)
        # Very soft 50Hz/100Hz room hum + filtered HVAC air
        hum = (
            math.sin(2.0 * math.pi * 50.0 * t) * 0.032
            + math.sin(2.0 * math.pi * 100.0 * t) * 0.014
        )
        drift = 0.90 + 0.10 * math.sin(2.0 * math.pi * (t / dur))
        buf[i] = hvac[i] * 0.85 * drift + hum
    looped = _make_seamless_loop(buf, int(round(xfade_sec * sr)))
    return "ambience/amb_indoor.wav", looped, sr, 0.78, -24.0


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
        # Opening VHF squelch burst
        if t < 0.065:
            env = math.sin((t / 0.065) * math.pi)
            sig += noise[i] * 0.65 * env
        # Crisp dual ascending roger-beep: 1320 Hz -> 1760 Hz
        if 0.065 <= t < 0.165:
            dt = t - 0.065
            env = min(1.0, dt / 0.006) * min(1.0, (0.100 - dt) / 0.010)
            sig += math.sin(2.0 * math.pi * 1320.0 * dt) * 0.62 * env
        if 0.175 <= t < 0.285:
            dt = t - 0.175
            env = min(1.0, dt / 0.006) * min(1.0, (0.110 - dt) / 0.014)
            sig += math.sin(2.0 * math.pi * 1760.0 * dt) * 0.66 * env
        # Tail squelch hiss
        if t >= 0.275:
            dt = t - 0.275
            sig += noise[i] * 0.42 * math.exp(-dt / 0.025)
        buf[i] = sig
    buf = _bandpass(buf, 450.0, 3800.0, sr)
    return "combat/radio_roger.wav", buf, sr, 0.74, None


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
                sig += (
                    math.sin(2.0 * math.pi * freq * dt) * 0.60
                    + math.sin(2.0 * math.pi * freq * 2.0 * dt) * 0.14
                ) * env
        if t >= 0.35:
            dt = t - 0.35
            sig += noise[i] * 0.45 * math.exp(-dt / 0.022)
        buf[i] = sig
    buf = _bandpass(buf, 500.0, 3900.0, sr)
    return "combat/radio_alert.wav", buf, sr, 0.76, None


def main() -> None:
    generators = [
        _gen_lobby_theme,
        _gen_c4_tension,
        _gen_round_start,
        _gen_amb_outdoor,
        _gen_amb_indoor,
        _gen_radio_roger,
        _gen_radio_alert,
    ]
    total_kb = 0.0
    print("=== Tactical Audio QA Summary ===")
    for fn in generators:
        rel, samples, sr, peak_t, rms_db_t = fn()
        dur, out_sr, peak_db, rms_db, kb = _normalize_and_save(rel, samples, sr, peak_t, rms_db_t)
        total_kb += kb
        print(f"OK {rel:28s}  dur={dur:5.2f}s  sr={out_sr:5d}  peak={peak_db:6.2f} dBFS  rms={rms_db:6.2f} dBFS  size={kb:6.1f} KB")
    print(f"TOTAL: {total_kb:.1f} KB ({total_kb / 1024.0:.2f} MB)")


if __name__ == "__main__":
    main()
