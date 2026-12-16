#!/usr/bin/env python3
"""
Fix Pass C — Seamless 512x512 Painterly Industrial PBR Texture Pack Generator
for District 07 ("The Blackout Corridor").

Generates 4 seamless tileable Albedo + Normal + Roughness PNG sets in assets/textures/district_07/:
  1. d07_rusted_corrugated_{albedo,normal,rough}.png — Corrugated scrap-iron panels with vertical
     ribbing, riveted steel seams, chipped faded industrial yellow-amber hazard paint, oxidized
     rust streaks, and oily grime.
  2. d07_cracked_viaduct_{albedo,normal,rough}.png   — Sun-baked dusty cracked highway concrete
     slabs with crisp expansion joints, dark motor-oil stains, subtle tire tracks, chipped concrete
     edges exposing hints of steel rebar, and weathered road wear.
  3. d07_industrial_grate_{albedo,normal,rough}.png  — Perforated diamond-plate / expanded-steel
     catwalk flooring with brushed worn metal edges and rusty recesses.
  4. d07_concrete_pillar_{albedo,normal,rough}.png   — Monumental ribbed brutalist viaduct concrete
     piers with vertical smog/rain streaks, stenciled industrial bay numbers, and weathered bolts.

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
OUT_DIR = ROOT_DIR / "assets" / "textures" / "district_07"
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


def periodic_voronoi_edges(size: int, cells: int, seed: int, warp_u: np.ndarray | None = None, warp_v: np.ndarray | None = None) -> tuple[np.ndarray, np.ndarray]:
    """Tileable Voronoi F2 - F1 edge distance and cell-id hash map."""
    rng = np.random.default_rng(seed)
    pts_x = rng.random((cells, cells), dtype=np.float32)
    pts_y = rng.random((cells, cells), dtype=np.float32)
    cell_val = rng.random((cells, cells), dtype=np.float32)

    u = (np.arange(size, dtype=np.float32) / float(size))[None, :]
    v = (np.arange(size, dtype=np.float32) / float(size))[:, None]
    if warp_u is not None:
        u = (u + warp_u) % 1.0
    if warp_v is not None:
        v = (v + warp_v) % 1.0

    gx = u * cells
    gy = v * cells
    ix = np.floor(gx).astype(np.int32)
    iy = np.floor(gy).astype(np.int32)
    fx = gx - ix
    fy = gy - iy

    d1 = np.full((size, size), 1e6, dtype=np.float32)
    d2 = np.full((size, size), 1e6, dtype=np.float32)
    cid = np.zeros((size, size), dtype=np.float32)

    for dj in (-1, 0, 1):
        ny = (iy + dj) % cells
        for di in (-1, 0, 1):
            nx = (ix + di) % cells
            rx = di + pts_x[ny, nx] - fx
            ry = dj + pts_y[ny, nx] - fy
            dist = np.sqrt(rx * rx + ry * ry)
            closer = dist < d1
            d2 = np.where(closer, d1, np.minimum(d2, dist))
            d1 = np.where(closer, dist, d1)
            cid = np.where(closer, cell_val[ny, nx], cid)

    return d2 - d1, cid


def height_to_normal_rgb(height: np.ndarray, strength: float = 3.2) -> np.ndarray:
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


def _draw_stencil_digit(mask: np.ndarray, glyph: list[str], x0: int, y0: int, scale: int) -> None:
    """Stamps a crisp stencil bitmap into a float mask [0..1]."""
    h, w = mask.shape
    for ry, row in enumerate(glyph):
        for rx, ch in enumerate(row):
            if ch == "#":
                yy0 = (y0 + ry * scale) % h
                xx0 = (x0 + rx * scale) % w
                for dy in range(scale):
                    for dx in range(scale):
                        mask[(yy0 + dy) % h, (xx0 + dx) % w] = 1.0


# ==============================================================================
# 1. RUSTED CORRUGATED SCRAP-IRON PANELS
# ==============================================================================
def generate_rusted_corrugated() -> None:
    s = SIZE
    u = (np.arange(s, dtype=np.float32) / float(s))[None, :]
    v = (np.arange(s, dtype=np.float32) / float(s))[:, None]

    fbm_broad = periodic_fbm(s, 6, 6, 4, 101)
    fbm_fine = periodic_fbm(s, 24, 24, 3, 202)
    fbm_streaks = periodic_fbm(s, 32, 4, 4, 303)
    fbm_paint = periodic_fbm(s, 8, 8, 4, 404)

    # Vertical corrugated trapezoidal ribbing (16 crisp ribs across U)
    ribs = 16.0
    rib_phase = (u * ribs) % 1.0
    # Trapezoidal corrugated sheet profile: flat crests & valleys with sloped walls
    rib_h = clamp01(1.0 - np.abs(rib_phase - 0.5) * 4.2 + 0.55)
    rib_h = rib_h * rib_h * (3.0 - 2.0 * rib_h)
    # Slight directional micro-denting on ribs
    rib_dent = (fbm_broad - 0.5) * 0.14
    corrug_h = clamp01(rib_h * 0.72 + 0.14 + rib_dent)

    # Staggered riveted sheet-metal panel seams (2 horizontal x 2 vertical panels)
    panel_row = np.floor(v * 2.0).astype(np.int32)
    u_stagger = (u + panel_row * 0.5) % 1.0
    seam_v_dist = np.minimum(v * 2.0 % 1.0, 1.0 - (v * 2.0 % 1.0))
    seam_u_dist = np.minimum(u_stagger * 2.0 % 1.0, 1.0 - (u_stagger * 2.0 % 1.0))
    seam_h_groove = 1.0 - smoothstep(0.008, 0.022, seam_v_dist)
    seam_v_groove = 1.0 - smoothstep(0.006, 0.018, seam_u_dist)
    seam_groove = np.maximum(seam_h_groove, seam_v_groove)

    # Overlapping lip shadow right beneath horizontal sheet lap seam
    lap_shadow = smoothstep(0.014, 0.055, (v * 2.0) % 1.0)
    lap_shadow = (1.0 - lap_shadow) * smoothstep(0.005, 0.016, (v * 2.0) % 1.0)

    # Rivet rows along horizontal seams (32 rivets across U, placed above & below lap)
    riv_u = ((u * 32.0) % 1.0) - 0.5
    riv_v_top = ((v * 2.0) % 1.0) - 0.048
    riv_v_bot = ((v * 2.0) % 1.0) - 0.952
    d_riv_t = np.sqrt((riv_u / 32.0) ** 2 + (riv_v_top / 2.0) ** 2)
    d_riv_b = np.sqrt((riv_u / 32.0) ** 2 + (riv_v_bot / 2.0) ** 2)
    d_riv = np.minimum(d_riv_t, d_riv_b)
    rivet_dome = 1.0 - smoothstep(0.0045, 0.0078, d_riv)
    rivet_ao = (1.0 - smoothstep(0.0070, 0.0125, d_riv)) * (1.0 - rivet_dome)

    # Per-panel iron variation (galvanized blue-charcoal vs warm weathered gunmetal)
    panel_id = (panel_row * 2 + np.floor(u_stagger * 2.0).astype(np.int32)) % 4
    panel_tint = np.where(panel_id == 0, 1.04, np.where(panel_id == 1, 0.93, np.where(panel_id == 2, 0.98, 1.07)))

    # Chipped faded industrial yellow-amber hazard paint band near lower panel quarter
    paint_band_v = (1.0 - smoothstep(0.09, 0.14, np.abs(((v * 2.0) % 1.0) - 0.78)))
    # Subtle diagonal wear / chipped paint islands
    paint_chip = smoothstep(0.42, 0.56, fbm_paint * 0.72 + fbm_fine * 0.28)
    paint_mask = paint_band_v * paint_chip * (1.0 - seam_groove)
    # Paint also shows a faded weathered industrial coat on upper-left panel
    amber_wash_mask = (panel_id == 1).astype(np.float32) * smoothstep(0.48, 0.64, fbm_paint) * 0.45

    # Oxidized burnt-rust patches + downward rust drips from horizontal seams & rivets
    drip_from_seam = np.exp(-((v * 2.0) % 1.0) * 6.5) * smoothstep(0.32, 0.76, fbm_streaks)
    rust_field = fbm_broad * 0.52 + fbm_streaks * 0.30 + fbm_fine * 0.18 + drip_from_seam * 0.42 + seam_groove * 0.35
    rust_mask = smoothstep(0.50, 0.74, rust_field)
    deep_rust_mask = smoothstep(0.64, 0.86, rust_field)

    # Dark oily grime streaks dripping vertically from seams
    oil_mask = smoothstep(0.60, 0.84, fbm_streaks * 0.75 + fbm_fine * 0.25) * (0.35 + 0.65 * np.exp(-((v * 2.0) % 1.0) * 3.8))

    # --- Albedo Color Composition ---
    # Cool steel-charcoal iron base so Blade Runner warm-sun vs cool-teal contrast sings!
    iron_r = (0.31 + (fbm_fine - 0.5) * 0.08) * panel_tint
    iron_g = (0.34 + (fbm_fine - 0.5) * 0.08) * panel_tint
    iron_b = (0.37 + (fbm_fine - 0.5) * 0.08) * panel_tint

    # Subtle rib directional shading baked gently (creasts slightly brighter brushed steel, valleys darker)
    rib_shade = 0.80 + 0.28 * rib_h
    r = iron_r * rib_shade
    g = iron_g * rib_shade
    b = iron_b * rib_shade

    # Chipped industrial yellow-amber paint
    haz_r = 0.76 * (0.86 + 0.24 * fbm_fine) * rib_shade
    haz_g = 0.54 * (0.86 + 0.24 * fbm_fine) * rib_shade
    haz_b = 0.20 * (0.86 + 0.24 * fbm_fine) * rib_shade
    r = lerp(r, haz_r, np.maximum(paint_mask * 0.88, amber_wash_mask * 0.42))
    g = lerp(g, haz_g, np.maximum(paint_mask * 0.88, amber_wash_mask * 0.42))
    b = lerp(b, haz_b, np.maximum(paint_mask * 0.88, amber_wash_mask * 0.42))

    # Oxidized burnt-copper & deep iron-oxide rust
    rust_r = lerp(0.52, 0.30, deep_rust_mask) * (0.85 + 0.30 * fbm_fine) * (0.86 + 0.18 * rib_h)
    rust_g = lerp(0.25, 0.14, deep_rust_mask) * (0.85 + 0.30 * fbm_fine) * (0.86 + 0.18 * rib_h)
    rust_b = lerp(0.14, 0.09, deep_rust_mask) * (0.85 + 0.30 * fbm_fine) * (0.86 + 0.18 * rib_h)
    r = lerp(r, rust_r, rust_mask * 0.90)
    g = lerp(g, rust_g, rust_mask * 0.90)
    b = lerp(b, rust_b, rust_mask * 0.90)

    # Scratched bare metal edge highlight right along rib crests
    crest_wear = smoothstep(0.84, 0.98, rib_h) * (1.0 - rust_mask * 0.7) * smoothstep(0.45, 0.78, fbm_fine)
    r = lerp(r, 0.62, crest_wear * 0.45)
    g = lerp(g, 0.64, crest_wear * 0.45)
    b = lerp(b, 0.68, crest_wear * 0.45)

    # Dark seam recesses, lap shadow, and rivet details
    r = lerp(r, 0.08, seam_groove * 0.85)
    g = lerp(g, 0.07, seam_groove * 0.85)
    b = lerp(b, 0.07, seam_groove * 0.85)
    r *= (1.0 - lap_shadow * 0.38) * (1.0 - rivet_ao * 0.45)
    g *= (1.0 - lap_shadow * 0.38) * (1.0 - rivet_ao * 0.45)
    b *= (1.0 - lap_shadow * 0.38) * (1.0 - rivet_ao * 0.45)
    r = lerp(r, 0.56, rivet_dome * 0.65)
    g = lerp(g, 0.54, rivet_dome * 0.65)
    b = lerp(b, 0.52, rivet_dome * 0.65)

    # Oily vertical grime drips
    r = lerp(r, 0.09, oil_mask * 0.55)
    g = lerp(g, 0.085, oil_mask * 0.55)
    b = lerp(b, 0.08, oil_mask * 0.55)

    # --- Heightfield for Normal Map ---
    height = (
        corrug_h * 0.68
        + paint_mask * 0.045
        + rivet_dome * 0.22
        - seam_groove * 0.28
        + (fbm_fine - 0.5) * (0.06 + rust_mask * 0.12)
    )
    normal_rgb = height_to_normal_rgb(height, strength=4.2)

    # --- Roughness Map ---
    rough = np.full((s, s), 0.48, dtype=np.float32)
    rough = lerp(rough, 0.62, paint_mask)
    rough = lerp(rough, 0.89, rust_mask)
    rough = lerp(rough, 0.30, oil_mask * 0.65)
    rough = lerp(rough, 0.28, crest_wear * 0.75)
    rough = lerp(rough, 0.34, rivet_dome * 0.60)
    rough = clamp01(rough + (fbm_fine - 0.5) * 0.08)

    save_rgb_png(OUT_DIR / "d07_rusted_corrugated_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "d07_rusted_corrugated_normal.png", normal_rgb)
    save_gray_png(OUT_DIR / "d07_rusted_corrugated_rough.png", to_gray_u8(rough))


# ==============================================================================
# 2. SUN-BAKED DUSTY CRACKED HIGHWAY CONCRETE VIADUCT
# ==============================================================================
def generate_cracked_viaduct() -> None:
    s = SIZE
    u = (np.arange(s, dtype=np.float32) / float(s))[None, :]
    v = (np.arange(s, dtype=np.float32) / float(s))[:, None]

    fbm_macro = periodic_fbm(s, 4, 4, 4, 501)
    fbm_med = periodic_fbm(s, 12, 12, 4, 602)
    fbm_grain = periodic_fbm(s, 48, 48, 3, 703)
    fbm_dust = periodic_fbm(s, 6, 6, 4, 804)
    warp_u = (periodic_fbm(s, 8, 8, 3, 905) - 0.5) * 0.09
    warp_v = (periodic_fbm(s, 8, 8, 3, 906) - 0.5) * 0.09

    # Crisp 2x2 highway concrete slab expansion joints
    slab_u = (u * 2.0) % 1.0
    slab_v = (v * 2.0) % 1.0
    ex = np.minimum(slab_u, 1.0 - slab_u)
    ey = np.minimum(slab_v, 1.0 - slab_v)
    edge_d = np.minimum(ex, ey)
    # Slight organic concrete edge chipping along expansion joints
    chip_wob = (fbm_grain - 0.5) * 0.008
    joint_groove = 1.0 - smoothstep(0.006, 0.018, edge_d + chip_wob)
    joint_bevel = smoothstep(0.012, 0.032, edge_d + chip_wob) * (1.0 - smoothstep(0.032, 0.055, edge_d + chip_wob))

    # Per-slab subtle tonal variation
    slab_id = (np.floor(v * 2.0).astype(np.int32) * 2 + np.floor(u * 2.0).astype(np.int32)) % 4
    slab_tone = np.where(slab_id == 0, 1.03, np.where(slab_id == 1, 0.96, np.where(slab_id == 2, 0.98, 1.02)))

    # Jagged Voronoi concrete stress fractures
    vor_edge, _ = periodic_voronoi_edges(s, 6, 1007, warp_u, warp_v)
    crack_zone = smoothstep(0.36, 0.72, fbm_med)
    crack_deep = (1.0 - smoothstep(0.006, 0.026, vor_edge)) * crack_zone
    crack_rim = (1.0 - smoothstep(0.022, 0.052, vor_edge)) * (1.0 - crack_deep) * crack_zone

    # Spalled concrete chip pockets exposing hints of rusted steel rebar grid!
    spall_field = fbm_med * 0.65 + fbm_macro * 0.35 + (1.0 - smoothstep(0.0, 0.14, edge_d)) * 0.20
    spall_pit = smoothstep(0.77, 0.85, spall_field)
    rebar_u = 1.0 - smoothstep(0.06, 0.13, np.abs(((u * 14.0) % 1.0) - 0.5))
    rebar_v = 1.0 - smoothstep(0.06, 0.13, np.abs(((v * 14.0) % 1.0) - 0.5))
    rebar_mesh = np.maximum(rebar_u, rebar_v) * spall_pit

    # Subtle twin tire tracks running along U + dark motor-oil blotches
    tire_a = np.exp(-(((v - 0.28) / 0.10) ** 2))
    tire_b = np.exp(-(((v - 0.72) / 0.10) ** 2))
    tire_tracks = (tire_a + tire_b) * (0.55 + 0.45 * periodic_fbm(s, 4, 16, 3, 1108)) * 0.42
    oil_stains = smoothstep(0.67, 0.83, periodic_fbm(s, 7, 7, 4, 1209)) * (0.35 + 0.65 * (tire_a + tire_b))

    # Warm sun-baked dust settling into recesses and low-traffic zones
    dust_mask = smoothstep(0.42, 0.80, fbm_dust) * (1.0 - tire_tracks * 0.65)

    # --- Albedo Color Composition ---
    # Neutral warm-stone concrete so world sun & cool shadow bounce separate cleanly (NOT muddy brown!)
    base_val = (0.42 + (fbm_macro - 0.5) * 0.12 + (fbm_grain - 0.5) * 0.11) * slab_tone
    r = base_val * 1.04
    g = base_val * 0.99
    b = base_val * 0.93

    # Warm sandy-ochre dust drifts
    r = lerp(r, 0.56, dust_mask * 0.32)
    g = lerp(g, 0.44, dust_mask * 0.32)
    b = lerp(b, 0.33, dust_mask * 0.32)

    # Sun-bleached chipped bevel highlights along expansion joints & crack rims
    edge_hi = np.maximum(joint_bevel * 0.45, crack_rim * 0.35)
    r = lerp(r, 0.62, edge_hi)
    g = lerp(g, 0.57, edge_hi)
    b = lerp(b, 0.50, edge_hi)

    # Tire track rubber/soot darkening & dark motor-oil blotches
    r *= (1.0 - tire_tracks * 0.28)
    g *= (1.0 - tire_tracks * 0.29)
    b *= (1.0 - tire_tracks * 0.28)
    r = lerp(r, 0.13, oil_stains * 0.68)
    g = lerp(g, 0.12, oil_stains * 0.68)
    b = lerp(b, 0.115, oil_stains * 0.68)

    # Spalled cavity & rusted rebar bars
    r = lerp(r, 0.17, spall_pit * 0.78)
    g = lerp(g, 0.15, spall_pit * 0.78)
    b = lerp(b, 0.14, spall_pit * 0.78)
    r = lerp(r, 0.44, rebar_mesh * 0.85)
    g = lerp(g, 0.22, rebar_mesh * 0.85)
    b = lerp(b, 0.14, rebar_mesh * 0.85)

    # Crisp dark expansion tar joints & deep stress cracks
    crevice = clamp01(joint_groove * 0.90 + crack_deep * 0.92)
    r = lerp(r, 0.09, crevice)
    g = lerp(g, 0.08, crevice)
    b = lerp(b, 0.075, crevice)

    # --- Heightfield for Normal Map ---
    height = (
        0.55
        + (fbm_macro - 0.5) * 0.08
        + (fbm_grain - 0.5) * 0.14
        + joint_bevel * 0.04
        - joint_groove * 0.38
        - crack_deep * 0.34
        - spall_pit * 0.28
        + rebar_mesh * 0.18
    )
    normal_rgb = height_to_normal_rgb(height, strength=4.0)

    # --- Roughness Map (Dry dusty concrete 0.78..0.95, oil stains 0.42..0.55) ---
    rough = 0.85 + (fbm_grain - 0.5) * 0.12 + dust_mask * 0.06
    rough = lerp(rough, 0.44, oil_stains * 0.82)
    rough = lerp(rough, 0.52, rebar_mesh * 0.70)
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "d07_cracked_viaduct_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "d07_cracked_viaduct_normal.png", normal_rgb)
    save_gray_png(OUT_DIR / "d07_cracked_viaduct_rough.png", to_gray_u8(rough))


# ==============================================================================
# 3. PERFORATED DIAMOND-PLATE / EXPANDED-STEEL INDUSTRIAL CATWALK GRATE
# ==============================================================================
def generate_industrial_grate() -> None:
    s = SIZE
    u = (np.arange(s, dtype=np.float32) / float(s))[None, :]
    v = (np.arange(s, dtype=np.float32) / float(s))[:, None]

    fbm_rust = periodic_fbm(s, 8, 8, 4, 1301)
    fbm_fine = periodic_fbm(s, 32, 32, 3, 1402)

    # Heavy bolted steel catwalk frame border around each 2x2 grate panel
    pu = (u * 2.0) % 1.0
    pv = (v * 2.0) % 1.0
    frame_d = np.minimum(np.minimum(pu, 1.0 - pu), np.minimum(pv, 1.0 - pv))
    frame_bar = 1.0 - smoothstep(0.055, 0.072, frame_d)
    frame_seam = 1.0 - smoothstep(0.008, 0.018, frame_d)

    # Corner hex bolts on the frame bar
    bu = np.minimum(pu, 1.0 - pu) - 0.036
    bv = np.minimum(pv, 1.0 - pv) - 0.036
    bolt_d = np.sqrt(bu * bu + bv * bv)
    bolt_head = 1.0 - smoothstep(0.012, 0.020, bolt_d)

    # Expanded-steel diamond mesh lattice (16x16 crisp diagonal diamond cells!)
    freq = 16.0
    du = ((u + v) * freq) % 1.0
    dv = ((u - v) * freq) % 1.0
    dist_bar_a = np.minimum(du, 1.0 - du)
    dist_bar_b = np.minimum(dv, 1.0 - dv)
    min_bar_d = np.minimum(dist_bar_a, dist_bar_b)

    # Solid steel mesh ribs vs recessed dark perforated diamond holes
    mesh_rib = 1.0 - smoothstep(0.14, 0.22, min_bar_d)
    rib_crest = 1.0 - smoothstep(0.04, 0.11, min_bar_d)
    hole_recess = smoothstep(0.21, 0.30, min_bar_d) * (1.0 - frame_bar)

    # Raised alternating diamond-plate grip treads stamped on the solid frame & crossings
    cross_node = (1.0 - smoothstep(0.10, 0.20, dist_bar_a)) * (1.0 - smoothstep(0.10, 0.20, dist_bar_b))
    solid_metal = clamp01(np.maximum(frame_bar, mesh_rib))

    # Brushed worn steel along top crests & center walk wear strip
    walk_wear = np.exp(-(((v - 0.5) / 0.28) ** 2)) * 0.55 + 0.25
    brushed_wear = clamp01((rib_crest * 0.72 + cross_node * 0.45 + frame_bar * 0.35) * walk_wear * (0.7 + 0.3 * fbm_fine))

    # Rust settling in recesses & around frame welds
    rust_mask = smoothstep(0.46, 0.76, fbm_rust * 0.70 + (1.0 - rib_crest) * 0.35 + fbm_fine * 0.15) * (1.0 - brushed_wear * 0.65)

    # --- Albedo Color Composition ---
    # Deep shadowed dark steel inside perforations
    r = np.full((s, s), 0.055, dtype=np.float32)
    g = np.full((s, s), 0.062, dtype=np.float32)
    b = np.full((s, s), 0.072, dtype=np.float32)

    # Gunmetal industrial steel bars
    steel_r = 0.28 + (fbm_fine - 0.5) * 0.08
    steel_g = 0.31 + (fbm_fine - 0.5) * 0.08
    steel_b = 0.35 + (fbm_fine - 0.5) * 0.08
    r = lerp(r, steel_r, solid_metal)
    g = lerp(g, steel_g, solid_metal)
    b = lerp(b, steel_b, solid_metal)

    # Rusty oxidized steel in crevices and low-wear corners
    r = lerp(r, 0.46 * (0.85 + 0.3 * fbm_fine), rust_mask * solid_metal * 0.78)
    g = lerp(g, 0.22 * (0.85 + 0.3 * fbm_fine), rust_mask * solid_metal * 0.78)
    b = lerp(b, 0.13 * (0.85 + 0.3 * fbm_fine), rust_mask * solid_metal * 0.78)

    # Bright worn brushed-metal edges on raised diamond treads & bolts
    r = lerp(r, 0.66, brushed_wear * 0.68)
    g = lerp(g, 0.69, brushed_wear * 0.68)
    b = lerp(b, 0.74, brushed_wear * 0.68)
    r = lerp(r, 0.72, bolt_head * 0.85)
    g = lerp(g, 0.73, bolt_head * 0.85)
    b = lerp(b, 0.75, bolt_head * 0.85)

    # Crisp panel seam cut
    r = lerp(r, 0.04, frame_seam * 0.90)
    g = lerp(g, 0.04, frame_seam * 0.90)
    b = lerp(b, 0.045, frame_seam * 0.90)

    # --- Heightfield for Normal Map ---
    height = (
        0.15
        + solid_metal * 0.45
        + rib_crest * 0.16
        + cross_node * 0.12
        + frame_bar * 0.10
        + bolt_head * 0.20
        - hole_recess * 0.15
        - frame_seam * 0.35
        + (fbm_fine - 0.5) * 0.04
    )
    normal_rgb = height_to_normal_rgb(height, strength=4.6)

    # --- Roughness Map ---
    rough = np.full((s, s), 0.92, dtype=np.float32)  # dark perforated recesses matte
    rough = lerp(rough, 0.52, solid_metal)
    rough = lerp(rough, 0.86, rust_mask * solid_metal)
    rough = lerp(rough, 0.27, brushed_wear * 0.85)
    rough = lerp(rough, 0.30, bolt_head * 0.85)
    rough = clamp01(rough + (fbm_fine - 0.5) * 0.06)

    save_rgb_png(OUT_DIR / "d07_industrial_grate_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "d07_industrial_grate_normal.png", normal_rgb)
    save_gray_png(OUT_DIR / "d07_industrial_grate_rough.png", to_gray_u8(rough))


# ==============================================================================
# 4. MONUMENTAL RIBBED BRUTALIST VIADUCT CONCRETE PIERS
# ==============================================================================
def generate_concrete_pillar() -> None:
    s = SIZE
    u = (np.arange(s, dtype=np.float32) / float(s))[None, :]
    v = (np.arange(s, dtype=np.float32) / float(s))[:, None]

    fbm_macro = periodic_fbm(s, 6, 6, 4, 1501)
    fbm_streaks = periodic_fbm(s, 28, 3, 4, 1602)
    fbm_fine = periodic_fbm(s, 40, 40, 3, 1703)

    # Vertical brutalist board-formed concrete ribs (12 ribs across U)
    rib_u = (u * 12.0) % 1.0
    rib_edge = np.minimum(rib_u, 1.0 - rib_u)
    flute_groove = 1.0 - smoothstep(0.04, 0.14, rib_edge)
    flute_face = smoothstep(0.08, 0.18, rib_edge)

    # Horizontal concrete lift-pour joints (2 pours per tile)
    pour_v = (v * 2.0) % 1.0
    pour_edge = np.minimum(pour_v, 1.0 - pour_v)
    pour_joint = 1.0 - smoothstep(0.008, 0.022, pour_edge)

    # Recessed circular formwork tie-bolt holes + steel tie-washer rings (4 across U x 2 across V)
    tie_u = ((u * 4.0 + 0.5) % 1.0) - 0.5
    tie_v = ((v * 2.0 + 0.5) % 1.0) - 0.5
    d_tie = np.sqrt((tie_u / 4.0) ** 2 + (tie_v / 2.0) ** 2)
    tie_hole = 1.0 - smoothstep(0.011, 0.016, d_tie)
    tie_bolt_ring = (1.0 - smoothstep(0.016, 0.024, d_tie)) * (1.0 - tie_hole)

    # Vertical smog/rain grime streaks dripping down from horizontal pour joints & tie-bolts
    drip_pour = np.exp(-pour_v * 4.2) * smoothstep(0.36, 0.78, fbm_streaks)
    drip_below_tie = (
        np.exp(-(((tie_u) ** 2) / 0.008))
        * smoothstep(0.0, 0.04, tie_v + 0.02)
        * np.exp(-np.maximum(0.0, tie_v) * 4.5)
        * (0.65 + 0.35 * fbm_streaks)
    )
    smog_streak = clamp01(drip_pour * 0.85 + drip_below_tie * 0.90 + smoothstep(0.62, 0.88, fbm_streaks) * 0.35)

    # Subtle weathered stenciled industrial bay band + crisp stenciled "07" bay code
    stencil_band = (1.0 - smoothstep(0.024, 0.032, np.abs(v - 0.34))) * smoothstep(0.28, 0.62, fbm_fine)
    stencil_mask = np.zeros((s, s), dtype=np.float32)
    glyph_0 = [
        " ### ",
        "## ##",
        "#   #",
        "#   #",
        "#   #",
        "## ##",
        " ### ",
    ]
    glyph_7 = [
        "#####",
        "   ##",
        "  ## ",
        "  #  ",
        " ##  ",
        " #   ",
        " #   ",
    ]
    _draw_stencil_digit(stencil_mask, glyph_0, 214, 108, 6)
    _draw_stencil_digit(stencil_mask, glyph_7, 256, 108, 6)
    stencil_wear = smoothstep(0.20, 0.56, fbm_fine * 0.65 + fbm_macro * 0.35)
    stencil_final = stencil_mask * stencil_wear * (0.55 + 0.45 * flute_face) * 0.78

    # --- Albedo Color Composition ---
    # Cool-neutral brutalist concrete (slate-sandstone balance so amber sun lights warm edges & teal fills shadow!)
    c_val = 0.44 + (fbm_macro - 0.5) * 0.10 + (fbm_fine - 0.5) * 0.10
    rib_shade = 0.86 + 0.18 * flute_face
    r = c_val * 1.01 * rib_shade
    g = c_val * 0.99 * rib_shade
    b = c_val * 0.97 * rib_shade

    # Stenciled faded industrial ochre/amber bay stripe & "07" stencil
    r = lerp(r, 0.72, stencil_band * 0.55)
    g = lerp(g, 0.50, stencil_band * 0.55)
    b = lerp(b, 0.22, stencil_band * 0.55)
    r = lerp(r, 0.78, stencil_final)
    g = lerp(g, 0.64, stencil_final)
    b = lerp(b, 0.38, stencil_final)

    # Vertical smog/soot/rain streaks
    r = lerp(r, 0.16, smog_streak * 0.62)
    g = lerp(g, 0.15, smog_streak * 0.62)
    b = lerp(b, 0.15, smog_streak * 0.62)

    # Weathered rusted steel tie-bolt washer rings & dark tie-holes
    r = lerp(r, 0.42, tie_bolt_ring * 0.85)
    g = lerp(g, 0.28, tie_bolt_ring * 0.85)
    b = lerp(b, 0.20, tie_bolt_ring * 0.85)
    r = lerp(r, 0.08, np.maximum(tie_hole, pour_joint) * 0.88)
    g = lerp(g, 0.075, np.maximum(tie_hole, pour_joint) * 0.88)
    b = lerp(b, 0.075, np.maximum(tie_hole, pour_joint) * 0.88)

    # --- Heightfield for Normal Map ---
    height = (
        0.58
        - flute_groove * 0.28
        - pour_joint * 0.34
        - tie_hole * 0.42
        + tie_bolt_ring * 0.12
        + (fbm_macro - 0.5) * 0.06
        + (fbm_fine - 0.5) * 0.10
    )
    normal_rgb = height_to_normal_rgb(height, strength=3.8)

    # --- Roughness Map ---
    rough = 0.84 + (fbm_fine - 0.5) * 0.10
    rough = lerp(rough, 0.64, smog_streak * 0.65)
    rough = lerp(rough, 0.42, tie_bolt_ring * 0.80)
    rough = clamp01(rough)

    save_rgb_png(OUT_DIR / "d07_concrete_pillar_albedo.png", to_rgb_u8(r, g, b))
    save_rgb_png(OUT_DIR / "d07_concrete_pillar_normal.png", normal_rgb)
    save_gray_png(OUT_DIR / "d07_concrete_pillar_rough.png", to_gray_u8(rough))


def main() -> None:
    t0 = time.perf_counter()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generate_rusted_corrugated()
    generate_cracked_viaduct()
    generate_industrial_grate()
    generate_concrete_pillar()
    dt = time.perf_counter() - t0
    files = sorted(p.name for p in OUT_DIR.glob("*.png"))
    print(f"Generated {len(files)} seamless {SIZE}x{SIZE} PBR maps in {OUT_DIR.relative_to(ROOT_DIR)} ({dt:.2f}s):")
    for f in files:
        print(f"  - {f}")


if __name__ == "__main__":
    main()
