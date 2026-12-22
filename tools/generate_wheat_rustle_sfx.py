#!/usr/bin/env python3
"""
Synthesizes a subtle, crisp, realistic, seamlessly loopable dry-grass & tall-wheat
swish SFX (44.1 kHz, 16-bit mono PCM) for SECTOR ZERO's Western Outskirts farmland.

Design goals:
  - STRICT HIGH-PASS FILTER (> 2000 Hz, cascaded 4th-order Butterworth HPF):
    ZERO bass rumble, ZERO low-mid vacuum/wind-tunnel roar, ZERO metallic resonance!
  - Composed of hundreds of delicate overlapping Hann-windowed dry-straw brush
    micro-transients (18-62 ms each) across the natural crisp straw friction band
    (2.2 kHz - 8.5 kHz) so it sounds like real dry stalks brushing boots.
  - Conservatively normalized (~0.28 peak) so ambient music breathes cleanly.

Output (strictly ONE audio file, zero edits to any other audio):
    assets/audio/sfx/sfx_wheat_rustle.wav
"""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 44100
DURATION_SEC = 3.2
NUM_SAMPLES = int(SAMPLE_RATE * DURATION_SEC)
OUT_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets",
    "audio",
    "sfx",
    "sfx_wheat_rustle.wav",
)


def biquad_highpass(samples, cutoff_hz, q=0.7071, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * cutoff_hz / sr
    alpha = math.sin(w0) / (2.0 * q)
    cos_w0 = math.cos(w0)
    b0 = (1.0 + cos_w0) * 0.5
    b1 = -(1.0 + cos_w0)
    b2 = (1.0 + cos_w0) * 0.5
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    out = [0.0] * len(samples)
    x1 = x2 = y1 = y2 = 0.0
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def biquad_bandpass(samples, center_hz, q, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * center_hz / sr
    alpha = math.sin(w0) / (2.0 * q)
    cos_w0 = math.cos(w0)
    b0 = alpha
    b1 = 0.0
    b2 = -alpha
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    out = [0.0] * len(samples)
    x1 = x2 = y1 = y2 = 0.0
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def biquad_lowpass(samples, cutoff_hz, q=0.7071, sr=SAMPLE_RATE):
    w0 = 2.0 * math.pi * cutoff_hz / sr
    alpha = math.sin(w0) / (2.0 * q)
    cos_w0 = math.cos(w0)
    b0 = (1.0 - cos_w0) * 0.5
    b1 = 1.0 - cos_w0
    b2 = (1.0 - cos_w0) * 0.5
    a0 = 1.0 + alpha
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    out = [0.0] * len(samples)
    x1 = x2 = y1 = y2 = 0.0
    for i, x0 in enumerate(samples):
        y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        out[i] = y0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
    return out


def synthesize_micro_brush_layer(total_n, rng, grain_count, min_ms, max_ms):
    """
    Creates an airy, granular dry-straw friction envelope built from hundreds of
    overlapping Hann-windowed wispy micro-brushes (NEVER a steady roaring drone!).
    """
    buf = [0.0] * total_n
    for _ in range(grain_count):
        dur_samp = int(SAMPLE_RATE * rng.uniform(min_ms, max_ms) * 0.001)
        if dur_samp < 16:
            continue
        start = rng.randint(0, max(0, total_n - dur_samp - 1))
        amp = rng.uniform(0.18, 1.0) ** 1.35
        # Soft skewed straw-swish envelope (quick brush onset, gentle wispy tail)
        inv_d = 1.0 / float(dur_samp)
        for k in range(dur_samp):
            u = k * inv_d
            env = math.sin(math.pi * (u ** 0.72)) ** 1.6
            buf[start + k] += rng.uniform(-1.0, 1.0) * env * amp
    return buf


def main():
    rng = random.Random(20261217)
    fade_samples = int(SAMPLE_RATE * 0.36)
    warmup = int(SAMPLE_RATE * 0.12)
    total_n = NUM_SAMPLES + fade_samples + warmup

    # 1. Three delicate granular dry-straw friction layers (overlapping micro-transients)
    #    - Band A (2.6 - 4.2 kHz): soft dry grass/straw blade brushing
    #    - Band B (4.4 - 6.6 kHz): crisp dry stalk & husk friction swish
    #    - Band C (6.8 - 8.4 kHz): ultra-light dry seed-head whisker shimmer
    raw_a = synthesize_micro_brush_layer(total_n, rng, grain_count=520, min_ms=26.0, max_ms=64.0)
    raw_b = synthesize_micro_brush_layer(total_n, rng, grain_count=680, min_ms=16.0, max_ms=42.0)
    raw_c = synthesize_micro_brush_layer(total_n, rng, grain_count=460, min_ms=10.0, max_ms=28.0)

    # Gentle low-Q band shaping (Q <= 1.25 avoids ANY metallic ringing or whistle!)
    band_a = biquad_bandpass(raw_a, 3100.0, 0.95)
    band_b = biquad_bandpass(raw_b, 5150.0, 1.05)
    band_c = biquad_bandpass(raw_c, 7350.0, 1.20)

    # Soft wispy air-bed so tiny gaps between grains stay silky and natural
    air_white = [rng.uniform(-1.0, 1.0) for _ in range(total_n)]
    air_bed = biquad_bandpass(air_white, 4300.0, 0.75)

    # Organic gentle stride-sway modulation (integer cycles over NUM_SAMPLES for seamless looping)
    mixed = [0.0] * total_n
    for i in range(total_n):
        t_norm = ((i - warmup) % NUM_SAMPLES) / float(NUM_SAMPLES)
        sway_a = 0.62 + 0.26 * math.sin(2.0 * math.pi * 4.0 * t_norm + 0.4) + 0.12 * math.sin(2.0 * math.pi * 9.0 * t_norm + 1.3)
        sway_b = 0.56 + 0.30 * math.sin(2.0 * math.pi * 6.0 * t_norm + 1.1) + 0.14 * math.sin(2.0 * math.pi * 13.0 * t_norm + 2.2)
        sway_c = 0.45 + 0.35 * math.sin(2.0 * math.pi * 7.0 * t_norm + 0.7) + 0.20 * math.sin(2.0 * math.pi * 15.0 * t_norm + 1.9)
        mixed[i] = (
            band_a[i] * 0.78 * sway_a
            + band_b[i] * 0.92 * sway_b
            + band_c[i] * 0.42 * sway_c
            + air_bed[i] * 0.10 * sway_a
        )

    # STRICT 4th-order Butterworth High-Pass (> 2050 Hz) to guarantee ZERO bass/low-mid roar!
    # (< 400 Hz attenuated by > 50 dB relative to 2.5 - 7 kHz crisp straw band!)
    mixed = biquad_highpass(mixed, 2100.0, q=0.5412)
    mixed = biquad_highpass(mixed, 2100.0, q=1.3065)
    # Gentle silky high-frequency roll-off above 8.4 kHz so it never sounds shrill or digital
    mixed = biquad_lowpass(mixed, 8400.0, q=0.7071)

    # Discard filter warmup transient
    trimmed = mixed[warmup:]

    # Seamless equal-power loop crossfade over fade_samples
    looped = [0.0] * NUM_SAMPLES
    for i in range(NUM_SAMPLES):
        if i < fade_samples:
            alpha = i / float(fade_samples)
            w_head = math.sin(alpha * math.pi * 0.5)
            w_tail = math.cos(alpha * math.pi * 0.5)
            looped[i] = trimmed[i] * w_head + trimmed[NUM_SAMPLES + i] * w_tail
        else:
            looped[i] = trimmed[i]

    # Remove DC offset & normalize conservatively (~0.28 peak, clean linear headroom!)
    mean_val = sum(looped) / float(NUM_SAMPLES)
    looped = [x - mean_val for x in looped]
    peak = max(abs(x) for x in looped) or 1.0
    gain = 0.28 / peak
    pcm = bytearray(NUM_SAMPLES * 2)
    for i, x in enumerate(looped):
        v = max(-0.98, min(0.98, x * gain))
        s16 = max(-32767, min(32767, int(round(v * 32767.0))))
        struct.pack_into("<h", pcm, i * 2, s16)

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with wave.open(OUT_PATH, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))

    print(f"Generated {OUT_PATH}: {NUM_SAMPLES} samples ({DURATION_SEC:.2f}s @ {SAMPLE_RATE} Hz)")


if __name__ == "__main__":
    main()
