#!/usr/bin/env python3
"""
Deterministic Offline Industrial PBR Texture & Pixel-Art Sprite Generator
for SECTOR ZERO — Orbital Lab 04 Prologue ("scenes/prologue_lab.tscn").

Generates seamless 512x512 PBR texture sets (Albedo + Normal + Roughness/Metallic)
and crisp character/cryo sprites under assets/textures/prologue_lab/:
  1. prologue_bulkhead_{albedo,normal,rough,metal}.png
     Brushed anodized off-white/cool-grey modular titanium & ceramic bulkheads,
     recessed seam lines, corner rivets/bolts, subtle floor-trim grime/scuff
     streaks, recessed service hatch louvers, and crisp industrial stencils.
  2. prologue_titanium_trim_{albedo,normal,rough}.png
     Brushed anodized titanium structural framing for ribs, pilasters, frames,
     and crates (eliminates flat untextured boxes).
  3. prologue_grate_floor_{albedo,normal,rough,metal}.png
     Weathered dark gunmetal perforated industrial deck grating with subtle
     metallic edge wear, under-floor cabling hints, and realistic roughness
     contrast for specular overhead and crimson beacon highlights.
  4. prologue_blast_door_{albedo,normal,rough}.png
     Beveled heavy armored steel blast-door plating with hydraulic seam channels,
     recessed bolts, subtle metallic wear, and clean normal-mapped panel bevels.
  5. prologue_cryo_specimen_silhouette.png (192x384 RGBA)
     Anatomically proportioned, softly backlit suspended human silhouette for
     frosted cryo-pods LZ-01..LZ-05.
  6. director_orlov_idle.png & director_orlov_trigger.png (96x144 RGBA)
     Crisp pixel-art sprites of Director Orlov matching the game's pixel-art
     aesthetic and director_vex_portrait.png (tall commanding posture, tailored
     high-collar Syndicate coat with crimson lining, cybernetic crimson eye glint,
     idle stance + raised-arm neural purge trigger pose).

Uses NumPy + Python stdlib (zlib/struct) only (optional Pillow compatible) for
100% deterministic offline builds.
"""

from __future__ import annotations

import math
import struct
import time
import zlib
from pathlib import Path
from typing import List, Tuple

import numpy as np

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "textures" / "prologue_lab"
SIZE = 512


# ==============================================================================
# MATH, NOISE & LOSSLESS PNG WRITERS
# ==============================================================================

def clamp01(arr: np.ndarray) -> np.ndarray:
    return np.clip(arr, 0.0, 1.0)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def _png_chunk(ctype: bytes, data: bytes) -> bytes:
    return (
        struct.pack(">I", len(data))
        + ctype
        + data
        + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)
    )


def save_rgb_png(path: Path, rgb_u8: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w, _ = rgb_u8.shape
    stride = w * 3
    raw = bytearray(h * (stride + 1))
    flat = np.ascontiguousarray(rgb_u8, dtype=np.uint8).tobytes()
    for y in range(h):
        dst = y * (stride + 1)
        src = y * stride
        raw[dst] = 0
        raw[dst + 1:dst + 1 + stride] = flat[src:src + stride]
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + _png_chunk(b"IHDR", ihdr) + _png_chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + _png_chunk(b"IEND", b"")
    path.write_bytes(png)


def save_rgba_png(path: Path, rgba_u8: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w, _ = rgba_u8.shape
    stride = w * 4
    raw = bytearray(h * (stride + 1))
    flat = np.ascontiguousarray(rgba_u8, dtype=np.uint8).tobytes()
    for y in range(h):
        dst = y * (stride + 1)
        src = y * stride
        raw[dst] = 0
        raw[dst + 1:dst + 1 + stride] = flat[src:src + stride]
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + _png_chunk(b"IHDR", ihdr) + _png_chunk(b"IDAT", zlib.compress(bytes(raw), 7)) + _png_chunk(b"IEND", b"")
    path.write_bytes(png)


def save_gray_png(path: Path, gray_u8: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w = gray_u8.shape
    raw = bytearray(h * (w + 1))
    flat = np.ascontiguousarray(gray_u8, dtype=np.uint8).tobytes()
    for y in range(h):
        dst = y * (w + 1)
        src = y * w
        raw[dst] = 0
        raw[dst + 1:dst + 1 + w] = flat[src:src + w]
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + _png_chunk(b"IHDR", ihdr) + _png_chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + _png_chunk(b"IEND", b"")
    path.write_bytes(png)


def periodic_noise(size: int, period_x: int, period_y: int, seed: int) -> np.ndarray:
    """Seamless bilinear-smoothstep tileable 2D value noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((period_y, period_x), dtype=np.float32)

    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    fx = u * period_x
    fy = v * period_y
    x0 = np.floor(fx).astype(np.int32) % period_x
    y0 = np.floor(fy).astype(np.int32) % period_y
    x1 = (x0 + 1) % period_x
    y1 = (y0 + 1) % period_y
    tx = fx - np.floor(fx)
    ty = fy - np.floor(fy)
    ux = tx * tx * (3.0 - 2.0 * tx)
    uy = ty * ty * (3.0 - 2.0 * ty)

    p00 = grid[np.ix_(y0, x0)]
    p10 = grid[np.ix_(y0, x1)]
    p01 = grid[np.ix_(y1, x0)]
    p11 = grid[np.ix_(y1, x1)]
    top = p00 + (p10 - p00) * ux[None, :]
    bot = p01 + (p11 - p01) * ux[None, :]
    return top + (bot - top) * uy[:, None]


def periodic_fbm(size: int, base_px: int, base_py: int, octaves: int, seed: int) -> np.ndarray:
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    total = 0.0
    px, py = base_px, base_py
    for i in range(octaves):
        acc += periodic_noise(size, px, py, seed + i * 73) * amp
        total += amp
        amp *= 0.5
        px = min(size, px * 2)
        py = min(size, py * 2)
    return acc / max(total, 1e-6)


def height_to_normal_rgb(height: np.ndarray, strength: float = 3.2) -> np.ndarray:
    """Periodic Sobel heightmap -> OpenGL tangent-space normal RGB uint8."""
    h = height.astype(np.float32)
    tl = np.roll(np.roll(h, 1, axis=0), 1, axis=1)
    tc = np.roll(h, 1, axis=0)
    tr = np.roll(np.roll(h, 1, axis=0), -1, axis=1)
    ml = np.roll(h, 1, axis=1)
    mr = np.roll(h, -1, axis=1)
    bl = np.roll(np.roll(h, -1, axis=0), 1, axis=1)
    bc = np.roll(h, -1, axis=0)
    br = np.roll(np.roll(h, -1, axis=0), -1, axis=1)

    dx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
    dy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)

    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(h, dtype=np.float32)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len

    rgb = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    return np.round(clamp01(rgb) * 255.0).astype(np.uint8)


def to_rgb_u8(arr: np.ndarray) -> np.ndarray:
    return np.round(clamp01(arr) * 255.0).astype(np.uint8)


def to_gray_u8(arr: np.ndarray) -> np.ndarray:
    return np.round(clamp01(arr) * 255.0).astype(np.uint8)


# ==============================================================================
# 1. MODULAR TITANIUM / CERAMIC BULKHEADS (512x512 SEAMLESS)
# ==============================================================================

def generate_bulkhead_pbr() -> None:
    u = np.arange(SIZE, dtype=np.float32) / SIZE
    v = np.arange(SIZE, dtype=np.float32) / SIZE
    uu, vv = np.meshgrid(u, v)

    # Anisotropic horizontal brushed titanium micro-grain + subtle panel clouding
    brush = periodic_noise(SIZE, 8, 96, 101) * 0.55 + periodic_noise(SIZE, 16, 192, 102) * 0.45
    cloud = periodic_fbm(SIZE, 6, 6, 4, 103)
    grime_streak = periodic_noise(SIZE, 48, 6, 104) * 0.65 + periodic_noise(SIZE, 96, 12, 105) * 0.35

    # 2x2 primary modular wall panels with crisp recessed seams & chamfered bevels
    gx = (uu * 2.0) % 1.0
    gy = (vv * 2.0) % 1.0
    px_id = np.floor(uu * 2.0)
    py_id = np.floor(vv * 2.0)

    ex = np.minimum(gx, 1.0 - gx)
    ey = np.minimum(gy, 1.0 - gy)
    edge = np.minimum(ex, ey)

    # Primary panel seam & chamfered bevel
    seam_mask = 1.0 - smoothstep(0.010, 0.022, edge)
    bevel_ramp = smoothstep(0.016, 0.050, edge)
    bevel_hi = smoothstep(0.020, 0.036, edge) * (1.0 - smoothstep(0.036, 0.064, edge))

    # Secondary mid-panel horizontal expansion groove
    mid_groove = (1.0 - smoothstep(0.005, 0.012, np.abs(gy - 0.50))) * smoothstep(0.05, 0.08, ex)

    # Corner recessed socket rivets/bolts (4 per panel)
    rx = np.minimum(np.abs(gx - 0.078), np.abs(gx - 0.922))
    ry = np.minimum(np.abs(gy - 0.078), np.abs(gy - 0.922))
    rdist = np.sqrt(rx * rx + ry * ry)
    bolt_ring = (1.0 - smoothstep(0.016, 0.024, rdist)) * smoothstep(0.009, 0.015, rdist)
    bolt_core = 1.0 - smoothstep(0.008, 0.013, rdist)

    # Recessed service hatch & acoustic vent louvers inside bottom-right panel (px_id==1, py_id==1)
    in_hatch_panel = (px_id == 1) & (py_id == 1)
    hx = np.abs(gx - 0.50)
    hy = np.abs(gy - 0.54)
    hatch_box = in_hatch_panel & (hx < 0.30) & (hy < 0.25)
    hatch_border = in_hatch_panel & (
        ((np.abs(hx - 0.30) < 0.012) & (hy < 0.26))
        | ((np.abs(hy - 0.25) < 0.012) & (hx < 0.31))
    )
    # Keep horizontal expansion groove strictly outside the recessed service hatch
    mid_groove = mid_groove * np.where(hatch_box | hatch_border, 0.0, 1.0)
    louver_zone = in_hatch_panel & (hx < 0.23) & (gy > 0.36) & (gy < 0.68)
    louver_slat = np.where(louver_zone, np.sin((gy - 0.36) * 145.0) * 0.5 + 0.5, 0.0)
    louver_groove = np.where(louver_zone, 1.0 - smoothstep(0.28, 0.52, louver_slat), 0.0)

    # Crisp industrial micro-stencil stripe & registration ticks on upper-left panel (px_id==0, py_id==0)
    in_st_panel = (px_id == 0) & (py_id == 0)
    stencil_bar = in_st_panel & (gx > 0.14) & (gx < 0.48) & (gy > 0.15) & (gy < 0.185)
    stencil_ticks = in_st_panel & (gx > 0.14) & (gx < 0.52) & (gy > 0.205) & (gy < 0.232) & (((gx * 42.0) % 1.0) < 0.55)
    stencil_amber = in_st_panel & (gx > 0.52) & (gx < 0.62) & (gy > 0.15) & (gy < 0.185)

    # Subtle grime/scuff streaks concentrated near panel seams & bottom horizontal joint
    bottom_scuff = smoothstep(0.76, 0.98, gy) * (0.35 + 0.65 * grime_streak) * (1.0 - seam_mask)
    seam_grime = smoothstep(0.11, 0.018, edge) * (0.45 + 0.55 * cloud) * (1.0 - seam_mask)

    # Slight panel-to-panel tonal shift so modules read authentically fabricated
    panel_tone = np.where((px_id + py_id) % 2 == 0, 0.022, -0.024).astype(np.float32)

    # Compose Heightmap for crisp Normal map
    height = np.full((SIZE, SIZE), 0.72, dtype=np.float32)
    height = lerp(height, 0.80, bevel_ramp)
    height -= seam_mask * 0.58
    height -= mid_groove * 0.22
    height -= bolt_ring * 0.18
    height += bolt_core * 0.14
    height = np.where(hatch_box, height - 0.08, height)
    height = np.where(hatch_border, height - 0.34, height)
    height -= louver_groove * 0.26
    height += (brush - 0.5) * 0.032 + (cloud - 0.5) * 0.025

    # Albedo: cool off-white/titanium industrial plates (tuned so moody lighting reads crisp, never blown-out white)
    base_col = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    base_col[..., 0] = 0.66 + panel_tone + (brush - 0.5) * 0.048 + (cloud - 0.5) * 0.035
    base_col[..., 1] = 0.71 + panel_tone + (brush - 0.5) * 0.048 + (cloud - 0.5) * 0.035
    base_col[..., 2] = 0.76 + panel_tone + (brush - 0.5) * 0.045 + (cloud - 0.5) * 0.035

    # Hatch interior slightly darker anodized titanium-grey
    hatch_col = np.array([0.46, 0.52, 0.58], dtype=np.float32)
    base_col = np.where(hatch_box[..., None], lerp(base_col, hatch_col, 0.78), base_col)

    # Louver dark recesses
    louver_dark = np.array([0.12, 0.16, 0.20], dtype=np.float32)
    base_col = lerp(base_col, louver_dark, louver_groove[..., None] * 0.85)

    # Chamfer edge metallic catch highlight
    base_col += bevel_hi[..., None] * np.array([0.09, 0.10, 0.11], dtype=np.float32) * (1.0 - seam_mask[..., None])

    # Subtle oil/scuff streaks & seam grime
    grime_col = np.array([0.24, 0.28, 0.33], dtype=np.float32)
    base_col = lerp(base_col, grime_col, clamp01(bottom_scuff * 0.32 + seam_grime * 0.24)[..., None])

    # Industrial stencils (charcoal slate + muted amber security tick)
    st_dark = np.array([0.18, 0.23, 0.29], dtype=np.float32)
    st_amb = np.array([0.78, 0.52, 0.14], dtype=np.float32)
    base_col = np.where((stencil_bar | stencil_ticks)[..., None], lerp(base_col, st_dark, 0.82), base_col)
    base_col = np.where(stencil_amber[..., None], lerp(base_col, st_amb, 0.86), base_col)

    # Bolts & deep seams
    bolt_col = np.array([0.36, 0.42, 0.48], dtype=np.float32)
    seam_col = np.array([0.10, 0.13, 0.17], dtype=np.float32)
    base_col = lerp(base_col, seam_col, bolt_ring[..., None] * 0.72)
    base_col = lerp(base_col, bolt_col, bolt_core[..., None] * 0.85)
    base_col = lerp(base_col, seam_col, clamp01(seam_mask * 0.94 + mid_groove * 0.70 + hatch_border.astype(np.float32) * 0.88)[..., None])

    # Roughness & Metallic maps
    rough = 0.42 + (cloud - 0.5) * 0.11 + (brush - 0.5) * 0.06
    rough = np.where(hatch_box, rough - 0.10, rough)
    rough = lerp(rough, 0.24, bevel_hi * 0.75)
    rough = lerp(rough, 0.68, clamp01(bottom_scuff * 0.55 + seam_grime * 0.45))
    rough = lerp(rough, 0.82, clamp01(seam_mask + louver_groove * 0.85 + hatch_border.astype(np.float32)))
    rough = lerp(rough, 0.26, bolt_core)

    metal = np.full((SIZE, SIZE), 0.24, dtype=np.float32) + (brush - 0.5) * 0.08
    metal = np.where(hatch_box, 0.62, metal)
    metal = lerp(metal, 0.76, bevel_hi * 0.70)
    metal = lerp(metal, 0.86, bolt_core)
    metal = lerp(metal, 0.08, clamp01(seam_mask + bottom_scuff * 0.5 + louver_groove * 0.8))

    save_rgb_png(OUT_DIR / "prologue_bulkhead_albedo.png", to_rgb_u8(base_col))
    save_rgb_png(OUT_DIR / "prologue_bulkhead_normal.png", height_to_normal_rgb(height, 3.6))
    save_gray_png(OUT_DIR / "prologue_bulkhead_rough.png", to_gray_u8(rough))
    save_gray_png(OUT_DIR / "prologue_bulkhead_metal.png", to_gray_u8(metal))


# ==============================================================================
# 2. BRUSHED TITANIUM STRUCTURAL TRIM (512x512 SEAMLESS)
# ==============================================================================

def generate_titanium_trim_pbr() -> None:
    u = np.arange(SIZE, dtype=np.float32) / SIZE
    v = np.arange(SIZE, dtype=np.float32) / SIZE
    uu, vv = np.meshgrid(u, v)

    brush = periodic_noise(SIZE, 6, 128, 201) * 0.60 + periodic_noise(SIZE, 12, 256, 202) * 0.40
    wear = periodic_fbm(SIZE, 8, 8, 4, 203)

    gx = (uu * 4.0) % 1.0
    gy = (vv * 2.0) % 1.0
    ex = np.minimum(gx, 1.0 - gx)
    ey = np.minimum(gy, 1.0 - gy)
    edge = np.minimum(ex, ey)

    seam = 1.0 - smoothstep(0.012, 0.026, edge)
    bevel = smoothstep(0.022, 0.045, edge) * (1.0 - smoothstep(0.045, 0.085, edge))
    rib = smoothstep(0.20, 0.32, (vv * 16.0) % 1.0) * (1.0 - smoothstep(0.68, 0.80, (vv * 16.0) % 1.0))

    rx = np.minimum(np.abs(gx - 0.11), np.abs(gx - 0.89))
    ry = np.minimum(np.abs(gy - 0.10), np.abs(gy - 0.90))
    bolt = 1.0 - smoothstep(0.016, 0.026, np.sqrt(rx * rx + ry * ry))

    height = 0.65 - seam * 0.45 + bevel * 0.14 + rib * 0.06 - bolt * 0.12 + (brush - 0.5) * 0.04

    col = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    col[..., 0] = 0.44 + (brush - 0.5) * 0.07 + (wear - 0.5) * 0.05
    col[..., 1] = 0.49 + (brush - 0.5) * 0.07 + (wear - 0.5) * 0.05
    col[..., 2] = 0.55 + (brush - 0.5) * 0.07 + (wear - 0.5) * 0.05
    col += bevel[..., None] * 0.12 * (1.0 - seam[..., None])
    col -= rib[..., None] * 0.04
    col = lerp(col, np.array([0.14, 0.17, 0.21], dtype=np.float32), clamp01(seam * 0.92 + bolt * 0.45)[..., None])

    rough = 0.30 + (wear - 0.5) * 0.12 + (brush - 0.5) * 0.08 - bevel * 0.09 + seam * 0.48
    save_rgb_png(OUT_DIR / "prologue_titanium_trim_albedo.png", to_rgb_u8(col))
    save_rgb_png(OUT_DIR / "prologue_titanium_trim_normal.png", height_to_normal_rgb(height, 3.2))
    save_gray_png(OUT_DIR / "prologue_titanium_trim_rough.png", to_gray_u8(rough))


# ==============================================================================
# 3. WEATHERED INDUSTRIAL GRATE FLOOR (512x512 SEAMLESS)
# ==============================================================================

def generate_grate_floor_pbr() -> None:
    u = np.arange(SIZE, dtype=np.float32) / SIZE
    v = np.arange(SIZE, dtype=np.float32) / SIZE
    uu, vv = np.meshgrid(u, v)

    scuff = periodic_fbm(SIZE, 8, 8, 4, 301)
    micro = periodic_noise(SIZE, 64, 64, 302)
    brush = periodic_noise(SIZE, 16, 128, 303)

    # 2x2 heavy structural deck plate frames
    fx = (uu * 2.0) % 1.0
    fy = (vv * 2.0) % 1.0
    ex = np.minimum(fx, 1.0 - fx)
    ey = np.minimum(fy, 1.0 - fy)
    frame_edge = np.minimum(ex, ey)

    outer_seam = 1.0 - smoothstep(0.008, 0.018, frame_edge)
    frame_band = 1.0 - smoothstep(0.085, 0.105, frame_edge)
    cross_bar = (1.0 - smoothstep(0.032, 0.044, np.abs(fx - 0.50))) + (1.0 - smoothstep(0.032, 0.044, np.abs(fy - 0.50)))
    solid_frame = clamp01(np.maximum(frame_band, cross_bar))

    # Corner recessed deck bolts
    bx = np.minimum(np.abs(fx - 0.052), np.abs(fx - 0.948))
    by = np.minimum(np.abs(fy - 0.052), np.abs(fy - 0.948))
    bdist = np.sqrt(bx * bx + by * by)
    bolt = 1.0 - smoothstep(0.011, 0.018, bdist)

    # Perforated industrial grate grid inside each quadrant (16x16 slotted bars per tile)
    sx = (uu * 16.0) % 1.0
    sy = (vv * 16.0) % 1.0
    bar_x = 1.0 - smoothstep(0.13, 0.21, np.minimum(sx, 1.0 - sx))
    bar_y = 1.0 - smoothstep(0.15, 0.24, np.minimum(sy, 1.0 - sy))
    grate_bar = clamp01(np.maximum(bar_x, bar_y))

    # Raised anti-slip diamond tread studs on solid frame borders
    tx = (uu * 32.0) % 1.0 - 0.5
    ty = (vv * 32.0) % 1.0 - 0.5
    tread = (1.0 - smoothstep(0.10, 0.18, np.abs(tx + ty))) * (1.0 - smoothstep(0.18, 0.28, np.abs(tx - ty))) * solid_frame * (1.0 - outer_seam)

    # Perforation holes where neither solid_frame nor grate_bar covers
    hole_mask = clamp01((1.0 - solid_frame) * (1.0 - grate_bar))
    metal_edge_wear = clamp01(
        (smoothstep(0.070, 0.102, frame_edge) * (1.0 - smoothstep(0.102, 0.125, frame_edge)))
        + (grate_bar * (1.0 - solid_frame) * 0.55)
        + tread * 0.45
    ) * (0.45 + 0.55 * scuff)

    # Recessed under-floor cabling hints visible down inside the grate holes!
    cable_a = 1.0 - smoothstep(0.025, 0.065, np.abs(((uu * 2.0 + 0.22) % 1.0) - 0.5))
    cable_b = 1.0 - smoothstep(0.022, 0.055, np.abs(((vv * 2.0 + 0.12) % 1.0) - 0.5))
    cable_c = 1.0 - smoothstep(0.016, 0.040, np.abs(((uu * 2.0 - 0.14) % 1.0) - 0.5))

    sub_col = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    sub_col[..., 0] = 0.032
    sub_col[..., 1] = 0.042
    sub_col[..., 2] = 0.056
    # Subtle insulated copper/industrial-blue cable conduits running beneath the grating
    sub_col = lerp(sub_col, np.array([0.22, 0.13, 0.07], dtype=np.float32), cable_a[..., None] * 0.58)
    sub_col = lerp(sub_col, np.array([0.07, 0.15, 0.21], dtype=np.float32), cable_b[..., None] * 0.55)
    sub_col = lerp(sub_col, np.array([0.16, 0.18, 0.22], dtype=np.float32), cable_c[..., None] * 0.45)

    # Dark gunmetal grate surface with metallic wear on edges
    gunmetal = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    gunmetal[..., 0] = 0.145 + (scuff - 0.5) * 0.042 + (micro - 0.5) * 0.025 + (brush - 0.5) * 0.02
    gunmetal[..., 1] = 0.172 + (scuff - 0.5) * 0.045 + (micro - 0.5) * 0.025 + (brush - 0.5) * 0.02
    gunmetal[..., 2] = 0.205 + (scuff - 0.5) * 0.048 + (micro - 0.5) * 0.025 + (brush - 0.5) * 0.02

    # Slightly lighter steel frame vs inner grate slats + bright worn metal bevel edges
    worn_steel = np.array([0.38, 0.44, 0.51], dtype=np.float32)
    albedo = lerp(gunmetal * 0.88, gunmetal * 1.14, solid_frame[..., None])
    albedo = lerp(albedo, worn_steel, metal_edge_wear[..., None] * 0.56)
    albedo = lerp(albedo, worn_steel * 1.12, bolt[..., None] * 0.72)
    albedo = lerp(albedo, sub_col, hole_mask[..., None])
    albedo = lerp(albedo, np.array([0.04, 0.05, 0.07], dtype=np.float32), outer_seam[..., None] * 0.94)

    # Heightmap for sharp specular catching on grate bars, treads, and panel bevels
    height = np.full((SIZE, SIZE), 0.78, dtype=np.float32)
    height = lerp(0.68, 0.82, solid_frame)
    height += tread * 0.14
    height += bolt * 0.08
    height = lerp(height, 0.10 + (cable_a * 0.08 + cable_b * 0.07), hole_mask)
    height -= outer_seam * 0.55
    height += (micro - 0.5) * 0.025 * (1.0 - hole_mask)

    # Roughness: shiny worn edges (0.18..0.26), weathered gunmetal (0.34..0.48), deep holes (0.88)
    rough = 0.36 + (scuff - 0.5) * 0.16 + (micro - 0.5) * 0.07
    rough = lerp(rough, 0.18, metal_edge_wear * 0.85)
    rough = lerp(rough, 0.20, bolt)
    rough = lerp(rough, 0.88, clamp01(hole_mask + outer_seam))

    # Metallic: high on steel frame & bars (0.82..0.92), low inside recessed holes & seams
    metal = 0.80 + metal_edge_wear * 0.14
    metal = lerp(metal, 0.16, hole_mask)
    metal = lerp(metal, 0.10, outer_seam)

    save_rgb_png(OUT_DIR / "prologue_grate_floor_albedo.png", to_rgb_u8(albedo))
    save_rgb_png(OUT_DIR / "prologue_grate_floor_normal.png", height_to_normal_rgb(height, 4.2))
    save_gray_png(OUT_DIR / "prologue_grate_floor_rough.png", to_gray_u8(rough))
    save_gray_png(OUT_DIR / "prologue_grate_floor_metal.png", to_gray_u8(metal))


# ==============================================================================
# 4. REFINED INDUSTRIAL BLAST DOOR ARMOR PLATING (512x512 SEAMLESS)
# ==============================================================================

def generate_blast_door_pbr() -> None:
    u = np.arange(SIZE, dtype=np.float32) / SIZE
    v = np.arange(SIZE, dtype=np.float32) / SIZE
    uu, vv = np.meshgrid(u, v)

    brush = periodic_noise(SIZE, 10, 128, 401) * 0.6 + periodic_noise(SIZE, 20, 256, 402) * 0.4
    wear = periodic_fbm(SIZE, 6, 6, 4, 403)
    streak = periodic_noise(SIZE, 36, 6, 404)

    # Armored horizontal ribs + interlocking vertical hydraulic seam channels
    gy = (vv * 3.0) % 1.0
    gx = (uu * 2.0) % 1.0
    ey = np.minimum(gy, 1.0 - gy)
    ex = np.minimum(gx, 1.0 - gx)

    h_seam = 1.0 - smoothstep(0.012, 0.028, ey)
    v_channel = 1.0 - smoothstep(0.018, 0.036, np.abs(gx - 0.50))
    bevel = smoothstep(0.024, 0.055, ey) * (1.0 - smoothstep(0.055, 0.105, ey))

    # Recessed diagonal reinforcement stamping & heavy bolts
    bx = np.minimum(np.abs(gx - 0.10), np.abs(gx - 0.90))
    by = np.minimum(np.abs(gy - 0.16), np.abs(gy - 0.84))
    bolt_d = np.sqrt(bx * bx + by * by)
    bolt = 1.0 - smoothstep(0.016, 0.025, bolt_d)

    # Subtle recessed thin warning band ticks along lower edge of middle rib (restrained industrial detail)
    in_tick_band = (vv > 0.62) & (vv < 0.66) & (ex > 0.06)
    diag = ((uu * 14.0 + vv * 14.0) % 1.0)
    thin_hazard = in_tick_band & (diag > 0.46) & (diag < 0.88)

    height = 0.72 + bevel * 0.18 - h_seam * 0.54 - v_channel * 0.34 - bolt * 0.18 + (brush - 0.5) * 0.04

    col = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    col[..., 0] = 0.24 + (brush - 0.5) * 0.05 + (wear - 0.5) * 0.045
    col[..., 1] = 0.28 + (brush - 0.5) * 0.05 + (wear - 0.5) * 0.045
    col[..., 2] = 0.33 + (brush - 0.5) * 0.05 + (wear - 0.5) * 0.045

    col += bevel[..., None] * np.array([0.13, 0.15, 0.17], dtype=np.float32)
    # Oil/hydraulic vertical smudge near channel
    oil = (1.0 - smoothstep(0.02, 0.14, np.abs(gx - 0.50))) * streak
    col = lerp(col, np.array([0.11, 0.13, 0.16], dtype=np.float32), oil[..., None] * 0.42)
    # Restrained muted amber-yellow micro-stripe inset
    col = np.where(thin_hazard[..., None], lerp(col, np.array([0.76, 0.58, 0.14], dtype=np.float32), 0.75), col)
    col = lerp(col, np.array([0.46, 0.52, 0.58], dtype=np.float32), bolt[..., None] * 0.65)
    col = lerp(col, np.array([0.07, 0.09, 0.12], dtype=np.float32), clamp01(h_seam * 0.92 + v_channel * 0.78)[..., None])

    rough = 0.32 + (wear - 0.5) * 0.14 - bevel * 0.10 + oil * 0.22 + clamp01(h_seam + v_channel) * 0.44
    save_rgb_png(OUT_DIR / "prologue_blast_door_albedo.png", to_rgb_u8(col))
    save_rgb_png(OUT_DIR / "prologue_blast_door_normal.png", height_to_normal_rgb(height, 3.8))
    save_gray_png(OUT_DIR / "prologue_blast_door_rough.png", to_gray_u8(rough))


# ==============================================================================
# 5. UPGRADED ANATOMICAL CRYO-POD HUMAN SILHOUETTE (192x384 RGBA)
# ==============================================================================

def _sdf_capsule(x: np.ndarray, y: np.ndarray, ax: float, ay: float, bx: float, by: float, r0: float, r1: float) -> np.ndarray:
    pax = x - ax
    pay = y - ay
    bax = bx - ax
    bay = by - ay
    h = np.clip((pax * bax + pay * bay) / max(bax * bax + bay * bay, 1e-6), 0.0, 1.0)
    dx = pax - bax * h
    dy = pay - bay * h
    r = r0 + (r1 - r0) * h
    return np.sqrt(dx * dx + dy * dy) - r


def _smin(a: np.ndarray, b: np.ndarray, k: float) -> np.ndarray:
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return lerp(b, a, h) - k * h * (1.0 - h)


def generate_cryo_specimen_silhouette() -> None:
    w, h = 192, 384
    xs = (np.arange(w, dtype=np.float32) + 0.5) / w  # 0..1
    ys = (np.arange(h, dtype=np.float32) + 0.5) / h  # 0..1 (top=0, bottom=1)
    xx, yy = np.meshgrid(xs, ys)
    # Aspect-corrected coords centered at x=0, y in [0, 2]
    px = (xx - 0.5) * 1.0
    py = yy * 2.0

    # Smooth organic anatomical SDF of a weightless suspended human subject (full naturalistic proportions)
    # Cranium + jaw slightly bowed in suspension
    d_head = _sdf_capsule(px, py, 0.004, 0.245, 0.008, 0.345, 0.098, 0.078)
    d_neck = _sdf_capsule(px, py, 0.004, 0.350, 0.000, 0.440, 0.056, 0.068)

    # Broad natural shoulders, ribcage, obliques & pelvis
    d_shoulders = _sdf_capsule(px, py, -0.185, 0.485, 0.185, 0.485, 0.072, 0.072)
    d_chest = _sdf_capsule(px, py, 0.0, 0.505, 0.0, 0.745, 0.168, 0.128)
    d_waist = _sdf_capsule(px, py, 0.0, 0.745, 0.0, 0.995, 0.124, 0.148)

    # Natural muscular/sculpted arms drifting gently in fluid
    d_arm_lu = _sdf_capsule(px, py, -0.195, 0.495, -0.255, 0.745, 0.064, 0.052)
    d_arm_ll = _sdf_capsule(px, py, -0.255, 0.745, -0.220, 0.995, 0.048, 0.036)
    d_hand_l = _sdf_capsule(px, py, -0.220, 0.995, -0.200, 1.080, 0.036, 0.024)

    d_arm_ru = _sdf_capsule(px, py, 0.195, 0.495, 0.258, 0.735, 0.064, 0.052)
    d_arm_rl = _sdf_capsule(px, py, 0.258, 0.735, 0.225, 0.985, 0.048, 0.036)
    d_hand_r = _sdf_capsule(px, py, 0.225, 0.985, 0.205, 1.070, 0.036, 0.024)

    # Natural thighs, calves & gently relaxed suspended feet
    d_thigh_l = _sdf_capsule(px, py, -0.082, 0.980, -0.112, 1.365, 0.088, 0.064)
    d_shin_l = _sdf_capsule(px, py, -0.112, 1.365, -0.082, 1.735, 0.062, 0.040)
    d_foot_l = _sdf_capsule(px, py, -0.082, 1.735, -0.102, 1.845, 0.036, 0.022)

    d_thigh_r = _sdf_capsule(px, py, 0.082, 0.980, 0.105, 1.375, 0.088, 0.064)
    d_shin_r = _sdf_capsule(px, py, 0.105, 1.375, 0.078, 1.745, 0.062, 0.040)
    d_foot_r = _sdf_capsule(px, py, 0.078, 1.745, 0.098, 1.855, 0.036, 0.022)

    d = _smin(d_head, d_neck, 0.032)
    d = _smin(d, d_shoulders, 0.046)
    d = _smin(d, d_chest, 0.054)
    d = _smin(d, d_waist, 0.052)
    for part in (d_arm_lu, d_arm_ll, d_hand_l, d_arm_ru, d_arm_rl, d_hand_r,
                 d_thigh_l, d_shin_l, d_foot_l, d_thigh_r, d_shin_r, d_foot_r):
        d = _smin(d, part, 0.036)

    # Frosted glass diffusion: soft eerie blurred silhouette behind frosted glass
    core_mask = 1.0 - smoothstep(-0.026, 0.026, d)
    frost_halo = 1.0 - smoothstep(-0.010, 0.070, d)
    rim_band = smoothstep(-0.060, -0.008, d) * (1.0 - smoothstep(-0.002, 0.038, d))

    # Subtle internal anatomical shading & faint neural spine/collar telemetry glow
    depth_shade = clamp01(-d / 0.115)
    spine_nodes = (
        np.exp(-((px) ** 2 + (py - 0.54) ** 2) / 0.00055)
        + np.exp(-((px) ** 2 + (py - 0.39) ** 2) / 0.00035) * 0.70
        + np.exp(-((px - 0.038) ** 2 + (py - 0.285) ** 2) / 0.00024) * 0.55
    )

    # Suspended cryogenic umbilical tubes curving softly from shoulders upward
    d_tube_l = _sdf_capsule(px, py, -0.055, 0.43, -0.145, 0.04, 0.010, 0.010)
    d_tube_r = _sdf_capsule(px, py, 0.065, 0.44, 0.165, 0.04, 0.009, 0.009)
    tube_mask = clamp01((1.0 - smoothstep(0.0, 0.014, d_tube_l)) + (1.0 - smoothstep(0.0, 0.014, d_tube_r)))

    # Color composition: eerie frosted-diffused dark silhouette with soft cold-cyan rim refraction
    dark_core = np.array([0.05, 0.13, 0.19], dtype=np.float32)
    mid_body = np.array([0.12, 0.27, 0.35], dtype=np.float32)
    cyan_rim = np.array([0.46, 0.80, 0.90], dtype=np.float32)
    node_glow = np.array([0.58, 0.94, 1.00], dtype=np.float32)

    rgb = lerp(mid_body, dark_core, depth_shade[..., None] * 0.82)
    rgb = lerp(rgb, cyan_rim, clamp01(rim_band * 0.58 + (1.0 - core_mask) * frost_halo * 0.85)[..., None])
    rgb += node_glow * clamp01(spine_nodes * core_mask)[..., None] * 0.42
    rgb = lerp(rgb, np.array([0.20, 0.42, 0.52], dtype=np.float32), tube_mask[..., None] * (1.0 - core_mask[..., None]) * 0.60)

    # Soft frosted vertical fade near very top/bottom of cylinder
    v_fade = smoothstep(0.02, 0.12, yy) * smoothstep(0.99, 0.88, yy)
    alpha = clamp01((core_mask * 0.84 + frost_halo * 0.18 + tube_mask * 0.34) * v_fade)

    rgba = np.concatenate([rgb, alpha[..., None]], axis=-1)
    save_rgba_png(OUT_DIR / "prologue_cryo_specimen_silhouette.png", to_rgb_u8(rgba))


# ==============================================================================
# 6. CRISP PIXEL-ART DIRECTOR ORLOV SPRITES (96x144 RGBA — IDLE & TRIGGER)
# ==============================================================================

Color4 = Tuple[int, int, int, int]
TRANSPARENT: Color4 = (0, 0, 0, 0)
OUTLINE: Color4 = (5, 9, 18, 255)


class PixelCanvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.arr = np.zeros((h, w, 4), dtype=np.uint8)

    def set(self, x: float, y: float, col: Color4) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            if col[3] >= 255 or self.arr[iy, ix, 3] == 0:
                self.arr[iy, ix] = col
            else:
                a = col[3] / 255.0
                dst = self.arr[iy, ix].astype(np.float32)
                src = np.array(col, dtype=np.float32)
                out_rgb = src[:3] * a + dst[:3] * (1.0 - a)
                out_a = min(255.0, col[3] + dst[3] * (1.0 - a))
                self.arr[iy, ix] = (int(out_rgb[0]), int(out_rgb[1]), int(out_rgb[2]), int(out_a))

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: Color4) -> None:
        ix0, ix1 = max(0, int(round(min(x0, x1)))), min(self.w - 1, int(round(max(x0, x1))))
        iy0, iy1 = max(0, int(round(min(y0, y1)))), min(self.h - 1, int(round(max(y0, y1))))
        for y in range(iy0, iy1 + 1):
            for x in range(ix0, ix1 + 1):
                self.set(x, y, col)

    def poly(self, pts: List[Tuple[float, float]], col: Color4) -> None:
        if len(pts) < 3:
            return
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.h - 1, int(math.ceil(max(p[1] for p in pts))))
        n = len(pts)
        for y in range(min_y, max_y + 1):
            fy = y + 0.5
            xs: List[float] = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= fy < y2) or (y2 <= fy < y1):
                    xs.append(x1 + (fy - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for j in range(0, len(xs) - 1, 2):
                x_start = max(0, int(math.floor(xs[j])))
                x_end = min(self.w - 1, int(math.ceil(xs[j + 1])))
                for x in range(x_start, x_end + 1):
                    self.set(x, y, col)

    def line(self, x0: float, y0: float, x1: float, y1: float, col: Color4, thickness: float = 1.0) -> None:
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 2.4)))
        r = max(0.0, (thickness - 1.0) * 0.5)
        for i in range(steps + 1):
            t = i / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if r <= 0.25:
                self.set(px, py, col)
            else:
                ir = int(math.ceil(r))
                for dy in range(-ir, ir + 1):
                    for dx in range(-ir, ir + 1):
                        if dx * dx + dy * dy <= (r + 0.35) ** 2:
                            self.set(px + dx, py + dy, col)

    def apply_outline(self, outline_col: Color4 = OUTLINE) -> None:
        alpha = self.arr[..., 3] > 200
        padded = np.pad(alpha, 1, mode="constant", constant_values=False)
        neigh = padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
        edge = (~alpha) & neigh
        self.arr[edge] = outline_col


def _build_orlov_sprite(trigger_pose: bool) -> np.ndarray:
    """
    Crisp 96x144 pixel-art sprite of Director Orlov standing behind the Control Room glass:
    - Tall commanding executive silhouette (feet at y=140, head top at y=10)
    - Tailored obsidian-charcoal Syndicate longcoat with structured shoulders & upturned crimson-lined collar
    - Swept dark-steel hair, pale organic right face / gunmetal cybernetic left faceplate
    - Glowing crimson cybernetic optic eye glint (brighter flare in trigger_pose)
    - Subtle warm-amber back-rim & cyan console uplight highlights on coat edges
    - trigger_pose=True raises right arm decisively toward the neural purge kill-switch!
    """
    c = PixelCanvas(96, 144)
    cx = 48.0

    # Palette (tightly harmonized with assets/sprites/factions/spire/director_vex_portrait.png)
    coat_dark = (14, 18, 28, 255)
    coat_mid = (24, 31, 46, 255)
    coat_hi = (44, 56, 76, 255)
    coat_rim_amber = (170, 96, 54, 255)
    coat_rim_cyan = (62, 148, 174, 255)
    vest_dark = (18, 22, 32, 255)
    vest_mid = (32, 39, 54, 255)
    crimson_dark = (128, 18, 34, 255)
    crimson_mid = (212, 30, 56, 255)
    crimson_hi = (255, 76, 98, 255)
    crimson_core = (255, 210, 218, 255)
    trouser_dark = (12, 15, 22, 255)
    trouser_hi = (28, 35, 48, 255)
    boot_col = (10, 12, 18, 255)
    boot_spec = (66, 82, 102, 255)
    skin_hi = (206, 214, 224, 255)
    skin_mid = (164, 174, 188, 255)
    skin_shadow = (112, 122, 138, 255)
    cyber_dark = (48, 58, 74, 255)
    cyber_mid = (84, 98, 118, 255)
    cyber_hi = (132, 150, 174, 255)
    hair_dark = (22, 28, 40, 255)
    hair_mid = (46, 56, 74, 255)
    hair_hi = (98, 114, 138, 255)
    glove_dark = (16, 20, 30, 255)
    glove_hi = (48, 60, 78, 255)

    # 1. Legs & tall executive boots (y = 92..140)
    c.poly([(cx - 12, 92), (cx - 3, 92), (cx - 4, 124), (cx - 11, 124)], trouser_dark)
    c.poly([(cx + 3, 92), (cx + 12, 92), (cx + 11, 124), (cx + 4, 124)], trouser_dark)
    c.line(cx - 8, 94, cx - 8, 122, trouser_hi, 2.0)
    c.line(cx + 8, 94, cx + 8, 122, trouser_hi, 2.0)
    # Boots
    c.poly([(cx - 12, 124), (cx - 4, 124), (cx - 3, 140), (cx - 14, 140)], boot_col)
    c.poly([(cx + 4, 124), (cx + 12, 124), (cx + 14, 140), (cx + 3, 140)], boot_col)
    c.line(cx - 11, 127, cx - 6, 127, boot_spec, 1.0)
    c.line(cx + 6, 127, cx + 11, 127, boot_spec, 1.0)

    # 2. Tailored Syndicate longcoat skirt (dramatic flare at hem y = 78..126)
    c.poly([
        (cx - 15, 76), (cx + 15, 76),
        (cx + 22, 124), (cx + 4, 126),
        (cx + 2, 94), (cx - 2, 94),
        (cx - 4, 126), (cx - 22, 124),
    ], coat_dark)
    # Coat skirt shading folds & crimson inner hem flash
    c.poly([(cx - 14, 78), (cx - 5, 78), (cx - 6, 122), (cx - 17, 121)], coat_mid)
    c.poly([(cx + 5, 78), (cx + 14, 78), (cx + 17, 121), (cx + 6, 122)], coat_mid)
    c.line(cx - 21, 122, cx - 15, 82, coat_rim_amber, 1.5)
    c.line(cx + 21, 122, cx + 15, 82, coat_rim_amber, 1.5)
    c.line(cx - 4, 124, cx - 2, 96, crimson_dark, 1.5)
    c.line(cx + 4, 124, cx + 2, 96, crimson_dark, 1.5)

    # 3. Torso, broad executive shoulders & tailored coat lapels (y = 38..80)
    c.poly([
        (cx - 23, 44), (cx - 14, 38), (cx + 14, 38), (cx + 23, 44),
        (cx + 17, 78), (cx - 17, 78),
    ], coat_dark)
    # Shoulder pads & crisp armored executive mantle
    c.poly([(cx - 24, 44), (cx - 12, 39), (cx - 11, 50), (cx - 22, 52)], coat_mid)
    c.poly([(cx + 12, 39), (cx + 24, 44), (cx + 22, 52), (cx + 11, 50)], coat_mid)
    c.line(cx - 23, 43, cx - 13, 39, coat_hi, 1.8)
    c.line(cx + 13, 39, cx + 23, 43, coat_hi, 1.8)
    # Dramatic backlit amber shoulder rim
    c.line(cx - 24, 44, cx - 15, 38, coat_rim_amber, 1.0)
    c.line(cx + 15, 38, cx + 24, 44, coat_rim_amber, 1.0)

    # Inner tactical vest & central Syndicate crimson core emblem
    c.poly([(cx - 9, 44), (cx + 9, 44), (cx + 7, 78), (cx - 7, 78)], vest_dark)
    c.rect(cx - 5, 50, cx + 5, 74, vest_mid)
    # Glowing crimson chest relay emblem (directly echoing director_vex_portrait.png!)
    c.rect(cx - 3, 56, cx + 3, 62, crimson_dark)
    c.rect(cx - 2, 57, cx + 2, 61, crimson_mid)
    c.rect(cx - 1, 58, cx + 1, 60, crimson_hi)
    c.set(cx, 59, crimson_core)

    # Sharp crimson-piped double lapels converging toward belt
    c.line(cx - 12, 42, cx - 5, 74, crimson_mid, 2.0)
    c.line(cx - 11, 43, cx - 5, 73, crimson_hi, 1.0)
    c.line(cx + 12, 42, cx + 5, 74, crimson_mid, 2.0)
    c.line(cx + 11, 43, cx + 5, 73, crimson_hi, 1.0)

    # Belt & metallic silver buckle catching cyan console uplight
    c.rect(cx - 16, 74, cx + 16, 78, coat_dark)
    c.rect(cx - 4, 74, cx + 4, 78, cyber_mid)
    c.rect(cx - 2, 75, cx + 2, 77, coat_rim_cyan)

    # 4. Iconic High Upturned Syndicate Collar with Crimson Inner Flanks (y = 24..43)
    # Left collar wing
    c.poly([(cx - 16, 41), (cx - 19, 25), (cx - 10, 29), (cx - 9, 41)], coat_dark)
    c.poly([(cx - 15, 39), (cx - 17, 27), (cx - 11, 31), (cx - 10, 39)], crimson_dark)
    c.line(cx - 16, 28, cx - 11, 38, crimson_hi, 1.2)
    c.line(cx - 19, 25, cx - 16, 40, coat_rim_amber, 1.0)
    # Right collar wing
    c.poly([(cx + 16, 41), (cx + 19, 25), (cx + 10, 29), (cx + 9, 41)], coat_dark)
    c.poly([(cx + 15, 39), (cx + 17, 27), (cx + 11, 31), (cx + 10, 39)], crimson_dark)
    c.line(cx + 16, 28, cx + 11, 38, crimson_hi, 1.2)
    c.line(cx + 19, 25, cx + 16, 40, coat_rim_amber, 1.0)

    # 5. Arms (Left arm authoritative at side; Right arm idle OR raised decisively to trigger purge!)
    # Left arm (slightly tucked/poised along coat)
    c.poly([(cx - 24, 44), (cx - 16, 46), (cx - 18, 80), (cx - 25, 78)], coat_dark)
    c.line(cx - 23, 46, cx - 23, 76, coat_mid, 2.2)
    c.line(cx - 24, 47, cx - 25, 76, coat_rim_amber, 1.0)
    # Left gloved hand + cuff trim
    c.rect(cx - 24, 76, cx - 18, 79, crimson_dark)
    c.poly([(cx - 24, 79), (cx - 18, 79), (cx - 19, 86), (cx - 23, 85)], glove_dark)
    c.line(cx - 22, 81, cx - 20, 81, glove_hi, 1.0)

    if not trigger_pose:
        # Idle right arm poised coolly along right flank / hand near console edge
        c.poly([(cx + 16, 46), (cx + 24, 44), (cx + 25, 78), (cx + 18, 80)], coat_dark)
        c.line(cx + 23, 46, cx + 23, 76, coat_mid, 2.2)
        c.line(cx + 24, 47, cx + 25, 76, coat_rim_amber, 1.0)
        c.rect(cx + 18, 76, cx + 24, 79, crimson_dark)
        c.poly([(cx + 18, 79), (cx + 24, 79), (cx + 23, 85), (cx + 19, 86)], glove_dark)
        c.line(cx + 20, 81, cx + 22, 81, glove_hi, 1.0)
    else:
        # Raised commanding right arm extending outward/forward to activate the Neural Purge kill-switch!
        c.poly([(cx + 16, 45), (cx + 24, 43), (cx + 35, 55), (cx + 27, 61)], coat_dark)
        c.line(cx + 22, 45, cx + 33, 55, coat_mid, 2.2)
        c.poly([(cx + 28, 55), (cx + 36, 53), (cx + 42, 41), (cx + 35, 39)], coat_dark)
        c.line(cx + 32, 54, cx + 39, 42, coat_hi, 1.8)
        c.line(cx + 35, 41, cx + 41, 43, crimson_hi, 1.6)
        c.poly([(cx + 36, 38), (cx + 43, 38), (cx + 44, 32), (cx + 37, 33)], glove_dark)
        c.line(cx + 38, 35, cx + 42, 34, glove_hi, 1.2)

    # 6. Neck & Sleek Tall Executive Head (refined commanding 1:6.5 head-to-body ratio)
    c.rect(cx - 4, 35, cx + 4, 42, skin_shadow)
    c.rect(cx - 3, 37, cx + 3, 41, cyber_dark)

    # Head base: organic pale left-viewer side, metallic cybernetic right-viewer side
    c.poly([
        (cx - 8, 21), (cx + 8, 21),
        (cx + 8, 31), (cx + 5, 37),
        (cx - 5, 37), (cx - 8, 31),
    ], skin_mid)
    c.poly([(cx - 7, 22), (cx + 0, 22), (cx + 0, 35), (cx - 4, 36), (cx - 7, 31)], skin_hi)
    c.line(cx - 6, 32, cx - 3, 36, skin_shadow, 1.0)
    # Cybernetic titanium half-faceplate (viewer right)
    c.poly([(cx + 0, 21), (cx + 8, 21), (cx + 8, 31), (cx + 4, 36), (cx + 0, 36)], cyber_mid)
    c.poly([(cx + 1, 24), (cx + 7, 24), (cx + 7, 31), (cx + 1, 31)], cyber_dark)
    c.line(cx + 1, 22, cx + 1, 35, cyber_hi, 1.0)
    c.set(cx + 3, 33, cyber_hi)

    # Organic eye (viewer left — cold stern gaze)
    c.line(cx - 6, 25, cx - 2, 26, OUTLINE, 1.1)
    c.rect(cx - 5, 27, cx - 3, 28, OUTLINE)
    c.set(cx - 5, 27, (235, 244, 255, 255))

    # Glowing Crimson Cybernetic Eye / Optic Visor (viewer right!)
    c.rect(cx + 2, 25, cx + 7, 29, OUTLINE)
    c.rect(cx + 3, 26, cx + 6, 28, crimson_mid)
    c.rect(cx + 3, 27, cx + 6, 27, crimson_hi)
    c.set(cx + 4, 27, crimson_core)

    # Stern straight mouth line
    c.line(cx - 3, 33, cx + 2, 33, (56, 62, 74, 255), 1.0)

    # Sharp swept-back dark-steel executive hair
    c.poly([
        (cx - 10, 24), (cx - 9, 16), (cx - 4, 13),
        (cx + 5, 13), (cx + 9, 16), (cx + 10, 24),
        (cx + 7, 21), (cx - 7, 21),
    ], hair_dark)
    c.poly([(cx - 7, 16), (cx - 3, 14), (cx + 4, 14), (cx + 7, 17), (cx + 5, 20), (cx - 6, 20)], hair_mid)
    c.line(cx - 6, 16, cx + 3, 15, hair_hi, 1.0)
    c.line(cx - 7, 19, cx - 1, 18, hair_hi, 1.0)
    c.line(cx - 5, 13, cx + 5, 13, coat_rim_amber, 1.0)

    # Subtle cyan console uplight glaze along front coat lower lapels
    c.line(cx - 13, 72, cx - 7, 72, coat_rim_cyan, 1.0)
    c.line(cx + 7, 72, cx + 13, 72, coat_rim_cyan, 1.0)

    # Crisp 1px game-standard dark outline around full character silhouette
    c.apply_outline(OUTLINE)

    # Additive-like crimson optic glow flare & holo-trigger burst
    glow_r = 6 if trigger_pose else 3
    gx0, gy0 = int(cx + 4), 27
    for dy in range(-glow_r, glow_r + 1):
        for dx in range(-glow_r, glow_r + 1):
            dist = math.hypot(dx, dy)
            if 0.8 < dist <= glow_r:
                fall = (1.0 - dist / (glow_r + 0.4)) ** 1.6
                a = int(round(fall * (175 if trigger_pose else 110)))
                c.set(gx0 + dx, gy0 + dy, (255, 42, 68, a))

    if trigger_pose:
        # Subtle glowing crimson holo-key flare right at Orlov's raised hand
        hx0, hy0 = int(cx + 42), 34
        for dy in range(-6, 7):
            for dx in range(-5, 6):
                dist = math.hypot(dx, dy)
                if dist <= 5.5:
                    fall = (1.0 - dist / 5.8) ** 1.7
                    a = int(round(fall * 195))
                    col = (255, 196, 204, a) if dist < 1.8 else (255, 38, 62, a)
                    c.set(hx0 + dx, hy0 + dy, col)

    return c.arr


def generate_orlov_sprites() -> None:
    save_rgba_png(OUT_DIR / "director_orlov_idle.png", _build_orlov_sprite(False))
    save_rgba_png(OUT_DIR / "director_orlov_trigger.png", _build_orlov_sprite(True))


def main() -> None:
    t0 = time.time()
    print(f"Generating SECTOR ZERO Prologue Industrial PBR Textures & Sprites -> {OUT_DIR.relative_to(ROOT_DIR)}/")
    generate_bulkhead_pbr()
    print("  [1/6] prologue_bulkhead_{albedo,normal,rough,metal}.png (512x512)")
    generate_titanium_trim_pbr()
    print("  [2/6] prologue_titanium_trim_{albedo,normal,rough}.png (512x512)")
    generate_grate_floor_pbr()
    print("  [3/6] prologue_grate_floor_{albedo,normal,rough,metal}.png (512x512)")
    generate_blast_door_pbr()
    print("  [4/6] prologue_blast_door_{albedo,normal,rough}.png (512x512)")
    generate_cryo_specimen_silhouette()
    print("  [5/6] prologue_cryo_specimen_silhouette.png (192x384 RGBA)")
    generate_orlov_sprites()
    print("  [6/6] director_orlov_{idle,trigger}.png (96x144 RGBA)")
    print(f"Done in {time.time() - t0:.2f}s!")


if __name__ == "__main__":
    main()
