#!/usr/bin/env python3
"""
Fix Pass D — Seamless 512x512 High-Tech Sci-Fi PBR Texture Pack Generator
for Zone 3: Syndicate Spire & Bio-Lab ("SECTOR ZERO").

Generates 4 seamless tileable Albedo + Normal + Roughness PNG sets (12 PNGs)
in assets/textures/syndicate_spire/:
  1. spire_titanium_bulkhead_{albedo,normal,rough}.png
     Precision brushed gunmetal-and-ivory corporate titanium wall panels with
     crisp chamfered bevel seams, recessed hex fasteners, subtle vertical
     architectural ribs, and refined matte/metallic contrast.
  2. spire_circuit_floor_{albedo,normal,rough}.png
     Dark brushed titanium decking with recessed precision geometric conduit
     channels, clean anti-slip walkway tread zones, subtle metallic wear,
     and crisp panel joints.
  3. spire_biolab_tile_{albedo,normal,rough}.png
     Sterile clinical pearl-ivory & pale ice-cyan laboratory wall/floor panels
     with fine seam lines, subtle medical-grade framing, micro-perforated
     cleanroom vents, and clean low-glare specular finish.
  4. spire_reactor_obsidian_{albedo,normal,rough}.png
     Heavy dark-obsidian reinforced heat-shield armor plating with beveled
     thermal louver vents, copper-crimson recessed cooling seams, and heavy
     bolt rings for Sub-Zone 5 Crimson Reactor Core.

Uses numpy + Python stdlib (zlib + struct) only. All maps wrap seamlessly in U and V.
"""

from __future__ import annotations

import math
import struct
import time
import zlib
from pathlib import Path

import numpy as np

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "textures" / "syndicate_spire"
SIZE = 512


def clamp01(arr: np.ndarray) -> np.ndarray:
    return np.clip(arr, 0.0, 1.0)


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def save_rgb_png(path: Path, rgb_u8: np.ndarray) -> None:
    """Fast lossless RGB PNG writer from HxWx3 uint8 array."""
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w, _ = rgb_u8.shape
    raw = bytearray(h * (w * 3 + 1))
    stride = w * 3
    flat = rgb_u8.tobytes()
    for y in range(h):
        dst = y * (stride + 1)
        src = y * stride
        raw[dst] = 0
        raw[dst + 1:dst + 1 + stride] = flat[src:src + stride]

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_gray_png(path: Path, gray_u8: np.ndarray) -> None:
    """Fast lossless Grayscale PNG writer from HxW uint8 array."""
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w = gray_u8.shape
    raw = bytearray(h * (w + 1))
    flat = gray_u8.tobytes()
    for y in range(h):
        dst = y * (w + 1)
        src = y * w
        raw[dst] = 0
        raw[dst + 1:dst + 1 + w] = flat[src:src + w]

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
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


def periodic_fbm(size: int, base_px: int, base_py: int, octaves: int, seed: int, persistence: float = 0.5) -> np.ndarray:
    """Seamless tileable multi-octave fBm in [0, 1]."""
    out = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    total = 0.0
    for o in range(octaves):
        px = min(size, base_px * (1 << o))
        py = min(size, base_py * (1 << o))
        out += periodic_noise(size, px, py, seed + o * 131) * amp
        total += amp
        amp *= persistence
    return out / total


def height_to_normal_rgb(height: np.ndarray, strength: float = 3.0) -> np.ndarray:
    """Seamless periodic Sobel 3x3 tangent-space normal map (OpenGL +Y up)."""
    tl = np.roll(np.roll(height, 1, axis=0), 1, axis=1)
    tc = np.roll(height, 1, axis=0)
    tr = np.roll(np.roll(height, 1, axis=0), -1, axis=1)
    ml = np.roll(height, 1, axis=1)
    mr = np.roll(height, -1, axis=1)
    bl = np.roll(np.roll(height, -1, axis=0), 1, axis=1)
    bc = np.roll(height, -1, axis=0)
    br = np.roll(np.roll(height, -1, axis=0), -1, axis=1)

    dx = ((tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)) * strength
    dy = ((bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([
        (nx * inv_len * 0.5 + 0.5) * 255.0,
        (ny * inv_len * 0.5 + 0.5) * 255.0,
        (nz * inv_len * 0.5 + 0.5) * 255.0,
    ], axis=-1)
    return np.clip(rgb, 0, 255).astype(np.uint8)


def to_rgb_u8(r: np.ndarray, g: np.ndarray, b: np.ndarray) -> np.ndarray:
    return np.clip(np.stack([r, g, b], axis=-1) * 255.0, 0, 255).astype(np.uint8)


def to_gray_u8(val: np.ndarray) -> np.ndarray:
    return np.clip(val * 255.0, 0, 255).astype(np.uint8)


def hex_dist(dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
    """Flat-topped regular hexagon SDF radius."""
    ax = np.abs(dx)
    ay = np.abs(dy)
    return np.maximum(ax * 0.8660254 + ay * 0.5, ay)


# ==============================================================================
# 1. SPIRE TITANIUM BULKHEAD (Brushed Gunmetal & Corporate Ivory Wall Panels)
# ==============================================================================
def generate_spire_titanium_bulkhead() -> None:
    u = (np.arange(SIZE, dtype=np.float32) / SIZE)[None, :]
    v = (np.arange(SIZE, dtype=np.float32) / SIZE)[:, None]

    # Brushed directional titanium micro-grain (fine horizontal brushing + subtle macro variation)
    brush_fine = periodic_fbm(SIZE, 8, 96, 3, seed=101, persistence=0.52)
    brush_med = periodic_fbm(SIZE, 4, 32, 3, seed=107, persistence=0.55)
    macro_var = periodic_fbm(SIZE, 4, 4, 3, seed=113, persistence=0.55)
    brush = brush_fine * 0.58 + brush_med * 0.42

    # 2x2 architectural wall panel grid with staggered corporate ivory & gunmetal contrast bands
    # Rows: V in [0..0.5) upper corporate titanium-ivory plate, [0.5..1.0) reinforced gunmetal rib plate
    px = (u * 2.0) % 1.0
    py = (v * 2.0) % 1.0
    col_id = np.floor(u * 2.0).astype(np.int32)
    row_id = np.floor(v * 2.0).astype(np.int32)

    # Primary panel expansion seams & crisp chamfered bevels
    ex = np.minimum(px, 1.0 - px)
    ey = np.minimum(py, 1.0 - py)
    edge_d = np.minimum(ex, ey)
    seam = 1.0 - smoothstep(0.012, 0.026, edge_d)
    bevel_slope = smoothstep(0.016, 0.052, edge_d)
    bevel_ridge = smoothstep(0.022, 0.044, edge_d) * (1.0 - smoothstep(0.044, 0.074, edge_d))

    # Secondary chamfered inner panel pocket (cut corners at 45 deg for high-tech corporate look!)
    cx = np.abs(px - 0.5)
    cy = np.abs(py - 0.5)
    chamfer_d = np.maximum(np.maximum(cx - 0.36, cy - 0.34), (cx + cy) - 0.62)
    inner_groove = 1.0 - smoothstep(0.004, 0.014, np.abs(chamfer_d))
    inner_plate = 1.0 - smoothstep(-0.008, 0.010, chamfer_d)

    # Subtle vertical architectural ribs on the lower-right & upper-left accent strips
    rib_band_mask = (smoothstep(0.06, 0.10, px) * (1.0 - smoothstep(0.24, 0.28, px)) *
                     smoothstep(0.16, 0.22, py) * (1.0 - smoothstep(0.78, 0.84, py)))
    rib_wave = 0.5 + 0.5 * np.cos((px - 0.08) * 14.0 * math.tau)
    rib_profile = smoothstep(0.22, 0.78, rib_wave) * rib_band_mask

    # Precision machined recessed hex fasteners at 4 corners of each panel
    corner_u = np.minimum(px, 1.0 - px) - 0.088
    corner_v = np.minimum(py, 1.0 - py) - 0.095
    h_dist = hex_dist(corner_u, corner_v)
    bolt_recess = 1.0 - smoothstep(0.022, 0.030, h_dist)
    bolt_head = 1.0 - smoothstep(0.012, 0.017, h_dist)
    bolt_socket = 1.0 - smoothstep(0.005, 0.008, h_dist)

    # Subtle etched corporate micro-line + status notch near top edge of each panel
    micro_line = (1.0 - smoothstep(0.003, 0.009, np.abs(py - 0.145))) * smoothstep(0.26, 0.28, px) * (1.0 - smoothstep(0.84, 0.86, px))
    micro_tick = (1.0 - smoothstep(0.004, 0.010, np.abs(px - 0.84))) * smoothstep(0.11, 0.12, py) * (1.0 - smoothstep(0.15, 0.16, py))
    micro_etch = clamp01(micro_line + micro_tick)

    # Two-tone brushed gunmetal & architectural titanium-ivory panel contrast
    # Upper row (row_id == 0): refined light slate-ivory titanium; Lower row (row_id == 1): deeper gunmetal titanium
    is_ivory_plate = ((row_id == 0) & (inner_plate > 0.5)).astype(np.float32) * 0.82 + ((row_id == 1) & (col_id == 1) & (inner_plate > 0.5)).astype(np.float32) * 0.32
    panel_tone = 0.94 + 0.06 * ((col_id ^ row_id).astype(np.float32) - 0.5) + (macro_var - 0.5) * 0.08

    # Base gunmetal color (clean cool titanium-slate)
    gun_r = 0.30 * panel_tone + (brush - 0.5) * 0.075
    gun_g = 0.36 * panel_tone + (brush - 0.5) * 0.082
    gun_b = 0.43 * panel_tone + (brush - 0.5) * 0.090

    # Corporate brushed ivory-silver titanium inlay
    ivo_r = 0.66 * panel_tone + (brush - 0.5) * 0.065
    ivo_g = 0.71 * panel_tone + (brush - 0.5) * 0.068
    ivo_b = 0.76 * panel_tone + (brush - 0.5) * 0.072

    r = lerp(gun_r, ivo_r, is_ivory_plate)
    g = lerp(gun_g, ivo_g, is_ivory_plate)
    b = lerp(gun_b, ivo_b, is_ivory_plate)

    # Subtle architectural rib shading
    r = lerp(r, r * 0.72, rib_band_mask * (1.0 - rib_profile) * 0.78)
    g = lerp(g, g * 0.74, rib_band_mask * (1.0 - rib_profile) * 0.78)
    b = lerp(b, b * 0.76, rib_band_mask * (1.0 - rib_profile) * 0.78)
    r += rib_profile * 0.055
    g += rib_profile * 0.065
    b += rib_profile * 0.075

    # Chamfered bevel catch-light along panel perimeters
    r += bevel_ridge * 0.11 * (1.0 - seam)
    g += bevel_ridge * 0.125 * (1.0 - seam)
    b += bevel_ridge * 0.140 * (1.0 - seam)

    # Dark anodized inner groove, micro-etching, bolt recess, and deep expansion seams
    r = lerp(r, 0.10, inner_groove * 0.80)
    g = lerp(g, 0.13, inner_groove * 0.80)
    b = lerp(b, 0.17, inner_groove * 0.80)

    r = lerp(r, 0.14, micro_etch * 0.65)
    g = lerp(g, 0.24, micro_etch * 0.65)
    b = lerp(b, 0.30, micro_etch * 0.65)

    r = lerp(r, 0.08, bolt_recess * 0.85)
    g = lerp(g, 0.10, bolt_recess * 0.85)
    b = lerp(b, 0.13, bolt_recess * 0.85)
    r = lerp(r, 0.56, bolt_head * 0.82)
    g = lerp(g, 0.62, bolt_head * 0.82)
    b = lerp(b, 0.69, bolt_head * 0.82)
    r = lerp(r, 0.06, bolt_socket * 0.90)
    g = lerp(g, 0.08, bolt_socket * 0.90)
    b = lerp(b, 0.10, bolt_socket * 0.90)

    r = lerp(r, 0.055, seam * 0.95)
    g = lerp(g, 0.072, seam * 0.95)
    b = lerp(b, 0.095, seam * 0.95)

    # Height map for crisp beveled normals
    height = (
        0.58
        + bevel_slope * 0.18
        + inner_plate * 0.06
        - inner_groove * 0.18
        + rib_profile * 0.085
        - bolt_recess * 0.14
        + bolt_head * 0.10
        - bolt_socket * 0.08
        - micro_etch * 0.06
        - seam * 0.34
        + (brush - 0.5) * 0.025
    )

    # Roughness: ivory coated plates are sleek satin-matte (0.34), brushed gunmetal is shinier metallic (0.23), seams matte (0.76)
    rough = (
        lerp(0.24, 0.35, is_ivory_plate)
        + (brush - 0.5) * 0.09
        + (macro_var - 0.5) * 0.06
        - bevel_ridge * 0.08
        + inner_groove * 0.34
        + bolt_recess * 0.30
        - bolt_head * 0.10
        + seam * 0.50
    )
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "spire_titanium_bulkhead_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "spire_titanium_bulkhead_normal.png", height_to_normal_rgb(height, strength=3.4))
    save_gray_png(OUT_DIR / "spire_titanium_bulkhead_rough.png", to_gray_u8(rough))


# ==============================================================================
# 2. SPIRE CIRCUIT FLOOR (Dark Brushed Titanium Decking & Precision Conduits)
# ==============================================================================
def generate_spire_circuit_floor() -> None:
    u = (np.arange(SIZE, dtype=np.float32) / SIZE)[None, :]
    v = (np.arange(SIZE, dtype=np.float32) / SIZE)[:, None]

    brush_x = periodic_fbm(SIZE, 48, 8, 3, seed=203, persistence=0.52)
    wear_n = periodic_fbm(SIZE, 6, 6, 4, seed=211, persistence=0.55)
    scuff_n = periodic_fbm(SIZE, 24, 24, 3, seed=223, persistence=0.50)

    # 2x2 interlocking heavy floor deck tiles
    px = (u * 2.0) % 1.0
    py = (v * 2.0) % 1.0
    ex = np.minimum(px, 1.0 - px)
    ey = np.minimum(py, 1.0 - py)
    edge_d = np.minimum(ex, ey)

    seam = 1.0 - smoothstep(0.011, 0.024, edge_d)
    bevel_slope = smoothstep(0.014, 0.046, edge_d)
    bevel_hi = smoothstep(0.020, 0.040, edge_d) * (1.0 - smoothstep(0.040, 0.068, edge_d))

    # Recessed geometric conduit channels running cleanly along tile axes + 45-deg junction jog
    c_h = 1.0 - smoothstep(0.016, 0.032, np.abs(py - 0.50))
    c_v = (1.0 - smoothstep(0.014, 0.028, np.abs(px - 0.50))) * (1.0 - smoothstep(0.18, 0.22, np.abs(py - 0.50)))
    conduit_channel = clamp01(np.maximum(c_h, c_v)) * (1.0 - seam)
    conduit_core = (1.0 - smoothstep(0.006, 0.014, np.abs(py - 0.50))) * (1.0 - seam)
    conduit_node = 1.0 - smoothstep(0.036, 0.052, np.hypot(px - 0.50, py - 0.50))

    # Clean anti-slip geometric walkway tread zones on upper/lower halves of each tile
    tread_zone = (
        smoothstep(0.10, 0.14, px) * (1.0 - smoothstep(0.86, 0.90, px))
        * smoothstep(0.10, 0.15, np.abs(py - 0.50)) * (1.0 - smoothstep(0.36, 0.40, np.abs(py - 0.50)))
    )
    # Angled diamond-chevron micro-tread pads
    tx = (u * 32.0) % 1.0 - 0.5
    ty = (v * 32.0) % 1.0 - 0.5
    tread_pad = (1.0 - smoothstep(0.18, 0.30, np.abs(tx + ty * 0.55))) * (1.0 - smoothstep(0.28, 0.38, np.abs(ty)))
    tread = tread_zone * tread_pad

    # Recessed tie-down corner bolts
    bu = np.minimum(px, 1.0 - px) - 0.072
    bv = np.minimum(py, 1.0 - py) - 0.072
    bd = hex_dist(bu, bv)
    bolt_ring = 1.0 - smoothstep(0.018, 0.026, bd)
    bolt_cap = 1.0 - smoothstep(0.010, 0.015, bd)

    # Dark brushed titanium deck palette with refined specular metallic wear
    base_tone = 0.92 + (wear_n - 0.5) * 0.16 + (brush_x - 0.5) * 0.10
    r = 0.21 * base_tone
    g = 0.25 * base_tone
    b = 0.31 * base_tone

    # Subtle metallic foot-traffic polish along tread pads & bevel edges
    wear_polish = smoothstep(0.54, 0.84, wear_n) * 0.35 + (scuff_n - 0.5) * 0.05
    r += tread * (0.048 + wear_polish * 0.04)
    g += tread * (0.056 + wear_polish * 0.045)
    b += tread * (0.068 + wear_polish * 0.055)

    r += bevel_hi * 0.095 * (1.0 - seam)
    g += bevel_hi * 0.110 * (1.0 - seam)
    b += bevel_hi * 0.130 * (1.0 - seam)

    # Recessed conduit channel dark gunmetal trough + cool cyan-steel circuit trace inlay
    r = lerp(r, 0.065, conduit_channel * 0.88)
    g = lerp(g, 0.095, conduit_channel * 0.88)
    b = lerp(b, 0.135, conduit_channel * 0.88)

    r = lerp(r, 0.19, conduit_core * 0.85)
    g = lerp(g, 0.42, conduit_core * 0.85)
    b = lerp(b, 0.52, conduit_core * 0.85)

    r = lerp(r, 0.11, conduit_node * 0.80)
    g = lerp(g, 0.20, conduit_node * 0.80)
    b = lerp(b, 0.28, conduit_node * 0.80)

    # Bolts & deep panel joints
    r = lerp(r, 0.06, bolt_ring * 0.88)
    g = lerp(g, 0.08, bolt_ring * 0.88)
    b = lerp(b, 0.10, bolt_ring * 0.88)
    r = lerp(r, 0.46, bolt_cap * 0.85)
    g = lerp(g, 0.52, bolt_cap * 0.85)
    b = lerp(b, 0.60, bolt_cap * 0.85)

    r = lerp(r, 0.04, seam * 0.96)
    g = lerp(g, 0.055, seam * 0.96)
    b = lerp(b, 0.075, seam * 0.96)

    height = (
        0.56
        + bevel_slope * 0.14
        + tread * 0.065
        - conduit_channel * 0.22
        + conduit_core * 0.05
        - conduit_node * 0.12
        - bolt_ring * 0.12
        + bolt_cap * 0.09
        - seam * 0.34
        + (brush_x - 0.5) * 0.02
    )

    rough = (
        0.26
        + (brush_x - 0.5) * 0.09
        - wear_polish * 0.10
        + tread_zone * 0.12
        - tread * 0.08
        + conduit_channel * 0.24
        - conduit_core * 0.14
        - bevel_hi * 0.08
        + seam * 0.52
    )
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "spire_circuit_floor_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "spire_circuit_floor_normal.png", height_to_normal_rgb(height, strength=3.5))
    save_gray_png(OUT_DIR / "spire_circuit_floor_rough.png", to_gray_u8(rough))


# ==============================================================================
# 3. SPIRE BIO-LAB TILE (Sterile Clinical Pearl-Ivory & Pale Ice-Cyan Panels)
# ==============================================================================
def generate_spire_biolab_tile() -> None:
    u = (np.arange(SIZE, dtype=np.float32) / SIZE)[None, :]
    v = (np.arange(SIZE, dtype=np.float32) / SIZE)[:, None]

    fine_ceramic = periodic_fbm(SIZE, 16, 16, 4, seed=307, persistence=0.52)
    macro_clean = periodic_fbm(SIZE, 4, 4, 3, seed=313, persistence=0.50)

    # Clean 3x2 staggered medical-grade ceramic-composite panel grid
    # Use 2x4 clean architectural proportions so it wraps seamlessly in both U & V
    px = (u * 2.0) % 1.0
    py = (v * 4.0) % 1.0
    col_id = np.floor(u * 2.0).astype(np.int32)
    row_id = np.floor(v * 4.0).astype(np.int32)

    ex = np.minimum(px, 1.0 - px)
    ey = np.minimum(py, 1.0 - py)
    # Normalize seam thickness between X (2 tiles) and Y (4 tiles)
    ex_n = ex * 1.0
    ey_n = ey * 0.5
    edge_d = np.minimum(ex_n, ey_n)

    fine_seam = 1.0 - smoothstep(0.006, 0.014, edge_d)
    micro_bevel = smoothstep(0.008, 0.026, edge_d)
    bevel_edge = smoothstep(0.012, 0.024, edge_d) * (1.0 - smoothstep(0.024, 0.040, edge_d))

    # Subtle medical-grade inset framing around each sterile panel
    frame_d = np.minimum(np.abs(ex_n - 0.065), np.abs(ey_n - 0.065))
    in_frame = (ex_n >= 0.065) & (ey_n >= 0.065)
    frame_line = (1.0 - smoothstep(0.0025, 0.0075, frame_d)) * ((ex_n >= 0.055) & (ey_n >= 0.055)).astype(np.float32)

    # Subtle cleanroom micro-perforation band along row_id == 3 (sterile laminar airflow strip)
    is_vent_row = (row_id == 3).astype(np.float32)
    vent_box = is_vent_row * ((px >= 0.167) & (px <= 0.833) & (py >= 0.25) & (py <= 0.75)).astype(np.float32)
    dot_u = ((u * 48.0) % 1.0) - 0.5
    dot_v = ((v * 48.0) % 1.0) - 0.5
    vent_holes = vent_box * (1.0 - smoothstep(0.18, 0.27, np.hypot(dot_u, dot_v)))

    # Delicate ice-cyan medical calibration stripe along row_id == 1 (razor-sharp bevelled trim)
    is_accent_row = (row_id == 1).astype(np.float32)
    cyan_accent = is_accent_row * (1.0 - smoothstep(0.045, 0.062, np.abs(py - 0.50))) * (1.0 - fine_seam) * smoothstep(0.09, 0.10, px) * (1.0 - smoothstep(0.90, 0.91, px))

    # Recessed medical flush pin fasteners
    pin_u = np.minimum(px, 1.0 - px) - 0.040
    pin_v = (np.minimum(py, 1.0 - py) * 0.5) - 0.040
    pin_d = np.hypot(pin_u, pin_v)
    pin_mark = 1.0 - smoothstep(0.006, 0.011, pin_d)

    # Pearl-ivory & pale ice-cyan clinical palette (deliberately balanced so ZERO overblown white glare!)
    tile_var = (((col_id + row_id * 3) % 2).astype(np.float32) - 0.5) * 0.032 + (macro_clean - 0.5) * 0.045
    grain = (fine_ceramic - 0.5) * 0.032

    # Base sterile pearl-ivory with faint cool laboratory tint
    r = 0.72 + tile_var + grain
    g = 0.78 + tile_var + grain
    b = 0.81 + tile_var + grain

    # Pale ice-cyan inset field contrast on alternating rows
    ice_panel = ((row_id % 2 == 0) & in_frame).astype(np.float32) * 0.42
    r = lerp(r, 0.58 + tile_var + grain, ice_panel)
    g = lerp(g, 0.74 + tile_var + grain, ice_panel)
    b = lerp(b, 0.79 + tile_var + grain, ice_panel)

    # Medical calibration teal-cyan hairline accent
    r = lerp(r, 0.24, cyan_accent * 0.78)
    g = lerp(g, 0.74, cyan_accent * 0.78)
    b = lerp(b, 0.78, cyan_accent * 0.78)

    # Subtle bevel sheen
    r += bevel_edge * 0.055 * (1.0 - fine_seam)
    g += bevel_edge * 0.062 * (1.0 - fine_seam)
    b += bevel_edge * 0.068 * (1.0 - fine_seam)

    # Medical-grade recessed frame lines, pins, airflow perforations, and crisp slate-teal panel seams
    r = lerp(r, 0.44, frame_line * 0.65)
    g = lerp(g, 0.56, frame_line * 0.65)
    b = lerp(b, 0.62, frame_line * 0.65)

    r = lerp(r, 0.36, pin_mark * 0.72)
    g = lerp(g, 0.46, pin_mark * 0.72)
    b = lerp(b, 0.52, pin_mark * 0.72)

    r = lerp(r, 0.20, vent_holes * 0.85)
    g = lerp(g, 0.30, vent_holes * 0.85)
    b = lerp(b, 0.35, vent_holes * 0.85)

    r = lerp(r, 0.22, fine_seam * 0.90)
    g = lerp(g, 0.31, fine_seam * 0.90)
    b = lerp(b, 0.36, fine_seam * 0.90)

    height = (
        0.62
        + micro_bevel * 0.14
        - frame_line * 0.10
        - pin_mark * 0.07
        - vent_holes * 0.20
        - fine_seam * 0.28
        + (fine_ceramic - 0.5) * 0.015
    )

    # Clean low-glare satin ceramic finish (roughness ~0.34..0.46, seams 0.72)
    rough = (
        0.37
        + (fine_ceramic - 0.5) * 0.06
        - ice_panel * 0.05
        - cyan_accent * 0.06
        + frame_line * 0.22
        + vent_holes * 0.35
        + fine_seam * 0.38
    )
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "spire_biolab_tile_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "spire_biolab_tile_normal.png", height_to_normal_rgb(height, strength=2.8))
    save_gray_png(OUT_DIR / "spire_biolab_tile_rough.png", to_gray_u8(rough))


# ==============================================================================
# 4. SPIRE REACTOR OBSIDIAN (Heat-Shield Armor, Thermal Louvers & Copper Seams)
# ==============================================================================
def generate_spire_reactor_obsidian() -> None:
    u = (np.arange(SIZE, dtype=np.float32) / SIZE)[None, :]
    v = (np.arange(SIZE, dtype=np.float32) / SIZE)[:, None]

    forge_grain = periodic_fbm(SIZE, 16, 48, 4, seed=409, persistence=0.55)
    heat_scorch = periodic_fbm(SIZE, 5, 5, 4, seed=419, persistence=0.55)
    micro_pit = periodic_fbm(SIZE, 40, 40, 2, seed=431, persistence=0.50)

    # Heavy hexagonal/chamfered interlocking reactor armor slabs (2x2)
    px = (u * 2.0) % 1.0
    py = (v * 2.0) % 1.0
    col_id = np.floor(u * 2.0).astype(np.int32)
    row_id = np.floor(v * 2.0).astype(np.int32)

    ex = np.minimum(px, 1.0 - px)
    ey = np.minimum(py, 1.0 - py)
    edge_d = np.minimum(ex, ey)

    # Heavy recessed copper-crimson thermal expansion seams between armor plates
    seam_outer = 1.0 - smoothstep(0.020, 0.036, edge_d)
    seam_core = 1.0 - smoothstep(0.008, 0.018, edge_d)
    armor_bevel = smoothstep(0.024, 0.068, edge_d)
    armor_ridge = smoothstep(0.036, 0.060, edge_d) * (1.0 - smoothstep(0.060, 0.092, edge_d))

    # Beveled thermal louver vent bay in center of alternating armor plates
    louver_box = (
        smoothstep(0.20, 0.24, px) * (1.0 - smoothstep(0.76, 0.80, px))
        * smoothstep(0.24, 0.28, py) * (1.0 - smoothstep(0.72, 0.76, py))
    )
    louver_frame = (
        smoothstep(0.17, 0.20, px) * (1.0 - smoothstep(0.80, 0.83, px))
        * smoothstep(0.21, 0.24, py) * (1.0 - smoothstep(0.76, 0.79, py))
        * (1.0 - louver_box)
    )
    # 6 angled heat-sink louver slats per bay
    slat_phase = ((py - 0.24) / 0.52 * 6.0) % 1.0
    slat_ramp = smoothstep(0.08, 0.22, slat_phase) * (1.0 - smoothstep(0.76, 0.92, slat_phase))
    slat_gap = 1.0 - slat_ramp
    # Vertical center spine bisecting the louver slats
    slat_spine = (1.0 - smoothstep(0.022, 0.036, np.abs(px - 0.50))) * louver_box
    louver_slat = clamp01(louver_box * (slat_ramp * (1.0 - slat_spine) + slat_spine))
    louver_recess = louver_box * slat_gap * (1.0 - slat_spine)

    # Heavy reinforced bolt rings at the 4 corners of each obsidian armor slab
    bu = np.minimum(px, 1.0 - px) - 0.115
    bv = np.minimum(py, 1.0 - py) - 0.115
    b_rad = np.hypot(bu, bv)
    b_hex = hex_dist(bu, bv)
    bolt_collar = (1.0 - smoothstep(0.044, 0.056, b_rad)) * smoothstep(0.026, 0.036, b_rad)
    bolt_trough = (1.0 - smoothstep(0.032, 0.040, b_rad)) * smoothstep(0.018, 0.024, b_hex)
    bolt_nut = 1.0 - smoothstep(0.017, 0.022, b_hex)
    bolt_pin = 1.0 - smoothstep(0.006, 0.010, b_rad)

    # Heavy dark-obsidian titanium-ceramic armor palette (deep, crisp, zero crushed pure-black!)
    slab_var = (((col_id ^ row_id).astype(np.float32) - 0.5) * 0.05) + (heat_scorch - 0.5) * 0.09
    grain = (forge_grain - 0.5) * 0.065 + (micro_pit - 0.5) * 0.025

    r = 0.165 + slab_var + grain + heat_scorch * 0.028
    g = 0.155 + slab_var * 0.85 + grain * 0.92
    b = 0.195 + slab_var * 0.90 + grain

    # Brushed gunmetal-titanium bevel highlight on armor edges & louver frame
    r += (armor_ridge * 0.105 + louver_frame * 0.055 + bolt_collar * 0.065) * (1.0 - seam_outer)
    g += (armor_ridge * 0.100 + louver_frame * 0.050 + bolt_collar * 0.060) * (1.0 - seam_outer)
    b += (armor_ridge * 0.125 + louver_frame * 0.065 + bolt_collar * 0.075) * (1.0 - seam_outer)

    # Louver slats catch subtle metallic highlight at top edge; recessed gaps show warm copper-crimson heat glow
    slat_lip = louver_box * (1.0 - slat_spine) * smoothstep(0.58, 0.74, slat_phase) * (1.0 - smoothstep(0.74, 0.86, slat_phase))
    r += slat_lip * 0.10
    g += slat_lip * 0.085
    b += slat_lip * 0.105

    r = lerp(r, 0.34, louver_recess * 0.86)
    g = lerp(g, 0.095, louver_recess * 0.86)
    b = lerp(b, 0.085, louver_recess * 0.86)

    # Heavy copper-bronze bolt rings & machined hex nuts
    r = lerp(r, 0.055, bolt_trough * 0.92)
    g = lerp(g, 0.048, bolt_trough * 0.92)
    b = lerp(b, 0.062, bolt_trough * 0.92)

    r = lerp(r, 0.42, bolt_nut * 0.88)
    g = lerp(g, 0.31, bolt_nut * 0.88)
    b = lerp(b, 0.28, bolt_nut * 0.88)

    r = lerp(r, 0.12, bolt_pin * 0.90)
    g = lerp(g, 0.10, bolt_pin * 0.90)
    b = lerp(b, 0.13, bolt_pin * 0.90)

    # Copper-crimson recessed cooling seams between obsidian armor slabs!
    r = lerp(r, 0.08, seam_outer * 0.92)
    g = lerp(g, 0.055, seam_outer * 0.92)
    b = lerp(b, 0.068, seam_outer * 0.92)

    r = lerp(r, 0.56, seam_core * 0.88)
    g = lerp(g, 0.19, seam_core * 0.88)
    b = lerp(b, 0.14, seam_core * 0.88)

    height = (
        0.54
        + armor_bevel * 0.22
        + louver_frame * 0.08
        + louver_slat * (0.04 + slat_phase * 0.09)
        - louver_recess * 0.26
        + bolt_collar * 0.09
        - bolt_trough * 0.15
        + bolt_nut * 0.12
        - bolt_pin * 0.06
        - seam_outer * 0.34
        + seam_core * 0.07
        + (forge_grain - 0.5) * 0.03
    )

    rough = (
        0.34
        + (forge_grain - 0.5) * 0.10
        + heat_scorch * 0.10
        - armor_ridge * 0.12
        - slat_lip * 0.10
        - bolt_nut * 0.12
        + louver_recess * 0.30
        + seam_outer * 0.36
        - seam_core * 0.16
    )
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "spire_reactor_obsidian_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "spire_reactor_obsidian_normal.png", height_to_normal_rgb(height, strength=3.8))
    save_gray_png(OUT_DIR / "spire_reactor_obsidian_rough.png", to_gray_u8(rough))


def main() -> None:
    t0 = time.perf_counter()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generate_spire_titanium_bulkhead()
    generate_spire_circuit_floor()
    generate_spire_biolab_tile()
    generate_spire_reactor_obsidian()
    dt = time.perf_counter() - t0
    pngs = sorted(OUT_DIR.glob("*.png"))
    print(f"Generated {len(pngs)} seamless {SIZE}x{SIZE} Spire PBR textures in {OUT_DIR} ({dt:.2f}s):")
    for p in pngs:
        print(f"  - {p.name} ({p.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
