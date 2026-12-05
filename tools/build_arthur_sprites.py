#!/usr/bin/env python3
"""
Procedural 16-bit Pixel-Art Sprite Generator for ARTHUR (RDR2-Inspired Cyber-Drifter)
Generates crisp 71x67 RGBA PNG frames matching SECTOR ZERO's exact pixel density,
foot baseline (y=66), and clean color bands for pixel_palette_swap.gdshader.

Output directory: assets/sprites/arthur/<anim>/<anim>-<n>.png
"""

from __future__ import annotations

import math
import os
import struct
import zlib
from pathlib import Path
from typing import Dict, List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "arthur"

W = 71
H = 67

# Distinct palette bands (mathematically verified zero overlap with protected shades)
COAT_1 = (0x9C, 0x5C, 0x2A, 255)   # #9c5c2a warm weathered leather duster primary
COAT_2 = (0x6B, 0x3B, 0x16, 255)   # #6b3b16 deep duster fold shadow
COAT_HI = (0x9C, 0x5C, 0x2A, 255)  # keep primary band clean for shader match
HAT_1 = (0x57, 0x4B, 0x5E, 255)    # #574b5e weathered dark slate-charcoal drifter hat
HAT_2 = (0x37, 0x2E, 0x3D, 255)    # #372e3d hat under-brim / band shadow
TRIM_1 = (0xD9, 0x3B, 0x36, 255)   # #d93b36 crimson neck bandana & cuff/boot accent
TRIM_2 = (0x8A, 0x1E, 0x1C, 255)   # #8a1e1c bandana shadow
OPTIC = (0xFF, 0x22, 0x45, 255)    # #ff2245 optic / sight glow (swaps to glow_color)

# Protected non-swapped natural anatomy & gear colors
OUTLINE = (0x05, 0x09, 0x12, 255)  # #050912 crisp dark silhouette outline
SKIN_1 = (0xF0, 0xAA, 0x78, 255)   # #f0aa78 rugged lit skin
SKIN_2 = (0xB3, 0x6B, 0x4A, 255)   # #b36b4a shadowed skin
BEARD = (0x3A, 0x24, 0x1D, 255)    # #3a241d rugged dark beard & stubble
SHIRT_1 = (0x93, 0x99, 0xA6, 255)  # #9399a6 weathered grey henley
SHIRT_2 = (0x62, 0x69, 0x75, 255)  # #626975 shirt fold shadow
PANTS_1 = (0x24, 0x3C, 0x59, 255)  # #243c59 dark indigo work pants
PANTS_2 = (0x14, 0x23, 0x36, 255)  # #142336 trouser shadow
BOOTS_1 = (0x16, 0x17, 0x1E, 255)  # #16171e heavy dark boots
BOOTS_2 = (0x0D, 0x0E, 0x13, 255)  # #0d0e13 boot sole
BELT_1 = (0x36, 0x1D, 0x16, 255)   # #361d16 gunbelt leather
BUCKLE = (0xE0, 0xAA, 0x43, 255)   # #e0aa43 brass belt buckle
STEEL_1 = (0xA6, 0xB5, 0xC9, 255)  # #a6b5c9 revolver & blade steel
STEEL_2 = (0x5D, 0x6D, 0x82, 255)  # #5d6d82 dark steel
MUZZLE = (0xFF, 0xDC, 0x82, 255)   # #ffdc82 warm muzzle flash core
TRANSPARENT = (0, 0, 0, 0)

Color = Tuple[int, int, int, int]


class Canvas:
    def __init__(self, w: int = W, h: int = H) -> None:
        self.w = w
        self.h = h
        self.px: List[Color] = [TRANSPARENT] * (w * h)

    def get(self, x: int, y: int) -> Color:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return TRANSPARENT

    def set(self, x: float, y: float, col: Color) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            self.px[iy * self.w + ix] = col

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: Color) -> None:
        ix0, ix1 = int(round(min(x0, x1))), int(round(max(x0, x1)))
        iy0, iy1 = int(round(min(y0, y1))), int(round(max(y0, y1)))
        for y in range(iy0, iy1 + 1):
            for x in range(ix0, ix1 + 1):
                self.set(x, y, col)

    def line(self, x0: float, y0: float, x1: float, y1: float, col: Color, thickness: float = 1.0) -> None:
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 2.0)))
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

    def poly(self, pts: List[Tuple[float, float]], col: Color) -> None:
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

    def apply_outline(self) -> None:
        # Crisp 4-neighbor silhouette outline (matches Warped City #050912 border)
        src = self.px[:]
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] == 0:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h:
                            if src[ny * self.w + nx][3] > 0:
                                self.px[y * self.w + x] = OUTLINE
                                break

    def clamp_feet_to_baseline(self, baseline_y: int = 66) -> None:
        # Keep bottom-most opaque pixel cleanly grounded when standing/landing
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
                    row_off = y * self.w
                    nrow_off = ny * self.w
                    new_px[nrow_off:nrow_off + self.w] = self.px[row_off:row_off + self.w]
            self.px = new_px


def write_png(path: Path, canvas: Canvas) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    for y in range(canvas.h):
        raw.append(0)
        off = y * canvas.w
        for x in range(canvas.w):
            r, g, b, a = canvas.px[off + x]
            raw.extend((r, g, b, a))

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", canvas.w, canvas.h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def draw_hat(c: Canvas, hx: float, hy: float, tilt: float = 0.0) -> None:
    # Rugged wide-brim drifter gambler hat (continuous clean silhouette, zero detached tips)
    t = max(-0.8, min(0.8, tilt))
    c.poly([
        (hx - 4, hy - 5),
        (hx + 3, hy - 5),
        (hx + 4, hy - 1),
        (hx - 5, hy - 1),
    ], HAT_1)
    # Hat band & pinched crown shadow
    c.line(hx - 4, hy - 2, hx + 4, hy - 2, HAT_2, 1.0)
    # Wide continuous sweeping brim
    c.line(hx - 8, hy + t * 0.5, hx + 8, hy - 1 - t * 0.5, HAT_2, 2.0)
    c.line(hx - 7, hy - 1 + t * 0.4, hx + 7, hy - 1 - t * 0.4, HAT_1, 1.2)


def draw_head(c: Canvas, hx: float, hy: float, facing: int = 1, hat_tilt: float = 0.0, back_view: bool = False) -> None:
    if back_view:
        c.rect(hx - 2, hy + 4, hx + 2, hy + 6, SKIN_2)
        c.rect(hx - 3, hy + 1, hx + 3, hy + 4, HAT_2)
        draw_hat(c, hx, hy, hat_tilt)
        return

    # Rugged square jaw, brow shadow, stubble beard & cyber-optic glint
    c.rect(hx - 3, hy, hx + 3, hy + 5, SKIN_1)
    # Under-brim shadow across upper brow
    c.rect(hx - 3, hy, hx + 3, hy + 1, SKIN_2)
    # Rugged jawline beard & mustache (keeps cheeks & nose clearly skin-toned)
    c.rect(hx - 2, hy + 5, hx + 3, hy + 7, BEARD)
    c.rect(hx + 1, hy + 4, hx + 3, hy + 5, BEARD)
    c.set(hx - 2, hy + 4, BEARD)
    # Back hair / sideburns under hat
    c.rect(hx - 4, hy + 1, hx - 3, hy + 5, HAT_2)
    # Sharp eye glint
    c.set(hx + 2, hy + 2, OPTIC)
    c.set(hx + 1, hy + 2, SKIN_2)
    draw_hat(c, hx, hy, hat_tilt)


def draw_leg(
    c: Canvas,
    hip_x: float,
    hip_y: float,
    knee_x: float,
    knee_y: float,
    foot_x: float,
    foot_y: float,
    is_back: bool = False,
) -> None:
    pcol = PANTS_2 if is_back else PANTS_1
    bcol = BOOTS_2 if is_back else BOOTS_1
    c.line(hip_x, hip_y, knee_x, knee_y, pcol, 3.6)
    c.line(knee_x, knee_y, foot_x, foot_y - 3, pcol, 3.2)
    # Heavy riding boot + trim accent + sole
    c.line(knee_x, knee_y + 2, foot_x, foot_y - 1, bcol, 3.2)
    c.rect(foot_x - 1, foot_y - 2, foot_x + 3, foot_y, bcol)
    c.rect(foot_x - 1, foot_y, foot_x + 3, foot_y, BOOTS_2)
    # Subtle boot cuff trim (responds to trim palette)
    c.line(foot_x - 1, foot_y - 4, foot_x + 1, foot_y - 4, TRIM_2 if is_back else TRIM_1, 1.0)


def draw_duster_torso(
    c: Canvas,
    cx: float,
    sh_y: float,
    waist_x: float,
    waist_y: float,
    tail_flare_back: float = -6.0,
    tail_flare_front: float = 3.0,
    tail_lift: float = 0.0,
    lean: float = 0.0,
) -> None:
    # Back duster cape/tail draping behind legs (leaves center trousers & gunbelt visible)
    c.poly([
        (cx - 6 + lean * 0.5, sh_y),
        (cx + 0 + lean * 0.3, sh_y + 1),
        (waist_x - 1, waist_y + 2),
        (waist_x + 0, waist_y + 14 - tail_lift * 0.6),
        (waist_x + tail_flare_back, waist_y + 15 - tail_lift),
        (waist_x - 5, waist_y + 2),
    ], COAT_1)
    c.line(cx - 5 + lean * 0.5, sh_y + 2, waist_x + tail_flare_back + 2, waist_y + 13 - tail_lift, COAT_2, 1.5)

    # Inner grey henley shirt & open V-neck collar
    c.poly([
        (cx - 2 + lean * 0.3, sh_y + 1),
        (cx + 4 + lean * 0.3, sh_y + 1),
        (waist_x + 3, waist_y),
        (waist_x - 1, waist_y),
    ], SHIRT_1)
    c.line(cx + 1 + lean * 0.2, sh_y + 2, waist_x + 1, waist_y - 1, SHIRT_2, 1.0)

    # Neck bandana (crimson/charcoal) tucked cleanly at collar
    c.poly([
        (cx - 4 + lean * 0.4, sh_y - 2),
        (cx + 4 + lean * 0.4, sh_y - 2),
        (cx + 3 + lean * 0.2, sh_y + 2),
        (cx - 2 + lean * 0.2, sh_y + 3),
    ], TRIM_1)
    c.line(cx - 3 + lean * 0.3, sh_y + 1, cx + 2 + lean * 0.2, sh_y + 2, TRIM_2, 1.0)

    # Front right duster lapel & parted lower skirt (keeps trousers visible in center)
    c.poly([
        (cx + 2 + lean * 0.4, sh_y),
        (cx + 5 + lean * 0.4, sh_y + 1),
        (waist_x + 4, waist_y + 1),
        (waist_x + tail_flare_front + 1, waist_y + 11 - tail_lift * 0.3),
        (waist_x + 2, waist_y + 11 - tail_lift * 0.3),
        (waist_x + 2, waist_y + 1),
    ], COAT_2)
    # Broad duster shoulder yoke line
    c.line(cx - 6 + lean * 0.5, sh_y, cx + 5 + lean * 0.4, sh_y, COAT_2, 1.4)

    # Utility gunbelt & brass buckle + hip holster cleanly visible at waist
    c.line(waist_x - 4, waist_y, waist_x + 4, waist_y, BELT_1, 2.0)
    c.rect(waist_x + 0, waist_y - 1, waist_x + 2, waist_y + 1, BUCKLE)
    c.poly([
        (waist_x - 4, waist_y + 1),
        (waist_x - 1, waist_y + 1),
        (waist_x - 2, waist_y + 6),
        (waist_x - 4, waist_y + 5),
    ], BELT_1)


def draw_arm(
    c: Canvas,
    sx: float,
    sy: float,
    ex: float,
    ey: float,
    hx: float,
    hy: float,
    is_back: bool = False,
) -> None:
    col = COAT_2 if is_back else COAT_1
    c.line(sx, sy, ex, ey, col, 3.0)
    c.line(ex, ey, hx, hy, col, 2.6)
    c.set(hx, hy, TRIM_2 if is_back else TRIM_1)  # cuff trim
    c.rect(hx, hy, hx + 1, hy + 1, SKIN_2 if is_back else SKIN_1)


def draw_revolver(c: Canvas, gx: float, gy: float, angle_deg: float = 0.0, flash: bool = False) -> None:
    rad = math.radians(angle_deg)
    ca, sa = math.cos(rad), math.sin(rad)
    # Grip
    c.line(gx, gy, gx - ca * 1 - sa * 3, gy - sa * 1 + ca * 3, BELT_1, 2.0)
    # Cylinder + long heavy barrel
    c.line(gx, gy, gx + ca * 7, gy + sa * 7, STEEL_2, 2.0)
    c.line(gx + ca * 1, gy + sa * 1 - 1, gx + ca * 8, gy + sa * 8 - 1, STEEL_1, 1.2)
    c.set(gx + ca * 7, gy + sa * 7 - 1, OPTIC)
    if flash:
        mx, my = gx + ca * 9, gy + sa * 9 - 1
        c.line(mx, my, mx + ca * 5, my + sa * 5, MUZZLE, 2.0)
        c.line(mx, my - 2, mx, my + 2, MUZZLE, 1.2)
        c.set(mx + ca * 5, my + sa * 5, OPTIC)


def make_idle() -> List[Canvas]:
    frames: List[Canvas] = []
    # Subtle 4-frame breathing + coat sway
    for i in range(4):
        c = Canvas()
        bob = [0, 0, 1, 0][i]
        flare = [-6.5, -7.2, -6.8, -6.0][i]
        cx = 35.0
        sh_y = 30.0 + bob
        wx, wy = 35.0, 42.0 + bob

        # Back leg + Front leg planted on y=65 (outline hits y=66)
        draw_leg(c, wx + 2, wy + 2, 39, 53, 41, 65, is_back=True)
        draw_leg(c, wx - 2, wy + 2, 32, 53, 31, 65, is_back=False)

        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=flare, tail_flare_front=4.0)
        # Back arm resting at side, front arm poised near revolver holster
        draw_arm(c, cx + 4, sh_y + 1, 41, 37 + bob, 41, 43 + bob, is_back=True)
        draw_arm(c, cx - 4, sh_y + 1, 30, 37 + bob, 32, 42 + bob, is_back=False)
        draw_head(c, cx, 21 + bob)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_run() -> List[Canvas]:
    frames: List[Canvas] = []
    # 8-frame muscular run cycle with dramatic flowing duster coat-tails
    leg_phases = [
        # (front_knee, front_foot, back_knee, back_foot, bob, flare)
        ((42, 51), (47, 63), (28, 53), (21, 61), 1, -13.0),
        ((40, 52), (42, 65), (31, 52), (25, 59), 2, -11.5),
        ((35, 53), (33, 65), (38, 50), (35, 57), 1, -10.5),
        ((31, 52), (24, 62), (41, 49), (44, 58), 0, -12.5),
        ((28, 53), (21, 61), (42, 51), (47, 63), 1, -14.0),
        ((31, 52), (25, 59), (40, 52), (42, 65), 2, -12.0),
        ((38, 50), (35, 57), (35, 53), (33, 65), 1, -11.0),
        ((41, 49), (44, 58), (31, 52), (24, 62), 0, -13.0),
    ]
    for i, (fk, ff, bk, bf, bob, flare) in enumerate(leg_phases):
        c = Canvas()
        cx = 36.0
        sh_y = 28.0 + bob
        wx, wy = 34.0, 41.0 + bob

        draw_leg(c, wx, wy + 1, bk[0], bk[1], bf[0], bf[1], is_back=True)
        draw_leg(c, wx, wy + 1, fk[0], fk[1], ff[0], ff[1], is_back=False)

        # Back arm swings opposite front leg
        swing = math.sin(i / 8.0 * math.tau)
        draw_arm(c, cx + 4, sh_y + 1, cx + 4 - swing * 5, sh_y + 7, cx + 5 - swing * 8, sh_y + 12, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=flare, tail_flare_front=2.0, tail_lift=3.0, lean=2.5)
        draw_arm(c, cx - 3, sh_y + 1, cx - 3 + swing * 5, sh_y + 7, cx - 1 + swing * 9, sh_y + 11, is_back=False)
        draw_head(c, cx + 2, 19 + bob, hat_tilt=0.8)

        c.apply_outline()
        if max(ff[1], bf[1]) >= 63:
            c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_jump() -> List[Canvas]:
    frames: List[Canvas] = []
    # Jump-1: ascending drive; Jump-2: airborne apex
    specs = [
        {"by": -2, "fk": (41, 46), "ff": (41, 56), "bk": (30, 49), "bf": (27, 61), "flare": -10.5, "lift": 1.0},
        {"by": -5, "fk": (42, 43), "ff": (39, 52), "bk": (29, 46), "bf": (25, 56), "flare": -13.0, "lift": 3.5},
    ]
    for s in specs:
        c = Canvas()
        by = s["by"]
        cx = 35.0
        sh_y = 28.0 + by
        wx, wy = 34.0, 40.0 + by
        draw_leg(c, wx, wy + 1, s["bk"][0], s["bk"][1], s["bf"][0], s["bf"][1], is_back=True)
        draw_leg(c, wx, wy + 1, s["fk"][0], s["fk"][1], s["ff"][0], s["ff"][1], is_back=False)
        draw_arm(c, cx + 4, sh_y + 1, 43, sh_y + 4, 46, sh_y + 1, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=s["flare"], tail_flare_front=4.5, tail_lift=s["lift"], lean=1.5)
        draw_arm(c, cx - 4, sh_y + 1, 28, sh_y + 5, 31, sh_y - 1, is_back=False)
        draw_head(c, cx + 1, 19 + by, hat_tilt=-0.5)
        c.apply_outline()
        frames.append(c)
    return frames


def make_fall() -> List[Canvas]:
    frames: List[Canvas] = []
    for i in range(2):
        c = Canvas()
        flare = -12.0 - i * 2.0
        cx = 35.0
        sh_y = 27.0
        wx, wy = 34.0, 39.0
        draw_leg(c, wx + 1, wy + 2, 39, 49, 41, 58, is_back=True)
        draw_leg(c, wx - 1, wy + 2, 31, 48, 30, 57, is_back=False)
        draw_arm(c, cx + 4, sh_y + 1, 44, sh_y - 1 - i, 47, sh_y - 5, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=flare, tail_flare_front=-2.0, tail_lift=6.0 + i * 1.5, lean=-1.0)
        draw_arm(c, cx - 4, sh_y + 1, 26, sh_y - 1 + i, 24, sh_y - 5, is_back=False)
        draw_head(c, cx, 18, hat_tilt=0.8)
        c.apply_outline()
        frames.append(c)
    return frames


def make_climb() -> List[Canvas]:
    frames: List[Canvas] = []
    # 4-frame tight back-view ladder climbing cycle (fits Ladder3D rails cleanly)
    phases = [
        {"la": -7, "ra": 1, "ll": -4, "rl": 2},
        {"la": -4, "ra": -3, "ll": -1, "rl": -1},
        {"la": 1, "ra": -7, "ll": 2, "rl": -4},
        {"la": -3, "ra": -4, "ll": -1, "rl": -1},
    ]
    for p in phases:
        c = Canvas()
        cx = 35.0
        sh_y = 29.0
        wx, wy = 35.0, 42.0
        draw_leg(c, cx - 3, wy + 1, cx - 4, 52 + p["ll"], cx - 3, 62 + p["ll"], is_back=True)
        draw_leg(c, cx + 3, wy + 1, cx + 4, 52 + p["rl"], cx + 3, 62 + p["rl"], is_back=False)
        # Arms reaching up rungs
        c.line(cx - 5, sh_y, cx - 6, sh_y + p["la"], COAT_1, 3.0)
        c.rect(cx - 7, sh_y + p["la"] - 1, cx - 5, sh_y + p["la"], SKIN_1)
        c.line(cx + 5, sh_y, cx + 6, sh_y + p["ra"], COAT_2, 3.0)
        c.rect(cx + 5, sh_y + p["ra"] - 1, cx + 7, sh_y + p["ra"], SKIN_2)
        # Back view duster silhouette
        c.poly([
            (cx - 6, sh_y - 1), (cx + 6, sh_y - 1),
            (cx + 5, wy + 13), (cx - 5, wy + 13),
        ], COAT_1)
        c.rect(cx - 1, sh_y + 1, cx + 1, wy + 12, COAT_2)
        c.line(cx - 5, wy, cx + 5, wy, BELT_1, 2.0)
        c.rect(cx - 4, sh_y - 2, cx + 4, sh_y - 1, TRIM_1)
        draw_head(c, cx, 20, back_view=True)
        c.apply_outline()
        frames.append(c)
    return frames


def make_attack() -> List[Canvas]:
    frames: List[Canvas] = []
    # 4-frame heavy melee strike (wind-up -> lunge strike -> follow-through -> recover)
    specs = [
        {"cx": 33.0, "lean": -2.0, "flare": -4.0, "fk": (38, 53), "ff": (40, 65), "bk": (29, 53), "bf": (26, 65), "arm": (24, 34, 21, 29), "slash": 0},
        {"cx": 38.0, "lean": 3.5, "flare": -14.0, "fk": (45, 52), "ff": (49, 65), "bk": (31, 53), "bf": (25, 65), "arm": (45, 32, 52, 31), "slash": 1},
        {"cx": 39.0, "lean": 4.0, "flare": -15.5, "fk": (46, 52), "ff": (51, 65), "bk": (31, 53), "bf": (26, 65), "arm": (46, 36, 53, 39), "slash": 2},
        {"cx": 36.0, "lean": 1.0, "flare": -8.0, "fk": (41, 53), "ff": (43, 65), "bk": (30, 53), "bf": (29, 65), "arm": (40, 38, 44, 41), "slash": 0},
    ]
    for s in specs:
        c = Canvas()
        cx = s["cx"]
        sh_y = 30.0
        wx, wy = cx - 1.0, 42.0
        draw_leg(c, wx - 1, wy + 2, s["bk"][0], s["bk"][1], s["bf"][0], s["bf"][1], is_back=True)
        draw_leg(c, wx + 1, wy + 2, s["fk"][0], s["fk"][1], s["ff"][0], s["ff"][1], is_back=False)
        draw_arm(c, cx + 4, sh_y + 1, cx + 6, sh_y + 6, cx + 5, sh_y + 10, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=s["flare"], tail_flare_front=4.5, tail_lift=2.0, lean=s["lean"])

        ex, ey, hx, hy = s["arm"]
        draw_arm(c, cx - 2, sh_y + 1, ex, ey, hx, hy, is_back=False)
        # Heavy Bowie / cyber-knife steel blade in hand
        if s["slash"] == 0:
            c.line(hx, hy, hx + 4, hy - 5, STEEL_1, 1.5)
        elif s["slash"] == 1:
            c.line(hx, hy, hx + 8, hy - 2, STEEL_1, 2.0)
            # Crisp kinetic slash arc
            c.line(48, 22, 57, 28, STEEL_1, 1.6)
            c.line(57, 28, 59, 36, STEEL_1, 1.6)
            c.line(50, 24, 58, 33, OPTIC, 1.0)
        elif s["slash"] == 2:
            c.line(hx, hy, hx + 7, hy + 4, STEEL_1, 2.0)
            c.line(52, 28, 59, 38, STEEL_1, 1.4)
            c.line(59, 38, 52, 46, STEEL_1, 1.4)
            c.line(51, 41, 58, 45, OPTIC, 1.0)

        draw_head(c, cx + s["lean"] * 0.5, 21, hat_tilt=0.6)
        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_shoot() -> List[Canvas]:
    frames: List[Canvas] = []
    # 3-frame RDR2 revolver quick-draw -> fire -> recoil
    specs = [
        {"cx": 34.0, "gun_ang": 18.0, "flash": False, "kick": 0, "flare": -7.5, "ax": (36, 37, 42, 39)},
        {"cx": 35.0, "gun_ang": 0.0,  "flash": True,  "kick": 0, "flare": -11.0, "ax": (41, 32, 47, 32)},
        {"cx": 34.0, "gun_ang": -24.0,"flash": False, "kick": -1,"flare": -9.0,  "ax": (40, 31, 45, 29)},
    ]
    for s in specs:
        c = Canvas()
        cx = s["cx"]
        sh_y = 30.0
        wx, wy = cx, 42.0
        draw_leg(c, wx + 1, wy + 2, 40, 53, 43, 65, is_back=True)
        draw_leg(c, wx - 2, wy + 2, 30, 53, 28, 65, is_back=False)
        draw_arm(c, cx + 4, sh_y + 1, cx + 5, sh_y + 7, cx + 3, sh_y + 11, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=s["flare"], tail_flare_front=4.0, lean=1.0)
        ex, ey, hx, hy = s["ax"]
        draw_arm(c, cx - 2, sh_y + 1, ex, ey, hx, hy, is_back=False)
        draw_revolver(c, hx + 1, hy, s["gun_ang"], flash=s["flash"])
        draw_head(c, cx + 1, 21 + s["kick"], hat_tilt=-0.4 if s["kick"] < 0 else 0.4)
        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_dodge() -> List[Canvas]:
    frames: List[Canvas] = []
    # 4-frame low coat-billow evasive dash
    specs = [
        {"cx": 33.0, "drop": 5, "lean": 5.0, "flare": -15.0},
        {"cx": 37.0, "drop": 9, "lean": 7.5, "flare": -18.0},
        {"cx": 38.0, "drop": 8, "lean": 6.5, "flare": -17.0},
        {"cx": 36.0, "drop": 3, "lean": 3.0, "flare": -10.5},
    ]
    for i, s in enumerate(specs):
        c = Canvas()
        cx = s["cx"]
        d = s["drop"]
        sh_y = 30.0 + d
        wx, wy = cx - 2.0, 41.0 + d * 0.7
        draw_leg(c, wx + 1, wy + 1, cx + 3, 54 + d * 0.4, cx + 7, 65, is_back=True)
        draw_leg(c, wx - 2, wy + 1, cx - 5, 53 + d * 0.4, cx - 10 + i * 2, 65, is_back=False)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=s["flare"], tail_flare_front=2.0, tail_lift=4.0, lean=s["lean"])
        draw_arm(c, cx - 2, sh_y + 1, cx + 4, sh_y + 4, cx + 9, sh_y + 2, is_back=False)
        draw_head(c, cx + 4, 21 + d, hat_tilt=1.2)
        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_parry() -> List[Canvas]:
    frames: List[Canvas] = []
    for i in range(2):
        c = Canvas()
        cx = 35.0
        sh_y = 31.0
        wx, wy = 34.0, 43.0
        draw_leg(c, wx + 2, wy + 2, 41, 53, 44, 65, is_back=True)
        draw_leg(c, wx - 2, wy + 2, 30, 53, 28, 65, is_back=False)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=-8.5 - i * 1.5, tail_flare_front=5.0, lean=-1.0)
        # Raised defensive steel guard / revolver cross-brace
        draw_arm(c, cx - 3, sh_y + 1, 39, 34, 42, 27 - i, is_back=False)
        c.line(41, 29 - i, 46, 20 - i, STEEL_1, 2.0)
        c.set(45, 22 - i, OPTIC)
        draw_head(c, cx, 22, hat_tilt=-0.4)
        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def make_hurt() -> List[Canvas]:
    frames: List[Canvas] = []
    specs = [
        {"cx": 32.0, "lean": -4.0, "flare": 4.0, "tilt": -1.5, "by": 1},
        {"cx": 33.5, "lean": -2.0, "flare": -3.0, "tilt": -0.6, "by": 0},
    ]
    for s in specs:
        c = Canvas()
        cx = s["cx"]
        sh_y = 31.0 + s["by"]
        wx, wy = cx + 1.0, 43.0 + s["by"]
        draw_leg(c, wx + 2, wy + 2, 39, 53, 41, 65, is_back=True)
        draw_leg(c, wx - 2, wy + 2, 29, 53, 27, 65, is_back=False)
        draw_arm(c, cx + 4, sh_y + 1, cx + 8, sh_y + 3, cx + 10, sh_y - 1, is_back=True)
        draw_duster_torso(c, cx, sh_y, wx, wy, tail_flare_back=-5.0, tail_flare_front=s["flare"], lean=s["lean"])
        draw_arm(c, cx - 4, sh_y + 1, cx - 7, sh_y + 5, cx - 8, sh_y + 10, is_back=False)
        draw_head(c, cx - 2, 22 + s["by"], hat_tilt=s["tilt"])
        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        frames.append(c)
    return frames


def build_all() -> Dict[str, int]:
    animations = {
        "idle": make_idle(),
        "run": make_run(),
        "jump": make_jump(),
        "fall": make_fall(),
        "climb": make_climb(),
        "attack": make_attack(),
        "shoot": make_shoot(),
        "dodge": make_dodge(),
        "parry": make_parry(),
        "hurt": make_hurt(),
    }
    counts: Dict[str, int] = {}
    for anim_name, frames in animations.items():
        for idx, canvas in enumerate(frames, start=1):
            out_path = OUT_DIR / anim_name / f"{anim_name}-{idx}.png"
            write_png(out_path, canvas)
        counts[anim_name] = len(frames)
    return counts


if __name__ == "__main__":
    summary = build_all()
    print("Generated Arthur sprites into", OUT_DIR)
    for k, v in summary.items():
        print(f"  {k}: {v} frames")
