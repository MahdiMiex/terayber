#!/usr/bin/env python3
"""
Fix Pass B — Seamless 512x512 Painterly Tileable Japanese PBR Texture Generator
for Cloudhaven Sky-Citadel (Zone 4).

Generates Albedo + Normal + Roughness PNG sets in assets/textures/cloudhaven/:
  1. ishigaki_stone_{albedo,normal,rough}.png      — Interlocking chiseled trapezoidal Japanese castle granite stonework + crevice moss
  2. flagstone_path_{albedo,normal,rough}.png      — Hand-dressed Kyoto pearl-granite temple flagstones & stair treads
  3. machiya_plaster_wood_{albedo,normal,rough}.png — Bright cream-white Shikkui lime plaster framed by dark-cedar timber beams & koshi lattice
  4. kawara_roof_{albedo,normal,rough}.png         — Fluted slate-indigo Kawara ceramic roof tiles with sunlit ridges & white eave end-caps

Pure Python stdlib only (zlib + struct + math + random). All maps wrap seamlessly in U and V.
"""

from __future__ import annotations

import math
import random
import struct
import time
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "textures" / "cloudhaven"
SIZE = 512


def clamp01(v: float) -> float:
    return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)


def smoothstep(e0: float, e1: float, x: float) -> float:
    if e1 == e0:
        return 0.0
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3.0 - 2.0 * t)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def make_periodic_noise_grid(period: int, seed: int) -> List[float]:
    rng = random.Random(seed)
    return [rng.random() for _ in range(period * period)]


def sample_periodic_noise(grid: List[float], period: int, u: float, v: float) -> float:
    """Bilinear smoothstep periodic noise for u, v in [0, 1)."""
    x = (u % 1.0) * period
    y = (v % 1.0) * period
    x0 = int(x) % period
    y0 = int(y) % period
    x1 = (x0 + 1) % period
    y1 = (y0 + 1) % period
    fx = x - math.floor(x)
    fy = y - math.floor(y)
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    p00 = grid[y0 * period + x0]
    p10 = grid[y0 * period + x1]
    p01 = grid[y1 * period + x0]
    p11 = grid[y1 * period + x1]
    return (p00 + (p10 - p00) * ux) * (1.0 - uy) + (p01 + (p11 - p01) * ux) * uy


def precompute_fbm_map(size: int, base_period: int, octaves: int, seed: int) -> List[float]:
    """Precomputes a seamless tileable fBm float map of size x size in [0, 1]."""
    grids = []
    amp = 0.5
    total_amp = 0.0
    for o in range(octaves):
        per = base_period * (1 << o)
        grids.append((make_periodic_noise_grid(per, seed + o * 97), per, amp))
        total_amp += amp
        amp *= 0.5

    inv_size = 1.0 / size
    out = [0.0] * (size * size)
    for y in range(size):
        v = y * inv_size
        row_off = y * size
        for x in range(size):
            u = x * inv_size
            val = 0.0
            for grid, per, a in grids:
                fx = u * per
                fy = v * per
                x0 = int(fx) % per
                y0 = int(fy) % per
                x1 = (x0 + 1) % per
                y1 = (y0 + 1) % per
                tx = fx - int(fx)
                ty = fy - int(fy)
                ux = tx * tx * (3.0 - 2.0 * tx)
                uy = ty * ty * (3.0 - 2.0 * ty)
                r0 = y0 * per
                r1 = y1 * per
                p00 = grid[r0 + x0]
                p10 = grid[r0 + x1]
                p01 = grid[r1 + x0]
                p11 = grid[r1 + x1]
                val += ((p00 + (p10 - p00) * ux) * (1.0 - uy) + (p01 + (p11 - p01) * ux) * uy) * a
            out[row_off + x] = val / total_amp
    return out


def save_rgb_png(path: Path, size: int, rgb_bytes: bytearray) -> None:
    """Fast lossless RGB PNG writer."""
    path.parent.mkdir(parents=True, exist_ok=True)
    stride = size * 3
    raw = bytearray(size * (stride + 1))
    dst = 0
    src = 0
    for _ in range(size):
        raw[dst] = 0  # Filter None
        raw[dst + 1:dst + 1 + stride] = rgb_bytes[src:src + stride]
        dst += stride + 1
        src += stride

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)  # Color type 2 = RGB
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_gray_png(path: Path, size: int, gray_bytes: bytearray) -> None:
    """Fast lossless Grayscale PNG writer (ideal for Roughness maps)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray(size * (size + 1))
    dst = 0
    src = 0
    for _ in range(size):
        raw[dst] = 0
        raw[dst + 1:dst + 1 + size] = gray_bytes[src:src + size]
        dst += size + 1
        src += size

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 0, 0, 0, 0)  # Color type 0 = Grayscale
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def height_to_normal_rgb(height: List[float], size: int, strength: float = 3.2) -> bytearray:
    """Converts a tileable heightfield [0..1] into a seamless OpenGL tangent-space Normal map RGB bytearray."""
    out = bytearray(size * size * 3)
    mask = size - 1  # size is 512 (power of 2)
    idx3 = 0
    for y in range(size):
        ym1 = ((y - 1) & mask) * size
        y0 = y * size
        yp1 = ((y + 1) & mask) * size
        for x in range(size):
            xm1 = (x - 1) & mask
            xp1 = (x + 1) & mask
            # Sobel 3x3 periodic gradient
            tl = height[ym1 + xm1]
            tc = height[ym1 + x]
            tr = height[ym1 + xp1]
            ml = height[y0 + xm1]
            mr = height[y0 + xp1]
            bl = height[yp1 + xm1]
            bc = height[yp1 + x]
            br = height[yp1 + xp1]
            dx = ((tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)) * strength
            dy = ((bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)) * strength
            nx = -dx
            ny = -dy
            nz = 1.0
            inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            out[idx3] = max(0, min(255, int((nx * inv_len * 0.5 + 0.5) * 255.0)))
            out[idx3 + 1] = max(0, min(255, int((ny * inv_len * 0.5 + 0.5) * 255.0)))
            out[idx3 + 2] = max(0, min(255, int((nz * inv_len * 0.5 + 0.5) * 255.0)))
            idx3 += 3
    return out


# ==============================================================================
# 1. ISHIGAKI STONEWORK (Traditional Japanese Castle Trapezoidal Granite Masonry)
# ==============================================================================
def generate_ishigaki_stone() -> None:
    s = SIZE
    fbm_broad = precompute_fbm_map(s, 8, 4, 101)
    fbm_fine = precompute_fbm_map(s, 32, 3, 202)
    fbm_moss = precompute_fbm_map(s, 10, 4, 303)

    # 6 interlocking horizontal courses with slightly undulating course seams and trapezoidal vertical joints
    num_rows = 6
    rng = random.Random(4109)

    # Define row heights summing to 1.0
    raw_h = [1.0 + rng.uniform(-0.14, 0.16) for _ in range(num_rows)]
    h_sum = sum(raw_h)
    row_bounds = [0.0]
    acc = 0.0
    for rh in raw_h:
        acc += rh / h_sum
        row_bounds.append(acc)
    row_bounds[-1] = 1.0

    # For each row, define stones with angled trapezoidal joints and warm/cool granite palettes
    # Palette: harmonious Ghibli cool blue-gray granite & warm sandstone-granite
    stone_palette = [
        (0.56, 0.61, 0.67),  # cool slate granite
        (0.64, 0.67, 0.71),  # sunlit pearl granite
        (0.49, 0.55, 0.62),  # deeper castle blue-gray
        (0.68, 0.65, 0.60),  # warm sandstone-granite
        (0.61, 0.60, 0.57),  # neutral Kyoto granite
        (0.72, 0.70, 0.65),  # bright sunlit limestone-granite
        (0.54, 0.58, 0.62),  # weathered slate
    ]

    row_stones: List[List[Tuple[float, float, float, float, Tuple[float, float, float], float]]] = []
    for r in range(num_rows):
        n_cols = 4 if (r % 2 == 0) else 5
        offset = rng.uniform(0.0, 1.0 / n_cols)
        raw_w = [1.0 + rng.uniform(-0.20, 0.22) for _ in range(n_cols)]
        w_sum = sum(raw_w)
        joints: List[Tuple[float, float]] = []
        ax = offset
        for rw in raw_w:
            joints.append((ax % 1.0, rng.uniform(-0.026, 0.026)))
            ax += rw / w_sum
        joints.sort(key=lambda item: item[0])
        stones = []
        for ci in range(n_cols):
            x0, sl0 = joints[ci]
            x1, sl1 = joints[(ci + 1) % n_cols]
            if x1 <= x0:
                x1 += 1.0
            col = stone_palette[rng.randrange(len(stone_palette))]
            tone = rng.uniform(0.93, 1.07)
            stones.append((x0, x1, sl0, sl1, col, tone))
        row_stones.append(stones)

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            nb = fbm_broad[idx]
            nf = fbm_fine[idx]
            nm = fbm_moss[idx]

            # Subtle organic wobble on horizontal course seams (strictly periodic in u!)
            v_wobble = (v + math.sin(u * math.tau * 2.0) * 0.006 + (nb - 0.5) * 0.014) % 1.0

            # Find row
            r_idx = 0
            for r in range(num_rows):
                if row_bounds[r] <= v_wobble < row_bounds[r + 1]:
                    r_idx = r
                    break
            y0 = row_bounds[r_idx]
            y1 = row_bounds[r_idx + 1]
            row_h = max(0.01, y1 - y0)
            local_v = (v_wobble - y0) / row_h  # 0..1 within row

            # Distance to horizontal seams
            dy_top = local_v * row_h
            dy_bot = (1.0 - local_v) * row_h
            d_horiz = min(dy_top, dy_bot)

            # Find stone within row (accounting for trapezoidal slant & horizontal wrap)
            stones = row_stones[r_idx]
            u_wobble = (u + (nf - 0.5) * 0.008) % 1.0
            found_stone = stones[0]
            d_vert = 0.05
            u_rel = 0.5
            for st in stones:
                sx0, sx1, sl0, sl1, scol, stone_tone = st
                # Slanted left & right boundaries at this local_v
                lx = sx0 + (local_v - 0.5) * sl0
                rx = sx1 + (local_v - 0.5) * sl1
                # Test u_wobble and u_wobble + 1.0 for wrap-around stone
                uu = u_wobble
                if uu < lx and uu + 1.0 <= rx + 0.001:
                    uu += 1.0
                elif uu > rx and uu - 1.0 >= lx - 0.001:
                    uu -= 1.0
                if lx <= uu <= rx:
                    found_stone = st
                    d_vert = min(uu - lx, rx - uu)
                    u_rel = (uu - lx) / max(0.001, rx - lx)
                    break

            d_edge = min(d_horiz, d_vert)
            # Soft rounded corners where vertical and horizontal joints meet
            corner_chamfer = math.hypot(max(0.0, 0.015 - d_horiz), max(0.0, 0.015 - d_vert))
            mortar_d = d_edge - corner_chamfer * 0.30

            mortar_mask = 1.0 - smoothstep(0.0035, 0.0105, mortar_d)
            bevel = smoothstep(0.007, 0.026, mortar_d)

            # Natural hand-dressed painterly granite grain (NO repeating wave stripes!)
            speckle = (nf - 0.5) * 0.11 + (nb - 0.5) * 0.14
            micro_chip = (math.sin((u * 18.0 + nb * 6.0) * math.tau) * math.cos((v * 14.0 + nf * 5.0) * math.tau)) * 0.018
            face_var = speckle + micro_chip

            # Top-left sunlit bevel lift & bottom-right cool sky-blue shadow on each chiseled block
            sun_bevel = (1.0 - local_v) * 0.09 - local_v * 0.07 + (0.5 - u_rel) * 0.045

            sr, sg, sb = found_stone[4]
            tone = found_stone[5]
            r_col = clamp01(sr * tone + face_var + sun_bevel * bevel)
            g_col = clamp01(sg * tone + face_var + sun_bevel * bevel)
            b_col = clamp01(sb * tone + face_var * 0.92 + sun_bevel * bevel * 0.80 + (1.0 - bevel) * 0.03)

            # Recessed mortar color (crisp cool blue-charcoal, NOT muddy brown or solid green!)
            mr, mg, mb = 0.21, 0.24, 0.30
            r_col = lerp(r_col, mr, mortar_mask * 0.90)
            g_col = lerp(g_col, mg, mortar_mask * 0.90)
            b_col = lerp(b_col, mb, mortar_mask * 0.90)

            # Selective organic emerald moss nestled in ~30% of crevices & horizontal ledges (NOT every seam!)
            crevice_zone = smoothstep(0.026, 0.003, mortar_d)
            moss_cluster = smoothstep(0.56, 0.74, nm)
            moss_mask = moss_cluster * crevice_zone * smoothstep(0.32, 0.72, nm * 0.65 + (1.0 - local_v) * 0.35)
            if moss_mask > 0.01:
                m_bright = 0.80 + 0.34 * nf
                r_col = lerp(r_col, 0.22 * m_bright, moss_mask * 0.86)
                g_col = lerp(g_col, 0.48 * m_bright, moss_mask * 0.86)
                b_col = lerp(b_col, 0.25 * m_bright, moss_mask * 0.86)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            # Heightfield for crisp normal relief
            h_val = (0.36 + 0.54 * bevel + (nb - 0.5) * 0.14 + (nf - 0.5) * 0.08) * (1.0 - mortar_mask * 0.80) + moss_mask * 0.07
            height[idx] = clamp01(h_val)

            # Roughness
            rv = lerp(0.74 - bevel * 0.10 + (nf - 0.5) * 0.10, 0.94, max(mortar_mask, moss_mask))
            rough[idx] = int(clamp01(rv) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=3.6)
    save_rgb_png(OUT_DIR / "ishigaki_stone_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "ishigaki_stone_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "ishigaki_stone_rough.png", s, rough)


# ==============================================================================
# 2. FLAGSTONE PATH (Hand-Dressed Kyoto Temple Pearl-Granite Flagstones)
# ==============================================================================
def generate_flagstone_path() -> None:
    s = SIZE
    fbm_broad = precompute_fbm_map(s, 8, 4, 511)
    fbm_fine = precompute_fbm_map(s, 32, 3, 613)
    fbm_moss = precompute_fbm_map(s, 12, 3, 719)

    # Clean Kyoto Ishidatami temple paving: 4 horizontal courses of dressed rectangular granite slabs
    num_rows = 4
    rng = random.Random(7731)
    palette = [
        (0.79, 0.78, 0.75),  # warm pearl granite
        (0.74, 0.75, 0.76),  # sunlit silver granite
        (0.83, 0.81, 0.77),  # cream-ivory dressed granite
        (0.71, 0.73, 0.75),  # soft cool Kyoto slate-granite
        (0.77, 0.76, 0.73),  # pale warm limestone-granite
    ]

    row_slabs: List[List[Tuple[float, float, Tuple[float, float, float], float]]] = []
    for r in range(num_rows):
        n_cols = 3 if (r % 2 == 0) else 4
        offset = (r * 0.37) % 1.0
        raw_w = [1.0 + rng.uniform(-0.18, 0.20) for _ in range(n_cols)]
        w_sum = sum(raw_w)
        xs = []
        ax = offset
        for rw in raw_w:
            xs.append(ax % 1.0)
            ax += rw / w_sum
        xs.sort()
        slabs = []
        for ci in range(n_cols):
            x0 = xs[ci]
            x1 = xs[(ci + 1) % n_cols]
            if x1 <= x0:
                x1 += 1.0
            col = palette[rng.randrange(len(palette))]
            tone = rng.uniform(0.95, 1.05)
            slabs.append((x0, x1, col, tone))
        row_slabs.append(slabs)

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    row_h = 1.0 / num_rows
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        r_idx = min(num_rows - 1, int(v * num_rows))
        local_v = (v - r_idx * row_h) / row_h
        dy = min(local_v, 1.0 - local_v) * row_h
        slabs = row_slabs[r_idx]
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            nb = fbm_broad[idx]
            nf = fbm_fine[idx]
            nm = fbm_moss[idx]

            # Subtle natural hand-dressed wobble
            u_j = (u + (nf - 0.5) * 0.004) % 1.0
            dy_j = dy + (nf - 0.5) * 0.003

            found = slabs[0]
            dx = 0.05
            for sl in slabs:
                sx0, sx1, scol, stone_tone = sl
                uu = u_j
                if uu < sx0 and uu + 1.0 <= sx1 + 0.001:
                    uu += 1.0
                elif uu > sx1 and uu - 1.0 >= sx0 - 0.001:
                    uu -= 1.0
                if sx0 <= uu <= sx1:
                    found = sl
                    dx = min(uu - sx0, sx1 - uu)
                    break

            d_edge = min(dx, dy_j)
            mortar = 1.0 - smoothstep(0.004, 0.011, d_edge)
            chamfer = smoothstep(0.009, 0.026, d_edge)

            # Fine speckled granite grain
            speckle = (nf - 0.5) * 0.08 + (nb - 0.5) * 0.09
            sr, sg, sb = found[2]
            tone = found[3]
            r_col = clamp01(sr * tone + speckle + (chamfer - 0.5) * 0.04)
            g_col = clamp01(sg * tone + speckle + (chamfer - 0.5) * 0.04)
            b_col = clamp01(sb * tone + speckle * 0.92 + (chamfer - 0.5) * 0.03)

            # Clean cool stone-gray mortar joint
            r_col = lerp(r_col, 0.34, mortar * 0.86)
            g_col = lerp(g_col, 0.38, mortar * 0.86)
            b_col = lerp(b_col, 0.43, mortar * 0.86)

            # Delicate temple moss tucked selectively in ~22% of damp seam pockets
            moss = smoothstep(0.60, 0.78, nm) * smoothstep(0.020, 0.003, d_edge)
            if moss > 0.01:
                mb = 0.82 + 0.28 * nf
                r_col = lerp(r_col, 0.25 * mb, moss * 0.82)
                g_col = lerp(g_col, 0.52 * mb, moss * 0.82)
                b_col = lerp(b_col, 0.28 * mb, moss * 0.82)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            h_val = (0.45 + 0.45 * chamfer + (nb - 0.5) * 0.07 + (nf - 0.5) * 0.05) * (1.0 - mortar * 0.75) + moss * 0.05
            height[idx] = clamp01(h_val)

            rv = lerp(0.56 + (nf - 0.5) * 0.12, 0.92, max(mortar, moss))
            rough[idx] = int(clamp01(rv) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=2.8)
    save_rgb_png(OUT_DIR / "flagstone_path_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "flagstone_path_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "flagstone_path_rough.png", s, rough)


# ==============================================================================
# 3. MACHIYA PLASTER & WOOD (Bright Cream-White Shikkui Plaster + Dark Cedar Framing)
# ==============================================================================
def generate_machiya_plaster_wood() -> None:
    s = SIZE
    fbm_plaster = precompute_fbm_map(s, 12, 4, 821)
    fbm_fine = precompute_fbm_map(s, 32, 3, 929)
    fbm_wood = precompute_fbm_map(s, 16, 3, 1031)

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        # 2 architectural panel tiers vertically (tileable)
        lv = (v * 2.0) % 1.0
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            # 2 architectural bays horizontally (tileable)
            lu = (u * 2.0) % 1.0
            np_b = fbm_plaster[idx]
            nf = fbm_fine[idx]
            nw = fbm_wood[idx]

            # Bright warm cream-white Shikkui lime plaster with painterly hand-troweled variation
            trowel = (np_b - 0.5) * 0.075 + (nf - 0.5) * 0.045
            pr = clamp01(0.95 + trowel)
            pg = clamp01(0.925 + trowel * 0.95)
            pb = clamp01(0.875 + trowel * 0.85)

            # Subtle soft eave-shadow gradient near top of each plaster bay
            top_ao = smoothstep(0.0, 0.16, lv)
            pr *= (0.91 + 0.09 * top_ao)
            pg *= (0.92 + 0.08 * top_ao)
            pb *= (0.95 + 0.05 * top_ao)

            # Structural dark-cedar/walnut timber beams (Hashira vertical posts + Nuki horizontal beams)
            d_post = min(lu, 1.0 - lu)
            d_beam = min(lv, 1.0 - lv)
            post_m = 1.0 - smoothstep(0.042, 0.054, d_post)
            beam_m = 1.0 - smoothstep(0.048, 0.062, d_beam)

            # Delicate intermediate horizontal wainscot rail + vertical Koshi latticework in lower quarter of bay
            rail_m = 1.0 - smoothstep(0.016, 0.024, abs(lv - 0.72))
            in_koshi = smoothstep(0.72, 0.74, lv) * (1.0 - smoothstep(0.94, 0.96, lv))
            slat_u = (lu * 10.0) % 1.0
            koshi_slat = (1.0 - smoothstep(0.24, 0.30, abs(slat_u - 0.5))) * in_koshi
            koshi_recess = in_koshi * (1.0 - koshi_slat)

            wood_m = max(post_m, beam_m, rail_m, koshi_slat)

            # Fine dark cedar / walnut woodgrain
            is_vert = 1.0 if (post_m > beam_m or koshi_slat > 0.5) else 0.0
            grain_coord = (u * 38.0 + nw * 1.4) if is_vert > 0.5 else (v * 38.0 + nw * 1.4)
            grain = math.sin(grain_coord * math.tau) * 0.5 + 0.5
            w_tone = 0.76 + 0.32 * (grain * 0.55 + nw * 0.45)
            wr = clamp01(0.32 * w_tone)
            wg = clamp01(0.20 * w_tone)
            wb = clamp01(0.14 * w_tone)

            # Warm subtle recessed shadow behind koshi lattice slats (cozy dark cedar interior backing)
            if koshi_recess > 0.01:
                pr = lerp(pr, 0.22, koshi_recess * 0.85)
                pg = lerp(pg, 0.16, koshi_recess * 0.85)
                pb = lerp(pb, 0.13, koshi_recess * 0.85)

            # Soft contact AO hugging the timber beams on the plaster
            beam_ao = smoothstep(0.088, 0.048, min(d_post, d_beam)) * (1.0 - wood_m)
            pr *= (1.0 - beam_ao * 0.11)
            pg *= (1.0 - beam_ao * 0.10)
            pb *= (1.0 - beam_ao * 0.07)

            r_col = lerp(pr, wr, wood_m)
            g_col = lerp(pg, wg, wood_m)
            b_col = lerp(pb, wb, wood_m)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            # Height: raised timber beams & koshi slats over slightly recessed troweled plaster
            h_plaster = 0.42 + (np_b - 0.5) * 0.08 + (nf - 0.5) * 0.04 - koshi_recess * 0.22
            h_wood = 0.84 + grain * 0.07
            height[idx] = clamp01(lerp(h_plaster, h_wood, wood_m))

            rv = lerp(0.88 + (nf - 0.5) * 0.06, 0.62 + (1.0 - grain) * 0.10, wood_m)
            rough[idx] = int(clamp01(rv) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=3.0)
    save_rgb_png(OUT_DIR / "machiya_plaster_wood_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "machiya_plaster_wood_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "machiya_plaster_wood_rough.png", s, rough)


# ==============================================================================
# 4. KAWARA ROOF (Fluted Overlapping Slate-Indigo Ceramic Tiles + White End-Caps)
# ==============================================================================
def generate_kawara_roof() -> None:
    s = SIZE
    fbm_glaze = precompute_fbm_map(s, 16, 3, 1201)
    fbm_fine = precompute_fbm_map(s, 32, 3, 1307)
    fbm_moss = precompute_fbm_map(s, 12, 3, 1409)

    cols = 8   # 8 vertical fluted tile ribs across 512px
    rows = 6   # 6 overlapping horizontal tile courses across 512px

    # Per-tile subtle ceramic firing variation
    rng = random.Random(9001)
    tile_tone = [[rng.uniform(0.93, 1.07) for _ in range(cols)] for _ in range(rows)]

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        rf = v * rows
        r_idx = int(rf) % rows
        tv = rf - int(rf)  # 0 (top under overlap) -> 1 (bottom lip of tile)
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            cf = u * cols
            c_idx = int(cf) % cols
            tu = cf - int(cf)  # 0..1 across one flute period

            ng = fbm_glaze[idx]
            nf = fbm_fine[idx]
            nm = fbm_moss[idx]

            # Traditional Kawara profile: concave pan (hiragawara) + raised cylindrical ridge rib (marugawara) centered at tu=0.5
            rib_dist = abs(tu - 0.5)
            # Cylindrical ridge cap occupies central ~0.34 width
            rib_t = clamp01(1.0 - (rib_dist / 0.19) ** 2)
            rib_h = math.sqrt(rib_t) if rib_t > 0.0 else 0.0
            # Broad concave pan on either side
            pan_h = 0.26 * (1.0 - math.sin(tu * math.pi))

            # Horizontal course step overlap (cast shadow right under each tile lip at tv near 0)
            lip_shadow = smoothstep(0.0, 0.16, tv)
            lip_edge_hi = smoothstep(0.86, 0.96, tv) * (1.0 - smoothstep(0.96, 1.0, tv))
            course_slope = 0.22 + 0.55 * tv

            # Crisp Ghibli slate-indigo ceramic glaze catching cerulean sunlight on ridges!
            base_r, base_g, base_b = 0.24, 0.32, 0.45
            hi_r, hi_g, hi_b = 0.44, 0.57, 0.74
            sh_r, sh_g, sh_b = 0.14, 0.20, 0.31

            # Directional light across cylindrical rib (bright left-top crest, cool indigo right side)
            rib_sun = clamp01(0.55 + (0.5 - tu) * 2.2) * rib_h
            glaze_mix = clamp01(rib_h * 0.65 + rib_sun * 0.45 + lip_edge_hi * 0.35)

            tone = tile_tone[r_idx][c_idx]
            r_col = lerp(base_r, hi_r, glaze_mix) * tone
            g_col = lerp(base_g, hi_g, glaze_mix) * tone
            b_col = lerp(base_b, hi_b, glaze_mix) * tone

            # Deepen trough & under-lip shadow
            trough_sh = (1.0 - rib_h) * (1.0 - lip_shadow * 0.65)
            r_col = lerp(r_col, sh_r, trough_sh * 0.55)
            g_col = lerp(g_col, sh_g, trough_sh * 0.55)
            b_col = lerp(b_col, sh_b, trough_sh * 0.55)

            # Subtle handmade ceramic glaze variation
            gvar = (ng - 0.5) * 0.07 + (nf - 0.5) * 0.04
            r_col = clamp01(r_col + gvar)
            g_col = clamp01(g_col + gvar)
            b_col = clamp01(b_col + gvar * 1.1)

            # Traditional subtle ivory-stone Onigawara/Nokimarugawara eave end-cap accent along bottom row
            cap_h = 0.0
            if r_idx == rows - 1:
                cd = math.hypot((tu - 0.5) * 1.15, (tv - 0.85) * 1.25)
                outer_cap = 1.0 - smoothstep(0.14, 0.17, cd)
                inner_disc = 1.0 - smoothstep(0.085, 0.11, cd)
                eave_white = smoothstep(0.89, 0.95, tv) * (1.0 - rib_h * 0.72) * 0.58
                white_mask = clamp01(max(outer_cap * 0.82, eave_white))
                if white_mask > 0.01:
                    r_col = lerp(r_col, 0.84, white_mask)
                    g_col = lerp(g_col, 0.85, white_mask)
                    b_col = lerp(b_col, 0.86, white_mask)
                    if inner_disc > 0.01:
                        r_col = lerp(r_col, 0.34, inner_disc * 0.62)
                        g_col = lerp(g_col, 0.44, inner_disc * 0.62)
                        b_col = lerp(b_col, 0.58, inner_disc * 0.62)
                    cap_h = outer_cap * 0.25

            # Delicate emerald moss specks tucked only inside deep shaded troughs
            moss = smoothstep(0.68, 0.84, nm) * (1.0 - rib_h) * (1.0 - lip_shadow * 0.5) * 0.55
            if moss > 0.02 and r_idx != rows - 1:
                r_col = lerp(r_col, 0.22, moss)
                g_col = lerp(g_col, 0.47, moss)
                b_col = lerp(b_col, 0.28, moss)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            h_val = clamp01(course_slope * 0.45 + pan_h * 0.35 + rib_h * 0.48 + cap_h + (nf - 0.5) * 0.03)
            height[idx] = h_val

            rv = clamp01(0.36 + (1.0 - rib_h) * 0.24 + (1.0 - lip_shadow) * 0.14 + moss * 0.35)
            rough[idx] = int(rv * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=3.8)
    save_rgb_png(OUT_DIR / "kawara_roof_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "kawara_roof_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "kawara_roof_rough.png", s, rough)


def main() -> None:
    t0 = time.time()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print(f"Generating 4 seamless {SIZE}x{SIZE} Cloudhaven Japanese PBR texture sets into {OUT_DIR}...")
    generate_ishigaki_stone()
    print("  [1/4] ishigaki_stone_{albedo,normal,rough}.png done")
    generate_flagstone_path()
    print("  [2/4] flagstone_path_{albedo,normal,rough}.png done")
    generate_machiya_plaster_wood()
    print("  [3/4] machiya_plaster_wood_{albedo,normal,rough}.png done")
    generate_kawara_roof()
    print("  [4/4] kawara_roof_{albedo,normal,rough}.png done")
    print(f"All 12 Cloudhaven PBR textures generated in {time.time() - t0:.2f}s.")


if __name__ == "__main__":
    main()
