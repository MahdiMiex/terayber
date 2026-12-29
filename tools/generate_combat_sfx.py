#!/usr/bin/env python3
"""
Layered Combat SFX Generator for SECTOR ZERO.

Generates 14 distinct, punchy 44.1kHz 16-bit PCM WAV combat & movement foley SFX
with studio headroom (peak <= 0.86, RMS <= -11.0 dB, warm <= 5.8 kHz rolloff so
mobile & PC speakers never clip or fatigue):
  Swings / Whooshes:
    - sfx_melee_swing_light.wav
    - sfx_melee_swing_heavy.wav
    - sfx_uppercut_whoosh.wav
    - sfx_kick_whoosh.wav
    - sfx_kick_high_whoosh.wav
    - sfx_sweep_scrape.wav
  Impacts & Guard Feedback:
    - sfx_melee_hit_light.wav
    - sfx_melee_hit_heavy.wav
    - sfx_kick_hit.wav
    - sfx_sweep_trip_hit.wav
    - sfx_guard_block.wav
    - sfx_guard_break.wav
  Movement Foley:
    - sfx_combat_step_scuff.wav
    - sfx_land_thud.wav
"""

from __future__ import annotations

import math
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
SR = 44100


def db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def lin_to_db(x: float) -> float:
    return 20.0 * math.log10(max(abs(x), 1e-12))


def fft_filter(
    x: np.ndarray,
    sr: int,
    low_hz: float | None = None,
    high_hz: float | None = None,
    order: float = 2.0,
) -> np.ndarray:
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


def fft_bandpass(x: np.ndarray, sr: int, low_hz: float, high_hz: float, order: float = 2.0) -> np.ndarray:
    return fft_filter(x, sr, low_hz=low_hz, high_hz=high_hz, order=order)


def master_and_save_wav(
    path: Path,
    samples: np.ndarray,
    sr: int = SR,
    max_peak: float = 0.82,
    max_rms_db: float = -11.2,
    master_lpf_hz: float = 5600.0,
    master_hpf_hz: float = 34.0,
    sat_drive: float = 1.12,
) -> tuple[float, float]:
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.asarray(samples, dtype=np.float64)
    if x.ndim == 1:
        x = x[:, None]

    # DC removal + warm mastering filter
    x = x - np.mean(x, axis=0, keepdims=True)
    x = fft_filter(x, sr, low_hz=master_hpf_hz, high_hz=master_lpf_hz, order=2.0)

    # Gentle analog soft-saturation
    peak_raw = float(np.max(np.abs(x))) if x.size else 0.0
    if peak_raw > 1e-9 and sat_drive > 1.0:
        x_norm = x / peak_raw
        x = (np.tanh(x_norm * sat_drive) / math.tanh(sat_drive)) * peak_raw

    # Peak scaling + RMS headroom cap so no cue clips or overpowers mobile/PC mixes
    peak_now = float(np.max(np.abs(x))) if x.size else 0.0
    if peak_now > 1e-9:
        x = x * (max_peak / peak_now)
        rms_post = float(np.sqrt(np.mean(x * x)))
        max_rms_lin = db_to_lin(max_rms_db)
        if rms_post > max_rms_lin:
            x = x * (max_rms_lin / rms_post)

    # Smooth micro-fades for zero click
    fade_in = min(int(sr * 0.0020), max(2, x.shape[0] // 14))
    fade_out = min(int(sr * 0.0120), max(4, x.shape[0] // 5))
    if fade_in > 1:
        x[:fade_in] *= (0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, fade_in)))[:, None]
    if fade_out > 1:
        x[-fade_out:] *= (0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, fade_out)))[:, None]

    x = np.clip(x, -0.88, 0.88)
    final_peak = float(np.max(np.abs(x))) if x.size else 0.0
    final_rms = float(np.sqrt(np.mean(x * x))) if x.size else 0.0

    pcm = np.round(x * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(pcm.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())
    return final_peak, lin_to_db(final_rms)


# ==============================================================================
# SWINGS / WHOOSHES
# ==============================================================================

def build_melee_swing_light() -> np.ndarray:
    """Tight, crisp high-mid snap for neutral Jab & Reverse Cross."""
    rng = np.random.default_rng(5101)
    dur = 0.145
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Fast front-loaded snap envelope
    env_snap = np.sin(np.pi * np.power(u, 0.68)) ** 1.9
    hi_cut = fft_bandpass(noise, SR, 1550.0, 4800.0, order=2.2) * env_snap * 0.68
    mid_air = fft_bandpass(noise, SR, 460.0, 1550.0, order=2.0) * (np.sin(np.pi * u) ** 1.5) * 0.55
    # Crisp air-slice whistle (880 -> 410 Hz)
    f_slice = 880.0 - 470.0 * np.power(u, 0.85)
    whistle = np.sin(2.0 * np.pi * np.cumsum(f_slice) / SR) * env_snap * 0.16
    # Subtle quick cuff flick at 25%
    flick = fft_bandpass(rng.standard_normal(n), SR, 2100.0, 4400.0) * np.exp(-((t - 0.032) / 0.011) ** 2) * 0.34
    return hi_cut + mid_air + whistle + flick


def build_melee_swing_heavy() -> np.ndarray:
    """Deeper, fuller weighty whoosh for 3rd-hit Finisher & Forward Lunge."""
    rng = np.random.default_rng(5102)
    dur = 0.275
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Broad heavy air mass sweeping from mid-high down into low-mid chest rush
    env_body = np.sin(np.pi * np.power(u, 0.82)) ** 1.45
    env_rush = np.sin(np.pi * np.power(u, 1.15)) ** 1.65
    low_mass = fft_bandpass(noise, SR, 120.0, 620.0, order=2.2) * env_rush * 0.92
    mid_body = fft_bandpass(noise, SR, 620.0, 2100.0, order=2.0) * env_body * 0.62
    edge_air = fft_bandpass(noise, SR, 2000.0, 4300.0, order=2.0) * np.exp(-((t - 0.085) / 0.038) ** 2) * 0.38
    # Heavy Doppler air-pitch drop (350 -> 108 Hz)
    f_drop = 108.0 + 242.0 * np.exp(-t * 9.5)
    air_tone = np.sin(2.0 * np.pi * np.cumsum(f_drop) / SR) * env_body * 0.30
    return np.tanh((low_mass + mid_body + edge_air + air_tone) * 1.18)


def build_uppercut_whoosh() -> np.ndarray:
    """Rising pitch-swept air slash for Up + Attack (Rising Uppercut)."""
    rng = np.random.default_rng(5103)
    dur = 0.230
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Crossfade from darker low air into bright rising upper-mid slice
    env = np.sin(np.pi * np.power(u, 0.78)) ** 1.5
    low_start = fft_bandpass(noise, SR, 240.0, 980.0, order=2.0) * (1.0 - 0.75 * u) * env * 0.70
    mid_rise = fft_bandpass(noise, SR, 950.0, 2600.0, order=2.0) * np.sin(np.pi * u) * 0.62
    hi_peak = fft_bandpass(noise, SR, 2200.0, 4900.0, order=2.2) * np.power(u, 0.9) * env * 0.58
    # Clear rising pitch sweep (260 -> 1140 Hz)
    f_up = 260.0 + 880.0 * np.power(u, 1.35)
    sweep_tone = (
        0.26 * np.sin(2.0 * np.pi * np.cumsum(f_up) / SR)
        + 0.10 * np.sin(2.0 * np.pi * np.cumsum(f_up * 1.5) / SR)
    ) * env
    return np.tanh((low_start + mid_rise + hi_peak + sweep_tone) * 1.16)


def build_kick_whoosh() -> np.ndarray:
    """Sharp cloth-snap + airy whip clearly distinct from hand strikes (Snap & Push Kicks)."""
    rng = np.random.default_rng(5104)
    dur = 0.175
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Warm leg-momentum air rush (lower-mid pocket)
    leg_env = np.sin(np.pi * u) ** 1.4
    leg_air = fft_bandpass(noise, SR, 175.0, 740.0, order=2.2) * leg_env * 0.78

    # Signature crisp martial-arts pant-cloth snap at t=0.068s (short sharp crack!)
    snap_env = np.exp(-((t - 0.068) / 0.013) ** 2)
    cloth_snap = fft_bandpass(rng.standard_normal(n), SR, 950.0, 3600.0, order=2.2) * snap_env * 0.88
    cloth_pop = np.sin(2.0 * np.pi * (460.0 - 240.0 * u) * t) * snap_env * 0.34

    # Airy whip tail
    whip_tail = fft_bandpass(noise, SR, 1200.0, 3100.0, order=2.0) * np.exp(-((t - 0.092) / 0.032) ** 2) * 0.35
    return np.tanh((leg_air + cloth_snap + cloth_pop + whip_tail) * 1.22)


def build_kick_high_whoosh() -> np.ndarray:
    """Wider spinning whip whoosh for Up + Kick (High Roundhouse)."""
    rng = np.random.default_rng(5105)
    dur = 0.265
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Two-phase rotational momentum: pivot windup -> wide high arc whip
    env_pivot = np.exp(-((t - 0.065) / 0.042) ** 2)
    env_arc = np.exp(-((t - 0.145) / 0.056) ** 2)
    env_snap = np.exp(-((t - 0.132) / 0.014) ** 2)

    pivot_air = fft_bandpass(noise, SR, 160.0, 680.0, order=2.0) * env_pivot * 0.65
    arc_whip = fft_bandpass(noise, SR, 520.0, 2600.0, order=2.0) * env_arc * 0.82
    cloth_crack = fft_bandpass(rng.standard_normal(n), SR, 1100.0, 4200.0, order=2.2) * env_snap * 0.78

    # Rising-then-falling rotational whip resonance (290 -> 680 -> 240 Hz)
    f_spin = 240.0 + 440.0 * np.sin(np.pi * np.clip(u, 0.0, 1.0)) ** 1.3
    whip_tone = np.sin(2.0 * np.pi * np.cumsum(f_spin) / SR) * (env_pivot * 0.4 + env_arc * 0.9) * 0.26
    return np.tanh((pivot_air + arc_whip + cloth_crack + whip_tone) * 1.20)


def build_sweep_scrape() -> np.ndarray:
    """Low cloth whoosh + subtle gritty floor-scuff for Down + Kick (Low Leg Sweep)."""
    rng = np.random.default_rng(5106)
    dur = 0.245
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)
    noise = rng.standard_normal(n)

    # Low grounded sweep whoosh
    env_low = np.sin(np.pi * u) ** 1.4
    low_whoosh = fft_bandpass(noise, SR, 105.0, 520.0, order=2.2) * env_low * 0.80

    # Gritty asphalt boot-slide scrape with micro-roughness texture
    grit_env = np.exp(-((t - 0.095) / 0.060) ** 2) * (0.72 + 0.28 * np.sin(2.0 * np.pi * 64.0 * t))
    floor_scuff = fft_bandpass(rng.standard_normal(n), SR, 460.0, 2350.0, order=2.2) * grit_env * 0.68
    # Quick low cloth flick
    cloth = fft_bandpass(rng.standard_normal(n), SR, 1100.0, 2900.0) * np.exp(-((t - 0.115) / 0.018) ** 2) * 0.34
    # Subtle low floor rumble
    f_floor = 125.0 - 45.0 * u
    floor_body = np.sin(2.0 * np.pi * np.cumsum(f_floor) / SR) * grit_env * 0.28
    return np.tanh((low_whoosh + floor_scuff + cloth + floor_body) * 1.18)


# ==============================================================================
# IMPACTS & GUARD FEEDBACK
# ==============================================================================

def build_melee_hit_light() -> np.ndarray:
    """Tight crisp punch/slash impact for neutral Jab, Cross & Low Spin Cut."""
    rng = np.random.default_rng(5201)
    dur = 0.155
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)

    # Tight punchy mid-low thump (235 -> 68 Hz)
    f_body = 68.0 + 167.0 * np.exp(-t * 48.0)
    body = np.sin(2.0 * np.pi * np.cumsum(f_body) / SR) * np.exp(-t * 21.0) * 0.92
    # Crisp tactile leather/blade slap
    slap = fft_bandpass(noise, SR, 640.0, 3600.0, order=2.0) * np.exp(-t * 42.0) * 0.78
    # Razor micro-crack on initial 10ms impact
    crack = fft_bandpass(rng.standard_normal(n), SR, 2000.0, 5200.0, order=2.2) * np.exp(-t * 110.0) * 0.44
    return np.tanh((body + slap + crack) * 1.32)


def build_melee_hit_heavy() -> np.ndarray:
    """Heavy bass-thump + sharp crack for Finisher, Lunge, and Uppercut."""
    rng = np.random.default_rng(5202)
    dur = 0.285
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)

    # Deep sub-bass thump (168 -> 38 Hz)
    f_sub = 38.0 + 130.0 * np.exp(-t * 34.0)
    sub = np.sin(2.0 * np.pi * np.cumsum(f_sub) / SR) * np.exp(-t * 10.5) * 1.18
    # Sharp high-impact crack transient
    crack = fft_bandpass(rng.standard_normal(n), SR, 1400.0, 5200.0, order=2.2) * np.exp(-t * 68.0) * 0.62
    # Heavy armor crunch & kinetic burst
    crunch = fft_bandpass(noise, SR, 280.0, 2600.0, order=2.0) * np.exp(-t * 22.0) * 0.80
    # Subtle resonant kinetic ring
    ring = (0.16 * np.sin(2.0 * np.pi * 510.0 * t) + 0.08 * np.sin(2.0 * np.pi * 840.0 * t)) * np.exp(-t * 24.0)
    return np.tanh((sub + crack + crunch + ring) * 1.38)


def build_kick_hit() -> np.ndarray:
    """Meaty, resonant low-mid boot impact clearly distinct from punches."""
    rng = np.random.default_rng(5203)
    dur = 0.215
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)

    # Deep resonant chest/torso thump (148 -> 50 Hz) + 190 Hz hollow boot resonance
    f_thump = 50.0 + 98.0 * np.exp(-t * 32.0)
    thump = np.sin(2.0 * np.pi * np.cumsum(f_thump) / SR) * np.exp(-t * 13.5) * 1.15
    chest_res = np.sin(2.0 * np.pi * 188.0 * t + 0.3) * np.exp(-t * 24.0) * 0.44
    # Thick rubber-boot/leather wallop (focused lower-mid than punch slap)
    wallop = fft_bandpass(noise, SR, 220.0, 1550.0, order=2.2) * np.exp(-t * 26.0) * 0.86
    # Quick sole-contact pop
    pop = fft_bandpass(rng.standard_normal(n), SR, 1500.0, 3600.0, order=2.0) * np.exp(-t * 85.0) * 0.30
    return np.tanh((thump + chest_res + wallop + pop) * 1.36)


def build_sweep_trip_hit() -> np.ndarray:
    """Low thud + stumble scuff when tripping an enemy."""
    rng = np.random.default_rng(5204)
    dur = 0.275
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Primary ankle/shin sweep knock at t=0
    f_shin = 52.0 + 95.0 * np.exp(-t * 38.0)
    shin_thud = np.sin(2.0 * np.pi * np.cumsum(f_shin) / SR) * np.exp(-t * 18.0) * 0.98
    shin_tap = fft_bandpass(rng.standard_normal(n), SR, 260.0, 1800.0) * np.exp(-t * 36.0) * 0.62

    # Secondary stumble scuff & floor drop at t=0.065s
    dt = np.maximum(0.0, t - 0.062)
    mask = (t >= 0.062).astype(np.float64)
    stumble_env = mask * np.minimum(1.0, dt / 0.012) * np.exp(-dt * 15.0)
    scuff = fft_bandpass(rng.standard_normal(n), SR, 420.0, 2200.0, order=2.2) * stumble_env * 0.72
    drop_f = 44.0 + 68.0 * np.exp(-dt * 26.0)
    drop_thud = np.sin(2.0 * np.pi * np.cumsum(drop_f * mask) / SR) * stumble_env * 0.56
    return np.tanh((shin_thud + shin_tap + scuff + drop_thud) * 1.28)


def build_guard_block() -> np.ndarray:
    """Dull forearm/metallic guard deflection thud (distinct from bright parry_clang)."""
    rng = np.random.default_rng(5205)
    dur = 0.185
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)

    # Damped forearm/riot-bracer impact absorption
    f_dull = 74.0 + 115.0 * np.exp(-t * 42.0)
    thud = np.sin(2.0 * np.pi * np.cumsum(f_dull) / SR) * np.exp(-t * 20.0) * 0.92
    # Heavily damped low-mid matte armor clack (short decay, NO bright ringing bell!)
    clack = (
        0.48 * np.sin(2.0 * np.pi * 435.0 * t) * np.exp(-t * 34.0)
        + 0.30 * np.sin(2.0 * np.pi * 725.0 * t + 0.4) * np.exp(-t * 46.0)
        + 0.14 * np.sin(2.0 * np.pi * 1090.0 * t) * np.exp(-t * 68.0)
    )
    absorb = fft_bandpass(noise, SR, 280.0, 1750.0, order=2.4) * np.exp(-t * 34.0) * 0.65
    return fft_filter(np.tanh((thud + clack + absorb) * 1.25), SR, low_hz=45.0, high_hz=2600.0, order=2.2)


def build_guard_break() -> np.ndarray:
    """Sharp shattering/cracking impact cue when shattering an enemy's frontal guard."""
    rng = np.random.default_rng(5206)
    dur = 0.390
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Heavy guard-busting low punch
    f_punch = 42.0 + 145.0 * np.exp(-t * 28.0)
    punch = np.sin(2.0 * np.pi * np.cumsum(f_punch) / SR) * np.exp(-t * 9.5) * 1.05

    # Multi-layered cracking/shattering bursts (0ms, 22ms, 52ms)
    cracks = np.zeros(n, dtype=np.float64)
    for delay, amp, lo, hi, dec in [
        (0.000, 0.88, 1100.0, 5200.0, 62.0),
        (0.022, 0.72, 1600.0, 5400.0, 48.0),
        (0.052, 0.56, 900.0, 4200.0, 32.0),
    ]:
        dt = np.maximum(0.0, t - delay)
        m = (t >= delay).astype(np.float64)
        burst = fft_bandpass(rng.standard_normal(n), SR, lo, hi, order=2.0)
        cracks += burst * m * np.minimum(1.0, dt / 0.0025) * np.exp(-dt * dec) * amp

    # Descending metallic fracture tone (distinct from upward/pure parry_clang!)
    f1 = 960.0 * np.exp(-t * 4.2) + 320.0
    f2 = 1520.0 * np.exp(-t * 5.0) + 540.0
    fracture_l = (0.36 * np.sin(2.0 * np.pi * np.cumsum(f1) / SR) + 0.24 * np.sin(2.0 * np.pi * np.cumsum(f2) / SR)) * np.exp(-t * 11.5)
    fracture_r = (0.36 * np.sin(2.0 * np.pi * np.cumsum(f1 * 1.012) / SR + 0.3) + 0.24 * np.sin(2.0 * np.pi * np.cumsum(f2 * 0.992) / SR)) * np.exp(-t * 11.5)

    left = np.tanh((punch + cracks + fracture_l) * 1.32)
    right = np.tanh((punch + cracks * 0.94 + fracture_r) * 1.32)
    return np.stack([left, right], axis=1)


# ==============================================================================
# MOVEMENT FOLEY
# ==============================================================================

def build_combat_step_scuff() -> np.ndarray:
    """Subtle boot-plant scuff on heavy lunge step-ins."""
    rng = np.random.default_rng(5301)
    dur = 0.115
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = np.clip(t / dur, 0.0, 1.0)

    # Quick rubber sole bite + dry grit drag
    f_heel = 72.0 + 82.0 * np.exp(-t * 52.0)
    heel = np.sin(2.0 * np.pi * np.cumsum(f_heel) / SR) * np.exp(-t * 36.0) * 0.45
    scuff_env = np.sin(np.pi * np.power(u, 0.72)) ** 1.35 * np.exp(-t * 12.0)
    scuff = fft_bandpass(rng.standard_normal(n), SR, 420.0, 2100.0, order=2.4) * scuff_env * 0.78
    return fft_filter(heel + scuff, SR, low_hz=90.0, high_hz=2300.0, order=2.4)


def build_land_thud() -> np.ndarray:
    """Crisp grounded two-boot landing thud on jump landings."""
    rng = np.random.default_rng(5302)
    dur = 0.145
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Primary boot impact at 0ms + subtle secondary heel settle at 18ms
    f1 = 48.0 + 92.0 * np.exp(-t * 42.0)
    thud1 = np.sin(2.0 * np.pi * np.cumsum(f1) / SR) * np.exp(-t * 22.0) * 0.85
    sole1 = fft_bandpass(rng.standard_normal(n), SR, 280.0, 1550.0, order=2.2) * np.exp(-t * 46.0) * 0.56

    dt2 = np.maximum(0.0, t - 0.018)
    m2 = (t >= 0.018).astype(np.float64)
    f2 = 54.0 + 72.0 * np.exp(-dt2 * 45.0)
    thud2 = np.sin(2.0 * np.pi * np.cumsum(f2 * m2) / SR) * m2 * np.exp(-dt2 * 28.0) * 0.44
    sole2 = fft_bandpass(rng.standard_normal(n), SR, 340.0, 1700.0, order=2.2) * m2 * np.exp(-dt2 * 52.0) * 0.34
    return fft_filter(np.tanh((thud1 + sole1 + thud2 + sole2) * 1.15), SR, low_hz=42.0, high_hz=2200.0, order=2.2)


def main() -> None:
    specs = [
        ("sfx_melee_swing_light.wav", build_melee_swing_light, 0.76, -12.5, 5400.0, 95.0),
        ("sfx_melee_swing_heavy.wav", build_melee_swing_heavy, 0.80, -11.8, 4800.0, 55.0),
        ("sfx_uppercut_whoosh.wav",   build_uppercut_whoosh,   0.78, -12.2, 5400.0, 85.0),
        ("sfx_kick_whoosh.wav",       build_kick_whoosh,       0.78, -12.2, 4800.0, 80.0),
        ("sfx_kick_high_whoosh.wav",  build_kick_high_whoosh,  0.80, -11.8, 5000.0, 75.0),
        ("sfx_sweep_scrape.wav",      build_sweep_scrape,      0.76, -12.5, 3600.0, 65.0),
        ("sfx_melee_hit_light.wav",   build_melee_hit_light,   0.82, -11.5, 5600.0, 42.0),
        ("sfx_melee_hit_heavy.wav",   build_melee_hit_heavy,   0.85, -11.0, 5600.0, 34.0),
        ("sfx_kick_hit.wav",          build_kick_hit,          0.84, -11.2, 4600.0, 38.0),
        ("sfx_sweep_trip_hit.wav",    build_sweep_trip_hit,    0.82, -11.5, 3800.0, 38.0),
        ("sfx_guard_block.wav",       build_guard_block,       0.78, -12.2, 3200.0, 48.0),
        ("sfx_guard_break.wav",       build_guard_break,       0.85, -11.0, 5800.0, 36.0),
        ("sfx_combat_step_scuff.wav", build_combat_step_scuff, 0.54, -16.0, 2400.0, 90.0),
        ("sfx_land_thud.wav",         build_land_thud,         0.62, -14.5, 2200.0, 42.0),
    ]
    print("=== Generating 14 Layered Combat & Foley SFX (44.1kHz) ===")
    for fname, fn, pk, rms_cap, lpf, hpf in specs:
        sig = fn()
        out_pk, out_rms = master_and_save_wav(
            SFX_DIR / fname,
            sig,
            SR,
            max_peak=pk,
            max_rms_db=rms_cap,
            master_lpf_hz=lpf,
            master_hpf_hz=hpf,
        )
        print(f"  [COMBAT SFX] {fname:<28} dur={sig.shape[0]/SR*1000:5.1f}ms  peak={out_pk:.3f}  rms={out_rms:6.1f}dB")
    print("=== Done! ===")


if __name__ == "__main__":
    main()
