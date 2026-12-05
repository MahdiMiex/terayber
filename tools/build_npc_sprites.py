#!/usr/bin/env python3
"""
Procedural 16-bit Pixel-Art NPC Roster Generator for SECTOR ZERO.
Generates 8 genuinely distinct multi-frame horizontal spritesheets in
assets/sprites/npcs/<archetype>_{idle,walk}.png (frame size 71x67,
baseline y=65/66, crisp #050912 1px outline, shaded planes).

Archetypes:
  1. fixer_kael        (tall dark longcoat, upturned collar, cyber-visor, arms-crossed)
  2. vendor_sora       (apron over tech-jacket, hair bun, warm headband, lively gesture)
  3. dr_mara           (white-grey lab coat over scrubs, cyber-optic monocle, datapad)
  4. scavenger_vance   (bulky hooded utility vest, forehead goggles, salvage backpack)
  5. commuter_umbrella (belted raincoat + held angled pixel umbrella in rain)
  6. street_punk       (cropped leather jacket, spiked mohawk, combat boots, earpiece)
  7. armored_guard     (broad tactical armor rig, enclosed riot helmet & visor, stun baton)
  8. cafe_patron       (slouchy beanie, warm scarf, hoodie, steaming coffee cup)
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "npcs"

FW = 71
FH = 67

Color = Tuple[int, int, int, int]
TRANSPARENT: Color = (0, 0, 0, 0)
OUTLINE: Color = (0x05, 0x09, 0x12, 255)


class Canvas:
    def __init__(self, w: int = FW, h: int = FH) -> None:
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
        steps = max(1, int(math.ceil(math.hypot(x1 - x0, y1 - y0) * 2.2)))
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
                    row_off = y * self.w
                    nrow_off = ny * self.w
                    new_px[nrow_off:nrow_off + self.w] = self.px[row_off:row_off + self.w]
            self.px = new_px


def write_spritesheet_png(path: Path, frames: List[Canvas]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet_w = FW * len(frames)
    sheet_h = FH
    raw = bytearray()
    for y in range(sheet_h):
        raw.append(0)
        for frame in frames:
            off = y * FW
            for x in range(FW):
                r, g, b, a = frame.px[off + x]
                raw.extend((r, g, b, a))

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", sheet_w, sheet_h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def walk_leg_poses(phase: int, stride_x: float = 6.0, knee_y: float = 53.0, foot_y: float = 65.0) -> Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float], Tuple[float, float], int]:
    ang = (phase / 6.0) * math.tau
    s = math.sin(ang)
    lift_f = max(0.0, -math.cos(ang)) * 2.6
    lift_b = max(0.0, math.cos(ang)) * 2.6
    cx = 35.0
    fk = (cx + s * stride_x * 0.65, knee_y - lift_f * 0.4)
    ff = (cx + s * stride_x, foot_y - lift_f)
    bk = (cx - s * stride_x * 0.65, knee_y - lift_b * 0.4)
    bf = (cx - s * stride_x, foot_y - lift_b)
    bob = 1 if abs(math.cos(ang)) > 0.65 else 0
    return fk, ff, bk, bf, bob


def draw_basic_leg(
    c: Canvas,
    hip_x: float,
    hip_y: float,
    knee_x: float,
    knee_y: float,
    foot_x: float,
    foot_y: float,
    pants_col: Color,
    boot_col: Color,
    thick: float = 3.2,
    boot_w: float = 2.6,
) -> None:
    c.line(hip_x, hip_y, knee_x, knee_y, pants_col, thick)
    c.line(knee_x, knee_y, foot_x, foot_y - 2, pants_col, thick - 0.3)
    c.line(knee_x, knee_y + 2, foot_x, foot_y - 1, boot_col, thick - 0.2)
    c.rect(foot_x - 1, foot_y - 2, foot_x + boot_w, foot_y, boot_col)


# ---------------------------------------------------------------------------
# 1. FIXER KAEL — Tall dark longcoat, collar up, glowing visor, arms-crossed
# ---------------------------------------------------------------------------
def make_fixer_kael() -> Tuple[List[Canvas], List[Canvas]]:
    coat_hi = (0x3D, 0x49, 0x5C, 255)
    coat_1 = (0x2A, 0x32, 0x40, 255)
    coat_2 = (0x1A, 0x20, 0x2B, 255)
    shirt_1 = (0x4B, 0x56, 0x69, 255)
    pants_1 = (0x1E, 0x24, 0x30, 255)
    pants_2 = (0x13, 0x17, 0x20, 255)
    boot_1 = (0x11, 0x13, 0x1A, 255)
    skin_1 = (0xDB, 0xA0, 0x7A, 255)
    skin_2 = (0xA8, 0x73, 0x54, 255)
    hair_1 = (0x3B, 0x29, 0x25, 255)
    hair_2 = (0x24, 0x17, 0x16, 255)
    visor = (0xFF, 0xA8, 0x3B, 255)
    visor_hi = (0xFF, 0xEB, 0xA8, 255)

    def draw_kael(bob: int, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 24.0 + bob
        wy = 39.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 38, 52, 39, 65, pants_2, boot_1, 3.0)
            draw_basic_leg(c, cx - 2, wy, 32, 52, 31, 65, pants_1, boot_1, 3.2)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], pants_2, boot_1, 3.0)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], pants_1, boot_1, 3.2)

        # Tall sweeping longcoat skirt (reaches y=54)
        flare = -4.0 if leg_pose is None else -7.5
        c.poly([
            (cx - 5, sh_y), (cx + 5, sh_y),
            (cx + 4, wy), (cx + 5, wy + 15),
            (cx + flare, wy + 15), (cx - 5, wy + 1),
        ], coat_1)
        c.poly([
            (cx - 5, sh_y + 1), (cx - 2, sh_y + 1),
            (cx - 2, wy + 14), (cx + flare + 1, wy + 14),
        ], coat_2)
        # Inner shirt & front lapel
        c.rect(cx - 1, sh_y + 1, cx + 3, wy + 1, shirt_1)
        c.line(cx - 5, sh_y, cx + 5, sh_y, coat_hi, 1.5)
        c.line(cx + 2, sh_y + 1, cx + 3, wy + 13, coat_2, 2.0)

        # Upturned high coat collar framing jaw
        c.poly([(cx - 4, sh_y - 3), (cx + 4, sh_y - 3), (cx + 5, sh_y + 2), (cx - 5, sh_y + 2)], coat_2)
        c.line(cx - 4, sh_y - 3, cx + 4, sh_y - 3, coat_hi, 1.0)

        # Arms: cool crossed pose in idle, steady swing in walk
        if leg_pose is None:
            c.line(cx - 4, sh_y + 2, cx - 5, sh_y + 8, coat_1, 3.0)
            c.line(cx - 5, sh_y + 8, cx + 2, sh_y + 9, coat_hi, 2.8)
            c.line(cx + 4, sh_y + 2, cx + 5, sh_y + 7, coat_2, 2.8)
            c.line(cx + 5, sh_y + 7, cx - 2, sh_y + 8, coat_1, 2.5)
            c.rect(cx + 2, sh_y + 8, cx + 3, sh_y + 9, skin_1)
        else:
            c.line(cx + 4, sh_y + 2, cx + 4 - arm_swing * 4, sh_y + 9, coat_2, 2.8)
            c.line(cx - 4, sh_y + 2, cx - 4 + arm_swing * 4, sh_y + 9, coat_1, 3.0)
            c.rect(cx - 4 + arm_swing * 4, sh_y + 9, cx - 3 + arm_swing * 4, sh_y + 10, skin_1)

        # Head + swept hair + glowing amber cyber-visor
        hy = 15.0 + bob
        c.rect(cx - 3, hy + 2, cx + 3, hy + 6, skin_1)
        c.rect(cx - 3, hy + 5, cx + 2, hy + 6, skin_2)
        # Slept dark hair
        c.poly([(cx - 4, hy + 3), (cx - 4, hy - 1), (cx + 2, hy - 2), (cx + 4, hy), (cx + 3, hy + 2)], hair_1)
        c.line(cx - 4, hy + 1, cx - 2, hy + 3, hair_2, 1.4)
        # Cyber-visor bar across eyes
        c.rect(cx - 1, hy + 2, cx + 4, hy + 3, visor)
        c.set(cx + 2, hy + 2, visor_hi)
        c.set(cx + 3, hy + 2, visor_hi)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_kael([0, 0, 1, 0][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=5.0, knee_y=52.0)
        walk.append(draw_kael(lp[4], lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 2. VENDOR SORA — Apron over tech-jacket, hair bun, warm headband, gesture
# ---------------------------------------------------------------------------
def make_vendor_sora() -> Tuple[List[Canvas], List[Canvas]]:
    skin_1 = (0xF2, 0xB8, 0x94, 255)
    skin_2 = (0xBA, 0x7E, 0x62, 255)
    hair_1 = (0x3D, 0x22, 0x4A, 255)
    hair_2 = (0x24, 0x12, 0x2E, 255)
    band_1 = (0xEB, 0x6E, 0x38, 255)
    band_2 = (0xA8, 0x3D, 0x18, 255)
    jkt_1 = (0x2C, 0x78, 0x82, 255)
    jkt_2 = (0x1B, 0x4D, 0x54, 255)
    apron_1 = (0xDE, 0xD6, 0xC6, 255)
    apron_2 = (0xA8, 0x9C, 0x8A, 255)
    pants_1 = (0x27, 0x29, 0x38, 255)
    pants_2 = (0x18, 0x19, 0x24, 255)
    boot_1 = (0x2B, 0x1F, 0x26, 255)
    ladle = (0xA6, 0xB5, 0xC9, 255)

    def draw_sora(bob: int, gesture: float, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 29.0 + bob
        wy = 41.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 38, 53, 39, 65, pants_2, boot_1, 2.8, 2.2)
            draw_basic_leg(c, cx - 2, wy, 32, 53, 31, 65, pants_1, boot_1, 2.8, 2.2)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], pants_2, boot_1, 2.8, 2.2)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], pants_1, boot_1, 2.8, 2.2)

        # Cropped teal tech-jacket torso
        c.poly([(cx - 4, sh_y), (cx + 4, sh_y), (cx + 3, wy + 1), (cx - 3, wy + 1)], jkt_1)
        c.line(cx - 4, sh_y + 1, cx - 2, wy, jkt_2, 1.4)

        # Back arm
        if leg_pose is None:
            c.line(cx + 4, sh_y + 1, cx + 6, sh_y + 6, jkt_2, 2.4)
            c.line(cx + 6, sh_y + 6, cx + 7, sh_y + 4 - gesture * 2, skin_2, 2.0)
        else:
            c.line(cx + 4, sh_y + 1, cx + 4 - arm_swing * 4, sh_y + 8, jkt_2, 2.4)

        # Crisp cream apron bib & lower skirt + waist sash
        c.rect(cx - 2, sh_y + 2, cx + 2, wy, apron_1)
        c.poly([(cx - 3, wy), (cx + 3, wy), (cx + 4, wy + 11), (cx - 4, wy + 11)], apron_1)
        c.rect(cx - 3, wy + 5, cx + 2, wy + 9, apron_2)  # apron pocket
        c.line(cx - 4, wy, cx + 4, wy, band_1, 1.6)  # warm sash tie

        # Front arm (lively cooking/gesturing motion in idle)
        if leg_pose is None:
            hx = cx - 5 + gesture * 2
            hy = sh_y + 7 - gesture * 3
            c.line(cx - 4, sh_y + 1, cx - 6, sh_y + 6, jkt_1, 2.6)
            c.line(cx - 6, sh_y + 6, hx, hy, skin_1, 2.0)
            c.line(hx, hy, hx + 4, hy - 3, ladle, 1.2)
        else:
            c.line(cx - 4, sh_y + 1, cx - 4 + arm_swing * 4, sh_y + 8, jkt_1, 2.5)
            c.set(cx - 4 + arm_swing * 4, sh_y + 9, skin_1)

        # Head + high top bun + warm terracotta headband with trailing tails
        hy = 21.0 + bob
        c.rect(cx - 3, hy + 1, cx + 3, hy + 6, skin_1)
        c.rect(cx - 3, hy + 5, cx + 2, hy + 6, skin_2)
        c.set(cx + 2, hy + 3, hair_2)  # eye
        # Hair & high top bun
        c.rect(cx - 4, hy - 1, cx + 3, hy + 1, hair_1)
        c.rect(cx - 4, hy + 1, cx - 2, hy + 5, hair_2)
        c.rect(cx - 3, hy - 5, cx + 0, hy - 2, hair_1)  # top bun!
        c.set(cx - 2, hy - 5, hair_2)
        # Warm headband & fluttering tails behind head
        c.line(cx - 4, hy, cx + 3, hy, band_1, 1.4)
        c.line(cx - 4, hy, cx - 7, hy + 3 + gesture, band_2, 1.2)
        c.line(cx - 4, hy + 1, cx - 6, hy + 5 + gesture, band_1, 1.0)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_sora([0, 0, 1, 0][i], [0.0, 0.8, 1.2, 0.4][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=5.0)
        walk.append(draw_sora(lp[4], 0.0, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 3. DR. MARA — Crisp white-grey lab coat over dark scrubs, optic eyepiece, datapad
# ---------------------------------------------------------------------------
def make_dr_mara() -> Tuple[List[Canvas], List[Canvas]]:
    coat_1 = (0xD2, 0xDB, 0xE6, 255)
    coat_2 = (0x92, 0xA0, 0xB0, 255)
    scrub_1 = (0x1D, 0x45, 0x4E, 255)
    scrub_2 = (0x12, 0x2B, 0x33, 255)
    skin_1 = (0xEA, 0xAF, 0x8A, 255)
    skin_2 = (0xB0, 0x76, 0x5A, 255)
    hair_1 = (0x25, 0x2E, 0x40, 255)
    optic = (0x43, 0xF0, 0xB8, 255)
    optic_hi = (0xCF, 0xFF, 0xF0, 255)
    boot_1 = (0x1A, 0x21, 0x2B, 255)
    pad_frame = (0x2E, 0x39, 0x47, 255)

    def draw_mara(bob: int, pulse: int, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 27.0 + bob
        wy = 40.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 38, 53, 39, 65, scrub_2, boot_1, 2.8, 2.3)
            draw_basic_leg(c, cx - 2, wy, 32, 53, 31, 65, scrub_1, boot_1, 2.8, 2.3)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], scrub_2, boot_1, 2.8, 2.3)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], scrub_1, boot_1, 2.8, 2.3)

        # Dark teal scrubs underneath + open white-grey medical lab coat down to knees
        c.rect(cx - 2, sh_y + 1, cx + 2, wy + 2, scrub_1)
        c.poly([(cx - 5, sh_y), (cx - 1, sh_y + 1), (cx - 1, wy + 13), (cx - 5, wy + 13)], coat_1)
        c.poly([(cx + 1, sh_y + 1), (cx + 5, sh_y), (cx + 5, wy + 13), (cx + 2, wy + 13)], coat_1)
        c.line(cx - 4, sh_y + 2, cx - 3, wy + 12, coat_2, 1.2)
        c.line(cx + 3, sh_y + 2, cx + 4, wy + 12, coat_2, 1.2)
        # Pocket & cyan pen highlight
        c.set(cx - 3, sh_y + 6, optic)

        # Arms + glowing medical datapad
        if leg_pose is None:
            c.line(cx + 4, sh_y + 1, cx + 6, sh_y + 6, coat_2, 2.4)
            c.line(cx + 6, sh_y + 6, cx + 3, sh_y + 8, skin_2, 1.8)
            c.line(cx - 4, sh_y + 1, cx - 4, sh_y + 7, coat_1, 2.6)
            c.line(cx - 4, sh_y + 7, cx + 2, sh_y + 7, coat_1, 2.2)
            # Datapad held in front
            c.rect(cx + 2, sh_y + 4, cx + 6, sh_y + 8, pad_frame)
            c.rect(cx + 3, sh_y + 5, cx + 5, sh_y + 7, optic_hi if pulse else optic)
        else:
            c.line(cx + 4, sh_y + 1, cx + 4 - arm_swing * 4, sh_y + 9, coat_2, 2.5)
            c.line(cx - 4, sh_y + 1, cx - 4 + arm_swing * 4, sh_y + 9, coat_1, 2.6)
            c.rect(cx - 4 + arm_swing * 4, sh_y + 9, cx - 2 + arm_swing * 4, sh_y + 11, pad_frame)

        # Head + bob hair + cyan cyber-optic eyepiece
        hy = 19.0 + bob
        c.rect(cx - 3, hy + 1, cx + 3, hy + 6, skin_1)
        c.rect(cx - 3, hy + 5, cx + 2, hy + 6, skin_2)
        c.poly([(cx - 4, hy + 5), (cx - 4, hy - 1), (cx + 3, hy - 1), (cx + 3, hy + 2), (cx - 2, hy + 2)], hair_1)
        # Cyber-optic monocle on right eye + glowing cyan dot
        c.rect(cx + 1, hy + 2, cx + 3, hy + 3, pad_frame)
        c.set(cx + 2, hy + 2, optic_hi if pulse else optic)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_mara([0, 0, 1, 0][i], i % 2, None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=4.8)
        walk.append(draw_mara(lp[4], p % 2, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 4. SCAVENGER VANCE — Bulky hooded utility vest, goggles on forehead, backpack
# ---------------------------------------------------------------------------
def make_scavenger_vance() -> Tuple[List[Canvas], List[Canvas]]:
    vest_1 = (0x73, 0x57, 0x38, 255)
    vest_2 = (0x4A, 0x35, 0x20, 255)
    pack_1 = (0x54, 0x43, 0x2F, 255)
    pack_2 = (0x36, 0x29, 0x1B, 255)
    shirt_1 = (0x4D, 0x59, 0x63, 255)
    hood_1 = (0x3D, 0x45, 0x52, 255)
    hood_2 = (0x26, 0x2C, 0x36, 255)
    goggle_frame = (0xA8, 0x6D, 0x28, 255)
    goggle_lens = (0xFF, 0xD1, 0x66, 255)
    skin_1 = (0xD9, 0x9C, 0x76, 255)
    beard = (0x6B, 0x61, 0x5A, 255)
    pants_1 = (0x30, 0x38, 0x33, 255)
    pants_2 = (0x1D, 0x24, 0x20, 255)
    boot_1 = (0x2E, 0x1E, 0x16, 255)
    steel = (0x8A, 0x98, 0xA8, 255)

    def draw_vance(bob: int, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 36.0
        sh_y = 28.0 + bob
        wy = 41.0 + bob

        # Large bulky salvage backpack + antenna sticking behind shoulders!
        c.rect(cx - 10, sh_y - 1, cx - 4, wy + 2, pack_1)
        c.rect(cx - 10, sh_y + 4, cx - 5, wy + 1, pack_2)
        c.line(cx - 8, sh_y - 1, cx - 8, sh_y - 9, steel, 1.2)
        c.set(cx - 8, sh_y - 9, goggle_lens)

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 39, 53, 41, 65, pants_2, boot_1, 3.4, 2.8)
            draw_basic_leg(c, cx - 2, wy, 33, 53, 31, 65, pants_1, boot_1, 3.6, 2.8)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], pants_2, boot_1, 3.4, 2.8)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], pants_1, boot_1, 3.6, 2.8)

        # Stocky wide-torso padded utility vest over sweater
        c.rect(cx - 5, sh_y, cx + 5, wy + 2, vest_1)
        c.rect(cx - 4, sh_y + 4, cx - 1, wy, vest_2)
        c.rect(cx + 1, sh_y + 5, cx + 4, wy, vest_2)
        c.line(cx - 5, wy + 1, cx + 5, wy + 1, pack_2, 1.6)  # utility belt

        # Rugged sleeves & gloved hands
        if leg_pose is None:
            c.line(cx + 5, sh_y + 1, cx + 7, sh_y + 8, shirt_1, 2.8)
            c.line(cx - 5, sh_y + 1, cx - 7, sh_y + 8, shirt_1, 3.0)
            c.rect(cx - 7, sh_y + 8, cx - 5, sh_y + 10, boot_1)
        else:
            c.line(cx + 5, sh_y + 1, cx + 5 - arm_swing * 4, sh_y + 9, shirt_1, 2.8)
            c.line(cx - 5, sh_y + 1, cx - 5 + arm_swing * 4, sh_y + 9, shirt_1, 3.0)

        # Slightly hunched forward head + pulled-up hood + forehead goggles + rugged beard
        hx = cx + 1
        hy = 20.0 + bob
        c.poly([(hx - 5, hy - 2), (hx + 3, hy - 2), (hx + 4, hy + 6), (hx - 5, hy + 7)], hood_1)
        c.rect(hx - 4, hy, hx - 2, hy + 6, hood_2)
        c.rect(hx - 2, hy + 1, hx + 3, hy + 5, skin_1)
        c.rect(hx - 1, hy + 5, hx + 4, hy + 7, beard)
        # Welding goggles strapped to forehead
        c.rect(hx - 3, hy - 1, hx + 4, hy + 1, goggle_frame)
        c.rect(hx, hy - 1, hx + 3, hy, goggle_lens)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_vance([0, 1, 1, 0][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=4.6)
        walk.append(draw_vance(lp[4], lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 5. COMMUTER UMBRELLA — Belted raincoat + held angled pixel umbrella in rain
# ---------------------------------------------------------------------------
def make_commuter_umbrella() -> Tuple[List[Canvas], List[Canvas]]:
    coat_1 = (0x40, 0x54, 0x6E, 255)
    coat_2 = (0x28, 0x35, 0x47, 255)
    scarf = (0x9C, 0x64, 0x3B, 255)
    pants_1 = (0x1B, 0x20, 0x2B, 255)
    boot_1 = (0x13, 0x16, 0x1F, 255)
    skin_1 = (0xEA, 0xB2, 0x8F, 255)
    hair_1 = (0x2A, 0x21, 0x26, 255)
    canopy_hi = (0x72, 0xB5, 0xCC, 255)
    canopy_1 = (0x3D, 0x73, 0x8A, 255)
    canopy_2 = (0x23, 0x46, 0x57, 255)
    shaft = (0x7D, 0x8B, 0x9C, 255)

    def draw_commuter(bob: int, umb_tilt: float, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 28.0 + bob
        wy = 41.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 38, 53, 39, 65, pants_1, boot_1, 2.8, 2.2)
            draw_basic_leg(c, cx - 2, wy, 32, 53, 31, 65, pants_1, boot_1, 2.8, 2.2)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], pants_1, boot_1, 2.8, 2.2)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], pants_1, boot_1, 2.8, 2.2)

        # Belted waterproof trench raincoat
        c.poly([(cx - 4, sh_y), (cx + 4, sh_y), (cx + 5, wy + 11), (cx - 5, wy + 11)], coat_1)
        c.poly([(cx - 5, sh_y + 1), (cx - 2, sh_y + 1), (cx - 2, wy + 11), (cx - 5, wy + 11)], coat_2)
        c.line(cx - 4, wy, cx + 4, wy, coat_2, 1.6)  # belt
        c.rect(cx - 3, sh_y - 1, cx + 3, sh_y + 2, scarf)

        # Back arm swings naturally
        c.line(cx - 4, sh_y + 1, cx - 5 + arm_swing * 3, sh_y + 9, coat_2, 2.4)

        # Head
        hy = 20.0 + bob
        c.rect(cx - 3, hy + 1, cx + 3, hy + 6, skin_1)
        c.rect(cx - 4, hy - 1, cx + 3, hy + 2, hair_1)
        c.rect(cx - 4, hy + 1, cx - 2, hy + 4, hair_1)

        # Front hand raised holding curved umbrella shaft!
        hand_x = cx + 5
        hand_y = sh_y + 4
        c.line(cx + 3, sh_y + 1, hand_x, hand_y, coat_1, 2.5)
        c.set(hand_x, hand_y, skin_1)

        # Continuous vertical umbrella shaft up to dome
        top_x = hand_x - 3 + umb_tilt
        top_y = 9.0 + bob
        c.line(hand_x, hand_y + 2, top_x, top_y - 2, shaft, 1.2)
        c.set(hand_x, hand_y + 2, coat_2)  # J-handle

        # Wide pixel umbrella canopy (23px span, continuous shading)
        dome_h = 8
        for dy in range(dome_h):
            py = int(round(top_y + dy))
            span = int(round(12.0 * math.sqrt((dy + 0.8) / float(dome_h))))
            for dx in range(-span, span + 1):
                px = int(round(top_x + dx))
                if dy <= 2 and dx < 1:
                    col = canopy_hi
                elif dx > 3 or dy == dome_h - 1 or abs(dx) in (4, 9):
                    col = canopy_2
                else:
                    col = canopy_1
                c.set(px, py, col)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_commuter([0, 0, 1, 0][i], [0.0, 0.5, 0.5, 0.0][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=5.2)
        walk.append(draw_commuter(lp[4], math.sin(p / 6.0 * math.tau) * 0.6, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 6. STREET PUNK — Cropped leather jacket, tall mohawk, boots, glowing earpiece
# ---------------------------------------------------------------------------
def make_street_punk() -> Tuple[List[Canvas], List[Canvas]]:
    leather_1 = (0x2D, 0x24, 0x33, 255)
    leather_2 = (0x18, 0x13, 0x1C, 255)
    tee = (0x7D, 0x29, 0x3C, 255)
    mohawk_1 = (0xE8, 0x38, 0x6A, 255)
    mohawk_2 = (0x9C, 0x1A, 0x3E, 255)
    earpiece = (0x4E, 0xF2, 0xFF, 255)
    jeans_1 = (0x2B, 0x41, 0x5E, 255)
    jeans_2 = (0x1B, 0x2A, 0x3D, 255)
    boot_1 = (0x15, 0x16, 0x1E, 255)
    metal = (0xB0, 0xBE, 0xCF, 255)
    skin_1 = (0xEE, 0xB0, 0x88, 255)

    def draw_punk(bob: int, lean: float, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0 + lean
        sh_y = 28.0 + bob
        wy = 40.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 39, 53, 41, 65, jeans_2, boot_1, 2.8, 2.6)
            draw_basic_leg(c, cx - 2, wy, 32, 53, 30, 65, jeans_1, boot_1, 2.9, 2.6)
            # Silver boot buckles
            c.set(40, 61, metal)
            c.set(31, 61, metal)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], jeans_2, boot_1, 2.8, 2.6)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], jeans_1, boot_1, 2.9, 2.6)

        # Cropped leather jacket ending neatly at waist (shows belt & dark burgundy tee)
        c.rect(cx - 2, sh_y + 1, cx + 2, wy, tee)
        c.poly([(cx - 5, sh_y), (cx - 1, sh_y + 1), (cx - 1, wy - 1), (cx - 4, wy - 1)], leather_1)
        c.poly([(cx + 1, sh_y + 1), (cx + 5, sh_y), (cx + 4, wy - 1), (cx + 1, wy - 1)], leather_2)
        c.set(cx - 4, sh_y, metal)  # shoulder stud
        c.set(cx + 4, sh_y, metal)
        c.line(cx + 2, sh_y + 2, cx + 2, wy - 2, metal, 1.0)  # asymmetric zipper

        # Swagger arms
        if leg_pose is None:
            c.line(cx + 4, sh_y + 1, cx + 6, sh_y + 6, leather_2, 2.4)
            c.line(cx - 4, sh_y + 1, cx - 6, sh_y + 6, leather_1, 2.5)
            c.line(cx - 6, sh_y + 6, cx - 3, wy, leather_1, 2.2)  # hand tucked in pocket
        else:
            c.line(cx + 4, sh_y + 1, cx + 4 - arm_swing * 5, sh_y + 8, leather_2, 2.4)
            c.line(cx - 4, sh_y + 1, cx - 4 + arm_swing * 5, sh_y + 8, leather_1, 2.5)
            c.set(cx - 4 + arm_swing * 5, sh_y + 9, skin_1)

        # Head + tall spiked magenta mohawk + glowing cyan earpiece
        hy = 20.0 + bob
        c.rect(cx - 3, hy + 1, cx + 3, hy + 6, skin_1)
        c.rect(cx - 3, hy + 1, cx + 2, hy + 2, leather_2)  # shaved sides
        # Spiked mohawk crest
        c.poly([(cx - 3, hy + 1), (cx - 4, hy - 5), (cx - 1, hy - 3), (cx + 0, hy - 7), (cx + 2, hy - 3), (cx + 4, hy - 5), (cx + 2, hy + 1)], mohawk_1)
        c.line(cx - 2, hy, cx + 1, hy - 4, mohawk_2, 1.2)
        c.set(cx - 2, hy + 3, earpiece)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_punk([0, 1, 0, 0][i], [0.0, 0.5, 0.0, -0.5][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=5.6)
        walk.append(draw_punk(lp[4], 0.8, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 7. ARMORED GUARD — Bulky tactical vest, enclosed helmet & visor, heavy stance
# ---------------------------------------------------------------------------
def make_armored_guard() -> Tuple[List[Canvas], List[Canvas]]:
    armor_hi = (0x54, 0x62, 0x75, 255)
    armor_1 = (0x3A, 0x44, 0x54, 255)
    armor_2 = (0x21, 0x27, 0x33, 255)
    hazard = (0xE0, 0x98, 0x2E, 255)
    visor_1 = (0xFF, 0x5A, 0x2E, 255)
    visor_hi = (0xFF, 0xCF, 0x78, 255)
    pants_1 = (0x25, 0x2B, 0x36, 255)
    pants_2 = (0x16, 0x1A, 0x22, 255)
    boot_1 = (0x11, 0x13, 0x1A, 255)
    baton = (0x7D, 0x8F, 0xA6, 255)

    def draw_guard(bob: int, pulse: int, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 24.0 + bob
        wy = 39.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 3, wy, 40, 52, 41, 65, pants_2, boot_1, 3.8, 3.0)
            draw_basic_leg(c, cx - 3, wy, 30, 52, 29, 65, pants_1, boot_1, 3.8, 3.0)
            # Knee pads
            c.rect(29, 51, 31, 53, armor_hi)
            c.rect(39, 51, 41, 53, armor_1)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx + 1, wy, bk[0], bk[1], bf[0], bf[1], pants_2, boot_1, 3.8, 3.0)
            draw_basic_leg(c, cx - 1, wy, fk[0], fk[1], ff[0], ff[1], pants_1, boot_1, 3.8, 3.0)

        # Heavy wide-shouldered tactical chest rig & shoulder pauldrons
        c.poly([(cx - 7, sh_y), (cx + 7, sh_y), (cx + 5, wy + 2), (cx - 5, wy + 2)], armor_1)
        c.rect(cx - 5, sh_y + 2, cx + 5, wy - 2, armor_2)
        c.rect(cx - 4, sh_y + 3, cx + 4, wy - 5, armor_hi)  # chest ballistic plate
        c.line(cx - 7, sh_y + 1, cx - 5, sh_y + 3, hazard, 1.4)  # shoulder hazard trim
        c.line(cx + 5, sh_y + 3, cx + 7, sh_y + 1, hazard, 1.4)
        c.rect(cx - 5, wy - 1, cx + 5, wy + 2, armor_2)  # heavy tactical belt

        # Thick armored arms + stun baton
        if leg_pose is None:
            c.line(cx + 6, sh_y + 1, cx + 8, sh_y + 9, armor_2, 3.4)
            c.line(cx - 6, sh_y + 1, cx - 8, sh_y + 8, armor_1, 3.6)
            c.line(cx - 8, sh_y + 8, cx - 5, sh_y + 13, armor_hi, 3.0)
            # Upright tactical stun-baton in hand
            c.line(cx - 5, sh_y + 13, cx - 2, sh_y + 2, baton, 1.6)
            c.set(cx - 2, sh_y + 2, visor_hi)
        else:
            c.line(cx + 6, sh_y + 1, cx + 6 - arm_swing * 4, sh_y + 10, armor_2, 3.4)
            c.line(cx - 6, sh_y + 1, cx - 6 + arm_swing * 4, sh_y + 10, armor_1, 3.6)
            c.line(cx - 6 + arm_swing * 4, sh_y + 10, cx - 3 + arm_swing * 4, sh_y + 4, baton, 1.5)

        # Enclosed bulky tactical riot helmet + glowing T-visor slit
        hy = 14.0 + bob
        c.poly([(cx - 4, hy + 8), (cx - 5, hy + 2), (cx - 3, hy - 1), (cx + 3, hy - 1), (cx + 5, hy + 2), (cx + 4, hy + 8)], armor_1)
        c.rect(cx - 4, hy, cx + 2, hy + 2, armor_hi)  # dome highlight
        c.rect(cx - 3, hy + 4, cx + 4, hy + 7, armor_2)  # chin guard
        c.rect(cx - 1, hy + 3, cx + 4, hy + 4, visor_1)  # glowing visor slit
        if pulse:
            c.set(cx + 2, hy + 3, visor_hi)

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_guard([0, 0, 1, 0][i], i % 2, None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=4.5, knee_y=52.0)
        walk.append(draw_guard(lp[4], p % 2, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


# ---------------------------------------------------------------------------
# 8. CAFE PATRON — Slouchy beanie, warm scarf, casual hoodie, coffee cup
# ---------------------------------------------------------------------------
def make_cafe_patron() -> Tuple[List[Canvas], List[Canvas]]:
    beanie_1 = (0xC9, 0x80, 0x34, 255)
    beanie_2 = (0x82, 0x4D, 0x1A, 255)
    scarf_1 = (0xBF, 0x4B, 0x3B, 255)
    scarf_2 = (0x7D, 0x2A, 0x20, 255)
    hoodie_1 = (0x4B, 0x61, 0x57, 255)
    hoodie_2 = (0x2E, 0x3D, 0x36, 255)
    pants_1 = (0x2A, 0x30, 0x3D, 255)
    pants_2 = (0x1B, 0x1F, 0x29, 255)
    shoe_1 = (0x4D, 0x55, 0x63, 255)
    skin_1 = (0xEC, 0xB4, 0x91, 255)
    cup = (0xE6, 0xDF, 0xD3, 255)
    steam = (0xD8, 0xE6, 0xF0, 200)

    def draw_patron(bob: int, sip: int, leg_pose: Tuple | None, arm_swing: float) -> Canvas:
        c = Canvas()
        cx = 35.0
        sh_y = 30.0 + bob
        wy = 42.0 + bob

        if leg_pose is None:
            draw_basic_leg(c, cx + 2, wy, 38, 54, 39, 65, pants_2, shoe_1, 3.0, 2.3)
            draw_basic_leg(c, cx - 2, wy, 32, 54, 31, 65, pants_1, shoe_1, 3.0, 2.3)
        else:
            fk, ff, bk, bf, _ = leg_pose
            draw_basic_leg(c, cx, wy, bk[0], bk[1], bf[0], bf[1], pants_2, shoe_1, 3.0, 2.3)
            draw_basic_leg(c, cx, wy, fk[0], fk[1], ff[0], ff[1], pants_1, shoe_1, 3.0, 2.3)

        # Relaxed oversized casual hoodie
        c.poly([(cx - 5, sh_y), (cx + 5, sh_y), (cx + 4, wy + 3), (cx - 4, wy + 3)], hoodie_1)
        c.rect(cx - 4, wy - 2, cx + 3, wy + 2, hoodie_2)  # kangaroo pocket
        # Cozy thick terracotta scarf wrapped at collar
        c.rect(cx - 4, sh_y - 2, cx + 4, sh_y + 2, scarf_1)
        c.rect(cx + 1, sh_y + 1, cx + 3, sh_y + 6, scarf_2)  # hanging scarf tail

        # Arms & steaming coffee cup
        if leg_pose is None:
            cup_y = sh_y + 4 - sip * 2
            c.line(cx + 4, sh_y + 1, cx + 6, sh_y + 5, hoodie_2, 2.6)
            c.line(cx - 4, sh_y + 1, cx - 4, sh_y + 6, hoodie_1, 2.8)
            c.line(cx - 4, sh_y + 6, cx + 3, cup_y + 1, hoodie_1, 2.4)
            c.rect(cx + 3, cup_y - 1, cx + 5, cup_y + 2, cup)
            # Tiny pixel steam wisp rising above coffee cup
            c.set(cx + 4, cup_y - 3 - sip, steam)
            c.set(cx + 5, cup_y - 5 - sip, steam)
        else:
            c.line(cx + 4, sh_y + 1, cx + 4 - arm_swing * 4, sh_y + 8, hoodie_2, 2.6)
            c.line(cx - 4, sh_y + 1, cx - 4 + arm_swing * 4, sh_y + 8, hoodie_1, 2.8)
            c.rect(cx - 4 + arm_swing * 4, sh_y + 7, cx - 2 + arm_swing * 4, sh_y + 9, cup)

        # Head + slouchy mustard knit beanie
        hy = 22.0 + bob
        c.rect(cx - 3, hy + 1, cx + 3, hy + 6, skin_1)
        c.poly([(cx - 4, hy + 1), (cx - 5, hy - 3), (cx + 1, hy - 4), (cx + 4, hy - 1), (cx + 3, hy + 1)], beanie_1)
        c.line(cx - 4, hy + 1, cx + 3, hy + 1, beanie_2, 1.4)  # ribbed cuff

        c.apply_outline()
        c.clamp_feet_to_baseline(65)
        return c

    idle = [draw_patron([0, 0, 1, 0][i], [0, 1, 2, 1][i], None, 0.0) for i in range(4)]
    walk = []
    for p in range(6):
        lp = walk_leg_poses(p, stride_x=4.8, knee_y=54.0)
        walk.append(draw_patron(lp[4], 0, lp, math.sin(p / 6.0 * math.tau)))
    return idle, walk


def build_all() -> dict[str, tuple[int, int]]:
    builders = {
        "fixer_kael": make_fixer_kael,
        "vendor_sora": make_vendor_sora,
        "dr_mara": make_dr_mara,
        "scavenger_vance": make_scavenger_vance,
        "commuter_umbrella": make_commuter_umbrella,
        "street_punk": make_street_punk,
        "armored_guard": make_armored_guard,
        "cafe_patron": make_cafe_patron,
    }
    summary: dict[str, tuple[int, int]] = {}
    for name, fn in builders.items():
        idle_frames, walk_frames = fn()
        write_spritesheet_png(OUT_DIR / f"{name}_idle.png", idle_frames)
        write_spritesheet_png(OUT_DIR / f"{name}_walk.png", walk_frames)
        summary[name] = (len(idle_frames), len(walk_frames))
    return summary


if __name__ == "__main__":
    res = build_all()
    print(f"Generated {len(res)} distinct NPC spritesheets into {OUT_DIR}")
    for arch, (ni, nw) in res.items():
        print(f"  {arch:20s} idle={ni} frames ({ni * FW}x{FH}), walk={nw} frames ({nw * FW}x{FH})")
