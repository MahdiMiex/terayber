#!/usr/bin/env python3
"""
Studio-Grade Musical DSP Audio Generator & Mastering Pipeline for SECTOR ZERO (Phase 9C).

Generates 39 studio-mastered 44.1kHz 16-bit PCM WAV assets:
- 5 seamless loopable multi-zone OST themes (44.1kHz stereo, ~22.5-32s, -14 LUFS feel,
  lush circular Freeverb/Schroeder stereo reverb, warm analog low-pass <= 1600-2200 Hz
  on pads/beds, clean sine sub-bass, zero harsh buzzy organ synths, zero loop clicks):
    1. ost_sector04_noir.wav      (32.0s, 60 BPM, D minor — Rainy Cyber-Noir Synthwave)
    2. ost_district07_slums.wav   (32.0s, 90 BPM, F minor — Gritty Lo-Fi Street-Noir Groove)
    3. ost_spire_scifi.wav        (32.0s, 60 BPM, C minor/Phrygian — Atmospheric High-Tech Sci-Fi)
    4. ost_eden_sanctuary.wav     (32.0s, 60 BPM, D Yo/Hirajoshi Japanese Pentatonic — Anime Sky-City)
    5. ost_boss_combat.wav        (22.5s, 128 BPM, E minor — Punchy Cyber-Action Boss Theme)
- 4 seamless silky environmental ambience loops (44.1kHz stereo, 16.0s, pink/brown filtered
  organic textures, ZERO random chimes in amb_eden_nature.wav, zero static hiss).
- 9 subtle, soft realistic Foley footsteps (65-100ms, heavy low-pass/band-pass shaping,
  zero harsh metallic scraping/ringing, zero booming sub-thump).
- 21 crisp, warm combat, world, setpiece, and UI SFX (44.1kHz, zero clipping, tame >6kHz energy).
"""

from __future__ import annotations

import math
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "assets" / "audio"
MUSIC_DIR = AUDIO_DIR / "music"
AMB_DIR = AUDIO_DIR / "ambience"
SFX_DIR = AUDIO_DIR / "sfx"

SR = 44100


# ==============================================================================
# CORE STUDIO DSP, FILTERING, FREEVERB/SCHROEDER REVERB & MASTERING
# ==============================================================================

def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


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
    """Zero-phase periodic FFT Butterworth filter (exact circular periodicity for loops)."""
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


def fft_high_shelf(x: np.ndarray, sr: int, shelf_hz: float, gain_db: float) -> np.ndarray:
    """Gentle studio high-shelf EQ in the frequency domain."""
    is_1d = x.ndim == 1
    arr = np.asarray(x, dtype=np.float64)[:, None] if is_1d else np.asarray(x, dtype=np.float64)
    n = arr.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    g = db_to_lin(gain_db)
    w = (freqs / max(shelf_hz, 1.0)) ** 2.0
    mag = (1.0 + g * w) / (1.0 + w)
    spec = np.fft.rfft(arr, axis=0)
    out = np.fft.irfft(spec * mag[:, None], n=n, axis=0)
    return out[:, 0] if is_1d else out


def circular_freeverb(
    stereo: np.ndarray,
    sr: int,
    room_size: float = 0.84,
    damping: float = 0.42,
    wet: float = 0.32,
    width: float = 0.85,
    predelay_ms: float = 22.0,
    damp_hz: float = 2800.0,
) -> np.ndarray:
    """
    Exact frequency-domain circular Freeverb / Schroeder stereo hall reverb:
    8 parallel damped comb filters + 4 series Schroeder allpass diffusers per channel
    with classic stereo spread. Evaluated analytically on the N-point FFT grid so reverb
    tails wrap around the loop boundary with 100% mathematical zero-click continuity.
    """
    n = stereo.shape[0]
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    omega = 2.0 * np.pi * freqs / sr
    z_inv = np.exp(-1j * omega)

    # Jezar's classic Freeverb delay tap lengths tuned for 44.1kHz
    comb_base = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]
    ap_base = [556, 441, 341, 225]
    scale = sr / 44100.0
    stereo_spread = int(round(23 * scale))

    fb = float(np.clip(room_size, 0.45, 0.92))
    d = float(np.clip(damping, 0.15, 0.75))
    # One-pole damping filter inside comb feedback path: H_lp(z) = (1 - d) / (1 - d * z^-1)
    h_lp = (1.0 - d) / (1.0 - d * z_inv)

    # Warm pre-reverb input shaping (removes muddy sub < 110 Hz and harsh > damp_hz)
    hp_in = 1.0 / np.sqrt(1.0 + (115.0 / np.maximum(freqs, 1e-6)) ** 4.0)
    hp_in[0] = 0.0
    lp_in = 1.0 / np.sqrt(1.0 + (freqs / max(damp_hz, 500.0)) ** 4.0)
    pre_s = int(round(predelay_ms * 0.001 * sr))
    h_pre = np.exp(-1j * omega * pre_s) * hp_in * lp_in

    def build_channel_tf(offset: int) -> np.ndarray:
        h_comb_sum = np.zeros_like(z_inv, dtype=np.complex128)
        for m0 in comb_base:
            m = max(32, int(round(m0 * scale)) + offset)
            z_m = np.exp(-1j * omega * m)
            h_comb_sum += z_m / (1.0 - fb * h_lp * z_m)
        h_ch = h_comb_sum / len(comb_base)
        # 4 series Schroeder allpass diffusers (a = 0.5)
        a = 0.5
        for d0 in ap_base:
            dm = max(16, int(round(d0 * scale)) + offset)
            z_d = np.exp(-1j * omega * dm)
            h_ch *= (-a + z_d) / (1.0 - a * z_d)
        # Normalize RMS energy of reverb IR cleanly so wet control is predictable
        h_ch *= h_pre
        ir_energy = np.sqrt(np.mean(np.abs(h_ch) ** 2)) + 1e-9
        return h_ch / ir_energy

    h_l = build_channel_tf(0)
    h_r = build_channel_tf(stereo_spread)

    spec = np.fft.rfft(stereo, axis=0)
    # Feed stereo mix with subtle mid-side stereo bloom
    in_l = 0.72 * spec[:, 0] + 0.28 * spec[:, 1]
    in_r = 0.72 * spec[:, 1] + 0.28 * spec[:, 0]
    w_l = np.fft.irfft(in_l * h_l, n=n)
    w_r = np.fft.irfft(in_r * h_r, n=n)

    w1 = wet * (width * 0.5 + 0.5)
    w2 = wet * ((1.0 - width) * 0.5)
    wet_out = np.stack([w_l * w1 + w_r * w2, w_r * w1 + w_l * w2], axis=1)
    dry_gain = 1.0 - wet * 0.28
    return stereo * dry_gain + wet_out


def circular_stereo_delay(
    stereo: np.ndarray,
    sr: int,
    delay_l_sec: float,
    delay_r_sec: float,
    feedback: float = 0.34,
    mix: float = 0.20,
    high_hz: float = 2100.0,
) -> np.ndarray:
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
    delayed = fft_filter(delayed, sr, low_hz=180.0, high_hz=high_hz, order=1.8)
    return stereo + delayed * mix


def periodic_noise(n: int, sr: int, low_hz: float, high_hz: float, tilt: float = -0.85, seed: int = 42) -> np.ndarray:
    """Mathematically 100% periodic colored pink/brown noise via spectral synthesis (zero loop seam!)."""
    rng = np.random.default_rng(seed)
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    mag = np.zeros_like(freqs)
    active = freqs > 0.0
    f_act = freqs[active]
    mag[active] = f_act ** tilt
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
    """Add mono or stereo chunk into stereo loop buffer with exact circular wrap-around."""
    n = buf.shape[0]
    m = chunk.shape[0]
    idx = (start_idx + np.arange(m)) % n
    if chunk.ndim == 1:
        ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (np.pi * 0.25)
        gl = math.cos(ang) * gain
        gr = math.sin(ang) * gain
        np.add.at(buf[:, 0], idx, chunk * gl)
        np.add.at(buf[:, 1], idx, chunk * gr)
    else:
        np.add.at(buf[:, 0], idx, chunk[:, 0] * gain)
        np.add.at(buf[:, 1], idx, chunk[:, 1] * gain)


def master_and_save_wav(
    path: Path,
    samples: np.ndarray,
    sr: int,
    target_rms_db: float | None = None,
    max_peak: float = 0.86,
    is_loop: bool = False,
    master_lpf_hz: float | None = None,
    master_hpf_hz: float = 28.0,
    high_shelf_hz: float | None = None,
    high_shelf_db: float = 0.0,
    sat_drive: float = 1.10,
) -> tuple[float, float, float]:
    """
    Studio mastering chain: DC removal, warm subsonic HPF, optional warm LPF / high-shelf,
    gentle RMS loudness targeting (-14 LUFS feel for OST), smooth analog soft-limiting,
    guaranteed loop-seam micro-polish, and 16-bit PCM WAV export.
    Returns (peak, rms_db, loop_seam_delta).
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.asarray(samples, dtype=np.float64)
    if x.ndim == 1:
        x = x[:, None]

    # 1. DC removal + gentle tonal mastering filter
    x = x - np.mean(x, axis=0, keepdims=True)
    if is_loop:
        x = fft_filter(x, sr, low_hz=master_hpf_hz, high_hz=master_lpf_hz, order=2.0)
        if high_shelf_hz is not None and abs(high_shelf_db) > 0.05:
            x = fft_high_shelf(x, sr, high_shelf_hz, high_shelf_db)
    else:
        if master_lpf_hz is not None or master_hpf_hz > 0.0:
            x = fft_filter(x, sr, low_hz=master_hpf_hz, high_hz=master_lpf_hz, order=2.0)
        if high_shelf_hz is not None and abs(high_shelf_db) > 0.05:
            x = fft_high_shelf(x, sr, high_shelf_hz, high_shelf_db)

    # 2. Gentle warm analog saturation before final loudness calibration
    peak_raw = float(np.max(np.abs(x))) if x.size else 0.0
    if peak_raw > 1e-9 and sat_drive > 1.0:
        x_norm = x / peak_raw
        x = (np.tanh(x_norm * sat_drive) / math.tanh(sat_drive)) * peak_raw

    # 3. Clean loudness scaling (RMS targeting for musical consistency, peak-capped)
    rms_now = float(np.sqrt(np.mean(x * x))) if x.size else 0.0
    peak_now = float(np.max(np.abs(x))) if x.size else 0.0
    if peak_now > 1e-9:
        if target_rms_db is not None and rms_now > 1e-9:
            desired_rms = db_to_lin(target_rms_db)
            gain = desired_rms / rms_now
            gain = min(gain, (max_peak * 1.18) / peak_now)
            x = x * gain
        else:
            x = x * (max_peak / peak_now)
            # Ensure even dense combat impacts stay comfortably <= -10.8 dB RMS (zero ear fatigue)
            rms_post = float(np.sqrt(np.mean(x * x)))
            max_rms_lin = db_to_lin(-10.8)
            if rms_post > max_rms_lin:
                x = x * (max_rms_lin / rms_post)

    # 4. Smooth knee limiter only on peaks exceeding max_peak
    pk = float(np.max(np.abs(x))) if x.size else 0.0
    if pk > max_peak:
        thresh = max_peak * 0.82
        abs_x = np.abs(x)
        over = np.maximum(0.0, abs_x - thresh)
        headroom = max_peak - thresh
        limited = thresh + headroom * np.tanh(over / max(headroom, 1e-6))
        x = np.sign(x) * np.where(abs_x > thresh, limited, abs_x)

    # 4. Seamless boundary verification / micro-polish
    if is_loop:
        n_blend = min(256, x.shape[0] // 16)
        if n_blend >= 16:
            diff = x[0] - x[-1]
            ramp = 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, n_blend)))[:, None] * 0.5
            x[:n_blend] -= diff * ramp
            x[-n_blend:] += diff * ramp[::-1]
    else:
        fade_in = min(int(sr * 0.0025), max(2, x.shape[0] // 10))
        fade_out = min(int(sr * 0.014), max(4, x.shape[0] // 4))
        if fade_in > 1:
            x[:fade_in] *= (0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, fade_in)))[:, None]
        if fade_out > 1:
            x[-fade_out:] *= (0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, fade_out)))[:, None]

    # Final safety clip <= 0.90
    x = np.clip(x, -0.90, 0.90)
    final_peak = float(np.max(np.abs(x))) if x.size else 0.0
    final_rms = float(np.sqrt(np.mean(x * x))) if x.size else 0.0
    seam_delta = float(np.max(np.abs(x[0] - x[-1]))) if x.shape[0] > 1 else 0.0

    pcm = np.round(x * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(pcm.shape[1])
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())

    return final_peak, lin_to_db(final_rms), seam_delta


# ==============================================================================
# STUDIO MUSICAL INSTRUMENTS (WARM ANALOG, FELT PIANO, KARPLUS KOTO, SHAKUHACHI)
# ==============================================================================

def synth_juno_pad(
    midis: list[float],
    dur: float,
    sr: int,
    cutoff_lo: float = 480.0,
    cutoff_hi: float = 1550.0,
    attack_frac: float = 0.34,
    release_frac: float = 0.32,
    detune_cents: float = 9.0,
    chorus_rate: float = 0.42,
) -> np.ndarray:
    """
    Lush warm Juno-60 style analog poly-pad with organic drift, dynamic warm low-pass
    filter sweep (time-varying harmonic warmth), and gentle stereo chorus.
    ZERO static organ buzz!
    """
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    out = np.zeros((n, 2), dtype=np.float64)

    # Raised-cosine smooth attack/release envelope
    na = max(1, int(min(dur * attack_frac, 2.2) * sr))
    nr = max(1, int(min(dur * release_frac, 2.0) * sr))
    env = np.ones(n, dtype=np.float64)
    env[:na] = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, na))
    env[-nr:] = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, nr))

    # Dynamic filter sweep envelope (opens gently, breathes slowly, closes smoothly)
    filt_env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 0.75
    filt_env *= (0.86 + 0.14 * np.sin(2.0 * np.pi * chorus_rate * t))
    # Brightness tilt parameter controls upper partials smoothly over time
    bright = np.clip(filt_env, 0.0, 1.0)

    detunes = [-detune_cents, 0.0, detune_cents]
    pans = [-0.62, 0.0, 0.62]
    vib_rates = [0.31, 0.43, 0.37]

    for m_idx, midi in enumerate(midis):
        f0 = midi_to_hz(midi)
        v_sum = np.zeros((n, 2), dtype=np.float64)
        for vi, (dc, pan, vr) in enumerate(zip(detunes, pans, vib_rates)):
            f = f0 * (2.0 ** (dc / 1200.0))
            # Subtle analog pitch drift (2.5 cents) destroys any static organ stiffness
            drift = (2.5 / 1200.0) * math.log(2.0) * np.sin(2.0 * np.pi * vr * t + m_idx * 1.13 + vi * 2.1)
            phase = 2.0 * np.pi * f * t + (f / max(vr, 0.1)) * drift * 0.15 + (m_idx * 1.7 + vi * 2.3)

            # Warm fundamental + softly rolling-off dynamic harmonics (mostly 1, 2, 3)
            sig = (
                0.76 * np.sin(phase)
                + (0.20 + 0.14 * bright) * np.sin(2.0 * phase + 0.3)
                + (0.06 + 0.09 * bright) * np.sin(3.0 * phase + 0.7)
                + (0.02 + 0.04 * bright) * np.sin(4.0 * phase + 1.2)
            )
            ang = (pan + 1.0) * (np.pi * 0.25)
            v_sum[:, 0] += sig * math.cos(ang)
            v_sum[:, 1] += sig * math.sin(ang)
        out += v_sum / (len(detunes) * math.sqrt(len(midis)))

    # Strict warm low-pass + gentle low-cut to keep sub-bass clean
    out = fft_filter(out, sr, low_hz=95.0, high_hz=cutoff_hi, order=2.4)
    # Cross-blend warmer dark layer so filter feels dynamically animated
    dark = fft_filter(out, sr, low_hz=95.0, high_hz=cutoff_lo, order=2.0)
    out = dark * (1.0 - bright[:, None] * 0.65) + out * (bright[:, None] * 0.65)
    return out * env[:, None]


def synth_warm_sub_bass(
    midi: float,
    dur: float,
    sr: int,
    warmth: float = 0.18,
    cutoff: float = 220.0,
) -> np.ndarray:
    """Clean, deep, round sine sub-bass with subtle analog 2nd harmonic warmth."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    sig = (
        0.84 * np.sin(2.0 * np.pi * f * t)
        + warmth * np.sin(2.0 * np.pi * 2.0 * f * t + 0.15) * np.exp(-t * 2.4)
        + (warmth * 0.28) * np.sin(2.0 * np.pi * 3.0 * f * t) * np.exp(-t * 4.5)
    )
    sig = np.tanh(sig * 1.12)
    sig = fft_filter(sig, sr, low_hz=30.0, high_hz=cutoff, order=2.2)

    atk = max(1, int(sr * 0.015))
    rel = max(1, int(sr * min(0.14, dur * 0.28)))
    env = np.exp(-t * (0.75 / max(dur, 0.25)))
    env[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    env[-rel:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, rel))
    return sig * env


def synth_rhodes_ep(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.80,
    warmth_hz: float = 1950.0,
    trem_hz: float = 3.2,
) -> np.ndarray:
    """Velvety warm Fender Rhodes electric piano (zero harsh high FM buzz)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)

    # Pure warm tonebar + very soft short tine shimmer (only 3x/4x, decays quickly)
    tine_env = np.exp(-t * 16.0)
    mod = np.sin(2.0 * np.pi * (f * 3.0) * t) * 0.07 * vel * tine_env
    sig = (
        0.74 * np.sin(2.0 * np.pi * f * t + mod) * np.exp(-t * 1.15)
        + 0.20 * np.sin(2.0 * np.pi * 2.0 * f * t + 0.1) * np.exp(-t * 2.6)
        + 0.06 * np.sin(2.0 * np.pi * 3.0 * f * t) * np.exp(-t * 5.2)
    )
    # Soft rubber hammer warmth
    sig += 0.05 * np.sin(2.0 * np.pi * (f * 0.5) * t) * np.exp(-t * 38.0)

    # Subtle classic Rhodes tremolo
    trem = 0.90 + 0.10 * np.sin(2.0 * np.pi * trem_hz * t)
    sig = fft_filter(sig * trem, sr, low_hz=90.0, high_hz=warmth_hz, order=2.0)

    atk = max(1, int(sr * 0.005))
    rel = max(1, int(sr * min(0.09, dur * 0.25)))
    sig[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    sig[-rel:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, rel))
    return sig * vel


def synth_felt_piano(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.78,
    seed: int = 17,
) -> np.ndarray:
    """Intimate, warm Miyazaki/Hisaishi felt-hammer acoustic piano."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    rng = np.random.default_rng(seed + int(round(midi * 7)))

    # Slightly detuned unison piano strings (natural warmth & chorusing)
    sig = np.zeros(n, dtype=np.float64)
    for det, w in [(-1.4, 0.52), (1.4, 0.48)]:
        fd = f * (2.0 ** (det / 1200.0))
        sig += w * (
            0.70 * np.sin(2.0 * np.pi * fd * t) * np.exp(-t * 0.95)
            + 0.24 * np.sin(2.0 * np.pi * 2.001 * fd * t + 0.2) * np.exp(-t * 1.9)
            + 0.10 * np.sin(2.0 * np.pi * 3.004 * fd * t + 0.5) * np.exp(-t * 3.5)
            + 0.04 * np.sin(2.0 * np.pi * 4.009 * fd * t) * np.exp(-t * 6.0)
        )

    # Soft felt hammer thump (warm band-limited puff)
    felt = fft_bandpass(rng.standard_normal(n), sr, 180.0, 950.0, order=1.8) * np.exp(-t * 58.0) * 0.07
    sig = fft_filter(sig + felt, sr, low_hz=75.0, high_hz=1850.0, order=2.0)

    atk = max(1, int(sr * 0.008))
    rel = max(1, int(sr * min(0.12, dur * 0.25)))
    sig[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    sig[-rel:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, rel))
    return sig * vel


def synth_koto_karplus(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.80,
    brightness: float = 0.55,
    decay_factor: float = 0.9965,
    seed: int = 301,
) -> np.ndarray:
    """
    Physical-modeling Karplus-Strong plucked Koto / Japanese acoustic harp string!
    Vectorized delay-line waveguide with soft plectrum excitation, low-pass loop damping,
    and warm paulownia-wood soundboard resonance.
    """
    n = int(round(dur * sr))
    f = midi_to_hz(midi)
    period_f = sr / f
    L = max(8, int(round(period_f)))
    rng = np.random.default_rng(seed + int(round(midi * 13)))

    # Soft warm plectrum pluck excitation (band-limited pink burst — NOT harsh white noise!)
    exc = rng.standard_normal(L + 8)
    exc = fft_filter(exc, sr, low_hz=120.0, high_hz=1600.0 + brightness * 1400.0, order=1.8)[:L]
    # Comb-shape pluck position (at ~22% of string length -> authentic woody Koto tone)
    p_off = max(1, int(L * 0.22))
    exc = exc - 0.55 * np.roll(exc, p_off)
    exc -= np.mean(exc)
    exc /= (np.max(np.abs(exc)) + 1e-9)

    # Vectorized block-by-block Karplus-Strong waveguide (fast & accurate)
    y = np.zeros(n + L, dtype=np.float64)
    y[:L] = exc
    # Loop low-pass weighting (0.5 = warm nylon/silk string, smaller = brighter)
    b = 0.50 - 0.14 * float(np.clip(brightness, 0.0, 1.0))
    # Frequency-compensated decay so high notes sustain musically without harshness
    eff_decay = decay_factor ** (L / 100.0)
    eff_decay = float(np.clip(eff_decay, 0.985, 0.9978))

    pos = L
    while pos < n:
        end = min(pos + L, n)
        chunk_len = end - pos
        prev_0 = y[pos - L : pos - L + chunk_len]
        prev_1 = y[pos - L - 1 : pos - L - 1 + chunk_len] if (pos - L - 1) >= 0 else np.roll(prev_0, 1)
        y[pos:end] = eff_decay * ((1.0 - b) * prev_0 + b * prev_1)
        pos = end

    sig = y[:n]
    # Add gentle wooden body warmth & strict high-frequency damping
    body = fft_bandpass(sig, sr, 240.0, 720.0, order=1.5) * 0.35
    sig = fft_filter(sig * 0.85 + body, sr, low_hz=110.0, high_hz=2600.0, order=2.2)

    t = np.arange(n, dtype=np.float64) / sr
    env = np.exp(-t * (1.25 / max(dur, 0.4)))
    atk = max(1, int(sr * 0.003))
    rel = max(1, int(sr * min(0.08, dur * 0.20)))
    env[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    env[-rel:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, rel))
    sig /= (np.max(np.abs(sig)) + 1e-9)
    return sig * env * vel


def synth_shakuhachi_flute(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.72,
    glide_semitones: float = -1.0,
    seed: int = 505,
) -> np.ndarray:
    """
    Breathy Japanese Shakuhachi / anime bamboo flute with expressive pitch ornament glide,
    delayed vibrato, soft bamboo breath air, and silky low-pass warmth.
    """
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    rng = np.random.default_rng(seed + int(round(midi * 11)))

    f_target = midi_to_hz(midi)
    # Expressive pitch scoop/glide into note (classic Shakuhachi merikari onset)
    glide_semi = glide_semitones * np.exp(-t * 14.0)
    # Delayed warm vibrato (5.0 Hz, blooms smoothly after 0.22s)
    vib_depth = 0.14 * np.clip((t - 0.18) / 0.45, 0.0, 1.0)
    vib_semi = vib_depth * np.sin(2.0 * np.pi * 5.0 * t)
    f_inst = f_target * (2.0 ** ((glide_semi + vib_semi) / 12.0))
    phase = 2.0 * np.pi * np.cumsum(f_inst) / sr

    # Smooth expressive breath envelope
    na = max(1, int(min(0.16, dur * 0.22) * sr))
    nr = max(1, int(min(0.28, dur * 0.30) * sr))
    env = np.ones(n, dtype=np.float64)
    env[:na] = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, na))
    env[-nr:] = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, nr))
    # Subtle natural breath swell
    env *= (0.86 + 0.14 * np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)))

    # Pure woody bamboo tone + subtle 2nd/3rd harmonics
    tone = (
        0.78 * np.sin(phase)
        + 0.17 * np.sin(2.0 * phase + 0.25) * (0.65 + 0.35 * env)
        + 0.05 * np.sin(3.0 * phase + 0.5) * env
    )

    # Breathy bamboo edge chiff on attack + soft sustained air whisper
    raw_breath = rng.standard_normal(n)
    air_chuff = fft_bandpass(raw_breath, sr, 520.0, 1750.0, order=1.8) * np.exp(-t * 16.0) * 0.20
    air_sust = fft_bandpass(raw_breath, sr, 600.0, 1900.0, order=1.8) * 0.065 * env

    sig = fft_filter((tone * env) + air_chuff + air_sust, sr, low_hz=180.0, high_hz=2150.0, order=2.2)
    sig /= (np.max(np.abs(sig)) + 1e-9)
    return sig * vel


def synth_spire_marimba(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.65,
) -> np.ndarray:
    """Delicate, spacious glass-wood marimba/bell pulse (warm, zero piercing FM shimmer)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    sig = (
        0.74 * np.sin(2.0 * np.pi * f * t) * np.exp(-t * 2.1)
        + 0.18 * np.sin(2.0 * np.pi * 2.0 * f * t + 0.2) * np.exp(-t * 4.8)
        + 0.08 * np.sin(2.0 * np.pi * 3.98 * f * t) * np.exp(-t * 11.0)
    )
    sig = fft_filter(sig, sr, low_hz=140.0, high_hz=2300.0, order=2.2)
    atk = max(1, int(sr * 0.006))
    rel = max(1, int(sr * min(0.08, dur * 0.25)))
    sig[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    sig[-rel:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, rel))
    return sig * vel


def synth_warm_brass_swell(
    midis: list[float],
    dur: float,
    sr: int,
    vel: float = 0.78,
    cutoff_hi: float = 2050.0,
) -> np.ndarray:
    """Cinematic warm analog brass-pad swell for Boss Combat (energetic, zero harsh buzz)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    out = np.zeros((n, 2), dtype=np.float64)

    na = max(1, int(min(0.08, dur * 0.20) * sr))
    nr = max(1, int(min(0.18, dur * 0.30) * sr))
    env = np.ones(n, dtype=np.float64)
    env[:na] = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, na))
    env[-nr:] = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, nr))

    # Brassy filter bloom
    bloom = np.clip(t / max(dur * 0.28, 0.06), 0.0, 1.0) * np.exp(-t * 1.1)

    for idx, midi in enumerate(midis):
        f0 = midi_to_hz(midi)
        for det, pan in [(-7.5, -0.45), (0.0, 0.0), (7.5, 0.45)]:
            f = f0 * (2.0 ** (det / 1200.0))
            ph = 2.0 * np.pi * f * t + idx * 0.8
            v = (
                0.68 * np.sin(ph)
                + (0.28 + 0.14 * bloom) * np.sin(2.0 * ph + 0.2)
                + (0.14 + 0.12 * bloom) * np.sin(3.0 * ph + 0.4)
                + (0.06 + 0.08 * bloom) * np.sin(4.0 * ph + 0.7)
            )
            ang = (pan + 1.0) * (np.pi * 0.25)
            out[:, 0] += v * math.cos(ang)
            out[:, 1] += v * math.sin(ang)

    out /= (3.0 * math.sqrt(len(midis)))
    out = np.tanh(out * 1.25)
    out = fft_filter(out, sr, low_hz=110.0, high_hz=cutoff_hi, order=2.2)
    return out * env[:, None] * vel


def synth_analog_arp_pluck(
    midi: float,
    dur: float,
    sr: int,
    vel: float = 0.60,
    cutoff: float = 1800.0,
) -> np.ndarray:
    """Tight warm analog synth pluck for tension arps."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    f = midi_to_hz(midi)
    f_env = np.exp(-t * 14.0)
    sig = (
        0.72 * np.sin(2.0 * np.pi * f * t) * np.exp(-t * 6.5)
        + 0.24 * np.sin(2.0 * np.pi * 2.0 * f * t) * f_env
        + 0.10 * np.sin(2.0 * np.pi * 3.0 * f * t) * (f_env ** 1.6)
    )
    sig = fft_filter(sig, sr, low_hz=120.0, high_hz=cutoff, order=2.0)
    atk = max(1, int(sr * 0.004))
    sig[:atk] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, atk))
    return sig * vel


def synth_warm_kick(
    sr: int,
    dur: float = 0.30,
    start_hz: float = 128.0,
    end_hz: float = 44.0,
    drive: float = 1.25,
    lpf_hz: float = 420.0,
) -> np.ndarray:
    """Soft punchy analog kick (round low-end, zero sharp click)."""
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    freq = end_hz + (start_hz - end_hz) * np.exp(-t * 30.0)
    phase = 2.0 * np.pi * np.cumsum(freq) / sr
    body = np.sin(phase) * np.exp(-t * 9.5)
    beater = np.sin(2.0 * np.pi * 320.0 * t) * np.exp(-t * 95.0) * 0.20
    sig = np.tanh((body + beater) * drive)
    sig = fft_filter(sig, sr, low_hz=28.0, high_hz=lpf_hz, order=2.0)
    atk = max(1, int(sr * 0.0025))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def synth_brushed_rim_snare(
    sr: int,
    dur: float = 0.18,
    seed: int = 11,
    lofi: bool = True,
) -> np.ndarray:
    """Warm brushed rimshot / tight filtered electronic snare (NO harsh noisy blast!)."""
    rng = np.random.default_rng(seed)
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    if lofi:
        # Subtle warm brushed wooden rim + gentle low-passed brush
        brush = fft_bandpass(noise, sr, 450.0, 2400.0, order=2.0) * np.exp(-t * 26.0) * 0.42
        rim = (
            0.55 * np.sin(2.0 * np.pi * 240.0 * t) * np.exp(-t * 48.0)
            + 0.32 * np.sin(2.0 * np.pi * 510.0 * t) * np.exp(-t * 65.0)
        )
        sig = np.tanh((brush + rim) * 1.15)
    else:
        # Crisp warm electronic boss snare (cleanly capped <= 4200 Hz)
        snap = fft_bandpass(noise, sr, 580.0, 4200.0, order=2.2) * np.exp(-t * 17.5) * 0.56
        body = np.sin(2.0 * np.pi * (188.0 * np.exp(-t * 5.0)) * t) * np.exp(-t * 22.0) * 0.62
        sig = np.tanh((snap + body) * 1.25)
    atk = max(1, int(sr * 0.002))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def synth_soft_hat(
    sr: int,
    dur: float = 0.075,
    seed: int = 23,
    open_hat: bool = False,
) -> np.ndarray:
    """Silky low-fatigue brushed hi-hat (band-limited 2200-5000 Hz, zero >6kHz harshness)."""
    rng = np.random.default_rng(seed)
    n = int(round(dur * sr))
    t = np.arange(n, dtype=np.float64) / sr
    noise = rng.standard_normal(n)
    noise = fft_bandpass(noise, sr, 2100.0, 4900.0, order=2.4)
    decay = 18.0 if open_hat else 54.0
    sig = noise * np.exp(-t * decay)
    atk = max(1, int(sr * 0.0015))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


# ==============================================================================
# PART 2: 5 STUDIO-GRADE MUSICAL OST REMASTERS (44.1kHz STEREO SEAMLESS LOOPS)
# ==============================================================================

def build_ost_sector04_noir() -> np.ndarray:
    """
    1. Rainy Cyber-Noir Synthwave (Blade Runner / Replaced nocturnal mood).
    60 BPM, 8 bars = 32 beats = 32.00s exact seamless loop in D minor.
    Warm deeply low-passed Juno analog minor-9th pads, slow deep sine-sub bass groove,
    gentle Rhodes electric piano arpeggio & lonely melody through stereo delay & Freeverb.
    """
    bpm = 60.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * SR))
    buf = np.zeros((n, 2), dtype=np.float64)

    # 8-bar moody noir progression (D minor)
    chords = [
        [50, 57, 60, 64, 65],  # Dm9
        [46, 53, 57, 62, 65],  # Bbmaj7
        [43, 50, 53, 57, 58],  # Gm9
        [45, 52, 55, 62, 64],  # A7sus4
        [50, 57, 60, 64, 69],  # Dm9 open
        [41, 48, 52, 57, 60],  # Fmaj7
        [48, 55, 60, 62, 67],  # Csus2
        [45, 52, 57, 62, 64],  # Asus4 warm nocturnal resolve
    ]
    roots = [38, 34, 31, 33, 38, 29, 36, 33]

    # 1. Lush warm Juno minor-9th pads (deeply low-passed <= 1450 Hz)
    for i, ch in enumerate(chords):
        st = int(round(i * 4 * beat * SR))
        pad = synth_juno_pad(ch, 4.4 * beat, SR, cutoff_lo=420.0, cutoff_hi=1450.0, detune_cents=9.5)
        add_circular(buf, st, pad, gain=0.50)

    # 2. Slow deep warm sine-sub bass groove
    for i, r in enumerate(roots):
        b0 = i * 4
        for off, dur_b, g in [(0.0, 1.8, 0.56), (2.0, 1.2, 0.42), (3.25, 0.75, 0.36)]:
            st = int(round((b0 + off) * beat * SR))
            add_circular(buf, st, synth_warm_sub_bass(r, dur_b * beat, SR, warmth=0.16, cutoff=185.0), pan=0.0, gain=g)

    # 3. Gentle echoing Rhodes electric piano arpeggio motif (spacious 8th-note ripples)
    arp_patterns = [
        [62, 65, 69, 72, 69, 65, 64, 69],  # Dm9
        [58, 62, 65, 69, 65, 62, 65, 69],  # Bbmaj7
        [55, 58, 62, 65, 62, 58, 62, 65],  # Gm9
        [57, 62, 64, 67, 64, 62, 64, 67],  # A7sus4
        [62, 65, 69, 74, 72, 69, 65, 64],  # Dm9
        [53, 57, 60, 64, 60, 57, 60, 64],  # Fmaj7
        [60, 62, 67, 72, 67, 62, 64, 67],  # Csus2
        [57, 62, 64, 69, 64, 62, 60, 62],  # Asus4
    ]
    for bar in range(8):
        pat = arp_patterns[bar]
        for s in range(8):
            if s in (3, 7) and bar % 2 == 1:
                continue  # Leave breathing space
            st = int(round((bar * 4 + s * 0.5) * beat * SR))
            pan = -0.45 + 0.90 * (s / 7.0)
            vel = 0.28 + 0.06 * math.sin(s * 0.8)
            ep = synth_rhodes_ep(pat[s], 1.25 * beat, SR, vel=vel, warmth_hz=1750.0)
            add_circular(buf, st, ep, pan=pan, gain=0.44)

    # 4. Lonely Blade Runner / Replaced nocturnal Rhodes lead melody
    melody = [
        (0.5, 74, 2.4, 0.42, -0.20),
        (3.0, 72, 1.6, 0.34, 0.18),
        (4.5, 69, 3.0, 0.44, -0.14),
        (8.5, 70, 2.0, 0.38, 0.22),
        (10.5, 69, 1.8, 0.34, -0.18),
        (12.5, 67, 2.8, 0.40, 0.12),
        (16.5, 77, 2.2, 0.42, -0.22),
        (19.0, 76, 1.6, 0.36, 0.20),
        (20.5, 72, 2.8, 0.40, -0.15),
        (24.5, 74, 2.0, 0.38, 0.18),
        (26.5, 72, 1.6, 0.34, -0.12),
        (28.5, 69, 3.2, 0.42, 0.06),
    ]
    for b_pos, m_note, dur_b, vel, pan in melody:
        st = int(round(b_pos * beat * SR))
        tone = synth_rhodes_ep(m_note, dur_b * beat, SR, vel=vel, warmth_hz=1950.0)
        add_circular(buf, st, tone, pan=pan, gain=0.62)

    # 5. Soft muffled distant heartbeat pulse on bar downbeats
    kick = synth_warm_kick(SR, 0.34, 98.0, 40.0, drive=1.10, lpf_hz=220.0)
    for bar in range(8):
        add_circular(buf, int(round((bar * 4 + 0.0) * beat * SR)), kick, pan=0.0, gain=0.28)
        add_circular(buf, int(round((bar * 4 + 2.5) * beat * SR)), kick, pan=0.0, gain=0.16)

    buf = circular_stereo_delay(buf, SR, beat * 0.75, beat * 1.5, feedback=0.36, mix=0.22, high_hz=1900.0)
    buf = circular_freeverb(buf, SR, room_size=0.86, damping=0.48, wet=0.34, damp_hz=2400.0)
    return buf


def build_ost_district07_slums() -> np.ndarray:
    """
    2. Gritty Street-Noir Lo-Fi Groove.
    90 BPM, 12 bars = 48 beats = 32.00s exact seamless loop in F minor.
    Tight warm lo-fi downtempo beat (soft punchy muted kick + brushed rim/hat, NO harsh snare),
    deep rolling muted bassline, smoky dark Rhodes/pad chords with subtle warm vinyl texture.
    """
    bpm = 90.0
    beat = 60.0 / bpm
    total_beats = 48
    n = int(round(total_beats * beat * SR))
    buf = np.zeros((n, 2), dtype=np.float64)

    # 12-bar smoky F minor lo-fi progression (3 x 4-bar phrases)
    chords = [
        [53, 56, 60, 63, 67],  # Fm9
        [49, 53, 56, 60, 63],  # Dbmaj9
        [46, 53, 56, 60, 61],  # Bbm9
        [48, 53, 55, 58, 63],  # C7sus4
        [53, 56, 60, 63, 67],  # Fm9
        [51, 55, 58, 62, 65],  # Eb6/9
        [49, 53, 56, 60, 65],  # Dbmaj7
        [48, 52, 55, 58, 63],  # C7#9 dark resolve
        [53, 56, 60, 63, 67],  # Fm9
        [49, 53, 56, 60, 63],  # Dbmaj9
        [46, 53, 56, 60, 65],  # Bbm9
        [48, 53, 55, 58, 62],  # C9sus4 -> Fm9
    ]
    roots = [41, 37, 34, 36, 41, 39, 37, 36, 41, 37, 34, 36]

    # 1. Smoky dark urban pad glue (heavily warmed <= 1200 Hz)
    for i, ch in enumerate(chords):
        st = int(round(i * 4 * beat * SR))
        pad = synth_juno_pad(ch, 4.15 * beat, SR, cutoff_lo=340.0, cutoff_hi=1200.0, attack_frac=0.22, detune_cents=10.0)
        add_circular(buf, st, pad, gain=0.38)

    # 2. Smoky rolled dark Rhodes chord stabs (offbeat lo-fi comping)
    for bar, ch in enumerate(chords):
        b0 = bar * 4
        for off, dur_b, vel in [(0.0, 2.2, 0.34), (2.5, 1.3, 0.24)]:
            for ni, note in enumerate(ch[:4]):
                st = int(round((b0 + off + ni * 0.03) * beat * SR))
                pan = -0.35 + 0.70 * (ni / 3.0)
                add_circular(buf, st, synth_rhodes_ep(note, dur_b * beat, SR, vel=vel, warmth_hz=1500.0), pan=pan, gain=0.34)

    # 3. Deep rolling muted F minor bassline
    bass_groove = [
        (0.0, 0.85, 0, 0.62),
        (1.0, 0.65, 0, 0.44),
        (1.75, 0.55, 3, 0.44),
        (2.5, 0.80, 0, 0.56),
        (3.5, 0.50, -2, 0.46),
    ]
    for bar, r in enumerate(roots):
        for off, dur_b, semi, g in bass_groove:
            st = int(round((bar * 4 + off) * beat * SR))
            add_circular(buf, st, synth_warm_sub_bass(r + semi, dur_b * beat, SR, warmth=0.26, cutoff=245.0), pan=0.0, gain=g)

    # 4. Tight warm lo-fi downtempo drums (muted kick + brushed wooden rim + silky swing hats)
    kick = synth_warm_kick(SR, 0.28, 122.0, 42.0, drive=1.32, lpf_hz=360.0)
    rim = synth_brushed_rim_snare(SR, 0.16, seed=707, lofi=True)
    hat_c = synth_soft_hat(SR, 0.055, seed=708, open_hat=False)
    hat_o = synth_soft_hat(SR, 0.13, seed=709, open_hat=True)

    for bar in range(12):
        b0 = bar * 4
        for off, g in [(0.0, 0.58), (0.75, 0.24), (2.25, 0.46), (2.75, 0.28)]:
            add_circular(buf, int(round((b0 + off) * beat * SR)), kick, pan=0.0, gain=g)
        for off, g in [(1.0, 0.34), (3.0, 0.40)]:
            add_circular(buf, int(round((b0 + off) * beat * SR)), rim, pan=-0.08, gain=g)
        # Swung muted hats
        for s in range(8):
            swing = 0.055 if (s % 2 == 1) else 0.0
            st = int(round((b0 + s * 0.5 + swing) * beat * SR))
            if s == 7 and (bar % 2 == 1):
                add_circular(buf, st, hat_o, pan=0.24, gain=0.14)
            else:
                add_circular(buf, st, hat_c, pan=0.18 if s % 2 else -0.14, gain=0.14 if s % 2 == 0 else 0.08)

    # 5. Late-night smoky Rhodes street-noir motif (enters in phrase 2 & 3)
    riff = [
        (16.5, 72, 1.2, 0.38, -0.26), (18.0, 75, 1.0, 0.36, 0.22), (19.5, 72, 1.4, 0.34, -0.18),
        (21.5, 70, 1.4, 0.36, 0.25), (23.25, 68, 1.2, 0.34, -0.20),
        (25.0, 67, 1.8, 0.38, 0.16), (28.5, 65, 2.0, 0.36, -0.14),
        (32.5, 77, 1.1, 0.40, 0.26), (34.0, 75, 1.0, 0.36, -0.22), (35.5, 72, 1.6, 0.36, 0.18),
        (38.0, 70, 1.6, 0.36, -0.20), (41.0, 68, 1.8, 0.38, 0.22), (44.5, 67, 2.4, 0.36, -0.10),
    ]
    for b_pos, note, dur_b, vel, pan in riff:
        st = int(round(b_pos * beat * SR))
        add_circular(buf, st, synth_rhodes_ep(note, dur_b * beat, SR, vel=vel, warmth_hz=1750.0), pan=pan, gain=0.58)

    # 6. Subtle warm vinyl/urban room-tone glue (heavily filtered < 1800 Hz, super soft)
    warm_l = periodic_noise(n, SR, 120.0, 1650.0, tilt=-1.1, seed=711) * 0.014
    warm_r = periodic_noise(n, SR, 120.0, 1650.0, tilt=-1.1, seed=712) * 0.014
    buf[:, 0] += warm_l
    buf[:, 1] += warm_r

    buf = circular_stereo_delay(buf, SR, beat * 0.5, beat * 0.75, feedback=0.28, mix=0.15, high_hz=1650.0)
    buf = circular_freeverb(buf, SR, room_size=0.76, damping=0.54, wet=0.22, damp_hz=2100.0)
    return buf


def build_ost_spire_scifi() -> np.ndarray:
    """
    3. Atmospheric High-Tech Sci-Fi (Syndicate Spire).
    60 BPM, 8 bars = 32 beats = 32.00s exact seamless loop in C minor / C Phrygian.
    Deep spacious sub-harmonic drone, delicate glass-like soft marimba/bell pulses
    bathed in long cathedral Freeverb, subtle sweeping warm filter pads — eerie, cinematic.
    """
    bpm = 60.0
    beat = 60.0 / bpm
    total_beats = 32
    dur = total_beats * beat
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    buf = np.zeros((n, 2), dtype=np.float64)

    # 1. Deep spacious C sub-harmonic drone (65.406 Hz snapped to exact integer cycle over 32s!)
    # 65.40625 Hz * 32s = 2093 exact cycles -> mathematically seamless loop!
    f_c2 = 2093.0 / dur  # ~65.406 Hz (C2)
    f_c1 = f_c2 * 0.5    # ~32.703 Hz (C1) — exact half-integer? Use 1046/32 = 32.6875 Hz for exact integer!
    f_c1 = 1046.0 / dur
    f_g2 = 3136.0 / dur  # ~98.00 Hz (G2 fifth harmonic)
    lfo1 = 0.78 + 0.22 * np.sin(2.0 * np.pi * t / dur * 2.0)
    lfo2 = 0.80 + 0.20 * np.sin(2.0 * np.pi * t / dur * 3.0 + 1.1)
    drone_l = (0.52 * np.sin(2.0 * np.pi * f_c1 * t) + 0.42 * np.sin(2.0 * np.pi * f_c2 * t) + 0.14 * np.sin(2.0 * np.pi * f_g2 * t)) * lfo1
    drone_r = (0.52 * np.sin(2.0 * np.pi * f_c1 * t + 0.25) + 0.42 * np.sin(2.0 * np.pi * f_c2 * t + 0.4) + 0.14 * np.sin(2.0 * np.pi * f_g2 * t + 0.6)) * lfo2
    buf[:, 0] += drone_l * 0.30
    buf[:, 1] += drone_r * 0.30

    # 2. Sweeping warm C minor / Phrygian cinematic pads (4 slow 8-beat chords, <= 1550 Hz)
    chords = [
        [48, 55, 58, 62, 63],  # Cm9
        [49, 56, 60, 65, 67],  # Dbmaj7#11 (Phrygian tension)
        [46, 53, 56, 60, 63],  # Bbm9
        [48, 55, 60, 62, 67],  # Cm(add9)
    ]
    roots = [36, 37, 34, 36]
    for i, ch in enumerate(chords):
        st = int(round(i * 8 * beat * SR))
        pad = synth_juno_pad(ch, 8.4 * beat, SR, cutoff_lo=360.0, cutoff_hi=1520.0, attack_frac=0.38, release_frac=0.34, detune_cents=7.5)
        add_circular(buf, st, pad, gain=0.46)
        # Warm sub-bass pulse on phrase entry
        add_circular(buf, st, synth_warm_sub_bass(roots[i], 3.5 * beat, SR, warmth=0.14, cutoff=165.0), pan=0.0, gain=0.40)

    # 3. Delicate glass-like soft marimba/bell pulses bathed in cathedral reverb
    # C Phrygian motif (C, Db, Eb, F, G, Ab, Bb) kept in warm sweet register (C4..G5)
    marimba_events = [
        (0.5, 67, -0.45, 0.38), (1.5, 72, 0.35, 0.32), (2.5, 70, -0.25, 0.28), (4.0, 63, 0.45, 0.34),
        (5.5, 67, -0.35, 0.30), (6.5, 75, 0.25, 0.28),
        (8.5, 68, 0.42, 0.36), (10.0, 73, -0.38, 0.32), (11.5, 72, 0.20, 0.30), (13.0, 65, -0.45, 0.34),
        (14.5, 68, 0.35, 0.28),
        (16.5, 70, -0.42, 0.36), (18.0, 75, 0.40, 0.32), (19.5, 72, -0.22, 0.28), (21.0, 65, 0.38, 0.34),
        (22.5, 70, -0.35, 0.30),
        (24.5, 72, 0.35, 0.38), (26.0, 74, -0.35, 0.32), (27.5, 75, 0.42, 0.30), (29.0, 70, -0.25, 0.32),
        (30.5, 67, 0.15, 0.34),
    ]
    for b_pos, note, pan, vel in marimba_events:
        st = int(round(b_pos * beat * SR))
        add_circular(buf, st, synth_spire_marimba(note, 2.4 * beat, SR, vel=vel), pan=pan, gain=0.58)

    # 4. Subtle deep rhythmic reactor sonar pulse (very soft, warm)
    pulse_kick = synth_warm_kick(SR, 0.42, 82.0, 36.0, drive=1.08, lpf_hz=170.0)
    for bar in range(8):
        add_circular(buf, int(round(bar * 4 * beat * SR)), pulse_kick, pan=0.0, gain=0.22)

    buf = circular_stereo_delay(buf, SR, beat * 0.75, beat * 1.25, feedback=0.42, mix=0.28, high_hz=2000.0)
    buf = circular_freeverb(buf, SR, room_size=0.90, damping=0.42, wet=0.42, damp_hz=2400.0)
    return buf


def build_ost_eden_sanctuary() -> np.ndarray:
    """
    4. Japanese Anime Sky-City / Ghibli-Inspired Serenity (Cloudhaven Sanctuary).
    60 BPM, 8 bars = 32 beats = 32.00s exact seamless loop in Japanese Pentatonic
    D Yo scale (D, E, G, A, B) with an evocative D Hirajoshi (D, Eb, G, A, Bb) bridge phrase!
    Features:
    - Karplus-Strong plucked Koto / acoustic harp cascading arpeggios
    - Warm mellow felt-piano chords (open Japanese quartal / sus2 voicings)
    - Soft breathy Shakuhachi-like filtered flute lyrical melody
    - Airy sunlit warm string pad + lush stereo cathedral Freeverb
    """
    bpm = 60.0
    beat = 60.0 / bpm
    total_beats = 32
    n = int(round(total_beats * beat * SR))
    buf = np.zeros((n, 2), dtype=np.float64)

    # 8-bar Japanese sky-city harmonic progression (D Yo -> Hirajoshi bridge -> luminous D Yo resolve)
    # D=50/62, E=52/64, G=55/67, A=57/69, B=59/71  |  Hirajoshi color: Eb=63, Bb=58/70
    pad_chords = [
        [50, 57, 62, 64, 69],  # Bar 1: Dsus2 (D, A, D, E, A)
        [55, 62, 64, 67, 71],  # Bar 2: Gmaj6/9 pentatonic (G, D, E, G, B)
        [52, 59, 62, 64, 69],  # Bar 3: Em11 (E, B, D, E, A)
        [57, 62, 64, 69, 71],  # Bar 4: A6sus4 (A, D, E, A, B)
        [59, 62, 66, 69, 71],  # Bar 5: Bm7 open sky lift -> actually pure Yo: [59, 62, 64, 69, 71]
        [55, 58, 62, 67, 69],  # Bar 6: Gm(add9) Hirajoshi poignant color (G, Bb, D, G, A)
        [50, 57, 62, 63, 69],  # Bar 7: D Hirajoshi suspension (D, A, D, Eb, A) -> bittersweet Ghibli sigh
        [57, 62, 64, 67, 69],  # Bar 8: A7sus4 pentatonic open resolve back to Dsus2
    ]
    # Pure D Yo voicing for bar 5 (no F#, strictly D-E-G-A-B)
    pad_chords[4] = [59, 62, 64, 69, 71]
    roots = [38, 43, 40, 45, 47, 43, 38, 45]

    # 1. Airy sunlit warm string pad (deeply smooth <= 1700 Hz)
    for i, ch in enumerate(pad_chords):
        st = int(round(i * 4 * beat * SR))
        pad = synth_juno_pad(ch, 4.5 * beat, SR, cutoff_lo=460.0, cutoff_hi=1700.0, attack_frac=0.40, release_frac=0.35, detune_cents=7.0)
        add_circular(buf, st, pad, gain=0.44)

    # 2. Gentle warm bass pedal foundation (open 5th warmth)
    for i, r in enumerate(roots):
        st = int(round(i * 4 * beat * SR))
        add_circular(buf, st, synth_warm_sub_bass(r, 3.8 * beat, SR, warmth=0.10, cutoff=150.0), pan=0.0, gain=0.34)

    # 3. Warm mellow felt-piano chords (gently rolled open Japanese voicings)
    for i, ch in enumerate(pad_chords):
        b0 = i * 4
        for ni, note in enumerate(ch):
            st = int(round((b0 + ni * 0.065) * beat * SR))
            pan = -0.36 + 0.72 * (ni / max(1, len(ch) - 1))
            add_circular(buf, st, synth_felt_piano(note, 3.8 * beat, SR, vel=0.38, seed=800 + i * 10 + ni), pan=pan, gain=0.50)
        # Soft echoing high-register fifth on beat 2.5
        for ni, note in enumerate([ch[-2] + 12, ch[-1] + 12]):
            st2 = int(round((b0 + 2.5 + ni * 0.08) * beat * SR))
            add_circular(buf, st2, synth_felt_piano(note, 1.8 * beat, SR, vel=0.22, seed=900 + i * 10 + ni), pan=0.22 - 0.30 * ni, gain=0.38)

    # 4. Karplus-Strong Plucked Koto / Acoustic Harp cascading Japanese Pentatonic arpeggios!
    koto_bars = [
        [62, 64, 67, 69, 74, 76, 74, 69],  # Bar 1: D Yo (D, E, G, A, D5, E5, D5, A)
        [67, 69, 71, 74, 76, 79, 76, 74],  # Bar 2: G Yo (G, A, B, D5, E5, G5, E5, D5)
        [64, 67, 69, 71, 74, 76, 74, 71],  # Bar 3: E Yo
        [69, 71, 74, 76, 79, 76, 74, 69],  # Bar 4: A Yo
        [71, 74, 76, 79, 81, 79, 76, 74],  # Bar 5: High sky bloom (B, D, E, G, A5)
        [67, 69, 70, 74, 79, 74, 70, 69],  # Bar 6: D Hirajoshi color (G, A, Bb, D5, G5)
        [62, 63, 67, 69, 74, 75, 74, 69],  # Bar 7: D Hirajoshi (D, Eb, G, A, D5, Eb5)
        [64, 67, 69, 71, 74, 71, 69, 64],  # Bar 8: Serene D Yo cadence
    ]
    for bar in range(8):
        notes = koto_bars[bar]
        for s in range(8):
            st = int(round((bar * 4 + s * 0.5) * beat * SR))
            pan = -0.58 + 1.16 * (s / 7.0)
            vel = 0.34 + 0.08 * math.sin(s * 0.85)
            koto = synth_koto_karplus(
                notes[s],
                1.85 * beat,
                SR,
                vel=vel,
                brightness=0.52,
                decay_factor=0.9968,
                seed=1400 + bar * 20 + s,
            )
            add_circular(buf, st, koto, pan=pan, gain=0.46)

    # 5. Soft Breathy Shakuhachi Flute singing a lyrical Ghibli-inspired pentatonic melody!
    # Format: (beat_pos, midi_note, dur_beats, vel, pan, glide_semi)
    flute_melody = [
        (0.5, 74, 1.5, 0.50, 0.14, -2.0),   # D5 (glide up from C/B)
        (2.0, 76, 1.0, 0.46, 0.10, -2.0),   # E5
        (3.0, 79, 2.2, 0.54, -0.06, -2.0),  # G5 soaring across bar 2
        (5.5, 76, 1.0, 0.44, -0.14, 1.5),   # E5
        (6.5, 74, 1.5, 0.46, -0.08, 1.0),   # D5
        (8.5, 71, 1.8, 0.48, 0.12, -2.0),   # B4
        (10.5, 69, 1.5, 0.44, 0.06, 1.0),   # A4
        (12.5, 74, 2.8, 0.50, -0.05, -2.0), # D5 peaceful breath
        # Second half: soaring sky-city crest & Hirajoshi nostalgia
        (16.5, 79, 1.5, 0.52, -0.12, -2.0), # G5
        (18.0, 81, 1.6, 0.54, 0.08, -2.0),  # A5 luminous sky peak
        (20.0, 79, 1.5, 0.48, 0.15, 1.5),   # G5
        (21.5, 74, 2.0, 0.46, -0.10, 2.0),  # D5 (over Hirajoshi Gm(add9))
        (24.0, 75, 1.6, 0.46, 0.12, -1.0),  # Eb5 bittersweet Hirajoshi sigh
        (25.6, 74, 1.8, 0.48, 0.04, 1.0),   # D5
        (28.0, 71, 1.4, 0.44, -0.12, 1.5),  # B4
        (29.5, 69, 2.3, 0.46, 0.0, 1.0),    # A4 serene resolve into loop start D5
    ]
    for idx, (b_pos, note, dur_b, vel, pan, glide) in enumerate(flute_melody):
        st = int(round(b_pos * beat * SR))
        fl = synth_shakuhachi_flute(note, dur_b * beat, SR, vel=vel, glide_semitones=glide, seed=1800 + idx)
        add_circular(buf, st, fl, pan=pan, gain=0.58)

    buf = circular_stereo_delay(buf, SR, beat * 0.75, beat * 1.5, feedback=0.30, mix=0.18, high_hz=2300.0)
    buf = circular_freeverb(buf, SR, room_size=0.88, damping=0.44, wet=0.38, damp_hz=2600.0)
    return buf


def build_ost_boss_combat() -> np.ndarray:
    """
    5. Punchy Cyber-Action Boss Theme.
    128 BPM, 12 bars = 48 beats = 22.50s exact seamless loop in E minor.
    Tight driving 128 BPM filtered bass ostinato, crisp layered electronic kick/snare/percussion,
    warm cinematic brass-pad swells and urgent tension arps — energetic without ear fatigue.
    """
    bpm = 128.0
    beat = 60.0 / bpm
    total_beats = 48
    n = int(round(total_beats * beat * SR))
    buf = np.zeros((n, 2), dtype=np.float64)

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

    # 1. Tight driving 128 BPM 8th-note warm filtered bass ostinato
    for bar, r in enumerate(roots):
        for s in range(8):
            b_pos = bar * 4 + s * 0.5
            octave = 12 if (s in (3, 7)) else 0
            vel = 0.62 if (s % 2 == 0) else 0.46
            st = int(round(b_pos * beat * SR))
            add_circular(buf, st, synth_warm_sub_bass(r + octave, 0.46 * beat, SR, warmth=0.38, cutoff=340.0), pan=0.0, gain=vel)

    # 2. Crisp warm electronic percussion (punchy kick, clean warm snare, silky hats)
    kick = synth_warm_kick(SR, 0.25, 145.0, 45.0, drive=1.48, lpf_hz=440.0)
    snare = synth_brushed_rim_snare(SR, 0.19, seed=909, lofi=False)
    hat_c = synth_soft_hat(SR, 0.050, seed=910, open_hat=False)
    hat_o = synth_soft_hat(SR, 0.11, seed=911, open_hat=True)

    for bar in range(12):
        b0 = bar * 4
        for off, g in [(0.0, 0.66), (1.0, 0.50), (2.0, 0.64), (2.75, 0.36), (3.0, 0.52)]:
            add_circular(buf, int(round((b0 + off) * beat * SR)), kick, pan=0.0, gain=g)
        for off, g in [(1.0, 0.48), (3.0, 0.54)]:
            add_circular(buf, int(round((b0 + off) * beat * SR)), snare, pan=-0.05, gain=g)
        if bar in (3, 7, 11):
            for off, g in [(3.5, 0.38), (3.75, 0.44)]:
                add_circular(buf, int(round((b0 + off) * beat * SR)), snare, pan=0.08, gain=g)
        for s in range(8):
            st = int(round((b0 + s * 0.5) * beat * SR))
            if s % 4 == 2:
                add_circular(buf, st, hat_o, pan=0.22, gain=0.14)
            else:
                add_circular(buf, st, hat_c, pan=-0.16 if s % 2 else 0.16, gain=0.13)

    # 3. Warm cinematic brass-pad swells
    for bar, ch in enumerate(brass_chords):
        b0 = bar * 4
        add_circular(buf, int(round(b0 * beat * SR)), synth_warm_brass_swell(ch, 1.8 * beat, SR, vel=0.46, cutoff_hi=1950.0), gain=0.52)
        if bar % 2 == 1:
            add_circular(buf, int(round((b0 + 2.0) * beat * SR)), synth_warm_brass_swell(ch, 1.5 * beat, SR, vel=0.42, cutoff_hi=2100.0), gain=0.46)

    # 4. Urgent tension analog synth arpeggio (warm low-passed, zero shrill pierce)
    arp_seq = [64, 67, 71, 67, 66, 67, 64, 62,  64, 67, 72, 71, 67, 66, 62, 59]
    for bar in range(12):
        intensity = 0.28 if bar < 4 else 0.38
        for s in range(8):
            note = arp_seq[(bar * 8 + s) % len(arp_seq)]
            st = int(round((bar * 4 + s * 0.5) * beat * SR))
            pan = -0.34 if s % 2 == 0 else 0.34
            add_circular(buf, st, synth_analog_arp_pluck(note, 0.44 * beat, SR, vel=intensity, cutoff=1850.0), pan=pan, gain=0.52)

    # 5. Dark warm pad foundation
    for i in range(0, 12, 2):
        st = int(round(i * 4 * beat * SR))
        pad = synth_juno_pad(brass_chords[i], 8.0 * beat, SR, cutoff_lo=380.0, cutoff_hi=1350.0, attack_frac=0.18, detune_cents=8.5)
        add_circular(buf, st, pad, gain=0.28)

    buf = circular_stereo_delay(buf, SR, beat * 0.5, beat * 0.75, feedback=0.24, mix=0.13, high_hz=1900.0)
    buf = circular_freeverb(buf, SR, room_size=0.74, damping=0.52, wet=0.20, damp_hz=2300.0)
    return buf


# ==============================================================================
# PART 3A: 4 SILKY ENVIRONMENTAL AMBIENCE LOOPS (44.1kHz STEREO, 16.0s)
# ==============================================================================

def build_amb_city_rain() -> np.ndarray:
    """Warm soft distant rain wash (band-limited pink/brown noise + gentle soft droplets, ZERO static hiss)."""
    dur = 16.0
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(1001)

    # Warm silky pink/brown rain wash (heavily rolled off above 2400 Hz -> zero white-noise hiss!)
    rain_l = periodic_noise(n, SR, 160.0, 2300.0, tilt=-0.90, seed=1002)
    rain_r = periodic_noise(n, SR, 160.0, 2300.0, tilt=-0.90, seed=1003)
    swell_l = 0.86 + 0.14 * np.sin(2.0 * np.pi * t / dur * 2.0)
    swell_r = 0.86 + 0.14 * np.sin(2.0 * np.pi * t / dur * 2.0 + 1.2)

    # Distant muffled urban low-frequency room warmth
    city_l = periodic_noise(n, SR, 38.0, 180.0, tilt=-1.15, seed=1004) * 0.45
    city_r = periodic_noise(n, SR, 38.0, 180.0, tilt=-1.15, seed=1005) * 0.45

    buf = np.stack([
        rain_l * 0.36 * swell_l + city_l,
        rain_r * 0.36 * swell_r + city_r,
    ], axis=1)

    # Gentle soft muffled raindrop micro-transients on distant puddles/awnings
    for _ in range(130):
        st = int(rng.integers(0, n))
        d_len = int(SR * rng.uniform(0.016, 0.036))
        td = np.arange(d_len, dtype=np.float64) / SR
        f_drop = rng.uniform(620.0, 1550.0)
        drop = np.sin(2.0 * np.pi * f_drop * td) * np.exp(-td * 115.0)
        add_circular(buf, st, drop, pan=float(rng.uniform(-0.85, 0.85)), gain=float(rng.uniform(0.02, 0.065)))

    return buf


def build_amb_underground_hum() -> np.ndarray:
    """Subtle warm deep ventilation room-tone (very soft, soothing, zero harshness)."""
    dur = 16.0
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    room_l = periodic_noise(n, SR, 32.0, 210.0, tilt=-1.25, seed=1101) * 0.46
    room_r = periodic_noise(n, SR, 32.0, 210.0, tilt=-1.25, seed=1102) * 0.46

    # Gentle warm 56 Hz / 112 Hz deep ventilation hum (exact integer cycles over 16s!)
    mod = 0.88 + 0.12 * np.sin(2.0 * np.pi * t / dur * 2.0)
    hum_l = (0.24 * np.sin(2.0 * np.pi * 56.0 * t) + 0.09 * np.sin(2.0 * np.pi * 112.0 * t + 0.25)) * mod
    hum_r = (0.24 * np.sin(2.0 * np.pi * 56.0 * t + 0.15) + 0.09 * np.sin(2.0 * np.pi * 112.0 * t)) * mod

    duct_l = periodic_noise(n, SR, 120.0, 420.0, tilt=-1.0, seed=1103) * 0.12
    duct_r = periodic_noise(n, SR, 120.0, 420.0, tilt=-1.0, seed=1104) * 0.12

    return np.stack([room_l + hum_l + duct_l, room_r + hum_r + duct_r], axis=1)


def build_amb_spire_facility() -> np.ndarray:
    """Smooth pressurized clean-room airflow + soft deep reactor pulse (ZERO high-pitched whine!)."""
    dur = 16.0
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Smooth pressurized clean-room air circulation (softly capped <= 1150 Hz)
    vent_l = periodic_noise(n, SR, 90.0, 1150.0, tilt=-1.05, seed=1201) * 0.30
    vent_r = periodic_noise(n, SR, 90.0, 1150.0, tilt=-1.05, seed=1202) * 0.30
    cycle = 0.88 + 0.12 * np.sin(2.0 * np.pi * t / dur * 2.0)

    # Soft deep Lazarus reactor pulse (48 Hz & 96 Hz — exact integer cycles over 16s!)
    pulse = 0.82 + 0.18 * np.sin(2.0 * np.pi * t / dur * 4.0)
    reactor_l = (0.34 * np.sin(2.0 * np.pi * 48.0 * t) + 0.12 * np.sin(2.0 * np.pi * 96.0 * t)) * pulse
    reactor_r = (0.34 * np.sin(2.0 * np.pi * 48.0 * t + 0.2) + 0.12 * np.sin(2.0 * np.pi * 96.0 * t + 0.35)) * pulse

    return np.stack([
        vent_l * cycle + reactor_l,
        vent_r * cycle + reactor_r,
    ], axis=1)


def build_amb_eden_nature() -> np.ndarray:
    """
    Gentle sunlit high-altitude meadow breeze + soft silky distant waterfall wash.
    ZERO synthetic wind-chimes, ZERO bells, ZERO pings! Heavily low-passed & silky smooth.
    """
    dur = 16.0
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Soft undulating sky-city mountain breeze (silky pink/brown noise, <= 1450 Hz)
    breeze_l = periodic_noise(n, SR, 130.0, 1450.0, tilt=-0.95, seed=1302)
    breeze_r = periodic_noise(n, SR, 130.0, 1450.0, tilt=-0.95, seed=1303)
    sw_l = 0.68 + 0.32 * np.sin(2.0 * np.pi * t / dur * 2.0)
    sw_r = 0.68 + 0.32 * np.sin(2.0 * np.pi * t / dur * 2.0 + 1.5)

    # Gentle distant sunlit waterfall wash (warm low-passed <= 2100 Hz, zero static fizz)
    water_l = periodic_noise(n, SR, 240.0, 2100.0, tilt=-0.85, seed=1304) * 0.26
    water_r = periodic_noise(n, SR, 240.0, 2100.0, tilt=-0.85, seed=1305) * 0.26

    # Ultra-soft warm atmospheric horizon air bed
    air_l = periodic_noise(n, SR, 55.0, 220.0, tilt=-1.1, seed=1307) * 0.18
    air_r = periodic_noise(n, SR, 55.0, 220.0, tilt=-1.1, seed=1308) * 0.18

    buf = np.stack([
        breeze_l * 0.32 * sw_l + water_l + air_l,
        breeze_r * 0.32 * sw_r + water_r + air_r,
    ], axis=1)
    return buf


# ==============================================================================
# PART 3B: 9 SUBTLE, SOFT REALISTIC FOLEY FOOTSTEPS (65-100ms, ZERO HARSHNESS!)
# ==============================================================================

def build_step_wet(variant: int) -> np.ndarray:
    """
    Soft damp sneaker step on wet city asphalt (82-96ms).
    Subtle muted heel contact + silky low-passed damp brush — ZERO booming thump, ZERO chirp!
    """
    rng = np.random.default_rng(2000 + variant * 17)
    dur = 0.082 + (variant - 1) * 0.007  # 82ms, 89ms, 96ms
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Soft muted rubber-sole touch (145-190 Hz, rapid damping — NO booming sub!)
    f_heel = 148.0 + variant * 14.0
    heel = np.sin(2.0 * np.pi * f_heel * t) * np.exp(-t * 68.0) * 0.28

    # Subtle low-passed damp pavement micro-brush (420-2000 Hz)
    noise = rng.standard_normal(n)
    damp_brush = fft_bandpass(noise, SR, 420.0 + variant * 45.0, 1950.0, order=2.4)
    env_b = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.35 * np.exp(-t * 24.0)

    sig = heel + damp_brush * env_b * 0.52
    return fft_filter(sig, SR, low_hz=110.0, high_hz=2100.0, order=2.4)


def build_step_metal(variant: int) -> np.ndarray:
    """
    Soft rubber-boot step on heavy damped industrial deck (72-88ms).
    Muted dull rubber sole tap + heavily damped low deck knock — ZERO ringing tin/scrape!
    """
    rng = np.random.default_rng(2100 + variant * 19)
    dur = 0.072 + (variant - 1) * 0.008  # 72ms, 80ms, 88ms
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Muted dull heavy-plate thump (no sub boom, no bright ringing!)
    f_deck = 165.0 + variant * 12.0
    deck = np.sin(2.0 * np.pi * f_deck * t) * np.exp(-t * 62.0) * 0.34
    # Brief heavily damped matte tap (340-480 Hz, dies in 18ms)
    knock = np.sin(2.0 * np.pi * (340.0 + variant * 32.0) * t) * np.exp(-t * 95.0) * 0.16
    # Soft rubber tread scuff (band-limited 380-1450 Hz)
    scuff = fft_bandpass(rng.standard_normal(n), SR, 380.0, 1450.0, order=2.4) * np.exp(-t * 46.0) * 0.42

    sig = deck + knock + scuff
    return fft_filter(sig, SR, low_hz=115.0, high_hz=1750.0, order=2.6)


def build_step_nature(variant: int) -> np.ndarray:
    """
    Ultra-soft cushioned step on mossy stone / meadow grass (76-96ms).
    Gentle muted earth contact + velvety low-passed grass brush — whisper-soft!
    """
    rng = np.random.default_rng(2200 + variant * 23)
    dur = 0.076 + (variant - 1) * 0.010  # 76ms, 86ms, 96ms
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR

    # Whisper-soft muted earth touch (125-155 Hz)
    earth = np.sin(2.0 * np.pi * (125.0 + variant * 11.0) * t) * np.exp(-t * 64.0) * 0.24
    # Velvety low-passed grass/moss rustle (300-1650 Hz)
    brush = fft_bandpass(rng.standard_normal(n), SR, 300.0, 1650.0, order=2.4)
    b_env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.4 * np.exp(-t * 18.0)

    sig = earth + brush * b_env * 0.56
    return fft_filter(sig, SR, low_hz=100.0, high_hz=1850.0, order=2.4)


# ==============================================================================
# PART 3C: 21 CRISP, WARM COMBAT, WORLD, SETPIECE & UI SFX (44.1kHz)
# ==============================================================================

def build_melee_swing() -> np.ndarray:
    """Crisp air-cutting mono-blade / baton whoosh."""
    rng = np.random.default_rng(3001)
    dur = 0.21
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    low_band = fft_bandpass(noise, SR, 240.0, 1300.0)
    hi_band = fft_bandpass(noise, SR, 1300.0, 4200.0)
    env_main = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.6
    whistle = np.sin(2.0 * np.pi * (640.0 - 310.0 * (t / dur)) * t) * env_main * 0.14
    return low_band * env_main * (0.4 + 0.6 * (t / dur)) * 0.72 + hi_band * env_main * np.exp(-t * 12.0) * 0.48 + whistle


def build_melee_hit(heavy: bool = False) -> np.ndarray:
    """Meaty kinetic combat impact (sub-punch + armor crunch + crisp snap)."""
    rng = np.random.default_rng(3010 if not heavy else 3011)
    dur = 0.27 if heavy else 0.20
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f_start = 160.0 if heavy else 190.0
    f_end = 42.0 if heavy else 56.0
    freq = f_end + (f_start - f_end) * np.exp(-t * 36.0)
    sub = np.sin(2.0 * np.pi * np.cumsum(freq) / SR) * np.exp(-t * (11.0 if heavy else 15.0))
    noise = rng.standard_normal(n)
    crunch = fft_bandpass(noise, SR, 320.0, 2900.0) * np.exp(-t * (24.0 if heavy else 32.0)) * 0.76
    snap = fft_bandpass(noise, SR, 1800.0, 5200.0) * np.exp(-t * 72.0) * 0.36
    ring = (np.sin(2.0 * np.pi * 580.0 * t) * np.exp(-t * 22.0) * 0.18) if heavy else 0.0
    return np.tanh((sub * 1.15 + crunch + snap + ring) * 1.35)


def build_telegraph_gold() -> np.ndarray:
    """Warm crystalline harmonic ring for GOLD parryable wind-up."""
    dur = 0.32
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f1, f2, f3 = 880.0, 1318.51, 1760.0
    sig = (
        0.58 * np.sin(2.0 * np.pi * f1 * t) * np.exp(-t * 9.0)
        + 0.34 * np.sin(2.0 * np.pi * f2 * t) * np.exp(-t * 11.5)
        + 0.18 * np.sin(2.0 * np.pi * f3 * t) * np.exp(-t * 16.0)
    )
    atk = max(1, int(SR * 0.004))
    sig[:atk] *= np.linspace(0.0, 1.0, atk)
    return sig


def build_telegraph_red() -> np.ndarray:
    """Ominous low warning dual-pulse alarm for RED unblockable wind-up."""
    dur = 0.40
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    p1 = np.exp(-((t - 0.085) / 0.055) ** 2)
    p2 = np.exp(-((t - 0.250) / 0.068) ** 2)
    env = np.clip(p1 + 1.08 * p2, 0.0, 1.2)
    f_a, f_b = 155.56, 220.00
    tone = (
        0.65 * np.sin(2.0 * np.pi * f_a * t)
        + 0.32 * np.sin(2.0 * np.pi * f_a * 2.0 * t)
        + 0.44 * np.sin(2.0 * np.pi * f_b * t)
        + 0.20 * np.sin(2.0 * np.pi * f_b * 2.0 * t)
    )
    return fft_filter(np.tanh(tone * 1.40) * env, SR, low_hz=70.0, high_hz=1250.0, order=2.0)


def build_parry_clang() -> np.ndarray:
    """High-impact Counter-Parry Clang: resonant forged steel ring + sub-bass punch."""
    rng = np.random.default_rng(3050)
    dur = 0.54
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f_sub = 48.0 + 138.0 * np.exp(-t * 38.0)
    sub = np.sin(2.0 * np.pi * np.cumsum(f_sub) / SR) * np.exp(-t * 8.5) * 0.95
    steel_freqs = [587.3, 880.0, 1345.0, 2093.0, 2890.0]
    steel_l = np.zeros(n, dtype=np.float64)
    steel_r = np.zeros(n, dtype=np.float64)
    for idx, sf in enumerate(steel_freqs):
        decay = 4.4 + idx * 2.1
        amp = 0.42 / (1.0 + idx * 0.48)
        steel_l += amp * np.sin(2.0 * np.pi * sf * t) * np.exp(-t * decay)
        steel_r += amp * np.sin(2.0 * np.pi * (sf * 1.006) * t + 0.4) * np.exp(-t * decay)
    spark = fft_bandpass(rng.standard_normal(n), SR, 1600.0, 5600.0) * np.exp(-t * 58.0) * 0.48
    return np.tanh(np.stack([sub + steel_l + spark, sub + steel_r + spark * 0.92], axis=1) * 1.22)


def build_dive_dodge() -> np.ndarray:
    """Sleek action dive-dodge whoosh."""
    rng = np.random.default_rng(3060)
    dur = 0.28
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    rush_lo = fft_bandpass(noise, SR, 160.0, 880.0)
    rush_hi = fft_bandpass(noise, SR, 880.0, 2900.0)
    env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 1.35 * np.exp(-t * 3.5)
    f_air = 210.0 - 105.0 * (t / dur)
    air_tone = np.sin(2.0 * np.pi * np.cumsum(f_air) / SR) * env * 0.34
    return rush_lo * env * 0.72 + rush_hi * env * np.exp(-t * 7.5) * 0.48 + air_tone


def build_gun_fire() -> np.ndarray:
    """Punchy suppressed cyber-sidearm shot (warm tight crack + recoil thump + bolt click)."""
    rng = np.random.default_rng(3070)
    dur = 0.28
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    crack = fft_bandpass(noise, SR, 850.0, 5200.0) * np.exp(-t * 40.0) * 0.85
    body_n = fft_bandpass(noise, SR, 130.0, 880.0) * np.exp(-t * 18.0) * 0.65
    f_thump = 52.0 + 185.0 * np.exp(-t * 48.0)
    thump = np.sin(2.0 * np.pi * np.cumsum(f_thump) / SR) * np.exp(-t * 15.0) * 0.90
    zip_sig = np.sin(2.0 * np.pi * (1400.0 * np.exp(-t * 28.0) + 300.0) * t) * np.exp(-t * 24.0) * 0.22
    slide = fft_bandpass(rng.standard_normal(n), SR, 1800.0, 4800.0) * np.exp(-((t - 0.06) / 0.008) ** 2) * 0.26
    return np.tanh((crack + body_n + thump + zip_sig + slide) * 1.40)


def build_enemy_stagger() -> np.ndarray:
    """Kinetic enemy stagger / guard-break burst."""
    rng = np.random.default_rng(3080)
    dur = 0.36
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f_drop = 62.0 + 175.0 * np.exp(-t * 14.0)
    drop = np.sin(2.0 * np.pi * np.cumsum(f_drop) / SR) * np.exp(-t * 7.5) * 0.82
    shatter = fft_bandpass(rng.standard_normal(n), SR, 620.0, 3400.0) * np.exp(-t * 18.0) * 0.50
    ring = (np.sin(2.0 * np.pi * 440.0 * t) + 0.45 * np.sin(2.0 * np.pi * 659.25 * t)) * np.exp(-t * 10.5) * 0.26
    return np.tanh((drop + shatter + ring) * 1.22)


def build_boss_defeat() -> np.ndarray:
    """Dramatic cinematic boss defeat sub-bass drop + warm resonant power-down."""
    rng = np.random.default_rng(3090)
    dur = 1.65
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f_sub = 28.0 + 82.0 * np.exp(-t * 2.4)
    sub = np.sin(2.0 * np.pi * np.cumsum(f_sub) / SR) * np.exp(-t * 1.6) * 0.95
    blast = fft_bandpass(rng.standard_normal(n), SR, 85.0, 1950.0) * np.exp(-t * 4.5) * 0.62
    f_down = 390.0 * np.exp(-t * 1.7) + 55.0
    down_l = np.sin(2.0 * np.pi * np.cumsum(f_down) / SR) * np.exp(-t * 1.8) * 0.30
    down_r = np.sin(2.0 * np.pi * np.cumsum(f_down * 1.008) / SR + 0.3) * np.exp(-t * 1.8) * 0.30
    gong = (
        0.24 * np.sin(2.0 * np.pi * 146.8 * t) * np.exp(-t * 1.9)
        + 0.18 * np.sin(2.0 * np.pi * 220.0 * t) * np.exp(-t * 2.3)
        + 0.12 * np.sin(2.0 * np.pi * 311.1 * t) * np.exp(-t * 3.0)
    )
    return np.tanh(np.stack([sub + blast + down_l + gong, sub + blast * 0.95 + down_r + gong], axis=1) * 1.22)


def build_player_hurt() -> np.ndarray:
    """Visceral low impact thud when player takes damage."""
    rng = np.random.default_rng(3095)
    dur = 0.24
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f = 48.0 + 112.0 * np.exp(-t * 28.0)
    thud = np.sin(2.0 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14.0) * 0.90
    grit = fft_bandpass(rng.standard_normal(n), SR, 220.0, 1650.0) * np.exp(-t * 28.0) * 0.52
    return np.tanh((thud + grit) * 1.32)


def build_metro_passby() -> np.ndarray:
    """Subtle low steel-rail rumble + warm Doppler whoosh for passing 4-car elevated Metro train."""
    rng = np.random.default_rng(4001)
    dur = 2.8
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    u = (t - dur * 0.5) / (dur * 0.28)
    doppler_env = np.exp(-0.5 * u * u)
    pan_curve = np.clip((t / dur) * 2.0 - 1.0, -1.0, 1.0)
    ang = (pan_curve + 1.0) * (np.pi * 0.25)
    noise = rng.standard_normal(n)
    rumble = fft_bandpass(noise, SR, 40.0, 240.0) * 0.85
    whoosh = fft_bandpass(noise, SR, 240.0, 1250.0) * 0.44
    f_rail = 96.0 - 16.0 * np.tanh(u * 1.2)
    rail_hum = np.sin(2.0 * np.pi * np.cumsum(f_rail) / SR) * 0.30
    clacks = np.zeros(n, dtype=np.float64)
    for ct in [0.65, 0.82, 1.25, 1.42, 1.85, 2.02]:
        clacks += np.exp(-((t - ct) / 0.018) ** 2) * 0.34
    clack_sig = fft_bandpass(rng.standard_normal(n), SR, 160.0, 780.0) * clacks
    mono = (rumble + whoosh + rail_hum + clack_sig) * doppler_env
    return np.stack([mono * np.cos(ang), mono * np.sin(ang)], axis=1)


def build_blast_gate_open() -> np.ndarray:
    """Heavy pneumatic hydraulic steam hiss + armored door slide + latch clunk."""
    rng = np.random.default_rng(4010)
    dur = 1.25
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    clunk_env = np.exp(-((t - 0.04) / 0.028) ** 2)
    clunk = (np.sin(2.0 * np.pi * 88.0 * t) + 0.5 * np.sin(2.0 * np.pi * 245.0 * t)) * clunk_env * 0.90
    steam_n = fft_bandpass(rng.standard_normal(n), SR, 1100.0, 4600.0)
    steam_env = np.clip((t - 0.04) / 0.04, 0.0, 1.0) * np.exp(-np.maximum(0.0, t - 0.08) * 4.5)
    steam = steam_n * steam_env * 0.48
    slide_n = fft_bandpass(rng.standard_normal(n), SR, 65.0, 400.0)
    slide_env = np.sin(np.pi * np.clip((t - 0.08) / 0.98, 0.0, 1.0)) ** 1.1
    servo = (0.32 * np.sin(2.0 * np.pi * (95.0 + 35.0 * (t / dur)) * t) + 0.14 * np.sin(2.0 * np.pi * 190.0 * t)) * slide_env
    slide = (slide_n * 0.72 + servo) * slide_env
    stop_env = np.exp(-((t - 1.02) / 0.04) ** 2)
    stop_thud = np.sin(2.0 * np.pi * 64.0 * t) * stop_env * 0.72
    mono = clunk + steam + slide + stop_thud
    return np.tanh(np.stack([mono, mono * 0.96 + steam * 0.08], axis=1) * 1.15)


def build_hack_pulse() -> np.ndarray:
    """Sleek warm cyber-deck neural lock-in pulse on [Q] Hack."""
    dur = 0.34
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    notes = [(0.00, 440.0, 0.07), (0.055, 587.33, 0.07), (0.11, 880.0, 0.14), (0.14, 1174.66, 0.16)]
    sig = np.zeros(n, dtype=np.float64)
    for start, freq, length in notes:
        mask = t >= start
        dt = np.maximum(0.0, t - start)
        env = np.where(mask, np.exp(-dt * (5.5 / length)) * np.minimum(1.0, dt * 160.0), 0.0)
        fm = np.sin(2.0 * np.pi * freq * 2.0 * dt) * 0.22 * np.exp(-dt * 28.0)
        sig += (0.58 * np.sin(2.0 * np.pi * freq * dt + fm) + 0.14 * np.sin(2.0 * np.pi * freq * 2.0 * dt)) * env
    sub = np.sin(2.0 * np.pi * 110.0 * t) * np.exp(-t * 14.0) * 0.25
    return fft_filter(sig + sub, SR, low_hz=80.0, high_hz=3800.0, order=2.0)


def build_ui_click() -> np.ndarray:
    """Subtle warm tactile click for UI navigation."""
    rng = np.random.default_rng(4020)
    dur = 0.050
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    tone = np.sin(2.0 * np.pi * 680.0 * t) * np.exp(-t * 105.0) * 0.62
    harm = np.sin(2.0 * np.pi * 1360.0 * t) * np.exp(-t * 155.0) * 0.20
    tap = fft_bandpass(rng.standard_normal(n), SR, 900.0, 2800.0) * np.exp(-t * 185.0) * 0.30
    return tone + harm + tap


def build_ui_chime() -> np.ndarray:
    """Soft warm futuristic confirm chime for PDA/Metro/Pause UI."""
    dur = 0.22
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    n1 = np.sin(2.0 * np.pi * 523.25 * t) * np.exp(-t * 15.0) * 0.45
    dt2 = np.maximum(0.0, t - 0.05)
    n2 = np.where(t >= 0.05, np.sin(2.0 * np.pi * 783.99 * dt2) * np.exp(-dt2 * 14.0) * np.minimum(1.0, dt2 * 200.0), 0.0) * 0.55
    shimmer = np.where(t >= 0.05, np.sin(2.0 * np.pi * 1567.98 * dt2) * np.exp(-dt2 * 26.0), 0.0) * 0.12
    return fft_filter(n1 + n2 + shimmer, SR, low_hz=120.0, high_hz=3200.0, order=2.0)


def build_craft_build() -> np.ndarray:
    """Safehouse workbench crafting clank + warm power-up confirm."""
    rng = np.random.default_rng(4030)
    dur = 0.56
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    clank = (
        0.50 * np.sin(2.0 * np.pi * 460.0 * t) * np.exp(-t * 18.0)
        + 0.32 * np.sin(2.0 * np.pi * 880.0 * t) * np.exp(-t * 25.0)
        + fft_bandpass(rng.standard_normal(n), SR, 800.0, 3600.0) * np.exp(-t * 48.0) * 0.38
    )
    dt = np.maximum(0.0, t - 0.14)
    pw = np.where(
        t >= 0.14,
        (
            0.38 * np.sin(2.0 * np.pi * 329.63 * dt)
            + 0.32 * np.sin(2.0 * np.pi * 493.88 * dt)
            + 0.22 * np.sin(2.0 * np.pi * 659.25 * dt)
        ) * np.minimum(1.0, dt * 35.0) * np.exp(-dt * 4.8),
        0.0,
    )
    return clank + pw


def build_med_stim() -> np.ndarray:
    """Pressurized Med-Stim auto-injector hiss + warm restorative chord."""
    rng = np.random.default_rng(4040)
    dur = 0.52
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    click = np.sin(2.0 * np.pi * 1050.0 * t) * np.exp(-t * 130.0) * 0.32
    hiss = fft_bandpass(rng.standard_normal(n), SR, 1400.0, 4600.0) * np.clip(t / 0.015, 0.0, 1.0) * np.exp(-t * 12.0) * 0.48
    dt = np.maximum(0.0, t - 0.10)
    heal = np.where(
        t >= 0.10,
        (
            0.38 * np.sin(2.0 * np.pi * 523.25 * dt) * np.exp(-dt * 6.5)
            + 0.32 * np.sin(2.0 * np.pi * 659.25 * dt) * np.exp(-dt * 5.8)
            + 0.24 * np.sin(2.0 * np.pi * 783.99 * dt) * np.exp(-dt * 5.2)
        ) * np.minimum(1.0, dt * 45.0),
        0.0,
    )
    return click + hiss + heal


def build_metro_chime() -> np.ndarray:
    """Warm Metro fast-travel arrival chime + soft pneumatic brake sigh."""
    rng = np.random.default_rng(4050)
    dur = 0.82
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    sigh = fft_bandpass(rng.standard_normal(n), SR, 120.0, 1800.0) * np.sin(np.pi * np.clip(t / 0.55, 0.0, 1.0)) * 0.24
    rumble = np.sin(2.0 * np.pi * 62.0 * t) * np.exp(-t * 3.8) * 0.34
    chime = np.zeros(n, dtype=np.float64)
    for start, f in [(0.06, 523.25), (0.20, 659.25), (0.34, 783.99)]:
        dt = np.maximum(0.0, t - start)
        env = np.where(t >= start, np.minimum(1.0, dt * 110.0) * np.exp(-dt * 5.5), 0.0)
        chime += (0.52 * np.sin(2.0 * np.pi * f * dt) + 0.14 * np.sin(2.0 * np.pi * f * 2.0 * dt)) * env
    return np.stack([sigh + rumble + chime, sigh * 0.9 + rumble + chime * 0.96], axis=1)


def build_eden_chime() -> np.ndarray:
    """
    Warm Japanese Pentatonic (D Yo) Koto + Felt-Piano chord shimmer for EXPLICIT
    Cloudhaven Memory Plinth & Resonance Altar activations (warm, never shrill).
    """
    dur = 1.45
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    buf = np.zeros((n, 2), dtype=np.float64)
    # Cascading warm D Yo pentatonic koto notes (D4, E4, G4, A4, D5, E5)
    notes = [(0.00, 62, -0.45), (0.07, 64, -0.25), (0.14, 67, -0.05), (0.21, 69, 0.15), (0.28, 74, 0.35), (0.36, 76, 0.45)]
    for idx, (start, midi_n, pan) in enumerate(notes):
        st = int(round(start * SR))
        rem = max(0.25, dur - start)
        k = synth_koto_karplus(midi_n, rem, SR, vel=0.58, brightness=0.45, seed=4100 + idx)
        ang = (pan + 1.0) * (np.pi * 0.25)
        end = min(n, st + k.shape[0])
        m = end - st
        buf[st:end, 0] += k[:m] * math.cos(ang)
        buf[st:end, 1] += k[:m] * math.sin(ang)
    warm = (0.22 * np.sin(2.0 * np.pi * 146.83 * t) + 0.16 * np.sin(2.0 * np.pi * 220.0 * t)) * np.sin(np.pi * np.clip(t / dur, 0.0, 1.0))
    buf[:, 0] += warm
    buf[:, 1] += warm
    return fft_filter(buf, SR, low_hz=90.0, high_hz=2800.0, order=2.0)


def build_loot_pickup() -> np.ndarray:
    """Crisp warm loot pickup confirm."""
    dur = 0.20
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    c1 = np.sin(2.0 * np.pi * 783.99 * t) * np.exp(-t * 19.0) * 0.44
    dt2 = np.maximum(0.0, t - 0.045)
    c2 = np.where(t >= 0.045, (0.56 * np.sin(2.0 * np.pi * 1174.66 * dt2) + 0.14 * np.sin(2.0 * np.pi * 2349.32 * dt2)) * np.exp(-dt2 * 16.0) * np.minimum(1.0, dt2 * 200.0), 0.0)
    return fft_filter(c1 + c2, SR, low_hz=150.0, high_hz=3600.0, order=2.0)


# ==============================================================================
# MAIN STUDIO GENERATOR PIPELINE
# ==============================================================================

def main() -> None:
    print("=== SECTOR ZERO Phase 9C Studio Audio Remaster Pipeline (44.1kHz) ===")

    music_specs = [
        ("ost_sector04_noir.wav", build_ost_sector04_noir, -14.5, 0.86, 6800.0),
        ("ost_district07_slums.wav", build_ost_district07_slums, -14.2, 0.86, 6400.0),
        ("ost_spire_scifi.wav", build_ost_spire_scifi, -15.0, 0.84, 6200.0),
        ("ost_eden_sanctuary.wav", build_ost_eden_sanctuary, -14.8, 0.85, 6800.0),
        ("ost_boss_combat.wav", build_ost_boss_combat, -13.5, 0.88, 7200.0),
    ]
    for fname, fn, rms_db, pk, lpf in music_specs:
        sig = fn()
        peak, out_rms_db, seam = master_and_save_wav(
            MUSIC_DIR / fname,
            sig,
            SR,
            target_rms_db=rms_db,
            max_peak=pk,
            is_loop=True,
            master_lpf_hz=lpf,
            high_shelf_hz=3500.0,
            high_shelf_db=-2.5,
            sat_drive=1.10,
        )
        print(f"  [MUSIC]    {fname:<28} dur={sig.shape[0]/SR:5.2f}s  peak={peak:.3f}  rms={out_rms_db:6.1f}dB  seam={seam:.5f}")

    amb_specs = [
        ("amb_city_rain.wav", build_amb_city_rain, -20.5, 0.65, 3000.0),
        ("amb_underground_hum.wav", build_amb_underground_hum, -22.0, 0.60, 1200.0),
        ("amb_spire_facility.wav", build_amb_spire_facility, -21.5, 0.62, 1600.0),
        ("amb_eden_nature.wav", build_amb_eden_nature, -21.0, 0.64, 2600.0),
    ]
    for fname, fn, rms_db, pk, lpf in amb_specs:
        sig = fn()
        peak, out_rms_db, seam = master_and_save_wav(
            AMB_DIR / fname,
            sig,
            SR,
            target_rms_db=rms_db,
            max_peak=pk,
            is_loop=True,
            master_lpf_hz=lpf,
            sat_drive=1.04,
        )
        print(f"  [AMBIENCE] {fname:<28} dur={sig.shape[0]/SR:5.2f}s  peak={peak:.3f}  rms={out_rms_db:6.1f}dB  seam={seam:.5f}")

    # Soft subtle Foley footsteps (65-100ms, low peak <= 0.46, warm heavily low-passed)
    step_specs = [
        ("sfx_step_wet_1.wav", lambda: build_step_wet(1), 0.45, 2200.0),
        ("sfx_step_wet_2.wav", lambda: build_step_wet(2), 0.45, 2200.0),
        ("sfx_step_wet_3.wav", lambda: build_step_wet(3), 0.45, 2200.0),
        ("sfx_step_metal_1.wav", lambda: build_step_metal(1), 0.44, 1800.0),
        ("sfx_step_metal_2.wav", lambda: build_step_metal(2), 0.44, 1800.0),
        ("sfx_step_metal_3.wav", lambda: build_step_metal(3), 0.44, 1800.0),
        ("sfx_step_nature_1.wav", lambda: build_step_nature(1), 0.42, 1900.0),
        ("sfx_step_nature_2.wav", lambda: build_step_nature(2), 0.42, 1900.0),
        ("sfx_step_nature_3.wav", lambda: build_step_nature(3), 0.42, 1900.0),
    ]
    for fname, fn, pk, lpf in step_specs:
        sig = fn()
        peak, out_rms_db, _ = master_and_save_wav(
            SFX_DIR / fname,
            sig,
            SR,
            target_rms_db=None,
            max_peak=pk,
            is_loop=False,
            master_lpf_hz=lpf,
            master_hpf_hz=95.0,
            sat_drive=1.05,
        )
        print(f"  [STEP]     {fname:<28} dur={sig.shape[0]/SR*1000:5.1f}ms  peak={peak:.3f}  rms={out_rms_db:6.1f}dB")

    sfx_specs = [
        ("sfx_melee_swing.wav", build_melee_swing, 0.78, 5200.0),
        ("sfx_melee_hit.wav", lambda: build_melee_hit(False), 0.85, 5800.0),
        ("sfx_melee_hit_heavy.wav", lambda: build_melee_hit(True), 0.88, 5800.0),
        ("sfx_telegraph_gold.wav", build_telegraph_gold, 0.80, 4800.0),
        ("sfx_telegraph_red.wav", build_telegraph_red, 0.82, 2400.0),
        ("sfx_parry_clang.wav", build_parry_clang, 0.88, 6000.0),
        ("sfx_dive_dodge.wav", build_dive_dodge, 0.76, 4200.0),
        ("sfx_gun_fire.wav", build_gun_fire, 0.86, 5800.0),
        ("sfx_enemy_stagger.wav", build_enemy_stagger, 0.82, 4800.0),
        ("sfx_boss_defeat.wav", build_boss_defeat, 0.88, 4200.0),
        ("sfx_player_hurt.wav", build_player_hurt, 0.82, 3600.0),
        ("sfx_metro_passby.wav", build_metro_passby, 0.72, 2400.0),
        ("sfx_blast_gate_open.wav", build_blast_gate_open, 0.84, 5200.0),
        ("sfx_hack_pulse.wav", build_hack_pulse, 0.78, 4400.0),
        ("sfx_ui_click.wav", build_ui_click, 0.66, 3600.0),
        ("sfx_ui_chime.wav", build_ui_chime, 0.72, 3600.0),
        ("sfx_craft_build.wav", build_craft_build, 0.82, 4800.0),
        ("sfx_med_stim.wav", build_med_stim, 0.78, 5000.0),
        ("sfx_metro_chime.wav", build_metro_chime, 0.78, 3800.0),
        ("sfx_eden_chime.wav", build_eden_chime, 0.76, 3200.0),
        ("sfx_loot_pickup.wav", build_loot_pickup, 0.72, 4000.0),
    ]
    for fname, fn, pk, lpf in sfx_specs:
        sig = fn()
        peak, out_rms_db, _ = master_and_save_wav(
            SFX_DIR / fname,
            sig,
            SR,
            target_rms_db=None,
            max_peak=pk,
            is_loop=False,
            master_lpf_hz=lpf,
            sat_drive=1.10,
        )
        print(f"  [SFX]      {fname:<28} dur={sig.shape[0]/SR:5.2f}s  peak={peak:.3f}  rms={out_rms_db:6.1f}dB")

    print("=== Done generating all 39 Phase 9C studio 44.1kHz WAV assets! ===")


if __name__ == "__main__":
    main()
