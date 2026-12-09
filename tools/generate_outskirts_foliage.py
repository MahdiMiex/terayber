#!/usr/bin/env python3
"""
Generates organic pixel-art silhouetted conifer pine tree cards and sparse wispy
roadside grass tuft textures for Golden-Hour Outskirts (Biome 1) into
assets/sprites/outskirts/.
Uses Python stdlib only (zlib + struct) for zero-dependency reproducibility.
"""

from __future__ import annotations

import math
import random
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "outskirts"

RGBA = Tuple[int, int, int, int]
TRANSPARENT: RGBA = (0, 0, 0, 0)


class PixelCanvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.px: List[RGBA] = [TRANSPARENT] * (w * h)

    def set(self, x: float, y: float, col: RGBA) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            self.px[iy * self.w + ix] = col

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return TRANSPARENT

    def line(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, thickness: float = 1.0) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(math.ceil(dist * 2.2)))
        r = max(0.0, (thickness - 1.0) * 0.5)
        ir = int(math.ceil(r))
        for i in range(steps + 1):
            t = i / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if r <= 0.25:
                self.set(px, py, col)
            else:
                for dy in range(-ir, ir + 1):
                    for dx in range(-ir, ir + 1):
                        if dx * dx + dy * dy <= (r + 0.35) ** 2:
                            self.set(px + dx, py + dy, col)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col: RGBA) -> None:
        x0 = max(0, int(math.floor(cx - rx - 1)))
        x1 = min(self.w - 1, int(math.ceil(cx + rx + 1)))
        y0 = max(0, int(math.floor(cy - ry - 1)))
        y1 = min(self.h - 1, int(math.ceil(cy + ry + 1)))
        rx_s = max(0.5, rx)
        ry_s = max(0.5, ry)
        for y in range(y0, y1 + 1):
            dy = (y - cy) / ry_s
            for x in range(x0, x1 + 1):
                dx = (x - cx) / rx_s
                if dx * dx + dy * dy <= 1.0:
                    self.set(x, y, col)

    def save_png(self, path: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            off = y * self.w
            for x in range(self.w):
                r, g, b, a = self.px[off + x]
                raw.extend((r, g, b, a))

        def chunk(ctype: bytes, data: bytes) -> bytes:
            return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

        ihdr = struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        path.write_bytes(png)


def make_organic_pine(variant_idx: int) -> PixelCanvas:
    """
    Creates a 128x192 layered conifer silhouette card with crooked trunk,
    asymmetric broken boughs, drooping needle clusters, and sunlit edge breakup.
    Uses neutral-warm grayscale values meant to be modulated by depth tint.
    """
    w, h = 128, 192
    c = PixelCanvas(w, h)
    rng = random.Random(4100 + variant_idx * 97)

    trunk_dark: RGBA = (128, 114, 102, 255)
    trunk_lit: RGBA = (164, 146, 130, 255)
    foliage_deep: RGBA = (158, 148, 138, 255)
    foliage_mid: RGBA = (196, 184, 168, 255)
    foliage_rim: RGBA = (238, 222, 196, 255)

    # Slight organic trunk lean & crooked spine
    lean = rng.uniform(-5.5, 5.5)
    cx_base = w * 0.5 + rng.uniform(-3.0, 3.0)
    top_y = rng.uniform(10.0, 22.0)
    bot_y = float(h - 2)

    # Draw crooked tapered trunk
    spine_pts: List[Tuple[float, float]] = []
    segs = 10
    for s in range(segs + 1):
        t = s / segs
        sy = bot_y - (bot_y - top_y) * t
        sway = math.sin(t * math.pi * 1.4 + variant_idx) * 2.2
        sx = cx_base + lean * t + sway
        spine_pts.append((sx, sy))

    for s in range(segs):
        t0 = s / segs
        thick = max(1.2, 6.2 * (1.0 - t0 * 0.85))
        x0, y0 = spine_pts[s]
        x1, y1 = spine_pts[s + 1]
        c.line(x0, y0, x1, y1, trunk_dark, thick)
        c.line(x0 - thick * 0.22, y0, x1 - thick * 0.22, y1, trunk_lit, max(1.0, thick * 0.35))

    def spine_x_at(py: float) -> float:
        for i in range(len(spine_pts) - 1):
            x0, y0 = spine_pts[i]
            x1, y1 = spine_pts[i + 1]
            if y1 <= py <= y0 or y0 <= py <= y1:
                denom = (y1 - y0) if abs(y1 - y0) > 1e-4 else 1.0
                tt = (py - y0) / denom
                return x0 + (x1 - x0) * tt
        return cx_base

    # Helper: draw a jagged conifer bough cluster with drooping needle twigs
    def draw_bough(bx: float, by: float, dir_x: float, length: float, droop: float, fullness: float) -> None:
        tip_x = bx + dir_x * length
        tip_y = by + droop
        c.line(bx, by, tip_x, tip_y, trunk_dark, 2.2)

        sub_count = max(5, int(length / 3.8))
        for si in range(sub_count):
            st = (si + 0.25) / sub_count
            px = bx + (tip_x - bx) * st
            py = by + (tip_y - by) * st + rng.uniform(-2.0, 2.0)
            # Outer tips thinner; inner branch thicker & fuller
            rad_x = max(2.4, (1.0 - st * 0.52) * fullness * rng.uniform(0.85, 1.32))
            rad_y = max(2.2, rad_x * rng.uniform(0.70, 1.05))
            c.ellipse(px, py + 1.8, rad_x, rad_y, foliage_deep)
            c.ellipse(px - dir_x * 0.5, py + 0.2, rad_x * 0.85, rad_y * 0.78, foliage_mid)
            if st < 0.78 and rng.random() < 0.62:
                c.ellipse(px, py - rad_y * 0.42, rad_x * 0.55, rad_y * 0.36, foliage_rim)

            # Vertical/diagonal hanging conifer needle sprigs
            needle_n = rng.randint(4, 6)
            for _ in range(needle_n):
                nx = px + rng.uniform(-rad_x * 0.85, rad_x * 0.85)
                ny = py + rng.uniform(-rad_y * 0.45, rad_y * 0.45)
                n_len = rng.uniform(3.5, 7.6) * (1.0 - st * 0.32)
                n_dx = dir_x * rng.uniform(0.8, 3.4)
                c.line(nx, ny, nx + n_dx, ny + n_len, foliage_deep, 1.3)
                if rng.random() < 0.65:
                    c.line(nx, ny - 0.8, nx + n_dx * 0.75, ny + n_len * 0.58, foliage_mid, 1.0)

    # Crown spire needle tufts at top
    tx, ty = spine_pts[-1]
    for k in range(6):
        ky = ty + k * 3.4
        kx = spine_x_at(ky) + rng.uniform(-1.5, 1.5)
        span = 3.2 + k * 2.2
        draw_bough(kx, ky, -1.0, span * rng.uniform(0.8, 1.15), rng.uniform(2.0, 4.5), 3.6)
        draw_bough(kx, ky + 1.2, 1.0, span * rng.uniform(0.75, 1.1), rng.uniform(2.0, 4.5), 3.6)
    c.line(tx, ty - 5.0, tx, ty + 6.0, foliage_mid, 1.8)
    c.set(tx, ty - 6.0, foliage_rim)

    # Staggered irregular main bough whorls down the trunk (natural overlap + asymmetrical air gaps)
    crown_bot_y = h - rng.uniform(26.0, 38.0)
    tier_y = ty + 15.0
    tier_idx = 0
    while tier_y < crown_bot_y:
        prog = (tier_y - ty) / max(1.0, crown_bot_y - ty)
        env = (0.18 + 0.82 * math.pow(prog, 0.76)) * 48.0
        sx = spine_x_at(tier_y)

        # Left bough
        if rng.random() > 0.08:
            l_len = env * rng.uniform(0.68, 1.18)
            l_droop = rng.uniform(4.5, 12.0) * (0.42 + 0.58 * prog)
            draw_bough(sx, tier_y, -1.0, l_len, l_droop, 4.8 + prog * 3.5)

        # Right bough (staggered Y offset so silhouette is never mirrored!)
        r_y = tier_y + rng.uniform(-4.5, 5.0)
        if rng.random() > 0.10 and r_y < crown_bot_y + 4.0:
            r_sx = spine_x_at(r_y)
            r_len = env * rng.uniform(0.64, 1.16)
            r_droop = rng.uniform(4.5, 12.0) * (0.42 + 0.58 * prog)
            draw_bough(r_sx, r_y, 1.0, r_len, r_droop, 4.8 + prog * 3.5)

        # Center-front overlapping spiky needle sprigs for organic 3D volume around trunk
        if rng.random() < 0.85:
            c_dir = -1.0 if (tier_idx % 2 == 0) else 1.0
            cx_c = sx + c_dir * rng.uniform(-2.0, 4.0)
            cy_c = tier_y + 2.0
            for ci in range(4):
                ox = cx_c + rng.uniform(-3.5, 3.5)
                oy = cy_c + rng.uniform(-2.2, 2.2)
                rx_c = rng.uniform(1.8, 3.2) + prog * 1.4
                ry_c = rng.uniform(1.4, 2.4) + prog * 0.8
                c.ellipse(ox, oy + 1.0, rx_c, ry_c, foliage_deep)
                c.ellipse(ox, oy, rx_c * 0.78, ry_c * 0.72, foliage_mid)
                c.line(ox, oy, ox + rng.uniform(-2.0, 2.0), oy + rng.uniform(3.0, 5.5), foliage_deep, 1.2)

        tier_y += rng.uniform(8.2, 13.5)
        tier_idx += 1

    # Occasional bare lower dead branch stubs near trunk base
    for _ in range(rng.randint(1, 3)):
        stub_y = rng.uniform(crown_bot_y + 2.0, bot_y - 12.0)
        stub_x = spine_x_at(stub_y)
        s_dir = -1.0 if rng.random() < 0.5 else 1.0
        c.line(stub_x, stub_y, stub_x + s_dir * rng.uniform(7.0, 14.0), stub_y + rng.uniform(2.0, 5.0), trunk_dark, 1.5)

    return c


def make_wispy_grass_tuft(variant_idx: int) -> PixelCanvas:
    """
    Creates a 64x48 alpha-cutout wispy grass/weed cluster with thin, varied curved
    blades and seed stalks (NOT solid saw-tooth triangles).
    """
    w, h = 64, 48
    c = PixelCanvas(w, h)
    rng = random.Random(7300 + variant_idx * 53)

    # Neutral bright-to-dark pixel gradient so shader base_color -> tip_color tints cleanly
    col_root: RGBA = (145, 140, 128, 255)
    col_mid: RGBA = (205, 198, 178, 255)
    col_tip: RGBA = (248, 238, 212, 255)

    blade_count = rng.randint(7, 11)
    base_y = float(h - 1)
    cluster_spread = rng.uniform(14.0, 22.0)

    for bi in range(blade_count):
        # Concentrate around 1-2 micro-clumps inside the 64px card
        bx = w * 0.5 + rng.uniform(-cluster_spread, cluster_spread)
        height = rng.uniform(14.0, 38.0)
        lean = rng.uniform(-11.0, 11.0)
        # Slight curve bias outward from center
        if bx < w * 0.5:
            lean -= rng.uniform(1.0, 5.0)
        else:
            lean += rng.uniform(1.0, 5.0)
        curl = rng.uniform(-3.5, 3.5)

        steps = max(10, int(height * 1.4))
        for si in range(steps + 1):
            t = si / steps
            px = bx + lean * (t ** 1.35) + curl * (t ** 2.4)
            py = base_y - height * t
            col = col_root if t < 0.30 else (col_mid if t < 0.72 else col_tip)
            # Only 1-2px thin base tapering to crisp 1px wispy tip!
            if t < 0.25 and bi % 2 == 0:
                c.set(px, py, col)
                c.set(px + (1.0 if lean >= 0 else -1.0), py, col_root)
            else:
                c.set(px, py, col)

        # Occasional dry seed-head wisps on tall stalks
        if height > 29.0 and rng.random() < 0.55:
            tx = bx + lean + curl
            ty = base_y - height
            for sk in range(3):
                c.set(tx + rng.uniform(-1.5, 1.5), ty + sk * 2.0, col_tip)
                c.set(tx + rng.uniform(-2.0, 2.0), ty + sk * 2.0 + 1.0, col_mid)

    return c


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for i in range(4):
        pine = make_organic_pine(i)
        pine_path = OUT_DIR / f"pine_tree_{i}.png"
        pine.save_png(pine_path)
        print(f"Generated {pine_path.relative_to(ROOT_DIR)} ({pine.w}x{pine.h})")

    for i in range(4):
        tuft = make_wispy_grass_tuft(i)
        tuft_path = OUT_DIR / f"grass_tuft_{i}.png"
        tuft.save_png(tuft_path)
        print(f"Generated {tuft_path.relative_to(ROOT_DIR)} ({tuft.w}x{tuft.h})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
