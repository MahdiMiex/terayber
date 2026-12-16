#!/usr/bin/env python3
"""
Phase 11A Asset Generator — CLOUDHAVEN SKY-CITADEL (Zone 4: Japanese Anime Sky-Metropolis).
Generates crisp pixel-art / painterly alpha-cutout textures and multi-frame
character, folklore creature, and melee duelist spritesheets into assets/sprites/cloudhaven/:

Foliage & Environment Cards:
  - sakura_cluster_{0,1,2}.png   (128x96 painterly twilight-rim blossom canopy cluster cards)
  - maple_cluster_{0,1}.png      (128x96 crimson-amber Japanese maple cluster cards)
  - pine_bough_0.png             (128x96 deep emerald Japanese black-pine bough card)
  - wisteria_garland_{0,1}.png   (64x96 hanging sakura/gold blossom garlands)
  - cloud_bank_{0,1,2}.png       (256x128 Makoto Shinkai golden-twilight cumulus cloud banks)
  - noren_{ramen,tea,masks,bathhouse}.png (64x48 split cloth shop curtains)
  - dojo_banner_{0,1}.png        (32x96 crimson-gold fluttering silk shrine/dojo banners)
  - ofuda_talisman.png           (24x48 glowing spirit shrine talisman)

Upgraded High-Detail Anime NPC Pixel-Art Spritesheets (71x67 per frame, baseline y=65, 1px #050912 outline):
  - archivist_lyra_miko_{idle,walk}.png (Shrine Archivist in crimson hakama, ivory haori & glowing scroll)
  - cloud_kimono_sakura_{idle,walk}.png (Patterned sakura-pink kimono townsfolk with wagasa parasol)
  - cloud_yukata_indigo_{idle,walk}.png (Seigaiha-wave indigo yukata poet with painted folding fan)
  - cloud_merchant_tea_{idle,walk}.png  (Teahouse chef in vermilion happi coat, hachimaki & tea tray)
  - cloud_lantern_bearer_{idle,walk}.png (Teal kimono attendant carrying glowing warm paper chochin)
  - cloud_shrine_attendant_{idle,walk}.png (White & vermilion shrine maiden with sacred gohei wand)
  - cloud_elder_scholar_{idle,walk}.png (Sage haori scholar with woven kasa hat & gnarled wooden staff)

Living Japanese Folklore Creatures (TEXTURE_FILTER_NEAREST, non-hostile ambient life):
  - creature_kitsune_{idle,walk}.png   (56x44 white shrine fox with crimson ear tips, red collar & fluffy wagging tail)
  - creature_sky_koi_{idle,walk}.png   (48x32 luminous floating golden-amber & vermilion koi with veil fins)
  - creature_crane_{idle,walk}.png     (48x36 graceful origami white spirit crane with crimson crown)
  - creature_tanuki_{idle,walk}.png    (48x44 playful leaf-hatted Tanuki with sake gourd & belly drum)
  - creature_kappa_{idle,walk}.png     (44x44 shy emerald river Kappa peeking with water-dish crown)
  - creature_kodama_idle.png           (28x32 tiny glowing jade-ivory Kodama tree spirit)

Zone 4 Melee Duelist & Support Enemy Spritesheets:
  - spirit_wisp_{idle,walk,attack,hurt,stunned,death}.png (56x56 crimson-violet spirit lantern wisp)
  - shrine_ronin_{idle,walk,attack,attack_heavy,hurt,stunned,death}.png (71x67 lacquered samurai duelist)
  - tengu_blademaster_{idle,walk,attack,attack_heavy,hurt,stunned,death}.png (71x67 crimson-masked winged Tengu swordsman)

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

    def set_dither(self, x: float, y: float, col_a: RGBA, col_b: RGBA, ratio: float = 0.5) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h:
            # Classic 2x2 Bayer ordered pixel dither for gritty HD-2D cloth & shadow texture
            bayer = ((ix & 1) + ((iy & 1) << 1)) * 0.25 + 0.125
            col = col_b if ratio > bayer else col_a
            if col[3] > 0:
                self.px[iy * self.w + ix] = col

    def poly_dither(self, pts: List[Tuple[float, float]], col_a: RGBA, col_b: RGBA, grad_axis: str = "x") -> None:
        if len(pts) < 3:
            return
        min_x = max(0, int(math.floor(min(p[0] for p in pts))))
        max_x = min(self.w - 1, int(math.ceil(max(p[0] for p in pts))))
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.h - 1, int(math.ceil(max(p[1] for p in pts))))
        span_x = max(1.0, float(max_x - min_x))
        span_y = max(1.0, float(max_y - min_y))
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
                    t = ((x - min_x) / span_x) if grad_axis == "x" else ((y - min_y) / span_y)
                    self.set_dither(x, y, col_a, col_b, t)

    def apply_tinted_outline(self, base_dark: RGBA = (0x0C, 0x10, 0x1E, 255), min_alpha: int = 120) -> None:
        """Gritty HD-2D selective pixel contour: blends neighbor hue into deep twilight indigo-charcoal
        so silhouettes stay crisp without harsh flat pure-black cartoon vector borders."""
        src = list(self.px)
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] > 20:
                    continue
                nr = ng = nb = cnt = 0
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h:
                        nc = src[ny * self.w + nx]
                        if nc[3] >= min_alpha:
                            nr += nc[0]
                            ng += nc[1]
                            nb += nc[2]
                            cnt += 1
                if cnt > 0:
                    ar = int((nr / cnt) * 0.24 + base_dark[0] * 0.76)
                    ag = int((ng / cnt) * 0.24 + base_dark[1] * 0.76)
                    ab = int((nb / cnt) * 0.28 + base_dark[2] * 0.72)
                    self.px[y * self.w + x] = (ar, ag, ab, 255)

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

    def line(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, thickness: float = 1.0, alpha_blend: bool = False) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(math.ceil(dist * 2.2)))
        r = max(0.0, (thickness - 1.0) * 0.5)
        ir = int(math.ceil(r))
        for i in range(steps + 1):
            t = i / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if r <= 0.25:
                self.set(px, py, col, alpha_blend)
            else:
                for dy in range(-ir, ir + 1):
                    for dx in range(-ir, ir + 1):
                        if dx * dx + dy * dy <= (r + 0.35) ** 2:
                            self.set(px + dx, py + dy, col, alpha_blend)

    def poly(self, pts: List[Tuple[float, float]], col: RGBA, alpha_blend: bool = False) -> None:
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
                    self.set(x, y, col, alpha_blend)

    def apply_outline(self, outline_col: RGBA = OUTLINE, min_alpha: int = 128) -> None:
        src = self.px[:]
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] < min_alpha:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h:
                            if src[ny * self.w + nx][3] >= min_alpha:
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
    w, h = 128, 96
    c = Canvas(w, h)
    rng = random.Random(seed)
    c_deep, c_mid, c_bright, c_sun, c_spark = palette

    cx_root = w * 0.5 + rng.uniform(-6.0, 6.0)
    cy_root = h * 0.78

    bough_tips: List[Tuple[float, float, float]] = []
    bough_count = 9 if leaf_style != "pine" else 7
    for bi in range(bough_count):
        ang = math.radians(-168.0 + (156.0 * bi / max(1, bough_count - 1)) + rng.uniform(-8.0, 8.0))
        dist = rng.uniform(26.0, 48.0)
        tx = max(16.0, min(w - 16.0, cx_root + math.cos(ang) * dist * 1.18))
        ty = max(14.0, min(h - 14.0, cy_root + math.sin(ang) * dist * 0.92 - 6.0))
        c.line(cx_root, cy_root, tx, ty, twig_col, 2.6)
        bough_tips.append((tx, ty, rng.uniform(11.0, 17.5)))
        if rng.random() < 0.72:
            mx = (cx_root + tx) * 0.55 + rng.uniform(-5.0, 5.0)
            my = (cy_root + ty) * 0.55 + rng.uniform(-5.0, 5.0)
            bough_tips.append((mx, my, rng.uniform(9.5, 14.5)))

    for _ in range(6):
        bough_tips.append((
            w * 0.5 + rng.uniform(-34.0, 34.0),
            h * 0.44 + rng.uniform(-18.0, 16.0),
            rng.uniform(11.0, 16.5),
        ))

    def stamp_leaf(lx: float, ly: float, col: RGBA, sz: float) -> None:
        if leaf_style == "sakura":
            c.ellipse(lx, ly, sz, sz * 0.78, col)
            if sz >= 2.2:
                c.set(lx + sz * 0.75, ly - 0.5, col)
                c.set(lx - sz * 0.75, ly + 0.5, col)
        elif leaf_style == "maple":
            c.ellipse(lx, ly, sz * 0.9, sz * 0.85, col)
            c.line(lx - sz * 1.1, ly, lx + sz * 1.1, ly, col, 1.0)
            c.line(lx, ly - sz * 1.0, lx, ly + sz * 0.9, col, 1.0)
        else:
            c.ellipse(lx, ly, sz * 1.35, sz * 0.55, col)
            c.line(lx - sz * 1.4, ly + 0.4, lx + sz * 1.4, ly - 0.4, col, 1.2)

    for tx, ty, rad in bough_tips:
        for _ in range(28):
            a = rng.uniform(0.0, math.tau)
            r = math.sqrt(rng.random()) * rad
            stamp_leaf(tx + math.cos(a) * r * 1.15, ty + math.sin(a) * r * 0.84 + 3.2, c_deep, rng.uniform(2.0, 3.6))

    for tx, ty, _ in bough_tips[:6]:
        c.line(cx_root, cy_root, (cx_root + tx) * 0.62, (cy_root + ty) * 0.62, twig_col, 1.8)

    for tx, ty, rad in bough_tips:
        for _ in range(30):
            a = rng.uniform(0.0, math.tau)
            r = math.sqrt(rng.random()) * (rad * 0.96)
            px = tx + math.cos(a) * r * 1.12
            py = ty + math.sin(a) * r * 0.78 + 0.5
            stamp_leaf(px, py, c_mid if py > ty - rad * 0.15 else c_bright, rng.uniform(1.8, 3.2))

    for tx, ty, rad in bough_tips:
        if ty > h * 0.72:
            continue
        for _ in range(18):
            a = rng.uniform(-math.pi * 0.95, -math.pi * 0.08)
            r = rng.uniform(0.15, 0.92) * rad
            px = tx + math.cos(a) * r * 1.06 - 1.2
            py = ty + math.sin(a) * r * 0.72 - 1.5
            stamp_leaf(px, py, c_sun if rng.random() < 0.62 else c_bright, rng.uniform(1.5, 2.7))

    for tx, ty, rad in bough_tips:
        for _ in range(7):
            a = rng.uniform(0.0, math.tau)
            r = rng.uniform(0.88, 1.24) * rad
            px = tx + math.cos(a) * r * 1.12
            py = ty + math.sin(a) * r * 0.85
            if 2 <= px < w - 2 and 2 <= py < h - 2:
                c.ellipse(px, py, rng.uniform(1.1, 1.8), rng.uniform(0.9, 1.5), c_spark if py < ty else c_mid)

    return c


def make_wisteria_garland(seed: int, is_gold: bool) -> Canvas:
    w, h = 64, 96
    c = Canvas(w, h)
    rng = random.Random(seed)
    stem = hex_col("#4a332b")
    if is_gold:
        c_deep, c_mid, c_hi = hex_col("#b87530"), hex_col("#eba84b"), hex_col("#ffe599")
    else:
        c_deep, c_mid, c_hi = hex_col("#9e4469"), hex_col("#e085a8"), hex_col("#ffd9e8")

    for sx in (11.0, 22.0, 33.0, 44.0, 54.0):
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
# 2. MAKOTO SHINKAI GOLDEN-TWILIGHT CUMULUS CLOUD BANKS, NOREN & DOJO BANNERS
# ==============================================================================
def make_cloud_bank(seed: int) -> Canvas:
    """256x128 Blue-Hour / Golden-Lantern Twilight cumulus cloud-tower:
    deep sapphire-indigo shaded bottom, twilight slate-violet mid-billows, warm amber-peach horizon rims."""
    w, h = 256, 128
    c = Canvas(w, h)
    rng = random.Random(seed)

    puffs: List[Tuple[float, float, float, float]] = []
    for i in range(20):
        t = i / 19.0
        px = 22.0 + t * (w - 44.0) + rng.uniform(-7.0, 7.0)
        arch = math.sin(t * math.pi)
        tower = arch ** 0.75 + 0.28 * math.sin(t * math.pi * 3.0) ** 2
        py = h * 0.78 - tower * (h * 0.40) + rng.uniform(-6.0, 8.0)
        rx = 18.0 + arch * 24.0 + rng.uniform(-3.0, 7.0)
        ry = 14.0 + tower * 18.0 + rng.uniform(-3.0, 6.0)
        puffs.append((px, py, rx, ry))

    col_indigo_shadow = (20, 32, 62, 224)
    col_twilight_mid = (46, 62, 102, 236)
    col_violet_soft = (88, 96, 138, 242)
    col_rose_body = (162, 122, 126, 244)
    col_amber_crest = (232, 158, 108, 248)

    for px, py, rx, ry in puffs:
        c.ellipse(px, py + 9.0, rx * 1.12, ry * 0.84, col_indigo_shadow)
    for px, py, rx, ry in puffs:
        c.ellipse(px, py + 4.5, rx * 1.02, ry * 0.86, col_twilight_mid)
    for px, py, rx, ry in puffs:
        c.ellipse(px - 2.0, py - 1.0, rx * 0.92, ry * 0.80, col_violet_soft)
    for px, py, rx, ry in puffs:
        c.ellipse(px - 3.5, py - 5.0, rx * 0.72, ry * 0.60, col_rose_body)
    for px, py, rx, ry in puffs:
        if py < h * 0.64:
            c.ellipse(px - 5.0, py - 8.5, rx * 0.46, ry * 0.34, col_amber_crest)

    for y in range(h - 24, h):
        fade = max(0.0, (h - 1 - y) / 24.0)
        off = y * w
        for x in range(w):
            r, g, b, a = c.px[off + x]
            if a > 0:
                c.px[off + x] = (r, g, b, int(a * fade))
    return c


def make_noren_curtain(kind: str) -> Canvas:
    w, h = 64, 48
    c = Canvas(w, h)
    palettes = {
        "ramen": (hex_col("#9c2420"), hex_col("#751613"), hex_col("#f5ead6")),
        "tea": (hex_col("#245243"), hex_col("#18382e"), hex_col("#f2e4c4")),
        "masks": (hex_col("#24335e"), hex_col("#162040"), hex_col("#ffd87d")),
        "bathhouse": (hex_col("#1d4975"), hex_col("#143354"), hex_col("#f7f0e2")),
    }
    base, dark, ink = palettes.get(kind, palettes["ramen"])
    c.rect(0, 0, w - 1, 3, hex_col("#3b261a"))
    c.rect(0, 4, w - 1, 9, dark)

    for x0, x1 in ((1, 19), (22, 41), (44, 62)):
        c.rect(x0, 9, x1, h - 2, base)
        for x in range(x0, x1 + 1):
            if (x - x0) % 4 == 0:
                c.line(x, 9, x, h - 2, dark, 1.0)
        c.line(x0, h - 2, x1, h - 2, dark, 1.0)
        cx, cy = (x0 + x1) * 0.5, 27.0
        c.ellipse(cx, cy, 6.2, 6.2, ink)
        c.ellipse(cx, cy, 4.4, 4.4, base)
        if kind == "bathhouse":
            for sx in (-2.5, 0.0, 2.5):
                c.line(cx + sx, cy + 2.5, cx + sx, cy - 2.5, ink, 1.0)
        elif kind == "ramen":
            c.rect(cx - 3, cy + 1, cx + 3, cy + 2, ink)
            c.line(cx - 2, cy - 2, cx - 2, cy - 1, ink, 1.0)
            c.line(cx + 2, cy - 2, cx + 2, cy - 1, ink, 1.0)
        elif kind == "tea":
            c.poly([(cx, cy - 3), (cx + 3, cy), (cx, cy + 3), (cx - 3, cy)], ink)
        else:
            c.poly([(cx - 3, cy - 2), (cx + 3, cy - 2), (cx, cy + 3)], ink)
    return c


def make_dojo_banner(variant: int) -> Canvas:
    """32x96 crimson-gold or indigo-gold silk shrine/dojo vertical banner with swallowtail hem."""
    w, h = 32, 96
    c = Canvas(w, h)
    if variant == 0:
        base, dark, trim, crest = hex_col("#a81e2b"), hex_col("#6e101a"), hex_col("#e0ae48"), hex_col("#fff0c4")
    else:
        base, dark, trim, crest = hex_col("#24315c"), hex_col("#151e3b"), hex_col("#e0ae48"), hex_col("#ffcf6b")

    # Hanging wooden crossbar
    c.rect(1, 2, w - 2, 5, hex_col("#3b2518"))
    c.rect(2, 6, w - 3, 8, trim)
    # Main cloth with swallowtail bottom cutout
    c.poly([(3, 8), (w - 4, 8), (w - 4, h - 4), (w // 2, h - 16), (3, h - 4)], base)
    # Side vertical gold trim & subtle cloth fold shading
    c.rect(4, 9, 5, h - 7, trim)
    c.rect(w - 6, 9, w - 5, h - 7, trim)
    for y in range(12, h - 18, 10):
        c.line(7, y, w - 8, y + 3, dark, 1.0)
    # Sacred crest medallion + stylized vertical brushwork
    c.ellipse(w * 0.5, 28, 7.5, 7.5, trim)
    c.ellipse(w * 0.5, 28, 5.2, 5.2, base)
    c.ellipse(w * 0.5, 28, 2.5, 2.5, crest)
    # Vertical brushstroke glyphs
    c.line(w * 0.5, 42, w * 0.5, 72, crest, 2.2)
    c.line(w * 0.5 - 5, 48, w * 0.5 + 5, 46, crest, 1.6)
    c.line(w * 0.5 - 4, 58, w * 0.5 + 4, 60, crest, 1.6)
    c.line(w * 0.5 - 5, 68, w * 0.5 + 5, 67, crest, 1.6)
    c.apply_outline(hex_col("#140d14"))
    return c


def make_ofuda_talisman() -> Canvas:
    w, h = 24, 48
    c = Canvas(w, h)
    c.rect(3, 2, 20, 45, hex_col("#fff3d6"))
    c.rect(4, 3, 19, 44, hex_col("#ffe8b8"))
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
# 3. GRITTY HD-2D PIXEL-ART TOWNSFOLK & SHRINE KEEPERS (71x67, baseline y=65)
#    Matches Vex & Kairo's exact grounded proportions, multi-tone dithered cloth,
#    realistic warm skin tones (ZERO flat white faces!) & wind-swaying hems.
# ==============================================================================
def draw_japanese_npc_frame(spec: dict, anim: str, fi: int, total: int) -> Canvas:
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    is_walk = (anim == "walk")
    bob = math.sin(phase * (2.0 if is_walk else 1.0)) * (1.1 if is_walk else 0.5)
    ibob = int(round(bob))
    stride = math.sin(phase) * (5.0 if is_walk else 0.0)
    arm_swing = math.sin(phase + math.pi) * (3.5 if is_walk else 0.65)
    wind = math.sin(phase + 0.6) * (2.2 if is_walk else 1.4)

    cx = 35.0
    # Grounded weathered warm skin (matching Vex/Kairo/Sector 04 — ZERO pure-white faces!)
    skin_hi = hex_col(spec.get("skin_hi", "#dfa782"))
    skin = hex_col(spec.get("skin", "#c28664"))
    skin_sh = hex_col(spec.get("skin_sh", "#8a573f"))
    skin_dk = hex_col("#5c3829")

    hair = hex_col(spec.get("hair", "#171724"))
    hair_mid = hex_col(spec.get("hair_mid", "#2b2a40"))
    hair_hi = hex_col(spec.get("hair_hi", "#474566"))

    robe = hex_col(spec["robe"])
    robe_sh = hex_col(spec["robe_sh"])
    robe_dk = hex_col(spec.get("robe_dk", spec["robe_sh"]))
    robe_hi = hex_col(spec["robe_hi"])
    obi = hex_col(spec["obi"])
    obi_sh = hex_col(spec.get("obi_sh", spec["obi"]))
    obi_hi = hex_col(spec["obi_hi"])
    skirt = hex_col(spec.get("skirt", spec["robe"]))
    skirt_sh = hex_col(spec.get("skirt_sh", spec["robe_sh"]))
    skirt_hi = hex_col(spec.get("skirt_hi", spec["robe_hi"]))
    pattern_col = hex_col(spec.get("pattern", spec["obi_hi"]))
    sandal = hex_col("#4d3221")
    sandal_dk = hex_col("#291910")
    sock = hex_col("#bdb5a6")
    sock_sh = hex_col("#8a8275")

    sh_y = 25.0 + bob
    wy = 39.5 + bob
    hy = 16.5 + bob
    hair_style = spec.get("hair_style", "bun")

    # 1. Wind-swaying trailing hair or haori cloak tail behind shoulders
    if hair_style in ("miko_long", "sakura_long"):
        tail_len = 22.0 if hair_style == "miko_long" else 16.0
        c.poly_dither([
            (cx - 4.0, hy + 1),
            (cx - 9.5 - wind, hy + tail_len),
            (cx - 4.0 - wind * 0.5, hy + tail_len + 2.5),
            (cx - 1.0, hy + 5),
        ], hair_mid, hair, "y")
        if hair_style == "miko_long":
            c.rect(cx - 7.5, hy + 7, cx - 3.5, hy + 9, hex_col("#9e2426"))
            c.set(cx - 5.5, hy + 8, hex_col("#d9b054"))
    else:
        # Subtle wind-blown haori hem flutter behind back
        c.poly_dither([
            (cx - 5.5, sh_y + 2),
            (cx - 9.5 - wind * 0.9, wy + 13),
            (cx - 4.5 - wind * 0.4, wy + 14),
            (cx - 3.0, wy + 1),
        ], robe_sh, robe_dk, "x")

    # 2. Sturdy Grounded Legs, Tabi & Wooden Geta Sandals (baseline y=65 — matches Vex/Kairo stance!)
    l_foot_x = cx - 3.8 + stride
    r_foot_x = cx + 3.8 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.2) if is_walk else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.2) if is_walk else 0.0
    for fx, lift, is_front in ((l_foot_x, l_lift, False), (r_foot_x, r_lift, True)):
        fy = 64.0 - lift
        c.rect(fx - 2.0, fy - 4.5, fx + 2.2, fy - 1.5, sock if is_front else sock_sh)
        c.rect(fx - 2.8, fy - 1.6, fx + 3.8, fy - 0.5, sandal)
        c.set(fx - 1.8, fy + 0.5, sandal_dk)
        c.set(fx + 2.0, fy + 0.5, sandal_dk)

    # 3. Draped Kimono / Hakama Lower Garment with multi-tone dithered cloth folds & swaying hem
    hem_y = 60.5 + (bob * 0.35)
    is_hakama = bool(spec.get("hakama", False))
    flare = 9.0 if is_hakama else 7.2
    stride_flare = abs(stride) * 0.45
    hem_sway = wind * 0.75
    c.poly_dither([
        (cx - 6.0, wy),
        (cx + 6.0, wy),
        (cx + flare + stride_flare - hem_sway * 0.3, hem_y),
        (cx - flare - stride_flare - hem_sway, hem_y),
    ], skirt_hi, skirt_sh, "x")
    # Midtone central body fold + shadow crease
    c.poly([
        (cx - 3.0, wy + 1),
        (cx + 3.0, wy + 1),
        (cx + 3.5 - hem_sway * 0.3, hem_y - 1),
        (cx - 4.2 - hem_sway * 0.6, hem_y - 1),
    ], skirt)
    if is_hakama:
        for px in (-4.2, -1.2, 2.0, 4.8):
            c.line(cx + px, wy + 1, cx + px * 1.28 - hem_sway * 0.4, hem_y - 1, skirt_sh, 1.1)
    else:
        c.line(cx - 1.0, wy + 1, cx + 1.8 - hem_sway * 0.3, hem_y - 1, skirt_sh, 1.3)
        # Woven tactile textile pixel dots along lower hem
        for pi in (-5, -2, 1, 4):
            c.set(cx + pi - hem_sway * 0.4, hem_y - 4 + (pi % 2), pattern_col)
            c.set(cx + pi + 1 - hem_sway * 0.4, hem_y - 6 - (pi % 2), pattern_col)
    if spec.get("hem_trim"):
        c.line(cx - flare - stride_flare - hem_sway + 1, hem_y - 1.2, cx + flare + stride_flare - hem_sway * 0.3 - 1, hem_y - 1.2, hex_col(spec["hem_trim"]), 1.2)

    # 4. Back Draped Sleeve (dithered deep shadow)
    b_arm_x = cx - 7.5 - arm_swing * 0.45
    b_arm_y = 33.5 + bob
    c.poly_dither([
        (cx - 5.2, sh_y + 1),
        (b_arm_x - 3.2, b_arm_y + 4.0),
        (b_arm_x - 1.8 - wind * 0.6, b_arm_y + 9.8),
        (cx - 3.2, 37.5 + bob),
    ], robe_sh, robe_dk, "y")

    # 5. Grounded Realistic Torso & Layered Haori/Kimono (matching Vex/Kairo shoulder width!)
    c.poly_dither([
        (cx - 6.4, sh_y),
        (cx + 6.4, sh_y),
        (cx + 6.6, 34.5 + bob),
        (cx + 5.8, wy + 0.5),
        (cx - 5.8, wy + 0.5),
        (cx - 6.6, 34.5 + bob),
    ], robe_hi, robe_sh, "x")
    c.poly([
        (cx - 3.4, sh_y + 1),
        (cx + 2.4, sh_y + 1),
        (cx + 2.0, wy),
        (cx - 3.0, wy),
    ], robe)
    # Shoulder seam & textured under-collar (aged raw-linen, NOT stark white!)
    c.line(cx - 6.0, sh_y, cx + 6.0, sh_y, robe_hi, 1.0)
    c.line(cx - 2.6, sh_y - 1, cx + 1.4, sh_y + 6.5, hex_col("#cfc6b4"), 1.5)
    c.line(cx + 2.6, sh_y - 1, cx + 0.2, sh_y + 5.5, hex_col("#9c9282"), 1.2)
    c.set(cx - 4.0, sh_y + 4, pattern_col)
    c.set(cx - 5.0, sh_y + 6, pattern_col)

    # 6. Layered Broad Obi Sash + Back Knot + Obijime Cord
    c.poly_dither([
        (cx - 9.5, wy - 4.5),
        (cx - 5.8, wy - 4.0),
        (cx - 6.0, wy + 2.5),
        (cx - 10.2 - wind * 0.45, wy + 2.0),
    ], obi, obi_sh, "y")
    c.rect(cx - 6.4, wy - 3.8, cx + 6.4, wy + 1.0, obi)
    c.rect(cx - 5.8, wy - 3.2, cx + 1.4, wy - 1.2, obi_hi)
    c.rect(cx + 2.0, wy - 3.4, cx + 6.2, wy + 0.8, obi_sh)
    c.line(cx - 6.0, wy - 1.3, cx + 6.0, wy - 1.3, hex_col("#c7b898"), 1.0)
    c.set(cx + 0.5, wy - 1.3, hex_col("#d9a94c"))

    # 7. Compact Grounded HD-2D Head & Weathered Face (Vex/Kairo proportions — NO cartoon lollipop head!)
    c.rect(cx - 1.5, sh_y - 3.2, cx + 1.6, sh_y - 0.2, skin_sh)
    # Sculpted jaw & face plane (compact 7.5x8px)
    c.rect(cx - 3.2, hy - 2.2, cx + 3.6, hy + 4.4, skin)
    c.rect(cx - 2.6, hy - 1.6, cx + 1.2, hy + 2.4, skin_hi)
    c.rect(cx + 1.4, hy + 1.6, cx + 3.6, hy + 4.4, skin_sh)
    c.rect(cx - 3.2, hy + 3.4, cx + 2.6, hy + 4.6, skin_sh)
    # Gritty pixel-art brow shadow & grounded eyes (ZERO giant white cartoon ovals!)
    c.line(cx - 1.2, hy - 0.8, cx + 3.5, hy - 0.8, skin_dk, 1.0)
    c.set(cx + 0.6, hy + 0.4, hex_col("#14121d"))
    c.set(cx + 2.8, hy + 0.4, hex_col("#14121d"))
    c.set(cx + 1.6, hy + 2.4, skin_sh)  # subtle nose/lip plane shadow

    # 8. Gritty Pixel-Dithered Hair Crown & Traditional Headwear
    c.poly_dither([
        (cx - 4.8, hy + 2.5),
        (cx - 5.2, hy - 3.6),
        (cx + 1.5, hy - 4.8),
        (cx + 4.2, hy - 2.6),
        (cx + 3.4, hy - 0.6),
        (cx - 2.0, hy - 1.4),
        (cx - 2.6, hy + 3.0),
    ], hair_hi, hair, "y")
    c.line(cx - 3.0, hy - 4.0, cx + 2.6, hy - 3.2, hair_hi, 1.0)
    c.line(cx - 4.4, hy - 1.0, cx - 2.8, hy + 2.6, hair_mid, 1.2)

    if hair_style == "bun":
        c.ellipse(cx - 4.2, hy - 5.2, 2.4, 2.2, hair)
        c.set(cx - 4.8, hy - 6.0, hair_hi)
        c.line(cx - 7.0, hy - 6.8, cx - 1.8, hy - 3.8, hex_col("#cfa048"), 1.0)
        c.set(cx - 6.8, hy - 6.6, hex_col("#cc526b"))
    elif hair_style == "hachimaki":
        c.rect(cx - 4.8, hy - 3.0, cx + 4.0, hy - 1.8, hex_col("#bfb6a4"))
        c.line(cx - 4.8, hy - 2.4, cx - 9.5 - wind * 0.5, hy + 1.2, hex_col("#9c9382"), 1.3)
        c.set(cx + 1.2, hy - 2.4, hex_col("#a82c24"))
    elif hair_style == "kasa":
        # Wide weathered woven bamboo Ronin/Traveler Kasa casting dramatic brow shadow!
        c.poly_dither([(cx, hy - 9.2), (cx + 12.2, hy - 1.2), (cx - 12.2, hy - 1.2)], hex_col("#a6844b"), hex_col("#6b502a"), "x")
        c.line(cx - 11.8, hy - 1.2, cx + 11.8, hy - 1.2, hex_col("#47331a"), 1.3)
        c.line(cx - 5.0, hy - 4.5, cx + 5.0, hy - 4.5, hex_col("#826334"), 1.0)

    # 9. Front Draped Sleeve (with swaying edge) & Signature Grounded Props
    f_arm_x = cx + 5.4 + arm_swing * 0.50
    f_arm_y = 33.8 + bob
    c.poly_dither([
        (cx + 2.2, sh_y + 1.5),
        (f_arm_x + 2.6, f_arm_y + 2.2),
        (f_arm_x + 0.4 + wind * 0.55, f_arm_y + 9.0),
        (cx + 1.0, 36.8 + bob),
    ], robe_hi, robe_sh, "y")
    c.rect(f_arm_x + 1.4, f_arm_y + 1.0, f_arm_x + 3.4, f_arm_y + 3.0, skin)
    c.set(f_arm_x + 2.8, f_arm_y + 2.5, skin_sh)

    prop = spec.get("prop", "")
    if prop == "archivist_scroll":
        c.rect(f_arm_x + 1.8, f_arm_y - 4.2, f_arm_x + 6.2, f_arm_y + 6.2, hex_col("#cfc0a2"))
        c.rect(f_arm_x + 1.0, f_arm_y - 5.2, f_arm_x + 7.2, f_arm_y - 4.0, hex_col("#b58938"))
        c.rect(f_arm_x + 1.0, f_arm_y + 6.0, f_arm_x + 7.2, f_arm_y + 7.2, hex_col("#b58938"))
        c.line(f_arm_x + 4.0, f_arm_y - 2.2, f_arm_x + 4.0, f_arm_y + 4.6, hex_col("#38d6cc"), 1.4)
        c.line(f_arm_x + 6.6, f_arm_y + 7.2, f_arm_x + 7.8 + wind * 0.4, f_arm_y + 11.2, hex_col("#a62624"), 1.1)
    elif prop == "parasol":
        px = cx + 5.0
        py = hy - 9.5
        c.line(f_arm_x + 1.8, f_arm_y + 1.4, px, py + 2.0, hex_col("#3b2316"), 1.3)
        c.poly_dither([(px - 15.0, py + 3.4), (px, py - 4.2), (px + 15.0, py + 3.4)], hex_col("#b84b62"), hex_col("#6b2134"), "x")
        for rx in (-9.0, -3.5, 3.0, 9.0):
            c.line(px, py - 3.6, px + rx, py + 3.2, hex_col("#4a1423"), 1.0)
        c.line(px - 15.0, py + 3.4, px + 15.0, py + 3.4, hex_col("#d9b4be"), 1.0)
    elif prop == "chochin":
        rt_x = f_arm_x + 10.0
        rt_y = f_arm_y - 6.2
        c.line(f_arm_x + 1.8, f_arm_y + 1.8, rt_x, rt_y, hex_col("#3b2416"), 1.3)
        c.line(rt_x, rt_y, rt_x + wind * 0.45, rt_y + 4.8, hex_col("#1f140e"), 1.0)
        lx, ly = rt_x + wind * 0.55, rt_y + 9.2
        c.ellipse(lx, ly, 4.2, 5.2, hex_col("#c73c24"))
        c.ellipse(lx - 0.5, ly - 0.5, 2.8, 3.6, hex_col("#f5a63d"))
        c.ellipse(lx - 0.7, ly - 0.7, 1.5, 2.0, hex_col("#ffe8a3"))
        c.rect(lx - 2.8, ly - 5.0, lx + 2.8, ly - 4.0, hex_col("#1c120d"))
        c.rect(lx - 2.6, ly + 4.0, lx + 2.6, ly + 5.0, hex_col("#1c120d"))
    elif prop == "gohei":
        c.line(f_arm_x + 1.8, f_arm_y + 4.8, f_arm_x + 5.0, f_arm_y - 12.0, hex_col("#543620"), 1.4)
        c.poly_dither([
            (f_arm_x + 5.0, f_arm_y - 12.0),
            (f_arm_x + 11.0, f_arm_y - 8.0),
            (f_arm_x + 7.0, f_arm_y - 4.0),
            (f_arm_x + 11.0, f_arm_y + 0.0),
            (f_arm_x + 5.0, f_arm_y - 3.0),
        ], hex_col("#dcd3c2"), hex_col("#a69c8c"), "y")
    elif prop == "tea_tray":
        c.rect(f_arm_x + 1.0, f_arm_y + 1.8, f_arm_x + 11.2, f_arm_y + 3.6, hex_col("#4a2216"))
        c.rect(f_arm_x + 2.8, f_arm_y - 1.4, f_arm_x + 6.2, f_arm_y + 1.8, hex_col("#336951"))
        c.rect(f_arm_x + 7.4, f_arm_y - 0.2, f_arm_x + 10.0, f_arm_y + 1.8, hex_col("#c4b79d"))
        c.set(f_arm_x + 4.5, f_arm_y - 2.8 - (fi % 2), hex_col("#e0d8c8"))
    elif prop == "staff":
        c.line(f_arm_x + 3.2, 20.5 + bob, f_arm_x + 5.2, 64.0, hex_col("#523620"), 1.7)
        c.ellipse(f_arm_x + 3.1, 19.8 + bob, 1.9, 1.9, hex_col("#bf933d"))
    elif prop == "fan":
        c.poly_dither([
            (f_arm_x + 1.8, f_arm_y + 2.0),
            (f_arm_x + 8.2, f_arm_y - 5.0),
            (f_arm_x + 11.2, f_arm_y + 1.5),
        ], hex_col("#d9b86c"), hex_col("#9e7d3c"), "x")
        c.line(f_arm_x + 1.8, f_arm_y + 2.0, f_arm_x + 9.2, f_arm_y - 2.0, hex_col("#9e2c24"), 1.0)

    c.apply_tinted_outline()
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 4. LIVING JAPANESE FOLKLORE CREATURES (TEXTURE_FILTER_NEAREST)
# ==============================================================================
def draw_creature_kitsune_frame(anim: str, fi: int, total: int) -> Canvas:
    """56x44 graceful glowing-tipped white Kitsune shrine fox with crimson ear tips, red collar & fluffy wagging tail."""
    c = Canvas(56, 44)
    t = fi / float(max(1, total))
    phase = t * math.tau
    is_walk = (anim == "walk")
    bob = math.sin(phase * (2.0 if is_walk else 1.0)) * (1.2 if is_walk else 0.5)
    stride = math.sin(phase) * (4.2 if is_walk else 0.0)
    tail_wag = math.sin(phase) * 3.8

    fur = hex_col("#f7f2eb")
    fur_hi = hex_col("#ffffff")
    fur_sh = hex_col("#cfc6d4")
    crimson = hex_col("#d92b3a")
    crimson_lt = hex_col("#ff5c6c")
    gold = hex_col("#ffd866")

    base_y = 33.0 + bob
    # Lush sweeping fluffy kitsune tail curling upward behind back!
    c.poly([
        (20, base_y - 2),
        (10, base_y - 6 + tail_wag * 0.4),
        (5, base_y - 16 + tail_wag),
        (11, base_y - 19 + tail_wag),
        (18, base_y - 12 + tail_wag * 0.5),
        (23, base_y - 5),
    ], fur)
    # Glowing crimson-gold tail tip!
    c.ellipse(8.0, base_y - 16.5 + tail_wag, 4.2, 3.6, crimson_lt)
    c.ellipse(7.0, base_y - 17.5 + tail_wag, 2.2, 1.8, gold)

    # Graceful slender fox legs (baseline y=42)
    legs = [
        (22.0 + stride, 41.5, fur_sh),
        (25.0 - stride * 0.8, 42.0, fur),
        (33.0 - stride, 41.5, fur_sh),
        (36.0 + stride * 0.9, 42.0, fur),
    ]
    for lx, ly, lcol in legs:
        c.line(lx - stride * 0.25, base_y + 1, lx, ly - 1, lcol, 2.4)
        c.rect(lx - 1.2, ly - 1.5, lx + 1.5, ly, crimson)

    # Slender arched shrine fox torso
    c.ellipse(29.0, base_y - 1.5, 9.5, 4.8, fur)
    c.ellipse(28.0, base_y - 3.2, 7.2, 2.6, fur_hi)
    c.ellipse(29.0, base_y + 1.5, 7.0, 2.0, fur_sh)

    # Sacred vermilion shrine collar ribbon & golden bell
    c.line(34.0, base_y - 5.5, 38.0, base_y - 1.0, crimson, 2.4)
    c.ellipse(38.2, base_y - 0.2, 1.8, 1.8, gold)

    # Proud fox neck, pointed snout, alert ears with crimson tips & amber eye
    hx, hy = 38.5, base_y - 8.5
    c.poly([(33.0, base_y - 4.0), (37.0, hy - 1.0), (41.0, hy + 2.5), (37.5, base_y - 0.5)], fur)
    c.ellipse(hx, hy, 4.6, 3.8, fur_hi)
    # Pointed snout facing right (+X)
    c.poly([(hx + 2.5, hy - 1.5), (hx + 9.2, hy + 0.5), (hx + 3.0, hy + 2.8)], fur_hi)
    c.set(hx + 8.8, hy + 0.5, hex_col("#1a141c"))
    # Tall pointed fox ears with glowing crimson tips
    c.poly([(hx - 3.0, hy - 2.5), (hx - 5.2, hy - 10.5), (hx - 0.2, hy - 3.5)], fur)
    c.poly([(hx - 4.5, hy - 8.2), (hx - 5.2, hy - 10.5), (hx - 2.6, hy - 7.5)], crimson_lt)
    c.poly([(hx + 0.2, hy - 3.0), (hx + 2.2, hy - 10.8), (hx + 3.6, hy - 2.5)], fur_hi)
    c.poly([(hx + 1.4, hy - 8.2), (hx + 2.2, hy - 10.8), (hx + 3.0, hy - 7.4)], crimson_lt)
    # Expressive amber shrine fox eye + crimson eye mark
    c.rect(hx + 1.6, hy - 0.6, hx + 3.2, hy + 0.6, hex_col("#1c131f"))
    c.set(hx + 2.2, hy - 0.4, gold)
    c.set(hx + 0.6, hy - 0.8, crimson)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(42)
    return c


def draw_creature_sky_koi_frame(anim: str, fi: int, total: int) -> Canvas:
    """48x32 translucent luminous golden Sky-Koi swimming gracefully through the air."""
    c = Canvas(48, 32)
    t = fi / float(max(1, total))
    phase = t * math.tau
    wave1 = math.sin(phase) * 2.8
    wave2 = math.sin(phase - 1.2) * 3.8

    gold_hi = hex_col("#fff0a8", 235)
    gold_mid = hex_col("#ffbc47", 230)
    vermilion = hex_col("#f04832", 225)
    veil_fin = hex_col("#ffe59e", 155)
    veil_edge = hex_col("#fff8d6", 190)

    cy = 16.0 + math.sin(phase) * 1.4
    # Flowing translucent ribbon tail fins
    c.poly([
        (16, cy + wave1 * 0.4),
        (5, cy - 8.5 + wave2),
        (9, cy - 1.5 + wave2 * 0.6),
        (4, cy + 7.5 + wave2),
        (16, cy + 2.0 + wave1 * 0.4),
    ], veil_fin, alpha_blend=True)
    c.line(14, cy + wave1 * 0.3, 6, cy - 7.0 + wave2, veil_edge, 1.0, alpha_blend=True)
    c.line(14, cy + 1.5 + wave1 * 0.3, 5, cy + 6.5 + wave2, veil_edge, 1.0, alpha_blend=True)

    # Flowing dorsal & pectoral veil fins
    c.poly([(20, cy - 4.0), (29, cy - 11.0 - wave1 * 0.4), (34, cy - 4.0)], veil_fin, alpha_blend=True)
    c.poly([(24, cy + 3.5), (31, cy + 11.0 + wave1 * 0.5), (35, cy + 3.0)], veil_fin, alpha_blend=True)

    # Sinuous luminous Koi body (rear -> mid -> head)
    c.ellipse(18.0, cy + wave1 * 0.4, 5.2, 3.0, gold_mid)
    c.ellipse(25.0, cy + wave1 * 0.15, 7.2, 4.6, gold_mid)
    c.ellipse(33.5, cy - wave1 * 0.1, 6.8, 4.8, gold_hi)
    # Traditional Kohaku vermilion dorsal spots
    c.ellipse(24.0, cy - 1.5 + wave1 * 0.1, 3.5, 2.2, vermilion)
    c.ellipse(34.5, cy - 1.2 - wave1 * 0.1, 3.2, 2.1, vermilion)
    # Koi whiskers (barbels) & bright eye
    c.line(39.0, cy + 1.0, 44.0, cy + 3.8 + wave1 * 0.3, veil_edge, 1.0)
    c.line(39.0, cy + 1.5, 43.0, cy + 5.8 + wave1 * 0.3, gold_mid, 1.0)
    c.ellipse(36.5, cy - 0.8, 1.3, 1.3, hex_col("#1c1524"))
    c.set(36.2, cy - 1.1, hex_col("#ffffff"))

    c.apply_outline(hex_col("#5c3214", 210), min_alpha=170)
    return c


def draw_creature_crane_frame(anim: str, fi: int, total: int) -> Canvas:
    """48x36 graceful origami-white Japanese Spirit Crane gliding & flapping across Layer 2."""
    c = Canvas(48, 36)
    t = fi / float(max(1, total))
    phase = t * math.tau
    flap = math.sin(phase)
    wing_y = 17.0 - flap * 11.0
    body_y = 19.0 + flap * 1.6

    ivory = hex_col("#faf5eb")
    shade = hex_col("#d4ccdc")
    tip_dk = hex_col("#222030")
    crown = hex_col("#e03038")
    beak = hex_col("#e6b34c")

    # Far wing
    c.poly([
        (20, body_y - 1),
        (12, wing_y - 2),
        (26, wing_y + 2),
        (28, body_y),
    ], shade)
    c.line(12, wing_y - 2, 16, wing_y + 1, tip_dk, 1.6)

    # Streamlined origami crane torso & trailing legs
    c.poly([(14, body_y + 1), (26, body_y - 2.5), (34, body_y - 1.0), (24, body_y + 3.5)], ivory)
    c.line(15, body_y + 1.5, 5, body_y + 3.5, tip_dk, 1.2)
    c.line(15, body_y + 2.2, 7, body_y + 5.2, tip_dk, 1.1)

    # Extended graceful neck, head, crimson crown & golden beak
    c.line(31, body_y - 1.0, 39, body_y - 5.0, ivory, 2.6)
    c.ellipse(40.0, body_y - 5.2, 2.5, 2.0, ivory)
    c.rect(39.0, body_y - 7.0, 41.2, body_y - 6.0, crown)
    c.poly([(42.0, body_y - 5.8), (46.5, body_y - 4.8), (42.0, body_y - 4.2)], beak)

    # Near sculpted origami wing sweeping up/down
    c.poly([
        (18, body_y),
        (9, wing_y + 2.5),
        (23, wing_y - 1.5),
        (30, body_y + 0.5),
    ], ivory)
    c.line(9, wing_y + 2.5, 16, wing_y + 1.5, tip_dk, 2.0)

    c.apply_outline(hex_col("#1b1929"))
    return c


def draw_creature_tanuki_frame(anim: str, fi: int, total: int) -> Canvas:
    """48x44 cheerful leaf-hatted Tanuki lounging outside the teahouse/ramen stall."""
    c = Canvas(48, 44)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = math.sin(phase) * 0.9
    pat = math.sin(phase * 2.0) * 2.0

    fur_dk = hex_col("#543a27")
    fur_mid = hex_col("#825a3c")
    fur_lt = hex_col("#b0825b")
    belly = hex_col("#ebd6b5")
    leaf = hex_col("#4ea34e")
    leaf_hi = hex_col("#84d468")
    gourd = hex_col("#d99a45")

    cx = 23.0
    by = 31.0 + bob
    # Striped fluffy tanuki tail peeking out left
    c.ellipse(cx - 11.0, by + 5.0, 6.2, 4.2, fur_mid)
    c.line(cx - 14.0, by + 3.0, cx - 12.0, by + 7.5, fur_dk, 2.0)
    c.line(cx - 10.0, by + 2.5, cx - 8.5, by + 7.5, fur_dk, 1.8)

    # Seated plump body & round cream belly
    c.ellipse(cx, by + 3.0, 9.8, 9.2, fur_mid)
    c.ellipse(cx - 2.0, by + 2.0, 6.8, 7.2, fur_lt)
    c.ellipse(cx + 1.5, by + 4.5, 6.4, 6.2, belly)
    # Little tucked paws on baseline
    c.ellipse(cx - 5.5, 40.5, 3.2, 2.0, fur_dk)
    c.ellipse(cx + 5.5, 40.5, 3.2, 2.0, fur_dk)

    # Round cheerful head, bandit eye mask & round ears
    hy = 18.0 + bob
    c.ellipse(cx - 5.8, hy - 5.2, 2.8, 2.8, fur_dk)
    c.ellipse(cx + 5.2, hy - 5.2, 2.8, 2.8, fur_dk)
    c.ellipse(cx, hy, 7.6, 6.6, fur_lt)
    # Dark Tanuki eye patches + happy eyes & smile
    c.ellipse(cx - 2.2, hy - 0.2, 2.8, 2.2, fur_dk)
    c.ellipse(cx + 3.4, hy - 0.2, 2.6, 2.2, fur_dk)
    c.set(cx - 1.8, hy - 0.5, hex_col("#fff4d6"))
    c.set(cx + 3.6, hy - 0.5, hex_col("#fff4d6"))
    c.ellipse(cx + 1.0, hy + 2.4, 2.8, 2.0, belly)
    c.set(cx + 1.2, hy + 1.6, hex_col("#1f1612"))

    # Iconic bright green magical Tanuki leaf perched on top of head!
    c.poly([(cx - 4.0, hy - 6.5), (cx + 2.0, hy - 11.5), (cx + 7.5, hy - 7.5), (cx + 1.0, hy - 5.0)], leaf)
    c.line(cx - 3.0, hy - 6.8, cx + 6.0, hy - 8.2, leaf_hi, 1.2)

    # Cheerful arms patting belly + ceramic sake flask at side
    c.ellipse(cx - 3.0, by + 2.0 + pat * 0.4, 2.6, 2.2, fur_dk)
    c.ellipse(cx + 6.0, by + 1.0 - pat * 0.4, 2.6, 2.2, fur_dk)
    # Ceramic sake gourd resting beside Tanuki
    c.ellipse(cx + 12.0, 38.0, 3.6, 4.2, gourd)
    c.ellipse(cx + 12.0, 33.2, 2.2, 2.2, gourd)
    c.line(cx + 9.5, 35.0, cx + 14.5, 35.0, hex_col("#c92a2a"), 1.3)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(42)
    return c


def draw_creature_kappa_frame(anim: str, fi: int, total: int) -> Canvas:
    """44x44 shy emerald-green Pond Kappa peeking beside the Spirit Pond."""
    c = Canvas(44, 44)
    t = fi / float(max(1, total))
    phase = t * math.tau
    peek = math.sin(phase) * 1.4
    blink = (fi == 2)

    green_dk = hex_col("#1f5c3e")
    green_mid = hex_col("#3a9660")
    green_hi = hex_col("#6fd188")
    shell = hex_col("#2a6b48")
    beak = hex_col("#f2c44d")
    water = hex_col("#75f5f0")

    cx = 22.0
    hy = 23.0 + peek
    # Green tortoise shell curving behind shoulders
    c.ellipse(cx - 4.5, hy + 8.5, 7.8, 7.2, shell)
    c.line(cx - 9.0, hy + 7.0, cx - 1.0, hy + 10.0, green_dk, 1.4)

    # Compact green torso & webbed feet
    c.ellipse(cx + 1.0, hy + 9.5, 6.2, 6.8, green_mid)
    c.ellipse(cx + 2.5, hy + 9.8, 3.6, 4.8, hex_col("#b5e89e"))
    c.ellipse(cx - 2.5, 41.0, 3.0, 1.8, green_dk)
    c.ellipse(cx + 4.5, 41.0, 3.0, 1.8, green_dk)

    # Shy peeking hands near chin
    c.ellipse(cx + 6.5, hy + 6.5, 2.2, 2.0, green_hi)

    # Cute Kappa head with fringed hair bob, shimmering water-dish crown & tiny yellow beak
    c.ellipse(cx + 1.0, hy, 6.5, 5.6, green_mid)
    c.ellipse(cx - 0.5, hy - 1.2, 4.5, 3.5, green_hi)
    # Shimmering water-dish saucer on crown
    c.ellipse(cx + 1.0, hy - 5.0, 5.0, 1.8, hex_col("#e0f7f4"))
    c.ellipse(cx + 1.0, hy - 5.2, 3.6, 1.1, water)
    # Dark green hair fringe framing the saucer
    for hx_off in (-5, -3, -1, 1, 3, 5):
        c.line(cx + 1 + hx_off, hy - 4.0, cx + 1 + hx_off, hy - 2.2, green_dk, 1.4)
    # Cute yellow beak & big shy eyes
    c.poly([(cx + 5.5, hy - 0.2), (cx + 10.2, hy + 1.2), (cx + 5.5, hy + 2.5)], beak)
    if blink:
        c.line(cx + 2.0, hy - 0.4, cx + 4.5, hy - 0.4, hex_col("#141a18"), 1.2)
    else:
        c.ellipse(cx + 3.2, hy - 0.5, 1.5, 1.6, hex_col("#141a18"))
        c.set(cx + 2.8, hy - 1.0, hex_col("#ffffff"))

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(42)
    return c


def draw_creature_kodama_frame(fi: int, total: int) -> Canvas:
    """28x32 tiny glowing jade-ivory Kodama tree spirit tilting its head."""
    c = Canvas(28, 32)
    t = fi / float(max(1, total))
    phase = t * math.tau
    tilt = math.sin(phase) * 2.0
    bob = math.sin(phase) * 1.2

    glow_body = hex_col("#e8fff5", 238)
    glow_sh = hex_col("#a8e6cf", 225)
    eye = hex_col("#142621")

    cx = 14.0
    by = 23.0 + bob
    c.ellipse(cx, by, 4.2, 6.0, glow_body)
    c.ellipse(cx + 1.2, by + 1.2, 2.6, 4.2, glow_sh)
    # Tilting oversized spirit head
    hx = cx + tilt * 0.6
    hy = 12.0 + bob
    c.ellipse(hx, hy, 5.6, 4.8, glow_body)
    c.ellipse(hx - 1.8, hy - 0.2 - tilt * 0.2, 1.2, 1.4, eye)
    c.ellipse(hx + 2.2, hy + 0.3 + tilt * 0.2, 1.3, 1.1, eye)
    c.ellipse(hx + 0.2, hy + 2.4, 0.9, 1.1, eye)
    c.apply_outline(hex_col("#3a7a68", 210), min_alpha=180)
    return c


# ==============================================================================
# 5. ZONE-4 ENEMIES: SPIRIT LANTERN, SHRINE RONIN & WINGED TENGU BLADEMASTER
# ==============================================================================
def draw_spirit_wisp_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    Fix Pass B Complete Redesign — Graceful Ornate Japanese Paper Chochin / Spirit Lantern (56x56):
    Rounded ribbed vermilion-and-ivory paper lantern body, warm glowing golden flame core,
    sculpted dark-walnut wooden top & bottom caps with brushed gold finial ring,
    and 2 softly fluttering white paper Ofuda talisman tails swaying in the breeze!
    (Completely eliminates the crude boxy sticker look!)
    """
    c = Canvas(56, 56)
    t = fi / float(max(1, total))
    phase = t * math.tau
    cx = 28.0
    cy = 23.0 + math.sin(phase) * 2.0
    tilt = math.sin(phase) * 1.4
    if anim in ("hurt", "stunned"):
        cy += 2.2
        tilt = 2.8 if fi % 2 == 0 else -2.8
    elif anim == "attack":
        cx += 2.0

    if anim == "death":
        spread = t * 18.0
        for i in range(12):
            ang = i * (math.tau / 12.0) + t * 1.5
            r = max(1.0, (1.0 - t) * 3.6)
            col = hex_col("#ff9944") if i % 2 == 0 else hex_col("#fff0b8")
            c.ellipse(cx + math.cos(ang) * (4.0 + spread), cy + math.sin(ang) * (4.0 + spread), r, r, col)
        if t < 0.55:
            c.ellipse(cx, cy, 7.5 * (1.0 - t), 7.5 * (1.0 - t), hex_col("#fff5cc"))
        return c

    wood_dk = hex_col("#291a12")
    wood_mid = hex_col("#4d3020")
    gold = hex_col("#e0b248")
    gold_hi = hex_col("#fff0a8")
    verm_dk = hex_col("#9e2220")
    verm_mid = hex_col("#d93b2e")
    verm_hi = hex_col("#f26146")
    ivory_sh = hex_col("#e3d4b8")
    ivory_mid = hex_col("#faf0dc")
    ivory_hi = hex_col("#fffbf0")
    flame_out = hex_col("#ff9c38") if anim != "stunned" else hex_col("#5ce0d8")
    flame_core = hex_col("#fff5b8") if anim != "stunned" else hex_col("#d6fffa")
    rib_col = hex_col("#7d211b")

    # 1. Two gracefully fluttering white paper Ofuda talisman tails hanging from bottom cap!
    for tail_idx, x_off in enumerate((-4.5, 4.5)):
        tx0 = cx + x_off
        ty0 = cy + 12.5
        s1 = math.sin(phase + tail_idx * 1.35) * 3.0 + tilt * 0.6
        s2 = math.sin(phase + tail_idx * 1.35 - 0.9) * 5.2 + tilt
        # Tapered curved white paper strip (built from 2 linked quads for smooth wave)
        tx1 = tx0 + s1 * 0.55
        ty1 = ty0 + 7.5
        tx2 = tx0 + s2
        ty2 = ty0 + 15.5
        c.poly([
            (tx0 - 2.0, ty0), (tx0 + 2.0, ty0),
            (tx1 + 1.9, ty1), (tx1 - 1.9, ty1),
        ], ivory_mid)
        c.poly([
            (tx1 - 1.9, ty1), (tx1 + 1.9, ty1),
            (tx2 + 1.6, ty2), (tx2 - 1.6, ty2),
        ], ivory_sh)
        # Subtle vermilion top trim & ink calligraphy dots on the Ofuda strip
        c.line(tx0 - 1.5, ty0 + 1.5, tx0 + 1.5, ty0 + 1.5, verm_mid, 1.0)
        c.line(tx0, ty0 + 3.5, tx1, ty1 + 1.5, hex_col("#332624"), 1.0)
        c.set(tx2, ty2 - 2.5, verm_mid)

    # 2. Delicate brushed-gold top hanging loop & ornamental bail
    c.ellipse(cx, cy - 16.5, 3.2, 2.6, gold)
    c.ellipse(cx, cy - 16.5, 1.5, 1.2, TRANSPARENT)
    c.set(cx - 1.0, cy - 18.0, gold_hi)

    # 3. Rounded, graceful Chochin paper lantern body (vermilion top/bottom bands + luminous ivory waist!)
    c.ellipse(cx, cy, 11.2, 12.2, verm_dk)
    c.ellipse(cx - 0.5, cy - 0.4, 10.2, 11.4, verm_mid)
    c.ellipse(cx - 1.8, cy - 1.2, 7.6, 9.6, verm_hi)

    # Warm translucent ivory rice-paper central band letting the golden spirit flame shine through!
    for y_off in range(-6, 7):
        fy = cy + y_off
        # Compute half-width of oval at this y_off
        norm_y = y_off / 11.4
        if abs(norm_y) < 0.95:
            hw = 10.0 * math.sqrt(max(0.0, 1.0 - norm_y * norm_y))
            band_col = ivory_hi if abs(y_off) <= 3 else (ivory_mid if abs(y_off) <= 5 else ivory_sh)
            c.line(cx - hw + 0.6, fy, cx + hw - 0.6, fy, band_col, 1.0)
            # Subtle cool-shaded right rim for 3D cylindrical volume
            c.line(cx + hw * 0.52, fy, cx + hw - 0.5, fy, ivory_sh, 1.0)

    # 4. Warm glowing golden flame core shimmering softly inside the translucent ivory paper!
    flame_pulse = 1.0 + 0.14 * math.sin(phase * 2.0) + (0.28 if anim == "attack" else 0.0)
    c.ellipse(cx, cy + 0.2, 5.2 * flame_pulse, 5.6 * flame_pulse, flame_out)
    c.ellipse(cx - 0.5, cy - 0.4, 3.2 * flame_pulse, 3.8 * flame_pulse, flame_core)
    c.ellipse(cx - 0.6, cy - 1.2, 1.6, 2.0, hex_col("#ffffff"))

    # 5. Crisp curved bamboo Chochin ribs wrapping horizontally across the rounded lantern
    for ry in (-8, -5, -2, 1, 4, 7):
        norm_y = ry / 11.6
        if abs(norm_y) < 0.94:
            hw = 10.4 * math.sqrt(max(0.0, 1.0 - norm_y * norm_y))
            rc = rib_col if abs(ry) > 5 else hex_col("#b88a68")
            c.line(cx - hw + 0.5, cy + ry, cx + hw - 0.5, cy + ry + 0.6, rc, 1.0)

    # 6. Sculpted dark-walnut wooden top & bottom Chochin caps with brushed gold collar trim
    c.ellipse(cx, cy - 11.6, 6.8, 2.2, wood_dk)
    c.rect(cx - 6.5, cy - 13.8, cx + 6.5, cy - 11.2, wood_mid)
    c.line(cx - 6.0, cy - 13.5, cx + 2.0, cy - 13.5, gold, 1.1)
    c.line(cx - 6.2, cy - 11.2, cx + 6.2, cy - 11.2, gold, 1.0)

    c.ellipse(cx, cy + 11.4, 6.2, 2.0, wood_dk)
    c.rect(cx - 5.8, cy + 10.5, cx + 5.8, cy + 12.8, wood_mid)
    c.line(cx - 5.4, cy + 10.7, cx + 5.4, cy + 10.7, gold, 1.0)

    # 7. Delicate floating golden spirit-fire motes orbiting gently around the Chochin lantern
    for mi in range(3):
        ang = phase + mi * (math.tau / 3.0)
        mx = cx + math.cos(ang) * 15.0
        my = cy - 2.0 + math.sin(ang * 1.5) * 7.5
        c.ellipse(mx, my, 1.7, 1.7, flame_out)
        c.set(mx, my - 0.4, flame_core)

    if anim == "stunned":
        c.line(cx - 11, cy - 5, cx + 11, cy + 5, hex_col("#8cf7f0"), 1.3)
        c.line(cx - 10, cy + 4, cx + 10, cy - 4, hex_col("#d6fffa"), 1.0)

    c.apply_tinted_outline(hex_col("#24140c", 230), min_alpha=155)
    return c


def draw_shrine_ronin_frame(anim: str, fi: int, total: int) -> Canvas:
    """71x67 Aristocratic Anime Shrine Ronin samurai duelist:
    deep midnight-indigo lacquered armor, flowing ivory-white haori cloak with vermilion trim,
    brushed gold kabuto crescent, and crisp silver-steel katana."""
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    if anim == "death":
        fall = min(1.0, t * 1.25)
        cx, by = 34, int(round(46 + fall * 15))
        c.ellipse(cx, by, 14, 6, hex_col("#1b233d"))
        c.rect(cx - 10, by - 4, cx + 8, by + 2, hex_col("#ebe5d8"))
        c.ellipse(cx + 8, by - 2, 5, 4, hex_col("#2a375c"))
        c.line(cx - 16, by + 2, cx + 14, by + 3, hex_col("#e0eaf5"), 1.5)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.3 if anim == "walk" else 0.7)))
    stride = math.sin(phase) * (5.6 if anim == "walk" else 0.0)
    lean = 0
    if anim in ("attack", "attack_heavy"):
        lean = int(round(math.sin(t * math.pi) * (8.0 if anim == "attack_heavy" else 6.5)))
    elif anim == "hurt":
        lean = -4

    cx = 34 + lean
    armor_dk, armor_mid, armor_hi = hex_col("#111729"), hex_col("#202c4a"), hex_col("#3c4f7a")
    haori_w, haori_sh = hex_col("#bab3a4"), hex_col("#7e7c85")
    vermilion, vermilion_hi = hex_col("#9e2220"), hex_col("#c73c32")
    gold, gold_hi = hex_col("#c2963e"), hex_col("#ebd48a")
    blade_core, blade_glow = hex_col("#ebf5ff"), hex_col("#7db3d6") if anim != "attack_heavy" else hex_col("#e89a38")

    # Weathered tattered bone-linen haori cloak with multi-tone dither & deep crimson hem
    cloak_sway = math.sin(phase) * 3.4 + (4.5 if anim in ("attack", "attack_heavy") else 0.0)
    c.poly_dither([
        (cx - 5, 25 + bob),
        (cx - 18 - cloak_sway, 53 + bob),
        (cx - 11 - cloak_sway * 0.6, 57 + bob),
        (cx - 4, 51 + bob),
        (cx - 2, 30 + bob),
    ], haori_w, haori_sh, "x")
    c.line(cx - 18 - cloak_sway, 53 + bob, cx - 11 - cloak_sway * 0.6, 57 + bob, vermilion, 1.8)

    l_fx, r_fx = cx - 5 + stride, cx + 5 - stride
    for fx, is_front in ((l_fx, False), (r_fx, True)):
        leg_c = armor_mid if is_front else armor_dk
        c.poly([(cx - 3 if not is_front else cx + 1, 41 + bob), (fx - 3, 62), (fx + 3, 62), (cx + 2 if not is_front else cx + 6, 41 + bob)], leg_c)
        c.rect(fx - 3, 53, fx + 3, 62, armor_dk)
        c.line(fx - 2, 55, fx + 2, 55, gold, 1.2)
        c.rect(fx - 3, 62, fx + 5, 65, hex_col("#161924"))

    # Layered indigo kusazuri tassets with vermilion silk lacing & brushed gold waist clasp
    c.poly([(cx - 9, 38 + bob), (cx + 9, 38 + bob), (cx + 11, 48 + bob), (cx - 11, 48 + bob)], armor_mid)
    for px in (-6, 0, 6):
        c.line(cx + px, 41 + bob, cx + px, 47 + bob, vermilion, 1.3)
    c.rect(cx - 9, 37 + bob, cx + 9, 40 + bob, vermilion)
    c.rect(cx - 4, 37 + bob, cx + 4, 39 + bob, gold)

    # Midnight-indigo lamellar do cuirass + crisp white haori collar lapel
    c.poly([(cx - 8, 24 + bob), (cx + 8, 24 + bob), (cx + 8, 38 + bob), (cx - 8, 38 + bob)], armor_mid)
    c.rect(cx - 6, 25 + bob, cx + 2, 36 + bob, armor_hi)
    for ry in (28, 31, 34):
        c.line(cx - 7, ry + bob, cx + 7, ry + bob, gold, 1.0)
    c.line(cx - 5, 24 + bob, cx - 1, 32 + bob, haori_w, 1.6)

    # Sculpted sode shoulder plates with gold trim
    c.poly([(cx - 12, 24 + bob), (cx - 5, 22 + bob), (cx - 4, 33 + bob), (cx - 12, 32 + bob)], armor_dk)
    c.line(cx - 11, 27 + bob, cx - 5, 27 + bob, gold, 1.3)
    c.poly([(cx + 5, 22 + bob), (cx + 12, 24 + bob), (cx + 12, 32 + bob), (cx + 4, 33 + bob)], armor_mid)
    c.line(cx + 5, 27 + bob, cx + 11, 27 + bob, gold, 1.3)

    # Kabuto helmet with brushed gold crescent maedate & dignified menpo visor
    hy = 15 + bob
    c.poly([(cx - 9, hy + 2), (cx + 8, hy + 2), (cx + 10, hy + 8), (cx - 10, hy + 8)], armor_dk)
    c.line(cx - 9, hy + 5, cx + 9, hy + 5, vermilion, 1.2)
    c.ellipse(cx, hy - 1, 6.8, 5.5, armor_mid)
    c.ellipse(cx - 1.5, hy - 2.5, 4.0, 2.5, armor_hi)
    c.line(cx + 2, hy - 5, cx - 4, hy - 12, gold, 2.0)
    c.line(cx + 2, hy - 5, cx + 9, hy - 12, gold_hi, 2.0)
    c.ellipse(cx + 2, hy - 5, 1.8, 1.8, vermilion_hi)
    c.rect(cx - 2, hy - 1, cx + 6, hy + 6, hex_col("#141826"))
    c.rect(cx + 1, hy + 1, cx + 5, hy + 2, gold_hi)
    c.set(cx + 4, hy + 1, hex_col("#ffffff"))

    if anim in ("attack", "attack_heavy"):
        hilt_x, hilt_y = cx + 9, 29 + bob
        c.line(cx + 5, 27 + bob, hilt_x, hilt_y, armor_hi, 2.5)
        if t < 0.42:
            tip_x, tip_y = hilt_x - 11, hilt_y - 23
        else:
            tip_x, tip_y = hilt_x + 22, hilt_y + (11 if anim == "attack_heavy" else 5)
            for arc_i in range(7):
                ang = math.radians(-70 + arc_i * 22)
                ax = cx + 8 + math.cos(ang) * 21
                ay = 29 + bob + math.sin(ang) * 19
                c.ellipse(ax, ay, 2.6 if anim == "attack_heavy" else 1.9, 2.4, blade_glow)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_glow, 3.2 if anim == "attack_heavy" else 2.6)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.3)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)
    else:
        hilt_x, hilt_y = cx + 8, 35 + bob
        c.line(cx + 5, 28 + bob, hilt_x, hilt_y, armor_hi, 2.5)
        tip_x = hilt_x + 17
        tip_y = hilt_y - 9 + int(round(math.sin(phase) * 1.5))
        c.line(hilt_x, hilt_y, tip_x, tip_y, hex_col("#9cb8d4"), 2.4)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.1)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)

    c.apply_tinted_outline()
    c.clamp_feet_to_baseline(65)
    return c


def draw_tengu_blademaster_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Refined Aristocratic Mountain-Spirit Tengu Blademaster:
    Deep midnight-indigo raven wings, ivory-white Yamabushi haori & hakama,
    rich lacquer-vermilion Tengu mask & trim, brushed gold accents, and crisp steel-gold odachi!
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    if anim == "death":
        fall = min(1.0, t * 1.25)
        cx, by = 34, int(round(46 + fall * 15))
        c.ellipse(cx - 6, by - 2, 15, 6, hex_col("#1b233d"))
        c.rect(cx - 8, by - 4, cx + 8, by + 2, hex_col("#f0ece2"))
        c.ellipse(cx + 9, by - 2, 5, 4, hex_col("#c72924"))
        c.line(cx - 14, by + 2, cx + 16, by + 3, hex_col("#e0b248"), 1.6)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.4 if anim == "walk" else 0.8)))
    stride = math.sin(phase) * (5.8 if anim == "walk" else 0.0)
    wing_spread = 1.0 if anim in ("attack", "attack_heavy") else (0.55 if anim == "walk" else 0.25)
    lean = 0
    if anim == "attack":
        lean = int(round(math.sin(t * math.pi) * 7.0))
    elif anim == "attack_heavy":
        lean = int(round(math.sin(t * math.pi) * 9.0))
    elif anim == "hurt":
        lean = -4

    cx = 34 + lean
    wing_dk = hex_col("#101629")
    wing_mid = hex_col("#1f2b4a")
    wing_hi = hex_col("#3e537d")
    robe_w = hex_col("#c4bdb0")
    robe_sh = hex_col("#848894")
    crimson = hex_col("#a62420")
    crimson_hi = hex_col("#cc3e32")
    gold = hex_col("#c79b40")
    gold_hi = hex_col("#ebd688")
    blade_glow = hex_col("#e0a03e") if anim == "attack" else hex_col("#d64732")
    blade_core = hex_col("#f5f9ff")

    # 1. Midnight-Indigo Feathered Tengu Wings arching gracefully behind back
    w_lift = int(round(wing_spread * 12.0 + math.sin(phase) * 2.5))
    c.poly([
        (cx - 4, 27 + bob),
        (cx - 18 - int(wing_spread * 9), 15 - w_lift // 2 + bob),
        (cx - 24 - int(wing_spread * 8), 28 - w_lift // 3 + bob),
        (cx - 16 - int(wing_spread * 5), 44 + bob),
        (cx - 5, 39 + bob),
    ], wing_dk)
    for wi in range(4):
        fy = 20 + wi * 6 + bob - w_lift // 3
        fx = cx - 22 - int(wing_spread * 7) + wi * 2
        c.line(cx - 6, 29 + bob + wi * 2, fx, fy, wing_mid, 2.4)
        c.line(cx - 7, 29 + bob + wi * 2, fx + 2, fy - 1, wing_hi, 1.0)
        c.set(fx, fy, gold)

    # 2. Ivory Hakama trousers, midnight-indigo shin guards & vermilion Tengu-geta
    l_fx, r_fx = cx - 5 + stride, cx + 5 - stride
    for fx, is_front in ((l_fx, False), (r_fx, True)):
        c.poly([(cx - 3 if not is_front else cx + 1, 41 + bob), (fx - 4, 57), (fx + 4, 57), (cx + 2 if not is_front else cx + 6, 41 + bob)], robe_w if is_front else robe_sh)
        c.rect(fx - 2.5, 55, fx + 2.5, 62, wing_dk)
        c.line(fx - 2, 57, fx + 2, 57, gold, 1.1)
        c.rect(fx - 3.2, 62, fx + 4.2, 63.5, crimson)
        c.rect(fx - 0.8, 63.5, fx + 1.2, 65, hex_col("#3b1d18"))

    # 3. Crisp Ivory-White Yamabushi Haori + Lacquer-Vermilion Shoulder Stole + Gold Yuigesa
    c.poly([(cx - 8, 25 + bob), (cx + 8, 25 + bob), (cx + 9, 40 + bob), (cx - 9, 40 + bob)], robe_w)
    c.rect(cx + 2, 26 + bob, cx + 8, 39 + bob, robe_sh)
    c.line(cx - 6, 25 + bob, cx + 6, 38 + bob, crimson, 2.8)
    c.line(cx + 6, 25 + bob, cx - 6, 38 + bob, crimson, 2.4)
    for px, py in ((cx - 5, 29), (cx + 5, 29), (cx - 4, 35), (cx + 4, 35)):
        c.ellipse(px, py + bob, 1.8, 1.8, gold_hi)
    c.rect(cx - 9, 38 + bob, cx + 9, 42 + bob, wing_mid)
    c.rect(cx - 3, 38 + bob, cx + 3, 41 + bob, gold)

    # 4. Rich Lacquer-Vermilion Tengu Mask + Silver-White Flowing Mane + Brushed Gold Tokin Cap
    hy = 16 + bob
    c.poly([(cx - 3, hy - 4), (cx - 13, hy + 4), (cx - 10, hy + 11), (cx - 2, hy + 4)], robe_w)
    c.line(cx - 4, hy - 2, cx - 12, hy + 5, robe_sh, 1.3)
    c.ellipse(cx + 1, hy, 5.4, 5.6, crimson)
    c.ellipse(cx - 0.5, hy - 1.5, 3.2, 2.6, crimson_hi)
    c.poly([(cx + 5, hy - 1.2), (cx + 12.2, hy + 0.5), (cx + 5, hy + 2.2)], crimson_hi)
    c.line(cx + 5.5, hy + 1.4, cx + 11.2, hy + 1.0, hex_col("#821814"), 1.0)
    c.line(cx + 1, hy - 2.2, cx + 5.5, hy - 1.4, robe_w, 1.3)
    c.rect(cx + 2, hy - 1.2, cx + 5, hy, gold_hi)
    c.rect(cx - 1, hy - 7.5, cx + 4, hy - 4.5, wing_dk)
    c.rect(cx - 1, hy - 6.0, cx + 4, hy - 5.0, gold)

    # 5. Crisp Polished Steel & Brushed-Gold Odachi Blade
    if anim == "attack":
        hilt_x, hilt_y = cx + 9, 30 + bob
        c.line(cx + 4, 28 + bob, hilt_x, hilt_y, robe_w, 2.6)
        if t < 0.35:
            tip_x, tip_y = hilt_x - 8, hilt_y - 21
        elif t < 0.70:
            tip_x, tip_y = hilt_x + 23, hilt_y + 4
            for ai in range(6):
                ang = math.radians(-50 + ai * 18)
                c.ellipse(cx + 8 + math.cos(ang) * 22, 30 + bob + math.sin(ang) * 16, 2.1, 2.1, gold_hi)
        else:
            tip_x, tip_y = hilt_x + 20, hilt_y - 14
            for ai in range(6):
                ang = math.radians(35 - ai * 18)
                c.ellipse(cx + 8 + math.cos(ang) * 21, 29 + bob + math.sin(ang) * 17, 2.1, 2.1, blade_glow)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_glow, 2.8)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.3)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)
    elif anim == "attack_heavy":
        hilt_x, hilt_y = cx + 8, 25 + bob
        c.line(cx + 4, 26 + bob, hilt_x, hilt_y, robe_w, 2.6)
        if t < 0.45:
            tip_x, tip_y = hilt_x - 14, hilt_y - 23
        else:
            tip_x, tip_y = hilt_x + 23, hilt_y + 20
            for ai in range(8):
                ang = math.radians(-85 + ai * 22)
                c.ellipse(cx + 8 + math.cos(ang) * 23, 27 + bob + math.sin(ang) * 22, 2.8, 2.6, blade_glow)
                c.ellipse(cx + 8 + math.cos(ang) * 21, 27 + bob + math.sin(ang) * 20, 1.4, 1.4, gold_hi)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_glow, 3.4)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.4)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)
    else:
        hilt_x, hilt_y = cx + 8, 34 + bob
        c.line(cx + 4, 28 + bob, hilt_x, hilt_y, robe_w, 2.5)
        tip_x = hilt_x + 19
        tip_y = hilt_y - 12 + int(round(math.sin(phase) * 1.6))
        c.line(hilt_x, hilt_y, tip_x, tip_y, hex_col("#a6bfd9"), 2.6)
        c.line(hilt_x, hilt_y, tip_x, tip_y, blade_core, 1.2)
        c.rect(hilt_x - 2, hilt_y - 2, hilt_x + 2, hilt_y + 2, gold)

    c.apply_tinted_outline()
    c.clamp_feet_to_baseline(65)
    return c


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    generated: List[str] = []

    # 1. Painterly Sakura, Maple & Pine Cluster Cards (warm golden-twilight shading)
    sakura_palettes = [
        (hex_col("#8f395c"), hex_col("#d97096"), hex_col("#f5a6c2"), hex_col("#ffd8e6"), hex_col("#ffedc2")),
        (hex_col("#823254"), hex_col("#cc648b"), hex_col("#f09cb9"), hex_col("#ffcee0"), hex_col("#ffe8b8")),
        (hex_col("#9e4063"), hex_col("#e37d9f"), hex_col("#fab5cb"), hex_col("#ffe0eb"), hex_col("#fff0cc")),
    ]
    for i, pal in enumerate(sakura_palettes):
        p = OUT_DIR / f"sakura_cluster_{i}.png"
        make_foliage_cluster_card(8100 + i * 71, pal, hex_col("#3b2520"), "sakura").save_png(p)
        generated.append(p.name)

    maple_palettes = [
        (hex_col("#6e181b"), hex_col("#b52d22"), hex_col("#e3572b"), hex_col("#fa9d46"), hex_col("#ffdb8a")),
        (hex_col("#7a2117"), hex_col("#c4461f"), hex_col("#eb782c"), hex_col("#fab652"), hex_col("#ffe69e")),
    ]
    for i, pal in enumerate(maple_palettes):
        p = OUT_DIR / f"maple_cluster_{i}.png"
        make_foliage_cluster_card(8200 + i * 67, pal, hex_col("#38231b"), "maple").save_png(p)
        generated.append(p.name)

    pine_pal = (hex_col("#163628"), hex_col("#24593e"), hex_col("#3d7d52"), hex_col("#74a864"), hex_col("#bfd184"))
    p_pine = OUT_DIR / "pine_bough_0.png"
    make_foliage_cluster_card(8301, pine_pal, hex_col("#38271d"), "pine").save_png(p_pine)
    generated.append(p_pine.name)

    for i in range(2):
        p = OUT_DIR / f"wisteria_garland_{i}.png"
        make_wisteria_garland(8400 + i * 37, is_gold=(i == 1)).save_png(p)
        generated.append(p.name)

    # 2. Shinkai Golden-Twilight Cumulus Cloud Bank Cards (ZERO white blowout!)
    for i in range(3):
        p = OUT_DIR / f"cloud_bank_{i}.png"
        make_cloud_bank(8500 + i * 113).save_png(p)
        generated.append(p.name)

    # 3. Noren Shop Curtains, Dojo Silk Banners & Ofuda Talisman
    for kind in ("ramen", "tea", "masks", "bathhouse"):
        p = OUT_DIR / f"noren_{kind}.png"
        make_noren_curtain(kind).save_png(p)
        generated.append(p.name)
    for vi in range(2):
        p = OUT_DIR / f"dojo_banner_{vi}.png"
        make_dojo_banner(vi).save_png(p)
        generated.append(p.name)
    p_ofuda = OUT_DIR / "ofuda_talisman.png"
    make_ofuda_talisman().save_png(p_ofuda)
    generated.append(p_ofuda.name)

    # 4. Gritty HD-2D Twilight Pixel-Art NPCs (matching Vex & Kairo — muted tactile silk/linen, ZERO cartoon white!)
    npc_specs = {
        "archivist_lyra_miko": {
            "robe": "#bdb5a6", "robe_sh": "#857e76", "robe_dk": "#5a5552", "robe_hi": "#d6cfc0",
            "skirt": "#8c2428", "skirt_sh": "#541318", "skirt_hi": "#b03638", "hakama": True,
            "obi": "#b58b3a", "obi_sh": "#7a5920", "obi_hi": "#d6b05e", "hem_trim": "#c9a85c",
            "pattern": "#d9bd73", "skin": "#c98f6d", "skin_hi": "#e0ae8b", "skin_sh": "#915f45",
            "hair": "#161b30", "hair_mid": "#283357", "hair_hi": "#485b8c", "hair_style": "miko_long",
            "prop": "archivist_scroll",
        },
        "cloud_kimono_sakura": {
            "robe": "#9e5266", "robe_sh": "#662f42", "robe_dk": "#421d2b", "robe_hi": "#c27688",
            "skirt": "#8c4659", "skirt_sh": "#572536", "skirt_hi": "#b36478", "hakama": False,
            "obi": "#b0893f", "obi_sh": "#755722", "obi_hi": "#d4b266", "hem_trim": "#cfbac2",
            "pattern": "#dfc5cc", "skin": "#cc9372", "skin_hi": "#e3b292", "skin_sh": "#946249",
            "hair": "#1d1826", "hair_mid": "#342c45", "hair_hi": "#574a70", "hair_style": "sakura_long",
            "prop": "parasol",
        },
        "cloud_yukata_indigo": {
            "robe": "#283d63", "robe_sh": "#17243d", "robe_dk": "#0f1729", "robe_hi": "#425f8c",
            "skirt": "#213354", "skirt_sh": "#131e36", "skirt_hi": "#37527d", "hakama": False,
            "obi": "#9c8c72", "obi_sh": "#6b5d49", "obi_hi": "#bfb095", "hem_trim": "#6c91b8",
            "pattern": "#86a8cc", "skin": "#bf8563", "skin_hi": "#d9a27e", "skin_sh": "#87563d",
            "hair": "#151a29", "hair_mid": "#27304a", "hair_hi": "#46557d", "hair_style": "short",
            "prop": "fan",
        },
        "cloud_merchant_tea": {
            "robe": "#963e28", "robe_sh": "#5e2317", "robe_dk": "#3d150e", "robe_hi": "#bd593d",
            "skirt": "#2e313d", "skirt_sh": "#1c1e26", "skirt_hi": "#454a5c", "hakama": False,
            "obi": "#275748", "obi_sh": "#17382e", "obi_hi": "#407d6a", "hem_trim": "#c2ae88",
            "pattern": "#d4bc8c", "skin": "#b87d5a", "skin_hi": "#d49b77", "skin_sh": "#805037",
            "hair": "#1f1816", "hair_mid": "#382b27", "hair_hi": "#59463f", "hair_style": "hachimaki",
            "prop": "tea_tray",
        },
        "cloud_lantern_bearer": {
            "robe": "#255459", "robe_sh": "#153338", "robe_dk": "#0d2226", "robe_hi": "#3e787d",
            "skirt": "#1e454a", "skirt_sh": "#112a2e", "skirt_hi": "#33666b", "hakama": False,
            "obi": "#9c3528", "obi_sh": "#661e17", "obi_hi": "#c2503e", "hem_trim": "#c9b382",
            "pattern": "#dbca97", "skin": "#c48a68", "skin_hi": "#dea684", "skin_sh": "#8c5b41",
            "hair": "#181724", "hair_mid": "#2e2c45", "hair_hi": "#4d496e", "hair_style": "bun",
            "prop": "chochin",
        },
        "cloud_shrine_attendant": {
            "robe": "#bfb6a4", "robe_sh": "#857d70", "robe_dk": "#5c564d", "robe_hi": "#d6cebe",
            "skirt": "#992924", "skirt_sh": "#611615", "skirt_hi": "#bd3e35", "hakama": True,
            "obi": "#7a1d19", "obi_sh": "#4d100e", "obi_hi": "#a63029", "hem_trim": "#cfc4ad",
            "pattern": "#d9bd79", "skin": "#c9906e", "skin_hi": "#e0af8c", "skin_sh": "#915f46",
            "hair": "#1a1724", "hair_mid": "#312b42", "hair_hi": "#52496b", "hair_style": "bun",
            "prop": "gohei",
        },
        "cloud_elder_scholar": {
            "robe": "#3e5945", "robe_sh": "#25382c", "robe_dk": "#18261e", "robe_hi": "#5c7d62",
            "skirt": "#313a39", "skirt_sh": "#1d2424", "skirt_hi": "#475452", "hakama": True,
            "obi": "#9c763c", "obi_sh": "#694d23", "obi_hi": "#bf9a58", "hem_trim": "#bdb295",
            "pattern": "#cfc3a3", "skin": "#b57e5e", "skin_hi": "#cf9a7a", "skin_sh": "#7d523a",
            "hair": "#9aa0ab", "hair_mid": "#757b87", "hair_hi": "#bfc4cf", "hair_style": "kasa",
            "prop": "staff",
        },
    }
    for name, spec in npc_specs.items():
        save_strip(OUT_DIR / f"{name}_idle.png", [draw_japanese_npc_frame(spec, "idle", i, 4) for i in range(4)])
        save_strip(OUT_DIR / f"{name}_walk.png", [draw_japanese_npc_frame(spec, "walk", i, 6) for i in range(6)])
        generated.extend([f"{name}_idle.png", f"{name}_walk.png"])

    # 5. Living Japanese Folklore Creatures
    creature_gens = [
        ("creature_kitsune", draw_creature_kitsune_frame, 4, 6),
        ("creature_sky_koi", draw_creature_sky_koi_frame, 6, 6),
        ("creature_crane", draw_creature_crane_frame, 6, 6),
        ("creature_tanuki", draw_creature_tanuki_frame, 4, 4),
        ("creature_kappa", draw_creature_kappa_frame, 4, 4),
    ]
    for cname, fn, ni, nw in creature_gens:
        save_strip(OUT_DIR / f"{cname}_idle.png", [fn("idle", i, ni) for i in range(ni)])
        save_strip(OUT_DIR / f"{cname}_walk.png", [fn("walk", i, nw) for i in range(nw)])
        generated.extend([f"{cname}_idle.png", f"{cname}_walk.png"])
    save_strip(OUT_DIR / "creature_kodama_idle.png", [draw_creature_kodama_frame(i, 4) for i in range(4)])
    generated.append("creature_kodama_idle.png")

    # 6. Zone 4 Enemies: Spirit Lantern Wisp, Shrine Ronin & Winged Tengu Blademaster
    wisp_anims = {"idle": 4, "walk": 4, "attack": 4, "hurt": 2, "stunned": 2, "death": 5}
    for aname, fcount in wisp_anims.items():
        save_strip(OUT_DIR / f"spirit_wisp_{aname}.png", [draw_spirit_wisp_frame(aname, i, fcount) for i in range(fcount)])
        generated.append(f"spirit_wisp_{aname}.png")

    ronin_anims = {"idle": 4, "walk": 6, "attack": 5, "attack_heavy": 5, "hurt": 2, "stunned": 2, "death": 5}
    for aname, fcount in ronin_anims.items():
        save_strip(OUT_DIR / f"shrine_ronin_{aname}.png", [draw_shrine_ronin_frame(aname, i, fcount) for i in range(fcount)])
        generated.append(f"shrine_ronin_{aname}.png")

    tengu_anims = {"idle": 4, "walk": 6, "attack": 5, "attack_heavy": 6, "hurt": 2, "stunned": 2, "death": 5}
    for aname, fcount in tengu_anims.items():
        save_strip(OUT_DIR / f"tengu_blademaster_{aname}.png", [draw_tengu_blademaster_frame(aname, i, fcount) for i in range(fcount)])
        generated.append(f"tengu_blademaster_{aname}.png")

    print(f"Generated {len(generated)} Cloudhaven Sky-Citadel pixel-art assets in {OUT_DIR}")


if __name__ == "__main__":
    main()
