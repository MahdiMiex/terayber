#!/usr/bin/env python3
"""
Phase 8B Asset Generator — CLOUDHAVEN SANCTUARY (Zone 4: Japanese Anime Sky-City).
Generates crisp pixel-art / painterly alpha-cutout textures and multi-frame
character/enemy spritesheets into assets/sprites/cloudhaven/:

Foliage & Environment Cards:
  - sakura_cluster_{0,1,2}.png   (128x96 painterly blossom canopy cluster cards)
  - maple_cluster_{0,1}.png      (128x96 crimson-amber Japanese maple cluster cards)
  - pine_bough_0.png             (128x96 deep emerald Japanese black-pine bough card)
  - wisteria_garland_{0,1}.png   (64x96 hanging sakura/gold blossom garlands)
  - cloud_bank_{0,1,2}.png       (256x128 sunlit anime cumulus cloud bank cards)
  - noren_{ramen,tea,masks,bathhouse}.png (64x48 split cloth shop curtains)
  - ofuda_talisman.png           (24x48 glowing spirit shrine talisman)

NPC Pixel-Art Spritesheets (71x67 per frame, baseline y=65, 1px #050912 outline):
  - archivist_lyra_miko_{idle,walk}.png (Shrine Archivist in crimson hakama & ivory haori)
  - cloud_kimono_sakura_{idle,walk}.png (Sakura-pink kimono townsfolk with paper parasol)
  - cloud_yukata_indigo_{idle,walk}.png (Indigo patterned yukata townsfolk with fan)
  - cloud_merchant_tea_{idle,walk}.png  (Teahouse merchant in amber happi coat & hachimaki)
  - cloud_lantern_bearer_{idle,walk}.png (Attendant carrying glowing warm paper chochin)
  - cloud_shrine_attendant_{idle,walk}.png (White & vermilion shrine acolyte with gohei)
  - cloud_elder_scholar_{idle,walk}.png (Sage haori scholar with straw hat & staff)

Zone 4 Enemy Pixel-Art Spritesheets:
  - spirit_wisp_{idle,walk,attack,hurt,stunned,death}.png (56x56 crimson-violet spirit lantern wisp)
  - shrine_ronin_{idle,walk,attack,attack_heavy,hurt,stunned,death}.png (71x67 lacquered samurai ronin)

Uses Python stdlib only (zlib + struct + math + random).
"""

from __future__ import annotations

import math
import random
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "cloudhaven"

RGBA = Tuple[int, int, int, int]
TRANSPARENT: RGBA = (0, 0, 0, 0)
OUTLINE: RGBA = (0x05, 0x09, 0x12, 255)


def hex_col(h: str, a: int = 255) -> RGBA:
    s = h.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def blend_rgba(dst: RGBA, src: RGBA) -> RGBA:
    if src[3] <= 0:
        return dst
    if src[3] >= 255 or dst[3] <= 0:
        return src
    sa = src[3] / 255.0
    da = dst[3] / 255.0
    oa = sa + da * (1.0 - sa)
    if oa <= 1e-5:
        return TRANSPARENT
    r = int(round((src[0] * sa + dst[0] * da * (1.0 - sa)) / oa))
    g = int(round((src[1] * sa + dst[1] * da * (1.0 - sa)) / oa))
    b = int(round((src[2] * sa + dst[2] * da * (1.0 - sa)) / oa))
    return (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), int(round(oa * 255.0)))


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.px: List[RGBA] = [TRANSPARENT] * (w * h)

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return TRANSPARENT

    def set(self, x: float, y: float, col: RGBA, alpha_blend: bool = False) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            idx = iy * self.w + ix
            if alpha_blend and col[3] < 255:
                self.px[idx] = blend_rgba(self.px[idx], col)
            else:
                self.px[idx] = col

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, alpha_blend: bool = False) -> None:
        ix0 = max(0, int(round(min(x0, x1))))
        ix1 = min(self.w - 1, int(round(max(x0, x1))))
        iy0 = max(0, int(round(min(y0, y1))))
        iy1 = min(self.h - 1, int(round(max(y0, y1))))
        for y in range(iy0, iy1 + 1):
            for x in range(ix0, ix1 + 1):
                self.set(x, y, col, alpha_blend)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col: RGBA, alpha_blend: bool = False) -> None:
        x0 = max(0, int(math.floor(cx - rx - 1)))
        x1 = min(self.w - 1, int(math.ceil(cx + rx + 1)))
        y0 = max(0, int(math.floor(cy - ry - 1)))
        y1 = min(self.h - 1, int(math.ceil(cy + ry + 1)))
        rxs = max(0.5, rx)
        rys = max(0.5, ry)
        for y in range(y0, y1 + 1):
            dy = (y - cy) / rys
            for x in range(x0, x1 + 1):
                dx = (x - cx) / rxs
                if dx * dx + dy * dy <= 1.0:
                    self.set(x, y, col, alpha_blend)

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

    def poly(self, pts: List[Tuple[float, float]], col: RGBA) -> None:
        if len(pts) < 3:
            return
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.h - 1, int(math.ceil(max(p[1] for p in pts))))
        for y in range(min_y, max_y + 1):
            fy = y + 0.5
            xs: List[float] = []
            n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= fy < y2) or (y2 <= fy < y1):
                    xs.append(x1 + (fy - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for j in range(0, len(xs) - 1, 2):
                for x in range(max(0, int(math.floor(xs[j]))), min(self.w - 1, int(math.ceil(xs[j + 1]))) + 1):
                    self.set(x, y, col)

    def apply_outline(self, outline_col: RGBA = OUTLINE) -> None:
        src = self.px[:]
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] == 0:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h:
                            if src[ny * self.w + nx][3] > 0:
                                self.px[y * self.w + x] = outline_col
                                break

    def clamp_feet_to_baseline(self, baseline_y: int = 65) -> None:
        max_y = -1
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y * self.w + x][3] > 0:
                    max_y = y
        if 0 <= max_y < baseline_y:
            shift = baseline_y - max_y
            new_px = [TRANSPARENT] * (self.w * self.h)
            for y in range(self.h):
                ny = y + shift
                if 0 <= ny < self.h:
                    new_px[ny * self.w:(ny + 1) * self.w] = self.px[y * self.w:(y + 1) * self.w]
            self.px = new_px

    def save_png(self, path: Path) -> None:
        save_png_raw(path, self.w, self.h, self.px)


def save_png_raw(path: Path, w: int, h: int, px: List[RGBA]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        off = y * w
        for x in range(w):
            r, g, b, a = px[off + x]
            raw.extend((r, g, b, a))

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_strip(path: Path, frames: List[Canvas]) -> None:
    if not frames:
        return
    fw = frames[0].w
    fh = frames[0].h
    tw = fw * len(frames)
    out: List[RGBA] = [TRANSPARENT] * (tw * fh)
    for idx, fr in enumerate(frames):
        ox = idx * fw
        for y in range(fh):
            src_off = y * fw
            dst_off = y * tw + ox
            out[dst_off:dst_off + fw] = fr.px[src_off:src_off + fw]
    save_png_raw(path, tw, fh, out)


# ==============================================================================
# 1. PAINTERLY PIXEL-ART SAKURA / MAPLE / PINE CANOPY CLUSTER CARDS
# ==============================================================================
def make_foliage_cluster_card(
    seed: int,
    palette: Tuple[RGBA, RGBA, RGBA, RGBA, RGBA],
    twig_col: RGBA,
    leaf_style: str = "sakura",
) -> Canvas:
    """
    128x96 painterly alpha-cutout blossom/leaf cluster card with irregular
    branching silhouette, organic air-gaps, shaded underside, rich midtones,
    sunlit top rim petals, and subtle dark bark twigs peeking through.
    """
    w, h = 128, 96
    c = Canvas(w, h)
    rng = random.Random(seed)
    c_deep, c_mid, c_bright, c_sun, c_spark = palette

    # Irregular cloud-like bouquet of 7..10 sub-boughs radiating from lower-center
    cx_root = w * 0.5 + rng.uniform(-6.0, 6.0)
    cy_root = h * 0.78

    # First draw dark gnarled twigs radiating into the cluster
    bough_tips: List[Tuple[float, float, float]] = []
    bough_count = 9 if leaf_style != "pine" else 7
    for bi in range(bough_count):
        ang = math.radians(-168.0 + (156.0 * bi / max(1, bough_count - 1)) + rng.uniform(-8.0, 8.0))
        dist = rng.uniform(26.0, 48.0)
        tx = cx_root + math.cos(ang) * dist * 1.18
        ty = cy_root + math.sin(ang) * dist * 0.92 - 6.0
        tx = max(16.0, min(w - 16.0, tx))
        ty = max(14.0, min(h - 14.0, ty))
        c.line(cx_root, cy_root, tx, ty, twig_col, 2.6)
        bough_tips.append((tx, ty, rng.uniform(11.0, 17.5)))
        # Secondary fork
        if rng.random() < 0.72:
            mx = (cx_root + tx) * 0.55 + rng.uniform(-5.0, 5.0)
            my = (cy_root + ty) * 0.55 + rng.uniform(-5.0, 5.0)
            bough_tips.append((mx, my, rng.uniform(9.5, 14.5)))

    # Add crown centers so silhouette is lush yet lacy with gaps at edges
    for _ in range(6):
        bough_tips.append((
            w * 0.5 + rng.uniform(-34.0, 34.0),
            h * 0.44 + rng.uniform(-18.0, 16.0),
            rng.uniform(11.0, 16.5),
        ))

    def stamp_leaf(lx: float, ly: float, col: RGBA, sz: float) -> None:
        if leaf_style == "sakura":
            # Painterly 3-5 pixel blossom floret / petal puff
            c.ellipse(lx, ly, sz, sz * 0.78, col)
            if sz >= 2.2:
                c.set(lx + sz * 0.75, ly - 0.5, col)
                c.set(lx - sz * 0.75, ly + 0.5, col)
        elif leaf_style == "maple":
            # Star-like serrated Japanese Momiji leaf tuft
            c.ellipse(lx, ly, sz * 0.9, sz * 0.85, col)
            c.line(lx - sz * 1.1, ly, lx + sz * 1.1, ly, col, 1.0)
            c.line(lx, ly - sz * 1.0, lx, ly + sz * 0.9, col, 1.0)
        else:
            # Layered horizontal Japanese black-pine needle fan
            c.ellipse(lx, ly, sz * 1.35, sz * 0.55, col)
            c.line(lx - sz * 1.4, ly + 0.4, lx + sz * 1.4, ly - 0.4, col, 1.2)

    # Pass 1: Deep shaded foliage silhouette base (lower-shifted for volume)
    for tx, ty, rad in bough_tips:
        for _ in range(28):
            a = rng.uniform(0.0, math.tau)
            r = math.sqrt(rng.random()) * rad
            px = tx + math.cos(a) * r * 1.15
            py = ty + math.sin(a) * r * 0.84 + 3.2
            stamp_leaf(px, py, c_deep, rng.uniform(2.0, 3.6))

    # Re-etch a few twig hints inside lower shadow so branches feel integrated
    for tx, ty, _ in bough_tips[:6]:
        c.line(cx_root, cy_root, (cx_root + tx) * 0.62, (cy_root + ty) * 0.62, twig_col, 1.8)

    # Pass 2: Rich midtone blossom/leaf layer
    for tx, ty, rad in bough_tips:
        for _ in range(30):
            a = rng.uniform(0.0, math.tau)
            r = math.sqrt(rng.random()) * (rad * 0.96)
            px = tx + math.cos(a) * r * 1.12
            py = ty + math.sin(a) * r * 0.78 + 0.5
            col = c_mid if py > ty - rad * 0.15 else c_bright
            stamp_leaf(px, py, col, rng.uniform(1.8, 3.2))

    # Pass 3: Sunlit upper-left golden-hour crown highlights (creates crisp anime volume!)
    for tx, ty, rad in bough_tips:
        if ty > h * 0.72:
            continue
        for _ in range(18):
            a = rng.uniform(-math.pi * 0.95, -math.pi * 0.08)
            r = rng.uniform(0.15, 0.92) * rad
            px = tx + math.cos(a) * r * 1.06 - 1.2
            py = ty + math.sin(a) * r * 0.72 - 1.5
            col = c_sun if rng.random() < 0.62 else c_bright
            stamp_leaf(px, py, col, rng.uniform(1.5, 2.7))

    # Pass 4: Delicate airy outer blossoms/petals & golden sunlit sparkles
    for tx, ty, rad in bough_tips:
        for _ in range(7):
            a = rng.uniform(0.0, math.tau)
            r = rng.uniform(0.88, 1.24) * rad
            px = tx + math.cos(a) * r * 1.12
            py = ty + math.sin(a) * r * 0.85
            if 2 <= px < w - 2 and 2 <= py < h - 2:
                col = c_spark if py < ty else c_mid
                c.ellipse(px, py, rng.uniform(1.1, 1.8), rng.uniform(0.9, 1.5), col)

    return c


def make_wisteria_garland(seed: int, is_gold: bool) -> Canvas:
    """64x96 hanging sakura/wisteria blossom garland card for the Colossal Sakura Sky-Tree."""
    w, h = 64, 96
    c = Canvas(w, h)
    rng = random.Random(seed)
    stem = hex_col("#4a332b")
    if is_gold:
        c_deep = hex_col("#c9883c")
        c_mid = hex_col("#f2be63")
        c_hi = hex_col("#fff0b5")
    else:
        c_deep = hex_col("#b55778")
        c_mid = hex_col("#f09cb8")
        c_hi = hex_col("#ffe6ef")

    strands = [11.0, 22.0, 33.0, 44.0, 54.0]
    for sx in strands:
        slen = rng.uniform(44.0, 86.0)
        sway = rng.uniform(-4.5, 4.5)
        y = 3.0
        while y < slen:
            t = y / slen
            px = sx + math.sin(t * math.pi * 1.5) * sway
            c.set(px, y, stem)
            rad = max(1.2, (1.0 - t * 0.62) * 3.8)
            c.ellipse(px + rng.uniform(-1.5, 1.5), y + 1.0, rad, rad * 0.9, c_deep)
            c.ellipse(px + rng.uniform(-1.0, 1.0), y, rad * 0.8, rad * 0.72, c_mid)
            if rng.random() < 0.58:
                c.ellipse(px - 0.8, y - 0.8, rad * 0.5, rad * 0.45, c_hi)
            y += rng.uniform(3.2, 5.2)
    return c


# ==============================================================================
# 2. ANIME CUMULUS CLOUD BANK CARDS & NOREN SHOP CURTAINS
# ==============================================================================
def make_cloud_bank(seed: int) -> Canvas:
    """256x128 Makoto Shinkai sunlit cumulus cloud bank card with golden-cream tops and soft blue-lavender undersides."""
    w, h = 256, 128
    c = Canvas(w, h)
    rng = random.Random(seed)

    # Layer puffs back-to-front: shadow base -> warm peach mid -> luminous cream crown
    puffs: List[Tuple[float, float, float, float]] = []
    for i in range(18):
        t = i / 17.0
        px = 24.0 + t * (w - 48.0) + rng.uniform(-8.0, 8.0)
        arch = math.sin(t * math.pi)
        py = h * 0.74 - arch * (h * 0.34) + rng.uniform(-8.0, 10.0)
        rx = 18.0 + arch * 22.0 + rng.uniform(-4.0, 8.0)
        ry = 14.0 + arch * 18.0 + rng.uniform(-3.0, 6.0)
        puffs.append((px, py, rx, ry))

    col_base_shadow = (166, 178, 206, 225)
    col_soft_blue = (196, 204, 224, 235)
    col_peach = (242, 214, 192, 245)
    col_cream = (255, 244, 226, 255)
    col_sun_rim = (255, 252, 242, 255)

    for px, py, rx, ry in puffs:
        c.ellipse(px, py + 9.0, rx * 1.12, ry * 0.85, col_base_shadow)
    for px, py, rx, ry in puffs:
        c.ellipse(px, py + 4.0, rx * 1.02, ry * 0.88, col_soft_blue)
    for px, py, rx, ry in puffs:
        c.ellipse(px - 2.0, py - 2.0, rx * 0.92, ry * 0.82, col_peach)
    for px, py, rx, ry in puffs:
        c.ellipse(px - 4.0, py - 6.0, rx * 0.76, ry * 0.68, col_cream)
    for px, py, rx, ry in puffs:
        if py < h * 0.60:
            c.ellipse(px - 5.0, py - 9.0, rx * 0.52, ry * 0.42, col_sun_rim)

    # Feather bottom edge so cloud banks blend softly into the sea of clouds
    for y in range(h - 24, h):
        fade = max(0.0, (h - 1 - y) / 24.0)
        off = y * w
        for x in range(w):
            r, g, b, a = c.px[off + x]
            if a > 0:
                c.px[off + x] = (r, g, b, int(a * fade))
    return c


def make_noren_curtain(kind: str) -> Canvas:
    """64x48 traditional Japanese 3-panel split cloth Noren shop curtain."""
    w, h = 64, 48
    c = Canvas(w, h)
    palettes = {
        "ramen": (hex_col("#9c2420"), hex_col("#7a1916"), hex_col("#f5ead6")),
        "tea": (hex_col("#275243"), hex_col("#1b3b30"), hex_col("#f2e4c4")),
        "masks": (hex_col("#26355e"), hex_col("#1a2442"), hex_col("#ffd87d")),
        "bathhouse": (hex_col("#1f4d78"), hex_col("#163859"), hex_col("#f7f0e2")),
    }
    base, dark, ink = palettes.get(kind, palettes["ramen"])
    # Top wooden rod & cloth header
    c.rect(0, 0, w - 1, 3, hex_col("#3b261a"))
    c.rect(0, 4, w - 1, 9, dark)

    # 3 hanging panels with crisp 2px split slits between them
    panels = [(1, 19), (22, 41), (44, 62)]
    for x0, x1 in panels:
        c.rect(x0, 9, x1, h - 2, base)
        # Subtle woven cloth vertical shading
        for x in range(x0, x1 + 1):
            if (x - x0) % 4 == 0:
                c.line(x, 9, x, h - 2, dark, 1.0)
        c.line(x0, h - 2, x1, h - 2, dark, 1.0)
        cx = (x0 + x1) * 0.5
        cy = 27.0
        # Traditional circular kamon emblem / stylized wave / steam crest
        c.ellipse(cx, cy, 6.2, 6.2, ink)
        c.ellipse(cx, cy, 4.4, 4.4, base)
        if kind == "bathhouse":
            # Classic ゆ (onsen) steam waves
            for sx in (-2.5, 0.0, 2.5):
                c.line(cx + sx, cy + 2.5, cx + sx, cy - 2.5, ink, 1.0)
        elif kind == "ramen":
            # Bowl + steam motif
            c.rect(cx - 3, cy + 1, cx + 3, cy + 2, ink)
            c.line(cx - 2, cy - 2, cx - 2, cy - 1, ink, 1.0)
            c.line(cx + 2, cy - 2, cx + 2, cy - 1, ink, 1.0)
        elif kind == "tea":
            # Tea leaf diamond
            c.poly([(cx, cy - 3), (cx + 3, cy), (cx, cy + 3), (cx - 3, cy)], ink)
        else:
            # Kitsune diamond + eyes
            c.poly([(cx - 3, cy - 2), (cx + 3, cy - 2), (cx, cy + 3)], ink)
    return c


def make_ofuda_talisman() -> Canvas:
    """24x48 glowing cream/vermilion Japanese shrine paper talisman."""
    w, h = 24, 48
    c = Canvas(w, h)
    c.rect(3, 2, 20, 45, hex_col("#fff3d6"))
    c.rect(4, 3, 19, 44, hex_col("#ffe8b8"))
    # Vermilion border & sacred brushstroke calligraphy
    c.rect(5, 4, 18, 5, hex_col("#d93228"))
    c.rect(5, 42, 18, 43, hex_col("#d93228"))
    c.line(11, 9, 12, 39, hex_col("#241b1a"), 2.0)
    c.line(7, 13, 16, 13, hex_col("#241b1a"), 1.5)
    c.line(8, 20, 15, 22, hex_col("#241b1a"), 1.5)
    c.line(7, 29, 16, 27, hex_col("#241b1a"), 1.5)
    c.ellipse(11.5, 35.0, 3.0, 3.0, hex_col("#d93228"))
    c.apply_outline(hex_col("#331c16"))
    return c


# ==============================================================================
# 3. ZONE-4 HARMONIZED PIXEL-ART NPCs (71x67, baseline y=65, crisp 1px outline)
# ==============================================================================
def draw_japanese_npc_frame(spec: dict, anim: str, fi: int, total: int) -> Canvas:
    """
    Draws a high-detail 71x67 pixel-art Japanese anime sky-city character
    matching SECTOR ZERO's Player3D pixel density, proportion, and shading.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (1.2 if anim == "walk" else 0.6)))
    stride = math.sin(phase) * (4.2 if anim == "walk" else 0.0)
    arm_swing = math.sin(phase + math.pi) * (3.2 if anim == "walk" else 0.6)

    cx = 35
    # Colors
    skin = hex_col(spec.get("skin", "#f0ccb0"))
    skin_sh = hex_col(spec.get("skin_sh", "#cfa284"))
    hair = hex_col(spec.get("hair", "#1e1a26"))
    hair_hi = hex_col(spec.get("hair_hi", "#3c364d"))
    robe = hex_col(spec["robe"])
    robe_sh = hex_col(spec["robe_sh"])
    robe_hi = hex_col(spec["robe_hi"])
    obi = hex_col(spec["obi"])
    obi_hi = hex_col(spec["obi_hi"])
    skirt = hex_col(spec.get("skirt", spec["robe"]))
    skirt_sh = hex_col(spec.get("skirt_sh", spec["robe_sh"]))
    sandal = hex_col("#5e3e28")
    sock = hex_col("#f0ece4")

    # Feet / wooden geta sandals + white tabi socks (baseline y=64..65)
    l_foot_x = cx - 4 + stride
    r_foot_x = cx + 4 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.0) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.0) if anim == "walk" else 0.0
    for fx, lift in ((l_foot_x, l_lift), (r_foot_x, r_lift)):
        fy = 64 - lift
        c.rect(fx - 2, fy - 3, fx + 3, fy - 1, sock)
        c.rect(fx - 3, fy - 1, fx + 4, fy, sandal)

    # Lower kimono / hakama skirt (wide elegant silhouette)
    hip_y = 40 + bob
    hem_y = 61 + (bob // 2)
    flare = 9 if spec.get("hakama") else 7
    c.poly([
        (cx - 7, hip_y),
        (cx + 7, hip_y),
        (cx + flare + (abs(stride) * 0.35), hem_y),
        (cx - flare - (abs(stride) * 0.35), hem_y),
    ], skirt)
    # Shaded right & central pleat folds
    c.poly([
        (cx + 2, hip_y),
        (cx + 7, hip_y),
        (cx + flare + (abs(stride) * 0.35), hem_y),
        (cx + 2, hem_y),
    ], skirt_sh)
    c.line(cx - 2, hip_y + 2, cx - 3, hem_y - 1, skirt_sh, 1.0)
    if spec.get("hem_trim"):
        c.line(cx - flare, hem_y - 2, cx + flare, hem_y - 2, hex_col(spec["hem_trim"]), 1.5)

    # Back arm / kimono sleeve
    b_arm_x = cx - 8 - arm_swing * 0.5
    b_arm_y = 33 + bob
    c.poly([
        (cx - 6, 26 + bob),
        (b_arm_x - 3, b_arm_y + 6),
        (b_arm_x + 2, b_arm_y + 7),
        (cx - 3, 35 + bob),
    ], robe_sh)

    # Torso kimono / haori jacket (y=24..41)
    c.poly([
        (cx - 7, 25 + bob),
        (cx + 7, 25 + bob),
        (cx + 8, 41 + bob),
        (cx - 8, 41 + bob),
    ], robe)
    # Left sunlit plane & right shadow plane
    c.rect(cx - 7, 26 + bob, cx - 2, 39 + bob, robe_hi)
    c.rect(cx + 2, 26 + bob, cx + 7, 39 + bob, robe_sh)
    # Iconic Y-shaped overlapping kimono collar (white juban under-collar)
    c.line(cx - 3, 24 + bob, cx + 1, 31 + bob, hex_col("#f7f2e8"), 1.6)
    c.line(cx + 3, 24 + bob, cx, 30 + bob, hex_col("#e0d8c8"), 1.3)

    # Broad ornate Obi sash around waist (y=36..41)
    c.rect(cx - 8, 36 + bob, cx + 8, 41 + bob, obi)
    c.rect(cx - 7, 37 + bob, cx + 2, 39 + bob, obi_hi)
    # Obi knot bow at back/side
    c.rect(cx - 10, 36 + bob, cx - 7, 42 + bob, obi)

    # Head & neck (y=12..24)
    head_y = 17 + bob
    c.rect(cx - 2, 22 + bob, cx + 2, 25 + bob, skin_sh)
    c.ellipse(cx, head_y, 5.2, 5.8, skin)
    c.ellipse(cx + 2.0, head_y + 0.8, 3.0, 4.4, skin_sh)
    # Eyes (facing right by default)
    c.set(cx + 2, head_y, hex_col("#1a141c"))
    c.set(cx + 4, head_y, hex_col("#1a141c"))

    # Hair style + accessories
    hair_style = spec.get("hair_style", "bun")
    c.ellipse(cx - 0.8, head_y - 3.5, 5.8, 3.6, hair)
    c.rect(cx - 6, head_y - 3, cx - 2, head_y + 3, hair)
    c.line(cx - 4, head_y - 5, cx + 3, head_y - 5, hair_hi, 1.3)

    if hair_style == "miko_long":
        # Flowing dark indigo shrine-archivist hair + crimson-gold ribbon!
        c.poly([(cx - 6, head_y), (cx - 10, head_y + 18), (cx - 4, head_y + 20), (cx - 2, head_y + 4)], hair)
        c.rect(cx - 7, head_y + 5, cx - 4, head_y + 7, hex_col("#d93026"))
        c.set(cx - 5, head_y + 6, hex_col("#ffd870"))
    elif hair_style == "bun":
        c.ellipse(cx - 4.5, head_y - 5.5, 3.0, 2.8, hair)
        c.line(cx - 6, head_y - 7, cx - 2, head_y - 4, hex_col("#f5c25b"), 1.2)
    elif hair_style == "hachimaki":
        # Traditional twisted merchant headband
        c.rect(cx - 6, head_y - 4, cx + 5, head_y - 3, hex_col("#f5f0e6"))
        c.line(cx - 6, head_y - 3, cx - 10, head_y + 1, hex_col("#f5f0e6"), 1.4)
    elif hair_style == "kasa":
        # Wide woven conical bamboo sedge hat (Kasa)
        c.poly([
            (cx, head_y - 10),
            (cx + 12, head_y - 2),
            (cx - 12, head_y - 2),
        ], hex_col("#c9a86b"))
        c.line(cx - 11, head_y - 2, cx + 11, head_y - 2, hex_col("#8f6f3b"), 1.5)
        c.line(cx, head_y - 10, cx - 8, head_y - 3, hex_col("#e6ca8e"), 1.2)

    # Front arm & signature prop!
    f_arm_x = cx + 6 + arm_swing * 0.6
    f_arm_y = 34 + bob
    c.poly([
        (cx + 3, 27 + bob),
        (f_arm_x + 3, f_arm_y + 4),
        (f_arm_x - 2, f_arm_y + 6),
        (cx + 1, 35 + bob),
    ], robe_hi)
    c.ellipse(f_arm_x + 2, f_arm_y + 3, 1.8, 1.8, skin)

    prop = spec.get("prop", "")
    if prop == "archivist_scroll":
        # Glowing turquoise-gold ancient biosphere scroll held by Archivist Lyra
        c.rect(f_arm_x + 2, f_arm_y - 4, f_arm_x + 6, f_arm_y + 7, hex_col("#f5e8c6"))
        c.rect(f_arm_x + 1, f_arm_y - 5, f_arm_x + 7, f_arm_y - 4, hex_col("#d4a442"))
        c.rect(f_arm_x + 1, f_arm_y + 7, f_arm_x + 7, f_arm_y + 8, hex_col("#d4a442"))
        c.line(f_arm_x + 4, f_arm_y - 2, f_arm_x + 4, f_arm_y + 5, hex_col("#3ce0d4"), 1.5)
    elif prop == "parasol":
        # Traditional sakura-vermilion Japanese wagasa paper parasol held overhead!
        px = cx + 5
        py = head_y - 10
        c.line(f_arm_x + 2, f_arm_y + 2, px, py + 2, hex_col("#4a2d1b"), 1.5)
        c.poly([(px - 15, py + 3), (px, py - 4), (px + 15, py + 3)], hex_col("#e85d75"))
        c.poly([(px - 11, py + 3), (px, py - 3), (px + 4, py + 3)], hex_col("#ff9cb2"))
        c.line(px - 15, py + 3, px + 15, py + 3, hex_col("#8f243b"), 1.2)
    elif prop == "chochin":
        # Glowing warm paper chochin lantern dangling from a wooden rod
        rod_tip_x = f_arm_x + 10
        rod_tip_y = f_arm_y - 6
        c.line(f_arm_x + 2, f_arm_y + 2, rod_tip_x, rod_tip_y, hex_col("#4a2e1d"), 1.4)
        c.line(rod_tip_x, rod_tip_y, rod_tip_x, rod_tip_y + 5, hex_col("#291a12"), 1.0)
        ly = rod_tip_y + 9
        c.ellipse(rod_tip_x, ly, 4.2, 5.2, hex_col("#ffaa3b"))
        c.ellipse(rod_tip_x - 0.5, ly - 0.5, 2.8, 3.6, hex_col("#fff0b3"))
        c.rect(rod_tip_x - 3, ly - 5, rod_tip_x + 3, ly - 4, hex_col("#261812"))
        c.rect(rod_tip_x - 3, ly + 4, rod_tip_x + 3, ly + 5, hex_col("#261812"))
    elif prop == "gohei":
        # Sacred Shinto white-paper zig-zag wand
        c.line(f_arm_x + 2, f_arm_y + 5, f_arm_x + 5, f_arm_y - 12, hex_col("#6e4729"), 1.5)
        c.poly([
            (f_arm_x + 5, f_arm_y - 12),
            (f_arm_x + 11, f_arm_y - 8),
            (f_arm_x + 7, f_arm_y - 4),
            (f_arm_x + 11, f_arm_y),
            (f_arm_x + 5, f_arm_y - 3),
        ], hex_col("#fff9ed"))
    elif prop == "tea_tray":
        c.rect(f_arm_x + 1, f_arm_y + 2, f_arm_x + 11, f_arm_y + 4, hex_col("#5e2e1d"))
        c.rect(f_arm_x + 3, f_arm_y - 1, f_arm_x + 6, f_arm_y + 2, hex_col("#76a882"))
        c.rect(f_arm_x + 7, f_arm_y, f_arm_x + 10, f_arm_y + 2, hex_col("#e8dcc2"))
    elif prop == "staff":
        c.line(f_arm_x + 4, 21 + bob, f_arm_x + 6, 64, hex_col("#69462b"), 1.8)
    elif prop == "fan":
        c.poly([
            (f_arm_x + 2, f_arm_y + 2),
            (f_arm_x + 9, f_arm_y - 4),
            (f_arm_x + 10, f_arm_y + 2),
        ], hex_col("#f5d982"))

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 4. ZONE-4 HARMONIZED ENEMIES: SPIRIT LANTERN WISP & SHRINE RONIN
# ==============================================================================
def draw_spirit_wisp_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    56x56 Corrupted Spirit Lantern (spirit_wisp — replaces green cyber drones in Zone 4):
    Ornate floating crimson-violet traditional paper lantern fused with a glowing
    white-and-crimson kitsune/oni spirit mask, wooden caps, cursed fluttering ofuda
    talismans, and trailing crimson-violet spirit flames!
    """
    c = Canvas(56, 56)
    t = fi / float(max(1, total))
    phase = t * math.tau
    cx = 28.0
    cy = 26.0 + math.sin(phase) * 2.2
    if anim == "hurt" or anim == "stunned":
        cy += 2.5
    elif anim == "attack":
        cx += 2.5

    if anim == "death":
        # Bursting crimson-violet ember petals & dissolving lantern shards
        spread = t * 18.0
        for i in range(12):
            ang = i * (math.tau / 12.0) + t * 1.4
            px = cx + math.cos(ang) * (4.0 + spread)
            py = cy + math.sin(ang) * (4.0 + spread)
            r = max(1.0, (1.0 - t) * 4.0)
            col = hex_col("#ff4d6d") if i % 2 == 0 else hex_col("#b554ff")
            c.ellipse(px, py, r, r, col)
        if t < 0.5:
            c.ellipse(cx, cy, 8.0 * (1.0 - t), 8.0 * (1.0 - t), hex_col("#ffe0a3"))
        return c

    # Trailing crimson-violet spirit flame aura behind/above lantern
    flame_col_out = hex_col("#6e1d7a") if anim != "stunned" else hex_col("#336b7a")
    flame_col_mid = hex_col("#d92b5a") if anim != "stunned" else hex_col("#4ecdc4")
    flame_col_core = hex_col("#ffb866") if anim != "attack" else hex_col("#fff0a8")

    for i in range(5):
        ft = i / 4.0
        fx = cx - 4.0 - ft * 10.0 + math.sin(phase + i) * 2.0
        fy = cy - 4.0 - ft * 9.0 + math.cos(phase + i * 1.3) * 1.8
        rad = (1.0 - ft * 0.6) * 5.2
        c.ellipse(fx, fy, rad, rad * 1.15, flame_col_out)
        c.ellipse(fx + 0.8, fy + 0.5, rad * 0.62, rad * 0.72, flame_col_mid)

    # Cursed dangling purple-cream Ofuda paper strips beneath the lantern
    for sx in (-6.0, 0.0, 6.0):
        sway = math.sin(phase + sx) * 2.6
        c.line(cx + sx, cy + 12, cx + sx + sway, cy + 23, hex_col("#e6d2b8"), 2.4)
        c.line(cx + sx, cy + 14, cx + sx + sway * 0.7, cy + 20, hex_col("#b82552"), 1.0)

    # Main corrugated traditional crimson-violet paper chochin lantern body
    body_dark = hex_col("#591234")
    body_mid = hex_col("#a61e4d")
    body_glow = hex_col("#ff4d6d") if anim != "attack" else hex_col("#ff7a4d")
    c.ellipse(cx, cy, 12.5, 13.5, body_dark)
    c.ellipse(cx, cy - 0.5, 10.8, 12.0, body_mid)
    c.ellipse(cx + 1.0, cy - 1.0, 7.6, 9.2, body_glow)
    # Horizontal bamboo lantern ribs
    for ry in (-6, -2, 2, 6):
        c.line(cx - 10, cy + ry, cx + 10, cy + ry, body_dark, 1.0)

    # Dark lacquered wooden lantern top & bottom caps + golden ring bail
    c.rect(cx - 8, cy - 15, cx + 8, cy - 12, hex_col("#1f1621"))
    c.rect(cx - 7, cy + 11, cx + 7, cy + 14, hex_col("#1f1621"))
    c.rect(cx - 3, cy - 18, cx + 3, cy - 15, hex_col("#d9a441"))

    # Glowing ghostly white-and-crimson Kitsune/Hannya Spirit Mask mounted on the front!
    mx = cx + 2.5
    my = cy - 0.5
    c.poly([
        (mx - 6, my - 7),
        (mx - 3, my - 11),  # left ear
        (mx + 2, my - 7),
        (mx + 6, my - 11),  # right ear
        (mx + 8, my - 3),
        (mx + 4, my + 7),
        (mx - 4, my + 6),
    ], hex_col("#f5eee6"))
    # Crimson shrine mask markings
    c.line(mx - 4, my - 5, mx - 2, my - 9, hex_col("#cf233f"), 1.2)
    c.line(mx + 3, my - 5, mx + 5, my - 9, hex_col("#cf233f"), 1.2)
    c.line(mx - 3, my + 3, mx + 3, my + 3, hex_col("#cf233f"), 1.2)
    # Piercing glowing eyes (gold/amber normally, blazing crimson during telegraph attack!)
    eye_col = hex_col("#fff299") if anim == "attack" else flame_col_core
    c.rect(mx - 3, my - 2, mx - 1, my, eye_col)
    c.rect(mx + 2, my - 2, mx + 4, my, eye_col)

    if anim == "stunned":
        # Flickering teal disruption arcs
        c.line(cx - 12, cy - 4, cx + 12, cy + 4, hex_col("#75fff0"), 1.2)

    c.apply_outline(OUTLINE)
    return c


def draw_shrine_ronin_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Corrupted Shrine Ronin (shrine_ronin — replaces Sector 04 blue rifleman in Zone 4):
    Dark obsidian-lacquered samurai armor, horned golden-crimson Kabuto helmet,
    glowing crimson Oni-mask visor, tattered dark-crimson haori cloak, and a
    blazing crimson energy katana blade!
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    if anim == "death":
        # Collapsing samurai kneeling/falling onto the flagstones
        fall = min(1.0, t * 1.25)
        cx = 34
        by = int(round(46 + fall * 15))
        c.ellipse(cx, by, 14, 6, hex_col("#1d1a26"))
        c.rect(cx - 10, by - 4, cx + 8, by + 2, hex_col("#7a1628"))
        c.ellipse(cx + 8, by - 2, 5, 4, hex_col("#272436"))
        c.line(cx - 16, by + 2, cx + 14, by + 3, hex_col("#ff3855"), 1.5)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.2 if anim == "walk" else 0.7)))
    stride = math.sin(phase) * (5.0 if anim == "walk" else 0.0)
    lean = 0
    if anim == "attack" or anim == "attack_heavy":
        lean = int(round(math.sin(t * math.pi) * 6.0))
    elif anim == "hurt":
        lean = -4

    cx = 34 + lean
    armor_dk = hex_col("#161522")
    armor_mid = hex_col("#2a283d")
    armor_hi = hex_col("#464563")
    crimson = hex_col("#9e1932")
    crimson_hi = hex_col("#d92b48")
    gold = hex_col("#d9a645")
    gold_hi = hex_col("#ffe082")
    blade_core = hex_col("#ffccd5")
    blade_glow = hex_col("#ff2e4c")

    # Tattered dark-crimson haori cloak fluttering behind
    cloak_sway = math.sin(phase) * 3.0
    c.poly([
        (cx - 6, 25 + bob),
        (cx - 17 - cloak_sway, 55 + bob),
        (cx - 11 - cloak_sway * 0.6, 58 + bob),
        (cx - 4, 52 + bob),
        (cx - 2, 30 + bob),
    ], crimson)
    c.line(cx - 6, 28 + bob, cx - 15 - cloak_sway, 54 + bob, crimson_hi, 1.5)

    # Armored suneate greaves & dark hakama legs
    l_fx = cx - 5 + stride
    r_fx = cx + 5 - stride
    for fx, is_front in ((l_fx, False), (r_fx, True)):
        leg_c = armor_mid if is_front else armor_dk
        c.poly([(cx - 3 if not is_front else cx + 1, 41 + bob), (fx - 3, 62), (fx + 3, 62), (cx + 2 if not is_front else cx + 6, 41 + bob)], leg_c)
        # Layered tassets & crimson lacing
        c.rect(fx - 3, 53, fx + 3, 62, armor_dk)
        c.line(fx - 2, 55, fx + 2, 55, crimson, 1.2)
        c.rect(fx - 3, 62, fx + 5, 65, hex_col("#12101a"))

    # Kusazuri armored waist skirt plates
    c.poly([
        (cx - 9, 38 + bob),
        (cx + 9, 38 + bob),
        (cx + 11, 48 + bob),
        (cx - 11, 48 + bob),
    ], armor_mid)
    for px in (-6, 0, 6):
        c.line(cx + px, 41 + bob, cx + px, 47 + bob, crimson, 1.4)
    c.rect(cx - 9, 37 + bob, cx + 9, 40 + bob, crimson)
    c.rect(cx - 4, 37 + bob, cx + 4, 39 + bob, gold)

    # Do cuirass chest armor (lacquered lamellar plates)
    c.poly([
        (cx - 8, 24 + bob),
        (cx + 8, 24 + bob),
        (cx + 8, 38 + bob),
        (cx - 8, 38 + bob),
    ], armor_mid)
    c.rect(cx - 6, 25 + bob, cx + 2, 36 + bob, armor_hi)
    for ry in (28, 31, 34):
        c.line(cx - 7, ry + bob, cx + 7, ry + bob, crimson, 1.0)

    # Broad layered Sode shoulder guards
    c.poly([(cx - 12, 24 + bob), (cx - 5, 22 + bob), (cx - 4, 33 + bob), (cx - 12, 32 + bob)], armor_dk)
    c.line(cx - 11, 27 + bob, cx - 5, 27 + bob, gold, 1.2)
    c.poly([(cx + 5, 22 + bob), (cx + 12, 24 + bob), (cx + 12, 32 + bob), (cx + 4, 33 + bob)], armor_mid)
    c.line(cx + 5, 27 + bob, cx + 11, 27 + bob, gold, 1.2)

    # Kabuto Samurai Helmet + Crescent Maedate Crest + Glowing Crimson Oni Visor!
    hy = 15 + bob
    # Neck guard (shikoro)
    c.poly([(cx - 9, hy + 2), (cx + 8, hy + 2), (cx + 10, hy + 8), (cx - 10, hy + 8)], armor_dk)
    c.line(cx - 9, hy + 5, cx + 9, hy + 5, crimson, 1.2)
    # Helmet bowl
    c.ellipse(cx, hy - 1, 6.8, 5.5, armor_mid)
    c.ellipse(cx - 1.5, hy - 2.5, 4.0, 2.5, armor_hi)
    # Iconic golden V-crescent samurai crest (Maedate)
    c.line(cx + 2, hy - 5, cx - 4, hy - 12, gold, 2.0)
    c.line(cx + 2, hy - 5, cx + 9, hy - 12, gold_hi, 2.0)
    c.ellipse(cx + 2, hy - 5, 2.0, 2.0, crimson_hi)
    # Oni-mask face & blazing crimson visor eyes
    c.rect(cx - 2, hy - 1, cx + 6, hy + 6, hex_col("#12101a"))
    c.rect(cx + 1, hy + 1, cx + 5, hy + 2, hex_col("#ff2e4c"))
    c.set(cx + 4, hy + 1, hex_col("#fff0a8"))
    # Oni fangs accent
    c.set(cx + 2, hy + 5, hex_col("#e8dfd5"))
    c.set(cx + 5, hy + 5, hex_col("#e8dfd5"))

    # Crimson Energy Katana pose depending on animation state!
    if anim == "attack" or anim == "attack_heavy":
        # Dramatic sweeping crimson katana slash arc!
        hilt_x, hilt_y = cx + 9, 30 + bob
        c.line(cx + 5, 28 + bob, hilt_x, hilt_y, armor_hi, 2.5)
        if t < 0.45:
            # Raised high overhead iaijutsu windup
            tip_x, tip_y = hilt_x - 10, hilt_y - 22
        else:
            # Forward blazing crimson slash + energy trail!
            tip_x, tip_y = hilt_x + 21, hilt_y + 7
            # Glowing crimson slash smear arc
            for arc_i in range(6):
                ang = math.radians(-65 + arc_i * 20)
                ax = cx + 8 + math.cos(ang) * 20
                ay = 29 + bob + math.sin(ang) * 18
                c.ellipse(ax, ay, 2.5 if anim == "attack_heavy" else 1.8, 2.5, blade_glow)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_glow, 3.4 if anim == "attack_heavy" else 2.6)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.2)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)
    else:
        # Guard stance: katana held angled forward-downward, pulsing crimson edge
        hilt_x, hilt_y = cx + 8, 35 + bob
        c.line(cx + 5, 28 + bob, hilt_x, hilt_y, armor_hi, 2.5)
        tip_x = hilt_x + 17
        tip_y = hilt_y - 9 + int(round(math.sin(phase) * 1.5))
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_glow, 2.8)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.1)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generated: List[str] = []

    # 1. Painterly Sakura, Maple & Pine Cluster Cards
    sakura_palettes = [
        (hex_col("#9e4265"), hex_col("#e07c9e"), hex_col("#f7b2c9"), hex_col("#ffe3ed"), hex_col("#fff7d6")),
        (hex_col("#8f3b5c"), hex_col("#d96f94"), hex_col("#f5a6c2"), hex_col("#ffdae7"), hex_col("#fff5cc")),
        (hex_col("#b04c6e"), hex_col("#eb8aa8"), hex_col("#ffc2d4"), hex_col("#ffecf2"), hex_col("#fff9de")),
    ]
    for i, pal in enumerate(sakura_palettes):
        p = OUT_DIR / f"sakura_cluster_{i}.png"
        make_foliage_cluster_card(8100 + i * 71, pal, hex_col("#3b2520"), "sakura").save_png(p)
        generated.append(p.name)

    maple_palettes = [
        (hex_col("#751a1c"), hex_col("#bd3024"), hex_col("#e85d2e"), hex_col("#ffa64d"), hex_col("#ffe394")),
        (hex_col("#822519"), hex_col("#cc4b21"), hex_col("#f08030"), hex_col("#ffc059"), hex_col("#fff0ad")),
    ]
    for i, pal in enumerate(maple_palettes):
        p = OUT_DIR / f"maple_cluster_{i}.png"
        make_foliage_cluster_card(8200 + i * 67, pal, hex_col("#38231b"), "maple").save_png(p)
        generated.append(p.name)

    pine_pal = (hex_col("#193d2b"), hex_col("#296342"), hex_col("#438756"), hex_col("#7db36b"), hex_col("#c8db8c"))
    p_pine = OUT_DIR / "pine_bough_0.png"
    make_foliage_cluster_card(8301, pine_pal, hex_col("#38271d"), "pine").save_png(p_pine)
    generated.append(p_pine.name)

    for i in range(2):
        p = OUT_DIR / f"wisteria_garland_{i}.png"
        make_wisteria_garland(8400 + i * 37, is_gold=(i == 1)).save_png(p)
        generated.append(p.name)

    # 2. Sunlit Anime Cumulus Cloud Bank Cards
    for i in range(3):
        p = OUT_DIR / f"cloud_bank_{i}.png"
        make_cloud_bank(8500 + i * 113).save_png(p)
        generated.append(p.name)

    # 3. Noren Shop Curtains & Ofuda Talisman
    for kind in ("ramen", "tea", "masks", "bathhouse"):
        p = OUT_DIR / f"noren_{kind}.png"
        make_noren_curtain(kind).save_png(p)
        generated.append(p.name)
    p_ofuda = OUT_DIR / "ofuda_talisman.png"
    make_ofuda_talisman().save_png(p_ofuda)
    generated.append(p_ofuda.name)

    # 4. Zone 4 Harmonized Pixel-Art NPCs (Archivist Lyra + 6 Sky-City Townsfolk)
    npc_specs = {
        "archivist_lyra_miko": {
            "robe": "#f2ece1", "robe_sh": "#cfc6b8", "robe_hi": "#fffaf0",
            "skirt": "#b8242b", "skirt_sh": "#82151d", "hakama": True,
            "obi": "#d9a441", "obi_hi": "#ffe082", "hem_trim": "#e6b855",
            "hair": "#1c1f33", "hair_hi": "#394066", "hair_style": "miko_long",
            "prop": "archivist_scroll",
        },
        "cloud_kimono_sakura": {
            "robe": "#e0849c", "robe_sh": "#b35872", "robe_hi": "#f7b2c4",
            "skirt": "#d4728c", "skirt_sh": "#a34963", "hakama": False,
            "obi": "#d9a441", "obi_hi": "#ffdf85", "hem_trim": "#fff0f5",
            "hair": "#241926", "hair_hi": "#4a354d", "hair_style": "bun",
            "prop": "parasol",
        },
        "cloud_yukata_indigo": {
            "robe": "#2a4570", "robe_sh": "#1a2d4d", "robe_hi": "#41659e",
            "skirt": "#243b61", "skirt_sh": "#162640", "hakama": False,
            "obi": "#e6d2a8", "obi_hi": "#fff1d1", "hem_trim": "#7098c9",
            "hair": "#1b1c24", "hair_hi": "#393b4d", "hair_style": "short",
            "prop": "fan",
        },
        "cloud_merchant_tea": {
            "robe": "#c45c33", "robe_sh": "#8f3b1d", "robe_hi": "#e07b4f",
            "skirt": "#3b3532", "skirt_sh": "#24201e", "hakama": False,
            "obi": "#2e5c4c", "obi_hi": "#47856e", "hem_trim": "#f0d49c",
            "hair": "#261b18", "hair_hi": "#4a3630", "hair_style": "hachimaki",
            "prop": "tea_tray",
        },
        "cloud_lantern_bearer": {
            "robe": "#2f6b69", "robe_sh": "#1d4745", "robe_hi": "#4b918e",
            "skirt": "#255755", "skirt_sh": "#183b39", "hakama": False,
            "obi": "#c94632", "obi_hi": "#eb6c54", "hem_trim": "#f5d68e",
            "hair": "#211c29", "hair_hi": "#423a52", "hair_style": "bun",
            "prop": "chochin",
        },
        "cloud_shrine_attendant": {
            "robe": "#f5efe6", "robe_sh": "#d1c9bd", "robe_hi": "#ffffff",
            "skirt": "#cc362b", "skirt_sh": "#94211a", "hakama": True,
            "obi": "#94211a", "obi_hi": "#d64538", "hem_trim": "#f7ebd4",
            "hair": "#1f1821", "hair_hi": "#3d3042", "hair_style": "bun",
            "prop": "gohei",
        },
        "cloud_elder_scholar": {
            "robe": "#557054", "robe_sh": "#394d38", "robe_hi": "#749673",
            "skirt": "#424a42", "skirt_sh": "#2a302a", "hakama": True,
            "obi": "#8f6d3d", "obi_hi": "#bd9559", "hem_trim": "#d6c59c",
            "hair": "#c9c7c3", "hair_hi": "#ebeae6", "hair_style": "kasa",
            "prop": "staff",
        },
    }
    for name, spec in npc_specs.items():
        idle_frames = [draw_japanese_npc_frame(spec, "idle", i, 4) for i in range(4)]
        walk_frames = [draw_japanese_npc_frame(spec, "walk", i, 6) for i in range(6)]
        save_strip(OUT_DIR / f"{name}_idle.png", idle_frames)
        save_strip(OUT_DIR / f"{name}_walk.png", walk_frames)
        generated.extend([f"{name}_idle.png", f"{name}_walk.png"])

    # 5. Zone 4 Harmonized Enemies: Spirit Lantern Wisp & Corrupted Shrine Ronin
    wisp_anims = {"idle": 4, "walk": 4, "attack": 4, "hurt": 2, "stunned": 2, "death": 5}
    for aname, fcount in wisp_anims.items():
        frames = [draw_spirit_wisp_frame(aname, i, fcount) for i in range(fcount)]
        save_strip(OUT_DIR / f"spirit_wisp_{aname}.png", frames)
        generated.append(f"spirit_wisp_{aname}.png")

    ronin_anims = {"idle": 4, "walk": 6, "attack": 5, "attack_heavy": 5, "hurt": 2, "stunned": 2, "death": 5}
    for aname, fcount in ronin_anims.items():
        frames = [draw_shrine_ronin_frame(aname, i, fcount) for i in range(fcount)]
        save_strip(OUT_DIR / f"shrine_ronin_{aname}.png", frames)
        generated.append(f"shrine_ronin_{aname}.png")

    print(f"Generated {len(generated)} Cloudhaven Sanctuary pixel-art assets in {OUT_DIR}")


if __name__ == "__main__":
    main()
