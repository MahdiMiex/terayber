#!/usr/bin/env python3
"""
Deterministic cinematic DSP audio generator for SECTOR ZERO (Phase 9).

Synthesizes warm, rich, well-mixed, zero-click WAV assets:
- 5 seamless loopable multi-zone OST themes (assets/audio/music/)
- 4 seamless loopable environmental ambience beds (assets/audio/ambience/)
- 30+ tactile combat, surface-aware footstep, setpiece, and UI SFX (assets/audio/sfx/)

All assets strictly obey peak <= 0.88 (zero clipping), DC-removed, warm analog/acoustic
timbres (no harsh raw 8-bit square beeps), and exact circular loop wrap-around.
"""

from __future__ import annotations

import math
import os
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "assets" / "audio"
MUSIC_DIR = AUDIO_DIR / "music"
AMB_DIR = AUDIO_DIR / "ambience"
SFX_DIR = AUDIO_DIR / "sfx"

SR_MUSIC = 24000
SR_AMB = 24000
SR_SFX = 32000


# ==============================================================================
# CORE DSP HELPERS (PURE NUMPY, ZERO-CLICK, WARM ANALOG QUALITY)
# ==============================================================================

def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def save_wav(path: Path, samples: np.ndarray, sr: int, target_peak: float = 0.86, is_loop: bool = False) -> tuple[float, float]:
    """Normalize, soft-limit, DC-remove, and write 16-bit PCM WAV. Returns (peak, rms)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.asarray(samples, dtype=np.float64)
    if x.ndim == 1:
        x = x[:, None]

    # DC offset removal per channel
    x = x - np.mean(x, axis=0, keepdims=True)

    # Gentle analog soft-saturation to eliminate transient spikes smoothly
    peak_raw = float(np.max(np.abs(x))) if x.size else 0.0
    if peak_raw > 1e-9:
        x = x / peak_raw
        x = np.tanh(x * 1.18) / math.tanh(1.18)

    if is_loop:
        # Seamless boundary micro-polish (48-sample circular cross-blend so wrap delta ~ 0)
        n_blend = min(64, x.shape[0] // 8)
        if n_blend >= 8:
            # Blend boundary smoothly across wrap without introducing dips
            diff = x[0] - x[-1]
            ramp = np.linspace(0.5, 0.0, n_blend)[:, None]
            x[:n_blend] -= diff * ramp
            x[-n_blend:] += diff * ramp[::-1]
    else:
        # Clean edge fades for one-shots (zero click)
        fade_in = min(int(sr * 0.002), x.shape[0] // 8)
        fade_out = min(int(sr * 0.012), x.shape[0] // 4)
        if fade_in > 1:
            x[:fade_in] *= np.linspace(0.0, 1.0, fade_in)[:, None]
        if fade_out > 1:
            x[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)[:, None]

    peak = float(np.max(np.abs(x))) if x.size else 0.0
    if peak > 1e-9:
        x = x * (target_peak / peak)

    x = np.clip(x, -0.92, 0.92)
    final_peak = float(np.max(np.abs(x)))
    final_rms = float(np.sqrt(np.mean(x * x)))

    pcm = np.round(x * 32767.0).astype(np.int16)
    n_channels = pcm.shape[1]
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(n_channels)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())

    return final_peak, final_rms


def fft_filter(x: np.ndarray, sr: int, low_hz: float | None = None, high_hz: float | None = None, order: float = 2.0) -> np.ndarray:
    """Zero-phase periodic FFT Butterworth-like filter (ideal for seamless loops & clean SFX)."""
    is_1d = x.ndim == 1
    arr = x[:, None] if is_1d else x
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


def circular_reverb(stereo: np.ndarray, sr: int, decay_sec: float = 1.8, wet: float = 0.28, damp_hz: float = 3600.0, seed: int = 101) -> np.ndarray:
    """
    Lush stereo hall reverb using FFT circular convolution.
    Because it wraps circularly around the loop buffer, reverb tails from the end of the
    track spill seamlessly into the beginning with ZERO click or fade dip!
    """
    rng = np.random.default_rng(seed)
    n = stereo.shape[0]
    ir_len = min(n, int(sr * min(decay_sec * 1.4, 3.2)))
    t_ir = np.arange(ir_len, dtype=np.float64) / sr
    env = np.exp(-t_ir * (4.6 / max(decay_sec, 0.15)))
    # Smooth pre-delay attack so early reflections sit naturally behind dry signal
    pre = int(sr * 0.018)
    ir = np.zeros((n, 2), dtype=np.float64)
    noise_l = rng.standard_normal(ir_len) * env
    noise_r = rng.standard_normal(ir_len) * env
    # Subtle early reflections
    for delay_ms, amp_l, amp_r in [(14, 0.35, 0.20), (23, 0.22, 0.34), (37, 0.28, 0.25), (53, 0.18, 0.22)]:
        idx = int(sr * delay_ms / 1000.0)
        if idx < ir_len:
            noise_l[idx] += amp_l
            noise_r[idx] += amp_r
    noise_l = fft_filter(noise_l, sr, low_hz=120.0, high_hz=damp_hz, order=1.6)
    noise_r = fft_filter(noise_r, sr, low_hz=120.0, high_hz=damp_hz, order=1.6)
    if pre < ir_len:
        noise_l[:pre] *= np.linspace(0.0, 1.0, pre)
        noise_r[:pre] *= np.linspace(0.0, 1.0, pre)
    ir[:ir_len, 0] = noise_l
    ir[:ir_len, 1] = noise_r
    ir_norm = np.sqrt(np.sum(ir * ir, axis=0, keepdims=True)) + 1e-9
    ir = ir / ir_norm

    spec_sig = np.fft.rfft(stereo, axis=0)
    spec_ir = np.fft.rfft(ir, axis=0)
    # Cross-feed a touch of L->R and R->L for spacious stereo bloom
    wet_l = np.fft.irfft(spec_sig[:, 0] * spec_ir[:, 0] + 0.22 * spec_sig[:, 1] * spec_ir[:, 1], n=n)
    wet_r = np.fft.irfft(spec_sig[:, 1] * spec_ir[:, 1] + 0.22 * spec_sig[:, 0] * spec_ir[:, 0], n=n)
    wet_sig = np.stack([wet_l, wet_r], axis=1)
    return stereo * (1.0 - wet * 0.35) + wet_sig * wet


def circular_stereo_delay(stereo: np.ndarray, sr: int, delay_l_sec: float, delay_r_sec: float, feedback: float = 0.34, mix: float = 0.22, high_hz: float = 2800.0) -> np.ndarray:
    """Warm tape-style circular ping-pong delay for seamless loops."""
    n = stereo.shape[0]
    dl = int(round(delay_l_sec * sr)) % n
    dr = int(round(delay_r_sec * sr)) % n
    tap1_l = np.roll(stereo[:, 0], dl)
    tap1_r = np.roll(stereo[:, 1], dr)
    tap2_l = np.roll(stereo[:, 1], (dl + dr) % n) * feedback
    tap2_r = np.roll(stereo[:, 0], (dl + dr) % n) * feedback
    tap3_l = np.roll(stereo[:, 0], (2 * dl + dr) % n) * (feedback * feedback)
    tap3_r = np.roll(stereo[:, 1], (dl + 2 * dr) % n) * (feedback * feedback)
    delayed = np.stack([tap1_l + tap2_l + tap3_l, tap1_r + tap2_r + tap3_r], axis=1)
    delayed = fft_filter(delayed, sr, low_hz=180.0, high_hz=high_hz, order=1.5)
    return stereo + delayed * mix


def periodic_noise(n: int, sr: int, low_hz: float, high_hz: float, tilt: float = -0.75, seed: int = 42) -> np.ndarray:
    """Mathematically 100% periodic colored noise via spectral synthesis (zero loop seam!)."""
    rng = np.random.default_rng(seed)
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    mag = np.zeros_like(freqs)
    active = freqs > 0.0
    f_act = freqs[active]
    mag[active] = (f_act ** tilt)
    if high_hz > 0:
        mag[active] /= np.sqrt(1.0 + (f_act / high_hz) ** 4.0)
    if low_hz > 0:
        mag[active] /= np.sqrt(1.0 + (low_hz / f_act) ** 4.0)
    phases = rng.uniform(0.0, 2.0 * np.pi, size=freqs.shape)
    spec = mag * np.exp(1j * phases)
    spec[0] = 0.0
    if n % 2 == 0:
        spec[-1] = np.real(spec[-1])
    sig = np.fft.irfft(spec, n=n)
    sig /= (np.std(sig) + 1e-9)
    return sig


def add_circular(buf: np.ndarray, start_idx: int, chunk: np.ndarray, pan: float = 0.0, gain: float = 1.0) -> None:
    """Add mono or stereo chunk into stereo loop buffer with circular wrap-around."""
    n = buf.shape[0]
    m = chunk.shape[0]
    idx = (start_idx + np.arange(m)) % n
    if chunk.ndim == 1:
        # Equal-power pan (-1..+1)
        ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (np.pi * 0.25)
        gl = math.cos(ang) * gain
        gr = math.sin(ang) * gain
        np.add.at(buf[:, 0], idx, chunk * gl)
        np.add.at(buf[:, 1], idx, chunk * gr)
    else:
        np.add.at(buf[:, 0], idx, chunk[:, 0] * gain)
        np.add.at(buf[:, 1], idx, chunk[:, 1] * gain)


# ==============================================================================
# WARM MUSICAL INSTRUMENTS (ANALOG SYNTHS, PIANO, HARP, DRUMS)
# ==============================================================================

def synth_warm_pad_chord(midis: list[float], dur: float, sr: int, cutoff: float = 1100.0, swell: float = 0.35, detune_cents: float = 7.0) -> np.ndarray:
    """Lush detuned warm analog poly-pad (band-limited harmonics, stereo spread, zero harshness)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    out = np.zeros((n, 2), dtype=np.float64)

    # Gentle attack/release envelope
    atk = min(dur * swell, 1.2)
    rel = min(dur * 0.30, 1.1)
    env = np.ones(n, dtype=np.float64)
    na = max(1, int(atk * sr))
    nr = max(1, int(rel * sr))
    env[:na] = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, na))
    env[-nr:] = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, nr))

    # Subtle breathing modulation
    breath = 0.88 + 0.12 * np.sin(2.0 * np.pi * (t / dur) * 1.0)

    offsets = [-detune_cents, -detune_cents * 0.35, detune_cents * 0.35, detune_cents]
    pans = [-0.65, -0.22, 0.22, 0.65]

    for m_idx, midi in enumerate(midis):
        base_f = midi_to_hz(midi)
        voice_sum = np.zeros((n, 2), dtype=np.float64)
        for o_cents, pan in zip(offsets, pans):
            f = base_f * (2.0 ** (o_cents / 1200.0))
            # Soft band-limited saw/tri hybrid (harmonics 1..6 with gentle roll-off)
            phase0 = (m_idx * 1.37 + o_cents * 0.19) % (2.0 * np.pi)
            sig = np.zeros(n, dtype=np.float64)
            for h in range(1, 7):
                if f * h < sr * 0.42:
                    amp = (1.0 / (h ** 1.35)) * (1.0 if h <= 3 else 0.65)
                    sig += amp * np.sin(2.0 * np.pi * f * h * t + phase0 * h)
            ang = (pan + 1.0) * (np.pi * 0.25)
            voice_sum[:, 0] += sig * math.cos(ang)
            voice_sum[:, 1] += sig * math.sin(ang)
        out += voice_sum / (len(offsets) * math.sqrt(len(midis)))

    out = fft_filter(out, sr, low_hz=90.0, high_hz=cutoff, order=1.8)
    out *= (env * breath)[:, None]
    return out


def synth_sub_bass(midi: float, dur: float, sr: int, punch: float = 0.25, cutoff: float = 240.0) -> np.ndarray:
    """Warm analog sub-bass with rounded attack and rich low-end foundation."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    # Fundamental + warm 2nd/3rd harmonics
    sig = (
        0.72 * np.sin(2.0 * np.pi * f * t)
        + 0.26 * np.sin(2.0 * np.pi * 2.0 * f * t + 0.2) * np.exp(-t * 2.2)
        + 0.12 * np.sin(2.0 * np.pi * 3.0 * f * t) * np.exp(-t * 4.0)
    )
    sig = np.tanh(sig * (1.15 + punch))
    sig = fft_filter(sig, sr, low_hz=32.0, high_hz=cutoff, order=2.0)

    atk = max(1, int(sr * 0.012))
    rel = max(1, int(sr * min(0.12, dur * 0.25)))
    env = np.exp(-t * (0.9 / max(dur, 0.2)))
    env[:atk] *= np.linspace(0.0, 1.0, atk)
    env[-rel:] *= np.linspace(1.0, 0.0, rel)
    return sig * env


def synth_electric_piano(midi: float, dur: float, sr: int, vel: float = 0.85, bright: float = 1.0) -> np.ndarray:
    """Warm Rhodes / acoustic-electric piano tone (rich fundamental + bell tine shimmer)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    # Subtle FM bell tine on attack
    tine_env = np.exp(-t * 9.5)
    mod = np.sin(2.0 * np.pi * (f * 7.0) * t) * 0.14 * bright * tine_env
    body = (
        0.66 * np.sin(2.0 * np.pi * f * t + mod) * np.exp(-t * 1.15)
        + 0.24 * np.sin(2.0 * np.pi * 2.0 * f * t) * np.exp(-t * 2.2)
        + 0.11 * np.sin(2.0 * np.pi * 3.0 * f * t) * np.exp(-t * 3.8)
        + 0.05 * np.sin(2.0 * np.pi * 4.0 * f * t) * np.exp(-t * 6.0) * bright
    )
    # Soft warm felt hammer thump
    hammer = np.sin(2.0 * np.pi * (f * 1.5) * t) * np.exp(-t * 48.0) * 0.08
    sig = body + hammer
    atk = max(1, int(sr * 0.004))
    rel = max(1, int(sr * min(0.08, dur * 0.2)))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    sig[-rel:] *= np.linspace(1.0, 0.0, rel)
    return sig * vel


def synth_harp_pluck(midi: float, dur: float, sr: int, vel: float = 0.75) -> np.ndarray:
    """Delicate shimmering harp / celesta pluck with silky harmonic decay."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    sig = (
        0.62 * np.sin(2.0 * np.pi * f * t) * np.exp(-t * 1.8)
        + 0.28 * np.sin(2.0 * np.pi * 2.0 * f * t + 0.1) * np.exp(-t * 3.2)
        + 0.14 * np.sin(2.0 * np.pi * 3.0 * f * t) * np.exp(-t * 5.0)
        + 0.07 * np.sin(2.0 * np.pi * 4.0 * f * t) * np.exp(-t * 7.5)
        + 0.03 * np.sin(2.0 * np.pi * 5.0 * f * t) * np.exp(-t * 10.5)
    )
    atk = max(1, int(sr * 0.003))
    rel = max(1, int(sr * min(0.06, dur * 0.2)))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    sig[-rel:] *= np.linspace(1.0, 0.0, rel)
    return sig * vel


def synth_glass_pulse(midi: float, dur: float, sr: int, vel: float = 0.65) -> np.ndarray:
    """Icy crystalline sci-fi glass ping / FM bell for Syndicate Spire."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    fm = np.sin(2.0 * np.pi * f * 2.756 * t) * 0.42 * np.exp(-t * 5.5)
    sig = (
        0.65 * np.sin(2.0 * np.pi * f * t + fm) * np.exp(-t * 2.4)
        + 0.22 * np.sin(2.0 * np.pi * f * 2.0 * t) * np.exp(-t * 4.0)
        + 0.10 * np.sin(2.0 * np.pi * f * 4.0 * t) * np.exp(-t * 6.5)
    )
    atk = max(1, int(sr * 0.005))
    rel = max(1, int(sr * min(0.06, dur * 0.2)))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    sig[-rel:] *= np.linspace(1.0, 0.0, rel)
    return sig * vel


def synth_brass_stab(midis: list[float], dur: float, sr: int, vel: float = 0.85) -> np.ndarray:
    """Dramatic cinematic cyber-brass synth stab for boss combat."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    out = np.zeros((n, 2), dtype=np.float64)
    # Fast brassy filter swell
    bright_env = np.exp(-t * 3.8)
    for idx, midi in enumerate(midis):
        f0 = midi_to_hz(midi)
        for det, pan in [(-8.0, -0.45), (0.0, 0.0), (8.0, 0.45)]:
            f = f0 * (2.0 ** (det / 1200.0))
            v = np.zeros(n, dtype=np.float64)
            for h in range(1, 9):
                if f * h < sr * 0.42:
                    h_decay = 1.0 if h <= 2 else (0.35 + 0.65 * bright_env)
                    v += (1.0 / (h ** 1.05)) * h_decay * np.sin(2.0 * np.pi * f * h * t + idx * 0.7)
            ang = (pan + 1.0) * (np.pi * 0.25)
            out[:, 0] += v * math.cos(ang)
            out[:, 1] += v * math.sin(ang)
    out /= (3.0 * math.sqrt(len(midis)))
    out = np.tanh(out * 1.4)
    out = fft_filter(out, sr, low_hz=110.0, high_hz=3200.0, order=1.8)
    atk = max(1, int(sr * 0.014))
    rel = max(1, int(sr * min(0.14, dur * 0.35)))
    env = np.ones(n, dtype=np.float64)
    env[:atk] = np.linspace(0.0, 1.0, atk)
    env[-rel:] = np.linspace(1.0, 0.0, rel)
    return out * env[:, None] * vel


def synth_kick(sr: int, dur: float = 0.32, start_hz: float = 135.0, end_hz: float = 44.0, drive: float = 1.35) -> np.ndarray:
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    freq = end_hz + (start_hz - end_hz) * np.exp(-t * 32.0)
    phase = 2.0 * np.pi * np.cumsum(freq) / sr
    body = np.sin(phase) * np.exp(-t * 9.5)
    click = np.sin(2.0 * np.pi * 1200.0 * t) * np.exp(-t * 140.0) * 0.18
    sig = np.tanh((body + click) * drive)
    atk = max(1, int(sr * 0.002))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def synth_snare(sr: int, dur: float = 0.24, seed: int = 11, lofi: bool = False) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    hi = 3600.0 if lofi else 6200.0
    noise = fft_bandpass(noise, sr, 650.0, hi, order=1.6) * np.exp(-t * (18.0 if lofi else 14.0))
    body = np.sin(2.0 * np.pi * (175.0 * np.exp(-t * 6.0)) * t) * np.exp(-t * 22.0) * 0.55
    sig = np.tanh((noise * 0.65 + body) * 1.2)
    atk = max(1, int(sr * 0.0015))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def synth_hat(sr: int, dur: float = 0.08, seed: int = 23, open_hat: bool = False) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    noise = fft_bandpass(noise, sr, 4800.0, 9600.0, order=2.0)
    decay = 16.0 if open_hat else 48.0
    sig = noise * np.exp(-t * decay)
    atk = max(1, int(sr * 0.001))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


# ==============================================================================
# PART 2A: 5 DISTINCT MUSICAL OST LOOPS (~24-28s, SEAMLESS)
# ==============================================================================

def build_ost_sector04_noir() -> np.ndarray:
    """
    Rain-soaked dark cyberpunk synthwave (Blade Runner / Replaced melancholy shimmer).
    72 BPM, 8 bars = 32 beats = 26.667s, D minor / Dorian.
    """
    sr = SR_MUSIC
    bpm = 72.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * sr))
    buf = np.zeros((n, 2), dtype=np.float64)

    # 8-bar progression (4 beats per chord): Dm9 -> Bbmaj7 -> Gm9 -> A7sus4 -> Dm9 -> Fmaj7 -> Csus2 -> Asus4/A7
    chords = [
        [50, 57, 60, 64, 65],  # Dm9
        [46, 53, 57, 62, 65],  # Bbmaj7
        [43, 50, 53, 57, 58],  # Gm9
        [45, 52, 55, 62, 64],  # A7sus4
        [50, 57, 60, 64, 69],  # Dm9 high shimmer
        [41, 48, 52, 57, 60],  # Fmaj7
        [48, 55, 60, 62, 67],  # Csus2
        [45, 52, 57, 61, 64],  # A7 warm resolve
    ]
    roots = [38, 34, 31, 33, 38, 29, 36, 33]

    # 1. Lush warm analog noir pads
    for i, ch in enumerate(chords):
        start = int(round(i * 4 * beat * sr))
        pad = synth_warm_pad_chord(ch, 4.4 * beat, sr, cutoff=1050.0, swell=0.38, detune_cents=8.5)
        add_circular(buf, start, pad, gain=0.44)

    # 2. Deep slow cyberpunk pulsing sub-bass (dotted-quarter / half pulse)
    for i, r in enumerate(roots):
        b0 = i * 4
        for off, dur_b, g in [(0.0, 1.5, 0.50), (1.5, 1.5, 0.40), (3.0, 1.0, 0.44)]:
            st = int(round((b0 + off) * beat * sr))
            add_circular(buf, st, synth_sub_bass(r, dur_b * beat, sr, punch=0.22, cutoff=190.0), pan=0.0, gain=g)

    # 3. Melancholic Blade Runner / Replaced shimmer motif (electric piano + glassy bells)
    melody = [
        (0.5, 74, 2.2, 0.34, -0.25),
        (3.0, 72, 1.5, 0.28, 0.20),
        (4.5, 69, 2.8, 0.36, -0.15),
        (8.5, 70, 1.8, 0.32, 0.25),
        (10.5, 69, 1.8, 0.30, -0.20),
        (12.5, 67, 2.5, 0.34, 0.15),
        (16.5, 77, 2.0, 0.36, -0.22),
        (19.0, 76, 1.5, 0.32, 0.25),
        (20.5, 72, 2.5, 0.34, -0.18),
        (24.5, 74, 1.8, 0.32, 0.22),
        (26.5, 72, 1.5, 0.28, -0.15),
        (28.5, 69, 3.0, 0.36, 0.08),
    ]
    for b_pos, m_note, dur_b, vel, pan in melody:
        st = int(round(b_pos * beat * sr))
        tone = synth_electric_piano(m_note, dur_b * beat, sr, vel=vel, bright=0.85)
        add_circular(buf, st, tone, pan=pan, gain=0.68)

    # 4. Subtle dark 8th-note warm muted synth pulse (low in mix, atmospheric motion)
    arp_notes = [62, 65, 69, 65, 62, 65, 69, 72]
    for step in range(total_beats * 2):
        bar = step // 8
        root_shift = roots[bar] - 38
        midi_n = arp_notes[step % len(arp_notes)] + (root_shift if abs(root_shift) <= 5 else 0)
        st = int(round(step * 0.5 * beat * sr))
        pl = synth_harp_pluck(midi_n, 0.65 * beat, sr, vel=0.22)
        pl = fft_filter(pl, sr, low_hz=200.0, high_hz=1500.0, order=1.5)
        pan = -0.35 if (step % 2 == 0) else 0.35
        add_circular(buf, st, pl, pan=pan, gain=0.38)

    # 5. Deep sparse noir heartbeat kick on beats 1 & 3 (soft, muffled)
    kick_s = fft_filter(synth_kick(sr, 0.35, 105.0, 40.0, drive=1.1), sr, high_hz=260.0)
    for bar in range(8):
        for b_off, g in [(0.0, 0.30), (2.5, 0.20)]:
            st = int(round((bar * 4 + b_off) * beat * sr))
            add_circular(buf, st, kick_s, pan=0.0, gain=g)

    buf = circular_stereo_delay(buf, sr, beat * 0.75, beat * 1.5, feedback=0.36, mix=0.24, high_hz=2400.0)
    buf = circular_reverb(buf, sr, decay_sec=2.4, wet=0.34, damp_hz=2800.0, seed=404)
    return buf


def build_ost_district07_slums() -> np.ndarray:
    """
    Gritty underground street-noir groove (deep pulsing sub-bass, muted lo-fi industrial
    kick/hi-hat rhythm, tense urban minor chords).
    80 BPM, 8 bars = 32 beats = 24.0s, C minor.
    """
    sr = SR_MUSIC
    bpm = 80.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * sr))
    buf = np.zeros((n, 2), dtype=np.float64)

    chords = [
        [48, 55, 58, 62, 63],  # Cm9
        [48, 55, 58, 62, 63],  # Cm9
        [44, 51, 55, 58, 60],  # Abmaj7
        [41, 48, 51, 55, 58],  # Fm9
        [48, 55, 58, 62, 63],  # Cm9
        [46, 53, 56, 60, 62],  # Bb6/9
        [44, 51, 55, 58, 60],  # Abmaj7
        [43, 50, 53, 59, 63],  # G7#5
    ]
    roots = [36, 36, 32, 29, 36, 34, 32, 31]

    # 1. Smoky urban street chords (darker low-pass)
    for i, ch in enumerate(chords):
        st = int(round(i * 4 * beat * sr))
        pad = synth_warm_pad_chord(ch, 4.2 * beat, sr, cutoff=860.0, swell=0.24, detune_cents=9.0)
        add_circular(buf, st, pad, gain=0.38)

    # 2. Gritty syncopated underground sub-bass groove
    bass_pattern = [(0.0, 0.75, 0, 0.56), (0.75, 0.75, 0, 0.44), (1.5, 0.5, 3, 0.42), (2.25, 0.75, 0, 0.52), (3.25, 0.75, -2, 0.46)]
    for bar, r in enumerate(roots):
        for off, dur_b, semi, g in bass_pattern:
            st = int(round((bar * 4 + off) * beat * sr))
            add_circular(buf, st, synth_sub_bass(r + semi, dur_b * beat, sr, punch=0.45, cutoff=260.0), pan=0.0, gain=g)

    # 3. Muted lo-fi industrial street percussion
    kick = synth_kick(sr, 0.30, 128.0, 42.0, drive=1.45)
    snare = synth_snare(sr, 0.22, seed=707, lofi=True)
    hat_c = synth_hat(sr, 0.065, seed=708, open_hat=False)
    hat_o = synth_hat(sr, 0.14, seed=709, open_hat=True)

    for bar in range(8):
        b0 = bar * 4
        for off, g in [(0.0, 0.58), (0.75, 0.26), (2.5, 0.48)]:
            add_circular(buf, int(round((b0 + off) * beat * sr)), kick, pan=0.0, gain=g)
        for off, g in [(1.0, 0.36), (3.0, 0.42)]:
            add_circular(buf, int(round((b0 + off) * beat * sr)), snare, pan=-0.08, gain=g)
        # 8th-note swung muted hats
        for s in range(8):
            swing = 0.04 if (s % 2 == 1) else 0.0
            st = int(round((b0 + s * 0.5 + swing) * beat * sr))
            if s == 7 and (bar % 2 == 1):
                add_circular(buf, st, hat_o, pan=0.22, gain=0.14)
            else:
                add_circular(buf, st, hat_c, pan=0.18 if s % 2 else -0.14, gain=0.14 if s % 2 == 0 else 0.09)

    # 4. Tense street-noir Rhodes/pluck stabs & dark riff
    riff = [
        (0.5, 67, 0.7, 0.36, -0.30), (1.75, 70, 0.7, 0.34, 0.25), (2.5, 67, 0.8, 0.32, -0.18),
        (4.5, 72, 1.0, 0.36, 0.28), (6.0, 70, 1.0, 0.32, -0.22),
        (8.5, 67, 1.2, 0.34, -0.28), (11.0, 63, 1.0, 0.32, 0.22),
        (12.5, 65, 1.4, 0.35, -0.15), (15.0, 62, 1.0, 0.32, 0.25),
        (16.5, 75, 0.9, 0.36, 0.30), (18.0, 74, 0.8, 0.34, -0.25), (19.25, 70, 1.0, 0.32, 0.20),
        (22.0, 67, 1.4, 0.34, -0.22), (24.5, 68, 1.4, 0.34, 0.25), (28.5, 67, 1.8, 0.36, -0.18), (30.5, 62, 1.2, 0.32, 0.15),
    ]
    for b_pos, note, dur_b, vel, pan in riff:
        st = int(round(b_pos * beat * sr))
        tone = synth_electric_piano(note, dur_b * beat, sr, vel=vel, bright=0.72)
        add_circular(buf, st, tone, pan=pan, gain=0.58)

    buf = circular_stereo_delay(buf, sr, beat * 0.5, beat * 0.75, feedback=0.28, mix=0.16, high_hz=2000.0)
    buf = circular_reverb(buf, sr, decay_sec=1.5, wet=0.22, damp_hz=2400.0, seed=707)
    return buf


def build_ost_spire_scifi() -> np.ndarray:
    """
    Cold sterile corporate high-tech sci-fi ambient (deep resonant sub-drone,
    icy crystalline pulses, clinical tension).
    75 BPM, 8 bars = 32 beats = 25.6s, F# minor / Phrygian.
    """
    sr = SR_MUSIC
    bpm = 75.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * sr))
    t = np.arange(n, dtype=np.float64) / sr
    buf = np.zeros((n, 2), dtype=np.float64)

    # 1. Deep resonant corporate sub-drone (F#1 = 46.25 Hz, slowly breathing LFO)
    f_drone = midi_to_hz(30)  # F#1
    lfo = 0.78 + 0.22 * np.sin(2.0 * np.pi * (t / (total_beats * beat)) * 2.0)
    drone_l = (0.65 * np.sin(2.0 * np.pi * f_drone * t) + 0.25 * np.sin(2.0 * np.pi * f_drone * 2.0 * t + 0.3)) * lfo
    drone_r = (0.65 * np.sin(2.0 * np.pi * (f_drone * 1.0015) * t + 0.4) + 0.25 * np.sin(2.0 * np.pi * f_drone * 2.0 * t)) * lfo
    buf[:, 0] += drone_l * 0.28
    buf[:, 1] += drone_r * 0.28

    # 2. Cold clinical sci-fi pads (F#m9 -> Gmaj7#11 -> Em9 -> F#m(add9))
    chords = [
        [54, 61, 64, 68, 73],  # F#m9
        [55, 62, 66, 71, 73],  # Gmaj7#11 (Phrygian tension!)
        [52, 59, 62, 66, 71],  # Em9
        [54, 61, 66, 68, 73],  # F#m(add9)
    ]
    for i, ch in enumerate(chords):
        st = int(round(i * 8 * beat * sr))
        pad = synth_warm_pad_chord(ch, 8.2 * beat, sr, cutoff=1450.0, swell=0.40, detune_cents=5.0)
        add_circular(buf, st, pad, gain=0.40)

    # 3. Icy crystalline glass pulses & clinical arpeggio pings
    crystal_seq = [78, 81, 85, 81, 79, 85, 81, 78, 76, 81, 83, 81, 78, 85, 88, 85]
    for step in range(total_beats * 2):
        # Sparse rhythmic computer-precision pulse (skip a few for clinical breathing space)
        if step % 8 in (0, 2, 3, 5, 6):
            note = crystal_seq[step % len(crystal_seq)]
            st = int(round(step * 0.5 * beat * sr))
            pan = -0.52 + 1.04 * ((step % 5) / 4.0)
            vel = 0.34 if (step % 4 == 0) else 0.22
            add_circular(buf, st, synth_glass_pulse(note, 1.3 * beat, sr, vel=vel), pan=pan, gain=0.48)

    # 4. Deep clinical sonar sub-pulses on bar boundaries
    for bar in range(8):
        r = [30, 30, 31, 31, 28, 28, 30, 30][bar]
        st = int(round(bar * 4 * beat * sr))
        add_circular(buf, st, synth_sub_bass(r, 2.2 * beat, sr, punch=0.15, cutoff=170.0), pan=0.0, gain=0.38)
        # Subtle high-tech muted tick
        if bar % 2 == 0:
            tick = synth_glass_pulse(90, 0.35 * beat, sr, vel=0.18)
            add_circular(buf, int(round((bar * 4 + 2.0) * beat * sr)), tick, pan=0.4, gain=0.35)

    # 5. Filtered sterile ventilation shimmer bed (very subtle)
    air_l = periodic_noise(n, sr, 900.0, 3400.0, tilt=-0.5, seed=301) * 0.025
    air_r = periodic_noise(n, sr, 900.0, 3400.0, tilt=-0.5, seed=302) * 0.025
    buf[:, 0] += air_l * lfo
    buf[:, 1] += air_r * lfo

    buf = circular_stereo_delay(buf, sr, beat * 0.75, beat * 1.25, feedback=0.40, mix=0.26, high_hz=3600.0)
    buf = circular_reverb(buf, sr, decay_sec=2.8, wet=0.38, damp_hz=4200.0, seed=303)
    return buf


def build_ost_eden_sanctuary() -> np.ndarray:
    """
    Luminous fantasy-paradise / solarpunk serenity (warm mellow electric/acoustic piano
    chord progression, delicate shimmering harp arpeggios, airy radiant pad swell).
    70 BPM, 8 bars = 32 beats = 27.429s, F Lydian / Major.
    """
    sr = SR_MUSIC
    bpm = 70.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * sr))
    buf = np.zeros((n, 2), dtype=np.float64)

    # Radiant solarpunk progression: Fmaj9 -> Cmaj9/E -> Dm9 -> Bbmaj7#11 -> Fmaj9 -> Am9 -> Gm9 -> C9sus4
    chords = [
        [53, 60, 64, 67, 69],  # Fmaj9
        [52, 59, 62, 67, 72],  # Cmaj9/E
        [50, 57, 60, 64, 69],  # Dm9
        [46, 53, 57, 62, 64],  # Bbmaj7#11
        [53, 60, 64, 69, 72],  # Fmaj9 bright
        [57, 64, 67, 71, 76],  # Am9
        [55, 62, 65, 69, 72],  # Gm9
        [48, 55, 58, 62, 65],  # C9sus4 -> Fmaj9
    ]
    roots = [41, 40, 38, 34, 41, 45, 43, 36]

    # 1. Airy radiant pad swell
    for i, ch in enumerate(chords):
        st = int(round(i * 4 * beat * sr))
        pad = synth_warm_pad_chord(ch, 4.5 * beat, sr, cutoff=1750.0, swell=0.42, detune_cents=6.5)
        add_circular(buf, st, pad, gain=0.38)

    # 2. Warm gentle bass root foundation
    for i, r in enumerate(roots):
        st = int(round(i * 4 * beat * sr))
        add_circular(buf, st, synth_sub_bass(r, 3.8 * beat, sr, punch=0.05, cutoff=160.0), pan=0.0, gain=0.32)

    # 3. Warm mellow electric/acoustic piano chords (gently rolled arpeggiated voicings)
    for i, ch in enumerate(chords):
        b0 = i * 4
        for ni, note in enumerate(ch):
            # Beat 1 gentle roll
            st = int(round((b0 + ni * 0.045) * beat * sr))
            pan = -0.32 + 0.64 * (ni / max(1, len(ch) - 1))
            add_circular(buf, st, synth_electric_piano(note, 3.6 * beat, sr, vel=0.38, bright=0.95), pan=pan, gain=0.56)
        # Soft answering upper voicing on beat 2.5
        for ni, note in enumerate(ch[2:]):
            st2 = int(round((b0 + 2.5 + ni * 0.05) * beat * sr))
            add_circular(buf, st2, synth_electric_piano(note + 12, 1.8 * beat, sr, vel=0.22, bright=1.0), pan=0.22 - 0.15 * ni, gain=0.46)

    # 4. Delicate shimmering harp arpeggios cascading across the stereo field
    harp_scales = [
        [65, 69, 72, 76, 79, 81, 79, 76],  # Fmaj9
        [64, 67, 71, 74, 79, 83, 79, 74],  # Cmaj9
        [62, 65, 69, 72, 76, 81, 76, 72],  # Dm9
        [62, 65, 69, 74, 76, 81, 76, 74],  # Bbmaj7#11
        [65, 69, 72, 76, 81, 84, 81, 76],  # Fmaj9 high
        [64, 69, 72, 76, 79, 83, 79, 76],  # Am9
        [62, 67, 70, 74, 77, 81, 77, 74],  # Gm9
        [65, 67, 72, 74, 77, 79, 77, 74],  # C9sus4
    ]
    for bar in range(8):
        scale = harp_scales[bar]
        for s in range(8):
            st = int(round((bar * 4 + s * 0.5) * beat * sr))
            pan = -0.60 + 1.20 * (s / 7.0)
            vel = 0.28 + 0.08 * math.sin(s * 0.9)
            add_circular(buf, st, synth_harp_pluck(scale[s], 1.6 * beat, sr, vel=vel), pan=pan, gain=0.50)

    # 5. Soaring gentle lyrical melody on piano/celesta
    mel = [
        (1.0, 81, 1.5, 0.30, 0.15), (2.5, 79, 1.5, 0.26, -0.10),
        (5.0, 76, 2.5, 0.30, 0.12),
        (9.0, 77, 1.5, 0.28, -0.15), (10.5, 76, 1.5, 0.26, 0.12),
        (13.0, 74, 2.8, 0.30, -0.08),
        (17.0, 84, 1.8, 0.32, 0.18), (19.0, 81, 1.5, 0.28, -0.12),
        (21.0, 79, 2.5, 0.30, 0.10),
        (25.0, 77, 1.5, 0.28, -0.15), (26.5, 79, 1.5, 0.28, 0.12),
        (29.0, 76, 2.6, 0.30, 0.0),
    ]
    for b_pos, note, dur_b, vel, pan in mel:
        st = int(round(b_pos * beat * sr))
        add_circular(buf, st, synth_electric_piano(note, dur_b * beat, sr, vel=vel, bright=1.1), pan=pan, gain=0.55)

    buf = circular_stereo_delay(buf, sr, beat * 0.75, beat * 1.5, feedback=0.34, mix=0.22, high_hz=4200.0)
    buf = circular_reverb(buf, sr, decay_sec=2.6, wet=0.36, damp_hz=4500.0, seed=808)
    return buf


def build_ost_boss_combat() -> np.ndarray:
    """
    High-adrenaline cyber-industrial boss battle theme (driving bassline, punchy electronic
    percussion, dramatic brass/synth stabs).
    120 BPM, 12 bars = 48 beats = 24.0s, E minor.
    """
    sr = SR_MUSIC
    bpm = 120.0
    beat = 60.0 / bpm
    total_beats = 48
    n = int(round(total_beats * beat * sr))
    buf = np.zeros((n, 2), dtype=np.float64)

    # 12-bar dramatic minor boss progression (4 beats/bar)
    roots = [40, 40, 36, 38,  40, 40, 33, 35,  40, 43, 38, 35]
    brass_chords = [
        [52, 59, 64, 67],  # Em
        [52, 59, 64, 67],  # Em
        [48, 55, 60, 64],  # C
        [50, 57, 62, 66],  # D
        [52, 59, 64, 67],  # Em
        [52, 59, 64, 71],  # Em high
        [45, 52, 57, 60],  # Am
        [47, 54, 59, 63],  # B7
        [52, 59, 64, 67],  # Em
        [55, 62, 67, 71],  # G
        [50, 57, 62, 66],  # D
        [47, 54, 59, 63],  # B7
    ]

    # 1. Driving 8th/16th cyber-industrial bassline
    for bar, r in enumerate(roots):
        for s in range(8):
            b_pos = bar * 4 + s * 0.5
            octave = 12 if (s in (3, 7)) else 0
            vel = 0.58 if (s % 2 == 0) else 0.44
            st = int(round(b_pos * beat * sr))
            add_circular(buf, st, synth_sub_bass(r + octave, 0.46 * beat, sr, punch=0.72, cutoff=420.0), pan=0.0, gain=vel)

    # 2. Punchy electronic industrial drums
    kick = synth_kick(sr, 0.26, 150.0, 46.0, drive=1.65)
    snare = synth_snare(sr, 0.20, seed=909, lofi=False)
    hat_c = synth_hat(sr, 0.055, seed=910, open_hat=False)
    hat_o = synth_hat(sr, 0.12, seed=911, open_hat=True)

    for bar in range(12):
        b0 = bar * 4
        # Driving 4-on-floor + syncopated double kick
        for off, g in [(0.0, 0.66), (1.0, 0.52), (2.0, 0.64), (2.75, 0.38), (3.0, 0.54)]:
            add_circular(buf, int(round((b0 + off) * beat * sr)), kick, pan=0.0, gain=g)
        for off, g in [(1.0, 0.50), (3.0, 0.56)]:
            add_circular(buf, int(round((b0 + off) * beat * sr)), snare, pan=-0.05, gain=g)
        if bar in (3, 7, 11):
            # Industrial snare fill before phrase turnaround
            for off, g in [(3.5, 0.42), (3.75, 0.48)]:
                add_circular(buf, int(round((b0 + off) * beat * sr)), snare, pan=0.08, gain=g)
        for s in range(8):
            st = int(round((b0 + s * 0.5) * beat * sr))
            if s % 4 == 2:
                add_circular(buf, st, hat_o, pan=0.22, gain=0.16)
            else:
                add_circular(buf, st, hat_c, pan=-0.18 if s % 2 else 0.18, gain=0.15)

    # 3. Dramatic brass/synth stabs
    for bar, ch in enumerate(brass_chords):
        b0 = bar * 4
        add_circular(buf, int(round(b0 * beat * sr)), synth_brass_stab(ch, 1.3 * beat, sr, vel=0.52), gain=0.56)
        add_circular(buf, int(round((b0 + 1.5) * beat * sr)), synth_brass_stab(ch, 0.7 * beat, sr, vel=0.40), gain=0.46)
        if bar % 2 == 1:
            add_circular(buf, int(round((b0 + 2.5) * beat * sr)), synth_brass_stab(ch, 1.2 * beat, sr, vel=0.48), gain=0.52)

    # 4. Urgent cyber-lead arpeggio motif (bars 4..11 for escalating intensity)
    lead_seq = [76, 79, 83, 79, 78, 79, 76, 74,  76, 79, 84, 83, 79, 78, 74, 71]
    for bar in range(12):
        intensity = 0.24 if bar < 4 else 0.36
        for s in range(8):
            note = lead_seq[(bar * 8 + s) % len(lead_seq)]
            st = int(round((bar * 4 + s * 0.5) * beat * sr))
            pan = -0.32 if s % 2 == 0 else 0.32
            sig = synth_glass_pulse(note, 0.45 * beat, sr, vel=intensity)
            add_circular(buf, st, sig, pan=pan, gain=0.48)

    # 5. Tense dark pad glue
    for i in range(0, 12, 2):
        st = int(round(i * 4 * beat * sr))
        pad = synth_warm_pad_chord(brass_chords[i], 8.0 * beat, sr, cutoff=1200.0, swell=0.20, detune_cents=9.0)
        add_circular(buf, st, pad, gain=0.24)

    buf = circular_stereo_delay(buf, sr, beat * 0.5, beat * 0.75, feedback=0.26, mix=0.14, high_hz=2600.0)
    buf = circular_reverb(buf, sr, decay_sec=1.35, wet=0.20, damp_hz=3000.0, seed=912)
    return buf


# ==============================================================================
# PART 2B: 4 SEAMLESS ENVIRONMENTAL AMBIENCE LOOPS (16s STEREO)
# ==============================================================================

def build_amb_city_rain() -> np.ndarray:
    """Soft filtered rain patter + distant muffled city hum (outdoor Sector 04 & District 07)."""
    sr = SR_AMB
    dur = 16.0
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    rng = np.random.default_rng(1001)

    # Warm stereo rain sheet (broad pink-tilted filtered noise, never hissy/piercing)
    rain_l = periodic_noise(n, sr, 280.0, 5200.0, tilt=-0.55, seed=1002)
    rain_r = periodic_noise(n, sr, 280.0, 5200.0, tilt=-0.55, seed=1003)
    # Slow periodic wind-rain swell (exact integer cycles per 16s)
    swell_l = 0.84 + 0.16 * np.sin(2.0 * np.pi * t / dur * 2.0)
    swell_r = 0.84 + 0.16 * np.sin(2.0 * np.pi * t / dur * 2.0 + 1.1)

    # Distant muffled urban low-frequency hum
    city_l = periodic_noise(n, sr, 42.0, 190.0, tilt=-1.0, seed=1004) * 0.42
    city_r = periodic_noise(n, sr, 42.0, 190.0, tilt=-1.0, seed=1005) * 0.42
    # Subtle distant city traffic drone harmonics
    hum = 0.08 * np.sin(2.0 * np.pi * 58.0 * t) + 0.05 * np.sin(2.0 * np.pi * 87.0 * t)

    buf = np.stack([
        rain_l * 0.36 * swell_l + city_l + hum,
        rain_r * 0.36 * swell_r + city_r + hum,
    ], axis=1)

    # Delicate scattered raindrop splashes on puddles/awnings (circular wrap)
    for _ in range(180):
        st = int(rng.integers(0, n))
        d_len = int(sr * rng.uniform(0.015, 0.045))
        td = np.arange(d_len, dtype=np.float64) / sr
        f_drop = rng.uniform(900.0, 2600.0)
        drop = np.sin(2.0 * np.pi * (f_drop * (1.0 + 0.35 * td * 15.0)) * td) * np.exp(-td * 95.0)
        add_circular(buf, st, drop, pan=float(rng.uniform(-0.9, 0.9)), gain=float(rng.uniform(0.03, 0.11)))

    return buf


def build_amb_underground_hum() -> np.ndarray:
    """Muffled low bunker/interior hum (Bunker / Clinic / T-Mart underground)."""
    sr = SR_AMB
    dur = 16.0
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr

    # Heavy muffled concrete room tone
    room_l = periodic_noise(n, sr, 35.0, 240.0, tilt=-1.15, seed=1101) * 0.45
    room_r = periodic_noise(n, sr, 35.0, 240.0, tilt=-1.15, seed=1102) * 0.45

    # Warm electrical transformer hum (60 Hz + 120 Hz + 180 Hz, periodic cycles!)
    # Note: 60 Hz * 16s = 960 exact cycles -> mathematically seamless!
    mod = 0.88 + 0.12 * np.sin(2.0 * np.pi * t / dur * 3.0)
    hum_l = (0.28 * np.sin(2.0 * np.pi * 60.0 * t) + 0.12 * np.sin(2.0 * np.pi * 120.0 * t + 0.3) + 0.05 * np.sin(2.0 * np.pi * 180.0 * t)) * mod
    hum_r = (0.28 * np.sin(2.0 * np.pi * 60.0 * t + 0.15) + 0.12 * np.sin(2.0 * np.pi * 120.0 * t) + 0.05 * np.sin(2.0 * np.pi * 180.0 * t + 0.2)) * mod

    # Distant muffled HVAC air duct whisper
    duct_l = periodic_noise(n, sr, 180.0, 680.0, tilt=-0.8, seed=1103) * 0.12
    duct_r = periodic_noise(n, sr, 180.0, 680.0, tilt=-0.8, seed=1104) * 0.12

    return np.stack([room_l + hum_l + duct_l, room_r + hum_r + duct_r], axis=1)


def build_amb_spire_facility() -> np.ndarray:
    """Futuristic pressurized ventilation, subtle server hum & deep reactor resonance."""
    sr = SR_AMB
    dur = 16.0
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr

    # Clean pressurized air circulation
    vent_l = periodic_noise(n, sr, 160.0, 2200.0, tilt=-0.85, seed=1201) * 0.28
    vent_r = periodic_noise(n, sr, 160.0, 2200.0, tilt=-0.85, seed=1202) * 0.28
    cycle = 0.86 + 0.14 * np.sin(2.0 * np.pi * t / dur * 2.0)

    # Deep Lazarus reactor resonance (48 Hz & 96 Hz — exact integer cycles over 16s!)
    pulse = 0.80 + 0.20 * np.sin(2.0 * np.pi * t / dur * 4.0)
    reactor_l = (0.34 * np.sin(2.0 * np.pi * 48.0 * t) + 0.15 * np.sin(2.0 * np.pi * 96.0 * t) + 0.08 * np.sin(2.0 * np.pi * 144.0 * t)) * pulse
    reactor_r = (0.34 * np.sin(2.0 * np.pi * 48.0 * t + 0.2) + 0.15 * np.sin(2.0 * np.pi * 96.0 * t + 0.4) + 0.08 * np.sin(2.0 * np.pi * 144.0 * t)) * pulse

    # Subtle high-tech server-rack crystalline hum (384 Hz & 576 Hz, exact integer cycles)
    srv_l = 0.045 * np.sin(2.0 * np.pi * 384.0 * t) + 0.025 * np.sin(2.0 * np.pi * 576.0 * t)
    srv_r = 0.045 * np.sin(2.0 * np.pi * 384.0 * t + 0.7) + 0.025 * np.sin(2.0 * np.pi * 576.0 * t + 0.9)

    buf = np.stack([
        vent_l * cycle + reactor_l + srv_l,
        vent_r * cycle + reactor_r + srv_r,
    ], axis=1)
    return buf


def build_amb_eden_nature() -> np.ndarray:
    """Gentle sunlit meadow breeze, soft distant waterfall shimmer, delicate ethereal wind-chime ambience."""
    sr = SR_AMB
    dur = 16.0
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    rng = np.random.default_rng(1301)

    # Sunlit meadow breeze (soft undulating foliage wind)
    breeze_l = periodic_noise(n, sr, 220.0, 2600.0, tilt=-0.75, seed=1302)
    breeze_r = periodic_noise(n, sr, 220.0, 2600.0, tilt=-0.75, seed=1303)
    sw_l = 0.65 + 0.35 * np.sin(2.0 * np.pi * t / dur * 2.0)
    sw_r = 0.65 + 0.35 * np.sin(2.0 * np.pi * t / dur * 2.0 + 1.4)

    # Soft distant waterfall shimmer
    water_l = periodic_noise(n, sr, 450.0, 4400.0, tilt=-0.60, seed=1304) * 0.24
    water_r = periodic_noise(n, sr, 450.0, 4400.0, tilt=-0.60, seed=1305) * 0.24

    buf = np.stack([
        breeze_l * 0.26 * sw_l + water_l,
        breeze_r * 0.26 * sw_r + water_r,
    ], axis=1)

    # Delicate ethereal pentatonic wind-chime glints (F Lydian pentatonic: F, G, A, C, D, E)
    chime_midis = [77, 79, 81, 84, 86, 88, 91, 93]
    chime_times = [1.2, 1.55, 4.1, 6.8, 7.25, 10.4, 13.0, 13.45, 14.9]
    for idx, ct in enumerate(chime_times):
        st = int(round(ct * sr))
        note = chime_midis[(idx * 3 + 1) % len(chime_midis)]
        ch = synth_harp_pluck(note, 2.2, sr, vel=float(rng.uniform(0.14, 0.24)))
        add_circular(buf, st, ch, pan=float(rng.uniform(-0.75, 0.75)), gain=0.52)

    buf = circular_reverb(buf, sr, decay_sec=2.2, wet=0.28, damp_hz=4500.0, seed=1306)
    return buf


# ==============================================================================
# PART 4: TACTILE FOOTSTEPS, COMBAT, WORLD, SETPIECE & UI SFX
# ==============================================================================

def build_step_wet(variant: int) -> np.ndarray:
    """Wet asphalt heel tap + soft puddle splash (3 subtle variations)."""
    sr = SR_SFX
    rng = np.random.default_rng(2000 + variant * 17)
    dur = 0.16 + variant * 0.015
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Low rubber sole heel impact
    f0 = 115.0 + variant * 12.0
    thud = np.sin(2.0 * np.pi * (f0 * np.exp(-t * 18.0)) * t) * np.exp(-t * 36.0) * 0.55
    # Wet puddle splash spray (slightly delayed after heel contact)
    noise = rng.standard_normal(n)
    splash_hi = fft_bandpass(noise, sr, 1100.0 + variant * 140.0, 5600.0, order=1.6)
    splash_env = np.clip((t - 0.008) / 0.012, 0.0, 1.0) * np.exp(-np.maximum(0.0, t - 0.015) * (26.0 + variant * 3.0))
    # Subtle water droplet chirp
    f_w = 1800.0 + variant * 280.0
    chirp = np.sin(2.0 * np.pi * (f_w + 900.0 * t) * t) * np.exp(-t * 55.0) * 0.12
    return thud + splash_hi * splash_env * 0.55 + chirp


def build_step_metal(variant: int) -> np.ndarray:
    """Hollow industrial metallic clank + catwalk resonance (3 subtle variations)."""
    sr = SR_SFX
    rng = np.random.default_rng(2100 + variant * 19)
    dur = 0.20 + variant * 0.012
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Hollow catwalk low resonance
    f_low = 148.0 + variant * 11.0
    body = np.sin(2.0 * np.pi * f_low * t) * np.exp(-t * 20.0) * 0.45
    # Inharmonic metallic plate modes
    modes = [420.0, 785.0, 1290.0, 2140.0]
    ring = np.zeros(n, dtype=np.float64)
    for mi, fm in enumerate(modes):
        f_v = fm * (0.94 + variant * 0.06)
        ring += (0.28 / (mi + 1)) * np.sin(2.0 * np.pi * f_v * t) * np.exp(-t * (22.0 + mi * 10.0))
    # Boot strike click
    click = fft_bandpass(rng.standard_normal(n), sr, 800.0, 3800.0) * np.exp(-t * 85.0) * 0.42
    return body + ring + click


def build_step_nature(variant: int) -> np.ndarray:
    """Soft mossy stone / meadow grass step (3 subtle variations)."""
    sr = SR_SFX
    rng = np.random.default_rng(2200 + variant * 23)
    dur = 0.15 + variant * 0.014
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Muffled soft earth thump
    thump = np.sin(2.0 * np.pi * (82.0 + variant * 7.0) * t) * np.exp(-t * 32.0) * 0.42
    # Soft grass/moss rustle brush
    brush = fft_bandpass(rng.standard_normal(n), sr, 600.0, 3200.0, order=1.5)
    b_env = np.sin(np.pi * np.clip(t / (dur * 0.85), 0.0, 1.0)) ** 1.3 * np.exp(-t * 14.0)
    return thump + brush * b_env * 0.48


def build_melee_swing() -> np.ndarray:
    """Crisp air-cutting mono-blade / baton whoosh."""
    sr = SR_SFX
    rng = np.random.default_rng(3001)
    dur = 0.22
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    low_band = fft_bandpass(noise, sr, 260.0, 1400.0)
    hi_band = fft_bandpass(noise, sr, 1400.0, 5200.0)
    env_main = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.6
    # Sweeping emphasis from high-mid to low-mid
    sweep_hi = env_main * np.exp(-t * 12.0)
    sweep_lo = env_main * (0.4 + 0.6 * (t / dur))
    # Subtle kinetic blade whistle
    whistle = np.sin(2.0 * np.pi * (680.0 - 340.0 * (t / dur)) * t) * env_main * 0.16
    return low_band * sweep_lo * 0.72 + hi_band * sweep_hi * 0.55 + whistle


def build_melee_hit(heavy: bool = False) -> np.ndarray:
    """Meaty kinetic combat impact (sub-punch + leather/armor slap + spark snap)."""
    sr = SR_SFX
    rng = np.random.default_rng(3010 if not heavy else 3011)
    dur = 0.28 if heavy else 0.21
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Deep kinetic body punch
    f_start = 165.0 if heavy else 195.0
    f_end = 42.0 if heavy else 56.0
    freq = f_end + (f_start - f_end) * np.exp(-t * 36.0)
    sub = np.sin(2.0 * np.pi * np.cumsum(freq) / sr) * np.exp(-t * (11.0 if heavy else 15.0))
    # Mid crunch + armor snap
    noise = rng.standard_normal(n)
    crunch = fft_bandpass(noise, sr, 350.0, 3400.0) * np.exp(-t * (24.0 if heavy else 32.0)) * 0.78
    snap = fft_bandpass(noise, sr, 2400.0, 7500.0) * np.exp(-t * 70.0) * 0.42
    # Subtle metallic ring on heavy crit
    ring = (np.sin(2.0 * np.pi * 620.0 * t) * np.exp(-t * 22.0) * 0.20) if heavy else 0.0
    return np.tanh((sub * 1.15 + crunch + snap + ring) * 1.4)


def build_telegraph_gold() -> np.ndarray:
    """Bright metallic harmonic ring for GOLD parryable wind-up — clear, iconic, musical."""
    sr = SR_SFX
    dur = 0.34
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Bright crystalline steel chime (D6 + A6 + metallic sheen harmonic)
    f1, f2, f3 = 1174.66, 1760.0, 2637.02
    sig = (
        0.55 * np.sin(2.0 * np.pi * f1 * t) * np.exp(-t * 8.5)
        + 0.36 * np.sin(2.0 * np.pi * f2 * t) * np.exp(-t * 10.5)
        + 0.22 * np.sin(2.0 * np.pi * f3 * t) * np.exp(-t * 15.0)
        + 0.14 * np.sin(2.0 * np.pi * (f1 * 2.41) * t) * np.exp(-t * 24.0)
    )
    # Crisp glassy ping transient
    atk = max(1, int(sr * 0.004))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def build_telegraph_red() -> np.ndarray:
    """Ominous low warning dual-pulse alarm for RED unblockable wind-up — unmistakable vs gold."""
    sr = SR_SFX
    dur = 0.42
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Two ominous pulsing low brass-alarm swells
    p1 = np.exp(-((t - 0.085) / 0.055) ** 2)
    p2 = np.exp(-((t - 0.255) / 0.070) ** 2)
    env = np.clip(p1 + 1.08 * p2, 0.0, 1.2)
    # Dark dissonant minor-second / tritone low warning (warm filtered harmonics, no raw square!)
    f_a = 155.56  # Eb3
    f_b = 220.00  # A3 (tritone tension)
    tone = (
        0.65 * np.sin(2.0 * np.pi * f_a * t)
        + 0.35 * np.sin(2.0 * np.pi * f_a * 2.0 * t)
        + 0.45 * np.sin(2.0 * np.pi * f_b * t)
        + 0.22 * np.sin(2.0 * np.pi * f_b * 2.0 * t)
    )
    sig = np.tanh(tone * 1.45) * env
    return fft_filter(sig, sr, low_hz=70.0, high_hz=1350.0, order=1.8)


def build_parry_clang() -> np.ndarray:
    """High-impact Counter-Parry Clang: resonant steel ring + sub-bass punch + stereo shimmer."""
    sr = SR_SFX
    rng = np.random.default_rng(3050)
    dur = 0.56
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr

    # 1. Massive sub-bass impact drop
    f_sub = 48.0 + 140.0 * np.exp(-t * 38.0)
    sub = np.sin(2.0 * np.pi * np.cumsum(f_sub) / sr) * np.exp(-t * 8.5) * 0.95

    # 2. Resonant forged steel blade-on-blade clang (rich inharmonic partials)
    steel_freqs = [587.3, 880.0, 1345.0, 2093.0, 2890.0, 4120.0]
    steel_l = np.zeros(n, dtype=np.float64)
    steel_r = np.zeros(n, dtype=np.float64)
    for idx, sf in enumerate(steel_freqs):
        decay = 4.2 + idx * 1.9
        amp = 0.42 / (1.0 + idx * 0.42)
        steel_l += amp * np.sin(2.0 * np.pi * sf * t) * np.exp(-t * decay)
        steel_r += amp * np.sin(2.0 * np.pi * (sf * 1.006) * t + 0.4) * np.exp(-t * decay)

    # 3. Crisp spark crack on impact
    spark = fft_bandpass(rng.standard_normal(n), sr, 1800.0, 9000.0) * np.exp(-t * 55.0) * 0.55

    stereo = np.stack([
        sub + steel_l + spark,
        sub + steel_r + spark * 0.92,
    ], axis=1)
    return np.tanh(stereo * 1.25)


def build_dive_dodge() -> np.ndarray:
    """Sleek action dive-dodge whoosh (cloth rush + low air displacement)."""
    sr = SR_SFX
    rng = np.random.default_rng(3060)
    dur = 0.30
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    rush_lo = fft_bandpass(noise, sr, 180.0, 900.0)
    rush_hi = fft_bandpass(noise, sr, 900.0, 3600.0)
    env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.35 * np.exp(-t * 3.5)
    f_air = 220.0 - 110.0 * (t / dur)
    air_tone = np.sin(2.0 * np.pi * np.cumsum(f_air) / sr) * env * 0.35
    return rush_lo * env * 0.72 + rush_hi * env * np.exp(-t * 7.0) * 0.55 + air_tone


def build_gun_fire() -> np.ndarray:
    """Punchy suppressed cyber-sidearm shot (tight crack + pneumatic thump + metallic bolt snap)."""
    sr = SR_SFX
    rng = np.random.default_rng(3070)
    dur = 0.30
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    # Suppressed high-pressure blast
    crack = fft_bandpass(noise, sr, 950.0, 7200.0) * np.exp(-t * 38.0) * 0.90
    body_n = fft_bandpass(noise, sr, 140.0, 950.0) * np.exp(-t * 18.0) * 0.65
    # Low recoil punch
    f_thump = 52.0 + 190.0 * np.exp(-t * 48.0)
    thump = np.sin(2.0 * np.pi * np.cumsum(f_thump) / sr) * np.exp(-t * 15.0) * 0.90
    # Subtle cyber energy zip + crisp slide click at t=0.055s
    zip_sig = np.sin(2.0 * np.pi * (1600.0 * np.exp(-t * 28.0) + 320.0) * t) * np.exp(-t * 24.0) * 0.25
    slide = fft_bandpass(rng.standard_normal(n), sr, 2400.0, 6800.0) * np.exp(-((t - 0.06) / 0.008) ** 2) * 0.30
    return np.tanh((crack + body_n + thump + zip_sig + slide) * 1.45)


def build_enemy_stagger() -> np.ndarray:
    """Kinetic enemy stagger / guard-break burst."""
    sr = SR_SFX
    rng = np.random.default_rng(3080)
    dur = 0.38
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f_drop = 62.0 + 180.0 * np.exp(-t * 14.0)
    drop = np.sin(2.0 * np.pi * np.cumsum(f_drop) / sr) * np.exp(-t * 7.5) * 0.80
    shatter = fft_bandpass(rng.standard_normal(n), sr, 700.0, 4200.0) * np.exp(-t * 18.0) * 0.55
    ring = (np.sin(2.0 * np.pi * 440.0 * t) + 0.5 * np.sin(2.0 * np.pi * 659.25 * t)) * np.exp(-t * 10.0) * 0.28
    return np.tanh((drop + shatter + ring) * 1.25)


def build_boss_defeat() -> np.ndarray:
    """Dramatic cinematic boss defeat sub-bass drop + resonant metallic power-down sweep."""
    sr = SR_SFX
    rng = np.random.default_rng(3090)
    dur = 1.65
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr

    # Cinematic 808/sub bass drop sweeping 110 Hz -> 28 Hz
    f_sub = 28.0 + 82.0 * np.exp(-t * 2.4)
    sub = np.sin(2.0 * np.pi * np.cumsum(f_sub) / sr) * np.exp(-t * 1.6) * 0.95

    # Heavy shockwave blast
    blast = fft_bandpass(rng.standard_normal(n), sr, 90.0, 2200.0) * np.exp(-t * 4.5) * 0.65

    # Dramatic downward reactor power-down whine + dark brass swell
    f_down = 420.0 * np.exp(-t * 1.7) + 55.0
    down_l = np.sin(2.0 * np.pi * np.cumsum(f_down) / sr) * np.exp(-t * 1.8) * 0.32
    down_r = np.sin(2.0 * np.pi * np.cumsum(f_down * 1.008) / sr + 0.3) * np.exp(-t * 1.8) * 0.32

    # Metallic gong resonance
    gong = (
        0.24 * np.sin(2.0 * np.pi * 146.8 * t) * np.exp(-t * 1.9)
        + 0.18 * np.sin(2.0 * np.pi * 220.0 * t) * np.exp(-t * 2.3)
        + 0.12 * np.sin(2.0 * np.pi * 311.1 * t) * np.exp(-t * 3.0)
    )
    stereo = np.stack([sub + blast + down_l + gong, sub + blast * 0.95 + down_r + gong], axis=1)
    return np.tanh(stereo * 1.25)


def build_player_hurt() -> np.ndarray:
    """Visceral low impact thud when player takes damage."""
    sr = SR_SFX
    rng = np.random.default_rng(3095)
    dur = 0.24
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = 48.0 + 115.0 * np.exp(-t * 28.0)
    thud = np.sin(2.0 * np.pi * np.cumsum(f) / sr) * np.exp(-t * 14.0) * 0.90
    grit = fft_bandpass(rng.standard_normal(n), sr, 240.0, 1800.0) * np.exp(-t * 28.0) * 0.55
    return np.tanh((thud + grit) * 1.35)


def build_metro_passby() -> np.ndarray:
    """Subtle low steel-rail rumble + Doppler whoosh for passing 4-car elevated Metro train."""
    sr = SR_SFX
    rng = np.random.default_rng(4001)
    dur = 2.8
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Bell-shaped stereo Doppler passby envelope (left -> center -> right)
    u = (t - dur * 0.5) / (dur * 0.28)
    doppler_env = np.exp(-0.5 * u * u)
    pan_curve = np.clip((t / dur) * 2.0 - 1.0, -1.0, 1.0)  # -1 -> +1
    ang = (pan_curve + 1.0) * (np.pi * 0.25)

    # Low steel-rail rumble + rhythmic rail-joint clacks (4 cars passing)
    noise = rng.standard_normal(n)
    rumble = fft_bandpass(noise, sr, 42.0, 260.0) * 0.85
    whoosh = fft_bandpass(noise, sr, 260.0, 1600.0) * 0.50

    # Doppler pitch shift on subtle rail hum (115 Hz -> 82 Hz)
    f_rail = 98.0 - 18.0 * np.tanh(u * 1.2)
    rail_hum = np.sin(2.0 * np.pi * np.cumsum(f_rail) / sr) * 0.34

    # Soft rhythmic bogie clacks (ta-dum ... ta-dum)
    clacks = np.zeros(n, dtype=np.float64)
    for ct in [0.65, 0.82, 1.25, 1.42, 1.85, 2.02]:
        clacks += np.exp(-((t - ct) / 0.018) ** 2) * 0.38
    clack_sig = fft_bandpass(rng.standard_normal(n), sr, 180.0, 900.0) * clacks

    mono = (rumble + whoosh + rail_hum + clack_sig) * doppler_env
    return np.stack([mono * np.cos(ang), mono * np.sin(ang)], axis=1)


def build_blast_gate_open() -> np.ndarray:
    """Heavy pneumatic hydraulic steam hiss + armored door slide + latch clunk."""
    sr = SR_SFX
    rng = np.random.default_rng(4010)
    dur = 1.25
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr

    # 1. Heavy hydraulic lock release clunk at t=0.02s
    clunk_env = np.exp(-((t - 0.04) / 0.028) ** 2)
    clunk = (np.sin(2.0 * np.pi * 88.0 * t) + 0.5 * np.sin(2.0 * np.pi * 245.0 * t)) * clunk_env * 0.90

    # 2. Pressurized pneumatic steam hiss burst (0.04s -> 0.65s)
    steam_n = fft_bandpass(rng.standard_normal(n), sr, 1400.0, 7200.0)
    steam_env = np.clip((t - 0.04) / 0.04, 0.0, 1.0) * np.exp(-np.maximum(0.0, t - 0.08) * 4.5)
    steam = steam_n * steam_env * 0.58

    # 3. Heavy armored steel leaf hydraulic slide (0.10s -> 1.05s)
    slide_n = fft_bandpass(rng.standard_normal(n), sr, 65.0, 420.0)
    slide_env = np.sin(np.pi * np.clip((t - 0.08) / 0.98, 0.0, 1.0)) ** 1.1
    servo = (0.32 * np.sin(2.0 * np.pi * (95.0 + 35.0 * (t / dur)) * t) + 0.16 * np.sin(2.0 * np.pi * 190.0 * t)) * slide_env
    slide = (slide_n * 0.72 + servo) * slide_env

    # 4. Final open-stop heavy thud at t=1.02s
    stop_env = np.exp(-((t - 1.02) / 0.04) ** 2)
    stop_thud = np.sin(2.0 * np.pi * 64.0 * t) * stop_env * 0.72

    mono = clunk + steam + slide + stop_thud
    stereo = np.stack([mono, mono * 0.96 + steam * 0.08], axis=1)
    return np.tanh(stereo * 1.15)


def build_hack_pulse() -> np.ndarray:
    """Sleek warm cyber-deck glitch / neural lock-in pulse on [Q] Hack."""
    sr = SR_SFX
    dur = 0.36
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Fast harmonic digital sweep + warm lock-in chord (no harsh square wave)
    notes = [(0.00, 523.25, 0.07), (0.055, 659.25, 0.07), (0.11, 987.77, 0.14), (0.14, 1318.51, 0.18)]
    sig = np.zeros(n, dtype=np.float64)
    for start, freq, length in notes:
        mask = t >= start
        dt = np.maximum(0.0, t - start)
        env = np.where(mask, np.exp(-dt * (5.2 / length)) * np.minimum(1.0, dt * 160.0), 0.0)
        fm = np.sin(2.0 * np.pi * freq * 2.5 * dt) * 0.35 * np.exp(-dt * 28.0)
        sig += (0.55 * np.sin(2.0 * np.pi * freq * dt + fm) + 0.18 * np.sin(2.0 * np.pi * freq * 2.0 * dt)) * env
    # Subtle warm sub-lock pulse
    sub = np.sin(2.0 * np.pi * 110.0 * t) * np.exp(-t * 14.0) * 0.25
    return fft_filter(sig + sub, sr, low_hz=80.0, high_hz=6800.0)


def build_ui_click() -> np.ndarray:
    """Subtle warm tactile click for UI navigation."""
    sr = SR_SFX
    rng = np.random.default_rng(4020)
    dur = 0.055
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    tone = np.sin(2.0 * np.pi * 780.0 * t) * np.exp(-t * 95.0) * 0.65
    harm = np.sin(2.0 * np.pi * 1560.0 * t) * np.exp(-t * 140.0) * 0.25
    tap = fft_bandpass(rng.standard_normal(n), sr, 1200.0, 4200.0) * np.exp(-t * 180.0) * 0.35
    return tone + harm + tap


def build_ui_chime() -> np.ndarray:
    """Soft futuristic open/confirm chime for PDA/Metro/Pause UI."""
    sr = SR_SFX
    dur = 0.24
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    n1 = np.sin(2.0 * np.pi * 587.33 * t) * np.exp(-t * 14.0) * 0.45
    dt2 = np.maximum(0.0, t - 0.05)
    n2 = np.where(t >= 0.05, np.sin(2.0 * np.pi * 880.0 * dt2) * np.exp(-dt2 * 13.0) * np.minimum(1.0, dt2 * 200.0), 0.0) * 0.55
    shimmer = np.where(t >= 0.05, np.sin(2.0 * np.pi * 1760.0 * dt2) * np.exp(-dt2 * 22.0), 0.0) * 0.16
    return n1 + n2 + shimmer


def build_craft_build() -> np.ndarray:
    """Satisfactory Safehouse workbench crafting clank + warm power-up hum."""
    sr = SR_SFX
    rng = np.random.default_rng(4030)
    dur = 0.58
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Metallic wrench/anvil clank
    clank = (
        0.50 * np.sin(2.0 * np.pi * 490.0 * t) * np.exp(-t * 18.0)
        + 0.35 * np.sin(2.0 * np.pi * 920.0 * t) * np.exp(-t * 24.0)
        + 0.22 * np.sin(2.0 * np.pi * 1640.0 * t) * np.exp(-t * 32.0)
        + fft_bandpass(rng.standard_normal(n), sr, 900.0, 4800.0) * np.exp(-t * 48.0) * 0.42
    )
    # Warm ascending power-up confirm chord at t=0.14s
    dt = np.maximum(0.0, t - 0.14)
    mask = t >= 0.14
    pw = np.where(
        mask,
        (
            0.38 * np.sin(2.0 * np.pi * 329.63 * dt)
            + 0.32 * np.sin(2.0 * np.pi * 493.88 * dt)
            + 0.24 * np.sin(2.0 * np.pi * 659.25 * dt)
        ) * np.minimum(1.0, dt * 35.0) * np.exp(-dt * 4.5),
        0.0,
    )
    return clank + pw


def build_med_stim() -> np.ndarray:
    """Pressurized Med-Stim auto-injector hiss + warm restorative chime."""
    sr = SR_SFX
    rng = np.random.default_rng(4040)
    dur = 0.55
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Crisp injector click + pressurized pneumatic hiss
    click = np.sin(2.0 * np.pi * 1200.0 * t) * np.exp(-t * 130.0) * 0.35
    hiss = fft_bandpass(rng.standard_normal(n), sr, 1800.0, 7400.0) * np.clip(t / 0.015, 0.0, 1.0) * np.exp(-t * 11.5) * 0.55
    # Warm healing ascending chime
    dt = np.maximum(0.0, t - 0.10)
    heal = np.where(
        t >= 0.10,
        (
            0.38 * np.sin(2.0 * np.pi * 523.25 * dt) * np.exp(-dt * 6.5)
            + 0.32 * np.sin(2.0 * np.pi * 659.25 * dt) * np.exp(-dt * 5.8)
            + 0.26 * np.sin(2.0 * np.pi * 783.99 * dt) * np.exp(-dt * 5.2)
        ) * np.minimum(1.0, dt * 45.0),
        0.0,
    )
    return click + hiss + heal


def build_metro_chime() -> np.ndarray:
    """Metro fast-travel rail arrival chime + soft pneumatic rail brake sigh."""
    sr = SR_SFX
    rng = np.random.default_rng(4050)
    dur = 0.85
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Soft rail rumble + brake air sigh
    sigh = fft_bandpass(rng.standard_normal(n), sr, 120.0, 2200.0) * np.sin(np.pi * np.clip(t / 0.55, 0.0, 1.0)) * 0.25
    rumble = np.sin(2.0 * np.pi * 62.0 * t) * np.exp(-t * 3.8) * 0.35
    # Iconic 3-note transit chime (D5 -> F#5 -> A5)
    chime = np.zeros(n, dtype=np.float64)
    for start, f in [(0.06, 587.33), (0.20, 739.99), (0.34, 880.0)]:
        dt = np.maximum(0.0, t - start)
        env = np.where(t >= start, np.minimum(1.0, dt * 120.0) * np.exp(-dt * 5.2), 0.0)
        chime += (0.50 * np.sin(2.0 * np.pi * f * dt) + 0.16 * np.sin(2.0 * np.pi * f * 2.0 * dt)) * env
    stereo = np.stack([sigh + rumble + chime, sigh * 0.9 + rumble + chime * 0.96], axis=1)
    return stereo


def build_eden_chime() -> np.ndarray:
    """Warm radiant shimmering major-9th chord for Verdant Sanctuary Memory Plinths & Resonance Altar."""
    sr = SR_SFX
    dur = 1.45
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    # Cascading Fmaj9 harp/celesta shimmer (F5, A5, C6, E6, G6, C7)
    notes = [(0.00, 698.46, -0.45), (0.06, 880.00, -0.25), (0.12, 1046.50, -0.05), (0.18, 1318.51, 0.15), (0.24, 1567.98, 0.35), (0.32, 2093.00, 0.50)]
    buf = np.zeros((n, 2), dtype=np.float64)
    for start, f, pan in notes:
        dt = np.maximum(0.0, t - start)
        env = np.where(t >= start, np.minimum(1.0, dt * 90.0) * np.exp(-dt * 2.4), 0.0)
        tone = (
            0.55 * np.sin(2.0 * np.pi * f * dt)
            + 0.22 * np.sin(2.0 * np.pi * f * 2.0 * dt) * np.exp(-dt * 2.0)
            + 0.09 * np.sin(2.0 * np.pi * f * 3.0 * dt) * np.exp(-dt * 4.0)
        ) * env
        ang = (pan + 1.0) * (np.pi * 0.25)
        buf[:, 0] += tone * math.cos(ang)
        buf[:, 1] += tone * math.sin(ang)
    # Warm radiant bass pad swell underneath
    warm = (0.24 * np.sin(2.0 * np.pi * 174.61 * t) + 0.18 * np.sin(2.0 * np.pi * 261.63 * t)) * np.sin(np.pi * np.clip(t / dur, 0.0, 1.0))
    buf[:, 0] += warm
    buf[:, 1] += warm
    return buf


def build_loot_pickup() -> np.ndarray:
    """Crisp crystalline loot pickup chime."""
    sr = SR_SFX
    dur = 0.22
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    c1 = np.sin(2.0 * np.pi * 880.0 * t) * np.exp(-t * 18.0) * 0.45
    dt2 = np.maximum(0.0, t - 0.045)
    c2 = np.where(t >= 0.045, (0.55 * np.sin(2.0 * np.pi * 1318.51 * dt2) + 0.18 * np.sin(2.0 * np.pi * 2637.02 * dt2)) * np.exp(-dt2 * 14.0) * np.minimum(1.0, dt2 * 220.0), 0.0)
    return c1 + c2


# ==============================================================================
# MAIN GENERATOR PIPELINE
# ==============================================================================

def main() -> None:
    print("=== SECTOR ZERO Phase 9 DSP Audio Generator ===")

    music_specs = [
        ("ost_sector04_noir.wav", build_ost_sector04_noir, 0.84),
        ("ost_district07_slums.wav", build_ost_district07_slums, 0.84),
        ("ost_spire_scifi.wav", build_ost_spire_scifi, 0.82),
        ("ost_eden_sanctuary.wav", build_ost_eden_sanctuary, 0.82),
        ("ost_boss_combat.wav", build_ost_boss_combat, 0.86),
    ]
    for fname, fn, pk in music_specs:
        sig = fn()
        peak, rms = save_wav(MUSIC_DIR / fname, sig, SR_MUSIC, target_peak=pk, is_loop=True)
        print(f"  [MUSIC]    {fname:<28} dur={sig.shape[0]/SR_MUSIC:5.2f}s  peak={peak:.3f}  rms={rms:.3f}")

    amb_specs = [
        ("amb_city_rain.wav", build_amb_city_rain, 0.72),
        ("amb_underground_hum.wav", build_amb_underground_hum, 0.70),
        ("amb_spire_facility.wav", build_amb_spire_facility, 0.70),
        ("amb_eden_nature.wav", build_amb_eden_nature, 0.72),
    ]
    for fname, fn, pk in amb_specs:
        sig = fn()
        peak, rms = save_wav(AMB_DIR / fname, sig, SR_AMB, target_peak=pk, is_loop=True)
        print(f"  [AMBIENCE] {fname:<28} dur={sig.shape[0]/SR_AMB:5.2f}s  peak={peak:.3f}  rms={rms:.3f}")

    sfx_specs = [
        ("sfx_step_wet_1.wav", lambda: build_step_wet(1), 0.76),
        ("sfx_step_wet_2.wav", lambda: build_step_wet(2), 0.76),
        ("sfx_step_wet_3.wav", lambda: build_step_wet(3), 0.76),
        ("sfx_step_metal_1.wav", lambda: build_step_metal(1), 0.78),
        ("sfx_step_metal_2.wav", lambda: build_step_metal(2), 0.78),
        ("sfx_step_metal_3.wav", lambda: build_step_metal(3), 0.78),
        ("sfx_step_nature_1.wav", lambda: build_step_nature(1), 0.72),
        ("sfx_step_nature_2.wav", lambda: build_step_nature(2), 0.72),
        ("sfx_step_nature_3.wav", lambda: build_step_nature(3), 0.72),
        ("sfx_melee_swing.wav", build_melee_swing, 0.80),
        ("sfx_melee_hit.wav", lambda: build_melee_hit(False), 0.86),
        ("sfx_melee_hit_heavy.wav", lambda: build_melee_hit(True), 0.88),
        ("sfx_telegraph_gold.wav", build_telegraph_gold, 0.84),
        ("sfx_telegraph_red.wav", build_telegraph_red, 0.84),
        ("sfx_parry_clang.wav", build_parry_clang, 0.88),
        ("sfx_dive_dodge.wav", build_dive_dodge, 0.78),
        ("sfx_gun_fire.wav", build_gun_fire, 0.88),
        ("sfx_enemy_stagger.wav", build_enemy_stagger, 0.84),
        ("sfx_boss_defeat.wav", build_boss_defeat, 0.88),
        ("sfx_player_hurt.wav", build_player_hurt, 0.84),
        ("sfx_metro_passby.wav", build_metro_passby, 0.78),
        ("sfx_blast_gate_open.wav", build_blast_gate_open, 0.86),
        ("sfx_hack_pulse.wav", build_hack_pulse, 0.82),
        ("sfx_ui_click.wav", build_ui_click, 0.72),
        ("sfx_ui_chime.wav", build_ui_chime, 0.76),
        ("sfx_craft_build.wav", build_craft_build, 0.84),
        ("sfx_med_stim.wav", build_med_stim, 0.82),
        ("sfx_metro_chime.wav", build_metro_chime, 0.82),
        ("sfx_eden_chime.wav", build_eden_chime, 0.84),
        ("sfx_loot_pickup.wav", build_loot_pickup, 0.76),
    ]
    for fname, fn, pk in sfx_specs:
        sig = fn()
        peak, rms = save_wav(SFX_DIR / fname, sig, SR_SFX, target_peak=pk, is_loop=False)
        print(f"  [SFX]      {fname:<28} dur={sig.shape[0]/SR_SFX:5.2f}s  peak={peak:.3f}  rms={rms:.3f}")

    print("=== Done generating all 39 WAV assets! ===")


if __name__ == "__main__":
    main()
