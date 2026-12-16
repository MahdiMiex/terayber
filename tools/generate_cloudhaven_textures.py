#!/usr/bin/env python3
"""
Visual Rescue Overhaul 1 — High-Craft Gritty-Realistic Stylized 512x512 Japanese PBR
Texture Generator for Cloudhaven Sky-Citadel (Zone 4).

Generates seamless Albedo + Normal + Roughness PNG sets in assets/textures/cloudhaven/:
  1. ishigaki_stone_{albedo,normal,rough}.png      — Dark weathered Kyoto basalt/granite masonry,
                                                     fine recessed mortar (ZERO cartoon outlines!),
                                                     damp mineral veins, mossy crevices & rich specular relief
  2. flagstone_path_{albedo,normal,rough}.png      — Damp twilight Kyoto temple flagstones with
                                                     rain/mist specular puddles reflecting lantern glow
  3. machiya_plaster_wood_{albedo,normal,rough}.png — Charred Shou Sugi Ban cedar + aged warm Shikkui
                                                      plaster with water streaks, trowel grain & fine Koshi lattice
  4. kawara_roof_{albedo,normal,rough}.png         — Deep indigo-charcoal glazed ceramic Kawara tiles with
                                                     high-curvature normal relief & damp ridge sheen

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
        raw[dst] = 0
        raw[dst + 1:dst + 1 + stride] = rgb_bytes[src:src + stride]
        dst += stride + 1
        src += stride

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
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

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 0, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def height_to_normal_rgb(height: List[float], size: int, strength: float = 4.2) -> bytearray:
    """Converts a tileable heightfield [0..1] into a seamless OpenGL tangent-space Normal map RGB bytearray."""
    out = bytearray(size * size * 3)
    mask = size - 1
    idx3 = 0
    for y in range(size):
        ym1 = ((y - 1) & mask) * size
        y0 = y * size
        yp1 = ((y + 1) & mask) * size
        for x in range(size):
            xm1 = (x - 1) & mask
            xp1 = (x + 1) & mask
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
# 1. ISHIGAKI STONEWORK (Dark Weathered Kyoto Basalt & Granite Masonry — ZERO Cartoon Outlines!)
# ==============================================================================
def generate_ishigaki_stone() -> None:
    s = SIZE
    fbm_broad = precompute_fbm_map(s, 8, 4, 101)
    fbm_med = precompute_fbm_map(s, 16, 4, 157)
    fbm_fine = precompute_fbm_map(s, 48, 3, 202)
    fbm_moss = precompute_fbm_map(s, 10, 4, 303)
    fbm_damp = precompute_fbm_map(s, 6, 3, 409)

    # 7 interlocking courses of irregular dry-laid Kyoto castle basalt & granite blocks
    num_rows = 7
    rng = random.Random(4127)

    raw_h = [1.0 + rng.uniform(-0.18, 0.20) for _ in range(num_rows)]
    h_sum = sum(raw_h)
    row_bounds = [0.0]
    acc = 0.0
    for rh in raw_h:
        acc += rh / h_sum
        row_bounds.append(acc)
    row_bounds[-1] = 1.0

    # Deep weathered Kyoto basalt, slate-charcoal & mossy olive-granite palette (NOT bright cartoon blocks!)
    stone_palette = [
        (0.18, 0.21, 0.26),  # deep Kyoto basalt slate
        (0.22, 0.25, 0.29),  # damp weathered granite
        (0.15, 0.18, 0.23),  # dark shadowed charcoal stone
        (0.23, 0.26, 0.24),  # mossy olive-gray granite
        (0.26, 0.25, 0.25),  # warm iron-flecked sandstone-granite
        (0.20, 0.23, 0.27),  # cool twilight slate
        (0.27, 0.29, 0.32),  # pale mineral granite accent
        (0.17, 0.20, 0.22),  # wet river basalt
    ]

    row_stones: List[List[Tuple[float, float, float, float, Tuple[float, float, float], float, float]]] = []
    for r in range(num_rows):
        n_cols = 4 if (r % 2 == 0) else 5
        offset = rng.uniform(0.0, 1.0 / n_cols)
        raw_w = [1.0 + rng.uniform(-0.24, 0.26) for _ in range(n_cols)]
        w_sum = sum(raw_w)
        joints: List[Tuple[float, float]] = []
        ax = offset
        for rw in raw_w:
            joints.append((ax % 1.0, rng.uniform(-0.022, 0.022)))
            ax += rw / w_sum
        joints.sort(key=lambda item: item[0])
        stones = []
        for ci in range(n_cols):
            x0, sl0 = joints[ci]
            x1, sl1 = joints[(ci + 1) % n_cols]
            if x1 <= x0:
                x1 += 1.0
            col = stone_palette[rng.randrange(len(stone_palette))]
            tone = rng.uniform(0.86, 1.14)
            protrude = rng.uniform(0.82, 1.05)  # natural per-block relief depth!
            stones.append((x0, x1, sl0, sl1, col, tone, protrude))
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
            nm_d = fbm_med[idx]
            nf = fbm_fine[idx]
            nm = fbm_moss[idx]
            nd = fbm_damp[idx]

            # Natural hand-split course irregularity (strictly periodic in u!)
            v_wobble = (v + math.sin(u * math.tau * 2.0) * 0.005 + (nb - 0.5) * 0.015 + (nm_d - 0.5) * 0.006) % 1.0

            r_idx = 0
            for r in range(num_rows):
                if row_bounds[r] <= v_wobble < row_bounds[r + 1]:
                    r_idx = r
                    break
            y0 = row_bounds[r_idx]
            y1 = row_bounds[r_idx + 1]
            row_h = max(0.01, y1 - y0)
            local_v = (v_wobble - y0) / row_h

            dy_top = local_v * row_h
            dy_bot = (1.0 - local_v) * row_h
            d_horiz = min(dy_top, dy_bot)

            stones = row_stones[r_idx]
            u_wobble = (u + (nm_d - 0.5) * 0.010 + (nf - 0.5) * 0.004) % 1.0
            found_stone = stones[0]
            d_vert = 0.05
            u_rel = 0.5
            for st in stones:
                sx0, sx1, sl0, sl1, scol, stone_tone, protrude = st
                lx = sx0 + (local_v - 0.5) * sl0
                rx = sx1 + (local_v - 0.5) * sl1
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
            corner_chamfer = math.hypot(max(0.0, 0.012 - d_horiz), max(0.0, 0.012 - d_vert))
            joint_d = d_edge - corner_chamfer * 0.28

            # Fine dry-laid recessed mortar crease (NO thick black cartoon outlines!)
            mortar_mask = 1.0 - smoothstep(0.0018, 0.0062, joint_d)
            bevel = smoothstep(0.0045, 0.024, joint_d)
            edge_wear = smoothstep(0.005, 0.016, joint_d) * (1.0 - smoothstep(0.016, 0.032, joint_d))

            # Realistic fractured granite grain + damp mineral quartz veins + chisel marks
            rock_facet = (nm_d - 0.5) * 0.14 + (nb - 0.5) * 0.11
            micro_grit = (nf - 0.5) * 0.095
            vein_val = abs((nb * 2.0 - 1.0) + (nm_d - 0.5) * 0.65)
            mineral_vein = (1.0 - smoothstep(0.0, 0.045, vein_val)) * 0.10 * bevel

            sr, sg, sb = found_stone[4]
            tone = found_stone[5]
            protrude = found_stone[6]

            # Subtle natural chamfered top-edge catchlight (gives physical granite weight without cartoon look)
            chamfer_light = (1.0 - local_v) * 0.038 - local_v * 0.034 + edge_wear * 0.028

            r_col = clamp01(sr * tone + rock_facet + micro_grit + mineral_vein + chamfer_light * bevel)
            g_col = clamp01(sg * tone + rock_facet + micro_grit + mineral_vein * 1.02 + chamfer_light * bevel)
            b_col = clamp01(sb * tone + rock_facet * 0.96 + micro_grit + mineral_vein * 1.08 + chamfer_light * bevel * 0.92)

            # Damp vertical seepage darkening (richer wet-stone realism)
            damp_zone = smoothstep(0.42, 0.78, nd + (1.0 - local_v) * 0.12)
            r_col *= (1.0 - damp_zone * 0.22)
            g_col *= (1.0 - damp_zone * 0.20)
            b_col *= (1.0 - damp_zone * 0.16)

            # Soft recessed mortar shadow (naturally shaded dark slate, NOT stark pure black ink!)
            mr, mg, mb = 0.085, 0.102, 0.132
            r_col = lerp(r_col, mr, mortar_mask * 0.78)
            g_col = lerp(g_col, mg, mortar_mask * 0.78)
            b_col = lerp(b_col, mb, mortar_mask * 0.78)

            # Natural dark Kyoto moss tucked into damp horizontal ledges & stone crevices
            crevice_zone = smoothstep(0.024, 0.002, joint_d)
            ledge_bias = smoothstep(0.58, 0.95, 1.0 - local_v) * 0.55 + crevice_zone * 0.85
            moss_mask = smoothstep(0.50, 0.74, nm) * clamp01(ledge_bias)
            if moss_mask > 0.01:
                m_var = 0.76 + 0.42 * nf
                r_col = lerp(r_col, 0.13 * m_var, moss_mask * 0.82)
                g_col = lerp(g_col, 0.26 * m_var, moss_mask * 0.82)
                b_col = lerp(b_col, 0.15 * m_var, moss_mask * 0.82)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            # Crisp sculpted heightfield for strong 3D normal relief (protruding blocks + fractured faces + recessed joints)
            h_block = (0.34 + 0.46 * bevel * protrude + (nm_d - 0.5) * 0.22 + (nf - 0.5) * 0.10 + edge_wear * 0.06)
            h_val = h_block * (1.0 - mortar_mask * 0.88) + moss_mask * 0.05
            height[idx] = clamp01(h_val)

            # Varied roughness: damp beveled stone edges catch golden lantern specular highlights (0.32..0.46)!
            rv = 0.72 - damp_zone * 0.34 - edge_wear * 0.16 + (nf - 0.5) * 0.14
            rv = lerp(rv, 0.94, max(mortar_mask, moss_mask))
            rough[idx] = int(clamp01(rv) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=5.0)
    save_rgb_png(OUT_DIR / "ishigaki_stone_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "ishigaki_stone_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "ishigaki_stone_rough.png", s, rough)


# ==============================================================================
# 2. FLAGSTONE PATH (Damp Twilight Temple Flagstones with Specular Rain/Mist Puddles)
# ==============================================================================
def generate_flagstone_path() -> None:
    s = SIZE
    fbm_broad = precompute_fbm_map(s, 8, 4, 511)
    fbm_fine = precompute_fbm_map(s, 40, 3, 613)
    fbm_moss = precompute_fbm_map(s, 12, 3, 719)
    fbm_puddle = precompute_fbm_map(s, 4, 4, 787)

    num_rows = 4
    rng = random.Random(7741)
    # Rich twilight weathered granite-slate flagstones (NOT blinding pale beige!)
    palette = [
        (0.28, 0.30, 0.34),  # twilight Kyoto granite
        (0.24, 0.27, 0.32),  # cool damp blue-slate
        (0.32, 0.32, 0.33),  # worn silver basalt
        (0.26, 0.27, 0.29),  # shadowed temple slab
        (0.30, 0.29, 0.28),  # warm weathered sandstone-granite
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
            tone = rng.uniform(0.90, 1.10)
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
            npud = fbm_puddle[idx]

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
            mortar = 1.0 - smoothstep(0.0022, 0.0075, d_edge)
            chamfer = smoothstep(0.006, 0.024, d_edge)

            speckle = (nf - 0.5) * 0.075 + (nb - 0.5) * 0.085
            sr, sg, sb = found[2]
            tone = found[3]
            r_col = clamp01(sr * tone + speckle + (chamfer - 0.5) * 0.03)
            g_col = clamp01(sg * tone + speckle + (chamfer - 0.5) * 0.03)
            b_col = clamp01(sb * tone + speckle * 0.94 + (chamfer - 0.5) * 0.025)

            # Rain/mist puddle mask: puddles gather in shallow slab depressions & catch lantern reflections!
            puddle_mask = smoothstep(0.50, 0.70, npud + (1.0 - chamfer) * 0.08) * (1.0 - mortar * 0.6)
            damp_halo = smoothstep(0.36, 0.56, npud)
            r_col *= (1.0 - damp_halo * 0.16 - puddle_mask * 0.14)
            g_col *= (1.0 - damp_halo * 0.14 - puddle_mask * 0.12)
            b_col *= (1.0 - damp_halo * 0.10 - puddle_mask * 0.08)

            # Subtle cool stone-slate mortar joint
            r_col = lerp(r_col, 0.10, mortar * 0.80)
            g_col = lerp(g_col, 0.12, mortar * 0.80)
            b_col = lerp(b_col, 0.15, mortar * 0.80)

            # Damp twilight temple moss in seam pockets
            moss = smoothstep(0.56, 0.76, nm) * smoothstep(0.018, 0.002, d_edge) * (1.0 - puddle_mask * 0.65)
            if moss > 0.01:
                mb = 0.78 + 0.34 * nf
                r_col = lerp(r_col, 0.14 * mb, moss * 0.82)
                g_col = lerp(g_col, 0.28 * mb, moss * 0.82)
                b_col = lerp(b_col, 0.16 * mb, moss * 0.82)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            # Flatten micro-height inside mirror-like puddle water while keeping crisp dressed stone bevels elsewhere
            h_stone = (0.42 + 0.46 * chamfer + (nb - 0.5) * 0.10 + (nf - 0.5) * 0.07) * (1.0 - mortar * 0.82) + moss * 0.04
            height[idx] = clamp01(lerp(h_stone, 0.48, puddle_mask * 0.78))

            # Sector 04 wet-asphalt magic for ancient Kyoto flagstones: puddles drop to roughness 0.12!
            rv = 0.68 - damp_halo * 0.22 + (nf - 0.5) * 0.12
            rv = lerp(rv, 0.12, puddle_mask)
            rv = lerp(rv, 0.92, max(mortar * (1.0 - puddle_mask * 0.5), moss))
            rough[idx] = int(clamp01(rv) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=3.8)
    save_rgb_png(OUT_DIR / "flagstone_path_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "flagstone_path_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "flagstone_path_rough.png", s, rough)


# ==============================================================================
# 3. MACHIYA PLASTER & CHARRED CEDAR (Shou Sugi Ban + Aged Shikkui Plaster w/ Water Streaks)
# ==============================================================================
def generate_machiya_plaster_wood() -> None:
    s = SIZE
    fbm_plaster = precompute_fbm_map(s, 12, 4, 821)
    fbm_fine = precompute_fbm_map(s, 40, 3, 929)
    fbm_wood = precompute_fbm_map(s, 16, 3, 1031)
    fbm_streak = precompute_fbm_map(s, 24, 3, 1117)

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        lv = (v * 2.0) % 1.0
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            lu = (u * 2.0) % 1.0
            np_b = fbm_plaster[idx]
            nf = fbm_fine[idx]
            nw = fbm_wood[idx]
            # Vertical rain-drip grime streak sampled with stretched vertical coordinate
            streak_idx = ((y // 4) % s) * s + x
            ns = fbm_streak[streak_idx]

            # Aged warm ivory-ochre Shikkui lime plaster with tactile trowel grain & subtle water streaks
            trowel = (np_b - 0.5) * 0.10 + (nf - 0.5) * 0.06
            pr = clamp01(0.74 + trowel)
            pg = clamp01(0.69 + trowel * 0.94)
            pb = clamp01(0.61 + trowel * 0.85)

            # Rainwater grime streaks descending beneath upper horizontal timber beams
            drip_falloff = math.exp(-lv * 4.2)
            drip_mask = smoothstep(0.42, 0.78, ns) * drip_falloff * 0.42
            base_splash = math.exp(-(1.0 - lv) * 7.5) * (0.20 + 0.16 * np_b)
            grime = clamp01(drip_mask + base_splash)
            pr = lerp(pr, 0.34, grime)
            pg = lerp(pg, 0.32, grime)
            pb = lerp(pb, 0.31, grime)

            # Structural dark charred Shou Sugi Ban cedar posts, beams & recessed Koshi wood lattice
            d_post = min(lu, 1.0 - lu)
            d_beam = min(lv, 1.0 - lv)
            post_m = 1.0 - smoothstep(0.044, 0.056, d_post)
            beam_m = 1.0 - smoothstep(0.050, 0.064, d_beam)
            rail_m = 1.0 - smoothstep(0.016, 0.024, abs(lv - 0.68))

            in_koshi = smoothstep(0.68, 0.70, lv) * (1.0 - smoothstep(0.94, 0.96, lv))
            slat_u = (lu * 12.0) % 1.0
            koshi_slat = (1.0 - smoothstep(0.22, 0.28, abs(slat_u - 0.5))) * in_koshi
            koshi_recess = in_koshi * (1.0 - koshi_slat)

            wood_m = max(post_m, beam_m, rail_m, koshi_slat)

            # Weathered dark charred Shou Sugi Ban cedar woodgrain
            is_vert = 1.0 if (post_m > beam_m or koshi_slat > 0.5) else 0.0
            grain_coord = (u * 44.0 + nw * 1.6) if is_vert > 0.5 else (v * 44.0 + nw * 1.6)
            grain = math.sin(grain_coord * math.tau) * 0.5 + 0.5
            char_grain = (nf - 0.5) * 0.14
            w_tone = 0.68 + 0.44 * (grain * 0.58 + nw * 0.42) + char_grain
            wr = clamp01(0.185 * w_tone)
            wg = clamp01(0.125 * w_tone)
            wb = clamp01(0.095 * w_tone)

            # Deep warm shadow & subtle translucent lantern hint behind recessed Koshi slats
            if koshi_recess > 0.01:
                warm_glow_hint = smoothstep(0.35, 0.75, np_b) * 0.28
                pr = lerp(pr, 0.13 + warm_glow_hint * 0.45, koshi_recess * 0.90)
                pg = lerp(pg, 0.10 + warm_glow_hint * 0.26, koshi_recess * 0.90)
                pb = lerp(pb, 0.09 + warm_glow_hint * 0.08, koshi_recess * 0.90)

            # Soft contact AO hugging the raised cedar beams
            beam_ao = smoothstep(0.092, 0.048, min(d_post, d_beam)) * (1.0 - wood_m)
            pr *= (1.0 - beam_ao * 0.22)
            pg *= (1.0 - beam_ao * 0.21)
            pb *= (1.0 - beam_ao * 0.18)

            r_col = lerp(pr, wr, wood_m)
            g_col = lerp(pg, wg, wood_m)
            b_col = lerp(pb, wb, wood_m)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            h_plaster = 0.40 + (np_b - 0.5) * 0.12 + (nf - 0.5) * 0.06 - koshi_recess * 0.28
            h_wood = 0.86 + grain * 0.09 + (nf - 0.5) * 0.04
            height[idx] = clamp01(lerp(h_plaster, h_wood, wood_m))

            rv_plaster = 0.84 - drip_mask * 0.22 + (nf - 0.5) * 0.08
            rv_wood = 0.46 + (1.0 - grain) * 0.16
            rough[idx] = int(clamp01(lerp(rv_plaster, rv_wood, wood_m)) * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=4.2)
    save_rgb_png(OUT_DIR / "machiya_plaster_wood_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "machiya_plaster_wood_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "machiya_plaster_wood_rough.png", s, rough)


# ==============================================================================
# 4. KAWARA ROOF (Deep Indigo-Charcoal Glazed Ceramic Tiles w/ Damp Moonlight Sheen)
# ==============================================================================
def generate_kawara_roof() -> None:
    s = SIZE
    fbm_glaze = precompute_fbm_map(s, 16, 3, 1201)
    fbm_fine = precompute_fbm_map(s, 36, 3, 1307)
    fbm_moss = precompute_fbm_map(s, 12, 3, 1409)

    cols = 8
    rows = 6

    rng = random.Random(9007)
    tile_tone = [[rng.uniform(0.88, 1.12) for _ in range(cols)] for _ in range(rows)]

    albedo = bytearray(s * s * 3)
    rough = bytearray(s * s)
    height = [0.0] * (s * s)

    inv_s = 1.0 / s
    idx3 = 0
    for y in range(s):
        v = y * inv_s
        rf = v * rows
        r_idx = int(rf) % rows
        tv = rf - int(rf)
        row_off = y * s
        for x in range(s):
            u = x * inv_s
            idx = row_off + x
            cf = u * cols
            c_idx = int(cf) % cols
            tu = cf - int(cf)

            ng = fbm_glaze[idx]
            nf = fbm_fine[idx]
            nm = fbm_moss[idx]

            # Traditional Kawara profile: concave pan + bold cylindrical ridge rib
            rib_dist = abs(tu - 0.5)
            rib_t = clamp01(1.0 - (rib_dist / 0.20) ** 2)
            rib_h = math.sqrt(rib_t) if rib_t > 0.0 else 0.0
            pan_h = 0.28 * (1.0 - math.sin(tu * math.pi))

            lip_shadow = smoothstep(0.0, 0.18, tv)
            lip_edge_hi = smoothstep(0.84, 0.95, tv) * (1.0 - smoothstep(0.95, 1.0, tv))
            course_slope = 0.20 + 0.58 * tv

            # Deep indigo-charcoal Ibushi-gin smoked ceramic glaze (high contrast twilight sheen!)
            base_r, base_g, base_b = 0.13, 0.17, 0.25
            hi_r, hi_g, hi_b = 0.26, 0.33, 0.45
            sh_r, sh_g, sh_b = 0.06, 0.09, 0.15

            rib_crest = clamp01(0.50 + (0.5 - tu) * 2.0) * rib_h
            glaze_mix = clamp01(rib_h * 0.58 + rib_crest * 0.42 + lip_edge_hi * 0.36)

            tone = tile_tone[r_idx][c_idx]
            r_col = lerp(base_r, hi_r, glaze_mix) * tone
            g_col = lerp(base_g, hi_g, glaze_mix) * tone
            b_col = lerp(base_b, hi_b, glaze_mix) * tone

            trough_sh = (1.0 - rib_h) * (1.0 - lip_shadow * 0.72)
            r_col = lerp(r_col, sh_r, trough_sh * 0.65)
            g_col = lerp(g_col, sh_g, trough_sh * 0.65)
            b_col = lerp(b_col, sh_b, trough_sh * 0.65)

            gvar = (ng - 0.5) * 0.06 + (nf - 0.5) * 0.035
            r_col = clamp01(r_col + gvar)
            g_col = clamp01(g_col + gvar)
            b_col = clamp01(b_col + gvar * 1.12)

            # Weathered stone-silver Onigawara eave end-cap accent along bottom row (muted, NOT blinding white!)
            cap_h = 0.0
            if r_idx == rows - 1:
                cd = math.hypot((tu - 0.5) * 1.15, (tv - 0.85) * 1.25)
                outer_cap = 1.0 - smoothstep(0.14, 0.17, cd)
                inner_disc = 1.0 - smoothstep(0.085, 0.11, cd)
                eave_trim = smoothstep(0.89, 0.95, tv) * (1.0 - rib_h * 0.72) * 0.45
                cap_mask = clamp01(max(outer_cap * 0.76, eave_trim))
                if cap_mask > 0.01:
                    r_col = lerp(r_col, 0.48, cap_mask)
                    g_col = lerp(g_col, 0.50, cap_mask)
                    b_col = lerp(b_col, 0.54, cap_mask)
                    if inner_disc > 0.01:
                        r_col = lerp(r_col, 0.16, inner_disc * 0.70)
                        g_col = lerp(g_col, 0.21, inner_disc * 0.70)
                        b_col = lerp(b_col, 0.30, inner_disc * 0.70)
                    cap_h = outer_cap * 0.28

            # Dark olive-emerald moss tucked inside shaded tile overlaps
            moss = smoothstep(0.66, 0.84, nm) * (1.0 - rib_h) * (1.0 - lip_shadow * 0.55) * 0.55
            if moss > 0.02 and r_idx != rows - 1:
                r_col = lerp(r_col, 0.12, moss)
                g_col = lerp(g_col, 0.24, moss)
                b_col = lerp(b_col, 0.15, moss)

            albedo[idx3] = int(clamp01(r_col) * 255.0)
            albedo[idx3 + 1] = int(clamp01(g_col) * 255.0)
            albedo[idx3 + 2] = int(clamp01(b_col) * 255.0)
            idx3 += 3

            h_val = clamp01(course_slope * 0.46 + pan_h * 0.34 + rib_h * 0.52 + cap_h + (nf - 0.5) * 0.03)
            height[idx] = h_val

            # Glazed ceramic ridges have crisp low roughness (0.22..0.34) to catch lantern & moonlight speculars!
            rv = clamp01(0.22 + (1.0 - rib_h) * 0.24 + (1.0 - lip_shadow) * 0.22 + (ng - 0.5) * 0.08 + moss * 0.40)
            rough[idx] = int(rv * 255.0)

    normal_rgb = height_to_normal_rgb(height, s, strength=5.2)
    save_rgb_png(OUT_DIR / "kawara_roof_albedo.png", s, albedo)
    save_rgb_png(OUT_DIR / "kawara_roof_normal.png", s, normal_rgb)
    save_gray_png(OUT_DIR / "kawara_roof_rough.png", s, rough)


def main() -> None:
    t0 = time.time()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print(f"Generating 4 seamless {SIZE}x{SIZE} Cloudhaven Twilight PBR texture sets into {OUT_DIR}...")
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
