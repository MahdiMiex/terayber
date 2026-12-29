#!/usr/bin/env python3
"""
High-Energy Two-Phase Prologue Audio & Foley Generator for SECTOR ZERO.

Generates 6 studio-mastered 44.1 kHz 16-bit PCM WAV assets (clean mastering, zero clipping,
strictly ZERO voice/speech/blips):
  1. assets/audio/music/bgm_prologue_tension.wav
       Phase A (Pre-Breakout / Cell Tension): 16.0s seamless loop, cold orbital hull hum +
       tight low rhythmic heartbeat pulse + sterile bio-monitor resonance.
  2. assets/audio/music/bgm_prologue_escape.wav
       Phase B (Lockdown Escape Track): 29.0909s (16 bars @ 132 BPM) seamless dark gritty
       cyberpunk/industrial thriller loop — distorted rolling minor-key bassline, tight
       punchy kick & metallic snare, tense muted rhythmic synth stabs, ominous dark pad
       swells (Katana ZERO / Ghostrunner high-stakes escape feel, zero cheery arcade lead).
  3. assets/audio/sfx/sfx_pod_glass_crack.wav
       Tight brittle cryo-glass stress impact & spreading hairline fracture.
  4. assets/audio/sfx/sfx_pod_glass_shatter.wav
       Crisp layered glass shatter burst + pressurized cold cryo-vapor release hiss.
  5. assets/audio/sfx/sfx_neural_purge_shock.wav
       Visceral heavy sub-bass impact drop + sharp electrical power-down vacuum + brief
       harsh digital static tear (ZERO laser/arcade pitch-chirp), collapsing cleanly to
       total dead silence.
  6. assets/audio/sfx/sfx_power_blackout.wav
       Heavy industrial electrical breaker clunk + descending transformer hum for Beat 4
       airlock lights-out blackout.
"""

from __future__ import annotations

import math
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
MUSIC_DIR = ROOT / "assets" / "audio" / "music"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
SR = 44100


# ==============================================================================
# DSP & MASTERING HELPERS
# ==============================================================================

def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def fft_filter(
    x: np.ndarray,
    sr: int,
    low_hz: float | None = None,
    high_hz: float | None = None,
    order: float = 2.0,
) -> np.ndarray:
    """Zero-phase periodic FFT Butterworth filter (100% seamless on loops)."""
    is_1d = x.ndim == 1
    arr = np.asarray(x, dtype=np.float64)[:, None] if is_1d else np.asarray(x, dtype=np.float64)
    n = arr.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    mag = np.ones_like(freqs)
    if high_hz is not None and high_hz > 0.0:
        mag /= np.sqrt(1.0 + (freqs / high_hz) ** (2.0 * order))
    if low_hz is not None and low_hz > 0.0:
        safe_f = np.maximum(freqs, 1e-6)
        hp = 1.0 / np.sqrt(1.0 + (low_hz / safe_f) ** (2.0 * order))
        hp[0] = 0.0
        mag *= hp
    spec = np.fft.rfft(arr, axis=0)
    out = np.fft.irfft(spec * mag[:, None], n=n, axis=0)
    return out[:, 0] if is_1d else out


def circular_reverb(
    stereo: np.ndarray,
    sr: int,
    decay: float = 0.78,
    wet: float = 0.24,
    damp_hz: float = 3400.0,
) -> np.ndarray:
    """Frequency-domain circular Schroeder reverb so loop tails wrap seamlessly."""
    n = stereo.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    omega = 2.0 * np.pi * freqs / sr
    z_inv = np.exp(-1j * omega)
    damp_lp = 1.0 / np.sqrt(1.0 + (freqs / damp_hz) ** 2.0)

    comb_taps = [1116, 1277, 1422, 1557]
    ap_taps = [441, 225]
    out = np.zeros_like(stereo)

    for ch in range(2):
        spread = 0 if ch == 0 else 23
        spec = np.fft.rfft(stereo[:, ch])
        comb_sum = np.zeros_like(spec)
        for d in comb_taps:
            m = d + spread
            g = decay * (0.94 + 0.04 * (d / 1600.0))
            zm = z_inv ** m
            h = zm / (1.0 - g * damp_lp * zm)
            comb_sum += spec * h
        comb_sum *= 0.25
        for d in ap_taps:
            m = d + spread
            g = 0.5
            zm = z_inv ** m
            h = (-g + zm) / (1.0 - g * zm)
            comb_sum *= h
        wet_sig = np.fft.irfft(comb_sum, n=n)
        out[:, ch] = stereo[:, ch] * (1.0 - wet * 0.35) + wet_sig * wet
    return out


def soft_limit(x: np.ndarray, target_peak_db: float = -1.2, drive: float = 1.0) -> np.ndarray:
    """Smooth tanh saturation + peak normalization guaranteeing zero clipping."""
    arr = np.asarray(x, dtype=np.float64)
    arr = arr - np.mean(arr, axis=0, keepdims=True)
    if drive > 1.0:
        arr = np.tanh(arr * drive) / math.tanh(drive)
    peak = float(np.max(np.abs(arr)))
    if peak > 1e-9:
        arr = arr * (db_to_lin(target_peak_db) / peak)
    return np.clip(arr, -0.985, 0.985)


def write_wav(path: Path, data: np.ndarray, sr: int = SR) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    arr = np.asarray(data, dtype=np.float64)
    if arr.ndim == 1:
        channels = 1
        pcm = np.round(np.clip(arr, -1.0, 1.0) * 32767.0).astype("<i2")
    else:
        channels = arr.shape[1]
        pcm = np.round(np.clip(arr, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    peak_db = 20.0 * math.log10(max(float(np.max(np.abs(arr))), 1e-12))
    rms_db = 20.0 * math.log10(max(float(np.sqrt(np.mean(arr ** 2))), 1e-12))
    dur = arr.shape[0] / sr
    print(f"  wrote {path.relative_to(ROOT)}  ({dur:.2f}s, {channels}ch, peak={peak_db:.1f} dBFS, rms={rms_db:.1f} dBFS)")


def bandlimited_saw(phase: np.ndarray, harmonics: int = 10) -> np.ndarray:
    """Clean anti-aliased additive sawtooth from phase in radians."""
    out = np.zeros_like(phase, dtype=np.float64)
    for k in range(1, harmonics + 1):
        out += ((-1.0) ** (k + 1)) * np.sin(k * phase) / float(k)
    return out * (2.0 / np.pi)


def add_wrapped(buf: np.ndarray, start_idx: int, grain: np.ndarray) -> None:
    """Adds a 1D or 2D grain into a circular loop buffer with seamless wrap-around."""
    n = buf.shape[0]
    m = grain.shape[0]
    start = start_idx % n
    end = start + m
    if end <= n:
        buf[start:end] += grain
    else:
        first = n - start
        buf[start:n] += grain[:first]
        buf[0:m - first] += grain[first:]


# ==============================================================================
# 1. PHASE A: BGM PROLOGUE TENSION (Cold Orbital Hum + Low Rhythmic Heartbeat)
# ==============================================================================

def generate_bgm_prologue_tension() -> np.ndarray:
    dur = 16.0
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(41001)

    # Exact integer-cycle orbital drone frequencies for 100% clickless loop
    def exact_freq(target_hz: float) -> float:
        return round(target_hz * dur) / dur

    f_sub = exact_freq(55.0)       # A1
    f_fifth = exact_freq(82.41)    # E2
    f_oct = exact_freq(110.0)      # A2
    f_glass = exact_freq(329.63)   # E4
    f_minor = exact_freq(261.63)   # C4
    f_lfo1 = exact_freq(0.125)     # 2 cycles per 16s
    f_lfo2 = exact_freq(0.25)      # 4 cycles per 16s

    # Cold orbital hull hum (left/right gentle binaural shimmer)
    lfo_a = 0.5 + 0.5 * np.sin(2.0 * np.pi * f_lfo1 * t)
    lfo_b = 0.5 + 0.5 * np.cos(2.0 * np.pi * f_lfo2 * t)

    drone_l = (
        0.48 * np.sin(2.0 * np.pi * f_sub * t)
        + 0.22 * np.sin(2.0 * np.pi * f_fifth * t + 0.4)
        + 0.14 * np.sin(2.0 * np.pi * f_oct * t + 0.9 * lfo_a)
        + 0.055 * (0.4 + 0.6 * lfo_a) * np.sin(2.0 * np.pi * f_glass * t)
        + 0.042 * (0.3 + 0.7 * lfo_b) * np.sin(2.0 * np.pi * f_minor * t + 1.1)
    )
    drone_r = (
        0.48 * np.sin(2.0 * np.pi * f_sub * t + 0.12)
        + 0.22 * np.sin(2.0 * np.pi * f_fifth * t + 0.85)
        + 0.14 * np.sin(2.0 * np.pi * f_oct * t + 0.9 * lfo_b)
        + 0.055 * (0.4 + 0.6 * lfo_b) * np.sin(2.0 * np.pi * f_glass * t + 0.7)
        + 0.042 * (0.3 + 0.7 * lfo_a) * np.sin(2.0 * np.pi * f_minor * t + 2.0)
    )

    # Sterile orbital air-circulation band-pass noise bed
    air_l = fft_filter(rng.standard_normal(n), SR, low_hz=180.0, high_hz=920.0, order=2.0) * 0.045
    air_r = fft_filter(rng.standard_normal(n), SR, low_hz=190.0, high_hz=960.0, order=2.0) * 0.045

    stereo = np.stack([drone_l + air_l, drone_r + air_r], axis=1)
    stereo = fft_filter(stereo, SR, low_hz=28.0, high_hz=1750.0, order=2.0)

    # Tight low rhythmic heartbeat pulse (every 1.0s = 60 BPM tension lub-dub)
    pulse_buf = np.zeros((n, 2), dtype=np.float64)
    for beat in range(16):
        # Primary "lub"
        t0 = beat * 1.0
        g_len = int(0.32 * SR)
        gt = np.arange(g_len) / SR
        f_inst = 74.0 * np.exp(-gt * 11.0) + 38.0
        ph = 2.0 * np.pi * np.cumsum(f_inst) / SR
        env = np.exp(-gt * 12.5) * np.minimum(1.0, gt / 0.008)
        lub = np.sin(ph) * env * 0.54
        add_wrapped(pulse_buf, int(round(t0 * SR)), np.stack([lub, lub], axis=1))

        # Secondary softer "dub" 0.24s later
        g2_len = int(0.24 * SR)
        gt2 = np.arange(g2_len) / SR
        f_inst2 = 64.0 * np.exp(-gt2 * 13.0) + 34.0
        ph2 = 2.0 * np.pi * np.cumsum(f_inst2) / SR
        env2 = np.exp(-gt2 * 16.0) * np.minimum(1.0, gt2 / 0.007)
        dub = np.sin(ph2) * env2 * 0.34
        add_wrapped(pulse_buf, int(round((t0 + 0.24) * SR)), np.stack([dub, dub], axis=1))

        # Subtle sterile telemetry sonar ping every 4s (pure harmonic sine, non-speech)
        if beat % 4 == 0:
            p_len = int(0.95 * SR)
            pt = np.arange(p_len) / SR
            penv = np.exp(-pt * 4.8) * np.minimum(1.0, pt / 0.006)
            pf = 880.0 if (beat % 8 == 0) else 659.25
            ping = np.sin(2.0 * np.pi * pf * pt) * penv * 0.065
            pan = 0.35 if (beat % 8 == 0) else 0.65
            add_wrapped(pulse_buf, int(round((t0 + 0.50) * SR)), np.stack([ping * (1.0 - pan), ping * pan], axis=1))

    mix = stereo * 0.68 + pulse_buf * 0.85
    mix = circular_reverb(mix, SR, decay=0.72, wet=0.22, damp_hz=2200.0)
    mix = fft_filter(mix, SR, low_hz=26.0, high_hz=6800.0, order=2.0)
    return soft_limit(mix, target_peak_db=-3.0, drive=1.12)


# ==============================================================================
# 2. PHASE B: BGM PROLOGUE ESCAPE (~132 BPM Dark Gritty Industrial Thriller Loop)
# ==============================================================================

def _make_kick(sr: int) -> np.ndarray:
    n = int(0.24 * sr)
    t = np.arange(n) / sr
    # Tight, heavy industrial kick: punchy transient + deep chest sub
    freq = 42.0 + 132.0 * np.exp(-t * 42.0) + 58.0 * np.exp(-t * 175.0)
    phase = 2.0 * np.pi * np.cumsum(freq) / sr
    body = np.sin(phase) * np.exp(-t * 15.5) * np.minimum(1.0, t / 0.0014)
    punch = np.sin(2.0 * np.pi * 1420.0 * t) * np.exp(-t * 175.0) * 0.34
    sub_drive = np.tanh((body + punch) * 1.75)
    return sub_drive * 0.94


def _make_snare(sr: int, rng: np.random.Generator) -> np.ndarray:
    n = int(0.26 * sr)
    t = np.arange(n) / sr
    # Tight industrial punchy snare body + metallic steel ring
    f_body = 165.0 + 110.0 * np.exp(-t * 48.0)
    ph = 2.0 * np.pi * np.cumsum(f_body) / sr
    body = np.sin(ph) * np.exp(-t * 21.0) * 0.62
    # Inharmonic metallic steel clang overtones (industrial snare character)
    metal = (
        np.sin(2.0 * np.pi * 412.0 * t) * 0.24
        + np.sin(2.0 * np.pi * 689.0 * t) * 0.20
        + np.sin(2.0 * np.pi * 1143.0 * t) * 0.16
        + np.sin(2.0 * np.pi * 1877.0 * t) * 0.12
    ) * np.exp(-t * 24.0)
    # Tight dry gated noise crack
    noise = rng.standard_normal(n)
    noise = fft_filter(noise, sr, low_hz=950.0, high_hz=6800.0, order=2.0)
    gate = np.where(t < 0.115, np.exp(-t * 10.5), np.exp(-(t - 0.115) * 58.0) * math.exp(-0.115 * 10.5))
    snare = body + metal * 0.58 + noise * gate * 0.78
    return np.tanh(snare * 1.65) * 0.88


def _make_metal_perc(sr: int, rng: np.random.Generator) -> np.ndarray:
    """Short dry industrial steel clank / hydraulic rim accent."""
    n = int(0.12 * sr)
    t = np.arange(n) / sr
    ring = (
        np.sin(2.0 * np.pi * 830.0 * t) * 0.42
        + np.sin(2.0 * np.pi * 1317.0 * t) * 0.34
        + np.sin(2.0 * np.pi * 2245.0 * t) * 0.24
    ) * np.exp(-t * 36.0)
    snap = fft_filter(rng.standard_normal(n), sr, low_hz=1800.0, high_hz=7200.0, order=2.0) * np.exp(-t * 85.0) * 0.45
    return np.tanh((ring + snap) * 1.5) * 0.52


def _make_hat(sr: int, rng: np.random.Generator, is_open: bool = False) -> np.ndarray:
    dur = 0.17 if is_open else 0.056
    n = int(dur * sr)
    t = np.arange(n) / sr
    noise = rng.standard_normal(n)
    metal = (
        np.sin(2.0 * np.pi * 3190.0 * t)
        + np.sin(2.0 * np.pi * 4870.0 * t)
        + np.sin(2.0 * np.pi * 6620.0 * t)
    ) * 0.22
    sig = fft_filter(noise * 0.85 + metal, sr, low_hz=5200.0, high_hz=10400.0, order=2.0)
    decay = 19.0 if is_open else 64.0
    env = np.exp(-t * decay) * np.minimum(1.0, t / 0.001)
    return sig * env * (0.44 if is_open else 0.36)


def generate_bgm_prologue_escape() -> np.ndarray:
    """
    ~132 BPM Dark, Gritty Cyberpunk/Industrial Thriller Escape Loop (16 bars = 29.09s).
    Katana ZERO / Ghostrunner high-stakes escape mood:
    - D Phrygian / Locrian dark tension (ZERO bright/cheery major arcade melody!)
    - Distorted rolling minor-key 16th-note industrial bassline
    - Tight punchy industrial kick, metallic snare, dark offbeat steel clanks
    - Tense muted rhythmic low-mid synth stabs & ominous dark pad swells
    """
    bpm = 132.0
    beats_per_bar = 4
    bars = 16
    total_beats = bars * beats_per_bar
    sec_per_beat = 60.0 / bpm
    sec_per_16th = sec_per_beat * 0.25
    total_steps = bars * 16  # 256 sixteenth notes
    dur = total_beats * sec_per_beat
    n = int(round(dur * SR))

    rng = np.random.default_rng(13299)
    kick = _make_kick(SR)
    snare = _make_snare(SR, rng)
    metal_perc = _make_metal_perc(SR, rng)
    hat_c = _make_hat(SR, rng, False)
    hat_o = _make_hat(SR, rng, True)

    drums = np.zeros((n, 2), dtype=np.float64)
    sidechain = np.ones(n, dtype=np.float64)

    # Tight punchy sidechain ducking on every kick hit
    sc_len = int(round(sec_per_beat * 0.56 * SR))
    sc_t = np.arange(sc_len) / SR
    sc_curve = 1.0 - 0.68 * np.exp(-sc_t * 16.0)

    for step in range(total_steps):
        idx = int(round(step * sec_per_16th * SR)) % n
        bar = step // 16
        s_in_bar = step % 16

        # Driving industrial kick pattern: relentless 4-on-floor + gritty syncopated double-kicks
        hit_kick = (
            (s_in_bar in (0, 4, 8, 12))
            or (bar % 2 == 1 and s_in_bar == 14)
            or (bar in (3, 7, 11, 15) and s_in_bar in (10, 15))
        )
        if hit_kick:
            vel = 1.0 if s_in_bar in (0, 4, 8, 12) else 0.84
            add_wrapped(drums, idx, np.stack([kick * vel, kick * vel], axis=1))
            end = idx + sc_len
            if end <= n:
                sidechain[idx:end] = np.minimum(sidechain[idx:end], sc_curve)
            else:
                first = n - idx
                sidechain[idx:n] = np.minimum(sidechain[idx:n], sc_curve[:first])
                sidechain[0:sc_len - first] = np.minimum(sidechain[0:sc_len - first], sc_curve[first:])

        # Tight metallic snare on beats 2 & 4 + aggressive industrial turnarounds
        if s_in_bar in (4, 12) or (bar in (7, 15) and s_in_bar in (14, 15)):
            vel = 1.0 if s_in_bar in (4, 12) else 0.78
            sn = snare * vel
            add_wrapped(drums, idx, np.stack([sn * 0.97, sn * 1.03], axis=1))

        # Industrial metallic clank accents on tense syncopated 16ths
        if s_in_bar in (3, 11) or (bar >= 8 and s_in_bar == 7):
            vel = 0.62 if bar < 8 else 0.76
            pan = 0.28 if (s_in_bar == 3) else 0.72
            add_wrapped(drums, idx, np.stack([metal_perc * vel * (1.0 - pan) * 1.6, metal_perc * vel * pan * 1.6], axis=1))

        # Dark tight 16th hi-hats
        if s_in_bar in (2, 6, 10, 14):
            h = hat_o if (s_in_bar in (2, 10) and bar >= 4) else hat_c
            vel = 0.80 if (s_in_bar in (2, 10)) else 0.62
            add_wrapped(drums, idx, np.stack([h * vel * 1.05, h * vel * 0.95], axis=1))
        elif s_in_bar % 2 == 1:
            vel = 0.42 if (bar < 4) else 0.54
            add_wrapped(drums, idx, np.stack([hat_c * vel * 0.92, hat_c * vel * 1.08], axis=1))

    # Dark Phrygian / Industrial minor bass roots (D1=38, Eb1=39, F1=41, Ab1=44, C#1=37, C1=36)
    # Zero major-chord uplift — pure relentless lockdown tension!
    bar_roots = [
        38, 38, 39, 38,  38, 39, 41, 39,
        38, 38, 39, 44,  38, 39, 41, 37,
    ]

    # 1. Distorted Rolling 16th-Note Industrial Bassline (saw + FM growl + distorted waveshaper + sub)
    bass = np.zeros((n, 2), dtype=np.float64)
    step_samples = int(round(sec_per_16th * SR))
    bt = np.arange(step_samples) / SR

    for step in range(total_steps):
        bar = step // 16
        s = step % 16
        root_midi = bar_roots[bar]
        # Menacing Phrygian rolling bass riff with semitone & octave industrial punches
        if s in (2, 10):
            midi = root_midi + 12
        elif s == 6:
            midi = root_midi + (1 if bar % 2 == 0 else 12)  # dark Phrygian b2 bite
        elif s == 14:
            midi = root_midi + (6 if bar in (3, 11) else 7)  # tritone / fifth sting
        elif s == 15 and bar % 2 == 1:
            midi = root_midi + 1
        else:
            midi = root_midi
        f = midi_to_hz(midi)
        ph = 2.0 * np.pi * f * bt
        saw_a = bandlimited_saw(ph, harmonics=14)
        saw_b = bandlimited_saw(ph * 1.0055 + 0.4, harmonics=12)
        # Aggressive industrial FM mid-growl
        fm_idx = (2.6 if bar < 8 else 3.4) * np.exp(-bt * 16.0) + 0.55
        fm_sig = np.sin(ph + fm_idx * np.sin(2.0 * np.pi * (f * 2.0) * bt))
        sub_sig = np.sin(ph) * 0.62

        accent = 1.0 if s in (0, 3, 6, 8, 11, 14) else 0.74
        env = np.minimum(1.0, bt / 0.003) * np.exp(-bt * (7.5 if s % 2 == 0 else 11.5))
        env *= (1.0 - np.maximum(0.0, (bt - (sec_per_16th - 0.010)) / 0.010))
        env = np.clip(env, 0.0, 1.0)

        # Asymmetric gritty saturation on mid/saw layer while preserving tight clean sub
        raw_l = np.tanh((0.55 * saw_a + 0.58 * fm_sig) * 2.25)
        raw_r = np.tanh((0.55 * saw_b + 0.58 * fm_sig) * 2.25)
        sig_l = (sub_sig + raw_l * 0.56) * env * accent
        sig_r = (sub_sig + raw_r * 0.56) * env * accent
        idx = int(round(step * sec_per_16th * SR)) % n
        add_wrapped(bass, idx, np.stack([sig_l, sig_r], axis=1))

    bass = fft_filter(bass, SR, low_hz=30.0, high_hz=2100.0, order=2.0)
    bass = np.tanh(bass * 1.48) * 0.74

    # 2. Tense Muted Rhythmic Industrial Synth Stabs (dark low-mid pulses, ZERO cheery lead!)
    stabs = np.zeros((n, 2), dtype=np.float64)
    # Short percussive muted Phrygian/tritone dyads on syncopated urgency steps
    stab_steps = (0, 3, 6, 10, 14)
    stab_len = int(round(sec_per_16th * 1.15 * SR))
    st = np.arange(stab_len) / SR
    for bar in range(bars):
        root = bar_roots[bar] + 12  # D2..Ab2 dark midrange register
        # Alternate dark minor-2nd / tritone / minor-3rd muted power dyads
        interval = 1 if (bar % 4 in (2, 3)) else (6 if bar in (7, 11, 15) else 3)
        for s in stab_steps:
            if bar < 2 and s in (3, 14):
                continue
            f1 = midi_to_hz(root)
            f2 = midi_to_hz(root + interval)
            f3 = midi_to_hz(root + 7)
            ph1 = 2.0 * np.pi * f1 * st
            ph2 = 2.0 * np.pi * f2 * st
            ph3 = 2.0 * np.pi * f3 * st
            raw_stab = (
                bandlimited_saw(ph1, harmonics=8) * 0.52
                + bandlimited_saw(ph2 * 1.004, harmonics=7) * 0.36
                + bandlimited_saw(ph3 * 0.997, harmonics=6) * 0.28
            )
            env = np.minimum(1.0, st / 0.004) * np.exp(-st * (18.5 if s in (3, 10) else 13.0))
            vel = 0.92 if (s in (0, 6)) else (0.72 if bar >= 8 else 0.56)
            pan = 0.32 if (s % 2 == 0) else 0.68
            sig = np.tanh(raw_stab * 1.8) * env * vel
            idx = int(round((bar * 16 + s) * sec_per_16th * SR)) % n
            add_wrapped(stabs, idx, np.stack([sig * (1.0 - pan) * 1.4, sig * pan * 1.4], axis=1))
    # Dark muted bandpass so stabs punch through darkly without ever sounding bright/arcade
    stabs = fft_filter(stabs, SR, low_hz=185.0, high_hz=1750.0, order=2.5) * 0.58

    # 3. Dark Pulsing Industrial Sub-Arp Ostinato (low shadowy 16th pulse, bars 4-15)
    pulse_arp = np.zeros((n, 2), dtype=np.float64)
    p_len = int(round(sec_per_16th * 0.95 * SR))
    pt = np.arange(p_len) / SR
    phryg_offsets = [0, 0, 1, 0,  7, 0, 6, 1,  0, 0, 1, 3,  7, 6, 1, 0]
    for step in range(total_steps):
        bar = step // 16
        if bar < 4:
            continue
        s = step % 16
        midi = bar_roots[bar] + 12 + phryg_offsets[s]
        f = midi_to_hz(midi)
        ph = 2.0 * np.pi * f * pt
        tone = bandlimited_saw(ph, harmonics=6) * 0.62 + np.sin(ph + 1.4 * np.sin(ph * 2.0)) * 0.38
        env = np.minimum(1.0, pt / 0.0025) * np.exp(-pt * 24.0)
        vel = 0.68 if bar < 8 else 0.88
        pan = 0.22 if (step % 2 == 0) else 0.78
        idx = int(round(step * sec_per_16th * SR)) % n
        add_wrapped(pulse_arp, idx, np.stack([tone * env * vel * (1.0 - pan), tone * env * vel * pan], axis=1))
    pulse_arp = fft_filter(pulse_arp, SR, low_hz=220.0, high_hz=2350.0, order=2.5) * 0.42

    # 4. Ominous Dark Pad Swells (brooding minor-second / tritone industrial dread, seamless wrap)
    t_full = np.arange(n) / SR
    pad = np.zeros((n, 2), dtype=np.float64)
    swell_lfo = 0.38 + 0.62 * (0.5 - 0.5 * np.cos(2.0 * np.pi * (4.0 / dur) * t_full))
    for bar in range(bars):
        b0 = int(round(bar * 16 * sec_per_16th * SR))
        b1 = min(int(round((bar + 1) * 16 * sec_per_16th * SR)), n)
        lt = np.arange(b1 - b0) / SR
        r = bar_roots[bar] + 12
        # Dark cluster: root + minor third + tritone/fifth detuned saws
        f_r = midi_to_hz(r)
        f_m3 = midi_to_hz(r + 3)
        f_t = midi_to_hz(r + (6 if bar % 4 == 3 else 7))
        sig_l = (
            bandlimited_saw(2.0 * np.pi * f_r * lt, harmonics=5) * 0.46
            + bandlimited_saw(2.0 * np.pi * f_m3 * 1.003 * lt, harmonics=4) * 0.28
            + np.sin(2.0 * np.pi * f_t * lt) * 0.26
        )
        sig_r = (
            bandlimited_saw(2.0 * np.pi * f_r * 0.997 * lt + 0.6, harmonics=5) * 0.46
            + bandlimited_saw(2.0 * np.pi * f_m3 * lt + 1.1, harmonics=4) * 0.28
            + np.sin(2.0 * np.pi * f_t * 1.004 * lt + 0.4) * 0.26
        )
        fade = np.minimum(1.0, lt / 0.14) * np.minimum(1.0, (lt[-1] - lt) / 0.14 + 0.001)
        pad[b0:b1, 0] += sig_l * fade * 0.22
        pad[b0:b1, 1] += sig_r * fade * 0.22
    pad *= swell_lfo[:, None]
    pad = fft_filter(pad, SR, low_hz=95.0, high_hz=980.0, order=2.0)

    # Glue with heavy sidechain pumping & dark industrial chamber reverb
    sc = sidechain[:, None]
    synths = (bass * 1.12 + stabs * 0.96 + pulse_arp * 0.78 + pad * 0.95) * sc
    synths_wet = circular_reverb(synths, SR, decay=0.68, wet=0.16, damp_hz=2100.0)
    drums_wet = circular_reverb(drums, SR, decay=0.46, wet=0.10, damp_hz=2600.0)

    mix = drums_wet * 0.94 + synths_wet * 0.90
    mix = fft_filter(mix, SR, low_hz=28.0, high_hz=11000.0, order=2.0)
    return soft_limit(mix, target_peak_db=-1.0, drive=1.28)


# ==============================================================================
# 3. POD GLASS CRACK SFX (Tight Brittle Glass Stress + Heavy Impact)
# ==============================================================================

def generate_pod_glass_crack() -> np.ndarray:
    dur = 0.56
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    rng = np.random.default_rng(7701)

    # Heavy gloved fist/elbow strike thud against thick armored cryo-glass
    f_thud = 148.0 * np.exp(-t * 28.0) + 52.0
    ph_thud = 2.0 * np.pi * np.cumsum(f_thud) / SR
    thud = np.sin(ph_thud) * np.exp(-t * 22.0) * np.minimum(1.0, t / 0.002) * 0.72

    # Sharp crystalline stress snap + spreading spiderweb crackle micro-impulses
    cracks = np.zeros(n, dtype=np.float64)
    crack_times = [0.004, 0.014, 0.029, 0.048, 0.072, 0.105, 0.148, 0.196, 0.255, 0.320]
    for ci, ct in enumerate(crack_times):
        idx = int(round(ct * SR))
        gl = int(0.085 * SR)
        if idx + gl >= n:
            gl = n - idx
        if gl <= 8:
            continue
        gt = np.arange(gl) / SR
        amp = (0.72 if ci < 3 else 0.38) * (0.85 ** (ci * 0.5))
        f1 = rng.uniform(2200.0, 5200.0)
        f2 = f1 * rng.uniform(1.42, 2.15)
        f3 = rng.uniform(5400.0, 8800.0)
        ping = (
            0.48 * np.sin(2.0 * np.pi * f1 * gt) * np.exp(-gt * 58.0)
            + 0.32 * np.sin(2.0 * np.pi * f2 * gt) * np.exp(-gt * 76.0)
            + 0.24 * np.sin(2.0 * np.pi * f3 * gt) * np.exp(-gt * 110.0)
        )
        burst = rng.standard_normal(gl) * np.exp(-gt * 165.0) * 0.45
        cracks[idx:idx + gl] += (ping + burst) * amp

    cracks = fft_filter(cracks, SR, low_hz=1200.0, high_hz=10500.0, order=2.0)

    # Glass cylinder metallic resonant ring
    ring = (
        np.sin(2.0 * np.pi * 612.0 * t) * 0.14
        + np.sin(2.0 * np.pi * 1190.0 * t) * 0.09
    ) * np.exp(-t * 9.5) * np.minimum(1.0, t / 0.003)

    out = thud + cracks * 0.92 + ring
    fade_out = np.minimum(1.0, (dur - t) / 0.06)
    return soft_limit(out * fade_out, target_peak_db=-1.2, drive=1.18)


# ==============================================================================
# 4. POD GLASS SHATTER SFX (Layered Glass Shatter + Cold Cryo-Vapor Release)
# ==============================================================================

def generate_pod_glass_shatter() -> np.ndarray:
    dur = 1.42
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    rng = np.random.default_rng(7702)

    # Heavy breakthrough punch + pressurized seal pop
    f_pop = 180.0 * np.exp(-t * 24.0) + 46.0
    ph_pop = 2.0 * np.pi * np.cumsum(f_pop) / SR
    pop = np.sin(ph_pop) * np.exp(-t * 16.0) * np.minimum(1.0, t / 0.002) * 0.68

    # Initial explosive glass crash noise burst
    crash_noise = fft_filter(rng.standard_normal(n), SR, low_hz=1400.0, high_hz=11200.0, order=2.0)
    crash_env = np.exp(-t * 11.5) * np.minimum(1.0, t / 0.003)
    crash = crash_noise * crash_env * 0.78

    # 54 staggered crystalline shards bursting outward & cascading onto metal deck
    shards = np.zeros(n, dtype=np.float64)
    for i in range(54):
        if i < 20:
            st = rng.uniform(0.0, 0.14)  # Initial burst
            amp = rng.uniform(0.18, 0.38)
        else:
            st = rng.uniform(0.14, 0.88)  # Falling shards hitting metal floor
            amp = rng.uniform(0.06, 0.18) * math.exp(-(st - 0.14) * 1.9)
        idx = int(round(st * SR))
        gl = min(int(0.14 * SR), n - idx)
        if gl <= 16:
            continue
        gt = np.arange(gl) / SR
        f1 = rng.uniform(2100.0, 7600.0)
        f2 = f1 * rng.uniform(1.31, 1.87)
        dec = rng.uniform(26.0, 68.0)
        s = (
            np.sin(2.0 * np.pi * f1 * gt) * 0.65
            + np.sin(2.0 * np.pi * f2 * gt) * 0.35
        ) * np.exp(-gt * dec) * np.minimum(1.0, gt / 0.0008)
        shards[idx:idx + gl] += s * amp
    shards = fft_filter(shards, SR, low_hz=1600.0, high_hz=11500.0, order=2.0)

    # Pressurized cold cryo-vapor pneumatic release hiss (starts at t=0.03s, billowing smoothly)
    vapor_raw = rng.standard_normal(n)
    vapor_lo = fft_filter(vapor_raw, SR, low_hz=420.0, high_hz=2600.0, order=2.0)
    vapor_hi = fft_filter(vapor_raw, SR, low_hz=2600.0, high_hz=8200.0, order=2.0)
    vt = np.maximum(0.0, t - 0.025)
    v_env = np.minimum(1.0, vt / 0.045) * np.exp(-vt * 2.55)
    vapor = (vapor_lo * 0.48 + vapor_hi * 0.42) * v_env * 0.65

    out = pop + crash * 0.72 + shards * 0.88 + vapor
    fade_out = np.minimum(1.0, (dur - t) / 0.12)
    return soft_limit(out * fade_out, target_peak_db=-1.0, drive=1.20)


# ==============================================================================
# 5. NEURAL PURGE SHOCK SFX (Visceral Sub-Bass Drop + Electrical Vacuum + Static Tear)
# ==============================================================================

def generate_neural_purge_shock() -> np.ndarray:
    """
    Zero laser / arcade pitch-chirp!
    1. Heavy visceral sub-bass chest-impact drop (74 Hz -> 26 Hz over 0.18s + deep rumble)
    2. Brief harsh digital static tear & relay snap (0.00s .. 0.36s)
    3. Sharp non-tonal electrical power-down vacuum (filtered broadband suction + dying 60Hz hum)
    4. Clean hard drop into TOTAL DEAD SILENCE by 1.24s.
    """
    dur = 1.48
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    rng = np.random.default_rng(99408)

    # 1. Heavy visceral sub-bass impact drop (no high pitch sweep — pure chest-shaking low end)
    sub_f = 26.0 + 48.0 * np.exp(-t * 14.0)
    sub_ph = 2.0 * np.pi * np.cumsum(sub_f) / SR
    sub_env = np.minimum(1.0, t / 0.003) * np.exp(-t * 2.55)
    sub_impact = np.tanh(np.sin(sub_ph) * 2.0) * sub_env * 0.92

    # Punchy low-mid physical body thump at t=0
    thump_f = 58.0 + 62.0 * np.exp(-t * 38.0)
    thump = np.sin(2.0 * np.pi * np.cumsum(thump_f) / SR) * np.exp(-t * 16.0) * np.minimum(1.0, t / 0.0015) * 0.52

    # 2. Brief harsh digital static tear (0.00s .. 0.36s, gritty broadband bit-crushed static bursts)
    static = np.zeros(n, dtype=np.float64)
    tear_end = int(0.38 * SR)
    cursor = 0
    while cursor < tear_end:
        hold = int(rng.integers(4, 34))
        val = float(rng.uniform(-1.0, 1.0))
        seg_end = min(tear_end, cursor + hold)
        gate = 0.0 if rng.random() < 0.28 else 1.0
        static[cursor:seg_end] = val * gate
        cursor = seg_end
    st = t[:tear_end]
    # Layer crisp broadband electric arc crackle (non-tonal!)
    arc = rng.standard_normal(tear_end) * np.exp(-st * 11.5)
    static[:tear_end] = (static[:tear_end] * 0.58 + arc * 0.42) * np.exp(-st * 6.8) * np.minimum(1.0, st / 0.0015)
    static = fft_filter(static, SR, low_hz=420.0, high_hz=6800.0, order=2.0)

    # 3. Sharp electrical power-down vacuum (non-tonal collapsing broadband air/noise + dying 60Hz mains hum)
    vac_t = np.maximum(0.0, t - 0.08)
    vac_u = np.clip(vac_t / 0.96, 0.0, 1.0)
    raw_vac = rng.standard_normal(n)
    # Time-varying one-pole low-pass filter sweep on broadband noise (1900Hz -> 75Hz: pure vacuum suffocation!)
    vac_filtered = np.zeros(n, dtype=np.float64)
    lp_state = 0.0
    fc_arr = 75.0 + 1850.0 * ((1.0 - vac_u) ** 2.4)
    alpha_arr = np.clip(2.0 * np.pi * fc_arr / (2.0 * np.pi * fc_arr + SR), 0.002, 0.45)
    for i in range(n):
        lp_state += alpha_arr[i] * (raw_vac[i] - lp_state)
        vac_filtered[i] = lp_state
    vac_env = np.minimum(1.0, vac_t / 0.035) * ((1.0 - vac_u) ** 1.35) * (t >= 0.08)

    # Dying low electrical transformer hum sagging from 60Hz -> 30Hz (no arcade sweep!)
    hum_f = 30.0 + 32.0 * ((1.0 - vac_u) ** 1.8)
    hum_ph = 2.0 * np.pi * np.cumsum(hum_f) / SR
    hum = (np.sin(hum_ph) * 0.65 + np.sin(hum_ph * 2.0) * 0.25 + np.sin(hum_ph * 3.0) * 0.10) * vac_env * 0.34
    vacuum = vac_filtered * vac_env * 1.15 + hum

    # Crisp electrical relay cut-off click at t=1.08s right before dead silence
    click_idx = int(1.06 * SR)
    click_len = int(0.018 * SR)
    ct = np.arange(click_len) / SR
    relay_off = fft_filter(rng.standard_normal(click_len), SR, low_hz=700.0, high_hz=4200.0, order=2.0) * np.exp(-ct * 180.0) * 0.26

    mix = sub_impact * 0.96 + thump + static * 0.64 + vacuum * 0.62
    mix[click_idx:click_idx + click_len] += relay_off

    # Hard clean decay to TOTAL DEAD SILENCE after 1.14s (leaving 0.34s pure zero silence tail)
    tail_cut = np.where(t < 1.04, 1.0, np.clip(1.0 - (t - 1.04) / 0.12, 0.0, 1.0) ** 2.2)
    mix = mix * tail_cut
    mix = fft_filter(mix, SR, low_hz=22.0, high_hz=8800.0, order=2.0)
    mix[int(1.22 * SR):] = 0.0
    return soft_limit(mix, target_peak_db=-0.8, drive=1.22)


# ==============================================================================
# 6. POWER BLACKOUT SFX (Beat 4 Heavy Industrial Breaker Clunk + Transformer Hum)
# ==============================================================================

def generate_power_blackout() -> np.ndarray:
    """
    Heavy industrial electrical main-breaker slam + descending transformer hum
    for Beat 4 airlock lights-out blackout (~1.38s).
    """
    dur = 1.38
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    rng = np.random.default_rng(40419)

    # 1. Heavy metallic breaker throw clunk at t=0.00s + secondary contactor lock at t=0.068s
    clunk = np.zeros(n, dtype=np.float64)
    for t_hit, amp in ((0.000, 1.0), (0.068, 0.68)):
        idx = int(round(t_hit * SR))
        gl = min(int(0.24 * SR), n - idx)
        gt = np.arange(gl) / SR
        f_thud = 48.0 + 115.0 * np.exp(-gt * 38.0)
        thud = np.sin(2.0 * np.pi * np.cumsum(f_thud) / SR) * np.exp(-gt * 20.0) * np.minimum(1.0, gt / 0.0015)
        metal = (
            np.sin(2.0 * np.pi * 318.0 * gt) * 0.40
            + np.sin(2.0 * np.pi * 594.0 * gt) * 0.30
            + np.sin(2.0 * np.pi * 1086.0 * gt) * 0.22
        ) * np.exp(-gt * 34.0)
        snap = fft_filter(rng.standard_normal(gl), SR, low_hz=650.0, high_hz=4400.0, order=2.0) * np.exp(-gt * 95.0) * 0.55
        clunk[idx:idx + gl] += (thud * 0.85 + metal * 0.45 + snap) * amp

    # 2. Descending heavy mains transformer / overhead ballast power-down hum (120Hz/60Hz -> 28Hz)
    hum_t = np.maximum(0.0, t - 0.03)
    hum_u = np.clip(hum_t / 1.18, 0.0, 1.0)
    f_base = 28.0 + 36.0 * ((1.0 - hum_u) ** 1.65)
    ph = 2.0 * np.pi * np.cumsum(f_base) / SR
    hum_env = np.minimum(1.0, hum_t / 0.025) * ((1.0 - hum_u) ** 1.45) * (t >= 0.03)
    transformer = (
        np.sin(ph) * 0.58
        + np.sin(ph * 2.0) * 0.34
        + np.sin(ph * 3.0) * 0.16
        + np.sin(ph * 4.0) * 0.08
    ) * hum_env
    transformer = np.tanh(transformer * 1.45)

    # 3. Brief electrical arc hiss at breaker trip (t=0.00..0.18s)
    arc = fft_filter(rng.standard_normal(n), SR, low_hz=1200.0, high_hz=6200.0, order=2.0)
    arc *= np.exp(-t * 22.0) * np.minimum(1.0, t / 0.002) * 0.32

    mix = clunk * 0.88 + transformer * 0.58 + arc
    fade_out = np.minimum(1.0, (dur - t) / 0.14)
    mix = fft_filter(mix * fade_out, SR, low_hz=24.0, high_hz=8600.0, order=2.0)
    return soft_limit(mix, target_peak_db=-1.0, drive=1.20)


def main() -> None:
    print("Generating SECTOR ZERO Prologue Audio Suite (44.1 kHz 16-bit PCM WAV)...")
    write_wav(MUSIC_DIR / "bgm_prologue_tension.wav", generate_bgm_prologue_tension())
    write_wav(MUSIC_DIR / "bgm_prologue_escape.wav", generate_bgm_prologue_escape())
    write_wav(SFX_DIR / "sfx_pod_glass_crack.wav", generate_pod_glass_crack())
    write_wav(SFX_DIR / "sfx_pod_glass_shatter.wav", generate_pod_glass_shatter())
    write_wav(SFX_DIR / "sfx_neural_purge_shock.wav", generate_neural_purge_shock())
    write_wav(SFX_DIR / "sfx_power_blackout.wav", generate_power_blackout())
    print("Done! Zero voice/speech/blips generated.")


if __name__ == "__main__":
    main()
