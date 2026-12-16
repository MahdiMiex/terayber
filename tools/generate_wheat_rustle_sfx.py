#!/usr/bin/env python3
"""
Synthesizes a realistic, organic, seamlessly loopable tall-wheat & dry-grass
rustling SFX (44.1 kHz, 16-bit mono PCM) for SECTOR ZERO's Western Outskirts farmland.

Output (strictly ONE new file, zero edits to existing audio):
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


def biquad_lowpass(samples, cutoff_hz, q=0.707, sr=SAMPLE_RATE):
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


def generate_pink_noise(n, rng):
    # Paul Kellet 7-pole pink noise approximation (warm natural spectral slope)
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = [0.0] * n
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        pink = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362
        b6 = w * 0.115926
        out[i] = pink * 0.14
    return out


def main():
    rng = random.Random(20261216)
    # Generate extra tail for seamless equal-power crossfade looping
    fade_samples = int(SAMPLE_RATE * 0.35)
    total_n = NUM_SAMPLES + fade_samples

    pink_a = generate_pink_noise(total_n, rng)
    pink_b = generate_pink_noise(total_n, rng)
    white_c = [rng.uniform(-1.0, 1.0) for _ in range(total_n)]

    # Layer 1: Warm mid-body dry straw brushing (620 Hz .. 1800 Hz)
    body = biquad_bandpass(pink_a, 980.0, 0.85)
    # Layer 2: Soft upper dry wheat-stalk swish (1800 Hz .. 3600 Hz)
    swish = biquad_bandpass(pink_b, 2450.0, 1.10)
    # Layer 3: Delicate dry seed-head / leaf-tip crackle (3400 Hz, gentle Q)
    crisp = biquad_bandpass(white_c, 3450.0, 1.80)

    # Organic stride-like stalk-brush envelopes (integer cycles over NUM_SAMPLES for seamless loop)
    mixed = [0.0] * total_n
    for i in range(total_n):
        t_norm = (i % NUM_SAMPLES) / float(NUM_SAMPLES)
        # Multi-rate gentle swaying brush modulation (feels like legs brushing clusters of stalks)
        mod_body = (
            0.66
            + 0.22 * math.sin(2.0 * math.pi * 3.0 * t_norm + 0.3)
            + 0.12 * math.sin(2.0 * math.pi * 7.0 * t_norm + 1.4)
        )
        mod_swish = (
            0.55
            + 0.28 * math.sin(2.0 * math.pi * 5.0 * t_norm + 0.9)
            + 0.17 * math.sin(2.0 * math.pi * 11.0 * t_norm + 2.1)
        )
        # Subtle irregular dry seed-head rustle bursts
        burst = max(
            0.0,
            math.sin(2.0 * math.pi * 9.0 * t_norm + 0.4)
            * math.sin(2.0 * math.pi * 16.0 * t_norm + 1.7),
        )
        mod_crisp = 0.16 + 0.52 * (burst ** 1.6)

        mixed[i] = body[i] * 1.15 * mod_body + swish[i] * 0.72 * mod_swish + crisp[i] * 0.16 * mod_crisp

    # Warm rolloff above 5.2 kHz so it NEVER sounds harsh or white-noisy
    mixed = biquad_lowpass(mixed, 5100.0, 0.72)

    # Seamless equal-power loop crossfade over fade_samples
    looped = [0.0] * NUM_SAMPLES
    for i in range(NUM_SAMPLES):
        if i < fade_samples:
            alpha = i / float(fade_samples)
            w_head = math.sin(alpha * math.pi * 0.5)
            w_tail = math.cos(alpha * math.pi * 0.5)
            looped[i] = mixed[i] * w_head + mixed[NUM_SAMPLES + i] * w_tail
        else:
            looped[i] = mixed[i]

    # Remove DC offset & normalize cleanly to pleasant non-harsh headroom (~0.56 peak)
    mean_val = sum(looped) / float(NUM_SAMPLES)
    looped = [x - mean_val for x in looped]
    peak = max(abs(x) for x in looped) or 1.0
    gain = 0.56 / peak
    pcm = bytearray(NUM_SAMPLES * 2)
    for i, x in enumerate(looped):
        # Gentle tanh soft saturation for organic analog warmth
        v = math.tanh(x * gain * 1.15) / math.tanh(1.15)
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
