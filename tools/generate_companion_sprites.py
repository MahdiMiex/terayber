#!/usr/bin/env python3
"""
Phase 11B Asset Generator — Recruitable Combat Companion ("KAIRO").
Deterministically generates crisp, high-detail pixel-art spritesheets matching
Player3D's exact pixel density (71x67 humanoids, feet baseline y=65, 1px #050912
outlines, ZERO solid-cream hurt blobs).

Character Design — KAIRO (Rogue Street-Ronin / Ex-Syndicate Courier):
  - Weathered dark slate poncho-coat with layered shoulder mantle & bronze clasp
  - Glowing amber scarf trailing dynamically behind neck & shoulders
  - Sleek cyber-visor with amber optical slit under windswept dark slate-indigo hair
  - Tactical charcoal shinobi trousers, shin wraps & reinforced runner boots
  - Short plasma tanto blade with glowing amber-gold thermal edge

Outputs -> assets/sprites/companion/:
  - kairo_idle.png            (6 frames, 71x67)
  - kairo_run.png             (8 frames, 71x67)
  - kairo_attack_1.png        (5 frames, 71x67)
  - kairo_attack_2.png        (5 frames, 71x67)
  - kairo_assist_dash.png     (5 frames, 71x67)
  - kairo_guard.png           (4 frames, 71x67)
  - kairo_hurt.png            (3 frames, 71x67)
  - kairo_downed_recover.png  (6 frames, 71x67)
  - kairo_portrait.png        (32x32 crisp pixel portrait for HUD Chip & DialogueUI)

Uses Python stdlib only (zlib + struct + math).
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "companion"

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

    def line(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, thickness: float = 1.0, alpha_blend: bool = False) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(math.ceil(dist * 2.4)))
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
                            if src[ny * self.w + nx][3] >= 180:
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


# Shared Kairo Palette (harmonized across Sector 04, District 07, Spire & Cloudhaven)
PONCHO_DK = hex_col("#1f2733")
PONCHO_MID = hex_col("#334052")
PONCHO_HI = hex_col("#4b5d73")
PONCHO_TRIM = hex_col("#6c7c8f")
COAT_LINING = hex_col("#272c38")

SCARF_DK = hex_col("#a85c14")
SCARF_MID = hex_col("#e89424")
SCARF_HI = hex_col("#ffbe48")
SCARF_GLOW = hex_col("#ffe8a3")

PANTS_DK = hex_col("#181d26")
PANTS_MID = hex_col("#262f3d")
WRAP_COL = hex_col("#434e5e")
BOOT_DK = hex_col("#141820")
BOOT_HI = hex_col("#2e3745")

SKIN_MID = hex_col("#d9a98b")
SKIN_SHD = hex_col("#a87b61")
HAIR_DK = hex_col("#1a202e")
HAIR_MID = hex_col("#2d384f")
HAIR_HI = hex_col("#4d5f80")

VISOR_FRAME = hex_col("#202836")
VISOR_AMBER = hex_col("#ffae2b")
VISOR_HOT = hex_col("#fff2bd")

HILT_DK = hex_col("#252d38")
HILT_WRAP = hex_col("#b86b24")
BLADE_STEEL = hex_col("#9bb0c4")
BLADE_AMBER = hex_col("#ffb233")
BLADE_HOT = hex_col("#fff4c7")
ARC_AMBER = hex_col("#ffae2e", 210)
ARC_HOT = hex_col("#fff0b5", 235)
SPARK_CYAN = hex_col("#6ef2ff")


def _draw_tanto(c: Canvas, hx: float, hy: float, tx: float, ty: float, hot: bool = True) -> None:
    """Draw Kairo's short plasma tanto blade from hilt (hx,hy) to tip (tx,ty)."""
    dx = tx - hx
    dy = ty - hy
    length = max(1.0, math.hypot(dx, dy))
    ux, uy = dx / length, dy / length
    px, py = -uy, ux

    # Wrapped tanto grip behind hilt
    c.line(hx - ux * 3.5, hy - uy * 3.5, hx, hy, HILT_DK, 2.0)
    c.set(hx - ux * 1.8, hy - uy * 1.8, HILT_WRAP)
    # Tsuba guard
    c.line(hx - px * 2.2, hy - py * 2.2, hx + px * 2.2, hy + py * 2.2, PONCHO_TRIM, 1.4)
    # Spine of blade
    c.line(hx + ux * 1.0, hy + uy * 1.0, tx, ty, BLADE_STEEL, 1.8)
    # Glowing amber thermal edge along leading side
    edge_col = BLADE_HOT if hot else BLADE_AMBER
    c.line(hx + ux * 1.4 + px * 1.0, hy + uy * 1.4 + py * 1.0, tx + px * 0.4, ty + py * 0.4, BLADE_AMBER, 1.3)
    c.line(hx + ux * 3.0 + px * 1.2, hy + uy * 3.0 + py * 1.2, tx, ty, edge_col, 1.0)


def _draw_head(c: Canvas, hx: float, hy: float, visor_bright: bool = True, look_down: bool = False) -> None:
    """Draw Kairo's windswept dark slate-indigo hair, lower jaw/face & glowing amber cyber-visor."""
    # Back hair silhouette & spikes
    c.ellipse(hx - 1.0, hy - 2.0, 6.2, 5.8, HAIR_DK)
    c.poly([
        (hx - 7.5, hy - 3.5),
        (hx - 4.0, hy - 7.5),
        (hx + 3.0, hy - 7.2),
        (hx + 6.0, hy - 3.0),
        (hx - 4.5, hy + 1.0),
    ], HAIR_MID)
    # Swept hair strands
    c.line(hx - 7.0, hy - 2.0, hx - 3.5, hy - 5.2, HAIR_HI, 1.2)
    c.line(hx - 3.0, hy - 6.5, hx + 2.5, hy - 5.5, HAIR_HI, 1.2)
    c.line(hx + 2.0, hy - 6.0, hx + 5.5, hy - 3.2, HAIR_MID, 1.2)

    # Jaw / face below visor
    c.ellipse(hx + 1.0, hy + 1.8, 4.4, 3.8, SKIN_MID)
    c.rect(hx - 2.0, hy + 2.5, hx + 1.0, hy + 4.8, SKIN_SHD)

    # Cyber-visor band wrapping brow & eyes
    vy = hy + (0.6 if look_down else -0.6)
    c.rect(hx - 3.2, vy - 1.8, hx + 5.6, vy + 1.5, VISOR_FRAME)
    # Glowing amber optical slit
    vcol = VISOR_HOT if visor_bright else VISOR_AMBER
    c.rect(hx - 0.5, vy - 0.8, hx + 5.2, vy + 0.6, VISOR_AMBER)
    c.rect(hx + 1.4, vy - 0.5, hx + 4.8, vy + 0.2, vcol)
    # Visor ear-link node
    c.set(hx - 2.5, vy, SCARF_HI)


def _draw_scarf(c: Canvas, nx: float, ny: float, flutter: float, flow_back: float = 1.0) -> None:
    """Draw Kairo's signature glowing amber scarf around collar + dynamic trailing tail."""
    # Trailing tail behind neck/shoulder
    tail_len = 11.0 + flow_back * 5.0
    w1 = math.sin(flutter) * 2.2
    w2 = math.cos(flutter + 0.9) * 3.0
    pts = [
        (nx - 2.0, ny - 1.0),
        (nx - tail_len * 0.45, ny + 1.2 + w1),
        (nx - tail_len, ny + 3.0 + w2),
        (nx - tail_len + 1.5, ny + 6.2 + w2),
        (nx - tail_len * 0.45, ny + 4.6 + w1),
        (nx - 1.0, ny + 3.0),
    ]
    c.poly(pts, SCARF_DK)
    c.line(nx - 2.0, ny + 0.4, nx - tail_len * 0.45, ny + 2.3 + w1, SCARF_MID, 2.2)
    c.line(nx - tail_len * 0.45, ny + 2.3 + w1, nx - tail_len + 1.0, ny + 4.3 + w2, SCARF_MID, 1.8)
    # Luminous woven amber trim along top edge of scarf tail
    c.line(nx - 2.0, ny - 0.3, nx - tail_len * 0.45, ny + 1.5 + w1, SCARF_HI, 1.1)
    c.line(nx - tail_len * 0.45, ny + 1.5 + w1, nx - tail_len + 1.5, ny + 3.2 + w2, SCARF_GLOW, 1.0)

    # Wrapped neck collar
    c.rect(nx - 5.5, ny - 1.8, nx + 5.8, ny + 2.4, SCARF_MID)
    c.rect(nx - 4.5, ny - 1.6, nx + 4.5, ny - 0.3, SCARF_HI)
    c.rect(nx - 5.0, ny + 1.4, nx + 5.0, ny + 2.4, SCARF_DK)
    c.set(nx + 2.5, ny - 0.8, SCARF_GLOW)
    c.set(nx + 3.5, ny - 0.8, SCARF_GLOW)


def draw_kairo_frame(anim: str, fi: int, total: int) -> Canvas:
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    if anim == "downed_recover":
        # 6 frames: frames 0..3 kneeling downed with visor reboot sparks, frames 4..5 rising cleanly
        rise = max(0.0, (t - 0.58) / 0.42)
        cx = 34
        kneel_y = int(round(52 - rise * 14))
        head_y = int(round(37 - rise * 18))

        # Back kneeling leg / foot grounded at y=65
        c.poly([(cx - 4, kneel_y), (cx + 1, kneel_y), (cx - 10, 62), (cx - 14, 62)], PANTS_DK)
        c.rect(cx - 14, 60, cx - 8, 65, BOOT_DK)
        # Front bent knee planted solidly
        c.poly([(cx + 1, kneel_y), (cx + 7, kneel_y), (cx + 9, 63), (cx + 3, 63)], PANTS_MID)
        c.rect(cx + 3, 60, cx + 10, 65, BOOT_DK)
        c.rect(cx + 6, 62, cx + 10, 64, BOOT_HI)

        # Draped poncho-coat leaning forward over knee
        c.poly([
            (cx - 8, head_y + 6),
            (cx + 7, head_y + 6),
            (cx + 10, kneel_y + 5),
            (cx - 12, kneel_y + 6),
        ], PONCHO_MID)
        c.poly([
            (cx - 7, head_y + 7),
            (cx + 2, head_y + 7),
            (cx + 1, kneel_y + 3),
            (cx - 9, kneel_y + 4),
        ], PONCHO_HI)
        c.line(cx - 11, kneel_y + 5, cx + 9, kneel_y + 4, PONCHO_TRIM, 1.2)

        # Tanto planted into ground as support brace
        _draw_tanto(c, cx + 9, kneel_y + 1, cx + 11, 64, hot=(rise > 0.25))
        # Scarf drooping gently
        _draw_scarf(c, cx + 1, head_y + 6, phase * 0.5, flow_back=0.35)
        # Head bowed during reboot, lifting as Kairo recovers
        _draw_head(c, cx + 2, head_y, visor_bright=(fi % 2 == 0 or rise > 0.3), look_down=(rise < 0.45))

        # Subtle amber/cyan visor reboot sparks while kneeling
        if rise < 0.65:
            sx = cx + 7 + (fi % 2) * 2
            sy = head_y - 1 + ((fi * 3) % 4)
            c.set(sx, sy, VISOR_HOT)
            c.set(sx + 2, sy - 2, SPARK_CYAN)
            c.set(cx - 7, head_y + 9 + (fi % 3), SCARF_HI)

        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    # Base kinematics
    bob = 0
    stride = 0.0
    lean = 0
    scarf_flow = 0.55
    flutter = phase

    if anim == "idle":
        bob = int(round(math.sin(phase) * 0.8))
        scarf_flow = 0.48 + 0.14 * math.sin(phase)
    elif anim == "run":
        bob = int(round(abs(math.sin(phase)) * -1.8))
        stride = math.sin(phase) * 6.5
        lean = 4
        scarf_flow = 1.15
        flutter = phase * 1.4
    elif anim == "attack_1":
        # Fast forward horizontal tanto slash
        lean = -2 if t < 0.25 else int(round(math.sin(min(1.0, (t - 0.15) / 0.85) * math.pi) * 7.5))
        stride = -2.0 if t < 0.25 else 5.0
        bob = 1
        scarf_flow = 1.05
    elif anim == "attack_2":
        # Reverse upward cross-slash
        lean = 1 if t < 0.25 else int(round(math.sin(min(1.0, (t - 0.1) / 0.9) * math.pi) * 6.5))
        stride = 3.5
        bob = -1 if t > 0.35 else 1
        scarf_flow = 1.1
    elif anim == "assist_dash":
        # Low-slung horizontal blitz disruptor lunge
        lean = 8
        stride = 7.2
        bob = 3
        scarf_flow = 1.45
        flutter = phase * 1.8
    elif anim == "guard":
        lean = -1
        stride = 3.2
        bob = 2
        scarf_flow = 0.6
    elif anim == "hurt":
        lean = -4 if fi == 0 else (-3 if fi == 1 else -1)
        bob = 1
        stride = -2.0
        scarf_flow = 0.35

    cx = 34 + lean

    # --- LEGS & TACTICAL BOOTS (feet baseline y=65) ---
    l_fx = cx - 5.0 + stride
    r_fx = cx + 5.5 - stride
    if anim in ("attack_1", "attack_2", "assist_dash"):
        l_fx = cx - 8.0
        r_fx = cx + 8.5
    elif anim == "guard":
        l_fx = cx - 6.5
        r_fx = cx + 6.5

    l_lift = max(0.0, -math.cos(phase) * 2.8) if anim == "run" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.8) if anim == "run" else 0.0

    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        pcol = PANTS_MID if is_front else PANTS_DK
        hip_x = cx + (2.0 if is_front else -2.5)
        fy = 64.0 - lift
        c.poly([
            (hip_x - 2.6, 42 + bob),
            (hip_x + 2.6, 42 + bob),
            (fx + 2.5, fy - 5),
            (fx - 2.5, fy - 5),
        ], pcol)
        # Shin wrap band
        mid_x = hip_x * 0.42 + fx * 0.58
        c.rect(mid_x - 2.2, fy - 11, mid_x + 2.4, fy - 7, WRAP_COL)
        if is_front:
            c.line(mid_x - 2.0, fy - 10, mid_x + 2.2, fy - 9, SCARF_DK, 1.0)
        # Reinforced runner boot
        c.rect(fx - 2.8, fy - 5, fx + 2.6, fy - 1, BOOT_DK)
        c.rect(fx - 2.8, fy - 2, fx + 4.8, fy, BOOT_DK)
        c.rect(fx + 1.5, fy - 3, fx + 4.4, fy - 1.5, BOOT_HI)

    # --- BACK ARM ---
    c.poly([
        (cx - 6, 26 + bob),
        (cx - 11 - stride * 0.3, 36 + bob),
        (cx - 8 - stride * 0.3, 38 + bob),
        (cx - 3, 30 + bob),
    ], PONCHO_DK)

    # --- WEATHERED DARK SLATE PONCHO-COAT ---
    tail_flare = 4.5 if anim in ("run", "assist_dash") else 1.5
    # Under-coat hem
    c.poly([
        (cx - 7, 36 + bob),
        (cx + 6, 36 + bob),
        (cx + 7, 46 + bob),
        (cx - 10 - tail_flare, 47 + bob),
    ], COAT_LINING)
    # Main asymmetric street-ronin poncho mantle
    c.poly([
        (cx - 8, 22 + bob),
        (cx + 7, 22 + bob),
        (cx + 9, 36 + bob),
        (cx + 4, 41 + bob),
        (cx - 11 - tail_flare * 0.8, 39 + bob),
    ], PONCHO_MID)
    # Shaded fold & sunlit shoulder highlight
    c.poly([
        (cx - 7, 23 + bob),
        (cx + 3, 23 + bob),
        (cx + 1, 35 + bob),
        (cx - 9 - tail_flare * 0.5, 34 + bob),
    ], PONCHO_HI)
    c.poly([
        (cx + 2, 24 + bob),
        (cx + 7, 24 + bob),
        (cx + 8, 36 + bob),
        (cx + 3, 39 + bob),
    ], PONCHO_DK)
    # Trim border along poncho hem + metallic courier clasp
    c.line(cx - 10 - tail_flare * 0.7, 38 + bob, cx + 4, 40 + bob, PONCHO_TRIM, 1.3)
    c.line(cx + 4, 40 + bob, cx + 8, 35 + bob, PONCHO_TRIM, 1.2)
    c.rect(cx + 1, 25 + bob, cx + 3, 27 + bob, SCARF_HI)
    # Utility waist sash & courier pouch
    c.rect(cx - 6, 38 + bob, cx + 6, 41 + bob, BOOT_DK)
    c.rect(cx - 5, 39 + bob, cx - 1, 42 + bob, HILT_WRAP)

    # --- SCARF & HEAD ---
    _draw_scarf(c, cx, 21 + bob, flutter, flow_back=scarf_flow)
    _draw_head(c, cx + 1, 15 + bob, visor_bright=(anim != "hurt"), look_down=(anim == "assist_dash"))

    # --- FRONT ARM & PLASMA TANTO BLADE ---
    sh_x = cx + 4
    sh_y = 26 + bob
    if anim == "idle":
        hand_x = cx + 10
        hand_y = 35 + bob
        c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_MID, 3.0)
        c.set(hand_x, hand_y, SKIN_MID)
        _draw_tanto(c, hand_x, hand_y, hand_x + 10, hand_y - 4, hot=False)
    elif anim == "run":
        hand_x = cx + 9 - stride * 0.35
        hand_y = 33 + bob
        c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_MID, 3.0)
        c.set(hand_x, hand_y, SKIN_MID)
        # Reverse-grip running tanto angled cleanly backward/low
        _draw_tanto(c, hand_x, hand_y, hand_x - 10, hand_y + 4, hot=True)
    elif anim == "guard":
        hand_x = cx + 9
        hand_y = 28 + bob
        c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_HI, 3.0)
        c.set(hand_x, hand_y, SKIN_MID)
        # Vertical cross-guard stance with amber parry glint
        _draw_tanto(c, hand_x, hand_y + 5, hand_x + 3, hand_y - 10, hot=True)
        if fi in (1, 2):
            c.line(hand_x + 2, hand_y - 6, hand_x + 6, hand_y - 2, VISOR_HOT, 1.2)
            c.line(hand_x + 2, hand_y - 2, hand_x + 6, hand_y - 6, SCARF_HI, 1.0)
    elif anim == "hurt":
        hand_x = cx + 6
        hand_y = 34 + bob
        c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_DK, 2.8)
        _draw_tanto(c, hand_x, hand_y, hand_x + 6, hand_y + 5, hot=False)
    elif anim == "attack_1":
        if fi == 0:
            # Wind-up chambered close to hip
            hand_x, hand_y = cx - 2, 31 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_HI, 3.0)
            _draw_tanto(c, hand_x, hand_y, hand_x - 8, hand_y - 5, hot=True)
        elif fi in (1, 2):
            # Explosive horizontal forward slash
            hand_x, hand_y = cx + 13, 30 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_HI, 3.0)
            _draw_tanto(c, hand_x, hand_y, min(68, hand_x + 13), hand_y - 2, hot=True)
        else:
            # Follow-through recovery
            hand_x, hand_y = cx + 11, 34 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_MID, 2.8)
            _draw_tanto(c, hand_x, hand_y, hand_x + 9, hand_y + 4, hot=False)
    elif anim == "attack_2":
        if fi == 0:
            # Low crouch coil
            hand_x, hand_y = cx + 7, 38 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_MID, 3.0)
            _draw_tanto(c, hand_x, hand_y, hand_x + 9, hand_y + 5, hot=True)
        elif fi in (1, 2):
            # Rising upward reverse cross-slash
            hand_x, hand_y = cx + 12, 23 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_HI, 3.0)
            _draw_tanto(c, hand_x, hand_y, min(68, hand_x + 11), max(6, hand_y - 10), hot=True)
        else:
            hand_x, hand_y = cx + 10, 27 + bob
            c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_MID, 2.8)
            _draw_tanto(c, hand_x, hand_y, hand_x + 9, hand_y - 5, hot=False)
    elif anim == "assist_dash":
        # Full horizontal blitz thrust
        hand_x, hand_y = cx + 13, 30 + bob
        c.line(sh_x, sh_y, hand_x, hand_y, PONCHO_HI, 3.0)
        _draw_tanto(c, hand_x, hand_y, min(69, hand_x + 14), hand_y - 1, hot=True)

    c.apply_outline(OUTLINE)

    # Crisp un-outlined luminous energy accents (slash trails & blitz speed streaks)
    if anim == "attack_1" and fi in (1, 2):
        for a_i in range(11):
            ang = -0.90 + a_i * 0.18
            ax = cx + 11 + math.cos(ang) * 16.5
            ay = 30 + bob + math.sin(ang) * 11.5
            c.set(ax, ay, ARC_HOT if fi == 1 else ARC_AMBER, True)
            c.set(ax - 1, ay, ARC_AMBER, True)
    elif anim == "attack_2" and fi in (1, 2):
        for a_i in range(11):
            ang = 0.78 - a_i * 0.17
            ax = cx + 10 + math.cos(ang) * 16.5
            ay = 29 + bob + math.sin(ang) * 13.0
            c.set(ax, ay, ARC_HOT if fi == 1 else ARC_AMBER, True)
            c.set(ax - 1, ay + 1, ARC_AMBER, True)
    elif anim == "assist_dash":
        c.line(max(2, cx - 22), 24 + bob, cx - 8, 24 + bob, ARC_HOT, 1.3, True)
        c.line(max(2, cx - 25), 31 + bob, cx - 10, 31 + bob, ARC_AMBER, 1.6, True)
        c.line(max(2, cx - 20), 38 + bob, cx - 7, 38 + bob, ARC_AMBER, 1.2, True)
        c.line(cx + 18, 26 + bob, min(69, cx + 28), 29 + bob, ARC_HOT, 1.3, True)

    c.clamp_feet_to_baseline(65)
    return c


def draw_kairo_portrait() -> Canvas:
    """Crisp 48x48 pixel-art portrait for HUD Companion Chip & DialogueUI.
    Cleanly frames Kairo's head, windswept slate-indigo hair, glowing amber cyber-visor,
    sculpted jaw/face, and upper amber scarf collar centered in the portrait box."""
    w, h = 48, 48
    c = Canvas(w, h)

    # Rich dusk cyber-slate gradient backdrop with subtle diagonal rim glow so dark hair pops!
    for y in range(h):
        t = y / float(h - 1)
        r = int(round(20 + t * 18))
        g = int(round(30 + t * 24))
        b = int(round(46 + t * 30))
        for x in range(w):
            # Subtle warm rim-light wash behind right side of head (never a hard vertical stripe!)
            dist_glow = math.hypot((x - 31.0) / 18.0, (y - 18.0) / 16.0)
            gl = max(0.0, 1.0 - dist_glow)
            rr = min(255, int(round(r + gl * 34)))
            gg = min(255, int(round(g + gl * 28)))
            bb = min(255, int(round(b + gl * 22)))
            c.set(x, y, (rr, gg, bb, 255))

    # Subtle scanline accent in top corners
    grid_col = hex_col("#24364d")
    for y in range(3, 14, 3):
        c.line(2, y, 8, y, grid_col, 1.0)
        c.line(39, y, 45, y, grid_col, 1.0)

    # Poncho shoulders at bottom edge (y = 39..46)
    c.poly([(5, 46), (11, 38), (37, 38), (43, 46)], PONCHO_DK)
    c.poly([(7, 46), (12, 39), (29, 39), (26, 46)], PONCHO_MID)
    c.poly([(11, 46), (14, 40), (22, 40), (20, 46)], PONCHO_HI)
    c.line(10, 43, 38, 43, PONCHO_TRIM, 1.0)
    # Bronze courier clasp on shoulder
    c.rect(28, 41, 31, 43, SCARF_HI)

    # Upper amber scarf collar tucked neatly under chin (y = 33..39, NOT dominating the frame)
    c.poly([(11, 39), (13, 33), (35, 33), (37, 39)], SCARF_DK)
    c.rect(13, 33, 35, 37, SCARF_MID)
    c.rect(14, 33, 34, 35, SCARF_HI)
    c.rect(26, 34, 32, 35, SCARF_GLOW)
    # Subtle trailing scarf fold behind left neck
    c.poly([(8, 38), (13, 34), (14, 38), (10, 41)], SCARF_DK)
    c.line(9, 38, 13, 35, SCARF_MID, 1.2)

    # Neck shadow connecting chin to scarf
    c.rect(19, 29, 28, 34, SKIN_SHD)
    c.rect(22, 29, 27, 33, SKIN_MID)

    # Back hair volume & windswept silhouette behind head (y = 5..26)
    hair_rim = hex_col("#6c82ab")
    c.ellipse(23.5, 16.5, 12.5, 11.2, OUTLINE)
    c.ellipse(23.5, 16.2, 11.4, 10.2, HAIR_DK)
    # Windswept crown & spikes leaning dynamically right/up
    c.poly([
        (11, 18), (10, 11), (15, 6), (24, 5), (32, 7),
        (36, 13), (35, 20), (13, 21)
    ], HAIR_MID)
    # Crisp swept hair locks & cool rim highlights
    c.line(12, 13, 20, 7, HAIR_HI, 1.6)
    c.line(17, 7, 28, 7, hair_rim, 1.4)
    c.line(22, 9, 33, 11, HAIR_HI, 1.5)
    c.line(11, 17, 16, 12, HAIR_HI, 1.2)
    c.line(27, 6, 34, 10, hair_rim, 1.2)
    # Side tufts framing cheeks
    c.poly([(12, 18), (15, 18), (16, 26), (13, 25)], HAIR_DK)
    c.poly([(32, 17), (35, 18), (34, 24), (32, 23)], HAIR_DK)

    # Left ear + amber comms link node
    c.ellipse(14.0, 22.0, 2.0, 2.8, SKIN_SHD)
    c.set(13, 22, VISOR_FRAME)
    c.set(13, 21, SCARF_HI)

    # Sculpted 3/4 face, cheek, nose, chin & jawline (y = 17..32, prominently centered!)
    skin_hi = hex_col("#f0c4a6")
    mouth_col = hex_col("#8f5e48")
    c.ellipse(24.0, 24.5, 8.6, 7.6, OUTLINE)
    c.ellipse(24.0, 24.4, 7.8, 6.8, SKIN_MID)
    # Shaded left cheek & jaw contour
    c.poly([(16, 22), (20, 22), (21, 30), (18, 29)], SKIN_SHD)
    c.line(18, 29, 25, 31, SKIN_SHD, 1.3)
    # Warm sunlit right cheekbone & nose bridge
    c.ellipse(27.5, 24.2, 3.2, 2.2, skin_hi)
    c.line(26, 21, 27, 25, skin_hi, 1.2)
    c.set(26, 26, SKIN_SHD)  # subtle nose shadow
    # Confident calm mouth line
    c.line(22, 28, 27, 28, mouth_col, 1.1)
    c.set(27, 27.5, mouth_col)

    # Sleek Cyber-Visor wrapping eyes & brow (y = 16..23) — unmistakable iconic centerpiece!
    visor_hi_frame = hex_col("#3a4b63")
    c.rect(14, 16, 34, 23, OUTLINE)
    c.rect(15, 17, 33, 22, VISOR_FRAME)
    c.line(16, 17, 32, 17, visor_hi_frame, 1.0)
    # Glowing amber-gold optical slit + hot core specular reflection
    c.rect(18, 18, 32, 21, SCARF_DK)
    c.rect(19, 18, 32, 20, VISOR_AMBER)
    c.rect(21, 18, 31, 19, VISOR_HOT)
    c.rect(27, 19, 30, 20, VISOR_HOT)
    # Side temple status LED on visor hinge
    c.rect(15, 19, 16, 20, SCARF_HI)

    # Overhanging windswept bangs partially crossing top edge of visor for anime/pixel depth
    c.poly([(16, 12), (22, 12), (20, 18), (17, 17)], HAIR_DK)
    c.poly([(23, 11), (28, 12), (26, 17), (23, 16)], HAIR_MID)
    c.line(17, 13, 20, 16, HAIR_HI, 1.0)
    c.line(24, 12, 26, 15, hair_rim, 1.0)

    # Crisp 1px inner border frame
    frame_c = hex_col("#4b6482")
    for x in range(w):
        c.set(x, 0, frame_c)
        c.set(x, h - 1, frame_c)
    for y in range(h):
        c.set(0, y, frame_c)
        c.set(w - 1, y, frame_c)
    return c


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        ("idle", 6),
        ("run", 8),
        ("attack_1", 5),
        ("attack_2", 5),
        ("assist_dash", 5),
        ("guard", 4),
        ("hurt", 3),
        ("downed_recover", 6),
    ]
    for anim, count in specs:
        frames = [draw_kairo_frame(anim, i, count) for i in range(count)]
        out_path = OUT_DIR / f"kairo_{anim}.png"
        save_strip(out_path, frames)
        print(f"Generated {out_path.relative_to(ROOT_DIR)} ({count} frames, {71 * count}x67)")

    port = draw_kairo_portrait()
    port_path = OUT_DIR / "kairo_portrait.png"
    save_png_raw(port_path, port.w, port.h, port.px)
    print(f"Generated {port_path.relative_to(ROOT_DIR)} ({port.w}x{port.h})")


if __name__ == "__main__":
    main()
